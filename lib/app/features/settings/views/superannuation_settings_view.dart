import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/settings/widgets/superannuation_details_form.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Employee-facing view/update of superannuation details after onboarding.
///
/// The details come from the employee's onboarding record (captured at the
/// Superannuation step) and are what payslips print under Superannuation
/// guarantee. Saving updates the same onboarding record.
class _SuperannuationSettingsViewBody extends ConsumerStatefulWidget {
  const _SuperannuationSettingsViewBody();

  @override
  ConsumerState<_SuperannuationSettingsViewBody> createState() =>
      _SuperannuationSettingsViewState();
}

class _SuperannuationSettingsViewState
    extends ConsumerState<_SuperannuationSettingsViewBody> {
  bool _loading = true;
  String? _loadError;
  Map<String, dynamic> _superStep = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    final api = ref.read(app_providers.apiMethodProvider);
    final response = await api.getSuperannuationDetails();
    if (!mounted) return;
    if (response['success'] != true) {
      setState(() {
        _loading = false;
        _loadError =
            response['message']?.toString() ?? 'Could not load super details';
      });
      return;
    }
    final data =
        (response['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final steps = (data['steps'] as Map?)?.cast<String, dynamic>() ?? const {};
    _superStep =
        (steps['superannuation'] as Map?)?.cast<String, dynamic>() ?? const {};
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final api = ref.read(app_providers.apiMethodProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'SUPERANNUATION',
        centerTitle: false,
        onBack: () => Navigator.pop(context),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'ATO // SGC',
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
      body: _loading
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
                    'LOADING SUPERANNUATION...',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            )
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TerminalNoticeBanner(message: _loadError!, isError: true),
                    const SizedBox(height: 16),
                    TerminalActionButton(
                      label: 'RETRY',
                      icon: Icons.refresh_rounded,
                      onPressed: _load,
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TerminalContextBanner(
                    label: 'ATO // SG COMPLIANCE',
                    title: 'Superannuation details',
                    subtitle:
                        'These details appear on your payslips under Superannuation guarantee. '
                        'Update them whenever you change funds.',
                    accent: t.lime,
                    trailing: Icon(
                      Icons.verified_user_outlined,
                      color: t.lime,
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const TerminalSectionBar(
                    title: '01 // FUND & MEMBER RECORD',
                    trailing: 'PAYSLIP_SYNC',
                  ),
                  const SizedBox(height: 10),
                  TerminalPanel(
                    borderWidth: 1.5,
                    padding: const EdgeInsets.all(14),
                    child: SuperannuationDetailsForm(
                      initialData: _superStep,
                      onSave: (data) => api.updateSuperannuationDetails(data),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [SuperannuationSettingsView] so the screen and anything it opens
/// (dialogs, sheets) render in the terminal palette.
class SuperannuationSettingsView extends StatelessWidget {
  const SuperannuationSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _SuperannuationSettingsViewBody(),
    );
  }
}
