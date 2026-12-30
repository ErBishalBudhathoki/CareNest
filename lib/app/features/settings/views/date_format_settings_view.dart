import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/settings/providers/settings_providers.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Screen to configure the user's preferred date format for parsing ambiguous
/// numeric dates.
///
/// Provides two options:
/// - Month/Day/Year (US)
/// - Day/Month/Year
class _DateFormatSettingsViewBody extends ConsumerWidget {
  const _DateFormatSettingsViewBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final vm = ref.watch(dateFormatSettingsViewModelProvider);
    // Trigger a one-time load when first built, while keeping the view stateless.
    if (!vm.isLoaded && !vm.isLoading) {
      // Schedule asynchronously to avoid side-effects during build.
      Future.microtask(
        () => ref.read(dateFormatSettingsViewModelProvider.notifier).load(),
      );
    }

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.dateFormatAppBarTitle,
        centerTitle: false,
        subtitle: 'LOCALE // DATE PARSE',
      ),
      body: vm.isLoading
          ? Center(child: CircularProgressIndicator(color: t.lime))
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              children: [
                TerminalContextBanner(
                  label: 'LOCALE // DATE PARSE',
                  title: l10n.formatOptions,
                  subtitle: l10n.dateFormatInfoMessage,
                  accent: t.cobalt,
                ),
                const SizedBox(height: 12),
                TerminalSectionBar(
                  title: l10n.formatOptions,
                  trailing: vm.selected.toUpperCase(),
                  accent: t.lime,
                ),
                const SizedBox(height: 10),
                _buildOptionCard(
                  context,
                  title: l10n.monthDayYearUs,
                  subtitle: l10n.monthDayYearExample,
                  icon: Icons.flag_outlined,
                  isSelected: vm.selected == 'mdy',
                  onTap: () => ref
                      .read(dateFormatSettingsViewModelProvider.notifier)
                      .select('mdy'),
                ),
                const SizedBox(height: 10),
                _buildOptionCard(
                  context,
                  title: l10n.dayMonthYear,
                  subtitle: l10n.dayMonthYearExample,
                  icon: Icons.public,
                  isSelected: vm.selected == 'dmy',
                  onTap: () => ref
                      .read(dateFormatSettingsViewModelProvider.notifier)
                      .select('dmy'),
                ),
                if (vm.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  TerminalNoticeBanner(
                    label: 'ERROR',
                    message: vm.errorMessage!,
                    isError: true,
                  ),
                ],
              ],
            ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: l10n.saveButton,
          icon: Icons.save_outlined,
          isLoading: vm.isLoading,
          onPressed: vm.isLoading
              ? null
              : () async {
                  await ref
                      .read(dateFormatSettingsViewModelProvider.notifier)
                      .save();
                  if (vm.saveSucceeded && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            Icon(Icons.check_circle, color: t.onPrimary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                l10n.dateFormatSaved,
                                style: t.mono(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: t.onPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        backgroundColor: t.lime,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    Navigator.of(context).pop();
                  }
                },
        ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final t = TerminalTheme.forContext(context);
    return GestureDetector(
      onTap: onTap,
      child: TerminalPanel(
        color: isSelected ? t.card : t.panel,
        borderColor: isSelected ? t.lime : t.line,
        borderWidth: isSelected ? 2 : 1,
        stripeColor: isSelected ? t.lime : null,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? t.primaryContainer : t.card,
                border: Border.all(
                  color: isSelected ? t.lime : t.line,
                  width: 1.2,
                ),
              ),
              child: Icon(
                icon,
                color: isSelected ? t.onPrimaryContainer : t.muted,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: t.display(
                      size: 14,
                      weight: FontWeight.w800,
                      color: isSelected ? t.text : t.muted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w600,
                      color: t.muted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? t.lime : Colors.transparent,
                border: Border.all(
                  color: isSelected ? t.lime : t.line,
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? Icon(Icons.check, size: 15, color: terminalInkOn(t.lime))
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [DateFormatSettingsView] so the screen and anything it opens (dialogs,
/// sheets) render in the terminal palette.
class DateFormatSettingsView extends StatelessWidget {
  const DateFormatSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _DateFormatSettingsViewBody(),
    );
  }
}
