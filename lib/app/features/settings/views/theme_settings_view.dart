import 'package:carenest/app/core/providers/theme_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class _ThemeSettingsViewBody extends ConsumerWidget {
  const _ThemeSettingsViewBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final currentMode = ref.watch(themeModeProvider);
    final isLightActive = t.isLight;

    void selectMode(ThemeMode mode) {
      ref.read(themeModeProvider.notifier).setMode(mode);
    }

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.themeAppBarTitle,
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
                  'NDIS // UI',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _ThemePreviewCard(
                    title: 'DARK KINETIC',
                    paletteTag: '#0E0E0E +\n#CCFF00',
                    isSelected: currentMode == ThemeMode.dark,
                    isDarkPreview: true,
                    onTap: () => selectMode(ThemeMode.dark),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ThemePreviewCard(
                    title: 'LIGHT LEDGER',
                    paletteTag: '#F5F5F0 +\n#3F5400',
                    isSelected: currentMode == ThemeMode.light,
                    isDarkPreview: false,
                    onTap: () => selectMode(ThemeMode.light),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TerminalSectionBar(
              title: '01 // ${l10n.appearance}',
              trailing: isLightActive ? 'AA+ 16.4:1' : 'AAA 17.8:1',
            ),
            const SizedBox(height: 12),
            _ModeOptionCard(
              title: l10n.darkMode,
              subtitle: 'OBSIDIAN TERMINAL • #0E0E0E',
              icon: Icons.dark_mode_outlined,
              isSelected: currentMode == ThemeMode.dark,
              onTap: () => selectMode(ThemeMode.dark),
            ),
            const SizedBox(height: 10),
            _ModeOptionCard(
              title: l10n.lightMode,
              subtitle: 'DAYLIGHT LEDGER • #F5F5F0',
              icon: Icons.light_mode_outlined,
              isSelected: currentMode == ThemeMode.light,
              onTap: () => selectMode(ThemeMode.light),
            ),
            const SizedBox(height: 10),
            _ModeOptionCard(
              title: l10n.systemDefault,
              subtitle: 'FOLLOWS DEVICE OS',
              icon: Icons.settings_brightness_outlined,
              isSelected: currentMode == ThemeMode.system,
              onTap: () => selectMode(ThemeMode.system),
            ),
            const SizedBox(height: 20),
            const TerminalSectionBar(
              title: '02 // TELEMETRY CONTRAST & DENSITY',
            ),
            const SizedBox(height: 10),
            TerminalPanel(
              borderWidth: 1.5,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(width: 8, height: 8, color: t.lime),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'CARE_NEST TERMINAL THEME',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TerminalStatusChip(
                        label: 'SYNCED',
                        color: t.cobalt,
                        fontSize: 9,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: t.lime.withValues(
                            alpha: t.isLight ? 0.12 : 0.14,
                          ),
                          border: Border.all(color: t.lime, width: 1),
                        ),
                        child: Icon(
                          Icons.palette_outlined,
                          color: t.lime,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.themeInfoMessage,
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w500,
                            color: t.muted,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: t.panel,
                      border: Border.all(color: t.line, width: 1),
                    ),
                    child: Text(
                      'WCAG ${isLightActive ? 'AA+' : 'AAA'} • 0PX SHARP LEDGER • 14PX GRID',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.lime,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: 'APPLY APPEARANCE →',
          onPressed: () => Navigator.pop(context),
        ),
      ),
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  final String title;
  final String paletteTag;
  final bool isSelected;
  final bool isDarkPreview;
  final VoidCallback onTap;

  const _ThemePreviewCard({
    required this.title,
    required this.paletteTag,
    required this.isSelected,
    required this.isDarkPreview,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final frameBg = isDarkPreview ? TerminalTheme.bg : TerminalTheme.lightBg;
    final framePanel = isDarkPreview
        ? TerminalTheme.panel
        : TerminalTheme.lightPanel;
    final frameAccent = isDarkPreview
        ? TerminalTheme.lime
        : TerminalTheme.lightPrimary;
    final frameLine = isDarkPreview
        ? TerminalTheme.line
        : TerminalTheme.lightLine;
    final frameInk = isDarkPreview
        ? TerminalTheme.text
        : TerminalTheme.lightInk;
    final frameMuted = isDarkPreview
        ? TerminalTheme.muted
        : TerminalTheme.lightMuted;

    return Material(
      color: t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? t.lime : t.line,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: isSelected ? t.lime : t.muted,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: isSelected ? t.lime : Colors.transparent,
                      border: Border.all(
                        color: isSelected ? t.lime : t.line,
                        width: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: frameBg,
                  border: Border.all(color: frameLine, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 48, height: 5, color: frameAccent),
                        const Spacer(),
                        Container(width: 6, height: 6, color: frameAccent),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(height: 1, color: frameLine),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: framePanel,
                        border: Border.all(color: frameLine, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(width: 64, height: 4, color: frameInk),
                          const SizedBox(height: 4),
                          Container(width: 40, height: 3, color: frameMuted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(width: 34, height: 8, color: frameAccent),
                        const SizedBox(width: 6),
                        Container(
                          width: 34,
                          height: 8,
                          decoration: BoxDecoration(
                            color: framePanel,
                            border: Border.all(color: frameLine, width: 1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: frameBg,
                      border: Border.all(color: t.line, width: 1),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(width: 10, height: 10, color: frameAccent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      paletteTag,
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w600,
                        color: t.muted,
                        height: 1.25,
                      ),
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
}

class _ModeOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final fill = isSelected
        ? t.lime.withValues(alpha: t.isLight ? 0.12 : 0.14)
        : t.card;

    return Material(
      color: fill,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? t.lime : t.line,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  color: isSelected ? t.lime : Colors.transparent,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          size: 20,
                          color: isSelected ? t.lime : t.muted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title.toUpperCase(),
                                style: t.display(
                                  size: 16,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
                                style: t.mono(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: isSelected ? t.lime : t.muted,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: isSelected ? t.lime : Colors.transparent,
                            border: Border.all(
                              color: isSelected ? t.lime : t.line,
                              width: 1.5,
                            ),
                          ),
                          child: isSelected
                              ? Icon(
                                  Icons.check,
                                  size: 14,
                                  color: terminalInkOn(t.lime),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [ThemeSettingsView] so the screen and anything it opens (dialogs, sheets)
/// render in the terminal palette.
class ThemeSettingsView extends StatelessWidget {
  const ThemeSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _ThemeSettingsViewBody(),
    );
  }
}
