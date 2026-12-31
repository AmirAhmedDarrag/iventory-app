import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';

typedef _Data = ({List<Twins> found, Map<String, String> all});

/// Those who seem to be entered twice, to be looked at and joined one by one.
/// Nothing is joined without being asked about.
class TwinsDialog extends ConsumerStatefulWidget {
  const TwinsDialog({super.key});

  @override
  ConsumerState<TwinsDialog> createState() => _TwinsState();
}

class _TwinsState extends ConsumerState<TwinsDialog> {
  var _round = 0;
  String? _first, _second;

  Future<_Data> _load() async {
    final customers = ref.services.customers;
    return (
      found: await customers.duplicates(),
      all: {for (final c in await customers.list()) c.customer.id: '${c.customer.name} · ${code(c.customer.code)}'},
    );
  }

  Future<void> _join(Twins t) async {
    final s = Strings.of(context);
    if (!await confirm(context,
        title: s.joinQuestion(t.kept.name, t.gone.name), body: s.twinsHint, action: s.joinWord)) {
      return;
    }
    if (!mounted) return;
    if (await attempt(context,
        () => ref.services.entering.joinSupplier(ref.actor, customerId: t.kept.id, supplierId: t.gone.id))) {
      setState(() {
        _round++;
        _first = _second = null;
      });
    }
  }

  Future<void> _joinChosen() async {
    Twins? both;
    if (await attempt(context, () async {
          both = await ref.services.customers.twins(_first!, _second!) ??
              (throw const RecordException(RecordError.inUse, 'supplier'));
        }) &&
        mounted) {
      await _join(both!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    String who(Customer c) => [c.name, code(c.code), if (c.phone != null) code(c.phone!)].join('  ·  ');
    return AppDialog(
      title: Text(s.twins),
      content: SizedBox(
        width: 560,
        height: 460,
        child: Loaded<_Data>(
          key: ValueKey(_round),
          load: _load,
          builder: (context, d, _) => ListView(children: [
            Text(s.twinsHint, style: TextStyle(color: context.k.muted)),
            const SizedBox(height: Space.m),
            if (d.found.isEmpty) Text(s.twinsNone),
            for (final t in d.found)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(who(t.kept)),
                subtitle: Text(who(t.gone)),
                trailing: OutlinedButton(onPressed: () => _join(t), child: Text(s.joinWord)),
              ),
            const Divider(height: Space.xl),
            Text(s.twinsOther, style: context.type.titleSmall),
            const SizedBox(height: Space.sm),
            Choice<String>(
                label: s.twinsFirst, value: _first, options: d.all, onChanged: (v) => setState(() => _first = v)),
            const SizedBox(height: Space.sm),
            Choice<String>(
                label: s.twinsSecond, value: _second, options: d.all, onChanged: (v) => setState(() => _second = v)),
            const SizedBox(height: Space.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(
                  onPressed: _first == null || _second == null || _first == _second ? null : _joinChosen,
                  child: Text(s.joinWord)),
            ),
          ]),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
    );
  }
}
