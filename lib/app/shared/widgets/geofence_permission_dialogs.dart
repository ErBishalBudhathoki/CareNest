import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Explains foreground location access and returns the user's choice.
class GeofencePermissionExplanationDialog extends StatelessWidget {
  const GeofencePermissionExplanationDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      titleTextStyle: theme.textTheme.titleMedium,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.location_on,
            color: BauhausDesign.primaryBlue,
            size: 28,
          ),
          const SizedBox(height: 8),
          Text(l10n.locationAccessNeeded),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.locationUsageIntro,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _PermissionBullet(
            icon: Icons.notifications_active,
            text: l10n.locationArrivalReminders,
          ),
          const SizedBox(height: 8),
          _PermissionBullet(
            icon: Icons.timer,
            text: l10n.locationAccurateTimesheets,
          ),
          const SizedBox(height: 8),
          _PermissionBullet(
            icon: Icons.map,
            text: l10n.locationAppointmentNavigation,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.locationPrivacyNotice,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.notNow),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.enableLocation),
        ),
      ],
    );
  }
}

/// Explains background location access and returns the user's choice.
class GeofenceBackgroundPermissionDialog extends StatelessWidget {
  const GeofenceBackgroundPermissionDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      titleTextStyle: theme.textTheme.titleMedium,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.location_searching,
            color: BauhausDesign.primary,
            size: 28,
          ),
          const SizedBox(height: 8),
          Text(l10n.backgroundLocation),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.backgroundLocationExplanation,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.backgroundLocationUsageIntro,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          _PermissionBullet(
            icon: Icons.circle_notifications,
            text: l10n.backgroundLocationScheduledClients,
          ),
          const SizedBox(height: 6),
          _PermissionBullet(
            icon: Icons.battery_saver,
            text: l10n.backgroundLocationBatteryUsage,
          ),
          const SizedBox(height: 6),
          _PermissionBullet(
            icon: Icons.toggle_off,
            text: l10n.backgroundLocationDisableHint,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.backgroundLocationAllowAlwaysHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: BauhausDesign.primaryBlue,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.skipLimitedFeatures),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.continueAction),
        ),
      ],
    );
  }
}

class _PermissionBullet extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PermissionBullet({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: BauhausDesign.primaryBlue),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
