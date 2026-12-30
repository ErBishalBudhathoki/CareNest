import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/views/invoice_ai_dashboard.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Gates the AI-powered invoicing features behind an explicit user consent.
///
/// Explains that invoice and client data is sent to Google's Gemini model via
/// the CareNest backend (Google Cloud Vertex AI) and persists the choice
/// locally so the prompt appears only once.
class InvoiceAIConsentView extends ConsumerStatefulWidget {
  final String? organizationId;

  const InvoiceAIConsentView({super.key, this.organizationId});

  static const String _kConsentKey = 'ai_consent_granted';

  static Future<bool> hasConsented() async {
    final prefs = SharedPreferencesUtils();
    await prefs.init();
    return prefs.getBool(_kConsentKey) ?? false;
  }

  static Future<void> saveConsent(bool granted) async {
    final prefs = SharedPreferencesUtils();
    await prefs.init();
    await prefs.setBool(_kConsentKey, granted);
  }

  @override
  ConsumerState<InvoiceAIConsentView> createState() =>
      _InvoiceAIConsentViewState();
}

class _InvoiceAIConsentViewState extends ConsumerState<InvoiceAIConsentView> {
  bool _acknowledged = false;
  bool _showAckError = false;

  Widget _buildDisclosureTile(
    TerminalThemeContext t, {
    required String code,
    required String title,
    required String body,
    required IconData icon,
  }) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$code // $title',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Icon(icon, size: 17, color: t.muted),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final textTheme = TerminalTheme.textTheme(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          'AI CONSENT',
          style: t.display(
            size: 17,
            weight: FontWeight.w800,
            color: colorScheme.onPrimary,
            letterSpacing: 0.8,
          ),
        ),
        centerTitle: false,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: colorScheme.outline, width: 2)),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: colorScheme.onPrimary, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 6, height: 6, color: colorScheme.onPrimary),
                    const SizedBox(width: 5),
                    Text(
                      'AI // VERIFY',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: colorScheme.onPrimary,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              key: const Key('ai-consent-card'),
              width: double.infinity,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border.all(color: colorScheme.outline, width: 2),
                borderRadius: BorderRadius.zero,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 4, color: t.cobalt),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'SYSTEM DISCLOSURE // VERTEX AI',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.mono(
                                      size: 9.5,
                                      weight: FontWeight.w800,
                                      color: t.cobalt,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'AI-01',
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
                            Text(
                              'AI-Powered Invoicing uses Google Gemini',
                              style: textTheme.titleLarge?.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'To generate, validate, and predict invoices, '
                              'CareNest sends invoice and client information '
                              '(such as client names, email addresses, and '
                              'billing amounts) to Google\'s Gemini model '
                              'through our secure server (Google Cloud Vertex '
                              'AI).',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurface,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Divider(color: t.line, height: 1, thickness: 1),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'GOOGLE CLOUD VERTEX AI',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.mono(
                                      size: 9.5,
                                      weight: FontWeight.w700,
                                      color: t.text,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'NO MODEL TRAINING',
                                  style: t.mono(
                                    size: 9.5,
                                    weight: FontWeight.w800,
                                    color: t.lime,
                                    letterSpacing: 0.6,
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
            const SizedBox(height: 12),
            _buildDisclosureTile(
              t,
              code: '01',
              title: 'DATA SCOPE',
              icon: Icons.receipt_long_outlined,
              body:
                  'Processes invoice and client details such as client names, email addresses, and billing amounts to generate, validate, and predict invoices.',
            ),
            const SizedBox(height: 12),
            _buildDisclosureTile(
              t,
              code: '02',
              title: 'MODEL PRIVACY',
              icon: Icons.fact_check_outlined,
              body:
                  'Google does not use your data to train its models. Your information is only used to provide the AI features you request.',
            ),
            const SizedBox(height: 12),
            _buildDisclosureTile(
              t,
              code: '03',
              title: 'OPT-OUT',
              icon: Icons.tune_outlined,
              body:
                  'Your choice is saved locally on this device. Tap NOT NOW to skip AI features and keep using standard manual invoicing anytime.',
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => setState(() {
                _acknowledged = !_acknowledged;
                if (_acknowledged) _showAckError = false;
              }),
              child: TerminalPanel(
                color: t.panel,
                borderColor: _showAckError ? t.orange : t.line,
                borderWidth: _showAckError ? 1.5 : 1,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BauhausCheckbox(
                      value: _acknowledged,
                      activeColor: colorScheme.primary,
                      checkColor: colorScheme.onPrimary,
                      onChanged: (value) => setState(() {
                        _acknowledged = value ?? false;
                        if (_acknowledged) _showAckError = false;
                      }),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10, right: 6),
                        child: Text(
                          'I acknowledge and consent to AI-assisted invoicing via Google Cloud Vertex AI as outlined above.',
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w500,
                            color: t.text,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showAckError) ...[
              const SizedBox(height: 10),
              TerminalNoticeBanner(
                isError: true,
                label: 'REQUIRED',
                message: 'Tick the acknowledgment box above to continue.',
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          14,
          12,
          14,
          12 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border(top: BorderSide(color: colorScheme.outline, width: 2)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.onSurface,
                  backgroundColor: colorScheme.surface,
                  side: BorderSide(color: colorScheme.outline, width: 1.5),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                  ),
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'NOT NOW',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 4,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  side: BorderSide(color: colorScheme.outline, width: 1.5),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                  ),
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: () => _handleAgreePressed(context),
                child: Text(
                  'I AGREE - ENABLE AI FEATURES',
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleAgreePressed(BuildContext context) async {
    if (!_acknowledged) {
      setState(() => _showAckError = true);
      return;
    }
    await _accept(context);
  }

  Future<void> _accept(BuildContext context) async {
    await InvoiceAIConsentView.saveConsent(true);
    if (!context.mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            InvoiceAIDashboard(organizationId: widget.organizationId),
      ),
    );
  }
}
