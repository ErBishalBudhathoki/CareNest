import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/settings/widgets/superannuation_details_form.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';

/// Employee-facing view/update of superannuation details after onboarding.
///
/// The details come from the employee's onboarding record (captured at the
/// Superannuation step) and are what payslips print under Superannuation
/// guarantee. Saving updates the same onboarding record.
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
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
    final data = (response['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final steps = (data['steps'] as Map?)?.cast<String, dynamic>() ?? const {};
    _superStep =
        (steps['superannuation'] as Map?)?.cast<String, dynamic>() ?? const {};
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final api = ref.read(app_providers.apiMethodProvider);
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'SUPERANNUATION',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: colorScheme.onSurface, width: 2)),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(BauhausDesign.space6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _loadError!,
                      textAlign: TextAlign.center,
                      style: TerminalTheme.textTheme(context).bodyMedium,
                    ),
                    const SizedBox(height: BauhausDesign.space4),
                    BauhausActionButton(
                      text: 'RETRY',
                      icon: Icons.refresh_rounded,
                      onPressed: _load,
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(BauhausDesign.space5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Superannuation details',
                    style: TerminalTheme.textTheme(context).headlineMedium,
                  ),
                  const SizedBox(height: BauhausDesign.space2),
                  Text(
                    'These details appear on your payslips under Superannuation guarantee. '
                    'Update them whenever you change funds.',
                    style: TerminalTheme.textTheme(context).bodyMedium,
                  ),
                  const SizedBox(height: BauhausDesign.space4),
                  SuperannuationDetailsForm(
                    initialData: _superStep,
                    onSave: (data) => api.updateSuperannuationDetails(data),
                  ),
                  const SizedBox(height: BauhausDesign.space6),
                ],
              ),
            ),
    );
  }
}


/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [SuperannuationSettingsView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class SuperannuationSettingsView extends StatelessWidget {


  const SuperannuationSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _SuperannuationSettingsViewBody(),
    );
  }
}
