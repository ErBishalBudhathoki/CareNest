import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import '../../viewmodels/payroll_adjustment_view_model.dart';
import 'payroll_audit_tab.dart';
import 'payroll_new_adjustment_tab.dart';
import 'payroll_benchmark_tab.dart';

/// Org-scoped admin surface for payroll adjustments (audit-trailed bulk pay
/// changes) and NDIA cost-model benchmarking.
///
/// Reached from the admin dashboard's "Payroll Operations" command category.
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
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(payrollAdjustmentViewModelProvider);

    return Scaffold(
      backgroundColor: BauhausDesign.neutral,
      appBar: AppBar(
        title: Text(l10n.payrollAdjustmentsTitle),
        backgroundColor: BauhausDesign.neutral,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: BauhausDesign.primary,
          labelColor: BauhausDesign.primary,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: l10n.payrollTabAudit),
            Tab(text: l10n.payrollTabNew),
            Tab(text: l10n.payrollTabBenchmarks),
          ],
        ),
      ),
      body: Column(
        children: [
          if (state.error != null)
            Material(
              color: BauhausDesign.error.withOpacity(0.15),
              child: ListTile(
                dense: true,
                leading: const Icon(
                  Icons.error_outline_rounded,
                  color: BauhausDesign.error,
                ),
                title: Text(
                  state.error!,
                  style: const TextStyle(color: Colors.white),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: TextButton(
                  onPressed: () {
                    ref.read(payrollAdjustmentViewModelProvider.notifier)
                      ..clearError()
                      ..loadAdjustments();
                  },
                  child: Text(l10n.payrollRetry),
                ),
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
