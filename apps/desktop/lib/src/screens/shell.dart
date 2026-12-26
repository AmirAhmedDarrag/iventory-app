import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import '../state.dart';
import 'approvals_screen.dart';
import 'common.dart';
import 'customers_screen.dart';
import 'dashboard_screen.dart';
import 'devices_screen.dart';
import 'distribution_screen.dart';
import 'excel_screen.dart';
import 'finance_screen.dart';
import 'license_screen.dart';
import 'other_screens.dart';
import 'pages.dart';
import 'product_pages.dart';
import 'products_screen.dart';
import 'quick_actions.dart';
import 'reports_screen.dart';
import 'side_nav.dart';
import 'stock_screen.dart';
import 'tracking_screen.dart';

/// The signed-in application: navigation beside a stack of pages. A trip opened
/// from the list lies on top of it, and the navigation stays in reach.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  final _pages = GlobalKey<NavigatorState>();
  List<Notice> _notices = const [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Phones deliver work while the screens are open.
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _loadNotices());
    _loadNotices();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadNotices() async {
    final actor = ref.read(sessionProvider);
    if (actor == null) return;
    final notices = await ref.services.notices.load(actor);
    if (mounted) setState(() => _notices = notices);
  }

  static Widget _page(DeskPlace place) => switch (place) {
        DeskPlace.dashboard => const DashboardScreen(),
        DeskPlace.purchases => const PurchasesScreen(),
        DeskPlace.sales => const SalesScreen(),
        DeskPlace.approvals => const ApprovalsScreen(),
        DeskPlace.distribution => const DistributionScreen(),
        DeskPlace.stock => const StockScreen(),
        DeskPlace.finance => const FinanceScreen(),
        DeskPlace.movement => const MovementScreen(),
        DeskPlace.valuation => const ValuationScreen(),
        DeskPlace.products => const ProductsScreen(),
        DeskPlace.customers => const CustomersScreen(),
        DeskPlace.reports => const ReportsScreen(),
        DeskPlace.excel => const ExcelScreen(),
        DeskPlace.devices => const DevicesScreen(),
        DeskPlace.backup => const BackupScreen(),
        DeskPlace.audit => const AuditScreen(),
        DeskPlace.license => const LicenseScreen(),
      };

  Route<void> _route(DeskPlace place) =>
      PageRouteBuilder(transitionDuration: Duration.zero, pageBuilder: (_, __, ___) => _page(place));

  @override
  Widget build(BuildContext context) {
    ref.listen(placeProvider, (_, place) {
      _pages.currentState?.pushAndRemoveUntil(_route(place), (_) => false);
      _loadNotices();
    });
    final role = ref.watch(sessionProvider)?.role;
    if (role == null) return const SizedBox.shrink();
    final s = Strings.of(context);
    final places = DeskPlace.values.where((p) => p.openTo(role)).take(9).toList();
    const digits = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
      LogicalKeyboardKey.digit7,
      LogicalKeyboardKey.digit8,
      LogicalKeyboardKey.digit9,
    ];
    final mac = Theme.of(context).platform == TargetPlatform.macOS;
    return CallbackShortcuts(
      bindings: {
        for (final (i, place) in places.indexed)
          SingleActivator(digits[i], meta: mac, control: !mac): () =>
              ref.read(placeProvider.notifier).open(place),
        for (final action in QuickAction.values)
          if (role.permissions.contains(action.permission))
            SingleActivator(action.key): () => action.start(context, ref),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Row(children: [
            SideNav(
                narrow: MediaQuery.sizeOf(context).width < Breakpoints.wide,
                notices: _notices,
                onNoticesOpened: _loadNotices),
            Expanded(
              child: Column(children: [
                ValueListenableBuilder<LicenseStatus>(
                  valueListenable: ref.services.license,
                  builder: (context, status, _) => status.state == LicenseState.valid
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(Space.l, Space.sm, Space.l, 0),
                          child: NoticeBar(licenseStateText(s, status),
                              tone: licenseTone(status.state),
                              action: s.navLicense,
                              onAction: () => ref.read(placeProvider.notifier).open(DeskPlace.license)),
                        ),
                ),
                Expanded(
                  child: Navigator(
                      key: _pages, onGenerateRoute: (_) => _route(ref.read(placeProvider))),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
