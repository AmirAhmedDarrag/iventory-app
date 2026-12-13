import 'package:flutter/material.dart';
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

String money(int piasters) => '\u2066${formatHundredths(piasters)}\u2069';

String recordErrorText(Strings s, Object error) => switch (error) {
      RecordException(field: 'invoice_first') => s.errInvoiceFirst,
      RecordException(field: 'undecided') => s.errDecideFirst,
      RecordException(field: 'exceptions') => s.errExceptionsFirst,
      RecordException(field: 'settlement') => s.errNeedsSettlement,
      RecordException(field: final String f) when f.startsWith('explanation:') => s.errExplain,
      RecordException(error: RecordError.required) => s.errRequired,
      RecordException(error: RecordError.duplicate) => s.errDuplicate,
      RecordException(error: RecordError.invalid) => s.errInvalid,
      RecordException(error: RecordError.inUse) => s.errInUse,
      RecordException(error: RecordError.insufficientStock) => s.errStock,
      RecordException(error: RecordError.notFound) => s.errNotOnOrder,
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
    return AlertDialog(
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
    );
  }
}

Future<bool> showForm(BuildContext context, Widget dialog) async =>
    await showDialog<bool>(context: context, builder: (_) => dialog) ?? false;

Widget field(TextEditingController controller, String label, {bool number = false}) => TextField(
    controller: controller,
    keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
    decoration: InputDecoration(labelText: label));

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
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: DropdownButtonFormField<T>(
            key: ValueKey((value, options.length)),
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(labelText: label),
            items: [
              if (noneLabel != null) DropdownMenuItem<T>(child: Text(noneLabel!)),
              for (final MapEntry(key: key, value: text) in options.entries)
                DropdownMenuItem(value: key, child: Text(text, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: onChanged,
          ),
        ),
        if (onAdd != null) IconButton(tooltip: addTooltip, onPressed: onAdd, icon: const Icon(Icons.add)),
      ]);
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
  late Future<T> _future = widget.load();

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text(recordErrorText(Strings.of(context), snapshot.error!)));
          final data = snapshot.data;
          if (data == null) return const Center(child: CircularProgressIndicator());
          return widget.builder(context, data, _reload);
        },
      );
}

/// Scrolls sideways when the window is narrower than the table.
class DataGrid extends StatelessWidget {
  const DataGrid({super.key, required this.columns, required this.rows});
  final List<String> columns;
  final List<List<Widget>> rows;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: box.maxWidth),
            child: DataTable(
              columnSpacing: Space.l,
              columns: [for (final c in columns) DataColumn(label: Text(c))],
              rows: [
                for (final row in rows) DataRow(cells: [for (final cell in row) DataCell(cell)])
              ],
            ),
          ),
        ),
      );
}
