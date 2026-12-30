import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../viewmodels/payroll_adjustment_view_model.dart';
import 'payroll_audit_tab.dart';
import 'payroll_benchmark_tab.dart';
import 'payroll_new_adjustment_tab.dart';

/// Org-scoped admin surface for payroll adjustments (audit-trailed bulk pay
/// changes) and NDIA cost-model benchmarking.
///
/// Reached from the admin dashboard Command Desk -> "Payroll Adjustments".
/// Every action is org-scoped server-side (x-organization-id + admin role);
/// this screen only renders what the backend returns for the caller's org.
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
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(payrollAdjustmentViewModelProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.payrollAdjustmentsTitle,
        subtitle: widget.organizationName,
        actions: [
          IconButton(
            tooltip: l10n.payrollRetry,
            icon: Icon(Icons.refresh_sharp, color: t.onPrimary, size: 22),
            onPressed: () {
              final notifier = ref.read(
                payrollAdjustmentViewModelProvider.notifier,
              );
              notifier.loadAdjustments();
              if (_tabController.index == 2) {
                notifier.loadBenchmark();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: t.panel,
              border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: false,
              labelColor: t.onPrimary,
              unselectedLabelColor: t.muted,
              labelStyle: t.mono(
                size: 11,
                weight: FontWeight.w800,
                letterSpacing: 0.9,
              ),
              unselectedLabelStyle: t.mono(
                size: 11,
                weight: FontWeight.w700,
                letterSpacing: 0.9,
              ),
              labelPadding: EdgeInsets.zero,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(color: t.lime),
              indicatorPadding: EdgeInsets.zero,
              dividerHeight: 0,
              tabs: [
                _terminalTab(t, l10n.payrollTabAudit, hasRightBorder: true),
                _terminalTab(t, l10n.payrollTabNew, hasRightBorder: true),
                _terminalTab(
                  t,
                  l10n.payrollTabBenchmarks,
                  hasRightBorder: false,
                ),
              ],
            ),
          ),
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TerminalNoticeBanner(message: state.error!, isError: true),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TerminalActionButton(
                      label: l10n.payrollRetry,
                      icon: Icons.refresh_sharp,
                      outlined: true,
                      expand: false,
                      height: 36,
                      borderColor: t.error,
                      foreground: t.error,
                      onPressed: () {
                        ref.read(payrollAdjustmentViewModelProvider.notifier)
                          ..clearError()
                          ..loadAdjustments();
                      },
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

  Widget _terminalTab(
    TerminalThemeContext t,
    String label, {
    required bool hasRightBorder,
  }) {
    return Container(
      height: 44,
      alignment: Alignment.center,
      decoration: hasRightBorder
          ? BoxDecoration(
              border: Border(right: BorderSide(color: t.line, width: 1)),
            )
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        label.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
