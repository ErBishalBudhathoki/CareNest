import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import '../../viewmodels/payroll_adjustment_view_model.dart';
import 'payroll_audit_tab.dart';
import 'payroll_new_adjustment_tab.dart';
import 'payroll_benchmark_tab.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Org-scoped admin surface for payroll adjustments (audit-trailed bulk pay
/// changes) and NDIA cost-model benchmarking.
///
/// Reached from the admin dashboard Command Desk → "Payroll Adjustments".
/// Every action is org-scoped server-side (x-organization-id + admin role);
/// this screen only renders what the backend returns for the caller's org.
///
/// Design: Bauhaus neo-brutalism per DESIGN.md — theme-aware colorScheme
/// tokens everywhere (light + dark), amber app bar, strip tabs.
class PayrollAdjustmentsView extends ConsumerStatefulWidget {
  final String email;
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;
  final int initialTab;

  const PayrollAdjustmentsView({
    super.key,
    required this.email,
    this.organizationId,
    this.organizationName,
    this.organizationCode,
    this.initialTab = 0,
  });

  @override
  ConsumerState<PayrollAdjustmentsView> createState() =>
      _PayrollAdjustmentsViewState();
}

class _PayrollAdjustmentsViewState extends ConsumerState<PayrollAdjustmentsView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final state = ref.watch(payrollAdjustmentViewModelProvider);

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: Text(
          l10n.payrollAdjustmentsTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: cs.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: TerminalTheme.primary,
        foregroundColor: cs.onPrimary,
        systemOverlayStyle: BauhausDesign.appBarOverlayStyle,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          // Strip tabs: 2px structural border + hard shadow, teal header,
          // accent indicator (same pattern as the expenses screen).
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Container(
              decoration: BoxDecoration(
                color: cs.surface,
                border: Border.all(color: cs.onSurface, width: 2),
                boxShadow: const [BauhausDesign.shadowHardSm],
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: TerminalTheme.secondary,
                  border: Border(
                    bottom: BorderSide(color: cs.onSurface, width: 2),
                  ),
                ),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  labelColor: cs.onSecondary,
                  unselectedLabelColor: cs.onSecondary.withValues(alpha: 0.7),
                  labelStyle: TerminalTheme.textTheme(
                    context,
                  ).labelLarge?.copyWith(fontWeight: FontWeight.w900),
                  unselectedLabelStyle: TerminalTheme.textTheme(
                    context,
                  ).labelLarge?.copyWith(fontWeight: FontWeight.w700),
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: const BoxDecoration(color: TerminalTheme.accent),
                  indicatorPadding: EdgeInsets.zero,
                  dividerHeight: 0,
                  tabs: [
                    Tab(text: l10n.payrollTabAudit),
                    Tab(text: l10n.payrollTabNew),
                    Tab(text: l10n.payrollTabBenchmarks),
                  ],
                ),
              ),
            ),
          ),
          if (state.error != null)
            Container(
              margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.errorContainer,
                border: Border.all(color: cs.onErrorContainer, width: 2),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: cs.onErrorContainer,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.error!,
                      style: TextStyle(
                        color: cs.onErrorContainer,
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      ref.read(payrollAdjustmentViewModelProvider.notifier)
                        ..clearError()
                        ..loadAdjustments();
                    },
                    child: Text(
                      l10n.payrollRetry,
                      style: TextStyle(
                        color: cs.onErrorContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                PayrollAuditTab(),
                PayrollNewAdjustmentTab(),
                PayrollBenchmarkTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
