import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../phone.dart';
import 'common.dart';
import 'other_screens.dart';
import 'pages.dart';

/// Opens the Excel page for what the page it stands on is about.
class ExcelButton extends ConsumerWidget {
  const ExcelButton(this.sheets, {super.key});
  final Set<ExcelSheet> sheets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (onPhone || !sheets.any((x) => ref.may(x.permission))) return const SizedBox.shrink();
    return OutlinedButton.icon(
        onPressed: () async {
          final places = ref.read(placeProvider.notifier), place = ref.read(placeProvider);
          final entered = await Navigator.push(
              context, MaterialPageRoute<bool>(builder: (_) => ExcelScreen(chosen: sheets)));
          // The page under it shows what was there before.
          if (entered ?? false) places.open(place);
        },
        icon: const Icon(Icons.table_view_outlined),
        label: Text(Strings.of(context).fromExcel));
  }
}

/// Gives out the example workbook, takes it back filled, shows what is in it,
/// and enters it.
class ExcelScreen extends ConsumerStatefulWidget {
  const ExcelScreen({super.key, this.chosen});

  /// The sheets marked at first; null is all of them.
  final Set<ExcelSheet>? chosen;

  @override
  ConsumerState<ExcelScreen> createState() => ExcelScreenState();
}

class ExcelScreenState extends ConsumerState<ExcelScreen> {
  late final _allowed = ExcelImport.sheetsFor(ref.actor);
  late final _chosen = {
    for (final x in _allowed)
      if (widget.chosen?.contains(x) ?? true) x
  };
  ({String name, Uint8List bytes})? _file;
  ImportReport? _report;
  final _progress = ValueNotifier<double>(0);
  String? _error;
  var _busy = false, _entered = false, _backedUp = false;

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    final s = Strings.of(context), arabic = isArabic(context);
    await saveFile(context, '${s.excelTemplateName}.xlsx',
        ExcelImport.template(_allowed.where(_chosen.contains), arabic: arabic),
        open: true);
  }

  Future<void> _choose() async {
    const types = XTypeGroup(
        label: 'Excel', extensions: ['xlsx'], uniformTypeIdentifiers: ['org.openxmlformats.spreadsheetml.sheet']);
    final file = await openFile(acceptedTypeGroups: const [types]);
    if (file != null) await check(file.name, await file.readAsBytes());
  }

  /// Reads the file and shows what entering it would do.
  Future<void> check(String name, Uint8List bytes) async {
    _file = (name: name, bytes: bytes);
    await _run(() async => _report = await ref.services.excelImport.check(ref.actor, bytes, progress: _advance));
  }

  Future<void> _enter() => _run(() async {
        final services = ref.services, actor = ref.actor;
        // Nothing else here writes so much at once, so there is a way back.
        try {
          await services.backUp(BackupKind.manual);
          _backedUp = true;
        } catch (error, stack) {
          FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
        }
        final report = await services.excelImport.enter(actor, _file!.bytes, progress: _advance);
        _report = report;
        _entered = report.problems.isEmpty;
      });

  void _advance(double done) => _progress.value = done;

  Future<void> _run(Future<void> Function() work) async {
    if (_busy) return;
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _entered = _backedUp = false;
      _progress.value = 0;
    });
    try {
      await work();
    } on FormatException {
      _report = null;
      _error = s.errExcelFile;
    } catch (error, stack) {
      _report = null;
      _error = recordErrorText(s, error);
      if (_error == s.unexpectedError) {
        FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _step(int number, String title, Widget child) => Panel(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
              radius: 16,
              backgroundColor: context.k.action,
              foregroundColor: context.k.onAction,
              child: Text('$number', style: const TextStyle(fontWeight: FontWeight.w700))),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                  padding: const EdgeInsets.only(top: Space.xs, bottom: Space.s),
                  child: Text(title, style: context.type.titleMedium)),
              child,
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context), arabic = isArabic(context);
    final report = _report;
    return PopScope(
      canPop: !_busy && !_entered,
      onPopInvoked: (popped) {
        if (!popped && !_busy) Navigator.pop(context, _entered);
      },
      child: DeskPage(
        title: s.navExcel,
        child: SingleChildScrollView(
          padding: pagePadding(context),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _step(
              1,
              s.excelStep1,
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.excelStep1Hint, style: TextStyle(color: context.k.muted)),
                const SizedBox(height: Space.sm),
                Wrap(spacing: Space.s, runSpacing: Space.s, children: [
                  for (final x in _allowed)
                    FilterChip(
                        label: Text(x.label(arabic)),
                        tooltip: arabic ? x.aboutAr : x.aboutEn,
                        selected: _chosen.contains(x),
                        onSelected: (on) => setState(() => on ? _chosen.add(x) : _chosen.remove(x))),
                ]),
                const SizedBox(height: Space.m),
                OutlinedButton.icon(
                    onPressed: _chosen.isEmpty ? null : _download,
                    icon: const Icon(Icons.download),
                    label: Text(s.excelDownload)),
              ]),
            ),
            const SizedBox(height: Space.m),
            _step(
              2,
              s.excelStep2,
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.excelStep2Hint, style: TextStyle(color: context.k.muted)),
                const SizedBox(height: Space.m),
                Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  FilledButton.icon(
                      onPressed: _busy ? null : _choose,
                      icon: const Icon(Icons.upload_file),
                      label: Text(_file == null ? s.excelChoose : s.excelChooseAgain)),
                  if (_file case final file?) Text(file.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
                if (_busy)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.m),
                    child: ValueListenableBuilder(
                        valueListenable: _progress,
                        builder: (_, done, __) =>
                            LinearProgressIndicator(value: done == 0 ? null : done, semanticsLabel: s.navExcel)),
                  ),
                ErrorText(_error),
              ]),
            ),
            if (report != null && !_busy) ...[
              const SizedBox(height: Space.m),
              _step(3, s.excelStep3, _result(s, arabic, report)),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _result(Strings s, bool arabic, ImportReport report) {
    final (message, tone) = _entered
        ? (_backedUp ? '${s.excelDone} ${s.excelBackedUp}' : s.excelDone, StatusTone.success)
        : report.problems.isNotEmpty
            ? (s.excelProblems(report.problems.length), StatusTone.danger)
            : report.isEmpty
                ? (s.excelEmpty, StatusTone.warning)
                : (s.excelReady, StatusTone.success);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      NoticeBar(message, tone: tone),
      if (report.importedBefore case final at? when !_entered)
        Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: NoticeBar('${s.excelTwice} ${formatTime(context, at.millisecondsSinceEpoch)}',
                tone: StatusTone.warning)),
      for (final note in report.notes)
        Padding(padding: const EdgeInsets.only(top: Space.s), child: NoticeBar(note.of(arabic), tone: StatusTone.warning)),
      const SizedBox(height: Space.m),
      if (report.problems.isNotEmpty)
        LedgerTable<ImportProblem>(
          shrink: true,
          rows: report.problems.take(200).toList(),
          columns: [
            Col.text(s.excelSheet, (p) => p.sheet.label(arabic), width: 170, flex: 2),
            Col.text(s.excelRow, (p) => p.row == null ? '—' : '${p.row}', width: 70, numeric: true),
            Col(s.excelWhy, (_, p) => Text(p.why.of(arabic), maxLines: 3), width: 320, flex: 6),
          ],
        )
      else if (!report.isEmpty)
        LedgerTable<MapEntry<ExcelSheet, ImportCount>>(
          shrink: true,
          rows: report.counts.entries.toList(),
          columns: [
            Col.text(s.excelSheet, (e) => e.key.label(arabic), width: 170, flex: 4),
            Col.text(s.excelAdded, (e) => '${e.value.added}', width: 100, numeric: true),
            Col.text(s.excelUpdated, (e) => e.value.updated == 0 ? '—' : '${e.value.updated}', width: 100, numeric: true),
            Col.text(s.excelSkipped, (e) => e.value.skipped == 0 ? '—' : '${e.value.skipped}', width: 130, numeric: true),
          ],
        ),
      if (report.ready && !_entered)
        Padding(
          padding: const EdgeInsets.only(top: Space.m),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
                onPressed: () async {
                  if (report.importedBefore != null &&
                      !await confirm(context, title: s.excelTwiceTitle, body: s.excelTwiceBody, action: s.excelEnter)) {
                    return;
                  }
                  await _enter();
                },
                icon: const Icon(Icons.playlist_add_check),
                label: Text(s.excelEnter)),
          ),
        ),
    ]);
  }
}
