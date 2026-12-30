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
import 'link_screens.dart';
import 'other_screens.dart';
import 'pages.dart';
import 'parked.dart';
import 'phone_nav.dart';
import 'product_pages.dart';
import 'products_screen.dart';
import 'quick_actions.dart';
import 'reports_screen.dart';
import 'side_nav.dart';
import 'stock_screen.dart';
import 'tracking_screen.dart';
import 'users_screen.dart';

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
    _arrived.addListener(_onArrived);
  }

  late final _arrived = ref.services.arrived;

  /// Someone's phone entered something here: the page that is open may not show it.
  void _onArrived() {
    final arrival = _arrived.value;
    if (!mounted || arrival == null) return;
    _loadNotices();
    final held = ref.may(Permission.approvalsDecide) ? arrival.held + arrival.refused : 0;
    if (arrival.accepted + held == 0) return;
    // Not over an invoice being typed, whose buttons it would cover. What is
    // opened after it reads the data again anyway.
    if (!(ModalRoute.of(context)?.isCurrent ?? true) || (_pages.currentState?.canPop() ?? false)) return;
    final s = Strings.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(held > 0
              ? s.entriesArrivedHeld(arrival.name, held)
              : s.entriesArrived(arrival.name, arrival.accepted)),
          action: SnackBarAction(
              label: s.showNew,
              onPressed: () => ref
                  .read(placeProvider.notifier)
                  .open(held > 0 ? DeskPlace.approvals : ref.read(placeProvider)))));
  }

  @override
  void dispose() {
    _arrived.removeListener(_onArrived);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadNotices() async {
    final actor = ref.read(sessionProvider);
    if (actor == null) return;
    final notices = await ref.services.noticesFor(actor);
    if (mounted) setState(() => _notices = notices);
  }

  /// Wherever it was asked from, a place opens only to someone who may see it.
  Widget _page(DeskPlace place) => switch (place) {
        final p when !p.openTo(ref.actor) => const DashboardScreen(),
        DeskPlace.dashboard => const DashboardScreen(),
        DeskPlace.overview => const OverviewScreen(),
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
        DeskPlace.users => const UsersScreen(),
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
    final actor = ref.watch(sessionProvider);
    if (actor == null) return const SizedBox.shrink();
    final s = Strings.of(context);
    final places = DeskPlace.values.where((p) => p.openTo(actor)).take(9).toList();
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
          if (ref.may(action.permission))
            SingleActivator(action.key): () => action.start(context, ref),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          bottomNavigationBar:
              context.narrow ? PhoneNav(notices: _notices, onNoticesOpened: _loadNotices) : null,
          body: _back(Row(children: [
            if (!context.narrow) SideNav(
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
                if (ref.services.link case final link?) CopyBar(link),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    // The bar above already stands clear of the phone's own.
                    removeTop: ref.services.viewOnly,
                    child: Navigator(
                        key: _pages, onGenerateRoute: (_) => _route(ref.read(placeProvider))),
                  ),
                ),
                const ParkedBar(),
              ]),
            ),
          ])),
        ),
      ),
    );
  }

  /// The phone's back button: out of a page opened on another, then to the first
  /// page, and only then out of the application.
  Widget _back(Widget child) => PopScope(
        canPop: false,
        onPopInvoked: (done) {
          if (done) return;
          final pages = _pages.currentState;
          if (pages != null && pages.canPop()) {
            pages.maybePop();
          } else if (ref.read(placeProvider) != DeskPlace.dashboard) {
            ref.read(placeProvider.notifier).open(DeskPlace.dashboard);
          } else {
            SystemNavigator.pop();
          }
        },
        child: child,
      );
}
