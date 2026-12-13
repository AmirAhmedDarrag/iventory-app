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
          AdminError.weakPassword => 'كلمة السر قصيرة: ٨ حروف للدخول و١٢ لمفتاح التوقيع.',
          AdminError.wrongPassword => 'كلمة السر غلط.',
          AdminError.locked => 'محاولات كتير. استنى شوية.',
          AdminError.noKey => 'اعمل مفتاح التوقيع الأول.',
          AdminError.keyExists => 'المفتاح موجود بالفعل.',
          AdminError.badRequest => 'ده مش طلب تفعيل سليم.',
          AdminError.invalid => 'راجع البيانات.',
          AdminError.notEmpty => 'الاسترجاع بيتم على تطبيق فاضي بس.',
        },
      WrongPassphrase() => 'عبارة مفتاح التوقيع غلط.',
      _ => 'حصل خطأ غير متوقع.',
    };

const typeNames = {
  LicenseType.trial: 'تجريبية (١٤ يوم)',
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
        ? ('منتهية', StatusTone.warning)
        : ('سارية', StatusTone.success);

const _reasons = {
  'new': 'رخصة جديدة',
  'renewal': 'تجديد',
  'modification': 'تعديل',
  'device_transfer': 'نقل لجهاز',
  'revocation': 'إلغاء',
};

String day(int? at) =>
    at == null ? 'بدون نهاية' : DateTime.fromMillisecondsSinceEpoch(at).toIso8601String().substring(0, 10);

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

Widget input(TextEditingController controller, String label,
        {bool secret = false, TextInputType? type, int lines = 1, Key? key}) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: TextField(
          key: key,
          controller: controller,
          obscureText: secret,
          enableSuggestions: !secret,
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

  final _navigator = GlobalKey<NavigatorState>();
  late final AppLifecycleListener _lifecycle;
  DateTime? _hiddenAt;
  bool? _hasAdmin;
  var _signedIn = false;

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
    if (mounted) setState(() => _hasAdmin = has);
  }

  void _lock() {
    widget.store.adminId = null;
    _navigator.currentState?.popUntil((route) => route.isFirst);
    setState(() => _signedIn = false);
  }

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
        home: switch ((_hasAdmin, _signedIn)) {
          (null, _) => const Scaffold(body: Center(child: CircularProgressIndicator())),
          (false, _) => _SetupPage(widget.store, onDone: _entered, onRestored: _load),
          (true, false) => _SignInPage(widget.store, onDone: _entered),
          (true, true) => _HomePage(widget.store, onLock: _lock),
        },
      );
}

class _SetupPage extends StatefulWidget {
  const _SetupPage(this.store, {required this.onDone, required this.onRestored});
  final AdminStore store;
  final VoidCallback onDone;
  final Future<void> Function() onRestored;

  @override
  State<_SetupPage> createState() => _SetupState();
}

class _SetupState extends State<_SetupPage> {
  final _name = TextEditingController(), _password = TextEditingController();
  final _passphrase = TextEditingController();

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
  Widget build(BuildContext context) => FormPage(title: 'إدارة تراخيص خزانتي', children: [
        const Text('حساب صاحب المنتج على هذا الموبايل'),
        input(_name, 'الاسم', key: const ValueKey('name')),
        input(_password, 'كلمة السر', secret: true, key: const ValueKey('password')),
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

class _SignInState extends State<_SignInPage> {
  final _password = TextEditingController();

  Future<void> _signIn() async {
    if (await attempt(context, () => widget.store.signIn(_password.text))) widget.onDone();
  }

  @override
  Widget build(BuildContext context) => FormPage(title: 'إدارة تراخيص خزانتي', children: [
        input(_password, 'كلمة السر', secret: true, key: const ValueKey('password')),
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
  var _search = '';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final customers = await widget.store.customers(_search);
    if (mounted) setState(() => _customers = customers);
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
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('العملاء'), actions: [
          IconButton(
              tooltip: 'مفتاح التوقيع والنسخ',
              icon: const Icon(Icons.key),
              onPressed: () => _open(_KeyPage(widget.store))),
          IconButton(tooltip: 'قفل', icon: const Icon(Icons.lock_outline), onPressed: widget.onLock),
        ]),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: _add, icon: const Icon(Icons.add), label: const Text('عميل جديد')),
        body: ListView(padding: const EdgeInsets.all(Space.m), children: [
          TextField(
              decoration: const InputDecoration(labelText: 'بحث', prefixIcon: Icon(Icons.search)),
              onChanged: (value) {
                _search = value;
                unawaited(_load());
              }),
          if (_customers?.isEmpty ?? false)
            const Padding(padding: EdgeInsets.all(Space.l), child: Text('لا يوجد عملاء')),
          for (final c in _customers ?? const <Customer>[])
            Card(
              child: ListTile(
                title: Text(c.name),
                subtitle: Text([c.businessName, c.phone].whereType<String>().where((v) => v.isNotEmpty).join(' · ')),
                onTap: () => _open(_CustomerPage(widget.store, c)),
              ),
            ),
        ]),
      );
}

class _CustomerDialog extends StatefulWidget {
  const _CustomerDialog(this.store, [this.customer]);
  final AdminStore store;
  final Customer? customer;

  @override
  State<_CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends State<_CustomerDialog> {
  late final _name = TextEditingController(text: widget.customer?.name),
      _business = TextEditingController(text: widget.customer?.businessName),
      _contact = TextEditingController(text: widget.customer?.contactPerson),
      _phone = TextEditingController(text: widget.customer?.phone),
      _email = TextEditingController(text: widget.customer?.email),
      _address = TextEditingController(text: widget.customer?.address),
      _notes = TextEditingController(text: widget.customer?.notes);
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
            input(_phone, 'الموبايل', type: TextInputType.phone),
            input(_email, 'البريد', type: TextInputType.emailAddress),
            input(_address, 'العنوان'),
            input(_notes, 'ملاحظات', lines: 2),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'الحالة'),
              items: [
                for (final MapEntry(:key, :value) in customerStatuses.entries)
                  DropdownMenuItem(value: key, child: Text(value))
              ],
              onChanged: (value) => _status = value!,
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
        body: ListView(padding: const EdgeInsets.all(Space.m), children: [
          if (_licenses.isEmpty) const Text('لا توجد تراخيص'),
          for (final l in _licenses)
            Card(
              child: ListTile(
                title: Text('${typeNames[LicenseType.values.byName(l.licenseType)]} · ${l.maxRepDevices} مندوب'),
                subtitle: Text('تنتهي: ${day(l.expiresAt)} · ${l.platform}'),
                trailing: StatusBadge(label: licenseBadge(l).$1, tone: licenseBadge(l).$2),
                onTap: () => _open(_LicensePage(widget.store, _customer, l.licenseId)),
              ),
            ),
        ]),
      );
}

enum _Change { issue, renew, modify, transfer }

/// Choosing the terms and signing. Issuing and transferring need the desktop's
/// activation request; renewing and modifying keep the same computer.
class _TermsPage extends StatefulWidget {
  const _TermsPage(this.store, this.customer, {this.change = _Change.issue, this.license});
  final AdminStore store;
  final Customer customer;
  final _Change change;
  final LicenseRow? license;

  @override
  State<_TermsPage> createState() => _TermsState();
}

class _TermsState extends State<_TermsPage> {
  final _request = TextEditingController(), _passphrase = TextEditingController();
  late final _devices = TextEditingController(text: '${widget.license?.maxRepDevices ?? 3}');
  late var _type = widget.license == null
      ? LicenseType.annual
      : LicenseType.values.byName(widget.license!.licenseType);
  DateTime? _endsAt;
  ActivationRequest? _read;
  var _busy = false;

  bool get _needsRequest => widget.change == _Change.issue || widget.change == _Change.transfer;

  Future<void> _check() async {
    ActivationRequest? read;
    if (_request.text.trim().isNotEmpty) {
      await attempt(context, () async => read = await widget.store.readRequest(_request.text));
    }
    if (mounted) setState(() => _read = read);
  }

  Future<void> _scan() async {
    final code = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const _ScanPage()));
    if (code == null) return;
    _request.text = code;
    await _check();
  }

  Future<void> _file() async {
    final file = await openFile();
    if (file == null || await file.length() > 64 * 1024) return;
    _request.text = await file.readAsString();
    await _check();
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
      file = _needsRequest
          ? await widget.store.issue(
              customerId: widget.customer.id,
              requestText: _request.text,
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
            if (_needsRequest) ...[
              const Text('طلب التفعيل من جهاز العميل'),
              Wrap(spacing: Space.s, children: [
                OutlinedButton(onPressed: _scan, child: const Text('مسح QR')),
                OutlinedButton(onPressed: _file, child: const Text('فتح ملف')),
              ]),
              TextField(
                  key: const ValueKey('request'),
                  controller: _request,
                  maxLines: 3,
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => _check(),
                  decoration: const InputDecoration(labelText: 'أو الصق الكود')),
              if (_read case final read?)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.computer),
                    title: Text(read.businessName),
                    subtitle: Text('${read.platform} · ${read.appVersion} · ${day(read.requestedAt)}'),
                  ),
                ),
              const Divider(height: Space.l),
            ],
            DropdownButtonFormField<LicenseType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'نوع الرخصة'),
              items: [for (final t in LicenseType.values) DropdownMenuItem(value: t, child: Text(typeNames[t]!))],
              onChanged: (value) => setState(() => _type = value!),
            ),
            if (_type == LicenseType.custom)
              OutlinedButton(
                onPressed: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                      context: context,
                      firstDate: now.add(const Duration(days: 1)),
                      lastDate: DateTime(now.year + 20),
                      initialDate: now.add(const Duration(days: 30)));
                  if (picked != null && mounted) setState(() => _endsAt = picked);
                },
                child: Text(_endsAt == null ? 'اختر تاريخ النهاية' : day(_endsAt!.millisecondsSinceEpoch)),
              ),
            input(_devices, 'عدد موبايلات المندوبين', type: TextInputType.number, key: const ValueKey('devices')),
            input(_passphrase, 'عبارة مفتاح التوقيع', secret: true, key: const ValueKey('passphrase')),
            const SizedBox(height: Space.s),
            FilledButton(onPressed: _busy ? null : _sign, child: Text(_busy ? 'جارٍ التوقيع…' : 'توقيع الرخصة')),
          ]),
        ),
      );
}

/// A signed file, ready to reach the customer.
class FilePage extends StatelessWidget {
  const FilePage(this.file, {super.key});
  final String file;

  Future<void> _share() => SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(utf8.encode(file), mimeType: 'text/plain')],
      fileNameOverrides: const ['khazanti-license.kzlic']));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الملف الموقّع')),
        body: ListView(padding: const EdgeInsets.all(Space.m), children: [
          Center(
            child: Container(
                color: Colors.white,
                padding: const EdgeInsets.all(Space.s),
                child: QrImageView(data: file, size: 280)),
          ),
          const SizedBox(height: Space.m),
          SelectableText(file, key: const ValueKey('signed-file'), maxLines: 4, textDirection: TextDirection.ltr),
          const SizedBox(height: Space.m),
          FilledButton.icon(onPressed: _share, icon: const Icon(Icons.share), label: const Text('إرسال كملف')),
          OutlinedButton.icon(
              onPressed: () => Clipboard.setData(ClipboardData(text: file)),
              icon: const Icon(Icons.copy),
              label: const Text('نسخ الكود')),
        ]),
      );
}

class _LicensePage extends StatefulWidget {
  const _LicensePage(this.store, this.customer, this.licenseId);
  final AdminStore store;
  final Customer customer;
  final String licenseId;

  @override
  State<_LicensePage> createState() => _LicensePageState();
}

class _LicensePageState extends State<_LicensePage> {
  LicenseRow? _license;
  List<Issuance> _history = const [];
  final _reason = TextEditingController(), _passphrase = TextEditingController();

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
            const Text('الإلغاء لا يصل للعميل إلا لما يستورد ملف الإلغاء على جهازه.'),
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
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(Space.m), children: [
              Text(typeNames[LicenseType.values.byName(license.licenseType)]!,
                  style: Theme.of(context).textTheme.titleLarge),
              Text('تنتهي: ${day(license.expiresAt)}'),
              Text('موبايلات المندوبين: ${license.maxRepDevices}'),
              StatusBadge(label: licenseBadge(license).$1, tone: licenseBadge(license).$2),
              const SizedBox(height: Space.s),
              Wrap(spacing: Space.s, runSpacing: Space.s, children: [
                FilledButton(onPressed: () => _change(_Change.renew), child: const Text('تجديد')),
                OutlinedButton(onPressed: () => _change(_Change.modify), child: const Text('تعديل')),
                OutlinedButton(onPressed: () => _change(_Change.transfer), child: const Text('نقل لجهاز')),
                if (license.status != 'revoked')
                  TextButton(onPressed: _revoke, child: const Text('إلغاء الرخصة')),
              ]),
              const Divider(height: Space.l),
              const Text('السجل'),
              for (final entry in _history)
                ListTile(
                  title: Text(_reasons[entry.reason]!),
                  subtitle: Text([day(entry.issuedAt), ?entry.note].join(' · ')),
                  trailing: const Icon(Icons.qr_code),
                  onTap: () => push(context, FilePage(entry.file)),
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

class _KeyPageState extends State<_KeyPage> {
  final _passphrase = TextEditingController(), _again = TextEditingController();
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
          fileNameOverrides: ['khazanti-admin-${day(DateTime.now().millisecondsSinceEpoch)}.kzadmin']));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مفتاح التوقيع')),
        body: !_loaded
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(Space.m), children: [
                if (_buildValue == null) ...[
                  const Text('المفتاح ده بيوقّع كل الرخص. لو ضاع هو وعبارته، مش هتقدر تصدر أو تجدد '
                      'رخص للنسخ الموجودة.'),
                  input(_passphrase, 'عبارة المفتاح (١٢ حرف على الأقل)', secret: true, key: const ValueKey('new-passphrase')),
                  input(_again, 'أعد كتابتها', secret: true, key: const ValueKey('new-passphrase-again')),
                  FilledButton(onPressed: _busy ? null : _create, child: const Text('إنشاء المفتاح')),
                ] else ...[
                  const StatusBadge(label: 'المفتاح موجود', tone: StatusTone.success),
                  const SizedBox(height: Space.m),
                  const Text('قيمة البناء لنسخة الديسكتوب (عامة، ليست سرية):'),
                  SelectableText('LICENSE_KEYS=$_buildValue',
                      key: const ValueKey('build-value'), textDirection: TextDirection.ltr),
                  TextButton.icon(
                      onPressed: () => Clipboard.setData(ClipboardData(text: 'LICENSE_KEYS=$_buildValue')),
                      icon: const Icon(Icons.copy),
                      label: const Text('نسخ')),
                  const Divider(height: Space.xl),
                  const Text('خد نسخة احتياطية بعد إنشاء المفتاح وبعد كل رخصة، واحفظها خارج الموبايل.'),
                  input(_passphrase, 'عبارة المفتاح', secret: true),
                  FilledButton(onPressed: _backup, child: const Text('نسخة احتياطية')),
                ],
              ]),
      );
}

class _ScanPage extends StatefulWidget {
  const _ScanPage();

  @override
  State<_ScanPage> createState() => _ScanState();
}

class _ScanState extends State<_ScanPage> {
  var _done = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مسح طلب التفعيل')),
        body: MobileScanner(onDetect: (capture) {
          final value = capture.barcodes.firstOrNull?.rawValue;
          if (_done || value == null || !value.startsWith(requestPrefix)) return;
          _done = true;
          Navigator.pop(context, value);
        }),
      );
}
