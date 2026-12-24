// create a UI to add notes with a button to save the notes, editable text view to edit notes and a button with a mic icon

import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:carenest/app/features/notes/providers/note_templates_provider.dart';
import 'package:carenest/app/features/notes/widgets/structured_note_composer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../../shared/constants/bauhaus_design.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
// import 'package:persistent_bottom_nav_bar_v2/persistent-tab-view.dart';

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
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;
    final hintColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Add Notes',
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
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
            size: 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_selectedTemplate == null)
            IconButton(
              tooltip: 'Use a template',
              icon: const Icon(Icons.description_outlined),
              onPressed: _isSaving ? null : _pickTemplate,
            )
          else
            IconButton(
              tooltip: 'Switch to free text',
              icon: const Icon(Icons.edit_note),
              onPressed: _isSaving
                  ? null
                  : () => setState(() => _selectedTemplate = null),
            ),
        ],
      ),
      body: _selectedTemplate != null
          ? _buildStructuredBody(context)
          : Padding(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              child: Column(
                children: [
                  Expanded(
                    child: BauhausCard(
                      padding: const EdgeInsets.all(BauhausDesign.space4),
                      child: TextField(
                        maxLines: null,
                        minLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        controller: _notesController,
                        enableInteractiveSelection: true,
                        style: TerminalTheme.textTheme(
                          context,
                        ).bodyMedium?.copyWith(color: textColor),
                        decoration: InputDecoration(
                          hintText: 'Add notes...',
                          hintStyle: TerminalTheme.textTheme(
                            context,
                          ).bodyMedium?.copyWith(color: hintColor),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: BauhausDesign.space6),
                  BauhausActionButton(
                    text: _isSaving ? 'Saving...' : 'Save',
                    isLoading: _isSaving,
                    onPressed: _saveNotes,
                    isFullWidth: true,
                  ),
                  // button with mic icon
                  const SizedBox(height: BauhausDesign.space6),
                  Text(
                    !_isInitialized
                        ? 'Initializing...'
                        : _speechToText.isListening
                        ? accumulatedText.isEmpty
                              ? 'Listening...'
                              : accumulatedText
                        : _speechEnabled
                        ? 'Tap to start listening'
                        : 'Speech not available',
                    style: TerminalTheme.textTheme(context).bodySmall
                        ?.copyWith(
                          color: (!_isInitialized || !_speechEnabled)
                              ? Theme.of(context).colorScheme.onSurfaceVariant
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: BauhausDesign.space2),
                  SizedBox(
                    width: double.infinity,
                    height: 60.0,
                    child: InkWell(
                      onTap: !_isInitialized || !_speechEnabled || _isSaving
                          ? null
                          : _toggleSpeech,
                      child: Container(
                        decoration: BoxDecoration(
                          color:
                              (!_isInitialized || !_speechEnabled || _isSaving)
                              ? Theme.of(
                                  context,
                                ).colorScheme.outline.withValues(alpha: 0.3)
                              : TerminalTheme.primary,
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusMd,
                          ),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 2,
                          ),
                          boxShadow: const [BauhausDesign.shadowHard],
                        ),
                        child: Center(
                          child: Icon(
                            _speechToText.isNotListening
                                ? Icons.mic_off
                                : Icons.mic,
                            color:
                                (!_isInitialized ||
                                    !_speechEnabled ||
                                    _isSaving)
                                ? Theme.of(context).colorScheme.onSurfaceVariant
                                : Theme.of(context).colorScheme.onPrimary,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
            color: isError
                ? Theme.of(context).colorScheme.onError
                : Theme.of(context).colorScheme.onSecondary,
          ),
        ),
        backgroundColor: isError ? TerminalTheme.error : TerminalTheme.success,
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
      label: 'Progress note — ${widget.clientEmail}',
      endpoint: 'notes',
      body: body,
    );
    if (mounted) {
      _showSnackBar('Note saved offline — it will sync when you are back online');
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
      } else if (await _queueNoteOfflineIfNeeded(
        response.message,
        {
          'userEmail': widget.userEmail,
          'clientEmail': widget.clientEmail,
          'notes': notes,
        },
      )) {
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

  Widget _buildStructuredBody(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _selectedTemplate?['name']?.toString() ?? 'Template',
            style: TerminalTheme.textTheme(context).titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space4),
          StructuredNoteComposer(
            template: _selectedTemplate!,
            isSubmitting: _isSaving,
            onSubmit: _saveStructuredNote,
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
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(AppLocalizations.of(context)!.chooseNoteTemplate),
                dense: true,
              ),
              for (final template in templates)
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(template['name']?.toString() ?? 'Template'),
                  subtitle:
                      template['description']?.toString().isNotEmpty == true
                      ? Text(template['description'].toString())
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(template),
                ),
            ],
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


/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [AddNotesView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class AddNotesView extends StatelessWidget {
  final String userEmail;
  final String clientEmail;
  final Map<String, dynamic>? clientDetails;

  const AddNotesView({super.key, required this.userEmail, required this.clientEmail, this.clientDetails});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _AddNotesViewBody(userEmail: userEmail, clientEmail: clientEmail, clientDetails: clientDetails),
    );
  }
}
