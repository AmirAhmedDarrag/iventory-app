import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../rep_controller.dart';
import '../screens.dart';

/// Isolated so numbers and codes keep their order inside Arabic text.
String ltr(String text) => '\u2066$text\u2069';

String money(int piasters) => ltr(formatHundredths(piasters));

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
      FieldException(error: FieldError.required) => s.errRequired,
      FieldException(error: FieldError.invalid) => s.errInvalid,
      FieldException(error: FieldError.noPrice) => s.errNoPrice,
      FieldException(error: FieldError.outOfStock) => s.errOutOfStock,
      FieldException(error: FieldError.discountLimit) => s.errDiscount,
      FieldException(error: FieldError.belowMinimum) => s.errBelowMinimum,
      FieldException(error: FieldError.creditNotAllowed) => s.errNoCredit,
      FieldException(error: FieldError.creditLimit) => s.errCreditLimit,
      FieldException(error: FieldError.priceNotAllowed) => s.errPriceChange,
      FieldException(error: FieldError.customerNotActive) => s.errCustomerInactive,
      FieldException(error: FieldError.tooMuchReturned) => s.errReturnTooMany,
      FieldException(error: FieldError.notSetUp) => s.errNotSetUp,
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
            return Center(child: ErrorText(fieldErrorText(Strings.of(context), snapshot.error!)));
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          return widget.builder(context, snapshot.data as T);
        },
      );
}

/// A full screen form that stays open, with the reason, when saving fails.
class FormScreen extends StatefulWidget {
  const FormScreen(
      {super.key, required this.title, required this.children, required this.onSave, this.saveLabel});
  final String title;
  final List<Widget> Function(BuildContext context, StateSetter setState) children;

  /// What it returns is handed back to whoever opened the form.
  final Future<Object?> Function() onSave;
  final String? saveLabel;

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  String? _error;
  var _busy = false;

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
        setState(() {
          _busy = false;
          _error = message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Space.m),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final child in widget.children(context, setState)) ...[
                    child,
                    const SizedBox(height: Space.m)
                  ],
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                ErrorText(_error),
                FilledButton(
                    onPressed: _busy ? null : _save, child: Text(widget.saveLabel ?? Strings.of(context).save)),
              ]),
            ),
          ]),
        ),
      );
}

Future<T?> push<T>(BuildContext context, Widget screen) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: (_) => screen));

TextField input(TextEditingController controller, String label, {bool number = false, ValueChanged<String>? onChanged}) =>
    TextField(
        controller: controller,
        keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
        textDirection: number ? TextDirection.ltr : null,
        onChanged: onChanged,
        decoration: InputDecoration(labelText: label));

Widget dropdown<T>(String label, T? value, Map<T, String> options, ValueChanged<T?> onChanged) =>
    DropdownButtonFormField<T>(
        key: ValueKey('$label/$value/${options.length}'),
        initialValue: options.containsKey(value) ? value : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final MapEntry(key: k, value: v) in options.entries)
            DropdownMenuItem(value: k, child: Text(v, overflow: TextOverflow.ellipsis))
        ],
        onChanged: onChanged);

/// Photos are copied into the app's own folder and kept until the desktop has them.
class PhotoPicker extends StatelessWidget {
  const PhotoPicker(this.paths, {super.key, required this.onChanged});
  final List<String> paths;
  final VoidCallback onChanged;

  Future<void> _add(BuildContext context, ImageSource source) async {
    final picked = await ImagePicker().pickImage(source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 75);
    if (picked == null) return;
    final support = await getApplicationSupportDirectory();
    final folder = Directory(p.join(support.path, 'attachments'));
    await folder.create(recursive: true);
    final target = p.join(folder.path, '${DateTime.now().microsecondsSinceEpoch}${p.extension(picked.path)}');
    await File(picked.path).copy(target);
    paths.add(target);
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Wrap(spacing: Space.s, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
      OutlinedButton.icon(
          onPressed: () => _add(context, ImageSource.camera),
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(s.takePhoto)),
      OutlinedButton.icon(
          onPressed: () => _add(context, ImageSource.gallery),
          icon: const Icon(Icons.photo_outlined),
          label: Text(s.choosePhoto)),
      if (paths.isNotEmpty) Text('${s.photos}: ${paths.length}'),
    ]);
  }
}
