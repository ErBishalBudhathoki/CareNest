import 'package:carenest/app/features/leave/models/leave_request_model.dart';
import 'package:carenest/app/features/leave/providers/leave_providers.dart';
import 'package:carenest/app/features/leave/viewmodels/leave_viewmodel.dart';
import 'package:carenest/app/features/leave/views/leave_request_form.dart';
import 'package:carenest/app/features/holiday/views/holiday_list_view.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class _LeaveTrackerViewBody extends ConsumerStatefulWidget {
  final String userEmail;

  const _LeaveTrackerViewBody({required this.userEmail});

  @override
  ConsumerState<_LeaveTrackerViewBody> createState() =>
      _LeaveTrackerViewState();
}

class _LeaveTrackerViewState extends ConsumerState<_LeaveTrackerViewBody> {
  DateTime _forecastTargetDate = DateTime.now().add(const Duration(days: 30));

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final viewModel = ref.read(
        leaveViewModelProvider(widget.userEmail).notifier,
      );
      ref
          .read(leaveViewModelProvider(widget.userEmail).notifier)
          .loadForecast(_forecastTargetDate);
      viewModel.fetchHolidays();
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = ref.watch(leaveViewModelProvider(widget.userEmail));
    final balancesAsync = ref.watch(leaveBalancesProvider(widget.userEmail));
    final requestsAsync = ref.watch(leaveRequestsProvider(widget.userEmail));
    final forecastAsync = ref.watch(leaveForecastProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          l10n.leaveTracker,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primaryFor(context),
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: ref
            .read(leaveViewModelProvider(widget.userEmail).notifier)
            .refresh,
        color: TerminalTheme.primaryFor(context),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(BauhausDesign.space6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── TELEMETRY HERO ──
              balancesAsync.when(
                data: (balances) {
                  final t = TerminalTheme.forContext(context);
                  final total =
                      (balances?.annualLeave ?? 0.0) +
                      (balances?.personalLeave ?? 0.0) +
                      (balances?.sickLeave ?? 0.0) +
                      (balances?.longServiceLeave ?? 0.0);
                  return Container(
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(color: t.line, width: 2),
                      boxShadow: [
                        BoxShadow(color: t.line, offset: const Offset(4, 4)),
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LEAVE TELEMETRY',
                          style: t.mono(
                            size: 11,
                            color: t.muted,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${total.toStringAsFixed(1)} HRS',
                          style: t
                              .mono(size: 32, color: t.lime)
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                height: 1.0,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'TOTAL AVAILABLE ACROSS ALL BALANCE TYPES',
                          style: t.mono(
                            size: 11,
                            color: t.muted,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: BauhausDesign.space6),
              // ── BALANCES ──
              _buildSectionHeader(l10n.currentBalances),
              const SizedBox(height: BauhausDesign.space4),
              balancesAsync.when(
                data: (balances) => Column(
                  children: [
                    _buildBalanceCard(
                      'Annual Leave',
                      balances?.annualLeave ?? 0.0,
                      Icons.beach_access_outlined,
                      TerminalTheme.secondaryFor(context),
                    ),
                    const SizedBox(height: BauhausDesign.space3),
                    _buildBalanceCard(
                      'Personal / Sick Leave',
                      (balances?.personalLeave ?? 0.0) +
                          (balances?.sickLeave ?? 0.0),
                      Icons.healing_outlined,
                      TerminalTheme.tertiaryFor(context),
                    ),
                    const SizedBox(height: BauhausDesign.space3),
                    _buildBalanceCard(
                      'Long Service Leave',
                      balances?.longServiceLeave ?? 0.0,
                      Icons.workspace_premium_outlined,
                      TerminalTheme.errorFor(context),
                    ),
                  ],
                ),
                loading: () => _buildSkeleton(),
                error: (e, _) => _buildErrorCard('Failed to load balances'),
              ),

              const SizedBox(height: BauhausDesign.space8),

              // ── FORECAST ──
              _buildSectionHeader('Forecast'),
              const SizedBox(height: BauhausDesign.space4),
              _buildForecastCard(forecastAsync, viewModel),

              const SizedBox(height: BauhausDesign.space8),

              // ── ACTIONS ──
              _buildSectionHeader('Actions'),
              const SizedBox(height: BauhausDesign.space4),
              // Stacked rather than side by side. Two Expanded buttons at 390
              // wide leave each about 155, and after 24px of padding either
              // side plus the icon and gap only 81px of text room. Both labels
              // were ellipsising. Full width gives 252px, which fits either
              // label on one line with room to spare.
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: BauhausActionButton(
                      text: l10n.newRequestTitle,
                      icon: Icons.add_circle_outline,
                      variant: BauhausActionVariant.primary,
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                LeaveRequestForm(userEmail: widget.userEmail),
                          ),
                        );
                        ref
                            .read(
                              leaveViewModelProvider(widget.userEmail).notifier,
                            )
                            .refresh();
                      },
                      isFullWidth: true,
                    ),
                  ),
                  const SizedBox(height: BauhausDesign.space3),
                  SizedBox(
                    width: double.infinity,
                    child: BauhausActionButton(
                      text: l10n.publicHoliday,
                      icon: Icons.calendar_month_outlined,
                      // neutral, not secondary. secondary resolves to a
                      // surface background with a hazard yellow label, which
                      // is 1.57:1 on the light surface. neutral keeps the dark
                      // label and still reads as secondary next to the filled
                      // primary button above it.
                      variant: BauhausActionVariant.neutral,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => HolidayListView(
                              holidays: viewModel.holidays,
                              readonly: true,
                            ),
                          ),
                        );
                      },
                      isFullWidth: true,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: BauhausDesign.space8),

              // ── HISTORY ──
              _buildSectionHeader(l10n.requestsLabel),
              const SizedBox(height: BauhausDesign.space4),
              requestsAsync.when(
                data: (requests) => _buildHistoryList(requests),
                loading: () => _buildSkeleton(),
                error: (e, _) => _buildErrorCard('Failed to load requests'),
              ),

              const SizedBox(height: BauhausDesign.space4),
            ],
          ),
        ),
      ),
    );
  }

  // ── SECTION HEADER ──

  Widget _buildSectionHeader(String title) {
    return Container(
      padding: const EdgeInsets.only(left: BauhausDesign.space2),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: TerminalTheme.primaryFor(context), width: 4),
        ),
      ),
      child: Text(
        title.toUpperCase(),
        style: TerminalTheme.textTheme(context).headlineSmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  // ── BALANCE CARD ──

  Widget _buildBalanceCard(
    String title,
    double hours,
    IconData icon,
    Color accentColor,
  ) {
    final days = (hours / 7.6).ceil();
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: Theme.of(context).colorScheme.onSurface,
          width: 2,
        ),
        boxShadow: const [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Color accent bar
          Container(
            width: double.infinity,
            height: 4,
            decoration: BoxDecoration(
              color: accentColor,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.onSurface,
                  width: 2,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(icon, color: accentColor, size: 24),
                ),
                const SizedBox(width: BauhausDesign.space4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: BauhausDesign.space1),
                      Text(
                        '$days day${days == 1 ? '' : 's'} available',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      hours.toStringAsFixed(2),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: accentColor,
                      ),
                    ),
                    Text(
                      'HOURS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── FORECAST CARD ──

  Widget _buildForecastCard(
    AsyncValue<Map<String, dynamic>?> forecastAsync,
    LeaveViewModelState viewModel,
  ) {
    final dateStr = DateFormat('dd/MM/yyyy').format(_forecastTargetDate);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: Theme.of(context).colorScheme.onSurface,
          width: 2,
        ),
        boxShadow: const [],
      ),
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.onSurface,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.trending_up,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 20,
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PROJECTED BALANCE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateStr,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              BauhausActionButton(
                text: 'Change',
                isSmall: true,
                variant: BauhausActionVariant.neutral,
                isOutlined: true,
                onPressed: () async {
                  final picked = await showBauhausDatePicker(
                    context: context,
                    initialDate: _forecastTargetDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                  );
                  if (picked != null) {
                    setState(() => _forecastTargetDate = picked);
                    ref
                        .read(leaveViewModelProvider(widget.userEmail).notifier)
                        .loadForecast(_forecastTargetDate);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space4,
              vertical: BauhausDesign.space3,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              border: Border.all(
                color: Theme.of(context).colorScheme.onSurface,
                width: 2,
              ),
            ),
            child: forecastAsync.when(
              data: (data) {
                if (data == null) {
                  return Text(
                    'Select a date to forecast',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  );
                }
                final forecast = (data['forecast'] as num?)?.toDouble() ?? 0.0;
                final days = (forecast / 7.6).ceil();
                return Row(
                  children: [
                    Text(
                      forecast.toStringAsFixed(2),
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HOURS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            letterSpacing: 1,
                          ),
                        ),
                        Text(
                          '≈ $days day${days == 1 ? '' : 's'}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
              loading: () => const SizedBox(
                height: 40,
                child: Center(child: BauhausLoadingState(showMessage: false)),
              ),
              error: (e, _) => Text(
                'Error loading forecast',
                style: TextStyle(color: TerminalTheme.errorFor(context)),
              ),
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            'Based on your start date and standard accrual rates.',
            style: TextStyle(
              fontSize: 11,
              fontStyle: FontStyle.italic,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ── HISTORY LIST ──

  Widget _buildHistoryList(List<LeaveRequest> requests) {
    if (requests.isEmpty) {
      return BauhausEmptyState(
        title: 'No Requests',
        message: 'No leave requests found.',
        icon: Icons.history,
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final req = requests[index];
        return _buildRequestCard(req);
      },
    );
  }

  Widget _buildRequestCard(LeaveRequest req) {
    final isApproved = req.status == 'Approved';
    final isRejected = req.status == 'Rejected';
    final isPending = req.status == 'Pending';

    final Color statusColor = isApproved
        ? TerminalTheme.primaryFor(context)
        : isRejected
        ? TerminalTheme.errorFor(context)
        : isPending
        ? TerminalTheme.tertiaryFor(context)
        : Theme.of(context).colorScheme.outline;

    final String statusLabel = req.status.toUpperCase();
    final Color statusBg = statusColor.withValues(alpha: 0.10);

    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
          boxShadow: const [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: BauhausDesign.space3,
                vertical: BauhausDesign.space2,
              ),
              decoration: BoxDecoration(
                color: statusBg,
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).colorScheme.onSurface,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    req.leaveType,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BauhausDesign.space2,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.onSurface,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: Theme.of(context).colorScheme.surface,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Body
            Padding(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.date_range_outlined,
                        size: 16,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: BauhausDesign.space2),
                      Text(
                        "${DateFormat('dd/MM').format(req.startDate)} — ${DateFormat('dd/MM/yyyy').format(req.endDate)}",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  if (req.reason.isNotEmpty) ...[
                    const SizedBox(height: BauhausDesign.space3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 14,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: BauhausDesign.space2),
                        Expanded(
                          child: Text(
                            req.reason,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── HELPERS ──

  Widget _buildSkeleton() {
    return Container(
      height: 100,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
        ),
      ),
      child: const Center(child: BauhausLoadingState(showMessage: false)),
    );
  }

  Widget _buildErrorCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: TerminalTheme.errorFor(context), width: 2),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: TerminalTheme.errorFor(context),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [LeaveTrackerView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class LeaveTrackerView extends StatelessWidget {
  final String userEmail;

  const LeaveTrackerView({super.key, required this.userEmail});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _LeaveTrackerViewBody(userEmail: userEmail),
    );
  }
}
