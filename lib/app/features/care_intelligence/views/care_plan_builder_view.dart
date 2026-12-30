import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/care_intelligence/viewmodels/care_plan_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CarePlanBuilderView extends ConsumerStatefulWidget {
  const CarePlanBuilderView({super.key});

  @override
  ConsumerState<CarePlanBuilderView> createState() =>
      _CarePlanBuilderViewState();
}

class _CarePlanBuilderViewState extends ConsumerState<CarePlanBuilderView> {
  int _activeStep = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    final orgId = ref.read(organizationIdProvider);
    const clientId = 'placeholder_client_id';

    if (orgId != null) {
      ref
          .read(carePlanViewModelProvider.notifier)
          .generateCarePlan(clientId: clientId, organizationId: orgId);
      ref
          .read(carePlanViewModelProvider.notifier)
          .generateSmartGoals(clientId: clientId, organizationId: orgId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(carePlanViewModelProvider);
    final generatedDate = DateTime.now().toLocal().toString().split(' ')[0];

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'CARE PLAN BUILDER',
          onBack: () => Navigator.maybePop(context),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: t.onPrimary, width: 1.5),
                  ),
                  child: Text(
                    'NDIS // PLAN',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.onPrimary,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: state.isLoading
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: t.lime,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'GENERATING CARE PLAN...',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              )
            : state.error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: TerminalPanel(
                    stripeColor: t.error,
                    borderColor: t.error,
                    borderWidth: 1.5,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TerminalStatusChip(
                          label: 'Error',
                          color: t.error,
                          filled: true,
                          showLed: true,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          state.error!,
                          style: t.mono(
                            size: 12,
                            weight: FontWeight.w600,
                            color: t.text,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TerminalActionButton(
                          label: 'RETRY',
                          icon: Icons.refresh_rounded,
                          background: t.error,
                          onPressed: _loadData,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TerminalContextBanner(
                            label: 'GENERATED $generatedDate',
                            title: 'INTELLIGENT CARE PLAN',
                            subtitle:
                                'AI-optimized strategy aligned with recent assessments and outcomes.',
                            accent: t.lime,
                            trailing: TerminalStatusChip(
                              label: 'DRAFT',
                              color: t.lime,
                              showLed: true,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TerminalFilterBar(
                            labels: const ['01', '02', '03'],
                            selectedIndex: _activeStep,
                            onSelected: (index) {
                              setState(() {
                                _activeStep = index;
                              });
                            },
                          ),
                          const SizedBox(height: 20),
                          TerminalSectionBar(
                            title: '01 // INTELLIGENT CARE PLAN',
                            trailing: 'AI-OPTIMIZED',
                            accent: _activeStep == 0 ? t.lime : t.line,
                          ),
                          const SizedBox(height: 10),
                          _buildCarePlanInfo(t, state, generatedDate),
                          const SizedBox(height: 20),
                          TerminalSectionBar(
                            title: '02 // SMART GOALS',
                            trailing:
                                '${state.goals.length.toString().padLeft(2, '0')} GOALS',
                            accent: _activeStep == 1 ? t.cobalt : t.line,
                          ),
                          const SizedBox(height: 10),
                          if (state.goals.isEmpty)
                            _buildEmptyGoalsPanel(t)
                          else
                            ...state.goals.map(
                              (goal) => _buildGoalCard(t, goal),
                            ),
                          const SizedBox(height: 20),
                          TerminalSectionBar(
                            title: '03 // PLAN SUMMARY',
                            trailing: 'LEDGER',
                            accent: _activeStep == 2 ? t.orange : t.line,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'SMART GOALS',
                                  value: state.goals.length.toString().padLeft(
                                    2,
                                    '0',
                                  ),
                                  detail: state.goals.isEmpty
                                      ? 'PENDING'
                                      : 'READY',
                                  accent: t.cobalt,
                                  valueColor: t.text,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'GENERATED',
                                  value: generatedDate,
                                  detail: 'AI STRATEGY',
                                  accent: t.lime,
                                  valueColor: t.lime,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  TerminalBottomActionBar(
                    child: TerminalActionButton(
                      onPressed: () {
                        // Logic to save or further adapt the plan
                      },
                      label: 'SAVE CARE PLAN',
                      icon: Icons.arrow_forward_rounded,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildCarePlanInfo(
    TerminalThemeContext t,
    CarePlanState state,
    String generatedDate,
  ) {
    return TerminalPanel(
      stripeColor: _activeStep == 0 ? t.lime : t.cobalt,
      borderColor: t.line,
      borderWidth: 1.5,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'AI-OPTIMIZED STRATEGY',
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              TerminalStatusChip(label: 'ACTIVE', color: t.lime, fontSize: 9),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Generated on: $generatedDate',
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          Text(
            'This care plan has been customized based on recent assessments, risk factors, and desired outcomes.',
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

  Widget _buildEmptyGoalsPanel(TerminalThemeContext t) {
    return TerminalPanel(
      stripeColor: t.line,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Icon(Icons.track_changes, color: t.muted, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No Goals Generated',
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap generate to create AI-powered SMART goals.',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: t.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TerminalActionButton(
            label: '+ GENERATE GOALS',
            outlined: true,
            borderColor: t.lime,
            foreground: t.lime,
            height: 40,
            onPressed: _loadData,
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(TerminalThemeContext t, dynamic goal) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TerminalPanel(
        stripeColor: t.lime,
        borderColor: t.line,
        borderWidth: 1.2,
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.lime,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Icon(Icons.check, size: 15, color: terminalInkOn(t.lime)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (goal.title ?? 'Goal').toString(),
                    style: t.display(
                      size: 14,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (goal.description ?? 'Goal description...').toString(),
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
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: t.muted, size: 20),
          ],
        ),
      ),
    );
  }
}
