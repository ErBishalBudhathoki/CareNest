import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/assignment_list/viewmodels/assignment_list_viewmodel.dart';
import 'package:carenest/app/features/assignment_list/views/edit_assignment_view.dart';
import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class AssignmentListView extends ConsumerStatefulWidget {
  final String userEmail;
  final String organizationId;

  const AssignmentListView({
    super.key,
    required this.userEmail,
    required this.organizationId,
  });

  @override
  ConsumerState<AssignmentListView> createState() => _AssignmentListViewState();
}

class _AssignmentListViewState extends ConsumerState<AssignmentListView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedFilterIndex = 0; // 0 = ALL, 1 = ACTIVE, 2 = SIL

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(assignmentListViewModelProvider.notifier)
          .loadOrganizationAssignments(widget.organizationId);
    });

    _searchController.addListener(() {
      final query = _searchController.text.trim();
      if (query != _searchQuery) {
        setState(() {
          _searchQuery = query;
        });
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isCompleted(Map<String, dynamic> assignment) {
    final status = (assignment['status'] ?? '').toString().toLowerCase();
    return status == 'completed' ||
        status == 'inactive' ||
        status == 'archived';
  }

  List<Map<String, dynamic>> _getFilteredAssignments(
    List<Map<String, dynamic>> assignments,
  ) {
    final tabFiltered = switch (_selectedFilterIndex) {
      1 => assignments.where((a) => !_isCompleted(a)).toList(),
      2 => assignments.where((a) => a['silContext'] != null).toList(),
      _ => assignments,
    };

    if (_searchQuery.isEmpty) return tabFiltered;

    final query = _searchQuery.toLowerCase();
    return tabFiltered.where((assignment) {
      final userEmail = (assignment['userEmail'] ?? '')
          .toString()
          .toLowerCase();
      final clientEmail = (assignment['clientEmail'] ?? '')
          .toString()
          .toLowerCase();
      final employeeName =
          (assignment['employeeName'] ?? assignment['userName'] ?? '')
              .toString()
              .toLowerCase();
      final clientName = (assignment['clientName'] ?? '')
          .toString()
          .toLowerCase();
      final assignmentId = (assignment['_id'] ?? '').toString().toLowerCase();

      final scheduleArray = assignment['schedule'] as List<dynamic>? ?? [];
      final scheduleText = scheduleArray
          .map(
            (item) =>
                '${item['date'] ?? ''} ${item['startTime'] ?? ''} ${item['endTime'] ?? ''}',
          )
          .join(' ')
          .toLowerCase();

      return employeeName.contains(query) ||
          clientName.contains(query) ||
          userEmail.contains(query) ||
          clientEmail.contains(query) ||
          assignmentId.contains(query) ||
          scheduleText.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(assignmentListViewModelProvider);
    final viewModel = ref.read(assignmentListViewModelProvider.notifier);
    final filteredAssignments = _getFilteredAssignments(state.assignments);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.assignmentList.toUpperCase(),
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: () =>
                viewModel.refreshAssignments(widget.organizationId),
            tooltip: l10n.retryButton,
            icon: Icon(Icons.refresh, color: t.onPrimary, size: 22),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildHeaderControls(state, viewModel, filteredAssignments.length),
          Expanded(child: _buildBody(state, viewModel, filteredAssignments)),
        ],
      ),
    );
  }

  Widget _buildHeaderControls(
    AssignmentListState state,
    AssignmentListViewModel viewModel,
    int filteredCount,
  ) {
    final t = TerminalTheme.forContext(context);
    final activeCount = state.assignments.where((a) => !_isCompleted(a)).length;
    final silCount = state.assignments
        .where((a) => a['silContext'] != null)
        .length;
    final totalHours = viewModel.getTotalHours().toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TerminalKpiTile(
                  label: 'ACTIVE',
                  value: '$activeCount',
                  accent: t.lime,
                  valueColor: t.lime,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: 'HOURS',
                  value: totalHours,
                  accent: t.line,
                  valueColor: t.text,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: _searchQuery.isNotEmpty ? 'FILTERED' : 'SIL LINKED',
                  value: _searchQuery.isNotEmpty
                      ? '$filteredCount'
                      : '$silCount',
                  accent: t.orange,
                  valueColor: t.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TerminalFilterBar(
            labels: const ['ALL', 'ACTIVE', 'SIL'],
            selectedIndex: _selectedFilterIndex,
            onSelected: (index) => setState(() => _selectedFilterIndex = index),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
            decoration: InputDecoration(
              filled: true,
              fillColor: t.bg,
              hintText: 'SEARCH EMPLOYEE, PARTICIPANT, OR DATE...',
              hintStyle: t.mono(
                size: 11,
                weight: FontWeight.w600,
                color: t.muted,
                letterSpacing: 0.5,
              ),
              prefixIcon: Icon(Icons.search, color: t.muted, size: 18),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () => _searchController.clear(),
                      icon: Icon(Icons.close, color: t.muted, size: 18),
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: t.line, width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: t.line, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: t.lime, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    AssignmentListState state,
    AssignmentListViewModel viewModel,
    List<Map<String, dynamic>> filteredAssignments,
  ) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    if (state.isLoading) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }

    if (state.errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TerminalPanel(
            borderColor: t.error,
            stripeColor: t.error,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TerminalStatusChip(
                  label: 'ERROR',
                  color: t.error,
                  filled: true,
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.errorLoadingAssignments.toUpperCase(),
                  style: t.display(size: 16, weight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  state.errorMessage,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: l10n.retryButton,
                  icon: Icons.refresh,
                  onPressed: () => viewModel.loadOrganizationAssignments(
                    widget.organizationId,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.assignments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TerminalPanel(
            borderColor: t.line,
            stripeColor: t.cobalt,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.assignment_outlined, color: t.cobalt, size: 32),
                const SizedBox(height: 10),
                Text(
                  l10n.noAssignmentsFound.toUpperCase(),
                  style: t.display(size: 16, weight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.noAssignmentsMessage,
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: l10n.retryButton,
                  icon: Icons.refresh,
                  onPressed: () => viewModel.loadOrganizationAssignments(
                    widget.organizationId,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (filteredAssignments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TerminalPanel(
            borderColor: t.line,
            stripeColor: t.orange,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.search_off, color: t.orange, size: 30),
                const SizedBox(height: 10),
                Text(
                  'NO MATCHING ASSIGNMENTS',
                  style: t.display(size: 15, weight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Try a different filter or search query.',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: 'CLEAR FILTERS',
                  outlined: true,
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _selectedFilterIndex = 0);
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: t.lime,
      onRefresh: () => viewModel.refreshAssignments(widget.organizationId),
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: filteredAssignments.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final assignment = filteredAssignments[index];
          return _buildAssignmentCard(assignment, context);
        },
      ),
    );
  }

  Widget _buildAssignmentCard(
    Map<String, dynamic> assignment,
    BuildContext context,
  ) {
    try {
      return EnhancedAssignmentCard(
        assignment: assignment,
        onEdit: () => _showEditDialog(context, assignment),
      );
    } catch (e, stackTrace) {
      debugPrint('Error building assignment card: $e\n$stackTrace');
      return TerminalNoticeBanner(
        isError: true,
        message: 'Error displaying assignment: $e',
      );
    }
  }

  void _showEditDialog(BuildContext context, Map<String, dynamic> assignment) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditAssignmentView(
          assignment: assignment,
          organizationId: widget.organizationId,
        ),
      ),
    );
  }
}

class EnhancedAssignmentCard extends ConsumerStatefulWidget {
  final Map<String, dynamic> assignment;
  final VoidCallback onEdit;

  const EnhancedAssignmentCard({
    super.key,
    required this.assignment,
    required this.onEdit,
  });

  @override
  ConsumerState<EnhancedAssignmentCard> createState() =>
      _EnhancedAssignmentCardState();
}

class _EnhancedAssignmentCardState
    extends ConsumerState<EnhancedAssignmentCard> {
  late final ApiMethod _apiMethod;
  Patient? clientDetails;
  Map<String, dynamic>? employeeDetails;
  bool isLoadingDetails = false;
  bool showFullDetails = false;

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(app_providers.apiMethodProvider);
    _loadDetailedInfo();
  }

  Future<void> _loadDetailedInfo() async {
    if (!mounted) return;
    setState(() {
      isLoadingDetails = true;
    });

    try {
      final String userEmail = widget.assignment['userEmail'] ?? '';
      final String clientEmail = widget.assignment['clientEmail'] ?? '';

      if (clientEmail.isNotEmpty) {
        final clientData = await _apiMethod.fetchMultiplePatientData(
          clientEmail,
        );
        if (mounted && clientData.isNotEmpty) {
          clientDetails = clientData.first;
        }
      }

      if (userEmail.isNotEmpty) {
        final userData = await _apiMethod.checkEmail(userEmail);
        if (mounted && userData != null && userData['statusCode'] == 200) {
          employeeDetails = userData;
        }
      }
    } catch (e) {
      debugPrint('Error loading detailed info: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoadingDetails = false;
        });
      }
    }
  }

  String _resolveEmployeeName(AppLocalizations l10n) {
    final loaded =
        ('${employeeDetails?['firstName'] ?? ''} ${employeeDetails?['lastName'] ?? ''}')
            .trim();
    if (loaded.isNotEmpty) return loaded;

    final inline =
        (widget.assignment['employeeName'] ??
                widget.assignment['userName'] ??
                '')
            .toString()
            .trim();
    if (inline.isNotEmpty && !inline.contains('@')) return inline;

    final firstLast =
        ('${widget.assignment['employeeFirstName'] ?? ''} ${widget.assignment['employeeLastName'] ?? ''}')
            .trim();
    if (firstLast.isNotEmpty) return firstLast;

    return l10n.employee;
  }

  String _resolveClientName(AppLocalizations l10n) {
    final loaded =
        ('${clientDetails?.clientFirstName ?? ''} ${clientDetails?.clientLastName ?? ''}')
            .trim();
    if (loaded.isNotEmpty) return loaded;

    final inline = (widget.assignment['clientName'] ?? '').toString().trim();
    if (inline.isNotEmpty && !inline.contains('@')) return inline;

    final firstLast =
        ('${widget.assignment['clientFirstName'] ?? ''} ${widget.assignment['clientLastName'] ?? ''}')
            .trim();
    if (firstLast.isNotEmpty) return firstLast;

    return 'Participant';
  }

  Widget _buildSilBadge(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return TerminalStatusChip(
      label: AppLocalizations.of(context)!.silBadgeShort,
      color: t.cobalt,
      filled: true,
      fontSize: 9.5,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    final List<dynamic> scheduleArray = widget.assignment['schedule'] ?? [];
    final List<dynamic> dateList = scheduleArray.isNotEmpty
        ? scheduleArray.map((item) => item['date'] ?? '').toList()
        : widget.assignment['dateList'] ?? [];
    final List<dynamic> startTimeList = scheduleArray.isNotEmpty
        ? scheduleArray.map((item) => item['startTime'] ?? '').toList()
        : widget.assignment['startTimeList'] ?? [];
    final List<dynamic> endTimeList = scheduleArray.isNotEmpty
        ? scheduleArray.map((item) => item['endTime'] ?? '').toList()
        : widget.assignment['endTimeList'] ?? [];
    final List<dynamic> breakList = scheduleArray.isNotEmpty
        ? scheduleArray.map((item) => item['break'] ?? '').toList()
        : widget.assignment['breakList'] ?? [];
    final List<dynamic> highIntensityList = scheduleArray.isNotEmpty
        ? scheduleArray
              .map((item) => item['highIntensity'] as bool? ?? false)
              .toList()
        : List<bool>.filled(dateList.length, false);

    final shiftCount = scheduleArray.isNotEmpty
        ? scheduleArray.length
        : dateList.length;
    final String createdAt = widget.assignment['createdAt'] ?? '';

    final employeeName = _resolveEmployeeName(l10n);
    final clientName = _resolveClientName(l10n);
    final hasSil = widget.assignment['silContext'] != null;
    final rawStatus = (widget.assignment['status'] ?? 'active')
        .toString()
        .toLowerCase();
    final isCompleted =
        rawStatus == 'completed' ||
        rawStatus == 'inactive' ||
        rawStatus == 'archived';
    final isPending = rawStatus == 'pending' || rawStatus == 'unassigned';

    final Color stripeColor = isCompleted
        ? t.cobalt
        : (isPending || hasSil ? t.orange : t.lime);
    final String statusLabel = isCompleted
        ? 'COMPLETED'
        : (isPending ? 'PENDING' : 'ACTIVE');

    final totalHours = _calculateTotalHours(
      startTimeList,
      endTimeList,
      breakList,
    );
    final rangeLabel = _formatDateRange(dateList, createdAt);

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: stripeColor,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: widget.onEdit,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$employeeName → $clientName',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 15,
                          weight: FontWeight.w800,
                          color: t.text,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            rangeLabel.toUpperCase(),
                            style: t
                                .mono(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: t.primaryContainer,
                              border: Border.all(
                                color: t.lime.withValues(alpha: 0.7),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              '$shiftCount SHIFT${shiftCount == 1 ? '' : 'S'} · $totalHours HRS',
                              style: t
                                  .mono(
                                    size: 9.5,
                                    weight: FontWeight.w800,
                                    color: t.onPrimaryContainer,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                          TerminalStatusChip(
                            label: statusLabel,
                            color: stripeColor,
                            filled: true,
                            fontSize: 9.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                          ),
                          if (hasSil) _buildSilBadge(context),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: t.bg,
                        border: Border.all(color: t.line, width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit, size: 13, color: t.lime),
                          const SizedBox(width: 4),
                          Text(
                            l10n.edit.toUpperCase(),
                            style: t.mono(
                              size: 10,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (dateList.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 8),
            _buildShiftPreview(
              dateList,
              startTimeList,
              endTimeList,
              breakList,
              highIntensityList,
              shiftCount,
            ),
          ],
          const SizedBox(height: 8),
          InkWell(
            onTap: () {
              setState(() {
                showFullDetails = !showFullDetails;
              });
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
              decoration: BoxDecoration(
                color: showFullDetails ? t.lime : t.bg,
                border: Border.all(
                  color: showFullDetails ? t.lime : t.line,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    showFullDetails ? Icons.expand_less : Icons.expand_more,
                    size: 16,
                    color: showFullDetails ? t.onPrimary : t.muted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    showFullDetails ? 'HIDE DETAILS' : 'SHOW DETAILS',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: showFullDetails ? t.onPrimary : t.text,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showFullDetails) ...[
            const SizedBox(height: 10),
            ..._buildDetailedInfo(employeeName, clientName),
          ],
        ],
      ),
    );
  }

  Widget _buildShiftPreview(
    List<dynamic> dateList,
    List<dynamic> startTimeList,
    List<dynamic> endTimeList,
    List<dynamic> breakList,
    List<dynamic> highIntensityList,
    int shiftCount,
  ) {
    final t = TerminalTheme.forContext(context);
    final previewCount = shiftCount > 3 ? 3 : shiftCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < previewCount; index++) ...[
          if (index > 0) const SizedBox(height: 6),
          _buildShiftRow(
            dateList.length > index ? dateList[index]?.toString() ?? '' : '',
            startTimeList.length > index
                ? startTimeList[index]?.toString() ?? ''
                : '',
            endTimeList.length > index
                ? endTimeList[index]?.toString() ?? ''
                : '',
            breakList.length > index ? breakList[index]?.toString() ?? '' : '',
            highIntensityList.length > index
                ? highIntensityList[index] as bool
                : false,
          ),
        ],
        if (shiftCount > 3) ...[
          const SizedBox(height: 6),
          Text(
            '+${shiftCount - 3} MORE SHIFT${shiftCount - 3 == 1 ? '' : 'S'}',
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildShiftRow(
    String date,
    String startTime,
    String endTime,
    String breakTime,
    bool isHighIntensity,
  ) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final dateValue = _formatShiftDate(date);
    final timeValue = '${_toInlineValue(startTime)}–${_toInlineValue(endTime)}';
    final breakValue = _toInlineValue(breakTime).isEmpty
        ? l10n.unknown
        : _toInlineValue(breakTime);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: t.bg,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$dateValue · $timeValue',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t
                  .mono(size: 10.5, weight: FontWeight.w700, color: t.text)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'BRK $breakValue'.toUpperCase(),
            style: t
                .mono(size: 9.5, weight: FontWeight.w600, color: t.muted)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          if (isHighIntensity) ...[
            const SizedBox(width: 6),
            TerminalStatusChip(
              label: 'HI',
              color: t.orange,
              filled: true,
              fontSize: 8.5,
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildDetailedInfo(String employeeName, String clientName) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    if (isLoadingDetails) {
      return [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(color: t.lime, strokeWidth: 2),
            ),
          ),
        ),
      ];
    }

    return [
      _buildInfoSection(l10n.clientInformationTitle, [
        _buildInfoRow('NAME', clientName),
        if (clientDetails != null) ...[
          _buildInfoRow('PHONE', clientDetails!.clientPhone ?? 'Not provided'),
          _buildInfoRow(
            'ADDRESS',
            '${clientDetails!.clientAddress}, ${clientDetails!.clientCity}, ${clientDetails!.clientState} ${clientDetails!.clientZip}',
          ),
        ] else
          _buildInfoRow('STATUS', 'Additional participant details unavailable'),
      ]),
      const SizedBox(height: 8),
      _buildInfoSection('EMPLOYEE INFORMATION', [
        _buildInfoRow('NAME', employeeName),
        _buildInfoRow(
          'PHONE',
          (employeeDetails?['phone'] ?? employeeDetails?['mobile'] ?? '')
                  .toString()
                  .trim()
                  .isNotEmpty
              ? (employeeDetails?['phone'] ?? employeeDetails?['mobile'])
                    .toString()
              : 'Not provided',
        ),
      ]),
    ];
  }

  Widget _buildInfoSection(String title, List<Widget> children) {
    final t = TerminalTheme.forContext(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w800,
              color: t.lime,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    final t = TerminalTheme.forContext(context);
    final hasValue = value.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: t.mono(size: 9.5, weight: FontWeight.w700, color: t.muted),
            ),
          ),
          Expanded(
            child: Text(
              hasValue ? value : 'Not provided',
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w600,
                color: hasValue ? t.text : t.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _toInlineValue(String value) {
    return value.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  String _formatDateRange(List<dynamic> dateList, String createdAt) {
    final parsed = <DateTime>[];
    for (final raw in dateList) {
      final dt = DateTime.tryParse(raw?.toString() ?? '');
      if (dt != null) parsed.add(dt);
    }
    if (parsed.isNotEmpty) {
      parsed.sort();
      final fmt = DateFormat('dd MMM');
      if (parsed.length == 1) return fmt.format(parsed.first);
      return '${fmt.format(parsed.first)} – ${fmt.format(parsed.last)}';
    }
    return _formatDate(createdAt);
  }

  String _formatDate(String dateString) {
    if (dateString.isEmpty) return AppLocalizations.of(context)!.unknown;
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (_) {
      return dateString;
    }
  }

  String _formatShiftDate(String dateString) {
    if (dateString.isEmpty) return AppLocalizations.of(context)!.unknown;
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('EEE dd MMM').format(date).toUpperCase();
    } catch (_) {
      return dateString;
    }
  }

  String _calculateTotalHours(
    List<dynamic> startTimes,
    List<dynamic> endTimes,
    List<dynamic> breaks,
  ) {
    if (startTimes.isEmpty || endTimes.isEmpty) return '0.0';

    double totalHours = 0.0;
    for (int i = 0; i < startTimes.length && i < endTimes.length; i++) {
      final startTime = startTimes[i]?.toString() ?? '';
      final endTime = endTimes[i]?.toString() ?? '';
      final breakTime = i < breaks.length ? breaks[i]?.toString() ?? '' : '';
      totalHours += _calculateShiftHours(startTime, endTime, breakTime);
    }
    return totalHours.toStringAsFixed(1);
  }

  double _calculateShiftHours(
    String startTime,
    String endTime,
    String breakTime,
  ) {
    try {
      final start = _parseTime(startTime);
      final end = _parseTime(endTime);
      final breakHours = _parseBreakTime(breakTime);
      if (start != null && end != null) {
        double duration = end.difference(start).inMinutes / 60.0;
        if (duration < 0) duration += 24;
        return (duration - breakHours).clamp(0.0, 24.0);
      }
    } catch (e) {
      debugPrint('Error calculating shift hours: $e');
    }
    return 0.0;
  }

  DateTime? _parseTime(String timeString) {
    if (timeString.isEmpty) return null;
    try {
      final now = DateTime.now();
      if (timeString.toUpperCase().contains('AM') ||
          timeString.toUpperCase().contains('PM')) {
        final format = DateFormat('h:mm a');
        final time = format.parse(timeString.trim());
        return DateTime(now.year, now.month, now.day, time.hour, time.minute);
      }
      if (timeString.contains(':')) {
        final parts = timeString.split(':');
        if (parts.length >= 2) {
          final hour = int.parse(parts[0]);
          final minute = int.parse(parts[1]);
          return DateTime(now.year, now.month, now.day, hour, minute);
        }
      }
    } catch (e) {
      debugPrint('Error parsing time "$timeString": $e');
    }
    return null;
  }

  double _parseBreakTime(String breakString) {
    if (breakString.isEmpty) return 0.0;
    final breakLower = breakString.toLowerCase().trim();
    if (breakLower == 'no' || breakLower == 'none') {
      return 0.0;
    }
    if (breakLower == 'yes') {
      return 0.5;
    }
    try {
      return double.parse(breakString);
    } catch (e) {
      debugPrint('Error parsing break time "$breakString": $e');
      return 0.0;
    }
  }
}
