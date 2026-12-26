import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';
import 'common.dart';
import 'other_screens.dart';

/// Chooses a backup, shows what is in it, and replaces the data only after that
/// has been confirmed.
Future<void> askToRestore(BuildContext context) async {
  // Held now: this screen is gone once the restore signs the user out.
  final container = ProviderScope.containerOf(context);
  final chosen = await showDialog<({File file, String passphrase})>(
      context: context, builder: (_) => const _RestoreDialog());
  if (chosen != null) await restoreBackup(container, chosen.file, chosen.passphrase);
}

class _RestoreDialog extends StatefulWidget {
  const _RestoreDialog();

  @override
  State<_RestoreDialog> createState() => _RestoreState();
}

class _RestoreState extends State<_RestoreDialog> {
  final _path = TextEditingController(), _passphrase = TextEditingController();
  BackupContents? _contents;
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _path.dispose();
    _passphrase.dispose();
    super.dispose();
  }

  void _forget() {
    if (_contents != null || _error != null) {
      setState(() {
        _contents = null;
        _error = null;
      });
    }
  }

  Future<void> _browse() async {
    final file = await openFile();
    if (file == null) return;
    _path.text = file.path;
    _forget();
  }

  Future<void> _check() async {
    final s = Strings.of(context);
    setState(() => _busy = true);
    BackupContents? contents;
    String? error;
    try {
      final file = File(_path.text.trim());
      contents = file.existsSync() ? await BackupService.inspect(file, _passphrase.text) : null;
      if (contents == null) error = s.restoreNoFile;
    } on BackupException {
      error = s.restoreBad;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _contents = contents;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final contents = _contents;
    return AppDialog(
      title: Text(s.restoreTitle),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: Space.s),
            TextField(
                key: const ValueKey('restore-path'),
                controller: _path,
                textDirection: TextDirection.ltr,
                onChanged: (_) => _forget(),
                decoration: InputDecoration(
                    labelText: s.restoreFile,
                    suffixIcon: IconButton(
                        tooltip: s.licOpenFile, onPressed: _browse, icon: const Icon(Icons.folder_open)))),
            const SizedBox(height: Space.m),
            PasswordField(
                key: const ValueKey('restore-passphrase'),
                controller: _passphrase,
                label: s.recoveryPassphrase,
                showTooltip: s.showPassword,
                hideTooltip: s.hidePassword,
                onChanged: (_) => _forget()),
            const SizedBox(height: Space.m),
            ErrorText(_error),
            if (contents != null) ...[
              if (contents.createdAt != null)
                FactRow(s.restoreMadeAt, formatTime(context, contents.createdAt!)),
              FactRow(s.navProducts, '${contents.products}'),
              FactRow(s.navCustomers, '${contents.customers}'),
              FactRow(s.restoreInvoices, '${contents.invoices}'),
              FactRow(s.restorePhotos, '${contents.photos}', last: true),
              const SizedBox(height: Space.s),
              NoticeBar(s.restoreWarning, tone: StatusTone.warning),
            ],
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close)),
        if (contents == null)
          FilledButton(onPressed: _busy ? null : _check, child: Text(s.restoreCheck))
        else
          FilledButton(
              onPressed: () =>
                  Navigator.pop(context, (file: File(_path.text.trim()), passphrase: _passphrase.text)),
              child: Text(s.restoreNow)),
      ],
    );
  }
}
