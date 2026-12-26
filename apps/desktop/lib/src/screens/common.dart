import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../services.dart';
import '../state.dart';

extension Session on WidgetRef {
  Services get services => read(servicesProvider).requireValue;
  Actor get actor => read(sessionProvider)!;
  bool may(Permission permission) => actor.role.permissions.contains(permission);
}

String money(int piasters) => '\u2066${formatMoney(piasters)}\u2069';

/// Codes, numbers and paths keep their own direction inside Arabic text.
String code(Object text) => '\u2066$text\u2069';

bool isArabic(BuildContext context) => Localizations.localeOf(context).languageCode == 'ar';

void say(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Runs [action] and explains a refusal at the foot of the window.
Future<bool> attempt(BuildContext context, Future<void> Function() action) async {
  final s = Strings.of(context);
  try {
    await action();
    return true;
  } catch (error, stack) {
    final message = recordErrorText(s, error);
    if (message == s.unexpectedError) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
    }
    if (context.mounted) say(context, message);
    return false;
  }
}

Future<bool> confirm(BuildContext context, {required String title, required String body, required String action, String? stay}) async =>
    await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text(title),
              content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: Text(body)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: Text(stay ?? Strings.of(context).cancel)),
                FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
              ],
            )) ??
    false;

/// Asks, removes [name], and says whether it is gone or only off the lists.
/// [remove] answers null for what can only be deleted.
Future<bool> removeItem(BuildContext context, String name, Future<Removal?> Function() remove,
    {String? body, String? kept}) async {
  final s = Strings.of(context);
  if (!await confirm(context,
      title: '${s.deleteWord} · $name', body: body ?? s.deleteConfirm, action: s.deleteWord)) {
    return false;
  }
  if (!context.mounted) return false;
  Removal? done;
  if (!await attempt(context, () async => done = await remove())) return false;
  if (context.mounted) say(context, done == Removal.archived ? kept ?? s.archivedInstead : s.deletedDone);
  return true;
}

/// Asks where, writes the file and says so. With [open] it is then shown in the
/// computer's own reader, which is where it is printed from.
Future<void> saveFile(BuildContext context, String name, List<int> bytes, {bool open = false}) async {
  final s = Strings.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final place = await getSaveLocation(suggestedName: name);
  if (place == null) return;
  var message = open ? s.savedOpening : s.saved;
  try {
    await File(place.path).writeAsBytes(bytes, flush: true);
  } catch (error, stack) {
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
    message = s.unexpectedError;
    open = false;
  }
  if (open) {
    try {
      await Process.start(Platform.isWindows ? 'explorer.exe' : 'open', [place.path],
          mode: ProcessStartMode.detached);
    } on ProcessException {
      message = s.saved;
    }
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// Opens the file in the computer's own reader, which is where it is printed from.
Future<void> printFile(BuildContext context, String name, List<int> bytes) async {
  final messenger = ScaffoldMessenger.of(context);
  final s = Strings.of(context);
  try {
    final folder = await Directory(p.join((await getTemporaryDirectory()).path, 'print')).create(recursive: true);
    final file = await File(p.join(folder.path, name)).writeAsBytes(bytes, flush: true);
    await Process.start(Platform.isWindows ? 'explorer.exe' : 'open', [file.path], mode: ProcessStartMode.detached);
  } on Object catch (error, stack) {
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
    messenger.showSnackBar(SnackBar(content: Text(s.unexpectedError)));
  }
}

/// A paper is seen here first. Nothing is saved, sent or printed until one of
/// the buttons is pressed.
Future<void> showPaperPreview(BuildContext context,
    {required String name,
    required List<int> bytes,
    required List<Uint8List> pages,
    String? phone,
    String? text}) {
  final s = Strings.of(context);
  return showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
            title: Text(name.replaceAll('.pdf', '')),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(children: [
                  for (final page in pages)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DecoratedBox(
                            decoration: BoxDecoration(border: Border.all(color: Colors.black26)),
                            child: Image.memory(page, fit: BoxFit.fitWidth))),
                ]),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialog), child: Text(s.close)),
              OutlinedButton.icon(
                  onPressed: () => shareWhatsapp(dialog, name, bytes, phone: phone, text: text),
                  icon: const Icon(Icons.chat_outlined),
                  label: Text(s.shareWhatsapp)),
              OutlinedButton.icon(
                  onPressed: () => saveFile(dialog, name, bytes),
                  icon: const Icon(Icons.save_alt),
                  label: Text(s.savePdf)),
              FilledButton.icon(
                  onPressed: () => printFile(dialog, name, bytes),
                  icon: const Icon(Icons.print_outlined),
                  label: Text(s.printInvoice)),
            ],
          ));
}

/// The international form of a phone number as WhatsApp wants it: digits only,
/// with Egypt's code for a number that begins with a zero.
String? whatsappNumber(String? phone) {
  var digits = (phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  if (digits.startsWith('00')) digits = digits.substring(2);
  if (digits.startsWith('0')) digits = '20${digits.substring(1)}';
  return digits;
}

/// WhatsApp cannot be handed a file from outside, so the PDF is copied to the
/// clipboard and the customer's chat is opened: paste, then send.
Future<void> shareWhatsapp(BuildContext context, String name, List<int> bytes, {String? phone, String? text}) async {
  final s = Strings.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final folder = await Directory(p.join((await getTemporaryDirectory()).path, 'whatsapp')).create(recursive: true);
    final file = await File(p.join(folder.path, name)).writeAsBytes(bytes, flush: true);
    if (Platform.isWindows) {
      // Windows 7 has PowerShell 2, which has no Set-Clipboard.
      final path = file.path.replaceAll("'", "''");
      await Process.run('powershell', [
        '-STA',
        '-NoProfile',
        '-Command',
        "Add-Type -AssemblyName System.Windows.Forms; \$list = New-Object System.Collections.Specialized.StringCollection; "
            "\$list.Add('$path') | Out-Null; [System.Windows.Forms.Clipboard]::SetFileDropList(\$list)"
      ]);
    } else if (Platform.isMacOS) {
      await Process.run('osascript', ['-e', 'set the clipboard to (POSIX file "${file.path}")']);
    }
    final number = whatsappNumber(phone);
    final url = 'https://wa.me/${number ?? ''}${text == null ? '' : '?text=${Uri.encodeComponent(text)}'}';
    await Process.start(Platform.isWindows ? 'rundll32' : 'open', [if (Platform.isWindows) 'url.dll,FileProtocolHandler', url],
        mode: ProcessStartMode.detached);
    messenger.showSnackBar(SnackBar(content: Text(number == null ? s.whatsappNoPhone : s.whatsappPasteHint), duration: const Duration(seconds: 8)));
  } on Object catch (error, stack) {
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
    messenger.showSnackBar(SnackBar(content: Text(s.unexpectedError)));
  }
}

String recordErrorText(Strings s, Object error) => switch (error) {
      RecordException(error: RecordError.inUse, field: 'unit') => s.errUnitInUse,
      RecordException(error: RecordError.inUse, field: 'warehouse') => s.errWarehouseBusy,
      RecordException(error: RecordError.inUse, field: 'supplier') => s.errAlreadySupplier,
      RecordException(field: 'invoice_first') => s.errInvoiceFirst,
      RecordException(field: 'undecided') => s.errDecideFirst,
      RecordException(field: 'exceptions') => s.errExceptionsFirst,
      RecordException(field: 'settlement') => s.errNeedsSettlement,
      RecordException(field: 'balance') => s.errNotEnoughCash,
      RecordException(field: 'minimum') => s.errMinimum,
      RecordException(field: 'credit_limit') => s.errCreditLimit,
      RecordException(field: 'paid') => s.errPaid,
      RecordException(field: 'whole_units') => s.errOutOfWhole,
      FormatException(message: 'logo') => s.errLogo,
      RecordException(field: final String f) when f.startsWith('explanation:') => s.errExplain,
      RecordException(error: RecordError.required) => s.errRequired,
      RecordException(error: RecordError.duplicate) => s.errDuplicate,
      RecordException(error: RecordError.invalid) => s.errInvalid,
      RecordException(error: RecordError.inUse) => s.errInUse,
      RecordException(error: RecordError.insufficientStock) => s.errStock,
      RecordException(error: RecordError.notFound) => s.errNotOnOrder,
      AccountException(:final error) => switch (error) {
          AccountError.usernameTaken => s.usernameTaken,
          AccountError.codeTaken => s.codeTaken,
          AccountError.weakPassword => s.passwordTooShort,
          AccountError.wrongPassword => s.wrongPassword,
          AccountError.invalidInput => s.errRequired,
          AccountError.openTrip => s.errOpenTrip,
          AccountError.ownerExists => s.unexpectedError,
        },
      AccessDenied() => s.errDenied,
      LicenseBlocked(deviceLimit: true) => s.errDeviceLimit,
      LicenseBlocked() => s.errLicense,
      FormatException() => s.errInvalid,
      _ => s.unexpectedError,
    };

/// Parses a typed amount; empty is null.
int? amount(TextEditingController controller) {
  if (controller.text.trim().isEmpty) return null;
  return parseHundredths(controller.text) ?? (throw const FormatException('amount'));
}

/// Parses a typed whole number; empty is null.
int? whole(TextEditingController controller) {
  if (controller.text.trim().isEmpty) return null;
  final value = parseHundredths(controller.text);
  if (value == null || value % 100 != 0) throw const FormatException('number');
  return value ~/ 100;
}

/// A dialog with a form. [onSave] throwing keeps it open and explains why.
class FormDialog extends StatefulWidget {
  const FormDialog(
      {super.key, required this.title, required this.children, required this.onSave, this.saveLabel, this.width = 420});
  final String title;
  final List<Widget> children;
  final Future<void> Function() onSave;
  final String? saveLabel;
  final double width;

  @override
  State<FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<FormDialog> {
  var _busy = false;
  String? _error;

  Future<void> _save() async {
    if (_busy) return;
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave();
      if (mounted) Navigator.pop(context, true);
    } catch (e, stack) {
      final message = recordErrorText(s, e);
      if (message == s.unexpectedError) {
        FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return CallbackShortcuts(bindings: {
      const SingleActivator(LogicalKeyboardKey.enter, control: true): _save,
      const SingleActivator(LogicalKeyboardKey.enter, meta: true): _save,
    }, child: AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: widget.width,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: Space.s),
            for (final child in widget.children) ...[child, const SizedBox(height: Space.m)],
            ErrorText(_error),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
        FilledButton(onPressed: _busy ? null : _save, child: Text(widget.saveLabel ?? s.save)),
      ],
    ));
  }
}

Future<bool> showForm(BuildContext context, Widget dialog) async =>
    await showDialog<bool>(context: context, builder: (_) => dialog) ?? false;

Widget field(TextEditingController controller, String label,
        {bool number = false, String? helper, bool autofocus = false}) =>
    TextField(
    controller: controller,
    autofocus: autofocus,
    keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
    decoration: InputDecoration(labelText: label, helperText: helper));

/// A dropdown with an optional button that creates a new choice.
class Choice<T> extends StatelessWidget {
  const Choice(
      {super.key,
      required this.label,
      required this.value,
      required this.options,
      required this.onChanged,
      this.onAdd,
      this.addTooltip,
      this.noneLabel});
  final String label;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T?> onChanged;
  final VoidCallback? onAdd;
  final String? addTooltip;

  /// Shown as the empty choice, when choosing nothing is allowed.
  final String? noneLabel;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final picker = Picker<T>(
        label: label,
        value: value,
        options: options,
        onChanged: onChanged,
        noneLabel: noneLabel,
        searchLabel: s.searchShort,
        emptyLabel: s.noMatches);
    if (onAdd == null) return picker;
    return Row(children: [
      Expanded(child: picker),
      const SizedBox(width: Space.xs),
      IconButton(tooltip: addTooltip, onPressed: onAdd, icon: const Icon(Icons.add)),
    ]);
  }
}

/// Loads, shows a spinner until then, and lets the child ask for a reload.
class Loaded<T> extends StatefulWidget {
  const Loaded({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, VoidCallback reload) builder;

  @override
  State<Loaded<T>> createState() => _LoadedState<T>();
}

class _LoadedState<T> extends State<Loaded<T>> {
  late Future<T> _future = _load();

  Future<T> _load() async {
    try {
      return await widget.load();
    } catch (error, stack) {
      if (recordErrorText(const Strings(Locale('en')), error) ==
          const Strings(Locale('en')).unexpectedError) {
        FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
      }
      rethrow;
    }
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final s = Strings.of(context);
            return EmptyState(
                icon: Icons.sync_problem,
                message: recordErrorText(s, snapshot.error!),
                action: OutlinedButton(onPressed: _reload, child: Text(s.reload)));
          }
          final data = snapshot.data;
          if (data == null) return const Waiting();
          return widget.builder(context, data, _reload);
        },
      );
}

/// The space around what a page shows.
const pagePadding = EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.l);

/// One page beside the navigation: its name, what can be done here, and its body.
/// Opened on top of another page it begins with a way back.
class DeskPage extends StatelessWidget {
  const DeskPage(
      {super.key, required this.title, this.badge, this.note, this.actions = const [], this.toolbar, required this.child});
  final String title;
  final Widget? badge;

  /// Small print under the title.
  final String? note;
  final List<Widget> actions;

  /// Search and filters, above the body.
  final Widget? toolbar;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
        color: context.k.page,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.sm),
              child: LayoutBuilder(
                builder: (context, box) => Row(children: [
                if (Navigator.canPop(context)) ...[
                  Transform.translate(
                      offset: Offset(Directionality.of(context) == TextDirection.rtl ? 10 : -10, 0),
                      child: const BackButton()),
                ],
                Expanded(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(spacing: Space.sm, crossAxisAlignment: WrapCrossAlignment.center, children: [
                          Semantics(header: true, child: Text(title, style: context.type.headlineSmall)),
                          if (badge != null) badge!,
                        ]),
                        if (note != null) Text(note!, style: context.type.bodySmall),
                      ]),
                ),
                if (actions.isNotEmpty)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * .6),
                    child: Wrap(
                        spacing: Space.s,
                        runSpacing: Space.s,
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: actions),
                  ),
              ])),
            ),
          ),
          if (toolbar != null)
            Padding(padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.m), child: toolbar),
          Expanded(child: child),
        ]),
      );
}

/// A [DeskPage] whose body is several lists under tabs.
class TabbedPage extends StatelessWidget {
  const TabbedPage({super.key, required this.title, this.actions = const [], required this.tabs});
  final String title;
  final List<Widget> actions;
  final List<(String, Widget)> tabs;

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: tabs.length,
        child: DeskPage(
          title: title,
          actions: actions,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l),
              child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [for (final (name, _) in tabs) Tab(text: name, height: 44)]),
            ),
            const SizedBox(height: Space.m),
            // Not a TabBarView: tables scroll sideways inside it, and focus
            // moving to a button could drag it to another tab.
            Expanded(child: Builder(builder: (context) {
              final controller = DefaultTabController.of(context);
              return ListenableBuilder(
                  listenable: controller,
                  builder: (_, __) =>
                      KeyedSubtree(key: ValueKey(controller.index), child: tabs[controller.index].$2));
            })),
          ]),
        ),
      );
}
