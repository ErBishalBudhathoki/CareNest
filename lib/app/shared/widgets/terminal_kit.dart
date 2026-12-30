import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared app-wide Dark Kinetic Terminal UI primitives (`DESIGN.md`).
///
/// Strictly sharp (`0px` corners), zero blur shadows, dual-mode aware via
/// [TerminalTheme.forContext], and contrast-safe via
/// [BauhausDesign.readableOnColor].

/// Luminance-safe ink color for text or icons sitting directly on [fill].
Color terminalInkOn(Color fill) => BauhausDesign.readableOnColor(fill);

/// Standard Dark Kinetic Terminal AppBar for pushed subscreens and hubs:
/// solid primary fill (acid lime in dark mode, deep olive in light mode),
/// crisp 2px bottom border, optional mono subtitle, and brightness-matched
/// status-bar icons.
class TerminalAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final VoidCallback? onBack;
  final bool showBack;
  final bool centerTitle;

  const TerminalAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.onBack,
    this.showBack = true,
    this.centerTitle = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final bg = t.lime;
    final fg = t.onPrimary;
    final overlay = ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: bg,
      foregroundColor: fg,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      systemOverlayStyle: overlay,
      elevation: 0,
      centerTitle: centerTitle,
      shape: Border(bottom: BorderSide(color: t.line, width: 2)),
      leading: showBack
          ? IconButton(
              icon: Icon(Icons.arrow_back, color: fg, size: 22),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: onBack ?? () => Navigator.maybePop(context),
            )
          : null,
      title: subtitle != null && subtitle!.trim().isNotEmpty
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: centerTitle
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 16,
                    weight: FontWeight.w800,
                    color: fg,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle!.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 9,
                    weight: FontWeight.w700,
                    color: fg.withValues(alpha: 0.8),
                    letterSpacing: 0.9,
                  ),
                ),
              ],
            )
          : Text(
              title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.display(
                size: 17,
                weight: FontWeight.w800,
                color: fg,
                letterSpacing: 0.8,
              ),
            ),
      actions: actions,
    );
  }
}

/// Square monogram tile for people/entities (never shows raw IDs or emails).
class TerminalMonogramTile extends StatelessWidget {
  final String name;
  final Color accent;
  final bool filled;
  final double size;

  const TerminalMonogramTile({
    super.key,
    required this.name,
    required this.accent,
    this.filled = false,
    this.size = 42,
  });

  String _initials(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return '?';
    final parts = cleaned
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return cleaned.substring(0, cleaned.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final bg = filled
        ? accent
        : accent.withValues(alpha: t.isLight ? 0.14 : 0.16);
    final fg = filled ? terminalInkOn(accent) : accent;
    final borderColor = filled ? t.line : accent;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Text(
        _initials(name),
        style: t.mono(
          size: size * 0.34,
          weight: FontWeight.w800,
          color: fg,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Sharp rectangular status badge with optional square LED indicator.
class TerminalStatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;
  final bool showLed;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const TerminalStatusChip({
    super.key,
    required this.label,
    required this.color,
    this.filled = false,
    this.showLed = false,
    this.fontSize = 10,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final bg = filled
        ? color
        : color.withValues(alpha: t.isLight ? 0.14 : 0.16);
    final fg = filled ? terminalInkOn(color) : color;
    final borderColor = filled ? t.line : color.withValues(alpha: 0.85);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLed) ...[
            Container(width: 6, height: 6, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: fontSize,
                weight: FontWeight.w800,
                color: fg,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Section header with a crisp 4px vertical accent bar, uppercase Archivo
/// title, and optional right-aligned mono metadata or subtitle.
class TerminalSectionBar extends StatelessWidget {
  final String title;
  final String? trailing;
  final String? subtitle;
  final Color? accent;

  const TerminalSectionBar({
    super.key,
    required this.title,
    this.trailing,
    this.subtitle,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final barColor = accent ?? t.lime;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 4, height: 18, color: barColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.display(
                  size: 14,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.9,
                ),
              ),
            ),
            if (trailing != null && trailing!.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                trailing!.toUpperCase(),
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ],
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Text(
              subtitle!,
              style: t.mono(
                size: 10,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.35,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Modular sharp panel with optional left accent stripe and inner padding.
class TerminalPanel extends StatelessWidget {
  final Widget child;
  final Color? color;
  final Color? borderColor;
  final Color? stripeColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  const TerminalPanel({
    super.key,
    required this.child,
    this.color,
    this.borderColor,
    this.stripeColor,
    this.borderWidth = 1,
    this.padding = const EdgeInsets.all(14),
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final bg = color ?? t.card;
    final stroke = borderColor ?? t.line;

    final body = stripeColor == null
        ? Padding(padding: padding, child: child)
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: stripeColor),
                Expanded(
                  child: Padding(padding: padding, child: child),
                ),
              ],
            ),
          );

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: stroke, width: borderWidth),
      ),
      child: body,
    );
  }
}

/// Sharp context / hero banner strip with 4px left accent bar.
class TerminalContextBanner extends StatelessWidget {
  final String label;
  final String title;
  final String? subtitle;
  final String? trailingTag;
  final Widget? trailing;
  final Widget? footer;
  final Color? accent;

  const TerminalContextBanner({
    super.key,
    required this.label,
    required this.title,
    this.subtitle,
    this.trailingTag,
    this.trailing,
    this.footer,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final barColor = accent ?? t.lime;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1.5,
      stripeColor: barColor,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: barColor,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 19,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ] else if (trailingTag != null && trailingTag!.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  trailingTag!.toUpperCase(),
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ],
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.35,
              ),
            ),
          ],
          if (footer != null) ...[
            const SizedBox(height: 10),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 8),
            footer!,
          ],
        ],
      ),
    );
  }
}

/// Compact KPI telemetry tile with a 3px colored top bar and tabular figure.
class TerminalKpiTile extends StatelessWidget {
  final String label;
  final String value;
  final String? detail;
  final Color? accent;
  final Color? valueColor;
  final IconData? icon;

  const TerminalKpiTile({
    super.key,
    required this.label,
    required this.value,
    this.detail,
    this.accent,
    this.valueColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final barColor = accent ?? t.line;
    final numberColor = valueColor ?? t.text;

    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(height: 3, width: double.infinity, color: barColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 12, color: t.muted),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 9,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 19,
                        weight: FontWeight.w800,
                        color: numberColor,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        height: 1.05,
                      ),
                ),
                if (detail != null && detail!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    detail!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9,
                      weight: FontWeight.w500,
                      color: t.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sharp segmented horizontal filter bar.
class TerminalFilterBar extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const TerminalFilterBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              onTap: () => onSelected(i),
              child: Container(
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == selectedIndex ? t.lime : t.card,
                  border: Border.all(
                    color: i == selectedIndex ? t.lime : t.line,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  labels[i].toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: i == selectedIndex ? t.onPrimary : t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Sharp inline notice/error/success banner.
class TerminalNoticeBanner extends StatelessWidget {
  final String message;
  final bool isError;
  final String? label;

  const TerminalNoticeBanner({
    super.key,
    required this.message,
    this.isError = true,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final accent = isError ? t.error : t.lime;
    final tag = label ?? (isError ? 'ERROR' : 'OK');

    return TerminalPanel(
      color: accent.withValues(alpha: t.isLight ? 0.1 : 0.12),
      borderColor: accent,
      borderWidth: 1.5,
      stripeColor: accent,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalStatusChip(
            label: tag,
            color: accent,
            filled: true,
            fontSize: 9,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: t.mono(
                size: 11,
                weight: FontWeight.w600,
                color: t.text,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sticky bottom action bar container with crisp 2px top divider.
class TerminalBottomActionBar extends StatelessWidget {
  final Widget child;

  const TerminalBottomActionBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        14,
        12,
        14,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(top: BorderSide(color: t.line, width: 2)),
      ),
      child: child,
    );
  }
}

/// Sharp tactile terminal button with luminance-safe ink.
class TerminalActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? background;
  final Color? borderColor;
  final Color? foreground;
  final bool isLoading;
  final bool outlined;
  final bool expand;
  final double height;
  final bool uppercase;

  const TerminalActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.background,
    this.borderColor,
    this.foreground,
    this.isLoading = false,
    this.outlined = false,
    this.expand = true,
    this.height = 46,
    this.uppercase = true,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final enabled = onPressed != null && !isLoading;
    final fill = outlined
        ? Colors.transparent
        : (enabled ? (background ?? t.lime) : t.card);
    final stroke =
        borderColor ?? (outlined ? t.line : (enabled ? fill : t.line));
    final fg =
        foreground ??
        (outlined
            ? (enabled ? t.text : t.muted)
            : (enabled ? terminalInkOn(fill) : t.muted));

    final button = Material(
      color: fill,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            border: Border.all(color: stroke, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (isLoading) ...[
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                ),
                const SizedBox(width: 8),
              ] else if (icon != null) ...[
                Icon(icon, size: 17, color: fg),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  uppercase ? label.toUpperCase() : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w800,
                    color: fg,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Hardware progress meter bar (`0px` sharp track + lime fill).
class TerminalProgressBar extends StatelessWidget {
  final double value;
  final Color? color;
  final double height;

  const TerminalProgressBar({
    super.key,
    required this.value,
    this.color,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      height: height,
      width: double.infinity,
      color: t.line,
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: value.clamp(0.0, 1.0),
        child: Container(color: color ?? t.lime),
      ),
    );
  }
}
