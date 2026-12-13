import 'package:drift/drift.dart' show OrderingTerm;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';

import '../services.dart';
import 'restore.dart';
import '../state.dart';

String formatTime(BuildContext context, int epochMs) {
  final at = DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true).toLocal();
  final l = MaterialLocalizations.of(context);
  return '${l.formatShortDate(at)} ${l.formatTimeOfDay(TimeOfDay.fromDateTime(at))}';
}

/// Whether phones can reach this computer, and where.
class ServerCard extends ConsumerWidget {
  const ServerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final services = ref.watch(servicesProvider).requireValue;
    final server = services.server;
    return Card(
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            StatusBadge(
                label: server != null ? s.serverRunning : s.serverStopped,
                tone: server != null ? StatusTone.success : StatusTone.danger),
            if (services.serverError != null) SelectableText(services.serverError!),
            if (server != null) ...[
              const SizedBox(height: Space.s),
              FutureBuilder(
                future: Services.localAddresses(),
                builder: (context, snapshot) {
                  final addresses = snapshot.data;
                  if (addresses == null) return const SizedBox.shrink();
                  if (addresses.isEmpty) return Text(s.noNetwork);
                  return SelectableText(
                      '${s.serverAddress}: ${addresses.map((a) => '\u2066$a:${server.port}\u2069').join('  ')}');
                },
              ),
              SelectableText(
                  '${s.fingerprint}: \u2066${shortFingerprint(server.certificate.fingerprint)}\u2069'),
            ],
          ]),
        ),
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
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choose() async {
    final path = await getDirectoryPath();
    if (path == null) return;
    await _services.settings.write(AppSettings.backupDirectoryKey, path);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FutureBuilder(
      future: _load(),
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) return const Center(child: CircularProgressIndicator());
        return ListView(padding: const EdgeInsets.all(Space.l), children: [
          SelectableText('${s.backupFolder}: \u2066${data.folder}\u2069'),
          const SizedBox(height: Space.m),
          Wrap(spacing: Space.s, runSpacing: Space.s, children: [
            FilledButton.icon(
                onPressed: _busy ? null : _backUp, icon: const Icon(Icons.save), label: Text(s.backupNow)),
            OutlinedButton.icon(
                onPressed: _choose, icon: const Icon(Icons.folder_open), label: Text(s.chooseFolder)),
            if (ref.watch(sessionProvider)!.role.permissions.contains(Permission.settingsManage))
              OutlinedButton.icon(
                  onPressed: _busy ? null : () => askToRestore(context),
                  icon: const Icon(Icons.restore),
                  label: Text(s.restoreTitle)),
          ]),
          const Divider(height: Space.xl),
          if (data.history.isEmpty) EmptyState(icon: Icons.save_outlined, message: s.noBackups),
          for (final b in data.history)
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text(formatTime(context, b.createdAt)),
              subtitle: Text('\u2066${b.path}\u2069'),
              trailing: Text('${(b.sizeBytes / 1024).round()} KB'),
            ),
        ]);
      },
    );
  }
}

class AuditScreen extends ConsumerWidget {
  const AuditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(servicesProvider).requireValue.database;
    final query = database.select(database.auditLogs)
      ..orderBy([(t) => OrderingTerm.desc(t.seq)])
      ..limit(200);
    return FutureBuilder(
      future: query.get(),
      builder: (context, snapshot) {
        final rows = snapshot.data;
        if (rows == null) return const Center(child: CircularProgressIndicator());
        return ListView.builder(
          itemCount: rows.length,
          itemBuilder: (context, i) => ListTile(
            dense: true,
            title: Text('\u2066${rows[i].action}\u2069'),
            trailing: Text(formatTime(context, rows[i].at)),
          ),
        );
      },
    );
  }
}
