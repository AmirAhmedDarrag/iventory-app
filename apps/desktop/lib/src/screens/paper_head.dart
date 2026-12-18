import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';

/// The heading for a paper about goods from [warehouse], or about none.
Future<Letterhead> letterheadOf(WidgetRef ref, {String? warehouse}) async {
  final s = Strings.of(ref.context);
  final head = await ref.services.settings.paperHead();
  return Letterhead(
      business: head.business.isEmpty ? s.appName : head.business,
      line: head.line,
      place: head.warehouse && warehouse != null ? '${s.warehouse}: $warehouse' : '',
      logo: head.logo.isEmpty ? null : base64Decode(head.logo));
}

/// Shows the logo and lets another be chosen.
class LogoField extends StatefulWidget {
  const LogoField({super.key, required this.value, required this.onChanged});
  final Uint8List? value;
  final ValueChanged<Uint8List?> onChanged;

  @override
  State<LogoField> createState() => _LogoFieldState();
}

class _LogoFieldState extends State<LogoField> {
  String? _error;

  Future<void> _choose() async {
    final s = Strings.of(context);
    final file = await openFile(acceptedTypeGroups: [
      XTypeGroup(
          label: s.logo,
          extensions: const ['png', 'jpg', 'jpeg'],
          uniformTypeIdentifiers: const ['public.png', 'public.jpeg'])
    ]);
    if (file == null) return;
    try {
      final logo = await fitLogo(await file.readAsBytes());
      if (!mounted) return;
      setState(() => _error = null);
      widget.onChanged(logo);
    } catch (error) {
      if (mounted) setState(() => _error = recordErrorText(s, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(
          width: 112,
          height: 64,
          padding: const EdgeInsets.all(Space.xs),
          // White whatever the theme, as the paper is.
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: context.k.rule),
              borderRadius: BorderRadius.circular(8)),
          child: widget.value == null
              ? const Icon(Icons.image_outlined, color: Colors.black38)
              : Image.memory(widget.value!, fit: BoxFit.contain),
        ),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.logo, style: context.type.titleSmall),
            Text(s.logoHint, style: context.type.bodySmall),
          ]),
        ),
        if (widget.value != null)
          IconButton(
              tooltip: s.removeLogo, onPressed: () => widget.onChanged(null), icon: const Icon(Icons.delete_outline)),
        OutlinedButton(onPressed: _choose, child: Text(s.chooseLogo)),
      ]),
      ErrorText(_error),
    ]);
  }
}

Future<bool> editPaperHead(BuildContext context, WidgetRef ref) async {
  final head = await ref.services.settings.paperHead();
  return context.mounted && await showForm(context, _PaperHeadDialog(head));
}

class _PaperHeadDialog extends ConsumerStatefulWidget {
  const _PaperHeadDialog(this.head);
  final PaperHead head;

  @override
  ConsumerState<_PaperHeadDialog> createState() => _PaperHeadState();
}

class _PaperHeadState extends ConsumerState<_PaperHeadDialog> {
  late final _business = TextEditingController(text: widget.head.business);
  late final _line = TextEditingController(text: widget.head.line);
  late var _logo = widget.head.logo.isEmpty ? null : base64Decode(widget.head.logo);
  late var _warehouse = widget.head.warehouse;

  @override
  void dispose() {
    _business.dispose();
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: s.paperHead,
      width: 520,
      onSave: () => ref.services.officeInvoices.savePaperHead(ref.actor, (
        business: _business.text,
        line: _line.text,
        logo: _logo == null ? '' : base64Encode(_logo!),
        warehouse: _warehouse,
      )),
      children: [
        Text(s.paperHeadHint, style: TextStyle(color: context.k.muted)),
        LogoField(value: _logo, onChanged: (logo) => setState(() => _logo = logo)),
        field(_business, s.businessName),
        field(_line, s.paperLine, helper: s.paperLineHint),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.warehouseOnPaper),
            value: _warehouse,
            onChanged: (v) => setState(() => _warehouse = v)),
      ],
    );
  }
}
