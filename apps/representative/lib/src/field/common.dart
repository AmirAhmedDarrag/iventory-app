import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../demo.dart';
import '../place.dart';
import '../rep_controller.dart';
import '../screens.dart';

/// Isolated so numbers and codes keep their order inside Arabic text.
String ltr(String text) => '\u2066$text\u2069';

String money(int piasters) => ltr(formatMoney(piasters));

int? parseMoney(TextEditingController c) => c.text.trim().isEmpty ? 0 : parseHundredths(c.text);

int? parseCount(TextEditingController c) {
  final value = parseHundredths(c.text);
  return value == null || value % 100 != 0 ? null : value ~/ 100;
}

String dateTime(int millis) {
  final at = DateTime.fromMillisecondsSinceEpoch(millis);
  String two(int v) => v.toString().padLeft(2, '0');
  return ltr('${at.year}-${two(at.month)}-${two(at.day)} ${two(at.hour)}:${two(at.minute)}');
}

String fieldErrorText(Strings s, Object error) => switch (error) {
      FieldException(error: FieldError.required, detail: 'cash') => s.enterCash,
      FieldException(error: FieldError.required, detail: 'count') => s.fillCounts,
      FieldException(error: FieldError.required, detail: 'line') => s.incompleteLine,
      FieldException(error: FieldError.invalid, detail: 'submitted') => s.settlementWaiting,
      FieldException(error: FieldError.required) => s.errRequired,
      FieldException(error: FieldError.invalid) => s.errInvalid,
      FieldException(error: FieldError.noPrice) => s.errNoPrice,
      FieldException(error: FieldError.outOfStock, detail: final String product) => '${s.errOutOfStock}: $product',
      FieldException(error: FieldError.outOfStock) => s.errOutOfStock,
      FieldException(error: FieldError.outOfWholeUnits) => s.errOutOfWhole,
      FieldException(error: FieldError.discountLimit) => s.errDiscount,
      FieldException(error: FieldError.belowMinimum) => s.errBelowMinimum,
      FieldException(error: FieldError.creditNotAllowed) => s.errNoCredit,
      FieldException(error: FieldError.creditLimit) => s.errCreditLimit,
      FieldException(error: FieldError.priceNotAllowed) => s.errPriceChange,
      FieldException(error: FieldError.customerNotActive) => s.errCustomerInactive,
      FieldException(error: FieldError.tooMuchReturned) => s.errReturnTooMany,
      FieldException(error: FieldError.notSetUp) => s.errNotSetUp,
      FieldException(error: FieldError.locationOff) => s.errLocationOff,
      FieldException(error: FieldError.locationDenied, detail: 'rough') => s.errLocationRough,
      FieldException(error: FieldError.locationDenied) => s.errLocationDenied,
      FieldException(error: FieldError.locationUnknown) => s.errLocationUnknown,
      _ => errorText(s, error),
    };

/// Reads again whenever something changed on the phone.
class Live<T> extends StatefulWidget {
  const Live(this.controller, {super.key, required this.load, required this.builder});
  final RepController controller;
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;

  @override
  State<Live<T>> createState() => _LiveState<T>();
}

class _LiveState<T> extends State<Live<T>> {
  late Future<T> _future = widget.load();
  late int _seen;

  @override
  void initState() {
    super.initState();
    _seen = widget.controller.revision;
    widget.controller.addListener(_check);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (!mounted || _seen == widget.controller.revision) return;
    _seen = widget.controller.revision;
    reload();
  }

  void reload() {
    setState(() {
      _future = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: Padding(
                    padding: const EdgeInsets.all(Space.m),
                    child: ErrorText(fieldErrorText(Strings.of(context), snapshot.error!))));
          }
          if (!snapshot.hasData) return const Waiting();
          return widget.builder(context, snapshot.data as T);
        },
      );
}

/// A full screen form that stays open, with the reason, when saving fails. The
/// button stays above the keyboard, where a thumb finds it.
class FormScreen extends StatefulWidget {
  const FormScreen(
      {super.key,
      required this.title,
      this.subtitle,
      required this.children,
      required this.onSave,
      this.saveLabel,
      this.summary,
      this.place,
      this.unsaved = false});
  final String title;
  final String? subtitle;
  final List<Widget> Function(BuildContext context, StateSetter setState) children;

  /// What it returns is handed back to whoever opened the form.
  final Future<Object?> Function() onSave;
  final String? saveLabel;

  /// What saving would do, in sight above the button.
  final Widget? summary;

  /// Finds where the phone is. While the location is off or not allowed, the way
  /// to turn it on stands in place of the button that saves.
  final PlaceFinder? place;

  /// Leaving would lose work, so it asks first.
  final bool unsaved;

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> with WidgetsBindingObserver {
  String? _error;
  var _busy = false;

  /// What keeps the phone from saying where it is.
  FieldException? _lost;

  @override
  void initState() {
    super.initState();
    if (widget.place == null) return;
    WidgetsBinding.instance.addObserver(this);
    _look();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from the phone's settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _lost != null) _look();
  }

  Future<void> _look() async {
    FieldException? lost;
    try {
      await widget.place!.check();
      // Begun now, so that saving does not wait for it.
      unawaited(widget.place!.find().then<void>((_) {}, onError: (_) {}));
    } on FieldException catch (e) {
      lost = e;
    }
    if (mounted) setState(() => _lost = lost);
  }

  Future<void> _settle() async {
    await widget.place!.settle(_lost!.error);
    await _look();
  }

  Future<void> _save() async {
    if (_busy) return;
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.onSave();
      if (mounted) Navigator.pop(context, result ?? true);
    } catch (e, stack) {
      final message = fieldErrorText(s, e);
      if (message == s.unexpectedError) {
        FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      }
      if (mounted) {
        final lost = e is FieldException &&
                (e.error == FieldError.locationOff || e.error == FieldError.locationDenied)
            ? e
            : null;
        setState(() {
          _busy = false;
          _lost = lost;
          _error = lost == null ? message : null;
        });
      }
    }
  }

  Future<void> _askToLeave() async {
    final s = Strings.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.discardTitle),
        content: Text(s.discardBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.leave)),
          FilledButton(onPressed: () => Navigator.pop(context, false), child: Text(s.stay)),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // A finished save pops with its result and is never stopped.
        canPop: !widget.unsaved || _busy,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _askToLeave();
        },
        child: Scaffold(
          backgroundColor: context.k.surface,
          appBar: AppBar(
              title: widget.subtitle == null
                  ? Text(widget.title)
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(widget.title, style: context.type.titleMedium),
                      Text(widget.subtitle!, style: context.type.bodySmall),
                    ])),
          body: Column(children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(Space.m),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final child in widget.children(context, setState)) ...[
                    child,
                    const SizedBox(height: Space.m)
                  ],
                ]),
              ),
            ),
            ActionBar(children: [
              if (_error != null) ...[ErrorText(_error), const SizedBox(height: Space.s)],
              if (widget.summary != null) ...[widget.summary!, const SizedBox(height: Space.s)],
              if (_lost case final lost?) ...[
                NoticeBar(fieldErrorText(Strings.of(context), lost),
                    tone: StatusTone.warning, icon: Icons.location_off_outlined),
                const SizedBox(height: Space.s),
                FilledButton.icon(
                    onPressed: _settle,
                    icon: const Icon(Icons.my_location),
                    label: Text(Strings.of(context).turnLocationOn)),
              ] else ...[
                if (_busy && widget.place != null) ...[
                  Text(Strings.of(context).findingPlace,
                      textAlign: TextAlign.center, style: TextStyle(color: context.k.muted)),
                  const SizedBox(height: Space.s),
                ],
                FilledButton(
                    onPressed: _busy ? null : _save, child: Text(widget.saveLabel ?? Strings.of(context).save)),
              ],
            ]),
          ]),
        ),
      );
}

/// What can be done here, at the bottom of the screen.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            color: context.k.surface, border: Border(top: BorderSide(color: context.k.rule))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.sm),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children),
          ),
        ),
      );
}

Future<T?> push<T>(BuildContext context, Widget screen) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: (_) => screen));

TextField input(TextEditingController controller, String label,
        {bool number = false,
        bool phone = false,
        bool autofocus = false,
        String? helper,
        ValueChanged<String>? onChanged}) =>
    TextField(
        controller: controller,
        autofocus: autofocus,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : phone
                ? TextInputType.phone
                : null,
        textDirection: phone ? TextDirection.ltr : null,
        textInputAction: TextInputAction.next,
        onChanged: onChanged,
        decoration: InputDecoration(labelText: label, helperText: helper, helperMaxLines: 2));

/// Short lists open in place, long ones in a list that can be searched.
Widget dropdown<T>(BuildContext context, String label, T? value, Map<T, String> options, ValueChanged<T?> onChanged) {
  final s = Strings.of(context);
  return Picker<T>(
      key: ValueKey(label),
      label: label,
      value: value,
      options: options,
      searchLabel: s.searchShort,
      emptyLabel: s.noMatches,
      onChanged: onChanged);
}

/// A row of a list with a named figure at its end. Unlike a list tile it grows
/// with the phone's text size.
class FigureRow extends StatelessWidget {
  const FigureRow(
      {super.key, this.leading, required this.title, this.subtitle, this.label, this.figure, required this.onTap});
  final Widget? leading, subtitle;
  final String title;
  final String? label, figure;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.sm),
            child: Row(children: [
              if (leading != null) ...[leading!, const SizedBox(width: Space.sm)],
              Expanded(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.type.bodyLarge),
                      if (subtitle != null)
                        DefaultTextStyle.merge(style: context.type.bodySmall, child: subtitle!),
                    ]),
              ),
              if (figure != null) ...[
                const SizedBox(width: Space.sm),
                Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  if (label != null) Text(label!, style: context.type.labelSmall),
                  Text(figure!, style: context.type.titleMedium),
                ]),
              ],
            ]),
          ),
        ),
      );
}

/// Photos are copied into the app's own folder and kept until the desktop has them.
class PhotoPicker extends ConsumerWidget {
  const PhotoPicker(this.paths, {super.key, required this.onChanged});
  final List<String> paths;
  final VoidCallback onChanged;

  Future<void> _add(WidgetRef ref, ImageSource source) async {
    final demo = ref.read(demoProvider);
    final picked = await ImagePicker().pickImage(source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 75);
    if (picked == null) return;
    final folder = demo?.photos ??
        Directory(p.join((await getApplicationSupportDirectory()).path, 'attachments'));
    await folder.create(recursive: true);
    final target = p.join(folder.path, '${DateTime.now().microsecondsSinceEpoch}${p.extension(picked.path)}');
    await File(picked.path).copy(target);
    if (demo != null) await File(picked.path).delete();
    paths.add(target);
    onChanged();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return Wrap(spacing: Space.s, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
      OutlinedButton.icon(
          onPressed: () => _add(ref, ImageSource.camera),
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(s.takePhoto)),
      OutlinedButton.icon(
          onPressed: () => _add(ref, ImageSource.gallery),
          icon: const Icon(Icons.photo_outlined),
          label: Text(s.choosePhoto)),
      for (final path in paths)
        Stack(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(Radii.input),
              child: Image.file(File(path),
                  width: 72,
                  height: 72,
                  cacheWidth: 216,
                  fit: BoxFit.cover,
                  semanticLabel: s.photos,
                  errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined))),
          PositionedDirectional(
            top: 0,
            end: 0,
            child: IconButton.filled(
                style: IconButton.styleFrom(foregroundColor: context.k.onAction),
                tooltip: s.remove,
                iconSize: IconSize.small,
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  paths.remove(path);
                  onChanged();
                  // Not sent yet, so nothing else refers to it.
                  File(path).delete().ignore();
                },
                icon: const Icon(Icons.close)),
          ),
        ]),
    ]);
  }
}
