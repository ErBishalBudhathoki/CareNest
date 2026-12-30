import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';

class OnboardingSuccessView extends StatelessWidget {
  final String status;
  final VoidCallback? onReviewPressed;

  const OnboardingSuccessView({
    super.key,
    required this.status,
    this.onReviewPressed,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final data = _statusData(t);

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTopTelemetryBar(t, data),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildConfirmationPanel(t, data),
                              const SizedBox(height: 12),
                              _buildPipelinePanel(t, data),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (status == 'rejected')
                TerminalActionButton(
                  label: 'Review Submission',
                  icon: Icons.arrow_forward,
                  height: 50,
                  background: t.error,
                  foreground: terminalInkOn(t.error),
                  onPressed: onReviewPressed,
                )
              else
                TerminalActionButton(
                  label: 'Back to Home',
                  icon: Icons.arrow_forward,
                  height: 50,
                  background: t.lime,
                  foreground: terminalInkOn(t.lime),
                  onPressed: () {
                    Navigator.pushReplacementNamed(context, Routes.login);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopTelemetryBar(TerminalThemeContext t, _StatusData data) {
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.line, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'CARENEST // NDIS-ONBOARD',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            data.headerTag,
            style: t.mono(
              size: 10,
              weight: FontWeight.w800,
              color: data.color,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationPanel(TerminalThemeContext t, _StatusData data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: data.color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            color: data.color,
            child: Icon(data.icon, size: 32, color: terminalInkOn(data.color)),
          ),
          const SizedBox(height: 18),
          Text(
            data.title.toUpperCase(),
            textAlign: TextAlign.center,
            style: t.display(
              size: 22,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.3,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: t.isLight ? 0.14 : 0.16),
              border: Border.all(color: data.color, width: 1),
            ),
            child: Text(
              data.statusBanner,
              textAlign: TextAlign.center,
              style: t.mono(
                size: 10,
                weight: FontWeight.w800,
                color: data.color,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            data.message,
            textAlign: TextAlign.center,
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPipelinePanel(TerminalThemeContext t, _StatusData data) {
    final completedCount = data.pipeline
        .where((step) => step.state == _PipelineStepState.done)
        .length;

    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: t.card,
              border: Border(bottom: BorderSide(color: t.line, width: 1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'VERIFICATION PIPELINE',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
                Text(
                  '$completedCount / ${data.pipeline.length} COMPLETE',
                  style: t
                      .mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.text,
                        letterSpacing: 0.5,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < data.pipeline.length; i++) ...[
            if (i > 0) Divider(color: t.line, height: 1, thickness: 1),
            _buildPipelineRow(t, data.pipeline[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildPipelineRow(TerminalThemeContext t, _PipelineStep step) {
    final Color iconBg;
    final Color iconBorder;
    final Color iconColor;
    final Color chipColor;
    final bool chipFilled;
    final IconData icon;
    final String chipLabel;
    final Color titleColor;

    switch (step.state) {
      case _PipelineStepState.done:
        iconBg = t.lime;
        iconBorder = t.lime;
        iconColor = terminalInkOn(t.lime);
        chipColor = t.lime;
        chipFilled = true;
        icon = Icons.check;
        chipLabel = 'DONE';
        titleColor = t.text;
      case _PipelineStepState.pending:
        iconBg = t.bg;
        iconBorder = t.orange;
        iconColor = t.orange;
        chipColor = t.orange;
        chipFilled = false;
        icon = Icons.more_horiz;
        chipLabel = 'PENDING';
        titleColor = t.text;
      case _PipelineStepState.actionRequired:
        iconBg = t.bg;
        iconBorder = t.error;
        iconColor = t.error;
        chipColor = t.error;
        chipFilled = false;
        icon = Icons.priority_high;
        chipLabel = 'REVIEW';
        titleColor = t.text;
      case _PipelineStepState.queued:
        iconBg = t.bg;
        iconBorder = t.line;
        iconColor = t.muted;
        chipColor = t.muted;
        chipFilled = false;
        icon = Icons.lock_outline;
        chipLabel = 'QUEUED';
        titleColor = t.muted;
    }

    return Container(
      color: step.state == _PipelineStepState.pending ? t.card : t.panel,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconBg,
              border: Border.all(color: iconBorder, width: 1.5),
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: titleColor,
                        letterSpacing: 0.4,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  step.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TerminalStatusChip(
            label: chipLabel,
            color: chipColor,
            filled: chipFilled,
            fontSize: 9.5,
          ),
        ],
      ),
    );
  }

  _StatusData _statusData(TerminalThemeContext t) {
    switch (status) {
      case 'completed':
        return _StatusData(
          headerTag: 'STATE: ACTIVE',
          title: 'Onboarding Complete',
          statusBanner: 'STATUS: APPROVED & ACTIVE',
          message:
              'Everything has been approved. Welcome to the team — your profile is live and ready for shifts.',
          icon: Icons.check,
          color: t.lime,
          pipeline: const [
            _PipelineStep(
              title: '01 SUBMITTED',
              subtitle: 'Dossier & ID uploaded',
              state: _PipelineStepState.done,
            ),
            _PipelineStep(
              title: '02 ADMIN VERIFICATION',
              subtitle: 'NDIS clearance approved',
              state: _PipelineStepState.done,
            ),
            _PipelineStep(
              title: '03 ACCOUNT ACTIVATED',
              subtitle: 'Shift roster access enabled',
              state: _PipelineStepState.done,
            ),
          ],
        );
      case 'submitted':
      case 'review_pending':
        return _StatusData(
          headerTag: 'STATE: IN QUEUE',
          title: 'Submission Received',
          statusBanner: 'STATUS: PENDING ADMIN REVIEW',
          message:
              'Your NDIS worker screening credentials and onboarding dossier have been logged into the verification queue (1–2 business days).',
          icon: Icons.check,
          color: t.lime,
          pipeline: const [
            _PipelineStep(
              title: '01 SUBMITTED',
              subtitle: 'Dossier & ID uploaded',
              state: _PipelineStepState.done,
            ),
            _PipelineStep(
              title: '02 ADMIN VERIFICATION',
              subtitle: 'NDIS clearance check',
              state: _PipelineStepState.pending,
            ),
            _PipelineStep(
              title: '03 ACCOUNT ACTIVATED',
              subtitle: 'Shift roster access',
              state: _PipelineStepState.queued,
            ),
          ],
        );
      case 'rejected':
        return _StatusData(
          headerTag: 'STATE: ATTENTION',
          title: 'Action Required',
          statusBanner: 'STATUS: CHANGES REQUESTED',
          message:
              'Some of your details or documents need attention. Review the feedback and resubmit.',
          icon: Icons.priority_high,
          color: t.error,
          pipeline: const [
            _PipelineStep(
              title: '01 SUBMITTED',
              subtitle: 'Initial dossier logged',
              state: _PipelineStepState.done,
            ),
            _PipelineStep(
              title: '02 ADMIN VERIFICATION',
              subtitle: 'Updates requested on documents',
              state: _PipelineStepState.actionRequired,
            ),
            _PipelineStep(
              title: '03 ACCOUNT ACTIVATED',
              subtitle: 'Shift roster access',
              state: _PipelineStepState.queued,
            ),
          ],
        );
      default:
        return _StatusData(
          headerTag: 'STATE: SYNCING',
          title: 'Processing',
          statusBanner: 'STATUS: UPDATING RECORD',
          message: 'Your onboarding status is being updated.',
          icon: Icons.info_outline,
          color: t.cobalt,
          pipeline: const [
            _PipelineStep(
              title: '01 SUBMITTED',
              subtitle: 'Dossier syncing',
              state: _PipelineStepState.pending,
            ),
            _PipelineStep(
              title: '02 ADMIN VERIFICATION',
              subtitle: 'NDIS clearance check',
              state: _PipelineStepState.queued,
            ),
            _PipelineStep(
              title: '03 ACCOUNT ACTIVATED',
              subtitle: 'Shift roster access',
              state: _PipelineStepState.queued,
            ),
          ],
        );
    }
  }
}

enum _PipelineStepState { done, pending, actionRequired, queued }

class _PipelineStep {
  final String title;
  final String subtitle;
  final _PipelineStepState state;

  const _PipelineStep({
    required this.title,
    required this.subtitle,
    required this.state,
  });
}

class _StatusData {
  final String headerTag;
  final String title;
  final String statusBanner;
  final String message;
  final IconData icon;
  final Color color;
  final List<_PipelineStep> pipeline;

  const _StatusData({
    required this.headerTag,
    required this.title,
    required this.statusBanner,
    required this.message,
    required this.icon,
    required this.color,
    required this.pipeline,
  });
}
