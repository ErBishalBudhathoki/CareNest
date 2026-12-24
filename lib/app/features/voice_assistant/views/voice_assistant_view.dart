import 'package:carenest/app/features/Appointment/views/schedule_assignment.dart';
import 'package:carenest/app/features/Appointment/views/select_employee_view.dart';
import 'package:carenest/app/features/admin/views/admin_dashboard_view.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/client/views/client_list_view.dart';
import 'package:carenest/app/features/invoice/views/invoice_list_view.dart';
import 'package:carenest/app/features/notifications/views/notification_list_view.dart';
import 'package:carenest/app/features/schedule/views/schedule_dashboard_screen.dart';
import 'package:carenest/app/features/voice_assistant/models/voice_models.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../providers/voice_providers.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class VoiceAssistantView extends ConsumerStatefulWidget {
  const VoiceAssistantView({super.key});

  @override
  ConsumerState<VoiceAssistantView> createState() => _VoiceAssistantViewState();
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

class _VoiceAssistantViewState extends ConsumerState<VoiceAssistantView> {
  final TextEditingController _controller = TextEditingController();
  final SharedPreferencesUtils _prefs = SharedPreferencesUtils();
  late final stt.SpeechToText _speechToText;

  bool _speechEnabled = false;
  bool _isInitialized = false;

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? TerminalTheme.error : TerminalTheme.success,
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
    final viewModel = ref.watch(voiceViewModelProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Voice Assistant',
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
      ),
      body: Column(
        children: [
          _buildIntroCard(),
          if (viewModel.errorMessage != null &&
              viewModel.errorMessage!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildErrorBanner(viewModel.errorMessage!),
            ),
          Expanded(
            child: viewModel.history.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: viewModel.history.length,
                    itemBuilder: (context, index) =>
                        _buildCommandCard(viewModel.history[index]),
                  ),
          ),
          if (viewModel.isProcessing)
            const LinearProgressIndicator(minHeight: 3),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildIntroCard() {
    const capabilities = [
      'Dashboard summary',
      'Clients',
      'Schedule',
      'Invoices',
      'Notifications',
      'Open screens',
    ];

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'App-scoped assistant',
            style: TerminalTheme.textTheme(context).titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This assistant is limited to in-app tasks only. Try commands like "show today summary", "find client John", "show overdue invoices", or "open schedule".',
            style: TerminalTheme.textTheme(context).bodyMedium,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: capabilities
                .map(
                  (capability) => Chip(
                    label: Text(
                      capability,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TerminalTheme.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        border: Border.all(color: TerminalTheme.error.withValues(alpha: 0.3)),
      ),
      child: Text(
        message,
        style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
          color: TerminalTheme.error,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'No commands yet. Ask about clients, schedule, invoices, notifications, or app navigation.',
          textAlign: TextAlign.center,
          style: TerminalTheme.textTheme(context).bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildComposer() {
    final isListening = _speechToText.isListening;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(color: Theme.of(context).colorScheme.outline),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Ask about this app...',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: _processCommand,
              ),
            ),
            const SizedBox(width: 12),
            FloatingActionButton.small(
              heroTag: 'voice-assistant-mic',
              onPressed: _toggleSpeech,
              backgroundColor: isListening
                  ? TerminalTheme.error
                  : (_speechEnabled
                        ? TerminalTheme.primary
                        : Theme.of(context).colorScheme.outline),
              foregroundColor: isListening
                  ? Theme.of(context).colorScheme.onError
                  : _speechEnabled
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.onSurface,
              child: Icon(isListening ? Icons.mic : Icons.mic_none),
            ),
            const SizedBox(width: 8),
            FloatingActionButton.small(
              heroTag: 'voice-assistant-send',
              onPressed: () => _processCommand(_controller.text),
              backgroundColor: TerminalTheme.secondary,
              foregroundColor: Theme.of(context).colorScheme.onSecondary,
              child: const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommandCard(VoiceCommand command) {
    final preview = _buildResultPreview(command);
    final showOpenInAppButton =
        command.canOpenRoute &&
        !(command.detectedIntent == 'assignment_manage' && !command.executed);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
        side: BorderSide(color: Theme.of(context).colorScheme.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '"${command.commandText}"',
              style: TerminalTheme.textTheme(context).titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildStatusChip(
                  label: command.detectedIntent,
                  backgroundColor: TerminalTheme.primary.withValues(
                    alpha: 0.08,
                  ),
                  foregroundColor: TerminalTheme.primary,
                ),
                _buildStatusChip(
                  label: command.executed ? 'Executed' : 'Needs attention',
                  backgroundColor: command.executed
                      ? TerminalTheme.success.withValues(alpha: 0.08)
                      : TerminalTheme.warning.withValues(alpha: 0.08),
                  foregroundColor: command.executed
                      ? TerminalTheme.success
                      : TerminalTheme.warning,
                ),
                if (command.actionType.isNotEmpty)
                  _buildStatusChip(
                    label: command.actionType,
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                  ),
                _buildStatusChip(
                  label: command.executionMode == 'agent'
                      ? 'Agent'
                      : 'Fallback',
                  backgroundColor: command.executionMode == 'agent'
                      ? Theme.of(context).colorScheme.secondaryContainer
                      : Theme.of(context).colorScheme.surfaceContainer,
                  foregroundColor: command.executionMode == 'agent'
                      ? Theme.of(context).colorScheme.onSecondaryContainer
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            if (command.executionMode == 'agent' ||
                (command.agentModel != null &&
                    command.agentModel!.isNotEmpty) ||
                command.toolCalls.isNotEmpty) ...[
              const SizedBox(height: 10),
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
                style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (command.responseText.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                command.responseText,
                style: TerminalTheme.textTheme(context).bodyMedium,
              ),
            ],
            if (preview != null) ...[const SizedBox(height: 12), preview],
            if (command.suggestions.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: command.suggestions
                    .map(
                      (suggestion) => ActionChip(
                        label: Text(
                          suggestion,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        onPressed: () {
                          _controller.text = suggestion;
                          _controller.selection = TextSelection.collapsed(
                            offset: _controller.text.length,
                          );
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
            if (showOpenInAppButton) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => _openSuggestedRoute(command),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(AppLocalizations.of(context)!.openInApp),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip({
    required String label,
    required Color backgroundColor,
    required Color foregroundColor,
  }) {
    return Chip(
      label: Text(label),
      backgroundColor: backgroundColor,
      labelStyle: TextStyle(
        color: foregroundColor,
        fontWeight: FontWeight.w700,
      ),
      side: BorderSide(color: foregroundColor.withValues(alpha: 0.15)),
    );
  }

  Widget? _buildResultPreview(VoiceCommand command) {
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
                  child: Text('• $capability'),
                ),
              )
              .toList(),
        );
      case 'dashboard_summary':
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildMetricTile(
              'Appointments',
              '${data['appointmentsToday'] ?? 0}',
            ),
            _buildMetricTile('Clients', '${data['activeClients'] ?? 0}'),
            _buildMetricTile('Unread', '${data['unreadNotifications'] ?? 0}'),
          ],
        );
      case 'client_lookup':
        return _buildPreviewList(
          (data['clients'] as List<dynamic>? ?? const [])
              .map(
                (item) => _renderClientPreview(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList(),
        );
      case 'schedule_overview':
        return _buildPreviewList(
          (data['items'] as List<dynamic>? ?? const [])
              .map(
                (item) => _renderSchedulePreview(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList(),
        );
      case 'invoice_summary':
        return _buildPreviewList(
          (data['invoices'] as List<dynamic>? ?? const [])
              .map(
                (item) => _renderInvoicePreview(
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
              'Unread: ${data['unreadCount'] ?? 0}',
              style: TerminalTheme.textTheme(
                context,
              ).titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            _buildPreviewList(
              (data['notifications'] as List<dynamic>? ?? const [])
                  .map(
                    (item) => _renderNotificationPreview(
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
          style: TerminalTheme.textTheme(
            context,
          ).bodyMedium?.copyWith(fontWeight: FontWeight.w700),
        );
      case 'assignment_manage':
        return _buildAssignmentPreview(data);
      default:
        return null;
    }
  }

  Widget _buildMetricTile(String label, String value) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TerminalTheme.textTheme(context).headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewList(List<Widget> children) {
    if (children.isEmpty) {
      return Text(
        'No matching app data to preview.',
        style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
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

  Widget _renderClientPreview(Map<String, dynamic> client) {
    return _previewTile(
      title: client['name']?.toString() ?? 'Unknown client',
      subtitle: [
        client['email']?.toString(),
        client['phone']?.toString(),
      ].whereType<String>().where((value) => value.isNotEmpty).join(' • '),
    );
  }

  Widget _renderSchedulePreview(Map<String, dynamic> item) {
    final date = item['date']?.toString() ?? '';
    final start = item['startTime']?.toString() ?? '';
    final end = item['endTime']?.toString() ?? '';
    final client = item['clientName']?.toString() ?? 'Unknown client';

    return _previewTile(title: client, subtitle: '$date • $start - $end');
  }

  Widget _renderInvoicePreview(Map<String, dynamic> invoice) {
    final invoiceNumber = invoice['invoiceNumber']?.toString() ?? 'Invoice';
    final clientName = invoice['clientName']?.toString() ?? 'Unknown client';
    final status = invoice['paymentStatus']?.toString() ?? 'unknown';
    final total = invoice['totalAmount'];

    return _previewTile(
      title: invoiceNumber,
      subtitle: '$clientName • $status • \$${total ?? 0}',
    );
  }

  Widget _renderNotificationPreview(Map<String, dynamic> notification) {
    final title = notification['title']?.toString() ?? 'Notification';
    final status = notification['status']?.toString() ?? 'unknown';
    final body = notification['body']?.toString() ?? '';

    return _previewTile(title: '$title • $status', subtitle: body);
  }

  Widget _buildAssignmentPreview(Map<String, dynamic> data) {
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

    final summaryTiles = <Widget>[
      if (employee.isNotEmpty)
        _previewTile(
          title:
              employee['name']?.toString() ??
              employee['email']?.toString() ??
              'Employee',
          subtitle: employee['email']?.toString() ?? '',
        ),
      if (client.isNotEmpty)
        _previewTile(
          title:
              client['name']?.toString() ??
              client['email']?.toString() ??
              'Client',
          subtitle: client['email']?.toString() ?? '',
        ),
      if (schedule.isNotEmpty &&
          ((schedule['date']?.toString().isNotEmpty ?? false) ||
              (schedule['startTime']?.toString().isNotEmpty ?? false) ||
              (schedule['endTime']?.toString().isNotEmpty ?? false)))
        _previewTile(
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
          title: ndisItem['itemNumber']?.toString() ?? 'NDIS Item',
          subtitle: ndisItem['itemName']?.toString() ?? '',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summaryTiles.isNotEmpty) _buildPreviewList(summaryTiles),
        if (missingFields.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Missing: ${missingFields.join(', ')}',
            style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (missingFields.length == 1 &&
            missingFields.first == 'ndisItem' &&
            ndisCandidates.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Select the NDIS support item to continue',
            style: TerminalTheme.textTheme(context).titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          ...ndisCandidates.map(_buildNdisCandidateTile),
        ],
      ],
    );
  }

  Widget _buildNdisCandidateTile(Map<String, dynamic> item) {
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
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        onTap: () => _processCommand('Use NDIS item $itemNumber'),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
            border: Border.all(color: Theme.of(context).colorScheme.outline),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemName,
                      style: TerminalTheme.textTheme(context).bodyMedium
                          ?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      itemNumber,
                      style: TerminalTheme.textTheme(context).bodySmall
                          ?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TerminalTheme.textTheme(context).bodySmall
                            ?.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () => _processCommand('Use NDIS item $itemNumber'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                child: Text(AppLocalizations.of(context)!.select),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _previewTile({required String title, required String subtitle}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
