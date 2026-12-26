import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../phone_link.dart';
import 'common.dart';
import 'other_screens.dart' show formatTime;

/// Why the computer refused something, in the words its own pages use.
String entryRefusalText(Strings s, OfficeEntry e) => switch (e.code) {
      EntryState.rejected => s.rejectedBecause(e.reason ?? ''),
      EntryState.withdrawn => s.entryWithdrawn,
      'missing' => s.errEntryMissing,
      'version' => s.copyVersion,
      final code => switch (refusalOf(code)) {
          final Object known => recordErrorText(s, known),
          null => s.errEntry,
        },
    };

/// Everything entered on this phone and what became of it: waiting for the
/// computer or for whoever approves, on the books, or not, with the reason.
class EntriesScreen extends ConsumerStatefulWidget {
  const EntriesScreen(this.link, {super.key});
  final PhoneLink link;

  static Future<void> open(BuildContext context, PhoneLink link) => Navigator.of(context, rootNavigator: true)
      .push(MaterialPageRoute<void>(builder: (_) => Scaffold(body: SafeArea(child: EntriesScreen(link)))));

  @override
  ConsumerState<EntriesScreen> createState() => _EntriesState();
}

class _EntriesState extends ConsumerState<EntriesScreen> {
  List<OfficeEntry>? _entries;

  @override
  void initState() {
    super.initState();
    widget.link.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.link.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final entries = await widget.link.queue.all();
    if (mounted) setState(() => _entries = entries);
  }

  Future<void> _giveUp(OfficeEntry e) async {
    final s = Strings.of(context);
    final held = e.state == EntryState.held, title = held ? s.withdrawEntry : s.giveUpEntry;
    if (!await confirm(context,
        title: title, body: held ? s.withdrawEntryConfirm : s.giveUpEntryConfirm, action: title)) {
      return;
    }
    if (mounted) await attempt(context, () => widget.link.giveUp(e));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context), entries = _entries, link = widget.link;
    return DeskPage(
      title: s.entriesTitle,
      note: s.entriesHint,
      child: entries == null
          ? const Center(child: CircularProgressIndicator())
          : entries.isEmpty
              ? EmptyState(icon: Icons.cloud_done_outlined, message: s.noEntries)
              : ListView(padding: pagePadding(context), children: [
                  if (link.held) ...[NoticeBar(s.computerTakesNothing, tone: StatusTone.warning), const SizedBox(height: Space.s)],
                  for (final e in entries) _card(s, e),
                ]),
    );
  }

  Widget _card(Strings s, OfficeEntry e) {
    final about = PhoneQueue.aboutOf(e), k = context.k;
    final refused = e.state == EntryState.refused, held = e.state == EntryState.held;
    final clash = refused && refusalOf(e.code) is EntryConflict;
    final (label, tone) = switch (e.state) {
      _ when clash => (s.entryClash, StatusTone.danger),
      _ when e.code == EntryState.rejected => (s.entryRejected, StatusTone.danger),
      _ when e.code == EntryState.withdrawn => (s.entryWithdrawn, StatusTone.neutral),
      EntryState.held => (s.entryHeld, StatusTone.warning),
      EntryState.waiting => (s.entryWaiting, StatusTone.warning),
      EntryState.accepted => (s.entryAccepted, StatusTone.success),
      _ => (s.entryRefused, StatusTone.danger),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: DecoratedBox(
        decoration: BoxDecoration(
            color: k.surface,
            border: Border.all(color: refused ? k.bad.ink : k.rule),
            borderRadius: BorderRadius.circular(Radii.card)),
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(s.entryKind(e.type), style: context.type.titleSmall)),
              StatusBadge(label: label, tone: tone),
            ]),
            const SizedBox(height: Space.xs),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Text([
                if (about.name case final name?) name,
                if (about.number case final number?) code(number),
              ].join(' · '))),
              if (about.amount case final amount?)
                Text(money(amount), style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
            Text(formatTime(context, e.deviceCreatedAt), style: context.type.bodySmall),
            if (refused) ...[
              const SizedBox(height: Space.s),
              Text(entryRefusalText(s, e), style: TextStyle(color: k.bad.ink)),
              const SizedBox(height: Space.xs),
              Wrap(spacing: Space.s, children: [
                // Asking again changes nothing about what somebody decided, or has to.
                if (!clash && !EntryState.ended.contains(e.code)) FilledButton.tonalIcon(
                    onPressed: () => attempt(context, () => widget.link.again(e.opId)),
                    icon: const Icon(Icons.refresh),
                    label: Text(s.sendAgain)),
                TextButton(onPressed: () => _giveUp(e), child: Text(s.giveUpEntry)),
              ]),
            ] else if (held)
              Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(onPressed: () => _giveUp(e), child: Text(s.withdrawEntry))),
          ]),
        ),
      ),
    );
  }
}
