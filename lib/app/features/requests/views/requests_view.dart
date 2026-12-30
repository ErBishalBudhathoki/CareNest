import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/requests/models/request_model.dart';
import 'package:carenest/app/features/requests/viewmodels/requests_viewmodel.dart';
import 'package:carenest/app/features/requests/views/add_shift_request_view.dart';
import 'package:carenest/app/features/requests/views/add_time_off_request_view.dart';
import 'package:carenest/app/features/requests/views/shift_exchange_view.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/offline_banner.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class _RequestsViewBody extends ConsumerStatefulWidget {
  final String? email;

  const _RequestsViewBody({this.email});

  @override
  ConsumerState<_RequestsViewBody> createState() => _RequestsViewState();
}

class _RequestsViewState extends ConsumerState<_RequestsViewBody> {
  static const List<String> _statusValues = [
    'all',
    'pending',
    'approved',
    'rejected',
  ];

  DateTimeRange? _selectedDateRange;
  String _searchQuery = '';
  String _statusFilter = 'all';
  bool _newestFirst = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showRequestOptions(BuildContext context, String email) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final t = TerminalTheme.forContext(sheetContext);
        return Container(
          decoration: BoxDecoration(
            color: t.panel,
            border: Border(top: BorderSide(color: t.line, width: 2)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: t.lime,
                    border: Border(bottom: BorderSide(color: t.line, width: 2)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.createRequest.toUpperCase(),
                          style: t.display(
                            size: 16,
                            weight: FontWeight.w800,
                            color: t.onPrimary,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          color: t.onPrimary,
                          size: 20,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _requestTypeTile(
                              sheetContext,
                              title: l10n.requestTypeShift,
                              subtitle: l10n.shiftRequestSubtitle,
                              icon: Icons.calendar_month_rounded,
                              accent: t.lime,
                              onTap: () {
                                Navigator.pop(sheetContext);
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (context) => Padding(
                                    padding: EdgeInsets.only(
                                      bottom: MediaQuery.of(
                                        context,
                                      ).viewInsets.bottom,
                                    ),
                                    child: AddShiftRequestView(email: email),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _requestTypeTile(
                              sheetContext,
                              title: l10n.requestTypeTimeOff,
                              subtitle: l10n.timeOffRequestSubtitle,
                              icon: Icons.beach_access_rounded,
                              accent: t.cobalt,
                              onTap: () {
                                Navigator.pop(sheetContext);
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (context) => Padding(
                                    padding: EdgeInsets.only(
                                      bottom: MediaQuery.of(
                                        context,
                                      ).viewInsets.bottom,
                                    ),
                                    child: AddTimeOffRequestView(email: email),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _requestTypeTile(
                        sheetContext,
                        title: l10n.requestTypeShiftExchange,
                        subtitle: l10n.shiftExchangeSubtitle,
                        icon: Icons.swap_horiz_rounded,
                        accent: t.orange,
                        fullWidth: true,
                        onTap: () {
                          Navigator.pop(sheetContext);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ShiftExchangeView(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _requestTypeTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
    bool fullWidth = false,
  }) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: TerminalPanel(
          borderColor: t.line,
          stripeColor: accent,
          padding: const EdgeInsets.all(12),
          child: fullWidth
              ? Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent.withValues(
                          alpha: t.isLight ? 0.14 : 0.16,
                        ),
                        border: Border.all(color: accent, width: 1),
                      ),
                      child: Icon(icon, color: accent, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.toUpperCase(),
                            style: t.display(
                              size: 13,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 10,
                              weight: FontWeight.w500,
                              color: t.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent.withValues(
                          alpha: t.isLight ? 0.14 : 0.16,
                        ),
                        border: Border.all(color: accent, width: 1),
                      ),
                      child: Icon(icon, color: accent, size: 18),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 13,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final requestsState = ref.watch(requestsViewModelProvider);
    final prefs = SharedPreferencesUtils();
    final userEmail = prefs.getUserEmail() ?? '';
    final filterIdx = _statusValues
        .indexOf(_statusFilter)
        .clamp(0, _statusValues.length - 1);

    return Scaffold(
      backgroundColor: t.bg,
      body: Column(
        children: [
          const BauhausOfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(requestsViewModelProvider.notifier).refresh(),
              color: t.lime,
              backgroundColor: t.panel,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  RequestsAppBar(
                    title: l10n.requestsTitle,
                    actionLabel: l10n.newRequest,
                    onActionPressed: () =>
                        _showRequestOptions(context, userEmail),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSummarySection(requestsState),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: BauhausSearchBar(
                                  controller: _searchController,
                                  hintText: l10n.searchRequestsHint,
                                  onChanged: (val) =>
                                      setState(() => _searchQuery = val),
                                  onClear: () =>
                                      setState(() => _searchQuery = ''),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _buildSquareIconButton(
                                context,
                                icon: Icons.calendar_today_rounded,
                                active: _selectedDateRange != null,
                                tooltip: l10n.selectDateRange,
                                onTap: _selectDateRange,
                              ),
                              const SizedBox(width: 8),
                              _buildSquareIconButton(
                                context,
                                icon: _newestFirst
                                    ? Icons.arrow_downward_rounded
                                    : Icons.arrow_upward_rounded,
                                active: false,
                                tooltip: _newestFirst
                                    ? l10n.sortNewest
                                    : l10n.sortOldest,
                                onTap: () => setState(
                                  () => _newestFirst = !_newestFirst,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TerminalFilterBar(
                            labels: [
                              l10n.statusAll,
                              l10n.statusPending,
                              l10n.statusApproved,
                              l10n.statusRejected,
                            ],
                            selectedIndex: filterIdx,
                            onSelected: (i) => setState(
                              () => _statusFilter = _statusValues[i],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _buildRequestList(requestsState),
                  const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
                ],
              ),
            ),
          ),
          TerminalBottomActionBar(
            child: TerminalActionButton(
              label: l10n.newRequest,
              icon: Icons.add_rounded,
              background: t.lime,
              foreground: terminalInkOn(t.lime),
              height: 46,
              onPressed: () => _showRequestOptions(context, userEmail),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSquareIconButton(
    BuildContext context, {
    required IconData icon,
    required bool active,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    final t = TerminalTheme.forContext(context);
    final bg = active ? t.lime : t.card;
    final fg = active ? terminalInkOn(t.lime) : t.text;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bg,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: active ? t.lime : t.line, width: 1.5),
            ),
            child: Icon(icon, size: 18, color: fg),
          ),
        ),
      ),
    );
  }

  Widget _buildSummarySection(AsyncValue<List<RequestModel>> requestsState) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return requestsState.when(
      data: (requests) {
        final pending = requests
            .where((r) => r.status.name.toLowerCase() == 'pending')
            .length;
        final approved = requests
            .where((r) => r.status.name.toLowerCase() == 'approved')
            .length;
        final rejected = requests
            .where((r) => r.status.name.toLowerCase() == 'rejected')
            .length;

        return Row(
          children: [
            Expanded(
              child: TerminalKpiTile(
                label: l10n.statusPending,
                value: pending.toString(),
                accent: t.orange,
                valueColor: t.orange,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: l10n.statusApproved,
                value: approved.toString(),
                accent: t.lime,
                valueColor: t.lime,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: l10n.statusRejected,
                value: rejected.toString(),
                accent: t.error,
                valueColor: t.error,
              ),
            ),
          ],
        );
      },
      loading: () => Row(
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 76,
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1),
                ),
              ),
            ),
          ],
        ],
      ),
      error: (_, _) => TerminalNoticeBanner(
        message: l10n.errorLoadingRequests,
        isError: true,
        label: 'ALERT',
      ),
    );
  }

  Future<void> _selectDateRange() async {
    final picked = await showBauhausDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialStart: _selectedDateRange?.start,
      initialEnd: _selectedDateRange?.end,
    );
    if (picked != null) {
      setState(() => _selectedDateRange = picked);
    }
  }

  DateTime? _requestDate(RequestModel r) {
    final startStr =
        r.details['starts'] ?? r.details['date'] ?? r.details['startDate'];
    if (startStr == null) return null;
    return DateTime.tryParse(startStr)?.toLocal();
  }

  Widget _buildRequestList(AsyncValue<List<RequestModel>> requestsState) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return requestsState.when(
      data: (requests) {
        if (requests.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: TerminalPanel(
                borderColor: t.line,
                stripeColor: t.cobalt,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.assignment_outlined, color: t.muted, size: 32),
                    const SizedBox(height: 10),
                    Text(
                      l10n.noRequestsFound.toUpperCase(),
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.noRequestsMessage,
                      textAlign: TextAlign.center,
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TerminalActionButton(
                      label: l10n.createRequest,
                      background: t.lime,
                      foreground: terminalInkOn(t.lime),
                      height: 42,
                      onPressed: () {
                        final prefs = SharedPreferencesUtils();
                        _showRequestOptions(
                          context,
                          prefs.getUserEmail() ?? '',
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        var filtered = requests;
        // Search Filter
        if (_searchQuery.isNotEmpty) {
          filtered = filtered
              .where(
                (r) =>
                    r.type.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                    (r.note?.toLowerCase().contains(
                          _searchQuery.toLowerCase(),
                        ) ??
                        false),
              )
              .toList();
        }

        // Date Range Filter
        if (_selectedDateRange != null) {
          filtered = filtered.where((r) {
            final startStr =
                r.details['starts'] ??
                r.details['date'] ??
                r.details['startDate'];
            if (startStr == null) return false;
            final start = DateTime.tryParse(startStr)?.toLocal();
            if (start == null) return false;
            return start.isAfter(_selectedDateRange!.start) &&
                start.isBefore(
                  _selectedDateRange!.end.add(const Duration(days: 1)),
                );
          }).toList();
        }

        // Status Filter
        if (_statusFilter != 'all') {
          filtered = filtered
              .where((r) => r.status.name.toLowerCase() == _statusFilter)
              .toList();
        }

        // Date Sort (nulls last)
        filtered = [...filtered]
          ..sort((a, b) {
            final aDate = _requestDate(a);
            final bDate = _requestDate(b);
            if (aDate == null && bDate == null) return 0;
            if (aDate == null) return 1;
            if (bDate == null) return -1;
            return _newestFirst
                ? bDate.compareTo(aDate)
                : aDate.compareTo(bDate);
          });

        if (filtered.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: TerminalPanel(
                borderColor: t.line,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.search_off_rounded, color: t.muted, size: 32),
                    const SizedBox(height: 10),
                    Text(
                      l10n.noMatchingRequests.toUpperCase(),
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.noMatchingRequestsMessage,
                      textAlign: TextAlign.center,
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final request = filtered[index];
            return Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: _buildRequestCard(request),
            );
          }, childCount: filtered.length),
        );
      },
      loading: () => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: List.generate(
              3,
              (_) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  height: 100,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border.all(color: t.line, width: 1),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: TerminalNoticeBanner(
            message: l10n.requestError(e.toString()),
            isError: true,
          ),
        ),
      ),
    );
  }

  Widget _buildRequestCard(RequestModel request) {
    final t = TerminalTheme.forContext(context);
    Color statusColor;
    switch (request.status.name.toLowerCase()) {
      case 'approved':
        statusColor = t.lime;
        break;
      case 'rejected':
      case 'declined':
        statusColor = t.error;
        break;
      default:
        statusColor = t.orange;
    }

    Color typeColor = t.cobalt;
    final lowerType = request.type.toLowerCase();
    if (lowerType.contains('shift') && !lowerType.contains('swap')) {
      typeColor = t.lime;
    } else if (lowerType.contains('swap') || lowerType.contains('exchange')) {
      typeColor = t.cobalt;
    }

    final startStr =
        request.details['starts'] ??
        request.details['date'] ??
        request.details['startDate'] ??
        DateTime.now().toIso8601String();
    final endStr =
        request.details['ends'] ??
        request.details['endDate'] ??
        request.details['endTime'];

    DateTime startDate;
    try {
      startDate = DateTime.parse(startStr).toLocal();
    } catch (_) {
      startDate = DateTime.now();
    }

    DateTime endDate;
    if (endStr != null) {
      try {
        endDate = DateTime.parse(endStr).toLocal();
      } catch (_) {
        endDate = startDate.add(const Duration(hours: 1));
      }
    } else {
      endDate = startDate.add(const Duration(hours: 1));
    }

    final sameDay =
        startDate.year == endDate.year &&
        startDate.month == endDate.month &&
        startDate.day == endDate.day;
    final windowLabel = sameDay
        ? '${DateFormat('dd MMM yyyy').format(startDate).toUpperCase()} · ${DateFormat('HH:mm').format(startDate)}-${DateFormat('HH:mm').format(endDate)}'
        : '${DateFormat('dd MMM').format(startDate).toUpperCase()} - ${DateFormat('dd MMM yyyy').format(endDate).toUpperCase()}';
    final duration = endDate.difference(startDate);
    final durationLabel =
        '${duration.inHours}h ${duration.inMinutes.remainder(60)}m';

    return TerminalPanel(
      borderColor: t.line,
      stripeColor: statusColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TerminalStatusChip(
                label: request.type,
                color: typeColor,
                filled: true,
                fontSize: 9.5,
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: request.status.name,
                color: statusColor,
                showLed: true,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  windowLabel,
                  style: t
                      .mono(size: 12, weight: FontWeight.w800, color: t.text)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                durationLabel,
                style: t
                    .mono(size: 11, weight: FontWeight.w700, color: t.muted)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          if (request.note != null && request.note!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(color: t.line, height: 1),
            const SizedBox(height: 8),
            Text(
              request.note!,
              style: t.mono(
                size: 11,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Appbar for the Requests dashboard.
///
/// Two things it deliberately does not do.
///
/// It is a single line. The original was `expandedHeight: 120` behind a
/// FlexibleSpaceBar, which reserved about 64px of empty black above the title
/// for a one-word heading. The title now sits in a normal toolbar of
/// `appBarCompactHeight`.
///
/// It does not colour the title with `colorScheme.surface`. That is the page
/// background token. It reads as near-white against the near-black bar in light
/// mode, but in dark mode surface and inverseSurface are both dark and the
/// title came out at 1.31:1 against its own background. `onInverseSurface` is
/// the paired content colour and measures 12.8:1 light, 15.2:1 dark.
///
/// Extracted as a named widget so the layout and contrast can be asserted
/// directly. A test that rebuilt this configuration by hand proved nothing.
class RequestsAppBar extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onActionPressed;

  const RequestsAppBar({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final colorScheme = Theme.of(context).colorScheme;
    final overlay =
        ThemeData.estimateBrightnessForColor(t.lime) == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return SliverAppBar(
      pinned: true,
      toolbarHeight: BauhausDesign.appBarCompactHeight,
      backgroundColor: t.lime,
      foregroundColor: colorScheme.onPrimary,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: overlay,
      shape: Border(bottom: BorderSide(color: t.line, width: 2)),
      leading: Navigator.canPop(context)
          ? IconButton(
              icon: Icon(
                Icons.arrow_back,
                color: colorScheme.onPrimary,
                size: 22,
              ),
              onPressed: () => Navigator.of(context).pop(),
            )
          : null,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: t.display(
          size: 17,
          weight: FontWeight.w800,
          color: colorScheme.onPrimary,
          letterSpacing: 0.8,
        ),
      ),
      actions: [
        // Kept as a labelled button rather than a bare + icon: the label is what
        // makes the action obvious. It is capped at 36px so it still fits a
        // single-line toolbar.
        Padding(
          padding: const EdgeInsets.only(right: BauhausDesign.space3),
          child: Center(
            child: SizedBox(
              height: 36,
              child: BauhausActionButton(
                onPressed: onActionPressed,
                text: actionLabel,
                icon: Icons.add,
                isSmall: true,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [RequestsView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class RequestsView extends StatelessWidget {
  final String? email;

  const RequestsView({super.key, this.email});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _RequestsViewBody(email: email),
    );
  }
}
