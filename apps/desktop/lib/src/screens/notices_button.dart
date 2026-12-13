import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';
import 'common.dart';

String noticeText(Strings s, Notice notice) {
  final label = switch (notice.kind) {
    NoticeKind.approvals => s.noticeApprovals,
    NoticeKind.conflicts => s.noticeConflicts,
    NoticeKind.devices => s.noticeDevices,
    NoticeKind.lowStock => s.noticeLowStock,
    NoticeKind.expiring => s.noticeExpiring,
    NoticeKind.noBackup => s.noticeNoBackup,
  };
  return notice.kind == NoticeKind.noBackup ? label : '$label: ${notice.count}';
}

/// The bell in the top bar. Looks again every minute and whenever a page is
/// changed, since phones deliver work while the screens are open.
class NoticesButton extends ConsumerStatefulWidget {
  const NoticesButton({super.key, required this.page, required this.onOpen});

  /// The page shown now.
  final int page;
  final ValueChanged<NoticeKind> onOpen;

  @override
  ConsumerState<NoticesButton> createState() => _NoticesState();
}

class _NoticesState extends ConsumerState<NoticesButton> {
  List<Notice> _notices = const [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _load());
    _load();
  }

  @override
  void didUpdateWidget(NoticesButton old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final actor = ref.read(sessionProvider);
    if (actor == null) return;
    final notices = await ref.services.notices.load(actor);
    if (mounted) setState(() => _notices = notices);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return PopupMenuButton<NoticeKind>(
      tooltip: s.notices,
      onOpened: _load,
      onSelected: widget.onOpen,
      icon: Badge(
        isLabelVisible: _notices.isNotEmpty,
        label: Text('${_notices.length}'),
        child: const Icon(Icons.notifications_outlined),
      ),
      itemBuilder: (context) => [
        if (_notices.isEmpty) PopupMenuItem(enabled: false, child: Text(s.noNotices)),
        for (final n in _notices) PopupMenuItem(value: n.kind, child: Text(noticeText(s, n))),
      ],
    );
  }
}
