import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/repositories/invoice_ai_repository.dart';
import 'package:carenest/app/features/invoice/views/invoice_list_view.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dark Kinetic Terminal AI Invoicing control deck: quick note-to-invoice
/// generation, sample telemetry strip, and AI verification/forecasting modules.
class InvoiceAIDashboard extends ConsumerWidget {
  final String? organizationId;

  const InvoiceAIDashboard({super.key, this.organizationId});

  void _openInvoiceList(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InvoiceListView(
          organizationId: organizationId ?? '',
          userEmail: '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'AI INVOICE INTEL',
        centerTitle: false,
        onBack: () => Navigator.of(context).pop(),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.onPrimary,
                  border: Border.all(color: t.onPrimary, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 6, height: 6, color: t.lime),
                    const SizedBox(width: 5),
                    Text(
                      'LIVE',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.lime,
                        letterSpacing: 0.8,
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
            // Top 3-column KPI strip matching Stitch2 visual hierarchy.
            Row(
              children: [
                Expanded(
                  child: TerminalKpiTile(
                    label: 'GENERATED',
                    value: '24',
                    accent: t.line,
                    valueColor: t.text,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'ERRORS',
                    value: '3',
                    accent: t.orange,
                    valueColor: t.orange,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.primaryContainer,
                      border: Border.all(color: t.lime, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 3,
                          width: double.infinity,
                          color: t.lime,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ACCURACY',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 9,
                                  weight: FontWeight.w700,
                                  color: t.onPrimaryContainer,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '96%',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t
                                    .mono(
                                      size: 19,
                                      weight: FontWeight.w800,
                                      color: t.onPrimaryContainer,
                                    )
                                    .copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      height: 1.05,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'AVG PAYMENT // 28D',
                  style: t
                      .mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const Spacer(),
                const _AiAssistedBadge(),
              ],
            ),
            const SizedBox(height: 14),

            // Quick Generate from natural language note.
            _QuickGenerateWidget(organizationId: organizationId),
            const SizedBox(height: 18),

            // Feed Header
            Row(
              children: [
                Expanded(
                  child: Text(
                    'AI INVOICING MODULES',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.muted,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                Text(
                  '4 ACTIVE',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            _buildModuleCard(
              context,
              t,
              tag: 'BATCH',
              category: 'AUTOMATION',
              title: 'Auto-Generate Invoices',
              description:
                  'Create invoices automatically from completed appointments',
              stripeColor: t.lime,
              actionLabel: 'RUN',
              onTap: () => _showAutoGenerateDialog(context, ref),
            ),
            const SizedBox(height: 12),
            _buildModuleCard(
              context,
              t,
              tag: 'CHECK',
              category: 'ERROR DETECTION',
              title: 'Error Detection',
              description: 'AI-powered validation to catch billing errors',
              stripeColor: t.orange,
              actionLabel: 'REVIEW',
              onTap: () => _showErrorDetectionDialog(context),
            ),
            const SizedBox(height: 12),
            _buildModuleCard(
              context,
              t,
              tag: 'FORECAST',
              category: 'CASHFLOW',
              title: 'Payment Predictions',
              description: 'Predict when clients will pay based on history',
              stripeColor: t.cobalt,
              actionLabel: 'REVIEW',
              onTap: () => _showPaymentPredictionDialog(context),
            ),
            const SizedBox(height: 12),
            _buildModuleCard(
              context,
              t,
              tag: 'ALERTS',
              category: 'FOLLOW-UP',
              title: 'Smart Reminders',
              description: 'Optimal timing for payment reminders',
              stripeColor: t.lime,
              actionLabel: 'REVIEW',
              onTap: () => _showSmartRemindersDialog(context),
            ),
            const SizedBox(height: 16),

            // 3-tile quick command deck matching Stitch2 bottom row.
            Row(
              children: [
                Expanded(
                  child: _buildQuickTile(
                    t,
                    icon: Icons.bolt,
                    label: 'AUTO-GEN',
                    filled: true,
                    onTap: () => _showAutoGenerateDialog(context, ref),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildQuickTile(
                    t,
                    icon: Icons.bug_report_outlined,
                    label: 'ERROR CHECK',
                    filled: false,
                    onTap: () => _showErrorDetectionDialog(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildQuickTile(
                    t,
                    icon: Icons.receipt_long_outlined,
                    label: 'INVOICES',
                    filled: false,
                    onTap: () => _openInvoiceList(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleCard(
    BuildContext context,
    TerminalThemeContext t, {
    required String tag,
    required String category,
    required String title,
    required String description,
    required Color stripeColor,
    required String actionLabel,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1,
          stripeColor: stripeColor,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TerminalStatusChip(
                    label: tag,
                    color: stripeColor,
                    filled: true,
                    fontSize: 9,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: t.display(
                  size: 15.5,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '$actionLabel →',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickTile(
    TerminalThemeContext t, {
    required IconData icon,
    required String label,
    required bool filled,
    required VoidCallback onTap,
  }) {
    final bg = filled ? t.lime : t.panel;
    final fg = filled ? terminalInkOn(t.lime) : t.text;
    final iconColor = filled ? fg : t.lime;
    final border = filled ? t.lime : t.line;

    return Material(
      color: bg,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 18, color: iconColor),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: fg,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAutoGenerateDialog(BuildContext context, WidgetRef ref) {
    _showTerminalDialog(
      context,
      title: 'CONFIRM AUTO-GENERATE',
      body:
          'Generate invoices manually right now for all un-invoiced appointments? Note: Automated background generation runs weekly based on organization settings.',
      primaryLabel: 'GENERATE NOW',
      tone: BauhausDialogTone.primary,
      showAiDisclosure: true,
      onPrimary: () async {
        Navigator.pop(context);
        final t = TerminalTheme.forContext(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.generatingInvoicesPleaseWait,
              style: t.mono(
                size: 12,
                weight: FontWeight.w700,
                color: terminalInkOn(t.text),
              ),
            ),
            backgroundColor: t.text,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
          ),
        );

        try {
          final repo = InvoiceAIRepository(ref.read(apiMethodProvider));
          final result = await repo.autoGenerateInvoices(
            organizationId: organizationId ?? 'org_123',
            forceManual: true,
          );

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Success! Generated ${result.successfulInvoices} invoices.',
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w700,
                    color: terminalInkOn(t.lime),
                  ),
                ),
                backgroundColor: t.lime,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
              ),
            );
            _openInvoiceList(context);
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Error: $e',
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w700,
                    color: terminalInkOn(t.error),
                  ),
                ),
                backgroundColor: t.error,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
              ),
            );
          }
        }
      },
    );
  }

  void _showErrorDetectionDialog(BuildContext context) {
    _showTerminalDialog(
      context,
      title: 'ERROR DETECTION',
      tone: BauhausDialogTone.danger,
      body:
          'AI will scan your invoices for common errors like incorrect amounts, '
          'missing fields, and tax calculation issues.',
    );
  }

  void _showPaymentPredictionDialog(BuildContext context) {
    _showTerminalDialog(
      context,
      title: 'PAYMENT PREDICTIONS',
      tone: BauhausDialogTone.info,
      body:
          'Based on client payment history, we predict when invoices will be paid '
          'and identify high-risk late payments.',
    );
  }

  void _showSmartRemindersDialog(BuildContext context) {
    _showTerminalDialog(
      context,
      title: 'SMART REMINDERS',
      tone: BauhausDialogTone.primary,
      body:
          'AI determines the optimal time to send payment reminders based on '
          'client behavior and payment patterns.',
    );
  }

  void _showTerminalDialog(
    BuildContext context, {
    required String title,
    required String body,
    BauhausDialogTone tone = BauhausDialogTone.primary,
    String? primaryLabel,
    VoidCallback? onPrimary,
    bool showAiDisclosure = false,
  }) {
    final t = TerminalTheme.forContext(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: tone,
        icon: Icons.auto_awesome_outlined,
        title: Row(
          children: [
            Expanded(child: Text(title)),
            if (showAiDisclosure) ...[
              const SizedBox(width: 8),
              const _AiAssistedBadge(),
            ],
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              body,
              style: t.mono(
                size: 12,
                weight: FontWeight.w500,
                color: t.text,
                height: 1.45,
              ),
            ),
            if (showAiDisclosure) ...[
              const SizedBox(height: 12),
              const _AiDisclosureCaption(),
            ],
          ],
        ),
        actions: [
          BauhausActionButton(
            text: primaryLabel != null ? 'CANCEL' : 'OK',
            variant: primaryLabel != null
                ? BauhausActionVariant.ghost
                : BauhausActionVariant.primary,
            onPressed: () => Navigator.pop(dialogContext),
          ),
          if (primaryLabel != null)
            BauhausActionButton(
              text: primaryLabel,
              variant: BauhausActionVariant.primary,
              onPressed: onPrimary,
            ),
        ],
      ),
    );
  }
}

class _QuickGenerateWidget extends ConsumerStatefulWidget {
  final String? organizationId;

  const _QuickGenerateWidget({required this.organizationId});

  @override
  ConsumerState<_QuickGenerateWidget> createState() =>
      _QuickGenerateWidgetState();
}

class _QuickGenerateWidgetState extends ConsumerState<_QuickGenerateWidget> {
  final _controller = TextEditingController();
  bool _isGenerating = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleGenerate() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() => _isGenerating = true);

    try {
      final repo = InvoiceAIRepository(ref.read(apiMethodProvider));
      final result = await repo.generateFromText(
        organizationId: widget.organizationId ?? 'org_123',
        textNote: text,
      );

      if (mounted) {
        final t = TerminalTheme.forContext(context);
        _controller.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Success! Generated ${result.successfulInvoices} invoice(s).',
              style: t.mono(
                size: 12,
                weight: FontWeight.w700,
                color: terminalInkOn(t.lime),
              ),
            ),
            backgroundColor: t.lime,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
          ),
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => InvoiceListView(
              organizationId: widget.organizationId ?? '',
              userEmail: '',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final t = TerminalTheme.forContext(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: $e',
              style: t.mono(
                size: 12,
                weight: FontWeight.w700,
                color: terminalInkOn(t.error),
              ),
            ),
            backgroundColor: t.error,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  ThemeData _fieldTheme(BuildContext context, TerminalThemeContext t) {
    final base = Theme.of(context);
    OutlineInputBorder outline(Color color, [double width = 1.0]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        bodyMedium: t.mono(size: 12.5, weight: FontWeight.w600, color: t.text),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: t.bg,
        contentPadding: const EdgeInsets.all(12),
        hintStyle: t.mono(size: 11.5, weight: FontWeight.w500, color: t.muted),
        border: outline(t.line),
        enabledBorder: outline(t.line),
        focusedBorder: outline(t.lime, 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: t.lime,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt, size: 17, color: t.lime),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '01 // QUICK GENERATE',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const _AiAssistedBadge(),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Type a natural language note to auto-create an invoice.',
            style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
          ),
          const SizedBox(height: 10),
          Theme(
            data: _fieldTheme(context, t),
            child: BauhausTextField(
              controller: _controller,
              maxLines: 3,
              hintText:
                  'e.g., "Eva helped Harry with groceries for 2 hours, plus \$50 for food"',
            ),
          ),
          const SizedBox(height: 10),
          const _AiDisclosureCaption(),
          const SizedBox(height: 12),
          TerminalActionButton(
            label: 'GENERATE INVOICE →',
            isLoading: _isGenerating,
            height: 44,
            onPressed: _isGenerating ? null : _handleGenerate,
          ),
        ],
      ),
    );
  }
}

/// Small sharp "AI-assisted" chip shown wherever AI-drafted content appears.
class _AiAssistedBadge extends StatelessWidget {
  const _AiAssistedBadge();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: t.primaryContainer,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: t.lime, width: 1),
      ),
      child: Text(
        l10n.aiAssistedBadge.toUpperCase(),
        style: t.mono(
          size: 9,
          weight: FontWeight.w800,
          color: t.onPrimaryContainer,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Persistent, non-dismissible disclosure shown before the user sends or
/// confirms AI-drafted invoice content.
class _AiDisclosureCaption extends StatelessWidget {
  const _AiDisclosureCaption();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 15, color: t.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            l10n.aiGeneratedContentNotice,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
