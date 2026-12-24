import 'package:carenest/app/features/notifications/providers/notification_provider.dart';
import 'package:carenest/app/features/requests/models/request_model.dart';
import 'package:carenest/app/features/requests/viewmodels/admin_requests_viewmodel.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class AdminRequestsDashboardView extends ConsumerStatefulWidget {
  const AdminRequestsDashboardView({super.key});

  @override
  ConsumerState<AdminRequestsDashboardView> createState() =>
      _AdminRequestsDashboardViewState();
}

class _AdminRequestsDashboardViewState
    extends ConsumerState<AdminRequestsDashboardView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                content: Text('New Request: ${latest.title}'),
                backgroundColor: TerminalTheme.primary,
                action: SnackBarAction(
                  label: 'View',
                  textColor: Theme.of(context).colorScheme.onPrimary,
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
            size: 24,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          AppLocalizations.of(context)!.requestsDashboardTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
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
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh,
              color: Theme.of(context).colorScheme.onPrimary,
              size: 24,
            ),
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabController,
            labelColor: Theme.of(context).colorScheme.onPrimary,
            unselectedLabelColor: Theme.of(
              context,
            ).colorScheme.onPrimary.withValues(alpha: 0.65),
            indicatorColor: Theme.of(context).colorScheme.onPrimary,
            indicatorWeight: 3,
            labelStyle: TerminalTheme.textTheme(
              context,
            ).titleMedium?.copyWith(fontWeight: FontWeight.w800),
            unselectedLabelStyle: TerminalTheme.textTheme(
              context,
            ).titleMedium?.copyWith(fontWeight: FontWeight.w600),
            tabs: [
              Tab(text: AppLocalizations.of(context)!.pendingTab),
              Tab(text: AppLocalizations.of(context)!.approvedTab),
              Tab(text: AppLocalizations.of(context)!.declinedTab),
            ],
          ),
        ),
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

          return TabBarView(
            controller: _tabController,
            children: [
              _buildRequestList(pending, true),
              _buildRequestList(approved, false),
              _buildRequestList(declined, false),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: TerminalTheme.primary),
        ),
        error: (e, st) => Center(
          child: Text(
            'Error: $e',
            style: TerminalTheme.textTheme(
              context,
            ).bodyMedium?.copyWith(color: TerminalTheme.error),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestList(List<RequestModel> requests, bool showActions) {
    if (requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BauhausEmptyState(
              title: "No requests found",
              message: "There are no requests in this category yet.",
              icon: Icons.inbox_outlined,
            ),
            const SizedBox(height: BauhausDesign.space4),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: requests.length,
      padding: const EdgeInsets.all(BauhausDesign.space4),
      itemBuilder: (context, index) {
        final request = requests[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
          child: BauhausCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header bar
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(BauhausDesign.space3),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.outline.withValues(alpha: 0.05),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(BauhausDesign.radiusMd - 1),
                      topRight: Radius.circular(BauhausDesign.radiusMd - 1),
                    ),
                    border: Border(
                      bottom: BorderSide(
                        color: Theme.of(context).colorScheme.outline,
                        width: 1.5,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      BauhausChip(
                        label: request.type.toUpperCase(),
                        isSmall: true,
                        variant: BauhausChipVariant.primary,
                      ),
                      Text(
                        request.createdAt != null
                            ? DateFormat(
                                'dd/MM/yyyy',
                              ).format(request.createdAt!)
                            : '',
                        style: TerminalTheme.textTheme(context).labelSmall
                            ?.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                ),
                // Content
                Padding(
                  padding: const EdgeInsets.all(BauhausDesign.space4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.person,
                            size: 16,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: BauhausDesign.space2),
                          Text(
                            '${AppLocalizations.of(context)!.userLabelCaps} ${request.createdBy ?? request.userId}',
                            style: TerminalTheme.textTheme(context)
                                .labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: BauhausDesign.space3),
                      _buildDetails(request),
                      if (request.note != null && request.note!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(
                            top: BauhausDesign.space3,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(BauhausDesign.space2),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.outline.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(
                                BauhausDesign.radiusSm,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.note_outlined,
                                  size: 14,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    request.note!,
                                    style: TerminalTheme.textTheme(context)
                                        .bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                          fontStyle: FontStyle.italic,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (showActions) ...[
                        const SizedBox(height: BauhausDesign.space4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            BauhausActionButton(
                              text: AppLocalizations.of(context)!.declineButton,
                              onPressed: () =>
                                  _handleAction(request, 'Declined'),
                              variant: BauhausActionVariant.danger,
                              isSmall: true,
                              isOutlined: true,
                            ),
                            const SizedBox(width: BauhausDesign.space3),
                            if (request.type == 'SHIFT_SWAP_OFFER' &&
                                (request.details['claimantEmail'] == null ||
                                    request.details['claimantEmail']
                                        .toString()
                                        .isEmpty))
                              BauhausChip(
                                label: "WAITING FOR CLAIM",
                                variant: BauhausChipVariant.neutral,
                                isSmall: true,
                              )
                            else
                              BauhausActionButton(
                                text: AppLocalizations.of(
                                  context,
                                )!.approveButton,
                                onPressed: () =>
                                    _handleAction(request, 'Approved'),
                                variant: BauhausActionVariant.success,
                                isSmall: true,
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
      },
    );
  }

  Widget _buildDetails(RequestModel request) {
    if (request.type == 'Time Off') {
      final startsStr =
          request.details['starts'] ?? request.details['startDate'];
      final endsStr = request.details['ends'] ?? request.details['endDate'];
      final type = request.details['timeOffType'];

      String from = startsStr ?? '';
      String to = endsStr ?? '';

      try {
        if (startsStr != null) {
          from = DateFormat('dd/MM/yyyy').format(DateTime.parse(startsStr));
        }
        if (endsStr != null) {
          to = DateFormat('dd/MM/yyyy').format(DateTime.parse(endsStr));
        }
      } catch (e) {
        // Keep original
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailRow(AppLocalizations.of(context)!.fromLabelCaps, from),
          const SizedBox(height: 4),
          _buildDetailRow(AppLocalizations.of(context)!.toLabelCaps, to),
          if (type != null) ...[
            const SizedBox(height: 4),
            _buildDetailRow(AppLocalizations.of(context)!.typeLabelCaps, type),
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
            endTime = request.details['endTime'];
          }

          timeRange = '$startTime - $endTime';
        } catch (e) {
          if (request.details['date'] != null) {
            date = request.details['date'];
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
          if (job != null)
            _buildDetailRow(AppLocalizations.of(context)!.jobLabelCaps, job),
          if (date.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildDetailRow(AppLocalizations.of(context)!.dateLabelCaps, date),
          ],
          if (timeRange.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildDetailRow(
              AppLocalizations.of(context)!.timeLabelCaps,
              timeRange,
            ),
          ],
        ],
      );
    } else if (request.type == 'SHIFT_SWAP_OFFER') {
      final dateStr = request.details['date'];
      final start = request.details['startTime'];
      final end = request.details['endTime'];
      final client = request.details['clientName'];
      final claimantName = request.details['claimantName'];
      final claimantEmail = request.details['claimantEmail'];

      String formattedDate = '';
      if (dateStr != null) {
        try {
          formattedDate = DateFormat(
            'MMM d, y',
          ).format(DateTime.parse(dateStr));
        } catch (e) {
          formattedDate = dateStr;
        }
      }

      String displayClaimant = claimantName ?? claimantEmail ?? 'Unknown';
      if (claimantName != null &&
          claimantName.toLowerCase() == 'you' &&
          claimantEmail != null) {
        displayClaimant = claimantEmail;
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (client != null) _buildDetailRow("CLIENT", client),
          if (formattedDate.isNotEmpty) ...[
            const SizedBox(height: 4),
            _buildDetailRow(
              AppLocalizations.of(context)!.dateLabelCaps,
              formattedDate,
            ),
          ],
          if (start != null && end != null) ...[
            const SizedBox(height: 4),
            _buildDetailRow(
              AppLocalizations.of(context)!.timeLabelCaps,
              '$start - $end',
            ),
          ],
          if (claimantName != null || claimantEmail != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.person_pin,
                  size: 16,
                  color: TerminalTheme.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "CLAIMED BY",
                        style: TerminalTheme.textTheme(context).labelSmall
                            ?.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        displayClaimant,
                        style: TerminalTheme.textTheme(context).bodyMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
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
      style: TerminalTheme.textTheme(context).bodyMedium,
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: BauhausDesign.space2),
        Expanded(
          child: Text(
            value,
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleAction(RequestModel request, String status) async {
    if (status == 'Declined') {
      final reasonController = TextEditingController();
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          child: BauhausCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Text(
                    "Decline Request",
                    style: TerminalTheme.textTheme(context).titleMedium
                        ?.copyWith(
                          color: TerminalTheme.error,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                const SizedBox(height: BauhausDesign.space4),
                BauhausTextField(
                  controller: reasonController,
                  label: "Reason",
                  hintText: "Enter reason for cancellation",
                  maxLines: 3,
                ),
                const SizedBox(height: BauhausDesign.space4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    BauhausActionButton(
                      text: "Cancel",
                      variant: BauhausActionVariant.neutral,
                      isOutlined: true,
                      onPressed: () => Navigator.pop(dialogContext, false),
                    ),
                    const SizedBox(width: BauhausDesign.space3),
                    BauhausActionButton(
                      text: "Confirm",
                      variant: BauhausActionVariant.danger,
                      onPressed: () => Navigator.pop(dialogContext, true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      if (confirm != true) return;

      try {
        await ref
            .read(adminRequestsViewModelProvider.notifier)
            .updateRequestStatus(
              request.id!,
              'rejected',
              reason: reasonController.text,
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.requestDeclined),
              backgroundColor: TerminalTheme.error,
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
              content: Text(AppLocalizations.of(context)!.requestApproved),
              backgroundColor: TerminalTheme.success,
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
