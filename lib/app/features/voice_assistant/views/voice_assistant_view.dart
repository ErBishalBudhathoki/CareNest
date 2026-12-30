import 'package:carenest/app/features/Appointment/views/schedule_assignment.dart';
import 'package:carenest/app/features/Appointment/views/select_employee_view.dart';
import 'package:carenest/app/features/admin/views/admin_dashboard_view.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/client/views/client_list_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/views/invoice_list_view.dart';
import 'package:carenest/app/features/notifications/views/notification_list_view.dart';
import 'package:carenest/app/features/schedule/views/schedule_dashboard_screen.dart';
import 'package:carenest/app/features/voice_assistant/models/voice_models.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../providers/voice_providers.dart';

/// Dark Kinetic Terminal wrapper for the voice assistant screen.
class VoiceAssistantView extends StatelessWidget {
  const VoiceAssistantView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _VoiceAssistantViewBody(),
    );
  }
}

/// Voice commands that open an admin-only surface. `_openSuggestedRoute`
/// builds these destinations with a direct MaterialPageRoute push, which
/// bypasses AppPages.guardAdminRoute entirely (that guard only wraps named
/// routes). Without this check an Employee/Client who deep-links into the
/// voice assistant could reach Invoice Operations / Configuration & Finance
/// widgets. Backend RBAC still refuses the API calls — this is the UI-side
/// defence-in-depth half. `notification_center` is intentionally excluded.
const Set<String> adminOnlyVoiceRoutes = {
  'client_list',
  'invoice_list',
  'schedule_dashboard',
  'assign_c2e',
  'assignment_schedule',
  'admin_dashboard',
};

/// Pure decision helper so the bypass can be asserted in a unit test without
/// pumping the speech-to-text plugin. Owner/manager roles resolve to
/// UserRole.admin (see UserRoleResolver), matching backend ADMIN_ROLE_TAGS.
bool isVoiceDestinationAllowed(String? suggestedRoute, UserRole? role) {
  if (suggestedRoute == null || suggestedRoute.isEmpty) return false;
  if (!adminOnlyVoiceRoutes.contains(suggestedRoute)) return true;
  return role == UserRole.admin;
}

class _VoiceAssistantViewBody extends ConsumerStatefulWidget {
  const _VoiceAssistantViewBody();

  @override
  ConsumerState<_VoiceAssistantViewBody> createState() =>
      _VoiceAssistantViewState();
}

class _VoiceAssistantViewState extends ConsumerState<_VoiceAssistantViewBody> {
  final TextEditingController _controller = TextEditingController();
  final SharedPreferencesUtils _prefs = SharedPreferencesUtils();
  late final stt.SpeechToText _speechToText;

  bool _speechEnabled = false;
  bool _isInitialized = false;

  static const _activeWaveHeights = <double>[
    14,
    28,
    20,
    40,
    24,
    46,
    30,
    48,
    26,
    38,
    46,
    22,
    36,
    26,
    42,
    18,
    32,
    16,
  ];

  @override
  void initState() {
    super.initState();
    _speechToText = stt.SpeechToText();
    _initializeVoiceAssistant();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(voiceViewModelProvider.notifier).loadHistory();
    });
  }

  Future<void> _initializeVoiceAssistant() async {
    try {
      await _prefs.init();
      final isAvailable = await _speechToText.initialize();
      if (!mounted) return;
      setState(() {
        _speechEnabled = isAvailable;
        _isInitialized = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _speechEnabled = false;
        _isInitialized = true;
      });
      _showSnackBar('Failed to initialize speech recognition.', isError: true);
    }
  }

  Future<bool> _ensureMicrophonePermission() async {
    var status = await Permission.microphone.status;
    if (status.isGranted) return true;
    status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<void> _toggleSpeech() async {
    if (!_isInitialized || !_speechEnabled) {
      _showSnackBar(
        'Speech recognition is not available on this device.',
        isError: true,
      );
      return;
    }

    if (_speechToText.isListening) {
      await _speechToText.stop();
      if (mounted) setState(() {});
      return;
    }

    final hasPermission = await _ensureMicrophonePermission();
    if (!hasPermission) {
      _showSnackBar(
        'Microphone permission is required for voice commands.',
        isError: true,
      );
      return;
    }

    await _speechToText.listen(
      onResult: _onSpeechResult,
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.confirmation,
      ),
    );

    if (mounted) setState(() {});
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!mounted) return;

    setState(() {
      _controller.text = result.recognizedWords;
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    });
  }

  Future<void> _processCommand(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final command = await ref
        .read(voiceViewModelProvider.notifier)
        .processCommand(
          trimmed,
          context: const {
            'sourceScreen': 'voice_assistant',
            'assistantScope': 'app_only',
          },
        );

    _controller.clear();

    if (!mounted) return;

    if (command == null) {
      final error = ref.read(voiceViewModelProvider).errorMessage;
      if (error != null && error.isNotEmpty) {
        _showSnackBar(error, isError: true);
      }
      return;
    }

    if (command.executed &&
        command.actionType == 'navigate' &&
        command.canOpenRoute) {
      await _openSuggestedRoute(command);
      return;
    }

    if (command.errorMessage != null && command.errorMessage!.isNotEmpty) {
      _showSnackBar(command.errorMessage!, isError: true);
    }
  }

  Future<void> _openSuggestedRoute(VoiceCommand command) async {
    final suggestedRoute = command.suggestedRoute;
    if (suggestedRoute == null || suggestedRoute.isEmpty) return;
    final routeData = command.resultData ?? const <String, dynamic>{};
    final navigationContext = routeData['navigationContext'] is Map
        ? Map<String, dynamic>.from(routeData['navigationContext'] as Map)
        : const <String, dynamic>{};

    await _prefs.init();
    if (!isVoiceDestinationAllowed(suggestedRoute, _prefs.getRole())) {
      _showSnackBar(
        'This action is available to administrators only.',
        isError: true,
      );
      return;
    }
    final organizationId = _prefs.getOrganizationId() ?? '';
    final userEmail = await _prefs.getUserEmailFromSharedPreferences() ?? '';

    Widget? destination;
    switch (suggestedRoute) {
      case 'client_list':
        destination = const ClientListView();
        break;
      case 'invoice_list':
        if (organizationId.isEmpty || userEmail.isEmpty) {
          _showSnackBar(
            'User session data is missing for invoices.',
            isError: true,
          );
          return;
        }
        destination = InvoiceListView(
          organizationId: organizationId,
          userEmail: userEmail,
        );
        break;
      case 'schedule_dashboard':
        if (organizationId.isEmpty) {
          _showSnackBar(
            'Organization context is required for schedule.',
            isError: true,
          );
          return;
        }
        destination = ScheduleDashboardScreen(
          organizationId: organizationId,
          userEmail: userEmail.isEmpty ? null : userEmail,
          isAdmin: true,
        );
        break;
      case 'notification_center':
        destination = const NotificationListView();
        break;
      case 'assign_c2e':
        destination = const AssignC2E();
        break;
      case 'assignment_schedule':
        final assignmentUserEmail =
            navigationContext['userEmail']?.toString().trim() ?? '';
        final clientEmail =
            navigationContext['clientEmail']?.toString().trim() ?? '';
        final clientId = navigationContext['clientId']?.toString().trim();
        final assignmentOrganizationId =
            navigationContext['organizationId']?.toString().trim() ?? '';
        if (assignmentUserEmail.isEmpty || clientEmail.isEmpty) {
          _showSnackBar(
            'Employee and client context are required for assignment.',
            isError: true,
          );
          return;
        }
        destination = ScheduleAssignment(
          userEmail: assignmentUserEmail,
          clientEmail: clientEmail,
          clientId: (clientId == null || clientId.isEmpty) ? null : clientId,
          organizationId: assignmentOrganizationId.isEmpty
              ? (organizationId.isEmpty ? null : organizationId)
              : assignmentOrganizationId,
          initialDate: navigationContext['date']?.toString(),
          initialStartTime: navigationContext['startTime']?.toString(),
          initialEndTime: navigationContext['endTime']?.toString(),
          initialBreakValue: navigationContext['breakValue']?.toString(),
          initialHighIntensity: navigationContext['highIntensity'] is bool
              ? navigationContext['highIntensity'] as bool
              : null,
          initialNdisItem: navigationContext['ndisItem'] is Map
              ? Map<String, dynamic>.from(navigationContext['ndisItem'] as Map)
              : null,
        );
        break;
      case 'admin_dashboard':
        if (userEmail.isEmpty) {
          _showSnackBar(
            'User session data is missing for dashboard.',
            isError: true,
          );
          return;
        }
        destination = AdminDashboardView(
          email: userEmail,
          organizationId: organizationId.isEmpty ? null : organizationId,
        );
        break;
      default:
        return;
    }

    if (!mounted || destination == null) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => destination!));
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final bg = isError ? t.error : t.lime;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(
            size: 12,
            weight: FontWeight.w700,
            color: terminalInkOn(bg),
          ),
        ),
        backgroundColor: bg,
      ),
    );
  }

  @override
  void dispose() {
    _speechToText.stop();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final viewModel = ref.watch(voiceViewModelProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: const TerminalAppBar(
        title: 'Voice Assistant',
        subtitle: 'NDIS // AUDIO',
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              children: [
                _buildStatusBanner(t),
                const SizedBox(height: 12),
                _buildAudioStreamPanel(t),
                const SizedBox(height: 12),
                _buildCapabilitiesCard(t),
                if (viewModel.errorMessage != null &&
                    viewModel.errorMessage!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  TerminalNoticeBanner(
                    message: viewModel.errorMessage!,
                    isError: true,
                  ),
                ],
                const SizedBox(height: 16),
                TerminalSectionBar(
                  title: 'COMMAND LOG',
                  trailing: '${viewModel.history.length} ENTRIES',
                  accent: t.lime,
                ),
                const SizedBox(height: 10),
                if (viewModel.history.isEmpty)
                  _buildEmptyState(t)
                else
                  for (final cmd in viewModel.history)
                    _buildCommandCard(t, cmd),
              ],
            ),
          ),
          if (viewModel.isProcessing)
            LinearProgressIndicator(
              minHeight: 3,
              color: t.lime,
              backgroundColor: t.line,
            ),
          _buildComposer(t),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(TerminalThemeContext t) {
    final isListening = _speechToText.isListening;
    final accent = isListening ? t.orange : (_speechEnabled ? t.lime : t.muted);
    final statusLabel = isListening
        ? 'LISTENING // ACTIVE'
        : (_speechEnabled ? 'VOICE // STANDBY' : 'VOICE // OFFLINE');

    return TerminalContextBanner(
      label: statusLabel,
      title: 'APP-SCOPED ASSISTANT',
      accent: accent,
      trailing: TerminalStatusChip(
        label: isListening ? 'LIVE' : (_speechEnabled ? 'READY' : 'OFFLINE'),
        color: accent,
        showLed: isListening,
      ),
    );
  }

  Widget _buildAudioStreamPanel(TerminalThemeContext t) {
    final isListening = _speechToText.isListening;
    final barColor = isListening ? t.lime : t.line;

    return TerminalPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'AUDIO_STREAM // VOICE INPUT',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Text(
                isListening ? 'ACTIVE' : 'STANDBY',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: isListening ? t.lime : t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < _activeWaveHeights.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: isListening
                          ? _activeWaveHeights[i]
                          : 8 + ((i * 7) % 10).toDouble(),
                      color: barColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCapabilitiesCard(TerminalThemeContext t) {
    const capabilities = [
      'Dashboard summary',
      'Clients',
      'Schedule',
      'Invoices',
      'Notifications',
      'Open screens',
    ];

    return TerminalPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This assistant is limited to in-app tasks only. Try commands like "show today summary", "find client John", "show overdue invoices", or "open schedule".',
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: capabilities
                .map(
                  (capability) => TerminalStatusChip(
                    label: capability,
                    color: t.line,
                    fontSize: 9.5,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(TerminalThemeContext t) {
    return TerminalPanel(
      padding: const EdgeInsets.all(20),
      child: Text(
        'No commands yet. Ask about clients, schedule, invoices, notifications, or app navigation.',
        textAlign: TextAlign.center,
        style: t.mono(
          size: 11.5,
          weight: FontWeight.w500,
          color: t.muted,
          height: 1.45,
        ),
      ),
    );
  }

  Widget _buildComposer(TerminalThemeContext t) {
    final isListening = _speechToText.isListening;
    final micBg = isListening ? t.error : (_speechEnabled ? t.lime : t.card);
    final micFg = isListening
        ? terminalInkOn(t.error)
        : (_speechEnabled ? terminalInkOn(t.lime) : t.muted);

    return TerminalBottomActionBar(
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              minLines: 1,
              maxLines: 3,
              style: t.mono(size: 12.5, weight: FontWeight.w600, color: t.text),
              decoration: InputDecoration(
                hintText: 'Ask about this app...',
                filled: true,
                fillColor: t.bg,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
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
              onSubmitted: _processCommand,
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: micBg,
            child: InkWell(
              onTap: _toggleSpeech,
              child: Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isListening || _speechEnabled ? micBg : t.line,
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  isListening ? Icons.mic : Icons.mic_none,
                  color: micFg,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: t.cobalt,
            child: InkWell(
              onTap: () => _processCommand(_controller.text),
              child: Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: t.cobalt, width: 1.5),
                ),
                child: Icon(
                  Icons.send_rounded,
                  color: terminalInkOn(t.cobalt),
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommandCard(TerminalThemeContext t, VoiceCommand command) {
    final preview = _buildResultPreview(t, command);
    final showOpenInAppButton =
        command.canOpenRoute &&
        !(command.detectedIntent == 'assignment_manage' && !command.executed);

    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 12),
      stripeColor: command.executed ? t.lime : t.orange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '"${command.commandText}"',
            style: t.display(size: 14, weight: FontWeight.w800, color: t.text),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              TerminalStatusChip(
                label: command.detectedIntent,
                color: t.lime,
                fontSize: 9.5,
              ),
              TerminalStatusChip(
                label: command.executed ? 'Executed' : 'Needs attention',
                color: command.executed ? t.lime : t.orange,
                fontSize: 9.5,
              ),
              if (command.actionType.isNotEmpty)
                TerminalStatusChip(
                  label: command.actionType,
                  color: t.line,
                  fontSize: 9.5,
                ),
              TerminalStatusChip(
                label: command.executionMode == 'agent' ? 'Agent' : 'Fallback',
                color: command.executionMode == 'agent' ? t.cobalt : t.muted,
                fontSize: 9.5,
              ),
            ],
          ),
          if (command.executionMode == 'agent' ||
              (command.agentModel != null && command.agentModel!.isNotEmpty) ||
              command.toolCalls.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              [
                if (command.executionMode == 'agent') 'Mode: agent',
                if (command.executionMode != 'agent') 'Mode: fallback_rule',
                if (command.agentModel != null &&
                    command.agentModel!.isNotEmpty)
                  'Model: ${command.agentModel}',
                if (command.toolCalls.isNotEmpty)
                  'Tools: ${command.toolCalls.join(', ')}',
              ].join('  •  '),
              style: t.mono(size: 10, weight: FontWeight.w600, color: t.muted),
            ),
          ],
          if (command.responseText.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              command.responseText,
              style: t.mono(
                size: 12,
                weight: FontWeight.w500,
                color: t.text,
                height: 1.4,
              ),
            ),
          ],
          if (preview != null) ...[const SizedBox(height: 12), preview],
          if (command.suggestions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: command.suggestions
                  .map(
                    (suggestion) => InkWell(
                      onTap: () {
                        _controller.text = suggestion;
                        _controller.selection = TextSelection.collapsed(
                          offset: _controller.text.length,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: t.card,
                          border: Border.all(color: t.line, width: 1),
                        ),
                        child: Text(
                          suggestion,
                          style: t.mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: t.text,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (showOpenInAppButton) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TerminalActionButton(
                onPressed: () => _openSuggestedRoute(command),
                icon: Icons.open_in_new,
                label: AppLocalizations.of(context)!.openInApp,
                outlined: true,
                expand: false,
                height: 36,
                uppercase: false,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget? _buildResultPreview(TerminalThemeContext t, VoiceCommand command) {
    final data = command.resultData;
    if (data == null || data.isEmpty) return null;

    switch (command.detectedIntent) {
      case 'capabilities_help':
        final capabilities =
            (data['capabilities'] as List<dynamic>? ?? const [])
                .map((item) => item.toString())
                .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: capabilities
              .map(
                (capability) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '• $capability',
                    style: t.mono(
                      size: 11.5,
                      weight: FontWeight.w500,
                      color: t.text,
                    ),
                  ),
                ),
              )
              .toList(),
        );
      case 'dashboard_summary':
        return Row(
          children: [
            Expanded(
              child: TerminalKpiTile(
                label: 'Appointments',
                value: '${data['appointmentsToday'] ?? 0}',
                accent: t.lime,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: 'Clients',
                value: '${data['activeClients'] ?? 0}',
                accent: t.cobalt,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: 'Unread',
                value: '${data['unreadNotifications'] ?? 0}',
                accent: t.orange,
              ),
            ),
          ],
        );
      case 'client_lookup':
        return _buildPreviewList(
          t,
          (data['clients'] as List<dynamic>? ?? const [])
              .map(
                (item) => _renderClientPreview(
                  t,
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList(),
        );
      case 'schedule_overview':
        return _buildPreviewList(
          t,
          (data['items'] as List<dynamic>? ?? const [])
              .map(
                (item) => _renderSchedulePreview(
                  t,
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList(),
        );
      case 'invoice_summary':
        return _buildPreviewList(
          t,
          (data['invoices'] as List<dynamic>? ?? const [])
              .map(
                (item) => _renderInvoicePreview(
                  t,
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList(),
        );
      case 'notification_summary':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'UNREAD: ${data['unreadCount'] ?? 0}',
              style: t.mono(size: 11, weight: FontWeight.w800, color: t.lime),
            ),
            const SizedBox(height: 8),
            _buildPreviewList(
              t,
              (data['notifications'] as List<dynamic>? ?? const [])
                  .map(
                    (item) => _renderNotificationPreview(
                      t,
                      Map<String, dynamic>.from(item as Map),
                    ),
                  )
                  .toList(),
            ),
          ],
        );
      case 'mark_notifications_read':
        return Text(
          'Marked: ${data['markedCount'] ?? 0}',
          style: t.mono(size: 12, weight: FontWeight.w700, color: t.lime),
        );
      case 'assignment_manage':
        return _buildAssignmentPreview(t, data);
      default:
        return null;
    }
  }

  Widget _buildPreviewList(TerminalThemeContext t, List<Widget> children) {
    if (children.isEmpty) {
      return Text(
        'No matching app data to preview.',
        style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
      );
    }

    return Column(
      children: children
          .map(
            (child) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: child,
            ),
          )
          .toList(),
    );
  }

  Widget _renderClientPreview(
    TerminalThemeContext t,
    Map<String, dynamic> client,
  ) {
    final name = client['name']?.toString().trim() ?? '';
    final phone = client['phone']?.toString().trim() ?? '';
    return _previewTile(
      t,
      title: name.isNotEmpty ? name : 'Unknown client',
      subtitle: phone,
    );
  }

  Widget _renderSchedulePreview(
    TerminalThemeContext t,
    Map<String, dynamic> item,
  ) {
    final date = item['date']?.toString() ?? '';
    final start = item['startTime']?.toString() ?? '';
    final end = item['endTime']?.toString() ?? '';
    final client = item['clientName']?.toString() ?? 'Unknown client';

    return _previewTile(t, title: client, subtitle: '$date • $start - $end');
  }

  Widget _renderInvoicePreview(
    TerminalThemeContext t,
    Map<String, dynamic> invoice,
  ) {
    final invoiceNumber = invoice['invoiceNumber']?.toString() ?? 'Invoice';
    final clientName = invoice['clientName']?.toString() ?? 'Unknown client';
    final status = invoice['paymentStatus']?.toString() ?? 'unknown';
    final total = invoice['totalAmount'];

    return _previewTile(
      t,
      title: invoiceNumber,
      subtitle: '$clientName • $status • \$${total ?? 0}',
    );
  }

  Widget _renderNotificationPreview(
    TerminalThemeContext t,
    Map<String, dynamic> notification,
  ) {
    final title = notification['title']?.toString() ?? 'Notification';
    final status = notification['status']?.toString() ?? 'unknown';
    final body = notification['body']?.toString() ?? '';

    return _previewTile(t, title: '$title • $status', subtitle: body);
  }

  Widget _buildAssignmentPreview(
    TerminalThemeContext t,
    Map<String, dynamic> data,
  ) {
    final draft = data['assignmentDraft'] is Map
        ? Map<String, dynamic>.from(data['assignmentDraft'] as Map)
        : const <String, dynamic>{};
    final employee = draft['employee'] is Map
        ? Map<String, dynamic>.from(draft['employee'] as Map)
        : const <String, dynamic>{};
    final client = draft['client'] is Map
        ? Map<String, dynamic>.from(draft['client'] as Map)
        : const <String, dynamic>{};
    final schedule = draft['schedule'] is Map
        ? Map<String, dynamic>.from(draft['schedule'] as Map)
        : const <String, dynamic>{};
    final ndisItem = draft['ndisItem'] is Map
        ? Map<String, dynamic>.from(draft['ndisItem'] as Map)
        : const <String, dynamic>{};
    final missingFields = (data['missingFields'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList();
    final candidates = data['candidates'] is Map
        ? Map<String, dynamic>.from(data['candidates'] as Map)
        : const <String, dynamic>{};
    final ndisCandidates =
        (candidates['ndisItems'] as List<dynamic>? ?? const [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();

    final employeeName = employee['name']?.toString().trim() ?? '';
    final clientName = client['name']?.toString().trim() ?? '';

    final summaryTiles = <Widget>[
      if (employee.isNotEmpty)
        _previewTile(
          t,
          title: employeeName.isNotEmpty ? employeeName : 'Employee',
          subtitle: 'ASSIGNED EMPLOYEE',
        ),
      if (client.isNotEmpty)
        _previewTile(
          t,
          title: clientName.isNotEmpty ? clientName : 'Client',
          subtitle: 'PARTICIPANT',
        ),
      if (schedule.isNotEmpty &&
          ((schedule['date']?.toString().isNotEmpty ?? false) ||
              (schedule['startTime']?.toString().isNotEmpty ?? false) ||
              (schedule['endTime']?.toString().isNotEmpty ?? false)))
        _previewTile(
          t,
          title: schedule['date']?.toString().isNotEmpty == true
              ? schedule['date'].toString()
              : 'Schedule',
          subtitle: [
            schedule['startTime']?.toString(),
            schedule['endTime']?.toString(),
          ].whereType<String>().where((value) => value.isNotEmpty).join(' - '),
        ),
      if (ndisItem.isNotEmpty)
        _previewTile(
          t,
          title: ndisItem['itemNumber']?.toString() ?? 'NDIS Item',
          subtitle: ndisItem['itemName']?.toString() ?? '',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summaryTiles.isNotEmpty) _buildPreviewList(t, summaryTiles),
        if (missingFields.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Missing: ${missingFields.join(', ')}',
            style: t.mono(size: 11, weight: FontWeight.w700, color: t.orange),
          ),
        ],
        if (missingFields.length == 1 &&
            missingFields.first == 'ndisItem' &&
            ndisCandidates.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Select the NDIS support item to continue',
            style: t.display(size: 13, weight: FontWeight.w800, color: t.text),
          ),
          const SizedBox(height: 8),
          ...ndisCandidates.map((item) => _buildNdisCandidateTile(t, item)),
        ],
      ],
    );
  }

  Widget _buildNdisCandidateTile(
    TerminalThemeContext t,
    Map<String, dynamic> item,
  ) {
    final itemNumber = item['itemNumber']?.toString().trim() ?? '';
    final itemName = item['itemName']?.toString().trim() ?? 'NDIS Item';
    final subtitle = [
      item['description']?.toString().trim(),
      item['unit']?.toString().trim().isNotEmpty == true
          ? 'Unit ${item['unit']}'
          : null,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' • ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => _processCommand('Use NDIS item $itemNumber'),
        child: TerminalPanel(
          color: t.bg,
          borderColor: t.line,
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemName,
                      style: t.display(
                        size: 13,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      itemNumber,
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.lime,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              TerminalActionButton(
                onPressed: () => _processCommand('Use NDIS item $itemNumber'),
                label: AppLocalizations.of(context)!.select,
                outlined: true,
                expand: false,
                height: 34,
                uppercase: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _previewTile(
    TerminalThemeContext t, {
    required String title,
    required String subtitle,
  }) {
    return TerminalPanel(
      color: t.bg,
      borderColor: t.line,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: t.display(size: 13, weight: FontWeight.w800, color: t.text),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
            ),
          ],
        ],
      ),
    );
  }
}
