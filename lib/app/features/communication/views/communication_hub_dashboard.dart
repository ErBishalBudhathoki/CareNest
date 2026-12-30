import 'package:carenest/app/features/communication/models/communication_models.dart';
import 'package:carenest/app/features/communication/viewmodels/communication_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class CommunicationHubDashboard extends StatelessWidget {
  final String? userId;
  final String? organizationId;
  final String? currentUserId;

  const CommunicationHubDashboard({
    super.key,
    this.userId,
    this.organizationId,
    this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _CommunicationHubDashboardBody(
        userId: userId,
        organizationId: organizationId,
        currentUserId: currentUserId,
      ),
    );
  }
}

class _CommunicationHubDashboardBody extends ConsumerStatefulWidget {
  final String? userId;
  final String? organizationId;
  final String? currentUserId;

  const _CommunicationHubDashboardBody({
    this.userId,
    this.organizationId,
    this.currentUserId,
  });

  @override
  ConsumerState<_CommunicationHubDashboardBody> createState() =>
      _CommunicationHubDashboardState();
}

class _CommunicationHubDashboardState
    extends ConsumerState<_CommunicationHubDashboardBody> {
  int _selectedTab = 0;
  String _selectedChannel = 'SMS';
  String _selectedGroup = 'All Workers';
  final String _broadcastType = 'announcement';

  late final TextEditingController _messageController;
  late final TextEditingController _broadcastController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _subjectController;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _broadcastController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _subjectController = TextEditingController();
    if (widget.userId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(communicationViewModelProvider.notifier)
            .loadConversations(widget.userId!);
        ref.read(communicationViewModelProvider.notifier).loadTemplates();
        if (widget.organizationId != null) {
          ref
              .read(communicationViewModelProvider.notifier)
              .loadActiveBroadcasts(widget.organizationId!);
          ref
              .read(communicationViewModelProvider.notifier)
              .loadBroadcastHistory(widget.organizationId!);
        }
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _broadcastController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  OutlineInputBorder _inputBorder(Color color, [double width = 1.5]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(communicationViewModelProvider);
    final currentUserId = widget.currentUserId ?? '';
    final unreadTotal = state.conversations.fold<int>(
      0,
      (sum, c) => sum + c.unreadCount,
    );
    final activeBroadcastCount = state.activeBroadcasts
        .where((b) => !b.acknowledgments.contains(currentUserId))
        .length;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'COMMUNICATION HUB',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 6, height: 6, color: t.onPrimary),
                    const SizedBox(width: 5),
                    Text(
                      'LIVE',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.onPrimary,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // KPI telemetry strip
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TerminalKpiTile(
                    label: 'UNREAD',
                    value: '$unreadTotal',
                    accent: unreadTotal > 0 ? t.lime : t.line,
                    valueColor: unreadTotal > 0 ? t.lime : t.text,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'THREADS',
                    value: '${state.conversations.length}',
                    accent: t.line,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'BROADCASTS',
                    value: '$activeBroadcastCount',
                    accent: activeBroadcastCount > 0 ? t.orange : t.line,
                    valueColor: activeBroadcastCount > 0 ? t.orange : t.text,
                  ),
                ),
              ],
            ),
          ),
          // Tab selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TerminalFilterBar(
              labels: const ['INBOX', 'COMPOSE', 'BROADCAST'],
              selectedIndex: _selectedTab,
              onSelected: (index) => setState(() => _selectedTab = index),
            ),
          ),
          const SizedBox(height: 4),
          // Content
          Expanded(
            child: _selectedTab == 0
                ? _buildInboxTab(t, state)
                : _selectedTab == 1
                ? _buildComposeTab(t, state)
                : _buildBroadcastTab(t, state),
          ),
        ],
      ),
    );
  }

  Widget _buildInboxTab(TerminalThemeContext t, CommunicationState state) {
    if (state.isLoading) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }

    if (state.conversations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            stripeColor: t.line,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.inbox_outlined, color: t.muted, size: 38),
                const SizedBox(height: 12),
                Text(
                  'NO CONVERSATIONS',
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'You have no conversations yet',
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 11.5,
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

    final unreadCount = state.conversations
        .where((c) => c.unreadCount > 0)
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        TerminalSectionBar(
          title: 'ACTIVE THREADS',
          trailing: '$unreadCount PRIORITY',
          accent: t.lime,
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < state.conversations.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildConversationTile(t, state.conversations[i]),
        ],
      ],
    );
  }

  Widget _buildConversationTile(
    TerminalThemeContext t,
    Conversation conversation,
  ) {
    final bool hasUnread = conversation.unreadCount > 0;
    final String participantName = conversation.participantName;
    final String lastMessage = conversation.lastMessage;

    return InkWell(
      onTap: () {
        ref
            .read(communicationViewModelProvider.notifier)
            .loadMessages(conversation.conversationId);
        _showConversationDialog(context, participantName);
      },
      child: TerminalPanel(
        borderColor: hasUnread ? t.lime : t.line,
        stripeColor: hasUnread ? t.lime : t.line,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            TerminalMonogramTile(
              name: participantName,
              accent: hasUnread ? t.lime : t.muted,
              size: 42,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          participantName.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.display(
                            size: 14,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (hasUnread)
                        TerminalStatusChip(
                          label: '${conversation.unreadCount}',
                          color: t.lime,
                          filled: true,
                          fontSize: 10,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                        )
                      else
                        Icon(Icons.chevron_right, color: t.muted, size: 18),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    lastMessage,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w500,
                      color: t.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposeTab(TerminalThemeContext t, CommunicationState state) {
    final channels = ['In-App', 'SMS', 'Email'];
    final selectedChannelIndex = channels.indexOf(_selectedChannel);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(title: 'NEW MESSAGE', accent: t.lime),
          const SizedBox(height: 12),
          TerminalPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CHANNEL',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                TerminalFilterBar(
                  labels: channels,
                  selectedIndex: selectedChannelIndex < 0
                      ? 1
                      : selectedChannelIndex,
                  onSelected: (index) =>
                      setState(() => _selectedChannel = channels[index]),
                ),
                const SizedBox(height: 18),
                if (_selectedChannel == 'SMS') ...[
                  Text(
                    'RECIPIENT PHONE',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: t.muted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    style: t.mono(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: t.text,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      hintText: '+61 4XX XXX XXX',
                      filled: true,
                      fillColor: t.bg,
                      border: _inputBorder(t.line),
                      enabledBorder: _inputBorder(t.line),
                      focusedBorder: _inputBorder(t.lime, 2),
                    ),
                  ),
                  const SizedBox(height: 14),
                ] else if (_selectedChannel == 'Email') ...[
                  Text(
                    'RECIPIENT EMAIL',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: t.muted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: t.mono(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: t.text,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      hintText: 'employee@example.com',
                      filled: true,
                      fillColor: t.bg,
                      border: _inputBorder(t.line),
                      enabledBorder: _inputBorder(t.line),
                      focusedBorder: _inputBorder(t.lime, 2),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _subjectController,
                    style: t.mono(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: t.text,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Subject',
                      hintText: 'Message subject...',
                      filled: true,
                      fillColor: t.bg,
                      border: _inputBorder(t.line),
                      enabledBorder: _inputBorder(t.line),
                      focusedBorder: _inputBorder(t.lime, 2),
                    ),
                  ),
                  const SizedBox(height: 14),
                ] else ...[
                  Text(
                    'RECIPIENT',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: t.muted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: t.bg,
                      border: Border.all(color: t.line, width: 1.5),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _selectedGroup,
                        dropdownColor: t.panel,
                        style: t.mono(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: t.text,
                        ),
                        items:
                            [
                                  'All Workers',
                                  'Active Workers',
                                  'Managers',
                                  'Clients',
                                ]
                                .map(
                                  (g) => DropdownMenuItem(
                                    value: g,
                                    child: Text(g),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedGroup = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextField(
                  controller: _messageController,
                  maxLines: _selectedChannel == 'Email' ? 8 : 4,
                  style: t.mono(
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: t.text,
                    height: 1.4,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Message',
                    hintText: _selectedChannel == 'SMS'
                        ? 'Type SMS (160 chars)...'
                        : _selectedChannel == 'Email'
                        ? 'Type email body...'
                        : 'Type your in-app message...',
                    filled: true,
                    fillColor: t.bg,
                    border: _inputBorder(t.line),
                    enabledBorder: _inputBorder(t.line),
                    focusedBorder: _inputBorder(t.lime, 2),
                  ),
                ),
                const SizedBox(height: 18),
                TerminalActionButton(
                  onPressed: state.isSending ? null : () => _sendMessage(),
                  isLoading: state.isSending,
                  label: state.isSending
                      ? 'SENDING...'
                      : 'SEND $_selectedChannel',
                  icon: _selectedChannel == 'SMS'
                      ? Icons.sms
                      : _selectedChannel == 'Email'
                      ? Icons.email
                      : Icons.send,
                ),
              ],
            ),
          ),
          // Templates
          if (state.templates.isNotEmpty) ...[
            const SizedBox(height: 22),
            TerminalSectionBar(
              title: 'MESSAGE TEMPLATES',
              trailing: '${state.templates.length} READY',
              accent: t.orange,
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < state.templates.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              TerminalPanel(
                stripeColor: t.orange,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.description_outlined, color: t.orange, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.templates[i].name.toUpperCase(),
                            style: t.display(
                              size: 13,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            state.templates[i].content,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w500,
                              color: t.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    TerminalActionButton(
                      label: 'USE',
                      icon: Icons.add,
                      expand: false,
                      height: 34,
                      background: t.orange,
                      onPressed: () => setState(
                        () => _messageController.text =
                            state.templates[i].content,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    if (_selectedChannel == 'SMS') {
      final phone = _phoneController.text.trim();
      if (phone.isEmpty) {
        final t = TerminalTheme.forContext(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please enter a phone number',
              style: t.mono(
                size: 12,
                weight: FontWeight.w700,
                color: terminalInkOn(t.error),
              ),
            ),
            backgroundColor: t.error,
          ),
        );
        return;
      }

      // Launch SMS intent
      final Uri smsUri = Uri(
        scheme: 'sms',
        path: phone,
        queryParameters: <String, String>{'body': message},
      );

      try {
        if (await canLaunchUrl(smsUri)) {
          await launchUrl(smsUri);
        } else {
          throw 'Could not launch SMS app';
        }
      } catch (e) {
        if (mounted) {
          final t = TerminalTheme.forContext(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Error launching SMS app: $e',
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
        return; // Don't log if we couldn't even launch it
      }
    } else if (_selectedChannel == 'Email') {
      final email = _emailController.text.trim();
      final subject = _subjectController.text.trim();
      if (email.isEmpty) {
        final t = TerminalTheme.forContext(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please enter an email address',
              style: t.mono(
                size: 12,
                weight: FontWeight.w700,
                color: terminalInkOn(t.error),
              ),
            ),
            backgroundColor: t.error,
          ),
        );
        return;
      }

      final Uri emailUri = Uri(
        scheme: 'mailto',
        path: email,
        query:
            'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(message)}',
      );

      try {
        if (await canLaunchUrl(emailUri)) {
          await launchUrl(emailUri);
        }
      } catch (e) {
        // Proceed to log failure or success anyway
      }
    }

    // Log to backend
    final success = await ref
        .read(communicationViewModelProvider.notifier)
        .sendMessage({
          'userId': widget.userId,
          'message': message,
          'channel': _selectedChannel,
          'group': _selectedChannel == 'In-App'
              ? _selectedGroup
              : (_selectedChannel == 'SMS'
                    ? _phoneController.text
                    : _emailController.text),
          'timestamp': DateTime.now().toIso8601String(),
        });
    if (mounted) {
      final t = TerminalTheme.forContext(context);
      final bg = success ? t.lime : t.orange;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? '$_selectedChannel sent and logged!'
                : 'Logged offline/Failed to log',
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(bg),
            ),
          ),
          backgroundColor: bg,
        ),
      );
      if (success) _messageController.clear();
    }
  }

  Widget _buildBroadcastTab(TerminalThemeContext t, CommunicationState state) {
    final currentUserId = widget.currentUserId ?? '';
    final active = state.activeBroadcasts
        .where((b) => !b.acknowledgments.contains(currentUserId))
        .toList();
    final hasActive = active.isNotEmpty;
    final accent = hasActive ? t.orange : t.cobalt;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TerminalSectionBar(
                  title: hasActive ? 'ACTIVE BROADCASTS' : 'BROADCAST CHANNEL',
                  trailing: hasActive ? '${active.length} ACTIVE' : 'ALL CLEAR',
                  accent: accent,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  if (widget.organizationId != null) {
                    ref
                        .read(communicationViewModelProvider.notifier)
                        .loadActiveBroadcasts(widget.organizationId!);
                  }
                },
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Icon(Icons.refresh, color: t.text, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TerminalPanel(
            borderColor: accent,
            borderWidth: 1.5,
            stripeColor: accent,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!hasActive)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.check_box_outlined, color: t.lime, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'No active broadcasts — all clear.',
                            style: t.mono(
                              size: 11.5,
                              weight: FontWeight.w600,
                              color: t.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...active.map(
                    (b) => _CommsBroadcastTile(
                      broadcast: b,
                      onAcknowledge: () {
                        ref
                            .read(communicationViewModelProvider.notifier)
                            .acknowledgeBroadcast(b.id, currentUserId);
                      },
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TerminalActionButton(
                    label: 'SEND BROADCAST',
                    icon: Icons.campaign,
                    background: t.cobalt,
                    onPressed: () => _showBroadcastDialog(context, state),
                  ),
                ),
              ],
            ),
          ),
          // Broadcast History
          if (state.broadcastHistory.isNotEmpty) ...[
            const SizedBox(height: 22),
            TerminalSectionBar(
              title: 'BROADCAST HISTORY',
              trailing: '${state.broadcastHistory.length} LOGGED',
              accent: t.cobalt,
            ),
            const SizedBox(height: 12),
            ...state.broadcastHistory.map(
              (b) => _CommsBroadcastHistoryTile(broadcast: b),
            ),
          ],
        ],
      ),
    );
  }

  void _showBroadcastDialog(BuildContext context, CommunicationState state) {
    final msgCtrl = TextEditingController();
    String type = _broadcastType;
    String group = _selectedGroup;

    showDialog(
      context: context,
      builder: (ctx) => Theme(
        data: TerminalTheme.ambient(context),
        child: Builder(
          builder: (themedCtx) {
            final t = TerminalTheme.forContext(themedCtx);
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 24,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.cobalt, width: 2),
                ),
                child: StatefulBuilder(
                  builder: (ctx, setS) => Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        color: t.cobalt,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.campaign,
                              color: terminalInkOn(t.cobalt),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'SEND BROADCAST',
                              style: t.display(
                                size: 15,
                                weight: FontWeight.w800,
                                color: terminalInkOn(t.cobalt),
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.65,
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TYPE',
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w800,
                                  color: t.muted,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TerminalFilterBar(
                                labels: const [
                                  'announcement',
                                  'reminder',
                                  'update',
                                ],
                                selectedIndex: [
                                  'announcement',
                                  'reminder',
                                  'update',
                                ].indexOf(type),
                                onSelected: (idx) => setS(
                                  () => type = [
                                    'announcement',
                                    'reminder',
                                    'update',
                                  ][idx],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'TARGET GROUP',
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w800,
                                  color: t.muted,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: t.bg,
                                  border: Border.all(color: t.line, width: 1.5),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value: group,
                                    dropdownColor: t.panel,
                                    style: t.mono(
                                      size: 12,
                                      weight: FontWeight.w600,
                                      color: t.text,
                                    ),
                                    items:
                                        [
                                              'All Workers',
                                              'Active Workers',
                                              'Managers',
                                              'Clients',
                                            ]
                                            .map(
                                              (g) => DropdownMenuItem(
                                                value: g,
                                                child: Text(g),
                                              ),
                                            )
                                            .toList(),
                                    onChanged: (v) {
                                      if (v != null) setS(() => group = v);
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'MESSAGE',
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w800,
                                  color: t.muted,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: msgCtrl,
                                maxLines: 4,
                                style: t.mono(
                                  size: 12,
                                  weight: FontWeight.w500,
                                  color: t.text,
                                ),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: t.bg,
                                  hintText: 'Type your broadcast message...',
                                  border: _inputBorder(t.line),
                                  enabledBorder: _inputBorder(t.line),
                                  focusedBorder: _inputBorder(t.cobalt, 2),
                                  contentPadding: const EdgeInsets.all(12),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: TerminalActionButton(
                                      label: 'CANCEL',
                                      outlined: true,
                                      height: 40,
                                      onPressed: () => Navigator.pop(ctx),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TerminalActionButton(
                                      label: 'BROADCAST',
                                      background: t.cobalt,
                                      height: 40,
                                      onPressed: () async {
                                        final msg = msgCtrl.text.trim();
                                        if (msg.isEmpty) return;
                                        Navigator.pop(ctx);
                                        final success = await ref
                                            .read(
                                              communicationViewModelProvider
                                                  .notifier,
                                            )
                                            .broadcastMessage({
                                              'organizationId':
                                                  widget.organizationId,
                                              'group': group,
                                              'type': type,
                                              'message': msg,
                                              'timestamp': DateTime.now()
                                                  .toIso8601String(),
                                            });
                                        if (context.mounted) {
                                          final bt = TerminalTheme.forContext(
                                            context,
                                          );
                                          final bg = success
                                              ? bt.lime
                                              : bt.error;
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                success
                                                    ? 'Broadcast sent!'
                                                    : 'Failed to send broadcast',
                                                style: bt.mono(
                                                  size: 12,
                                                  weight: FontWeight.w700,
                                                  color: terminalInkOn(bg),
                                                ),
                                              ),
                                              backgroundColor: bg,
                                            ),
                                          );
                                        }
                                      },
                                    ),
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
            );
          },
        ),
      ),
    );
  }

  void _showConversationDialog(BuildContext context, String participantName) {
    final state = ref.read(communicationViewModelProvider);

    showDialog(
      context: context,
      builder: (dialogContext) => Theme(
        data: TerminalTheme.ambient(context),
        child: Builder(
          builder: (themedCtx) {
            final t = TerminalTheme.forContext(themedCtx);
            return AlertDialog(
              backgroundColor: t.panel,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
                side: BorderSide(color: t.lime, width: 2),
              ),
              titlePadding: EdgeInsets.zero,
              title: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: t.cobalt,
                  border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
                ),
                child: Text(
                  participantName.toUpperCase(),
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: terminalInkOn(t.cobalt),
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 360,
                child: state.messages.isEmpty
                    ? Center(
                        child: Text(
                          'No messages',
                          style: t.mono(
                            size: 12,
                            weight: FontWeight.w600,
                            color: t.muted,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: state.messages.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final message = state.messages[index];
                          return TerminalPanel(
                            color: t.card,
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  message.message,
                                  style: t.mono(
                                    size: 12,
                                    weight: FontWeight.w500,
                                    color: t.text,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  message.sentAt,
                                  style: t.mono(
                                    size: 9.5,
                                    weight: FontWeight.w600,
                                    color: t.muted,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              actions: [
                TerminalActionButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  label: 'CLOSE',
                  expand: false,
                  height: 36,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CommsBroadcastTile extends StatelessWidget {
  final HubBroadcastMessage broadcast;
  final VoidCallback onAcknowledge;

  const _CommsBroadcastTile({
    required this.broadcast,
    required this.onAcknowledge,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.line, width: 1)),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: broadcast.type,
                color: t.cobalt,
                filled: true,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'From: ${broadcast.initiatorName} • ${broadcast.group}',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${broadcast.createdAt.hour}:${broadcast.createdAt.minute.toString().padLeft(2, '0')}',
                style: t.mono(size: 10, weight: FontWeight.w700, color: t.text),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            broadcast.message,
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TerminalActionButton(
              onPressed: onAcknowledge,
              label: 'ACKNOWLEDGE',
              icon: Icons.check,
              expand: false,
              height: 34,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommsBroadcastHistoryTile extends StatelessWidget {
  final HubBroadcastMessage broadcast;

  const _CommsBroadcastHistoryTile({required this.broadcast});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final now = DateTime.now();
    final diff = now.difference(broadcast.createdAt);
    String timeAgo;
    if (diff.inDays > 0) {
      timeAgo = '${diff.inDays}d ago';
    } else if (diff.inHours > 0) {
      timeAgo = '${diff.inHours}h ago';
    } else {
      timeAgo = '${diff.inMinutes}m ago';
    }

    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 10),
      stripeColor: t.line,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: broadcast.type,
                color: t.cobalt,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
              const Spacer(),
              Text(
                timeAgo.toUpperCase(),
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            broadcast.message,
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.35,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.group, size: 13, color: t.muted),
              const SizedBox(width: 5),
              Text(
                broadcast.group,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w600,
                  color: t.muted,
                ),
              ),
              const Spacer(),
              TerminalStatusChip(
                label: '${broadcast.acknowledgments.length} ACK',
                color: t.lime,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
