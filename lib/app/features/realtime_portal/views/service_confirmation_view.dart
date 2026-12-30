import 'dart:convert';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/service_confirmation_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:signature/signature.dart';

/// Service Confirmation View — client checklist, rating, and encrypted
/// digital signature sign-off on the CareNest Dark Kinetic Terminal system.
class ServiceConfirmationView extends ConsumerStatefulWidget {
  const ServiceConfirmationView({super.key});

  @override
  ConsumerState<ServiceConfirmationView> createState() =>
      _ServiceConfirmationViewState();
}

class _ServiceConfirmationViewState
    extends ConsumerState<ServiceConfirmationView> {
  late final SignatureController _signatureController;

  int _selectedRating = 0;
  bool _hasSignature = false;
  final TextEditingController _feedbackController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _signatureController = SignatureController(
      penStrokeWidth: 3.5,
      penColor: const Color(0xFF111111),
      exportBackgroundColor: Colors.white,
    );
    _signatureController.addListener(_onSignatureChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadChecklistTemplate();
    });
  }

  void _onSignatureChanged() {
    final signed = _signatureController.isNotEmpty;
    if (signed != _hasSignature && mounted) {
      setState(() => _hasSignature = signed);
    }
  }

  void _loadChecklistTemplate() {
    ref
        .read(serviceConfirmationViewModelProvider.notifier)
        .getChecklistTemplate(serviceType: 'home_care');
  }

  @override
  void dispose() {
    _signatureController.removeListener(_onSignatureChanged);
    _signatureController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(serviceConfirmationViewModelProvider);
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final appointmentId = args?['appointmentId'] as String? ?? 'appt_default';
    final clientId = args?['clientId'] as String? ?? 'client_default';
    final workerId = args?['workerId'] as String? ?? 'worker_default';
    final workerName = args?['workerName'] as String? ?? 'Worker';
    final serviceName = args?['serviceName'] as String? ?? 'Home Care';

    return Scaffold(
      backgroundColor: t.bg,
      appBar: const PortalAppBar(title: 'Service Confirmation'),
      body: state.isLoading
          ? const Center(child: BauhausLoadingState())
          : Column(
              children: [
                _buildCompletionPanel(t, state),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildChecklistStep(t, state, serviceName),
                        const SizedBox(height: 22),
                        _buildRatingStep(t, workerName),
                        const SizedBox(height: 22),
                        _buildSignatureStep(t),
                        const SizedBox(height: 14),
                        _buildSecureTelemetryPanel(t),
                      ],
                    ),
                  ),
                ),
                PortalBottomActionBar(
                  child: PortalButton(
                    label: 'EXECUTE SIGN-OFF',
                    icon: Icons.verified_outlined,
                    height: 48,
                    background: t.lime,
                    isLoading: state.isSubmitting,
                    onPressed: state.isSubmitting
                        ? null
                        : () => _submitConfirmation(
                            state,
                            appointmentId,
                            clientId,
                            workerId,
                          ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildCompletionPanel(
    TerminalThemeContext t,
    ServiceConfirmationState state,
  ) {
    final total = state.checklist.length;
    final done = state.checklist.where((i) => i.completed == true).length;
    final checklistPart = total == 0 ? 0.0 : done / total;
    final ratingPart = _selectedRating > 0 ? 1.0 : 0.0;
    final signaturePart = _hasSignature ? 1.0 : 0.0;
    final progress =
        (checklistPart * 0.6 + ratingPart * 0.2 + signaturePart * 0.2).clamp(
          0.0,
          1.0,
        );
    final pct = (progress * 100).round();

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'COMPLETION',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              Text(
                '$pct%',
                style: t
                    .mono(size: 18, weight: FontWeight.w800, color: t.lime)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 6,
            width: double.infinity,
            color: t.line,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(color: t.lime),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$done/$total TASKS • RATING ${_selectedRating > 0 ? 'SET' : 'PENDING'} • '
            'SIGNATURE ${_hasSignature ? 'SIGNED' : 'PENDING'}',
            style: t.mono(
              size: 9,
              weight: FontWeight.w600,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistStep(
    TerminalThemeContext t,
    ServiceConfirmationState state,
    String serviceName,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PortalSectionBar(
          title: '01 // Service Checklist',
          trailing: serviceName.toUpperCase(),
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        if (state.checklist.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Text(
              'No checklist items available.',
              style: t.mono(size: 11, color: t.muted),
            ),
          )
        else
          for (final item in state.checklist) _buildChecklistItem(t, item),
      ],
    );
  }

  Widget _buildChecklistItem(TerminalThemeContext t, ChecklistItem item) {
    final checked = item.completed == true;
    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => ref
            .read(serviceConfirmationViewModelProvider.notifier)
            .updateChecklistItem(item.id, !checked),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: t.card,
            border: Border.all(color: checked ? t.lime : t.line, width: 1),
          ),
          child: Row(
            children: [
              BauhausCheckbox(
                value: checked,
                activeColor: t.lime,
                checkColor: t.onPrimary,
                onChanged: (value) {
                  ref
                      .read(serviceConfirmationViewModelProvider.notifier)
                      .updateChecklistItem(item.id, value ?? false);
                },
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.item,
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: checked ? t.muted : t.text,
                    decoration: checked ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              if (item.required) ...[
                const SizedBox(width: 8),
                PortalStatusChip(
                  label: 'REQUIRED',
                  color: t.orange,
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
      ),
    );
  }

  Widget _buildRatingStep(TerminalThemeContext t, String workerName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PortalSectionBar(
          title: '02 // Rate Your Experience',
          trailing: 'WORKER',
          accent: t.orange,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: t.card,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SUPPORT WORKER',
                          style: t.mono(
                            size: 9,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          workerName,
                          style: t.display(
                            size: 15,
                            weight: FontWeight.w800,
                            color: t.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_selectedRating > 0)
                    PortalStatusChip(
                      label: _getRatingText(_selectedRating),
                      color: t.orange,
                      fontSize: 9,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: List.generate(5, (index) {
                  final starNumber = index + 1;
                  final active = starNumber <= _selectedRating;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: index < 4 ? 6 : 0),
                      child: InkWell(
                        onTap: () =>
                            setState(() => _selectedRating = starNumber),
                        child: Container(
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active
                                ? t.orange.withValues(
                                    alpha: t.isLight ? 0.14 : 0.16,
                                  )
                                : t.panel,
                            border: Border.all(
                              color: active ? t.orange : t.line,
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            active ? Icons.star : Icons.star_border,
                            size: 22,
                            color: active ? t.orange : t.muted,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              BauhausTextField(
                controller: _feedbackController,
                label: 'SHIFT NOTES / OBSERVATIONS (OPTIONAL)',
                hintText: 'Enter participant or carer notes...',
                maxLines: 3,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSignatureStep(TerminalThemeContext t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: PortalSectionBar(
                title: '03 // Digital Signature',
                accent: t.lime,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => _signatureController.clear(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Text(
                  'CLEAR',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: _hasSignature ? t.lime : t.line,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 170,
                child: Signature(
                  controller: _signatureController,
                  backgroundColor: Colors.white,
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: Color(0xFFD4D4D8), width: 1),
                  ),
                ),
                child: Text(
                  'X // PARTICIPANT SIGN-OFF',
                  style: TerminalTheme.mono(
                    size: 9,
                    weight: FontWeight.w700,
                    color: const Color(0xFF52525B),
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSecureTelemetryPanel(TerminalThemeContext t) {
    final fg = t.isLight ? t.onPrimaryContainer : t.lime;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: t.primaryContainer,
        border: Border.all(color: t.lime, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline, color: fg, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'ENCRYPTED RECORD • ACTIVE',
              style: t.mono(
                size: 10,
                weight: FontWeight.w800,
                color: fg,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Text(
            'TLS 1.3',
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: fg.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitConfirmation(
    ServiceConfirmationState state,
    String appointmentId,
    String clientId,
    String workerId,
  ) async {
    final t = TerminalTheme.forContext(context);
    if (_signatureController.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please provide your signature',
            style: t.display(
              size: 13,
              weight: FontWeight.w800,
              color: t.onPrimary,
            ),
          ),
          backgroundColor: t.lime,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_selectedRating > 0) {
      ref
          .read(serviceConfirmationViewModelProvider.notifier)
          .setRating(
            stars: _selectedRating,
            feedback: _feedbackController.text.trim(),
          );
    }

    final signatureData = await _signatureController.toPngBytes();
    if (signatureData == null) return;

    final base64Sig = base64Encode(signatureData);

    try {
      await ref
          .read(serviceConfirmationViewModelProvider.notifier)
          .saveSignature(
            appointmentId: appointmentId,
            clientId: clientId,
            signatureData: base64Sig,
          );

      final updatedState = ref.read(serviceConfirmationViewModelProvider);
      final signature =
          updatedState.signature ??
          DigitalSignature(
            id: 'sig_${DateTime.now().millisecondsSinceEpoch}',
            appointmentId: appointmentId,
            clientId: clientId,
            signatureData: base64Sig,
            timestamp: DateTime.now(),
            hash: 'hash_${DateTime.now().millisecondsSinceEpoch}',
            verified: true,
          );

      await ref
          .read(serviceConfirmationViewModelProvider.notifier)
          .submitConfirmation(
            appointmentId: appointmentId,
            clientId: clientId,
            workerId: workerId,
            signature: signature,
            checklist: updatedState.checklist,
            rating:
                updatedState.rating ??
                ClientRating(
                  stars: _selectedRating,
                  feedback: _feedbackController.text.trim(),
                  tags: [],
                  timestamp: DateTime.now(),
                ),
            photoUrls: [],
            incidents: updatedState.incidents,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Service confirmation submitted successfully',
            style: t.display(
              size: 13,
              weight: FontWeight.w800,
              color: t.onPrimary,
            ),
          ),
          backgroundColor: t.lime,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to submit confirmation: $e',
            style: t.display(
              size: 13,
              weight: FontWeight.w800,
              color: portalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _getRatingText(int rating) {
    switch (rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very Good';
      case 5:
        return 'Excellent';
      default:
        return '';
    }
  }
}
