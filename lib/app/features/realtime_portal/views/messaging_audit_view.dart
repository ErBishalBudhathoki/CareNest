import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/utils/client_identity.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/messaging_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/widgets/message_bubble.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Provider to fetch organization employees list (caches them for ID-to-Name conversion)
final orgEmployeesProvider = FutureProvider.family
    .autoDispose<Map<String, String>, String>((ref, orgId) async {
      final api = ref.read(apiMethodProvider);
      final resolvedOrgId = orgId.isNotEmpty
          ? orgId
          : (ref.watch(organizationIdProvider) ?? '');

      if (resolvedOrgId.isEmpty) {
        return {};
      }

      try {
        final response = await api.getOrganizationEmployees(resolvedOrgId);
        final Map<String, String> map = {};
        if (response['success'] == true) {
          final list =
              (response['employees'] ?? response['members'] ?? []) as List;
          for (final item in list) {
            if (item is Map) {
              final email = item['email'] as String? ?? '';
              final firstName = item['firstName'] as String? ?? '';
              final lastName = item['lastName'] as String? ?? '';
              final displayName = item['displayName'] as String? ?? '';
              final rawName = item['name'] as String? ?? '';

              String name = '$firstName $lastName'.trim();
              if (name.isEmpty) name = displayName.trim();
              if (name.isEmpty) name = rawName.trim();

              final id = item['id'] as String? ?? item['_id'] as String? ?? '';

              if (name.isNotEmpty) {
                if (email.isNotEmpty) {
                  map[email] = name;
                  map[email.toLowerCase()] = name;
                }
                if (id.isNotEmpty) {
                  map[id] = name;
                  map[id.toLowerCase()] = name;
                }
              }
            }
          }
        }
        return map;
      } catch (e) {
        debugPrint('orgEmployeesProvider Exception: $e');
        return {};
      }
    });

class MessagingAuditView extends ConsumerStatefulWidget {
  final String? clientId;
  final String? clientName;
  final String? clientEmail;
  final String? appointmentId;

  const MessagingAuditView({
    super.key,
    this.clientId,
    this.clientName,
    this.clientEmail,
    this.appointmentId,
  });

  @override
  ConsumerState<MessagingAuditView> createState() => _MessagingAuditViewState();
}

class _MessagingAuditViewState extends ConsumerState<MessagingAuditView> {
  String? _resolvedClientId;
  String? _resolvedClientName;
  String? _resolvedClientEmail;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolvedClientId == null) {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      _resolvedClientId =
          widget.clientId ?? args?['clientId'] as String? ?? 'client_123';
      _resolvedClientName =
          widget.clientName ?? args?['clientName'] as String? ?? 'Client';
      _resolvedClientEmail =
          widget.clientEmail ?? args?['clientEmail'] as String?;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadConversations();
    });
  }

  Future<void> _loadConversations() async {
    ref.read(messagingViewModelProvider.notifier).clearActiveConversation();
    if (_resolvedClientId != null) {
      await ref
          .read(messagingViewModelProvider.notifier)
          .getUserConversations(userId: _resolvedClientId!);
    }
  }

  Future<void> _openConversation(MessageThread conversation) async {
    ref
        .read(messagingViewModelProvider.notifier)
        .setActiveConversation(conversation);
    await ref
        .read(messagingViewModelProvider.notifier)
        .getMessages(conversationId: conversation.id);
  }

  String _resolveWorkerName(
    MessageThread thread,
    Map<String, String> employeesMap,
  ) {
    if (thread.workerName?.trim().isNotEmpty == true) {
      return thread.workerName!.trim();
    }
    return employeesMap[thread.workerId] ??
        employeesMap[thread.workerId.toLowerCase()] ??
        'Worker';
  }

  String _formatThreadTime(DateTime? timestamp) {
    if (timestamp == null) return '';
    final local = timestamp.toLocal();
    final now = DateTime.now();
    if (now.difference(local).inDays == 0 && local.day == now.day) {
      return DateFormat('HH:mm').format(local);
    }
    return DateFormat('dd/MM').format(local);
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(messagingViewModelProvider);
    final isViewingChat = state.activeConversation != null;
    final clientIdentifier = resolveClientIdentifier(
      ref,
      clientId: _resolvedClientId,
      clientEmail: _resolvedClientEmail,
      fallbackName: _resolvedClientName,
    );

    return Scaffold(
      backgroundColor: t.bg,
      appBar: PortalAppBar(
        title: isViewingChat ? 'Conversation Audit' : 'Messaging Ledger',
        onBack: () {
          if (isViewingChat) {
            ref
                .read(messagingViewModelProvider.notifier)
                .clearActiveConversation();
          } else {
            Navigator.pop(context);
          }
        },
        actions: [
          IconButton(
            onPressed: isViewingChat
                ? () => _openConversation(state.activeConversation!)
                : _loadConversations,
            icon: Icon(Icons.refresh_rounded, color: t.onPrimary),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: PortalContextStrip(
              label: isViewingChat ? 'Audited Client' : 'Messaging Archive For',
              title: _resolvedClientName ?? 'Client',
              subtitle: '$clientIdentifier • NDIS PLAN',
            ),
          ),
          Expanded(
            child: state.isLoading
                ? const Center(child: BauhausLoadingState())
                : isViewingChat
                ? _buildChatView(t, state)
                : _buildConversationsList(t, state),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationsList(TerminalThemeContext t, MessagingState state) {
    final totalUnread = state.conversations.fold<int>(
      0,
      (sum, thread) =>
          sum + (thread.unreadCount?[_resolvedClientId ?? ''] ?? 0),
    );

    return RefreshIndicator(
      color: t.lime,
      backgroundColor: t.panel,
      onRefresh: _loadConversations,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: PortalKpiTile(
                  label: 'Channels',
                  value: state.conversations.length.toString(),
                  accent: t.cobalt,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PortalKpiTile(
                  label: 'Unread',
                  value: totalUnread.toString(),
                  accent: totalUnread > 0 ? t.orange : t.line,
                  valueColor: totalUnread > 0 ? t.orange : t.text,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PortalKpiTile(
                  label: 'Encryption',
                  value: 'AES-256',
                  accent: t.lime,
                  valueColor: t.lime,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PortalSectionBar(
            title: 'Active Channels',
            trailing: 'TAP TO AUDIT',
            accent: t.cobalt,
          ),
          const SizedBox(height: 10),
          if (state.conversations.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 32),
              child: BauhausEmptyState(
                title: 'No Message Threads',
                message:
                    'No secure messaging conversations are active for this client.',
                icon: Icons.chat_bubble_outline,
              ),
            )
          else
            for (final thread in state.conversations) ...[
              _buildThreadCard(t, thread),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildThreadCard(TerminalThemeContext t, MessageThread thread) {
    final unread = thread.unreadCount?[_resolvedClientId ?? ''] ?? 0;
    final employeesMap =
        ref.watch(orgEmployeesProvider(thread.organizationId)).value ?? {};
    final workerName = _resolveWorkerName(thread, employeesMap);
    final timeLabel = _formatThreadTime(
      thread.lastMessageAt ?? thread.createdAt,
    );

    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => _openConversation(thread),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: unread > 0 ? t.cobalt : t.line, width: 1),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (unread > 0) Container(width: 4, color: t.cobalt),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        PortalMonogramTile(
                          name: workerName,
                          accent: unread > 0 ? t.cobalt : t.line,
                          filled: unread > 0,
                          size: 42,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      workerName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.display(
                                        size: 14,
                                        weight: FontWeight.w800,
                                        color: t.text,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  PortalStatusChip(
                                    label: 'WORKER',
                                    color: t.muted,
                                    fontSize: 8.5,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 2,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                thread.lastMessage?.trim().isNotEmpty == true
                                    ? thread.lastMessage!.trim()
                                    : 'No messages yet',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 12,
                                  weight: FontWeight.w500,
                                  color: t.muted,
                                ),
                              ),
                              if (unread > 0) ...[
                                const SizedBox(height: 6),
                                PortalStatusChip(
                                  label: '$unread UNREAD',
                                  color: t.lime,
                                  filled: true,
                                  fontSize: 8.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              timeLabel,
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
                            const SizedBox(height: 12),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: t.muted,
                              size: 18,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatView(TerminalThemeContext t, MessagingState state) {
    final active = state.activeConversation!;
    final employeesMap =
        ref.watch(orgEmployeesProvider(active.organizationId)).value ?? {};
    final workerName = _resolveWorkerName(active, employeesMap);

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: t.panel,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Row(
            children: [
              Icon(Icons.shield_outlined, size: 15, color: t.lime),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'AUDITING TRANSCRIPT // ${workerName.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.text,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              PortalStatusChip(
                label: '${state.messages.length} MSG',
                color: t.cobalt,
                fontSize: 8.5,
              ),
            ],
          ),
        ),
        Expanded(
          child: state.messages.isEmpty
              ? const Center(
                  child: BauhausEmptyState(
                    title: 'Empty Transcript',
                    message:
                        'No encrypted messages have been logged in this channel yet.',
                    icon: Icons.hourglass_empty_rounded,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  itemCount: state.messages.length,
                  itemBuilder: (context, index) {
                    final msg = state.messages[index];
                    final isClient = msg.senderType.toLowerCase() == 'client';
                    return MessageBubble(
                      message: msg,
                      isMe: !isClient,
                      roleLabel: isClient ? 'CLIENT' : 'WORKER',
                      accentOverride: isClient ? t.lime : t.cobalt,
                    );
                  },
                ),
        ),
        PortalBottomActionBar(
          child: PortalButton(
            label: 'RETURN TO THREADS LIST',
            icon: Icons.keyboard_return_rounded,
            outlined: true,
            borderColor: t.line,
            foreground: t.text,
            onPressed: () => ref
                .read(messagingViewModelProvider.notifier)
                .clearActiveConversation(),
          ),
        ),
      ],
    );
  }
}
