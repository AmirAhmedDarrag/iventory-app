import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'database.dart';
import 'signing.dart';
import 'store.dart';

/// Arabic only: the single user of this application is the product owner.
String errorText(Object error) => switch (error) {
      AdminException(:final error) => switch (error) {
          AdminError.weakPassword => 'كلمة المرور قصيرة: 8 أحرف للدخول و12 لمفتاح التوقيع.',
          AdminError.wrongPassword => 'كلمة المرور غير صحيحة.',
          AdminError.locked => 'محاولات كثيرة. انتظر قليلا ثم حاول مرة أخرى.',
          AdminError.noKey => 'أنشئ مفتاح التوقيع أولا.',
          AdminError.keyExists => 'المفتاح موجود بالفعل.',
          AdminError.badRequest => 'كود الجهاز غير صحيح. راجعه مع العميل.',
          AdminError.oldLicense => 'هذه الرخصة من إصدار قديم. استخدم «نقل لجهاز» مع كود الجهاز.',
          AdminError.invalid => 'راجع البيانات المدخلة.',
          AdminError.badReset => 'كود الاسترجاع غير صحيح. يظهر للعميل عند «نسيت كلمة المرور».',
          AdminError.unknownComputer => 'لا توجد رخصة صادرة من هنا لهذا الجهاز.',
          AdminError.notEmpty => 'لا يمكن الاسترجاع إلا على تطبيق فارغ.',
        },
      WrongPassphrase() => 'عبارة مفتاح التوقيع غير صحيحة.',
      _ => 'حدث خطأ غير متوقع.',
    };

const typeNames = {
  LicenseType.trial: 'تجريبية (14 يوما)',
  LicenseType.monthly: 'شهرية',
  LicenseType.quarterly: 'ربع سنوية',
  LicenseType.annual: 'سنوية',
  LicenseType.custom: 'لتاريخ محدد',
  LicenseType.lifetime: 'مدى الحياة',
};

const customerStatuses = {
  'prospect': 'محتمل',
  'active': 'نشط',
  'suspended': 'موقوف',
  'closed': 'منتهي',
};

(String, StatusTone) licenseBadge(LicenseRow l) => l.status == 'revoked'
    ? ('ملغاة', StatusTone.danger)
    : l.expiresAt != null && l.expiresAt! <= DateTime.now().millisecondsSinceEpoch
        ? ('منتهية', StatusTone.danger)
        : ('سارية', StatusTone.success);

const _reasons = {
  'new': 'رخصة جديدة',
  'renewal': 'تجديد',
  'modification': 'تعديل',
  'device_transfer': 'نقل لجهاز',
  'revocation': 'إلغاء',
};

String day(int? at) =>
    at == null ? 'بدون نهاية' : ltr(_date(DateTime.fromMillisecondsSinceEpoch(at)));

String _date(DateTime at) => at.toIso8601String().substring(0, 10);

/// Runs [action] and shows what went wrong. True if it succeeded.
Future<bool> attempt(BuildContext context, Future<void> Function() action) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } catch (error, stack) {
    if (error is! AdminException && error is! WrongPassphrase) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
    }
    messenger.showSnackBar(SnackBar(content: Text(errorText(error))));
    return false;
  }
}

/// Controllers that are cleared and disposed with their page: some hold the
/// signing passphrase.
mixin Fields<T extends StatefulWidget> on State<T> {
  final _fields = <TextEditingController>[];

  TextEditingController text([String? value]) {
    final controller = TextEditingController(text: value);
    _fields.add(controller);
    return controller;
  }

  @override
  void dispose() {
    for (final field in _fields) {
      field
        ..clear()
        ..dispose();
    }
    super.dispose();
  }
}

/// Codes and dates keep their own direction inside Arabic text.
String ltr(String text) => '\u2066$text\u2069';

Widget input(TextEditingController controller, String label,
        {bool secret = false, TextInputType? type, int lines = 1, Key? key}) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: secret
          ? PasswordField(
              key: key, controller: controller, label: label, showTooltip: 'إظهار', hideTooltip: 'إخفاء')
          : TextField(
          key: key,
          controller: controller,
          autocorrect: false,
          keyboardType: type,
          maxLines: lines,
          decoration: InputDecoration(labelText: label)),
    );

void push(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

class LicenseAdminApp extends StatefulWidget {
  const LicenseAdminApp({super.key, required this.store});
  final AdminStore store;

  @override
  State<LicenseAdminApp> createState() => _AppState();
}

class _AppState extends State<LicenseAdminApp> {
  static const _awayLimit = Duration(minutes: 1);
  static const _appearanceKey = 'khazanti.admin.appearance';

  final _navigator = GlobalKey<NavigatorState>();
  late final AppLifecycleListener _lifecycle;
  DateTime? _hiddenAt;
  bool? _hasAdmin;
  var _signedIn = false;
  var _appearance = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    // Locks when the app has been out of sight for a while.
    _lifecycle = AppLifecycleListener(
      onHide: () => _hiddenAt = DateTime.now(),
      onShow: () {
        if (_hiddenAt != null && DateTime.now().difference(_hiddenAt!) > _awayLimit) _lock();
        _hiddenAt = null;
      },
    );
    unawaited(_load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final has = await widget.store.hasAdmin;
    final look = await widget.store.vault.read(_appearanceKey);
    if (!mounted) return;
    setState(() {
      _hasAdmin = has;
      _appearance = ThemeMode.values.asNameMap()[look] ?? ThemeMode.light;
    });
  }

  void _lock() {
    widget.store.adminId = null;
    _navigator.currentState?.popUntil((route) => route.isFirst);
    setState(() => _signedIn = false);
  }

  late final _look = _Look((mode) async {
    setState(() => _appearance = mode);
    await widget.store.vault.write(_appearanceKey, mode.name);
  });

  void _entered() => setState(() {
        _hasAdmin = true;
        _signedIn = true;
      });

  @override
  Widget build(BuildContext context) => MaterialApp(
        navigatorKey: _navigator,
        debugShowCheckedModeBanner: false,
        title: 'Khazanti Admin',
        locale: const Locale('ar'),
        supportedLocales: supportedLocales,
        localizationsDelegates: Strings.delegates,
        theme: khazantiTheme(Brightness.light),
        darkTheme: khazantiTheme(Brightness.dark),
        themeMode: _appearance,
        builder: (context, child) => _LookScope(look: _look, mode: _appearance, child: child!),
        home: switch ((_hasAdmin, _signedIn)) {
          (null, _) => const Scaffold(body: Waiting()),
          (false, _) => _SetupPage(widget.store, onDone: _entered, onRestored: _load),
          (true, false) => _SignInPage(widget.store, onDone: _entered),
          (true, true) => _HomePage(widget.store, onLock: _lock),
        },
      );
}

class _Look {
  const _Look(this.set);
  final ValueChanged<ThemeMode> set;
}

/// Light, dark or like the phone, chosen from any page.
class _LookScope extends InheritedWidget {
  const _LookScope({required this.look, required this.mode, required super.child});
  final _Look look;
  final ThemeMode mode;

  @override
  bool updateShouldNotify(_LookScope old) => old.mode != mode;
}

class _AppearanceButton extends StatelessWidget {
  const _AppearanceButton();

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_LookScope>()!;
    const s = Strings(Locale('ar'));
    return ThemeModeButton(
        mode: scope.mode,
        tooltip: s.appearance,
        labels: {ThemeMode.system: s.themeSystem, ThemeMode.light: s.themeLight, ThemeMode.dark: s.themeDark},
        onChanged: scope.look.set);
  }
}

class _SetupPage extends StatefulWidget {
  const _SetupPage(this.store, {required this.onDone, required this.onRestored});
  final AdminStore store;
  final VoidCallback onDone;
  final Future<void> Function() onRestored;

  @override
  State<_SetupPage> createState() => _SetupState();
}

class _SetupState extends State<_SetupPage> with Fields {
  late final _name = text(), _password = text();
  late final _passphrase = text();

  Future<void> _create() async {
    if (await attempt(context, () => widget.store.createAdmin(_name.text, _password.text))) widget.onDone();
  }

  Future<void> _restore() async {
    final file = await openFile();
    if (file == null || !mounted) return;
    final restored = await attempt(
        context, () async => widget.store.restore(await file.readAsString(), _passphrase.text));
    if (restored) await widget.onRestored();
  }

  @override
  Widget build(BuildContext context) => FormPage(
          title: 'إدارة تراخيص خزانتي',
          lead: 'حساب صاحب المنتج على هذا الهاتف',
          tile: BrandTile.admin,
          actions: const [_AppearanceButton()],
          children: [
        input(_name, 'الاسم', key: const ValueKey('name')),
        input(_password, 'كلمة المرور', secret: true, key: const ValueKey('password')),
        const SizedBox(height: Space.s),
        FilledButton(onPressed: _create, child: const Text('إنشاء الحساب')),
        const Divider(height: Space.xl),
        const Text('أو استرجع من نسخة احتياطية'),
        input(_passphrase, 'عبارة مفتاح التوقيع', secret: true),
        OutlinedButton(onPressed: _restore, child: const Text('اختيار ملف النسخة')),
      ]);
}

class _SignInPage extends StatefulWidget {
  const _SignInPage(this.store, {required this.onDone});
  final AdminStore store;
  final VoidCallback onDone;

  @override
  State<_SignInPage> createState() => _SignInState();
}

class _SignInState extends State<_SignInPage> with Fields {
  late final _password = text();

  Future<void> _signIn() async {
    if (await attempt(context, () => widget.store.signIn(_password.text))) widget.onDone();
  }

  @override
  Widget build(BuildContext context) => FormPage(
          title: 'إدارة تراخيص خزانتي',
          tile: BrandTile.admin,
          actions: const [_AppearanceButton()],
          children: [
        input(_password, 'كلمة المرور', secret: true, key: const ValueKey('password')),
        const SizedBox(height: Space.s),
        FilledButton(onPressed: _signIn, child: const Text('دخول')),
      ]);
}

class _HomePage extends StatefulWidget {
  const _HomePage(this.store, {required this.onLock});
  final AdminStore store;
  final VoidCallback onLock;

  @override
  State<_HomePage> createState() => _HomeState();
}

class _HomeState extends State<_HomePage> {
  List<Customer>? _customers;
  List<Expiring> _expiring = const [];
  var _search = '';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final wanted = _search;
    final customers = await widget.store.customers(wanted);
    final expiring = await widget.store.expiring();
    // A slower answer to an earlier search must not replace a later one.
    if (!mounted || wanted != _search) return;
    setState(() {
      _customers = customers;
      _expiring = expiring;
    });
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
    await _load();
  }

  Future<void> _add() async {
    await showDialog<void>(context: context, builder: (_) => _CustomerDialog(widget.store));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final customers = _customers;
    return Scaffold(
      appBar: AppBar(title: const Text('العملاء'), actions: [
        const _AppearanceButton(),
        IconButton(
            tooltip: 'مفتاح التوقيع والنسخ',
            icon: const Icon(Icons.key),
            onPressed: () => _open(_KeyPage(widget.store))),
        IconButton(
            tooltip: 'استرجاع دخول عميل',
            icon: const Icon(Icons.lock_reset),
            onPressed: () => _open(_ResetPage(widget.store))),
        IconButton(tooltip: 'قفل', icon: const Icon(Icons.lock_outline), onPressed: widget.onLock),
      ]),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _add, icon: const Icon(Icons.add), label: const Text('عميل جديد')),
      body: customers == null
          ? const Waiting()
          : ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              // The last row stays clear of the button.
              padding: const EdgeInsets.fromLTRB(Space.m, Space.m, Space.m, 96),
              children: [
                  if (_search.isEmpty && _expiring.isNotEmpty) ...[
                    Panel(
                      title: 'تحتاج إلى تجديد (${_expiring.length})',
                      padding: EdgeInsets.zero,
                      child: Column(children: [
                        for (final (i, e) in _expiring.indexed) ...[
                          if (i > 0) const Divider(),
                          ListTile(
                            title: Text(e.customer.name),
                            subtitle: Text(
                                '${typeNames[LicenseType.values.byName(e.license.licenseType)]} · ${day(e.license.expiresAt)}'),
                            trailing: _badge(e.license),
                            onTap: () => _open(_LicensePage(widget.store, e.customer, e.license.licenseId)),
                          ),
                        ],
                      ]),
                    ),
                    const SizedBox(height: Space.m),
                  ],
                  SearchField(
                      label: 'بحث',
                      clearTooltip: 'مسح البحث',
                      onChanged: (value) {
                        _search = value;
                        unawaited(_load());
                      }),
                  const SizedBox(height: Space.m),
                  if (customers.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.xl),
                      child: _search.isEmpty
                          ? const EmptyState(
                              icon: Icons.storefront_outlined,
                              message: 'لا يوجد عملاء بعد',
                              hint: 'أضف العميل ثم أصدر له رخصة بكود الجهاز الذي يرسله.')
                          : const EmptyState(
                              icon: Icons.search_off, message: 'لا توجد نتائج مطابقة'),
                    )
                  else
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(children: [
                        for (final (i, c) in customers.indexed) ...[
                          if (i > 0) const Divider(),
                          ListTile(
                            title: Text(c.name),
                            subtitle: Text([
                              if (c.businessName?.isNotEmpty ?? false) c.businessName!,
                              if (c.phone?.isNotEmpty ?? false) ltr(c.phone!),
                            ].join(' · ')),
                            trailing: c.status == 'active'
                                ? const Icon(Icons.chevron_right)
                                : StatusBadge(
                                    label: customerStatuses[c.status] ?? c.status, tone: StatusTone.neutral),
                            onTap: () => _open(_CustomerPage(widget.store, c)),
                          ),
                        ],
                      ]),
                    ),
                ]),
    );
  }
}

Widget _badge(LicenseRow l) => StatusBadge(label: licenseBadge(l).$1, tone: licenseBadge(l).$2);

class _CustomerDialog extends StatefulWidget {
  const _CustomerDialog(this.store, [this.customer]);
  final AdminStore store;
  final Customer? customer;

  @override
  State<_CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends State<_CustomerDialog> with Fields {
  late final _name = text(widget.customer?.name),
      _business = text(widget.customer?.businessName),
      _contact = text(widget.customer?.contactPerson),
      _phone = text(widget.customer?.phone),
      _email = text(widget.customer?.email),
      _address = text(widget.customer?.address),
      _notes = text(widget.customer?.notes);
  late var _status = widget.customer?.status ?? 'active';

  Future<void> _save() async {
    final saved = await attempt(
        context,
        () => widget.store.saveCustomer(
            id: widget.customer?.id,
            name: _name.text,
            businessName: _business.text,
            contactPerson: _contact.text,
            phone: _phone.text,
            email: _email.text,
            address: _address.text,
            notes: _notes.text,
            status: _status));
    if (saved && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.customer == null ? 'عميل جديد' : 'بيانات العميل'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            input(_name, 'اسم العميل', key: const ValueKey('customer-name')),
            input(_business, 'اسم النشاط', key: const ValueKey('customer-business')),
            input(_contact, 'مسؤول التواصل'),
            input(_phone, 'الهاتف', type: TextInputType.phone),
            input(_email, 'البريد الإلكتروني', type: TextInputType.emailAddress),
            input(_address, 'العنوان'),
            input(_notes, 'ملاحظات', lines: 2),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Picker<String>(
                  label: 'الحالة',
                  value: _status,
                  options: customerStatuses,
                  searchLabel: 'بحث',
                  emptyLabel: 'لا توجد نتائج مطابقة',
                  onChanged: (value) => _status = value!),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: _save, child: const Text('حفظ')),
        ],
      );
}

class _CustomerPage extends StatefulWidget {
  const _CustomerPage(this.store, this.customer);
  final AdminStore store;
  final Customer customer;

  @override
  State<_CustomerPage> createState() => _CustomerPageState();
}

class _CustomerPageState extends State<_CustomerPage> {
  List<LicenseRow> _licenses = const [];
  late Customer _customer = widget.customer;

  Future<void> _edit() async {
    await showDialog<void>(context: context, builder: (_) => _CustomerDialog(widget.store, _customer));
    final all = await widget.store.customers();
    if (mounted) setState(() => _customer = all.firstWhere((c) => c.id == _customer.id));
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final licenses = await widget.store.licenses(widget.customer.id);
    if (mounted) setState(() => _licenses = licenses);
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(_customer.name), actions: [
          IconButton(tooltip: 'تعديل البيانات', icon: const Icon(Icons.edit_outlined), onPressed: _edit),
        ]),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _open(_TermsPage(widget.store, _customer)),
            icon: const Icon(Icons.verified_outlined),
            label: const Text('رخصة جديدة')),
        body: ListView(padding: const EdgeInsets.fromLTRB(Space.m, Space.m, Space.m, 96), children: [
          Panel(
            child: Column(children: [
              for (final (label, value) in [
                ('اسم النشاط', _customer.businessName),
                ('مسؤول التواصل', _customer.contactPerson),
                ('الهاتف', _customer.phone == null ? null : ltr(_customer.phone!)),
                ('البريد الإلكتروني', _customer.email == null ? null : ltr(_customer.email!)),
                ('العنوان', _customer.address),
                ('ملاحظات', _customer.notes),
              ])
                if (value != null && value.replaceAll(RegExp('[\u2066\u2069]'), '').isNotEmpty) FactRow(label, value),
              FactRow('الحالة', customerStatuses[_customer.status] ?? _customer.status, last: true),
            ]),
          ),
          const SizedBox(height: Space.m),
          Panel(
            title: 'التراخيص',
            padding: EdgeInsets.zero,
            child: _licenses.isEmpty
                ? const Padding(padding: EdgeInsets.all(Space.m), child: Text('لا توجد تراخيص بعد'))
                : Column(children: [
                    for (final (i, l) in _licenses.indexed) ...[
                      if (i > 0) const Divider(),
                      ListTile(
                        title: Text('${typeNames[LicenseType.values.byName(l.licenseType)]}'),
                        subtitle: Text(
                            'تنتهي: ${day(l.expiresAt)} · هواتف: ${l.maxRepDevices}'),
                        trailing: _badge(l),
                        onTap: () => _open(_LicensePage(widget.store, _customer, l.licenseId)),
                      ),
                    ],
                  ]),
          ),
        ]),
      );
}

enum _Change { issue, renew, modify, transfer }

/// Choosing the terms and signing. Issuing and transferring need the desktop's
/// device code; renewing and modifying keep the same computer.
class _TermsPage extends StatefulWidget {
  const _TermsPage(this.store, this.customer, {this.change = _Change.issue, this.license});
  final AdminStore store;
  final Customer customer;
  final _Change change;
  final LicenseRow? license;

  @override
  State<_TermsPage> createState() => _TermsState();
}

class _TermsState extends State<_TermsPage> with Fields {
  late final _device = text(), _passphrase = text();
  late final _devices = text('${widget.license?.maxRepDevices ?? 3}');
  late var _type = widget.license == null
      ? LicenseType.annual
      : LicenseType.values.byName(widget.license!.licenseType);
  DateTime? _endsAt;
  var _valid = false;
  String? _problem;
  var _busy = false;

  bool get _needsDevice => widget.change == _Change.issue || widget.change == _Change.transfer;

  /// Said under the field, not in a passing message for every letter typed.
  void _check() {
    String? problem;
    if (_device.text.trim().isNotEmpty) {
      try {
        widget.store.readDevice(_device.text);
      } on AdminException catch (error) {
        problem = errorText(error);
      }
    }
    setState(() {
      _problem = problem;
      _valid = problem == null && _device.text.trim().isNotEmpty;
    });
  }

  Future<void> _scan() async {
    final code = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const _ScanPage()));
    if (code == null || !mounted) return;
    _device.text = code;
    _check();
  }

  Future<void> _sign() async {
    setState(() => _busy = true);
    final terms = (
      type: _type,
      endsAt: _endsAt,
      maxRepDevices: int.tryParse(_devices.text.trim()) ?? -1,
      features: const <String>[],
    );
    String? file;
    await attempt(context, () async {
      file = _needsDevice
          ? await widget.store.issue(
              customerId: widget.customer.id,
              deviceCode: _device.text,
              terms: terms,
              passphrase: _passphrase.text,
              replacing: widget.license?.licenseId)
          : await widget.store.reissue(
              licenseId: widget.license!.licenseId,
              terms: terms,
              passphrase: _passphrase.text,
              renew: widget.change == _Change.renew);
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (file != null) {
      await Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => FilePage(file!)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(switch (widget.change) {
          _Change.issue => 'رخصة جديدة',
          _Change.renew => 'تجديد',
          _Change.modify => 'تعديل',
          _Change.transfer => 'نقل لجهاز جديد',
        })),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.m),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_needsDevice) ...[
              Panel(
                title: 'كود جهاز العميل',
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('يظهر في شاشة التفعيل على جهاز العميل.'),
                  const SizedBox(height: Space.sm),
                  OutlinedButton.icon(
                      onPressed: _scan, icon: const Icon(Icons.qr_code_scanner), label: const Text('مسح QR')),
                  const SizedBox(height: Space.sm),
                  TextField(
                      key: const ValueKey('device'),
                      controller: _device,
                      minLines: 2,
                      maxLines: 3,
                      textDirection: TextDirection.ltr,
                      autocorrect: false,
                      enableSuggestions: false,
                      onChanged: (_) => _check(),
                      decoration: InputDecoration(
                          labelText: 'أو الصق كود الجهاز', alignLabelWithHint: true, errorText: _problem)),
                  if (_valid) ...[
                    const SizedBox(height: Space.sm),
                    Row(children: [
                      Icon(Icons.computer, color: context.k.good.ink),
                      const SizedBox(width: Space.s),
                      const Expanded(child: Text('الكود صحيح')),
                    ]),
                  ],
                ]),
              ),
              const SizedBox(height: Space.m),
            ],
            Panel(
              title: 'الشروط',
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Picker<LicenseType>(
                    label: 'نوع الرخصة',
                    value: _type,
                    options: typeNames,
                    searchLabel: 'بحث',
                    emptyLabel: 'لا توجد نتائج مطابقة',
                    onChanged: (value) => setState(() => _type = value!)),
                if (_type == LicenseType.custom) ...[
                  const SizedBox(height: Space.s),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                          context: context,
                          firstDate: now.add(const Duration(days: 1)),
                          lastDate: DateTime(now.year + 20),
                          initialDate: now.add(const Duration(days: 30)));
                      if (picked != null && mounted) setState(() => _endsAt = picked);
                    },
                    icon: const Icon(Icons.date_range),
                    label: Text(_endsAt == null ? 'اختر تاريخ النهاية' : day(_endsAt!.millisecondsSinceEpoch)),
                  ),
                ],
                const SizedBox(height: Space.xs),
                input(_devices, 'عدد هواتف المندوبين', type: TextInputType.number, key: const ValueKey('devices')),
                input(_passphrase, 'عبارة مفتاح التوقيع', secret: true, key: const ValueKey('passphrase')),
              ]),
            ),
            const SizedBox(height: Space.m),
            FilledButton(onPressed: _busy ? null : _sign, child: Text(_busy ? 'جارٍ التوقيع…' : 'توقيع الرخصة')),
          ]),
        ),
      );
}

Future<void> _copy(BuildContext context, String text) async {
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: text));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(content: Text('تم النسخ')));
}

/// A signed file, ready to reach the customer.
class FilePage extends StatelessWidget {
  const FilePage(this.file, {super.key, this.name = 'khazanti-license.kzlic'});
  final String file, name;

  Future<void> _share() => SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(utf8.encode(file), mimeType: 'text/plain')],
      fileNameOverrides: [name]));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الملف الموقّع')),
        body: ListView(padding: const EdgeInsets.all(Space.m), children: [
          Center(
            child: Container(
                color: Palette.paper,
                padding: const EdgeInsets.all(Space.s),
                child: QrImageView(data: file, size: 280)),
          ),
          const SizedBox(height: Space.m),
          SelectableText(file, key: const ValueKey('signed-file'), maxLines: 4, textDirection: TextDirection.ltr),
          const SizedBox(height: Space.m),
          FilledButton.icon(onPressed: _share, icon: const Icon(Icons.share), label: const Text('إرسال كملف')),
          const SizedBox(height: Space.s),
          OutlinedButton.icon(
              onPressed: () => _copy(context, file),
              icon: const Icon(Icons.copy),
              label: const Text('نسخ الكود')),
        ]),
      );
}

/// Answers a customer who forgot how to sign in on the desktop.
class _ResetPage extends StatefulWidget {
  const _ResetPage(this.store);
  final AdminStore store;

  @override
  State<_ResetPage> createState() => _ResetPageState();
}

class _ResetPageState extends State<_ResetPage> with Fields {
  late final _code = text(), _passphrase = text();
  Customer? _customer;
  String? _problem;
  var _busy = false;

  static bool _isResetCode(String text) {
    try {
      ResetCode.decode(text);
      return true;
    } on FormatException {
      return false;
    }
  }

  Future<void> _check() async {
    final code = _code.text;
    Customer? customer;
    String? problem;
    if (code.trim().isNotEmpty) {
      try {
        customer = await widget.store.resetCustomer(code);
      } on AdminException catch (error) {
        problem = errorText(error);
      }
    }
    // A slower answer to earlier text must not replace a later one.
    if (!mounted || code != _code.text) return;
    setState(() {
      _customer = customer;
      _problem = problem;
    });
  }

  Future<void> _scan() async {
    final code = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const _ScanPage(accepts: _isResetCode)));
    if (code == null || !mounted) return;
    _code.text = code;
    await _check();
  }

  Future<void> _sign() async {
    setState(() => _busy = true);
    String? file;
    await attempt(context, () async {
      file = await widget.store.signReset(code: _code.text, passphrase: _passphrase.text);
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (file != null) {
      await Navigator.pushReplacement(
          context, MaterialPageRoute<void>(builder: (_) => FilePage(file!, name: 'khazanti-reset.kzlic')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = _customer;
    return Scaffold(
      appBar: AppBar(title: const Text('استرجاع دخول عميل')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.m),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Panel(
            title: 'كود الاسترجاع',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('يظهر للعميل عند «نسيت اسم المستخدم أو كلمة المرور؟» في شاشة الدخول.'),
              const SizedBox(height: Space.sm),
              OutlinedButton.icon(
                  onPressed: _scan, icon: const Icon(Icons.qr_code_scanner), label: const Text('مسح QR')),
              const SizedBox(height: Space.sm),
              TextField(
                  key: const ValueKey('reset-code'),
                  controller: _code,
                  minLines: 2,
                  maxLines: 4,
                  textDirection: TextDirection.ltr,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => _check(),
                  decoration: InputDecoration(
                      labelText: 'أو الصق كود الاسترجاع', alignLabelWithHint: true, errorText: _problem)),
            ]),
          ),
          if (customer != null) ...[
            const SizedBox(height: Space.m),
            Panel(
              title: 'الجهاز مسجّل باسم',
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                FactRow('العميل', customer.name),
                if (customer.businessName?.isNotEmpty ?? false) FactRow('النشاط', customer.businessName!),
                if (customer.phone?.isNotEmpty ?? false) FactRow('الهاتف', ltr(customer.phone!), last: true),
                const SizedBox(height: Space.s),
                const NoticeBar('كلّم صاحب النشاط على رقمه المسجل وتأكد أنه هو من طلب. من يستخدم الرد يدخل بصلاحيات المالك.',
                    tone: StatusTone.warning),
                const SizedBox(height: Space.s),
                input(_passphrase, 'عبارة مفتاح التوقيع', secret: true, key: const ValueKey('passphrase')),
              ]),
            ),
            const SizedBox(height: Space.m),
            FilledButton(onPressed: _busy ? null : _sign, child: Text(_busy ? 'جارٍ التوقيع…' : 'توقيع الرد')),
          ],
        ]),
      ),
    );
  }
}

class _LicensePage extends StatefulWidget {
  const _LicensePage(this.store, this.customer, this.licenseId);
  final AdminStore store;
  final Customer customer;
  final String licenseId;

  @override
  State<_LicensePage> createState() => _LicensePageState();
}

class _LicensePageState extends State<_LicensePage> with Fields {
  LicenseRow? _license;
  List<Issuance> _history = const [];
  late final _reason = text(), _passphrase = text();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final licenses = await widget.store.licenses(widget.customer.id);
    final history = await widget.store.history(widget.licenseId);
    if (!mounted) return;
    setState(() {
      _license = licenses.firstWhere((l) => l.licenseId == widget.licenseId);
      _history = history;
    });
  }

  Future<void> _change(_Change change) async {
    await Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => _TermsPage(widget.store, widget.customer, change: change, license: _license)));
    await _load();
  }

  Future<void> _revoke() async {
    _reason.clear();
    _passphrase.clear();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء الرخصة'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('لا يصل الإلغاء إلى العميل إلا عندما يستورد ملف الإلغاء على جهازه.'),
            input(_reason, 'السبب'),
            input(_passphrase, 'عبارة مفتاح التوقيع', secret: true),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('رجوع')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إلغاء الرخصة')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    String? file;
    await attempt(context, () async {
      file = await widget.store
          .revoke(licenseId: widget.licenseId, reason: _reason.text, passphrase: _passphrase.text);
    });
    if (file != null && mounted) push(context, FilePage(file!));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final license = _license;
    return Scaffold(
      appBar: AppBar(title: const Text('الرخصة')),
      body: license == null
          ? const Waiting()
          : ListView(padding: const EdgeInsets.all(Space.m), children: [
              InkPanel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.customer.name,
                      style: context.type.bodyMedium!.copyWith(color: context.k.onPanelMuted)),
                  Text(typeNames[LicenseType.values.byName(license.licenseType)]!,
                      style: context.type.headlineSmall!.copyWith(color: context.k.onPanel)),
                  const SizedBox(height: Space.s),
                  _badge(license),
                ]),
              ),
              const SizedBox(height: Space.sm),
              FactRow('تنتهي', day(license.expiresAt)),
              FactRow('هواتف المندوبين', '${license.maxRepDevices}', last: true),
              const SizedBox(height: Space.m),
              FilledButton(onPressed: () => _change(_Change.renew), child: const Text('تجديد')),
              const SizedBox(height: Space.s),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: () => _change(_Change.modify), child: const Text('تعديل'))),
                const SizedBox(width: Space.s),
                Expanded(
                    child: OutlinedButton(
                        onPressed: () => _change(_Change.transfer), child: const Text('نقل لجهاز'))),
              ]),
              if (license.status != 'revoked')
                TextButton(
                    style: TextButton.styleFrom(foregroundColor: context.k.bad.ink),
                    onPressed: _revoke,
                    child: const Text('إلغاء الرخصة')),
              const SizedBox(height: Space.m),
              Panel(
                title: 'السجل',
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (final (i, entry) in _history.indexed) ...[
                    if (i > 0) const Divider(),
                    ListTile(
                      title: Text(_reasons[entry.reason]!),
                      subtitle: Text([day(entry.issuedAt), ?entry.note].join(' · ')),
                      trailing: const Icon(Icons.qr_code),
                      onTap: () => push(context, FilePage(entry.file)),
                    ),
                  ],
                ]),
              ),
            ]),
    );
  }
}

class _KeyPage extends StatefulWidget {
  const _KeyPage(this.store);
  final AdminStore store;

  @override
  State<_KeyPage> createState() => _KeyPageState();
}

class _KeyPageState extends State<_KeyPage> with Fields {
  late final _passphrase = text(), _again = text();
  String? _buildValue;
  var _loaded = false, _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final key = await widget.store.key();
    if (mounted) {
      setState(() {
        _buildValue = key?.buildValue;
        _loaded = true;
      });
    }
  }

  Future<void> _create() async {
    if (_passphrase.text != _again.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('العبارتان غير متطابقتين.')));
      return;
    }
    setState(() => _busy = true);
    await attempt(context, () => widget.store.createKey(_passphrase.text));
    _again.clear();
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _backup() async {
    await attempt(context, () async {
      final text = await widget.store.backup(_passphrase.text);
      await SharePlus.instance.share(ShareParams(
          files: [XFile.fromData(utf8.encode(text), mimeType: 'application/octet-stream')],
          fileNameOverrides: ['khazanti-admin-${_date(DateTime.now())}.kzadmin']));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مفتاح التوقيع')),
        body: !_loaded
            ? const Waiting()
            : ListView(padding: const EdgeInsets.all(Space.m), children: [
                if (_buildValue == null) ...[
                  const NoticeBar(
                      'هذا المفتاح يوقع كل التراخيص. إن ضاع هو وعبارته فلن تستطيع إصدار أو تجديد '
                      'تراخيص للنسخ الموجودة.',
                      tone: StatusTone.warning),
                  const SizedBox(height: Space.s),
                  input(_passphrase, 'عبارة المفتاح (12 حرفا على الأقل)', secret: true, key: const ValueKey('new-passphrase')),
                  input(_again, 'أعد كتابتها', secret: true, key: const ValueKey('new-passphrase-again')),
                  FilledButton(onPressed: _busy ? null : _create, child: const Text('إنشاء المفتاح')),
                ] else ...[
                  const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: StatusBadge(label: 'المفتاح موجود', tone: StatusTone.success)),
                  const SizedBox(height: Space.m),
                  const Text('قيمة البناء لنسخة الكمبيوتر (عامة، ليست سرية):'),
                  SelectableText('LICENSE_KEYS=$_buildValue',
                      key: const ValueKey('build-value'), textDirection: TextDirection.ltr),
                  TextButton.icon(
                      onPressed: () => _copy(context, 'LICENSE_KEYS=$_buildValue'),
                      icon: const Icon(Icons.copy),
                      label: const Text('نسخ')),
                  const Divider(height: Space.xl),
                  const NoticeBar('احتفظ بنسخة احتياطية بعد إنشاء المفتاح وبعد كل رخصة، واحفظها خارج الهاتف.'),
                  const SizedBox(height: Space.s),
                  input(_passphrase, 'عبارة المفتاح', secret: true),
                  const SizedBox(height: Space.s),
                  FilledButton(onPressed: _backup, child: const Text('نسخة احتياطية')),
                ],
              ]),
      );
}

bool _isDeviceCode(String text) {
  try {
    DeviceCode.decode(text);
    return true;
  } on FormatException {
    return false;
  }
}

class _ScanPage extends StatefulWidget {
  const _ScanPage({this.accepts = _isDeviceCode});
  final bool Function(String text) accepts;

  @override
  State<_ScanPage> createState() => _ScanState();
}

class _ScanState extends State<_ScanPage> {
  var _done = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مسح الكود')),
        body: MobileScanner(onDetect: (capture) {
          final value = capture.barcodes.firstOrNull?.rawValue;
          if (_done || value == null || !widget.accepts(value)) return;
          _done = true;
          Navigator.pop(context, value);
        }),
      );
}
