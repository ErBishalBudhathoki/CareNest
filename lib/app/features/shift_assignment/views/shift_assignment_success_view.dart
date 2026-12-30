import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../viewmodels/shift_assignment_success_viewmodel.dart';

/// Dark Kinetic Terminal confirmation view for completed shift assignment.
class ShiftAssignmentSuccessView extends StatefulWidget {
  final String userEmail;
  final String clientEmail;
  final String? userFullName;
  final String? clientFullName;
  final Map<String, dynamic> shiftData;
  final String? assignmentId;

  const ShiftAssignmentSuccessView({
    super.key,
    required this.userEmail,
    required this.clientEmail,
    this.userFullName,
    this.clientFullName,
    required this.shiftData,
    this.assignmentId,
  });

  @override
  State<ShiftAssignmentSuccessView> createState() =>
      _ShiftAssignmentSuccessViewState();
}

class _ShiftAssignmentSuccessViewState extends State<ShiftAssignmentSuccessView>
    with TickerProviderStateMixin {
  late ShiftAssignmentSuccessViewModel _viewModel;
  late AnimationController _surfaceController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _viewModel = ShiftAssignmentSuccessViewModel();
    _surfaceController = AnimationController(
      duration: const Duration(milliseconds: 520),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _surfaceController,
      curve: TerminalTheme.hudCurve,
    );
    _initializeData();
    _surfaceController.forward();
  }

  void _initializeData() {
    _viewModel.initializeAssignment(
      userEmail: widget.userEmail,
      clientEmail: widget.clientEmail,
      userFullName: widget.userFullName,
      clientFullName: widget.clientFullName,
      shiftData: widget.shiftData,
      assignmentId: widget.assignmentId,
    );
  }

  @override
  void dispose() {
    _surfaceController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  String _safeName(String? provided, String fallback) {
    final clean = provided?.trim() ?? '';
    if (clean.isNotEmpty && !clean.contains('@')) return clean;
    return fallback;
  }

  String? _supportItemSummary() {
    final raw =
        widget.shiftData['assignedNdisItem'] ?? widget.shiftData['ndisItem'];
    if (raw is Map) {
      final number = (raw['itemNumber'] ?? raw['supportItemNumber'] ?? '')
          .toString()
          .trim();
      final name = (raw['itemName'] ?? raw['supportItemName'] ?? '')
          .toString()
          .trim();
      if (number.isNotEmpty && name.isNotEmpty) return '$number — $name';
      if (name.isNotEmpty) return name;
      if (number.isNotEmpty) return number;
    } else if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final overlay = t.isLight
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: AppBar(
          backgroundColor: t.bg,
          foregroundColor: t.text,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: t.muted, size: 22),
            onPressed: () => Navigator.of(context).pop(),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.share_rounded, color: t.muted, size: 20),
              onPressed: _shareAssignment,
            ),
          ],
        ),
        body: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, child) {
            if (_viewModel.isLoading) return _buildLoadingState(t);
            if (_viewModel.error != null) return _buildErrorState(t);
            if (!_viewModel.hasAssignment) return _buildEmptyState(t);
            return _buildSuccessContent(t);
          },
        ),
      ),
    );
  }

  Widget _buildLoadingState(TerminalThemeContext t) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: t.lime),
          const SizedBox(height: 12),
          Text(
            l10n.processingAssignment.toUpperCase(),
            style: t.mono(size: 11, weight: FontWeight.w700, color: t.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(TerminalThemeContext t) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          borderColor: t.error,
          stripeColor: t.error,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TerminalStatusChip(label: 'ERROR', color: t.error, filled: true),
              const SizedBox(height: 10),
              Text(
                _viewModel.error!,
                style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
              ),
              const SizedBox(height: 14),
              TerminalActionButton(
                label: l10n.retryButton,
                icon: Icons.refresh,
                onPressed: () {
                  _viewModel.clearError();
                  _initializeData();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(TerminalThemeContext t) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          borderColor: t.line,
          stripeColor: t.cobalt,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.assignment_outlined, color: t.cobalt, size: 30),
              const SizedBox(height: 10),
              Text(
                l10n.noData.toUpperCase(),
                style: t.display(size: 16, weight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.noAssignmentData,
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

  Widget _buildSuccessContent(TerminalThemeContext t) {
    final l10n = AppLocalizations.of(context)!;
    final assignment = _viewModel.assignment!;
    final workerName = _safeName(widget.userFullName, l10n.unknownEmployee);
    final clientName = _safeName(widget.clientFullName, l10n.unknownClient);
    final firstShift = assignment.totalShifts > 0
        ? _viewModel.getShiftDetails(0)
        : const <String, String>{};
    final dateTimeSummary = firstShift.isEmpty
        ? l10n.unknown
        : '${firstShift['date'] ?? ''} • ${firstShift['startTime'] ?? ''}–${firstShift['endTime'] ?? ''}';
    final supportItem = _supportItemSummary();
    final totalHours = _viewModel.getTotalWorkingHours(
      hoursSuffix: l10n.hoursSuffix,
    );

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: FadeTransition(
          opacity: _scaleAnimation,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 440),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.lime, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Acid lime square checkmark emblem
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    color: t.lime,
                    child: Icon(
                      Icons.check_rounded,
                      color: t.onPrimary,
                      size: 36,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.assignmentSuccessful.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: t.display(
                    size: 24,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'DISPATCH CONFIRMED // NDIS-ROSTER-SYNC',
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 18),
                // Single structured ledger panel
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ledgerRow(t, 'WORKER', workerName),
                      Divider(color: t.line, height: 1, thickness: 1),
                      _ledgerRow(t, 'CLIENT', clientName),
                      Divider(color: t.line, height: 1, thickness: 1),
                      _ledgerRow(
                        t,
                        assignment.totalShifts > 1
                            ? 'FIRST SHIFT (${assignment.totalShifts} TOTAL • $totalHours)'
                            : 'DATE / TIME',
                        dateTimeSummary,
                        tabular: true,
                      ),
                      if (supportItem != null) ...[
                        Divider(color: t.line, height: 1, thickness: 1),
                        _ledgerRow(t, 'SUPPORT ITEM', supportItem),
                      ] else ...[
                        Divider(color: t.line, height: 1, thickness: 1),
                        _ledgerRow(
                          t,
                          l10n.totalHours.toUpperCase(),
                          '$totalHours • ${assignment.totalShifts} SHIFT${assignment.totalShifts == 1 ? '' : 'S'}',
                          tabular: true,
                        ),
                      ],
                    ],
                  ),
                ),
                if (assignment.totalShifts > 1) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.assignedShifts.toUpperCase(),
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (var i = 0; i < assignment.totalShifts; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    _shiftCompactRow(t, i),
                  ],
                ] else if (assignment.totalShifts == 1) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      onTap: () => _showShiftDetails(0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          'VIEW SHIFT DETAILS →',
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: t.lime,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                TerminalActionButton(
                  label: '${l10n.goToDashboard.toUpperCase()} →',
                  background: t.lime,
                  foreground: t.onPrimary,
                  height: 48,
                  onPressed: _goToDashboard,
                ),
                const SizedBox(height: 10),
                TerminalActionButton(
                  label: l10n.viewAllAssignments,
                  outlined: true,
                  borderColor: t.line,
                  foreground: t.text,
                  height: 48,
                  onPressed: _viewAssignments,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ledgerRow(
    TerminalThemeContext t,
    String label,
    String value, {
    bool tabular = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: t
                .mono(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: t.text,
                  height: 1.3,
                )
                .copyWith(
                  fontFeatures: tabular
                      ? const [FontFeature.tabularFigures()]
                      : null,
                ),
          ),
        ],
      ),
    );
  }

  Widget _shiftCompactRow(TerminalThemeContext t, int index) {
    final details = _viewModel.getShiftDetails(index);
    return InkWell(
      onTap: () => _showShiftDetails(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: t.card,
          border: Border.all(color: t.line, width: 1),
        ),
        child: Row(
          children: [
            Text(
              (index + 1).toString().padLeft(2, '0'),
              style: t.mono(size: 10, weight: FontWeight.w800, color: t.lime),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${details['date'] ?? ''} • ${details['startTime'] ?? ''}–${details['endTime'] ?? ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t
                    .mono(size: 10.5, weight: FontWeight.w600, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
            Icon(Icons.chevron_right, size: 16, color: t.muted),
          ],
        ),
      ),
    );
  }

  void _shareAssignment() {
    if (_viewModel.hasAssignment) {
      final l10n = AppLocalizations.of(context)!;
      final t = TerminalTheme.forContext(context);
      final assignment = _viewModel.assignment!;
      final shareText =
          '''
${l10n.shiftAssignmentComplete}

${l10n.employee}: ${_safeName(widget.userFullName, l10n.unknownEmployee)}
${l10n.client}: ${_safeName(widget.clientFullName, l10n.unknownClient)}
${l10n.totalShifts}: ${assignment.totalShifts}
${l10n.totalHours}: ${_viewModel.getTotalWorkingHours(hoursSuffix: l10n.hoursSuffix)}
''';

      Clipboard.setData(ClipboardData(text: shareText));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: t.lime, size: 18),
              const SizedBox(width: 10),
              Text(
                l10n.assignmentDetailsCopied,
                style: t.mono(size: 12, weight: FontWeight.w700, color: t.text),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: t.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.lime, width: 1.5),
          ),
        ),
      );
    }
  }

  void _showShiftDetails(int index) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final shiftDetails = _viewModel.getShiftDetails(index);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: t.panel,
          border: Border(top: BorderSide(color: t.lime, width: 2)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.shiftIndexDetails(index + 1).toUpperCase(),
                      style: t.display(size: 16, weight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: t.muted),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < shiftDetails.entries.length; i++) ...[
                      if (i > 0)
                        Divider(color: t.line, height: 1, thickness: 1),
                      _ledgerRow(
                        t,
                        shiftDetails.entries.elementAt(i).key,
                        shiftDetails.entries.elementAt(i).value,
                        tabular: true,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _viewAssignments() async {
    final sharedPrefs = SharedPreferencesUtils();
    await sharedPrefs.init();

    final userEmail = await sharedPrefs.getUserEmailFromSharedPreferences();
    final organizationId = sharedPrefs.getString('organizationId');
    final organizationName = sharedPrefs.getString('organizationName');
    final organizationCode = sharedPrefs.getString('organizationCode');

    if (!mounted) return;
    Navigator.of(context).pushNamed(
      Routes.assignmentList,
      arguments: {
        'userEmail': userEmail ?? widget.userEmail,
        'organizationId': organizationId,
        'organizationName': organizationName,
        'organizationCode': organizationCode,
      },
    );
  }

  Future<void> _goToDashboard() async {
    final sharedPrefs = SharedPreferencesUtils();
    await sharedPrefs.init();

    final userEmail = await sharedPrefs.getUserEmailFromSharedPreferences();
    final userRole = sharedPrefs.getRole();
    final organizationId = sharedPrefs.getString('organizationId');
    final organizationName = sharedPrefs.getString('organizationName');
    final organizationCode = sharedPrefs.getString('organizationCode');

    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      Routes.bottomNavBar,
      (route) => false,
      arguments: {
        'email': userEmail ?? widget.userEmail,
        'role': userRole ?? UserRole.employee,
        'organizationId': organizationId,
        'organizationName': organizationName,
        'organizationCode': organizationCode,
      },
    );
  }
}
