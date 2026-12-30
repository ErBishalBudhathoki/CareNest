import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/notifications/providers/notification_provider.dart';
import 'package:carenest/app/features/requests/models/request_model.dart';
import 'package:carenest/app/features/requests/viewmodels/admin_requests_viewmodel.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class AdminRequestsDashboardView extends StatelessWidget {
  const AdminRequestsDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _AdminRequestsDashboardBody(),
    );
  }
}

class _AdminRequestsDashboardBody extends ConsumerStatefulWidget {
  const _AdminRequestsDashboardBody();

  @override
  ConsumerState<_AdminRequestsDashboardBody> createState() =>
      _AdminRequestsDashboardViewState();
}

class _AdminRequestsDashboardViewState
    extends ConsumerState<_AdminRequestsDashboardBody>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  static final RegExp _objectIdPattern = RegExp(r'^[a-fA-F0-9]{24}$');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _safePersonLabel(String? raw, {String fallback = 'Employee'}) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return fallback;
    if (trimmed.contains('@')) return fallback;
    if (_objectIdPattern.hasMatch(trimmed)) return fallback;
    return trimmed;
  }

  String _resolveRequesterName(RequestModel request) {
    final details = request.details;
    final candidates = [
      details['employeeName']?.toString(),
      details['userName']?.toString(),
      details['createdByName']?.toString(),
      if (details['firstName'] != null || details['lastName'] != null)
        [
          details['firstName'],
          details['lastName'],
        ].where((v) => v != null && v.toString().trim().isNotEmpty).join(' '),
      request.createdBy,
      request.userId,
    ];
    for (final c in candidates) {
      final safe = _safePersonLabel(c, fallback: '');
      if (safe.isNotEmpty) return safe;
    }
    return 'Employee';
  }

  Color _typeAccent(BuildContext context, String type) {
    final t = TerminalTheme.forContext(context);
    final lower = type.toLowerCase();
    if (lower.contains('swap') || lower.contains('exchange')) return t.cobalt;
    if (lower.contains('time off') || lower.contains('leave')) return t.orange;
    return t.lime;
  }

  String _shortTypeLabel(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('swap') || lower.contains('exchange')) return 'SWAP';
    if (lower.contains('time off') || lower.contains('leave')) return 'LEAVE';
    if (lower.contains('shift')) return 'SHIFT';
    return type.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    // Listen for new notifications
    ref.listen(notificationProvider, (previous, next) {
      final currentState = next;
      final previousState = previous;

      if (previousState != null &&
          currentState.notifications.length >
              previousState.notifications.length) {
        if (currentState.notifications.isNotEmpty) {
          final latest = currentState.notifications.first;
          if (latest.data != null &&
              latest.data!['type'] == 'request_created') {
            try {
              ref.read(adminRequestsViewModelProvider.notifier).fetchRequests();
            } catch (e) {
              debugPrint('Error fetching requests in listener: $e');
            }

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'New Request: ${latest.title}',
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w700,
                    color: terminalInkOn(t.lime),
                  ),
                ),
                backgroundColor: t.lime,
                action: SnackBarAction(
                  label: 'View',
                  textColor: terminalInkOn(t.lime),
                  onPressed: () {
                    _tabController.animateTo(0);
                  },
                ),
              ),
            );
          }
        }
      }
    });

    final requestsState = ref.watch(adminRequestsViewModelProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.requestsDashboardTitle,
        subtitle: 'MANAGER REVIEW QUEUE',
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: t.onPrimary, size: 22),
            tooltip: 'Refresh',
            onPressed: () {
              try {
                ref
                    .read(adminRequestsViewModelProvider.notifier)
                    .fetchRequests();
              } catch (e) {
                debugPrint('Error refreshing requests: $e');
              }
            },
          ),
        ],
      ),
      body: requestsState.when(
        data: (requests) {
          final pending = requests
              .where(
                (r) =>
                    r.status == RequestStatus.pending ||
                    r.status == RequestStatus.claimed,
              )
              .toList();
          final approved = requests
              .where((r) => r.status == RequestStatus.approved)
              .toList();
          final declined = requests
              .where((r) => r.status == RequestStatus.declined)
              .toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TerminalKpiTile(
                            label: l10n.pendingTab,
                            value: pending.length.toString(),
                            accent: t.orange,
                            valueColor: t.orange,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TerminalKpiTile(
                            label: l10n.approvedTab,
                            value: approved.length.toString(),
                            accent: t.lime,
                            valueColor: t.lime,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TerminalKpiTile(
                            label: l10n.declinedTab,
                            value: declined.length.toString(),
                            accent: t.error,
                            valueColor: t.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TerminalFilterBar(
                      labels: [
                        l10n.pendingTab,
                        l10n.approvedTab,
                        l10n.declinedTab,
                      ],
                      selectedIndex: _tabController.index,
                      onSelected: (index) => _tabController.animateTo(index),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildRequestList(pending, true),
                    _buildRequestList(approved, false),
                    _buildRequestList(declined, false),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2, color: t.lime),
          ),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: TerminalNoticeBanner(message: 'Error: $e', isError: true),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestList(List<RequestModel> requests, bool showActions) {
    final t = TerminalTheme.forContext(context);
    if (requests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            borderColor: t.line,
            stripeColor: t.cobalt,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.inbox_outlined, color: t.muted, size: 32),
                const SizedBox(height: 10),
                Text(
                  'NO REQUESTS FOUND',
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'There are no requests in this category yet.',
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

    return ListView.builder(
      itemCount: requests.length,
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
      itemBuilder: (context, index) {
        final request = requests[index];
        final accent = _typeAccent(context, request.type);
        final requester = _resolveRequesterName(request);
        final summaryLine = _buildWindowSummary(request);
        final l10n = AppLocalizations.of(context)!;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TerminalPanel(
            borderColor: t.line,
            stripeColor: accent,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TerminalMonogramTile(
                      name: requester,
                      accent: accent,
                      size: 36,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            requester,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 15,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                          if (request.createdAt != null)
                            Text(
                              'FILED ${DateFormat('dd MMM yyyy').format(request.createdAt!).toUpperCase()}',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w600,
                                color: t.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TerminalStatusChip(
                      label: _shortTypeLabel(request.type),
                      color: accent,
                      fontSize: 9,
                    ),
                  ],
                ),
                if (summaryLine.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    summaryLine.toUpperCase(),
                    style: t
                        .mono(size: 11, weight: FontWeight.w800, color: t.lime)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
                const SizedBox(height: 8),
                _buildDetails(request),
                if (request.note != null && request.note!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: t.bg,
                      border: Border.all(color: t.line, width: 1),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.note_outlined, size: 14, color: t.muted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            request.note!,
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w500,
                              color: t.muted,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (showActions) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TerminalActionButton(
                          label: l10n.declineButton,
                          outlined: true,
                          borderColor: t.error,
                          foreground: t.error,
                          height: 40,
                          onPressed: () => _handleAction(request, 'Declined'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child:
                            request.type == 'SHIFT_SWAP_OFFER' &&
                                (request.details['claimantEmail'] == null ||
                                    request.details['claimantEmail']
                                        .toString()
                                        .isEmpty)
                            ? Center(
                                child: TerminalStatusChip(
                                  label: 'WAITING FOR CLAIM',
                                  color: t.muted,
                                  fontSize: 9,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                              )
                            : TerminalActionButton(
                                label: l10n.approveButton,
                                background: t.lime,
                                foreground: terminalInkOn(t.lime),
                                height: 40,
                                onPressed: () =>
                                    _handleAction(request, 'Approved'),
                              ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  String _buildWindowSummary(RequestModel request) {
    if (request.type == 'Time Off') {
      final startsStr =
          request.details['starts'] ?? request.details['startDate'];
      final endsStr = request.details['ends'] ?? request.details['endDate'];
      try {
        final s = startsStr != null
            ? DateFormat('dd MMM yyyy').format(DateTime.parse(startsStr))
            : '';
        final e = endsStr != null
            ? DateFormat('dd MMM yyyy').format(DateTime.parse(endsStr))
            : '';
        if (s.isNotEmpty && e.isNotEmpty) return '$s - $e';
        return s.isNotEmpty ? s : e;
      } catch (_) {
        return '';
      }
    } else if (request.type == 'Shift') {
      final startsStr = request.details['starts'] ?? request.details['date'];
      final endsStr = request.details['ends'];
      if (startsStr == null) return '';
      try {
        final startDt = DateTime.parse(startsStr);
        final date = DateFormat('dd MMM yyyy').format(startDt);
        final startTime = DateFormat('HH:mm').format(startDt);
        String endTime = '';
        if (endsStr != null) {
          endTime = DateFormat('HH:mm').format(DateTime.parse(endsStr));
        } else if (request.details['endTime'] != null) {
          endTime = request.details['endTime'].toString();
        }
        return endTime.isNotEmpty ? '$date · $startTime-$endTime' : date;
      } catch (_) {
        return '';
      }
    } else if (request.type == 'SHIFT_SWAP_OFFER') {
      final dateStr = request.details['date'];
      final start = request.details['startTime'];
      final end = request.details['endTime'];
      String formattedDate = '';
      if (dateStr != null) {
        try {
          formattedDate = DateFormat(
            'dd MMM yyyy',
          ).format(DateTime.parse(dateStr));
        } catch (_) {
          formattedDate = dateStr.toString();
        }
      }
      if (start != null && end != null) {
        return '$formattedDate · $start-$end';
      }
      return formattedDate;
    }
    return '';
  }

  Widget _buildDetails(RequestModel request) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    if (request.type == 'Time Off') {
      final startsStr =
          request.details['starts'] ?? request.details['startDate'];
      final endsStr = request.details['ends'] ?? request.details['endDate'];
      final type = request.details['timeOffType'];

      String from = startsStr?.toString() ?? '';
      String to = endsStr?.toString() ?? '';

      try {
        if (startsStr != null) {
          from = DateFormat('dd/MM/yyyy').format(DateTime.parse(startsStr));
        }
        if (endsStr != null) {
          to = DateFormat('dd/MM/yyyy').format(DateTime.parse(endsStr));
        }
      } catch (_) {
        // Keep original
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailRow(l10n.fromLabelCaps, from),
          const SizedBox(height: 4),
          _buildDetailRow(l10n.toLabelCaps, to),
          if (type != null) ...[
            const SizedBox(height: 4),
            _buildDetailRow(l10n.typeLabelCaps, type.toString()),
          ],
        ],
      );
    } else if (request.type == 'Shift') {
      final startsStr = request.details['starts'] ?? request.details['date'];
      final endsStr = request.details['ends'];
      final job = request.details['job'];

      String date = '';
      String timeRange = '';

      if (startsStr != null) {
        try {
          final startDt = DateTime.parse(startsStr);
          date = DateFormat('dd/MM/yyyy').format(startDt);

          final startTime = DateFormat('h:mm a').format(startDt);
          String endTime = '';

          if (endsStr != null) {
            final endDt = DateTime.parse(endsStr);
            endTime = DateFormat('h:mm a').format(endDt);
          } else if (request.details['endTime'] != null) {
            endTime = request.details['endTime'].toString();
          }

          timeRange = '$startTime - $endTime';
        } catch (_) {
          if (request.details['date'] != null) {
            date = request.details['date'].toString();
          }
          if (request.details['startTime'] != null &&
              request.details['endTime'] != null) {
            timeRange =
                '${request.details['startTime']} - ${request.details['endTime']}';
          }
        }
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (job != null) _buildDetailRow(l10n.jobLabelCaps, job.toString()),
          if (date.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildDetailRow(l10n.dateLabelCaps, date),
          ],
          if (timeRange.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildDetailRow(l10n.timeLabelCaps, timeRange),
          ],
        ],
      );
    } else if (request.type == 'SHIFT_SWAP_OFFER') {
      final dateStr = request.details['date'];
      final start = request.details['startTime'];
      final end = request.details['endTime'];
      final client = request.details['clientName'];
      final claimantName = request.details['claimantName']?.toString();
      final claimantEmail = request.details['claimantEmail']?.toString();

      String formattedDate = '';
      if (dateStr != null) {
        try {
          formattedDate = DateFormat(
            'MMM d, y',
          ).format(DateTime.parse(dateStr));
        } catch (_) {
          formattedDate = dateStr.toString();
        }
      }

      final displayClaimant = _safePersonLabel(
        claimantName,
        fallback: 'Unknown user',
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (client != null)
            _buildDetailRow(
              'CLIENT',
              _safePersonLabel(client.toString(), fallback: 'Client'),
            ),
          if (formattedDate.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildDetailRow(l10n.dateLabelCaps, formattedDate),
          ],
          if (start != null && end != null) ...[
            const SizedBox(height: 4),
            _buildDetailRow(l10n.timeLabelCaps, '$start - $end'),
          ],
          if (claimantName != null || claimantEmail != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.person_pin, size: 16, color: t.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CLAIMED BY',
                        style: t.mono(
                          size: 9,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        ),
                      ),
                      Text(
                        displayClaimant,
                        style: t.display(
                          size: 13,
                          weight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    }
    return Text(
      request.details.toString(),
      style: t.mono(size: 11, weight: FontWeight.w500, color: t.text),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    final t = TerminalTheme.forContext(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: t.mono(size: 11.5, weight: FontWeight.w700, color: t.text),
          ),
        ),
      ],
    );
  }

  Future<void> _handleAction(RequestModel request, String status) async {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    if (status == 'Declined') {
      final reasonController = TextEditingController();
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          child: TerminalPanel(
            color: t.panel,
            borderColor: t.error,
            borderWidth: 1.5,
            stripeColor: t.error,
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'DECLINE REQUEST',
                  textAlign: TextAlign.center,
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.error,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 14),
                BauhausTextField(
                  controller: reasonController,
                  label: 'Reason',
                  hintText: 'Enter reason for cancellation',
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: 'Cancel',
                        outlined: true,
                        borderColor: t.line,
                        foreground: t.text,
                        height: 40,
                        onPressed: () => Navigator.pop(dialogContext, false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TerminalActionButton(
                        label: 'Confirm',
                        background: t.error,
                        foreground: terminalInkOn(t.error),
                        height: 40,
                        onPressed: () => Navigator.pop(dialogContext, true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      final reason = reasonController.text;
      reasonController.dispose();

      if (confirm != true) return;

      try {
        await ref
            .read(adminRequestsViewModelProvider.notifier)
            .updateRequestStatus(request.id!, 'rejected', reason: reason);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n.requestDeclined,
                style: t.mono(
                  size: 12,
                  weight: FontWeight.w700,
                  color: terminalInkOn(t.error),
                ),
              ),
              backgroundColor: t.error,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    } else {
      try {
        await ref
            .read(adminRequestsViewModelProvider.notifier)
            .updateRequestStatus(request.id!, 'approved');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n.requestApproved,
                style: t.mono(
                  size: 12,
                  weight: FontWeight.w700,
                  color: terminalInkOn(t.lime),
                ),
              ),
              backgroundColor: t.lime,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }
}
