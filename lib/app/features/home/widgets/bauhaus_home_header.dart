import 'package:flutter/material.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:intl/intl.dart';
import 'dart:typed_data';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class BauhausHomeHeader extends StatelessWidget {
  final String userName;
  final String? organizationName;
  final Uint8List? photoData;
  final VoidCallback? onRefresh;

  const BauhausHomeHeader({
    super.key,
    required this.userName,
    this.organizationName,
    this.photoData,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final dateStr = DateFormat('EEEE, d MMMM').format(now).toUpperCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BauhausDesign.space4),
      color: colorScheme.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeArea(
            bottom: false,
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
                            dateStr,
                            style: TerminalTheme.textTheme(context)
                                .labelSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onPrimary,
                                  letterSpacing: 1.0,
                                ),
                          ),
                          const SizedBox(height: BauhausDesign.space2),
                          Text(
                            'HELLO,',
                            style: TerminalTheme.textTheme(context)
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onPrimary,
                                  height: 1.0,
                                ),
                          ),
                          Text(
                            userName.toUpperCase(),
                            style: TerminalTheme.textTheme(context)
                                .displaySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onPrimary,
                                  height: 1.0,
                                ),
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space4),
                    _buildProfileImage(context),
                  ],
                ),
                if ((organizationName != null &&
                        organizationName!.isNotEmpty) ||
                    onRefresh != null) ...[
                  const SizedBox(height: BauhausDesign.space4),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (organizationName != null &&
                            organizationName!.isNotEmpty) ...[
                          Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: BauhausDesign.space2,
                              vertical: BauhausDesign.space1,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surface,
                              border: Border.all(
                                color: colorScheme.outline,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              organizationName!.toUpperCase(),
                              style: TerminalTheme.textTheme(context)
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                    letterSpacing: 0.5,
                                  ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (onRefresh != null) _buildRefreshButton(),
                      ],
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

  Widget _buildRefreshButton() {
    return _AnimatedRefreshButton(onTap: onRefresh);
  }

  Widget _buildProfileImage(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 3),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow,
            offset: Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: photoData != null
          ? Image.memory(photoData!, fit: BoxFit.cover)
          : Center(
              child: Text(
                userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                style: TerminalTheme.textTheme(context).headlineMedium
                    ?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
              ),
            ),
    );
  }
}

class _AnimatedRefreshButton extends StatefulWidget {
  final VoidCallback? onTap;

  const _AnimatedRefreshButton({this.onTap});

  @override
  State<_AnimatedRefreshButton> createState() => _AnimatedRefreshButtonState();
}

class _AnimatedRefreshButtonState extends State<_AnimatedRefreshButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: BauhausDesign.space2),
          decoration: BoxDecoration(
            color: _isPressed
                ? colorScheme.outline.withValues(alpha: 0.1)
                : colorScheme.surface,
            border: Border.all(color: colorScheme.outline, width: 2),
          ),
          child: Icon(Icons.refresh, size: 14, color: colorScheme.onSurface),
        ),
      ),
    );
  }
}
