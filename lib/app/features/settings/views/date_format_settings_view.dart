import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/settings/providers/settings_providers.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/app_bar_widget.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

/// Screen to configure the user's preferred date format for parsing ambiguous numeric dates.
///
/// Provides two options:
/// - Month/Day/Year (US)
/// - Day/Month/Year
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
class _DateFormatSettingsViewBody extends ConsumerWidget {
  const _DateFormatSettingsViewBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(dateFormatSettingsViewModelProvider);
    // Trigger a one-time load when first built, while keeping the view stateless.
    if (!vm.isLoaded && !vm.isLoading) {
      // Schedule asynchronously to avoid side-effects during build.
      Future.microtask(
        () => ref.read(dateFormatSettingsViewModelProvider.notifier).load(),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBarWidget(
        title: AppLocalizations.of(context)!.dateFormatAppBarTitle,
      ),
      body: vm.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: TerminalTheme.primary),
            )
          : Padding(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info Card
                  BauhausCard(
                    padding: const EdgeInsets.all(BauhausDesign.space4),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(BauhausDesign.space3),
                          decoration: BoxDecoration(
                            color: TerminalTheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                              BauhausDesign.radiusMd,
                            ),
                            border: Border.all(color: TerminalTheme.primary),
                          ),
                          child: Icon(
                            Icons.event_outlined,
                            color: TerminalTheme.primary,
                          ),
                        ),
                        const SizedBox(width: BauhausDesign.space4),
                        Expanded(
                          child: Text(
                            AppLocalizations.of(context)!.dateFormatInfoMessage,
                            style: TerminalTheme.textTheme(context)
                                .bodyMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: BauhausDesign.space6),
                  Text(
                    AppLocalizations.of(context)!.formatOptions,
                    style: TerminalTheme.textTheme(context).labelSmall
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                  ),
                  const SizedBox(height: BauhausDesign.space4),
                  _buildOptionCard(
                    context,
                    title: AppLocalizations.of(context)!.monthDayYearUs,
                    subtitle: AppLocalizations.of(context)!.monthDayYearExample,
                    icon: Icons.flag_outlined,
                    isSelected: vm.selected == 'mdy',
                    onTap: () => ref
                        .read(dateFormatSettingsViewModelProvider.notifier)
                        .select('mdy'),
                  ),
                  const SizedBox(height: BauhausDesign.space4),
                  _buildOptionCard(
                    context,
                    title: AppLocalizations.of(context)!.dayMonthYear,
                    subtitle: AppLocalizations.of(context)!.dayMonthYearExample,
                    icon: Icons.public,
                    isSelected: vm.selected == 'dmy',
                    onTap: () => ref
                        .read(dateFormatSettingsViewModelProvider.notifier)
                        .select('dmy'),
                  ),
                  if (vm.errorMessage != null) ...[
                    const SizedBox(height: BauhausDesign.space4),
                    Text(
                      vm.errorMessage!,
                      style: TerminalTheme.textTheme(
                        context,
                      ).bodySmall?.copyWith(color: TerminalTheme.error),
                    ),
                  ],
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: BauhausActionButton(
                      text: AppLocalizations.of(context)!.saveButton,
                      onPressed: vm.isLoading
                          ? null
                          : () async {
                              await ref
                                  .read(
                                    dateFormatSettingsViewModelProvider
                                        .notifier,
                                  )
                                  .save();
                              if (vm.saveSucceeded && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Row(
                                      children: [
                                        Icon(
                                          Icons.check_circle,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSecondary,
                                        ),
                                        const SizedBox(
                                          width: BauhausDesign.space3,
                                        ),
                                        Text(
                                          AppLocalizations.of(
                                            context,
                                          )!.dateFormatSaved,
                                          style:
                                              TerminalTheme.textTheme(
                                                context,
                                              ).bodyMedium?.copyWith(
                                                color: Theme.of(
                                                  context,
                                                ).colorScheme.onSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: TerminalTheme.success,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        BauhausDesign.radiusMd,
                                      ),
                                      side: BorderSide(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.outline,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                );
                                Navigator.of(context).pop();
                              }
                            },
                      isLoading: vm.isLoading,
                      variant: BauhausActionVariant.primary,
                      isFullWidth: true,
                    ),
                  ),
                ],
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
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(BauhausDesign.space4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          border: Border.all(
            color: isSelected
                ? TerminalTheme.primary
                : Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1.5,
          ),
          boxShadow: isSelected ? const [BauhausDesign.shadowHardSm] : [],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(BauhausDesign.space2),
              decoration: BoxDecoration(
                color: isSelected
                    ? TerminalTheme.primary.withValues(alpha: 0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
              ),
              child: Icon(
                icon,
                color: isSelected
                    ? TerminalTheme.primary
                    : Theme.of(context).colorScheme.onSurfaceVariant,
                size: 24,
              ),
            ),
            const SizedBox(width: BauhausDesign.space4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TerminalTheme.textTheme(context).titleSmall
                        ?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? Theme.of(context).colorScheme.onSurface
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TerminalTheme.textTheme(context).bodySmall
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: TerminalTheme.primary,
                ),
                child: Icon(
                  Icons.check,
                  size: 16,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}


/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [DateFormatSettingsView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class DateFormatSettingsView extends StatelessWidget {


  const DateFormatSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _DateFormatSettingsViewBody(),
    );
  }
}
