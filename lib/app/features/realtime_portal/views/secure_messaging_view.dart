import 'dart:async';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/notifications/models/notification_model.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/messaging_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/widgets/message_bubble.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:carenest/app/services/notificationservice/local_notification_service.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Secure Messaging View — role-aware encrypted messaging between client and
/// assigned support worker, styled on the CareNest Dark Kinetic Terminal system.
class SecureMessagingView extends ConsumerStatefulWidget {
  final String? userId;
  final String userType;
  final String? preferredConversationId;

  /// When embedded inside another shell (e.g. the client portal bottom
  /// nav), the outer shell already provides the header — skip the internal
  /// app bar to avoid a doubled one.
  final bool embedded;

  const SecureMessagingView({
    super.key,
    this.userId,
    this.userType = 'client',
    this.preferredConversationId,
    this.embedded = false,
  });

  @override
  ConsumerState<SecureMessagingView> createState() =>
      _SecureMessagingViewState();
}

class _SecureMessagingViewState extends ConsumerState<SecureMessagingView> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final LocalNotificationService _localNotificationService =
      LocalNotificationService();

  bool _isBootstrapping = true;
  bool _isMessageNotificationReady = false;
  String? _identityError;
  String? _effectiveUserId;
  String? _fallbackUserId;
  String? _myEmail;
  Set<String> _myAlternateIds = const {};
  Map<String, String> _nameCache = const {};
  Timer? _messagePollTimer;
  bool _pollInFlight = false;
  String? _pollConversationId;
  final Set<String> _seenMessageIds = <String>{};

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _isBootstrapping = true;
      _identityError = null;
    });

    try {
      if (!_isMessageNotificationReady) {
        await _localNotificationService.initialize(requestPermissions: true);
        _isMessageNotificationReady = true;
      }

      final prefs = SharedPreferencesUtils();
      await prefs.init();

      final storedUserId = prefs.getUserId()?.trim();
      final storedEmail = prefs.getUserEmail()?.trim();
      final storedName = prefs.getString('firstName')?.trim();
      final storedLastName = prefs.getString('lastName')?.trim();

      _myEmail = storedEmail;
      final explicitId = widget.userId?.trim();
      _myAlternateIds = <String>{
        if (storedUserId != null && storedUserId.isNotEmpty) storedUserId,
        if (storedEmail != null && storedEmail.isNotEmpty) storedEmail,
        if (storedName != null && storedName.isNotEmpty) storedName,
        if (explicitId != null && explicitId.isNotEmpty) explicitId,
      };
      final fullName = [
        if (storedName != null && storedName.isNotEmpty) storedName,
        if (storedLastName != null && storedLastName.isNotEmpty) storedLastName,
      ].join(' ');
      if (fullName.isNotEmpty) {
        _myAlternateIds.add(fullName);
      }
      if (storedEmail != null &&
          storedEmail.isNotEmpty &&
          fullName.isNotEmpty) {
        _nameCache = {storedEmail: fullName};
      }

      final resolvedId = (storedUserId != null && storedUserId.isNotEmpty)
          ? storedUserId
          : ((storedEmail != null && storedEmail.isNotEmpty)
                ? storedEmail
                : null);

      if (resolvedId == null || resolvedId.isEmpty) {
        setState(() {
          _identityError = 'Unable to resolve current user identity.';
          _isBootstrapping = false;
        });
        return;
      }

      _effectiveUserId = resolvedId;
      _fallbackUserId = storedEmail;

      await _loadConversations();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _identityError = 'Failed to initialize messaging.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isBootstrapping = false;
        });
      }
    }
  }

  Future<void> _loadConversations() async {
    final userId = _effectiveUserId;
    if (userId == null || userId.isEmpty) return;

    await ref
        .read(messagingViewModelProvider.notifier)
        .getUserConversations(userId: userId);

    var state = ref.read(messagingViewModelProvider);

    if (state.conversations.isEmpty &&
        _fallbackUserId != null &&
        _fallbackUserId != userId) {
      await ref
          .read(messagingViewModelProvider.notifier)
          .getUserConversations(userId: _fallbackUserId!);
      state = ref.read(messagingViewModelProvider);
      if (state.conversations.isNotEmpty) {
        _effectiveUserId = _fallbackUserId;
      }
    }

    if (state.conversations.isNotEmpty) {
      final preferredId = widget.preferredConversationId;
      final selected = preferredId == null
          ? state.conversations.first
          : state.conversations.firstWhere(
              (conversation) => conversation.id == preferredId,
              orElse: () => state.conversations.first,
            );

      ref
          .read(messagingViewModelProvider.notifier)
          .setActiveConversation(selected);
      _seedNameCacheFromConversation(selected);
      await ref
          .read(messagingViewModelProvider.notifier)
          .getMessages(conversationId: selected.id);
      final refreshedState = ref.read(messagingViewModelProvider);
      _resetSeenMessagesForConversation(selected.id, refreshedState.messages);
      await ref
          .read(messagingViewModelProvider.notifier)
          .markConversationRead(conversationId: selected.id);
      _startMessagePolling();
      _scrollToBottom();
    } else {
      _stopMessagePolling();
    }

    if (!mounted) return;
    setState(() {
      _isBootstrapping = false;
    });
  }

  Future<void> _openConversation(MessageThread conversation) async {
    ref
        .read(messagingViewModelProvider.notifier)
        .setActiveConversation(conversation);
    _seedNameCacheFromConversation(conversation);
    await ref
        .read(messagingViewModelProvider.notifier)
        .getMessages(conversationId: conversation.id, silent: true);
    final refreshedState = ref.read(messagingViewModelProvider);
    _resetSeenMessagesForConversation(conversation.id, refreshedState.messages);
    await ref
        .read(messagingViewModelProvider.notifier)
        .markConversationRead(conversationId: conversation.id);
    _startMessagePolling();
    _scrollToBottom();
  }

  void _seedNameCacheFromConversation(MessageThread conversation) {
    final me = _effectiveUserId;
    final isWorker =
        widget.userType == 'employee' ||
        widget.userType == 'worker' ||
        conversation.workerId == me;
    final otherName = isWorker
        ? conversation.clientName
        : conversation.workerName;
    if (otherName != null && otherName.isNotEmpty) {
      _nameCache = Map<String, String>.from(_nameCache);
      _nameCache[otherName.toLowerCase()] = otherName;
      for (final part in otherName.split(' ')) {
        if (part.isNotEmpty) {
          _nameCache[part.toLowerCase()] = otherName;
        }
      }
    }
  }

  String _getRecipientId(MessageThread conversation) {
    final me = _effectiveUserId;
    if (me != null && me.isNotEmpty) {
      if (conversation.clientId == me) return conversation.workerId;
      if (conversation.workerId == me) return conversation.clientId;
    }

    return widget.userType.toLowerCase() == 'worker'
        ? conversation.clientId
        : conversation.workerId;
  }

  String _conversationTitle(MessageThread conversation) {
    final me = _effectiveUserId;
    final isWorkerPerspective =
        widget.userType.toLowerCase() == 'worker' ||
        conversation.workerId == me;

    if (isWorkerPerspective) {
      return conversation.clientName?.isNotEmpty == true
          ? conversation.clientName!
          : 'Client';
    }
    return conversation.workerName?.isNotEmpty == true
        ? conversation.workerName!
        : 'Worker';
  }

  String _sanitizePreview(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'No messages yet';

    final looksEncrypted = RegExp(r'^[A-Fa-f0-9]{24,}$').hasMatch(text);
    if (looksEncrypted) return 'Encrypted message';

    return text;
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final state = ref.read(messagingViewModelProvider);
    final conversation = state.activeConversation;
    final senderId = _effectiveUserId;

    if (conversation == null || senderId == null || senderId.isEmpty) {
      return;
    }

    await ref
        .read(messagingViewModelProvider.notifier)
        .sendMessage(
          conversationId: conversation.id,
          senderId: senderId,
          senderType: widget.userType,
          recipientId: _getRecipientId(conversation),
          message: text,
        );

    final afterSendState = ref.read(messagingViewModelProvider);
    if (afterSendState.error != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(afterSendState.error!),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await ref
        .read(messagingViewModelProvider.notifier)
        .getMessages(conversationId: conversation.id);

    final refreshedState = ref.read(messagingViewModelProvider);
    _markSeenMessages(refreshedState.messages);
    _scrollToBottom();

    await _notifyMessageEvent(
      conversation: conversation,
      messageBody: text,
      isIncoming: false,
    );

    _messageController.clear();
  }

  void _startMessagePolling() {
    final conversationId = ref
        .read(messagingViewModelProvider)
        .activeConversation
        ?.id;
    if (conversationId == null || conversationId.isEmpty) {
      _stopMessagePolling();
      return;
    }

    if (_pollConversationId != conversationId) {
      _pollConversationId = conversationId;
      _seenMessageIds.clear();
      _markSeenMessages(ref.read(messagingViewModelProvider).messages);
    }

    _messagePollTimer?.cancel();
    _messagePollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _pollMessages(),
    );
  }

  Future<void> _pollMessages() async {
    if (!mounted || _pollInFlight) return;

    final state = ref.read(messagingViewModelProvider);
    final conversation = state.activeConversation;
    final conversationId = conversation?.id;
    if (conversation == null ||
        conversationId == null ||
        conversationId.isEmpty) {
      return;
    }

    _pollInFlight = true;
    try {
      await ref
          .read(messagingViewModelProvider.notifier)
          .getMessages(conversationId: conversationId, silent: true);

      final refreshed = ref.read(messagingViewModelProvider);
      final currentUserId = _effectiveUserId;
      final hadNewIncoming = refreshed.messages.any(
        (m) =>
            !_seenMessageIds.contains(m.id.trim()) &&
            (currentUserId == null || m.senderId != currentUserId),
      );
      await _notifyIncomingMessages(
        conversation: conversation,
        messages: refreshed.messages,
      );
      if (hadNewIncoming) {
        await ref
            .read(messagingViewModelProvider.notifier)
            .markConversationRead(conversationId: conversationId);
      }
    } finally {
      _pollInFlight = false;
    }
  }

  Future<void> _notifyIncomingMessages({
    required MessageThread conversation,
    required List<SecureMessage> messages,
  }) async {
    final currentUserId = _effectiveUserId;
    if (currentUserId == null || currentUserId.isEmpty) {
      _markSeenMessages(messages);
      return;
    }

    for (final message in messages) {
      final messageId = message.id.trim();
      if (messageId.isEmpty) continue;

      final wasSeen = _seenMessageIds.contains(messageId);
      _seenMessageIds.add(messageId);

      if (wasSeen) continue;
      if (message.senderId == currentUserId) continue;

      await _notifyMessageEvent(
        conversation: conversation,
        messageBody: message.message,
        isIncoming: true,
      );
    }
  }

  void _resetSeenMessagesForConversation(
    String conversationId,
    List<SecureMessage> messages,
  ) {
    _pollConversationId = conversationId;
    _seenMessageIds.clear();
    _markSeenMessages(messages);
  }

  void _markSeenMessages(List<SecureMessage> messages) {
    for (final message in messages) {
      final id = message.id.trim();
      if (id.isNotEmpty) {
        _seenMessageIds.add(id);
      }
    }
  }

  Future<void> _notifyMessageEvent({
    required MessageThread conversation,
    required String messageBody,
    required bool isIncoming,
  }) async {
    if (!_isMessageNotificationReady) return;

    final counterpartLabel = _conversationTitle(conversation);
    final prefix = isIncoming ? 'From' : 'To';
    final body = messageBody.trim().isEmpty
        ? 'Secure message'
        : messageBody.trim();

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: isIncoming ? 'New secure message' : 'Message sent',
      body: '$prefix $counterpartLabel: $body',
      timestamp: DateTime.now(),
      type: 'message',
      data: {
        'conversationId': conversation.id,
        'direction': isIncoming ? 'incoming' : 'outgoing',
      },
    );

    await _localNotificationService.createAndDisplayNotification(notification, {
      'channelId': 'message',
      'type': 'message',
      'conversationId': conversation.id,
      'direction': isIncoming ? 'incoming' : 'outgoing',
    });
  }

  void _stopMessagePolling() {
    _messagePollTimer?.cancel();
    _messagePollTimer = null;
    _pollConversationId = null;
    _pollInFlight = false;
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _stopMessagePolling();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  PreferredSizeWidget? _buildAppBar(
    TerminalThemeContext t, {
    bool withActions = false,
  }) {
    if (widget.embedded) return null;
    return PortalAppBar(
      title: 'Secure Messaging',
      subtitle: widget.userType.toLowerCase() == 'worker'
          ? 'Client Communication'
          : 'Worker Communication',
      actions: withActions
          ? [
              IconButton(
                icon: Icon(Icons.refresh_rounded, color: t.onPrimary),
                tooltip: 'Refresh',
                onPressed: _loadConversations,
              ),
              IconButton(
                icon: Icon(Icons.lock_outline_rounded, color: t.onPrimary),
                tooltip: 'Security info',
                onPressed: _showEncryptionInfo,
              ),
            ]
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(messagingViewModelProvider);

    if (_isBootstrapping) {
      return Scaffold(
        backgroundColor: t.bg,
        appBar: _buildAppBar(t),
        body: const Center(child: BauhausLoadingState()),
      );
    }

    if (_identityError != null) {
      return Scaffold(
        backgroundColor: t.bg,
        appBar: _buildAppBar(t),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: BauhausErrorState(
              title: 'Identity Error',
              message: _identityError!,
              onRetry: _bootstrap,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: t.bg,
      appBar: _buildAppBar(t, withActions: true),
      body: state.isLoading
          ? const Center(child: BauhausLoadingState())
          : state.activeConversation == null
          ? _buildConversationsList(t, state)
          : _buildChatView(t, state),
    );
  }

  Widget _buildConversationsList(TerminalThemeContext t, MessagingState state) {
    if (state.conversations.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: BauhausEmptyState(
            title: 'No Conversations',
            message: 'Messages for active service shifts will appear here.',
            icon: Icons.chat_bubble_outline,
          ),
        ),
      );
    }

    return Column(
      children: [
        _buildCommsTelemetryStrip(t, state),
        Expanded(
          child: RefreshIndicator(
            color: t.lime,
            backgroundColor: t.panel,
            onRefresh: _loadConversations,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              itemCount: state.conversations.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  _buildConversationCard(t, state.conversations[index]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCommsTelemetryStrip(
    TerminalThemeContext t,
    MessagingState state,
  ) {
    final unreadTotal = state.conversations.fold<int>(
      0,
      (sum, c) =>
          sum +
          (c.unreadForUser ?? c.unreadCount?[_effectiveUserId ?? ''] ?? 0),
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline, size: 15, color: t.lime),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'SECURE COMMS // TELEMETRY',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.9,
              ),
            ),
          ),
          const SizedBox(width: 8),
          PortalStatusChip(
            label: unreadTotal > 0 ? '$unreadTotal UNREAD' : 'CLEAR',
            color: unreadTotal > 0 ? t.lime : t.muted,
            filled: unreadTotal > 0,
            fontSize: 9,
          ),
        ],
      ),
    );
  }

  Widget _buildConversationCard(
    TerminalThemeContext t,
    MessageThread conversation,
  ) {
    final unread =
        conversation.unreadForUser ??
        conversation.unreadCount?[_effectiveUserId ?? ''] ??
        0;
    final title = _conversationTitle(conversation);
    final isWorker = widget.userType.toLowerCase() == 'worker';
    final when = conversation.lastMessageAt ?? conversation.createdAt;
    final now = DateTime.now();
    final localWhen = when.toLocal();
    final timeLabel =
        (now.difference(localWhen).inDays == 0 && localWhen.day == now.day)
        ? DateFormat('HH:mm').format(localWhen)
        : DateFormat('dd/MM').format(localWhen);

    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => _openConversation(conversation),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: unread > 0 ? t.lime : t.line,
              width: unread > 0 ? 1.5 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                PortalMonogramTile(
                  name: title,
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
                              title,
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
                            label: isWorker ? 'CLIENT' : 'CAREGIVER',
                            color: isWorker ? t.cobalt : t.muted,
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
                        _sanitizePreview(conversation.lastMessage),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 12,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      timeLabel,
                      style: t
                          .mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: unread > 0 ? t.lime : t.muted,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    if (unread > 0) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: t.lime,
                          border: Border.all(color: t.line, width: 1),
                        ),
                        child: Text(
                          unread.toString(),
                          style: t
                              .mono(
                                size: 10,
                                weight: FontWeight.w800,
                                color: t.onPrimary,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                    ],
                  ],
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
    final counterpartName = _conversationTitle(active);

    return Column(
      children: [
        // Channel status bar with quick thread switcher button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: t.panel,
            border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
          ),
          child: Row(
            children: [
              Icon(Icons.lock_outline, color: t.lime, size: 14),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'ENCRYPTED • ${counterpartName.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              if (state.conversations.length > 1) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    _stopMessagePolling();
                    ref
                        .read(messagingViewModelProvider.notifier)
                        .clearActiveConversation();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(color: t.line, width: 1),
                    ),
                    child: Text(
                      'THREADS',
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        Expanded(
          child: state.messages.isEmpty
              ? Center(
                  child: Container(
                    margin: const EdgeInsets.all(24),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(color: t.line, width: 1),
                    ),
                    child: Text(
                      'No messages yet. Start the shift conversation below.',
                      textAlign: TextAlign.center,
                      style: t.mono(size: 11, color: t.muted),
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  itemCount: state.messages.length,
                  itemBuilder: (context, index) {
                    final message = state.messages[index];
                    final isMe =
                        message.senderId == _effectiveUserId ||
                        _myAlternateIds.contains(message.senderId) ||
                        (_myEmail != null &&
                            message.senderId.toLowerCase() ==
                                _myEmail!.toLowerCase());

                    var displayMessage = message;
                    if (message.senderName.contains('@')) {
                      final conversation = state.activeConversation;
                      if (conversation != null) {
                        if (isMe) {
                          final nameFromCache =
                              _nameCache[message.senderName.toLowerCase()];
                          if (nameFromCache != null) {
                            displayMessage = message.copyWith(
                              senderName: nameFromCache,
                            );
                          }
                        } else {
                          final otherName = message.senderType == 'client'
                              ? conversation.clientName
                              : conversation.workerName;
                          if (otherName != null && otherName.isNotEmpty) {
                            displayMessage = message.copyWith(
                              senderName: otherName,
                            );
                          }
                        }
                      }
                    }

                    return MessageBubble(message: displayMessage, isMe: isMe);
                  },
                ),
        ),

        // Sticky composer bar
        Container(
          padding: EdgeInsets.fromLTRB(
            14,
            10,
            14,
            10 + (widget.embedded ? 0 : MediaQuery.of(context).padding.bottom),
          ),
          decoration: BoxDecoration(
            color: t.panel,
            border: Border(top: BorderSide(color: t.line, width: 2)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) {
                    if (!state.isSending) _sendMessage();
                  },
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w500,
                    color: t.text,
                  ),
                  cursorColor: t.lime,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: t.bg,
                    hintText: 'Type a message...',
                    hintStyle: t.mono(
                      size: 12,
                      weight: FontWeight.w500,
                      color: t.muted,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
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
                      borderSide: BorderSide(color: t.lime, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: state.isSending ? t.card : t.lime,
                child: InkWell(
                  onTap: state.isSending ? null : _sendMessage,
                  child: Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: state.isSending ? t.line : t.lime,
                        width: 1.5,
                      ),
                    ),
                    child: state.isSending
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: t.muted,
                            ),
                          )
                        : Icon(
                            Icons.send_rounded,
                            color: t.onPrimary,
                            size: 20,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showEncryptionInfo() {
    final t = TerminalTheme.forContext(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.lock_outline_rounded,
        title: const Text('SECURITY INFO'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current secure messaging protection:',
              style: t.display(
                size: 13,
                weight: FontWeight.w700,
                color: t.text,
              ),
            ),
            const SizedBox(height: 12),
            _buildEncryptionFeature(t, 'AES-256 message encryption'),
            _buildEncryptionFeature(t, 'Authenticated API requests'),
            _buildEncryptionFeature(t, 'Shift-scoped conversation access'),
            _buildEncryptionFeature(t, 'Assigned worker/client isolation'),
          ],
        ),
        actions: [
          BauhausActionButton(
            text: AppLocalizations.of(context)!.closeCaps,
            isSmall: true,
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
  }

  Widget _buildEncryptionFeature(TerminalThemeContext t, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space2),
      child: Row(
        children: [
          Container(width: 6, height: 6, color: t.lime),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: t.mono(size: 11, weight: FontWeight.w600, color: t.text),
            ),
          ),
        ],
      ),
    );
  }
}
