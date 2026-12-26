import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';

import '../services.dart';
import '../state.dart';
import 'audit_words.dart';
import 'common.dart';
import 'restore.dart';

String formatTime(BuildContext context, int epochMs) {
  final at = DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true).toLocal();
  final l = MaterialLocalizations.of(context);
  return plainDigits('${l.formatShortDate(at)} ${l.formatTimeOfDay(TimeOfDay.fromDateTime(at))}');
}

/// Where phones reach this computer, and how they know it is the right one.
class ServerDetails extends ConsumerWidget {
  const ServerDetails({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final services = ref.watch(servicesProvider).requireValue;
    final server = services.server;
    if (server == null) {
      return services.serverError == null
          ? Text(s.serverStopped)
          : SelectableText(services.serverError!, textDirection: TextDirection.ltr);
    }
    return FutureBuilder(
      future: Services.localAddresses(),
      builder: (context, snapshot) {
        final addresses = snapshot.data;
        if (addresses == null) return const SizedBox(height: 80, child: Waiting());
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (addresses.isEmpty) NoticeBar(s.noNetwork, tone: StatusTone.warning),
          for (final a in addresses) FactRow(s.serverAddress, code('$a:${server.port}')),
          FactRow(s.fingerprint, code(shortFingerprint(server.certificate.fingerprint)), last: true),
        ]);
      },
    );
  }
}

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupState();
}

class _BackupState extends ConsumerState<BackupScreen> {
  var _busy = false;

  Services get _services => ref.read(servicesProvider).requireValue;

  var _round = 0;

  Future<({String folder, List<BackupHistoryData> history})> _load() async => (
        folder: (await _services.backupDirectory()).path,
        history: await _services.backups.history(),
      );

  Future<void> _backUp() async {
    final s = Strings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final result = await _services.backUp(BackupKind.manual);
      messenger.showSnackBar(SnackBar(content: Text(result.fellBack ? s.backupFellBack : s.backupDone)));
    } catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      messenger.showSnackBar(SnackBar(content: Text(s.backupFailed)));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _round++;
        });
      }
    }
  }

  Future<void> _choose() async {
    final path = await getDirectoryPath();
    if (path == null) return;
    await _services.settings.write(AppSettings.backupDirectoryKey, path);
    if (mounted) setState(() => _round++);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final mayRestore = ref.watch(sessionProvider)?.may(Permission.settingsManage) ?? false;
    return DeskPage(
      title: s.navBackup,
      actions: [
        if (mayRestore)
          OutlinedButton.icon(
              onPressed: _busy ? null : () => askToRestore(context),
              icon: const Icon(Icons.restore),
              label: Text(s.restoreTitle)),
        FilledButton.icon(
            onPressed: _busy ? null : _backUp, icon: const Icon(Icons.save_outlined), label: Text(s.backupNow)),
      ],
      child: Loaded<({String folder, List<BackupHistoryData> history})>(
        key: ValueKey(_round),
        load: _load,
        builder: (context, data, _) => Padding(
          padding: pagePadding(context),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.folder_outlined, color: context.k.muted),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.backupFolder, style: context.type.labelMedium),
                      SelectableText(code(data.folder)),
                    ]),
                  ),
                  const SizedBox(width: Space.sm),
                  OutlinedButton(onPressed: _choose, child: Text(s.chooseFolder)),
                ]),
                const SizedBox(height: Space.s),
                Text(s.backupHint, style: context.type.bodySmall),
              ]),
            ),
            const SizedBox(height: Space.m),
            Expanded(
              child: LedgerTable<BackupHistoryData>(
                rows: data.history,
                empty: EmptyState(icon: Icons.save_outlined, message: s.noBackups),
                columns: [
                  Col.text(s.auditWhen, (b) => formatTime(context, b.createdAt), width: 180, flex: 0),
                  Col.text(s.file, (b) => code(b.path.split(RegExp(r'[/\\]')).last), width: 260, flex: 3),
                  Col.text(s.size, (b) => '${(b.sizeBytes / 1024).round()} ${s.kilobytes}',
                      width: 110, flex: 0, numeric: true),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// What was done, by whom and when, and whether the log itself is untouched.
class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditState();
}

class _AuditState extends ConsumerState<AuditScreen> {
  var _search = '';
  (String, StatusTone)? _verdict;

  Future<void> _check() async {
    final s = Strings.of(context);
    final broken = await ref.services.audit.firstBrokenEntry();
    if (!mounted) return;
    setState(() => _verdict = broken == null
        ? (s.auditIntact, StatusTone.success)
        : ('${s.auditBroken} $broken', StatusTone.danger));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final arabic = isArabic(context);
    return DeskPage(
      title: s.navAudit,
      actions: [
        // A copy holds only the latest of the log.
        if (ref.enters) OutlinedButton.icon(
            onPressed: _check, icon: const Icon(Icons.verified_user_outlined), label: Text(s.auditCheck))
      ],
      toolbar: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_verdict case (final text, final tone)) ...[
          NoticeBar(text, tone: tone),
          const SizedBox(height: Space.sm),
        ],
        SearchField(
            label: s.searchAudit,
            clearTooltip: s.clearSearch,
            onChanged: (value) => setState(() => _search = value)),
      ]),
      child: Padding(
        padding: pagePadding(context),
        child: Loaded<List<AuditLine>>(
          key: ValueKey(_search),
          load: () => ref.services.audit.entries(search: _search, actions: auditActionsLike(_search)),
          builder: (context, lines, _) => LedgerTable<AuditLine>(
            rows: lines,
            empty: _search.isEmpty
                ? EmptyState(icon: Icons.history, message: s.noAudit)
                : EmptyState(icon: Icons.search_off, message: s.noMatches),
            columns: [
              Col.text('#', (l) => '${l.entry.seq}', width: 64, flex: 0, muted: true),
              Col.text(s.auditWhen, (l) => formatTime(context, l.entry.at), width: 180, flex: 0),
              Col(
                  s.auditWhat,
                  (context, l) => Text(auditWord(l.entry.action, arabic),
                      style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: l.entry.action.startsWith('security.') ? context.k.bad.ink : null)),
                  width: 220,
                  flex: 3),
              Col.text(s.auditWho, (l) => l.user ?? s.systemUser, width: 140, muted: true),
            ],
          ),
        ),
      ),
    );
  }
}
