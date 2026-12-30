import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/notes/providers/note_templates_provider.dart';
import 'package:carenest/app/features/notes/widgets/structured_note_composer.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class _AddNotesViewBody extends ConsumerStatefulWidget {
  final String userEmail;
  final String clientEmail;
  final Map<String, dynamic>? clientDetails;
  const _AddNotesViewBody({
    required this.userEmail,
    required this.clientEmail,
    this.clientDetails,
  });

  @override
  ConsumerState<_AddNotesViewBody> createState() => _AddNotesViewState();
}

class _AddNotesViewState extends ConsumerState<_AddNotesViewBody> {
  late final TextEditingController _notesController = TextEditingController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>(
    debugLabel: 'add_notes_scaffold_key',
  );
  late final ApiMethod apiMethod;

  late stt.SpeechToText _speechToText;
  bool _speechEnabled = false;
  String accumulatedText = '';
  bool _isInitialized = false;
  bool _isSaving = false;

  /// When non-null, the structured template composer is shown instead of the
  /// free-text field (Phase 2).
  Map<String, dynamic>? _selectedTemplate;

  String get _clientDisplayName {
    final details = widget.clientDetails;
    if (details != null) {
      final direct = details['name']?.toString().trim() ?? '';
      if (direct.isNotEmpty) return direct;
      final full = [
        details['firstName']?.toString().trim() ?? '',
        details['lastName']?.toString().trim() ?? '',
      ].where((p) => p.isNotEmpty).join(' ');
      if (full.isNotEmpty) return full;
    }
    return 'Participant';
  }

  @override
  void initState() {
    super.initState();
    apiMethod = ref.read(app_providers.apiMethodProvider);
    _speechToText = stt.SpeechToText();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      final isAvailable = await _speechToText.initialize();
      if (mounted) {
        setState(() {
          _speechEnabled = isAvailable;
          _isInitialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isInitialized = true);
        _showSnackBar('Failed to initialize speech recognition', isError: true);
      }
    }
  }

  /// This is the callback that the SpeechToText plugin calls when
  /// the platform returns recognized words.
  Future<void> _toggleSpeech() async {
    if (!_speechToText.isListening) {
      final hasPermission = await microphonePermission();
      if (hasPermission) {
        await _speechToText.listen(onResult: _onSpeechResult);
        if (mounted) setState(() {});
      } else {
        if (mounted) {
          _showSnackBar(
            'Microphone permission is required for speech recognition',
            isError: true,
          );
        }
      }
    } else {
      accumulatedText = '';
      await _speechToText.stop();
      if (mounted) setState(() {});
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (result.finalResult && mounted) {
      setState(() {
        accumulatedText += '${result.recognizedWords} ';
        _notesController.text = accumulatedText;
      });
    }
  }

  @override
  void dispose() {
    _speechToText.stop();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final isStructured = _selectedTemplate != null;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Add Notes',
        subtitle: 'NDIS // LOG',
        onBack: () => Navigator.pop(context),
        actions: [
          if (!isStructured)
            IconButton(
              tooltip: 'Use a template',
              icon: Icon(Icons.description_outlined, color: t.onPrimary),
              onPressed: _isSaving ? null : _pickTemplate,
            )
          else
            IconButton(
              tooltip: 'Switch to free text',
              icon: Icon(Icons.edit_note, color: t.onPrimary),
              onPressed: _isSaving
                  ? null
                  : () => setState(() => _selectedTemplate = null),
            ),
        ],
      ),
      body: isStructured ? _buildStructuredBody(t) : _buildFreeTextBody(t),
    );
  }

  Widget _buildFreeTextBody(TerminalThemeContext t) {
    final isListening = _speechToText.isListening;
    final micEnabled = _isInitialized && _speechEnabled && !_isSaving;
    final micBg = !micEnabled ? t.card : (isListening ? t.orange : t.lime);
    final micBorder = !micEnabled ? t.line : micBg;
    final micFg = !micEnabled ? t.muted : terminalInkOn(micBg);

    final statusText = !_isInitialized
        ? 'Initializing...'
        : isListening
        ? (accumulatedText.isEmpty ? 'Listening...' : accumulatedText)
        : (_speechEnabled ? 'Tap to start listening' : 'Speech not available');

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TerminalContextBanner(
                  label: 'PROGRESS NOTE',
                  title: _clientDisplayName,
                  accent: t.lime,
                  trailing: TerminalStatusChip(
                    label: 'FREE TEXT',
                    color: t.lime,
                    showLed: true,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: TerminalPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '01 // OBSERVATIONS',
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            Text(
                              'REQUIRED',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: t.bg,
                              border: Border.all(color: t.line, width: 1.5),
                            ),
                            child: TextField(
                              maxLines: null,
                              minLines: null,
                              expands: true,
                              textAlignVertical: TextAlignVertical.top,
                              controller: _notesController,
                              enableInteractiveSelection: true,
                              style: t.mono(
                                size: 13,
                                weight: FontWeight.w500,
                                color: t.text,
                                height: 1.45,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Add notes...',
                                hintStyle: t.mono(
                                  size: 13,
                                  weight: FontWeight.w500,
                                  color: t.muted,
                                ),
                                contentPadding: const EdgeInsets.all(12),
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TerminalPanel(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '02 // VOICE DICTATION',
                              style: t.mono(
                                size: 10.5,
                                weight: FontWeight.w800,
                                color: t.cobalt,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          TerminalStatusChip(
                            label: isListening
                                ? 'LIVE'
                                : (_speechEnabled ? 'READY' : 'OFFLINE'),
                            color: isListening
                                ? t.orange
                                : (_speechEnabled ? t.lime : t.muted),
                            showLed: isListening,
                            fontSize: 9,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              statusText,
                              style: t.mono(
                                size: 11,
                                weight: FontWeight.w500,
                                color: (!_isInitialized || !_speechEnabled)
                                    ? t.muted
                                    : t.text,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Material(
                            color: micBg,
                            child: InkWell(
                              onTap: micEnabled ? _toggleSpeech : null,
                              child: Container(
                                width: 52,
                                height: 52,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: micBorder,
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(
                                  isListening ? Icons.mic : Icons.mic_off,
                                  color: micFg,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        TerminalBottomActionBar(
          child: TerminalActionButton(
            label: _isSaving ? 'Saving...' : 'Save',
            icon: Icons.arrow_forward,
            isLoading: _isSaving,
            onPressed: _isSaving ? null : _saveNotes,
            uppercase: false,
          ),
        ),
      ],
    );
  }

  Future<bool> microphonePermission() async {
    var status = await Permission.microphone.status;
    if (status.isGranted) {
      return true;
    } else {
      status = await Permission.microphone.request();
      return status.isGranted;
    }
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

  /// Queues a progress note when the save failed because the device is
  /// offline (or the network is unreachable). Returns true when queued.
  Future<bool> _queueNoteOfflineIfNeeded(
    String? errorMessage,
    Map<String, dynamic> body,
  ) async {
    final text = (errorMessage ?? '').toLowerCase();
    final networkFailure =
        text.contains('socketexception') ||
        text.contains('timeoutexception') ||
        text.contains('failed host lookup') ||
        text.contains('network is unreachable') ||
        text.contains('network error') ||
        text.contains('clientexception');
    bool offline = false;
    try {
      final connectivity = await Connectivity().checkConnectivity();
      offline = !connectivity.any((r) => r != ConnectivityResult.none);
    } catch (_) {}
    if (!offline && !networkFailure) return false;
    await OfflineOutbox.instance.enqueue(
      kind: 'progress_note',
      label: 'Progress note — $_clientDisplayName',
      endpoint: 'notes',
      body: body,
    );
    if (mounted) {
      _showSnackBar(
        'Note saved offline — it will sync when you are back online',
      );
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) Navigator.of(context).pop(true);
    }
    return true;
  }

  void _saveNotes() async {
    if (_notesController.text.trim().isEmpty) {
      _showSnackBar('Please enter some notes before saving', isError: true);
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final notes = _notesController.text.trim();
    try {
      final response = await apiMethod.uploadNotes(
        widget.userEmail,
        widget.clientEmail,
        notes,
      );

      if (!mounted) return;

      if (response.success) {
        _showSnackBar(response.message); // Success
        await Future.delayed(const Duration(seconds: 1)); // Wait for snackbar
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else if (await _queueNoteOfflineIfNeeded(response.message, {
        'userEmail': widget.userEmail,
        'clientEmail': widget.clientEmail,
        'notes': notes,
      })) {
        return;
      } else {
        _showSnackBar(response.message, isError: true);
      }
    } catch (error) {
      if (await _queueNoteOfflineIfNeeded(error.toString(), {
        'userEmail': widget.userEmail,
        'clientEmail': widget.clientEmail,
        'notes': notes,
      })) {
        return;
      }
      _showSnackBar('An error occurred while saving notes', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildStructuredBody(TerminalThemeContext t) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TerminalContextBanner(
            label: 'STRUCTURED TEMPLATE',
            title: _selectedTemplate?['name']?.toString() ?? 'Template',
            subtitle: _clientDisplayName,
            accent: t.cobalt,
            trailing: TerminalStatusChip(
              label: 'TEMPLATE',
              color: t.cobalt,
              showLed: true,
            ),
          ),
          const SizedBox(height: 14),
          TerminalPanel(
            child: StructuredNoteComposer(
              template: _selectedTemplate!,
              isSubmitting: _isSaving,
              onSubmit: _saveStructuredNote,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTemplate() async {
    final templates = await ref.read(noteTemplatesProvider(null).future);
    if (!mounted) return;

    if (templates.isEmpty) {
      _showSnackBar('No note templates available', isError: true);
      return;
    }

    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: TerminalTheme.panelFor(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) {
        final t = TerminalTheme.forContext(sheetContext);
        return SafeArea(
          child: Container(
            decoration: BoxDecoration(
              color: t.panel,
              border: Border(top: BorderSide(color: t.lime, width: 2)),
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              children: [
                TerminalSectionBar(
                  title: AppLocalizations.of(context)!.chooseNoteTemplate,
                  trailing: '${templates.length} READY',
                  accent: t.lime,
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < templates.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  InkWell(
                    onTap: () => Navigator.of(sheetContext).pop(templates[i]),
                    child: TerminalPanel(
                      color: t.card,
                      stripeColor: i.isEven ? t.lime : t.cobalt,
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.description_outlined,
                            color: t.lime,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  templates[i]['name']?.toString() ??
                                      'Template',
                                  style: t.display(
                                    size: 14,
                                    weight: FontWeight.w800,
                                    color: t.text,
                                  ),
                                ),
                                if (templates[i]['description']
                                        ?.toString()
                                        .trim()
                                        .isNotEmpty ==
                                    true) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    templates[i]['description'].toString(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.mono(
                                      size: 11,
                                      weight: FontWeight.w500,
                                      color: t.muted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right, color: t.muted),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );

    if (selected != null && mounted) {
      setState(() => _selectedTemplate = selected);
    }
  }

  Future<void> _saveStructuredNote(Map<String, dynamic> data) async {
    final templateId = _selectedTemplate?['id']?.toString();
    if (templateId == null || templateId.isEmpty) {
      _showSnackBar('Invalid template', isError: true);
      return;
    }

    setState(() => _isSaving = true);
    final structuredBody = {
      'userEmail': widget.userEmail,
      'clientEmail': widget.clientEmail,
      'noteType': 'structured',
      'templateId': templateId,
      'structuredData': data,
    };
    try {
      final response = await apiMethod.uploadStructuredNote(
        userEmail: widget.userEmail,
        clientEmail: widget.clientEmail,
        templateId: templateId,
        structuredData: data,
      );

      if (!mounted) return;
      if (response.success) {
        _showSnackBar(response.message);
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else if (await _queueNoteOfflineIfNeeded(
        response.message,
        structuredBody,
      )) {
        return;
      } else {
        _showSnackBar(response.message, isError: true);
      }
    } catch (error) {
      if (await _queueNoteOfflineIfNeeded(error.toString(), structuredBody)) {
        return;
      }
      _showSnackBar('An error occurred while saving the note', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

/// Dark Kinetic Terminal wrapper: applies the terminal theme above
/// [AddNotesView] so the screen and anything it opens (dialogs, sheets) render
/// in the terminal palette.
class AddNotesView extends StatelessWidget {
  final String userEmail;
  final String clientEmail;
  final Map<String, dynamic>? clientDetails;

  const AddNotesView({
    super.key,
    required this.userEmail,
    required this.clientEmail,
    this.clientDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _AddNotesViewBody(
        userEmail: userEmail,
        clientEmail: clientEmail,
        clientDetails: clientDetails,
      ),
    );
  }
}
