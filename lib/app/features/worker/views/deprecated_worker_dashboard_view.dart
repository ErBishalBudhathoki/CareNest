import 'package:carenest/app/features/auth/providers/user_provider.dart';
import 'package:carenest/app/features/expenses/views/quick_expense_capture_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/worker/viewmodels/worker_dashboard_viewmodel.dart';
import 'package:carenest/app/features/worker/views/widgets/worker_action_grid.dart';
import 'package:carenest/app/features/worker/views/widgets/worker_shift_card.dart';
import 'package:carenest/app/features/worker/views/widgets/worker_status_card.dart';
import 'package:carenest/app/features/worker/views/worker_shift_history_view.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DeprecatedWorkerDashboardView extends ConsumerWidget {
  const DeprecatedWorkerDashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardState = ref.watch(workerDashboardViewModelProvider);
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;

    void openScanInvoice(BuildContext ctx) {
      final orgId = currentUser?.organizationId ?? '';
      final email = currentUser?.email ?? '';
      if (orgId.isEmpty || email.isEmpty) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(ctx)!.organizationDetailsUnavailable,
            ),
          ),
        );
        return;
      }
      Navigator.push(
        ctx,
        MaterialPageRoute(
          builder: (_) =>
              QuickExpenseCaptureView(adminEmail: email, organizationId: orgId),
        ),
      );
    }

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context)!;
          final t = TerminalTheme.forContext(context);

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: l10n.workerDashboardTitle,
              subtitle: 'LEGACY // V1',
              actions: [
                IconButton(
                  tooltip: 'Scan Invoice',
                  icon: Icon(
                    Icons.document_scanner_outlined,
                    color: t.onPrimary,
                    size: 22,
                  ),
                  onPressed: () => openScanInvoice(context),
                ),
                IconButton(
                  icon: Icon(Icons.refresh, color: t.onPrimary, size: 22),
                  onPressed: () => ref
                      .read(workerDashboardViewModelProvider.notifier)
                      .refresh(),
                ),
              ],
            ),
            body: dashboardState.when(
              loading: () => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: t.lime, strokeWidth: 2.5),
                    const SizedBox(height: 12),
                    Text(
                      'LOADING DASHBOARD...',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ],
                ),
              ),
              error: (err, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TerminalNoticeBanner(
                        message: 'Error: $err',
                        isError: true,
                      ),
                      const SizedBox(height: 14),
                      TerminalActionButton(
                        label: l10n.retryButton,
                        icon: Icons.refresh,
                        onPressed: () => ref
                            .read(workerDashboardViewModelProvider.notifier)
                            .refresh(),
                        expand: false,
                        uppercase: false,
                      ),
                    ],
                  ),
                ),
              ),
              data: (data) => SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  24 + MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TerminalContextBanner(
                      label: 'WORKER PORTAL // LEGACY V1',
                      title: l10n.workerDashboardTitle,
                      subtitle:
                          'Shift telemetry, assigned history, and quick expense capture.',
                      trailing: TerminalStatusChip(
                        label: 'LEGACY',
                        color: t.orange,
                        fontSize: 9.5,
                      ),
                      accent: t.lime,
                    ),
                    const SizedBox(height: 16),

                    // Emergency Banners
                    if (data.activeBroadcasts.isNotEmpty)
                      _buildEmergencyBanners(context, t, data.activeBroadcasts),

                    // Status Card (Clock In/Out)
                    WorkerStatusCard(activeTimer: data.activeTimer),
                    const SizedBox(height: 20),

                    // Next Shift Section
                    TerminalSectionBar(
                      title: l10n.nextShiftCaps,
                      trailing: data.nextShift != null ? 'SCHEDULED' : 'NONE',
                      accent: t.lime,
                    ),
                    const SizedBox(height: 10),
                    if (data.nextShift != null)
                      WorkerShiftCard(shift: data.nextShift!)
                    else
                      _buildEmptyCard(context, t, l10n.noUpcomingShifts),

                    const SizedBox(height: 20),

                    // Past Assigned Shifts Section
                    Row(
                      children: [
                        Expanded(
                          child: TerminalSectionBar(
                            title: 'PAST ASSIGNED SHIFTS',
                            trailing: data.pastAssignedShifts.isNotEmpty
                                ? '${data.pastAssignedShifts.length.toString().padLeft(2, '0')} LOGGED'
                                : null,
                            accent: t.cobalt,
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const WorkerShiftHistoryView(),
                              ),
                            );
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'VIEW ALL',
                            style: t.mono(
                              size: 10.5,
                              weight: FontWeight.w800,
                              color: t.lime,
                              letterSpacing: 0.7,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (data.pastAssignedShifts.isEmpty)
                      _buildEmptyCard(context, t, l10n.noHistorySubtitle)
                    else
                      for (final shift in data.pastAssignedShifts.take(3))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: WorkerShiftCard(shift: shift),
                        ),

                    const SizedBox(height: 20),

                    // Quick Actions
                    TerminalSectionBar(
                      title: l10n.actionsCaps,
                      trailing: '04 MODULES',
                      accent: t.orange,
                    ),
                    const SizedBox(height: 10),
                    TerminalActionButton(
                      label: 'Scan Invoice',
                      icon: Icons.document_scanner_outlined,
                      onPressed: () => openScanInvoice(context),
                      uppercase: false,
                    ),
                    const SizedBox(height: 12),
                    const WorkerActionGrid(),

                    const SizedBox(height: 20),

                    // Recent Expenses
                    TerminalSectionBar(
                      title: l10n.recentExpensesCaps,
                      trailing: data.recentExpenses.isNotEmpty
                          ? '${data.recentExpenses.length.toString().padLeft(2, '0')} RECENT'
                          : null,
                      accent: t.lime,
                    ),
                    const SizedBox(height: 10),
                    if (data.recentExpenses.isEmpty)
                      _buildEmptyCard(context, t, l10n.noRecentExpenses)
                    else
                      for (final e in data.recentExpenses)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: TerminalPanel(
                            color: t.card,
                            borderColor: t.line,
                            borderWidth: 1.5,
                            stripeColor: t.cobalt,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        e.category.toUpperCase(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.display(
                                          size: 13.5,
                                          weight: FontWeight.w800,
                                          color: t.text,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        e.date.toIso8601String().split('T')[0],
                                        style: t
                                            .mono(
                                              size: 10.5,
                                              weight: FontWeight.w500,
                                              color: t.muted,
                                            )
                                            .copyWith(
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '\$${e.amount.toStringAsFixed(2)}',
                                  style: t
                                      .mono(
                                        size: 15,
                                        weight: FontWeight.w800,
                                        color: t.lime,
                                      )
                                      .copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmergencyBanners(
    BuildContext context,
    TerminalThemeContext t,
    List<dynamic> broadcasts,
  ) {
    return Column(
      children: broadcasts.map((b) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: TerminalPanel(
            color: t.error.withValues(alpha: t.isLight ? 0.12 : 0.16),
            borderColor: t.error,
            borderWidth: 1.5,
            stripeColor: t.error,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: t.error, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'EMERGENCY ALERT',
                        style: t.display(
                          size: 15,
                          weight: FontWeight.w800,
                          color: t.error,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TerminalStatusChip(
                      label: 'URGENT',
                      color: t.error,
                      filled: true,
                      showLed: true,
                      fontSize: 9,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  b.message,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w600,
                    color: t.text,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: 'ACKNOWLEDGE',
                  background: t.error,
                  foreground: terminalInkOn(t.error),
                  onPressed: () {
                    // Logic to acknowledge could be added here
                  },
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyCard(
    BuildContext context,
    TerminalThemeContext t,
    String message,
  ) {
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1.5,
      stripeColor: t.muted,
      padding: const EdgeInsets.all(18),
      child: Center(
        child: Text(
          message,
          style: t.mono(
            size: 11.5,
            weight: FontWeight.w600,
            color: t.muted,
            height: 1.35,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
