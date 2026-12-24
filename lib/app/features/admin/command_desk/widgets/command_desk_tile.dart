import 'package:carenest/app/features/admin/command_desk/command_desk_icons.dart';
import 'package:carenest/app/features/admin/command_desk/command_desk_registry.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

enum CommandDeskTileVariant {
  /// Launcher grid: colour card with title, subtitle, badge and a large 3D
  /// icon.
  grid,

  /// Home quick actions: the same card in a compact horizontal layout.
  compact,
}

/// The single card primitive shared by the Command Desk launcher and the
/// home Quick Actions.
///
/// Each card is filled with its domain's Bauhaus role colour (DESIGN.md
/// palette) with a 2px ink border and hard offset shadow. Text and badges use
/// the contrast-picked ink or paper from `readableOnColor`, so the fixed
/// colour plane reads identically in light and dark themes.
class CommandDeskTile extends StatefulWidget {
  final CommandDeskItem item;
  final bool locked;
  final bool emailBlocked;
  final VoidCallback onTap;
  final CommandDeskTileVariant variant;

  const CommandDeskTile({
    super.key,
    required this.item,
    required this.locked,
    required this.emailBlocked,
    required this.onTap,
    this.variant = CommandDeskTileVariant.grid,
  });

  @override
  State<CommandDeskTile> createState() => _CommandDeskTileState();
}

class _CommandDeskTileState extends State<CommandDeskTile> {
  static const Offset _pressOffset = Offset(2, 2);
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final pressed = _pressed && !reducedMotion;
    final isGrid = widget.variant == CommandDeskTileVariant.grid;
    // Bauhaus role colour card with contrast-picked ink or paper text.
    final background = widget.item.domain.color;
    final foreground = BauhausDesign.readableOnColor(background);
    final muted = foreground.withValues(alpha: 0.78);
    // Black outline per the design system; the ink card (and any near-black
    // fill) needs a light outline to separate from dark-theme surfaces.
    final border = background.computeLuminance() < 0.05
        ? foreground
        : TerminalTheme.textDark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        onHighlightChanged: _setPressed,
        splashFactory: NoSplash.splashFactory,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(
            pressed ? _pressOffset.dx : 0,
            pressed ? _pressOffset.dy : 0,
            0,
          ),
          decoration: BoxDecoration(
            color: background,
            border: Border.all(color: border, width: 2),
            boxShadow: pressed ? const [] : const [BauhausDesign.shadowHardSm],
          ),
          padding: EdgeInsets.all(isGrid ? 10 : 8),
          child: isGrid
              ? _buildGridCard(foreground, muted, background, border)
              : _buildCompactCard(foreground, muted, background, border),
        ),
      ),
    );
  }

  Widget _buildGridCard(
    Color foreground,
    Color muted,
    Color background,
    Color border,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                widget.item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  color: foreground,
                ),
              ),
            ),
            if (widget.locked || widget.emailBlocked) ...[
              const SizedBox(width: 4),
              _buildBadge(foreground, background),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          widget.item.subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            height: 1.2,
            color: muted,
          ),
        ),
        const Spacer(),
        Center(child: _buildIcon(56, foreground)),
      ],
    );
  }

  Widget _buildCompactCard(
    Color foreground,
    Color muted,
    Color background,
    Color border,
  ) {
    return Row(
      children: [
        _buildIcon(44, foreground),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  color: foreground,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.item.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
        if (widget.locked || widget.emailBlocked) ...[
          const SizedBox(width: 4),
          _buildBadge(foreground, background),
        ],
      ],
    );
  }

  Widget _buildIcon(double size, Color foreground) {
    final asset = commandDesk3dIconFor(widget.item.id);
    if (asset == null) {
      return Icon(widget.item.icon, size: size * 0.6, color: foreground);
    }
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) =>
          Icon(widget.item.icon, size: size * 0.6, color: foreground),
    );
  }

  /// Inverted tag: ink on paper cards, paper on ink cards — always legible
  /// against the card's role colour.
  Widget _buildBadge(Color foreground, Color background) {
    final isLocked = widget.locked;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: foreground,
        border: Border.all(color: foreground, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLocked) ...[
            Icon(Icons.lock_outline, size: 10, color: background),
            const SizedBox(width: 3),
          ],
          Text(
            isLocked ? 'NDIA' : 'SETUP',
            style: GoogleFonts.inter(
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: background,
            ),
          ),
        ],
      ),
    );
  }
}
