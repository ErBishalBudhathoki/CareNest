import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart' as app_providers;
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/notification_preferences.dart';
import '../viewmodels/notification_preferences_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/services/location_publisher.dart';

/// OS-level notification permission status for the rationale banner.
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
final _notificationPermissionProvider = FutureProvider<PermissionStatus>((
  ref,
) async {
  return Permission.notification.status;
});

class _NotificationSettingsViewBody extends ConsumerWidget {
  const _NotificationSettingsViewBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferencesState = ref.watch(
      notificationPreferencesViewModelProvider,
    );
    final preferencesNotifier = ref.read(
      notificationPreferencesViewModelProvider.notifier,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Notification Settings',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: BauhausDesign.appBarOverlayStyle,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary,
        ),
      ),
      body: preferencesState.when(
        data: (preferences) => _buildSettings(context, ref, preferences),
        loading: () => const BauhausLoadingState(showMessage: true),
        error: (error, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BauhausErrorState(
                title: 'Unable to load notification settings',
                description: error.toString(),
                onRetry: () =>
                    ref.refresh(notificationPreferencesViewModelProvider),
              ),
              const SizedBox(height: BauhausDesign.space4),
              BauhausActionButton(
                text: 'Retry',
                onPressed: () =>
                    ref.refresh(notificationPreferencesViewModelProvider),
                variant: BauhausActionVariant.primary,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: preferencesState.when(
        data: (_) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              BauhausDesign.space4,
              BauhausDesign.space2,
              BauhausDesign.space4,
              BauhausDesign.space4,
            ),
            child: BauhausActionButton(
              text: preferencesNotifier.isSaving
                  ? 'SAVING...'
                  : preferencesNotifier.hasUnsavedChanges
                  ? 'SAVE / UPDATE SETTINGS'
                  : 'ALL CHANGES SAVED',
              onPressed:
                  (!preferencesNotifier.hasUnsavedChanges ||
                      preferencesNotifier.isSaving)
                  ? null
                  : () async {
                      final success = await preferencesNotifier
                          .savePreferences();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? 'Notification settings saved.'
                                : (preferencesNotifier.saveError ??
                                      'Failed to save notification settings.'),
                          ),
                          backgroundColor: success
                              ? TerminalTheme.success
                              : TerminalTheme.error,
                        ),
                      );
                    },
              variant: BauhausActionVariant.primary,
              isFullWidth: true,
            ),
          ),
        ),
        loading: () => null,
        error: (_, _) => null,
      ),
    );
  }

  Widget _buildSettings(
    BuildContext context,
    WidgetRef ref,
    NotificationPreferences preferences,
  ) {
    return ListView(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      children: [
        _buildPermissionBanner(context, ref),
        _buildSectionHeader(context, 'Notification Categories'),
        _buildCategorySettings(context, ref, preferences),
        const SizedBox(height: BauhausDesign.space6),
        _buildSectionHeader(context, 'Quiet Hours'),
        _buildQuietHoursSettings(context, ref, preferences),
        const SizedBox(height: BauhausDesign.space6),
        _buildSectionHeader(context, 'Geofence Settings'),
        _buildGeofenceSettings(context, ref, preferences),
        const SizedBox(height: BauhausDesign.space6),
        _buildSectionHeader(context, 'Smart Features'),
        _buildSmartFeatures(context, ref, preferences),
        const SizedBox(height: BauhausDesign.space6),
        _buildSectionHeader(context, 'Notification Behavior'),
        _buildBehaviorSettings(context, ref, preferences),
        const SizedBox(height: BauhausDesign.space4),
      ],
    );
  }

  /// Banner shown when the OS notification permission isn't granted,
  /// with a direct path to fix it (in-app request or system settings).
  Widget _buildPermissionBanner(BuildContext context, WidgetRef ref) {
    final status = ref.watch(_notificationPermissionProvider);
    return status.when(
      data: (permission) {
        if (permission.isGranted || permission.isLimited) {
          return const SizedBox.shrink();
        }
        final permanentlyDenied =
            permission.isPermanentlyDenied || permission.isRestricted;
        final l10n = AppLocalizations.of(context)!;
        return Padding(
          padding: const EdgeInsets.only(bottom: BauhausDesign.space4),
          child: Container(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            decoration: BoxDecoration(
              // Opaque fill: a translucent one lets the opaque zero-blur black
              // `shadowHardSm` bleed through and render the card black.
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: BauhausDesign.borderThick,
              ),
              boxShadow: const [BauhausDesign.shadowHardSm],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                    Expanded(
                      child: Text(
                        l10n.notificationsDisabledTitle,
                        style: TerminalTheme.textTheme(context).titleMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BauhausDesign.space2),
                Text(
                  l10n.notificationsDisabledMessage,
                  style: TerminalTheme.textTheme(context).bodyMedium
                      ?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
                const SizedBox(height: BauhausDesign.space3),
                BauhausActionButton(
                  text: permanentlyDenied
                      ? l10n.openSystemSettings
                      : l10n.enableAction,
                  icon: permanentlyDenied
                      ? Icons.settings_outlined
                      : Icons.notifications_active_outlined,
                  isSmall: true,
                  onPressed: () async {
                    if (permanentlyDenied) {
                      await openAppSettings();
                    } else {
                      await Permission.notification.request();
                      ref.invalidate(_notificationPermissionProvider);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
      child: Text(
        title,
        style: TerminalTheme.textTheme(context).headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildCategorySettings(
    BuildContext context,
    WidgetRef ref,
    NotificationPreferences preferences,
  ) {
    return BauhausCard(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        children: NotificationCategory.values.map((category) {
          final isEnabled = preferences.categoryEnabled[category] ?? true;
          final channels = preferences.categoryChannels[category] ?? [];

          return Container(
            margin: const EdgeInsets.only(bottom: BauhausDesign.space3),
            padding: const EdgeInsets.all(BauhausDesign.space3),
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 1.5,
              ),
              color: Theme.of(context).colorScheme.surfaceContainer,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildIconBadge(
                      icon: _getCategoryIcon(category),
                      color: isEnabled
                          ? TerminalTheme.secondary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: BauhausDesign.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _getCategoryName(category),
                            style: TerminalTheme.textTheme(context)
                                .labelLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                ),
                          ),
                          const SizedBox(height: BauhausDesign.space1),
                          Text(
                            isEnabled
                                ? AppLocalizations.of(
                                    context,
                                  )!.channelsEnabled(channels.length)
                                : 'Disabled',
                            style: TerminalTheme.textTheme(context).bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    BauhausSwitch(
                      value: isEnabled,
                      semanticLabel: _getCategoryName(category),
                      variant: BauhausSwitchVariant.secondary,
                      onChanged: (value) {
                        ref
                            .read(
                              notificationPreferencesViewModelProvider.notifier,
                            )
                            .toggleCategory(category, value);
                      },
                    ),
                  ],
                ),
                if (isEnabled) ...[
                  const SizedBox(height: BauhausDesign.space3),
                  Container(
                    width: double.infinity,
                    height: 1,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  const SizedBox(height: BauhausDesign.space3),
                  Text(
                    'Delivery Channels',
                    style: TerminalTheme.textTheme(context).labelLarge
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: BauhausDesign.space2),
                  ...NotificationChannel.values.map((channel) {
                    final isChannelEnabled = channels.contains(channel);
                    return _buildCheckboxRow(
                      context: context,
                      label: _getChannelName(context, channel),
                      value: isChannelEnabled,
                      onChanged: (value) {
                        ref
                            .read(
                              notificationPreferencesViewModelProvider.notifier,
                            )
                            .toggleChannel(category, channel, value ?? false);
                      },
                    );
                  }),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQuietHoursSettings(
    BuildContext context,
    WidgetRef ref,
    NotificationPreferences preferences,
  ) {
    final quietHours = preferences.quietHours;

    return BauhausCard(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildToggleRow(
            context: context,
            title: AppLocalizations.of(context)!.enableQuietHours,
            subtitle: 'Silence non-urgent notifications',
            value: quietHours.enabled,
            icon: Icons.bedtime_outlined,
            variant: BauhausSwitchVariant.secondary,
            onChanged: (value) {
              ref
                  .read(notificationPreferencesViewModelProvider.notifier)
                  .updateQuietHours(quietHours.copyWith(enabled: value));
            },
          ),
          if (quietHours.enabled) ...[
            const SizedBox(height: BauhausDesign.space3),
            _buildActionRow(
              context: context,
              icon: Icons.schedule,
              label: 'Start Time',
              value: quietHours.startTime,
              onTap: () => _selectTime(
                context,
                ref,
                quietHours.startTime,
                (time) => ref
                    .read(notificationPreferencesViewModelProvider.notifier)
                    .updateQuietHours(quietHours.copyWith(startTime: time)),
              ),
            ),
            const SizedBox(height: BauhausDesign.space2),
            _buildActionRow(
              context: context,
              icon: Icons.wb_sunny_outlined,
              label: 'End Time',
              value: quietHours.endTime,
              onTap: () => _selectTime(
                context,
                ref,
                quietHours.endTime,
                (time) => ref
                    .read(notificationPreferencesViewModelProvider.notifier)
                    .updateQuietHours(quietHours.copyWith(endTime: time)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGeofenceSettings(
    BuildContext context,
    WidgetRef ref,
    NotificationPreferences preferences,
  ) {
    return BauhausCard(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        children: [
          _buildToggleRow(
            context: context,
            title: 'Share Live Location',
            subtitle: 'Let your organisation see your location while on shift',
            value: preferences.locationSharingEnabled,
            icon: Icons.my_location_rounded,
            variant: BauhausSwitchVariant.primary,
            onChanged: (value) {
              ref
                  .read(notificationPreferencesViewModelProvider.notifier)
                  .updateLocationSharingEnabled(value);
              if (value) {
                final api = ref.read(app_providers.apiMethodProvider);
                WorkerLocationPublisher.instance.resume(api: api);
              }
            },
          ),
          const SizedBox(height: BauhausDesign.space3),
          _buildToggleRow(
            context: context,
            title: 'Geofence Notifications',
            subtitle: 'Get notified when workers arrive or depart',
            value: preferences.geofenceEnabled,
            icon: Icons.location_on_outlined,
            variant: BauhausSwitchVariant.primary,
            onChanged: (value) {
              ref
                  .read(notificationPreferencesViewModelProvider.notifier)
                  .updateGeofenceEnabled(value);
            },
          ),
          if (preferences.geofenceEnabled) ...[
            const SizedBox(height: BauhausDesign.space3),
            Container(
              padding: const EdgeInsets.all(BauhausDesign.space3),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: 1.5,
                ),
                color: Theme.of(context).colorScheme.surfaceContainer,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildIconBadge(
                        icon: Icons.radar_outlined,
                        color: TerminalTheme.secondary,
                      ),
                      const SizedBox(width: BauhausDesign.space3),
                      Expanded(
                        child: Text(
                          'Geofence Radius',
                          style: TerminalTheme.textTheme(context).labelLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                      ),
                      Text(
                        '${preferences.geofenceRadiusKm.toStringAsFixed(1)} km',
                        style: TerminalTheme.textTheme(context).labelLarge
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: BauhausDesign.space2),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 8,
                      activeTrackColor: Theme.of(context).colorScheme.secondary,
                      inactiveTrackColor: Theme.of(
                        context,
                      ).colorScheme.outline.withValues(alpha: 0.2),
                      thumbColor: Theme.of(context).colorScheme.secondary,
                    ),
                    child: Slider(
                      value: preferences.geofenceRadiusKm,
                      min: 0.1,
                      max: 10.0,
                      divisions: 99,
                      onChanged: (value) {
                        ref
                            .read(
                              notificationPreferencesViewModelProvider.notifier,
                            )
                            .updateGeofenceRadius(value);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSmartFeatures(
    BuildContext context,
    WidgetRef ref,
    NotificationPreferences preferences,
  ) {
    return BauhausCard(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: _buildToggleRow(
        context: context,
        title: 'Smart Timing',
        subtitle: 'Optimize notification delivery times',
        value: preferences.smartTimingEnabled,
        icon: Icons.psychology_outlined,
        variant: BauhausSwitchVariant.primary,
        onChanged: (value) {
          ref
              .read(notificationPreferencesViewModelProvider.notifier)
              .updateSmartTiming(value);
        },
      ),
    );
  }

  Widget _buildBehaviorSettings(
    BuildContext context,
    WidgetRef ref,
    NotificationPreferences preferences,
  ) {
    return BauhausCard(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        children: [
          _buildToggleRow(
            context: context,
            title: 'Sound',
            value: preferences.soundEnabled,
            icon: Icons.volume_up_outlined,
            variant: BauhausSwitchVariant.secondary,
            onChanged: (value) {
              ref
                  .read(notificationPreferencesViewModelProvider.notifier)
                  .updateSound(value);
            },
          ),
          const SizedBox(height: BauhausDesign.space2),
          _buildToggleRow(
            context: context,
            title: 'Vibration',
            value: preferences.vibrationEnabled,
            icon: Icons.vibration_outlined,
            variant: BauhausSwitchVariant.secondary,
            onChanged: (value) {
              ref
                  .read(notificationPreferencesViewModelProvider.notifier)
                  .updateVibration(value);
            },
          ),
          const SizedBox(height: BauhausDesign.space2),
          _buildToggleRow(
            context: context,
            title: 'Badge',
            subtitle: 'Show unread count on app icon',
            value: preferences.badgeEnabled,
            icon: Icons.circle_notifications_outlined,
            variant: BauhausSwitchVariant.secondary,
            onChanged: (value) {
              ref
                  .read(notificationPreferencesViewModelProvider.notifier)
                  .updateBadge(value);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildIconBadge({required IconData icon, required Color color}) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color, width: 2),
      ),
      child: Icon(icon, size: 18, color: color),
    );
  }

  Widget _buildToggleRow({
    required BuildContext context,
    required String title,
    String? subtitle,
    required bool value,
    required IconData icon,
    required BauhausSwitchVariant variant,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 1.5,
        ),
        color: Theme.of(context).colorScheme.surface,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildIconBadge(icon: icon, color: TerminalTheme.secondary),
          const SizedBox(width: BauhausDesign.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TerminalTheme.textTheme(context).labelLarge
                      ?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: BauhausDesign.space1),
                  Text(
                    subtitle,
                    style: TerminalTheme.textTheme(context).bodySmall
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: BauhausDesign.space2),
          BauhausSwitch(
            value: value,
            variant: variant,
            semanticLabel: title,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space3),
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 1.5,
          ),
          color: Theme.of(context).colorScheme.surface,
        ),
        child: Row(
          children: [
            _buildIconBadge(icon: icon, color: TerminalTheme.primary),
            const SizedBox(width: BauhausDesign.space3),
            Expanded(
              child: Text(
                label,
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              value,
              style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: BauhausDesign.space2),
            Icon(
              Icons.chevron_right,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckboxRow({
    required BuildContext context,
    required String label,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space1),
      child: Row(
        children: [
          BauhausCheckbox(value: value, onChanged: onChanged),
          const SizedBox(width: BauhausDesign.space2),
          Expanded(
            child: Text(
              label,
              style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectTime(
    BuildContext context,
    WidgetRef ref,
    String currentTime,
    Function(String) onTimeSelected,
  ) async {
    final parts = currentTime.split(':');
    final initialTime = TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (selectedTime != null) {
      final timeString =
          '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}';
      onTimeSelected(timeString);
    }
  }

  IconData _getCategoryIcon(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.shiftChanges:
        return Icons.schedule;
      case NotificationCategory.geofence:
        return Icons.location_on;
      case NotificationCategory.compliance:
        return Icons.verified_user;
      case NotificationCategory.approvals:
        return Icons.check_circle;
      case NotificationCategory.messages:
        return Icons.message;
      case NotificationCategory.payments:
        return Icons.payment;
      case NotificationCategory.system:
        return Icons.settings;
    }
  }

  String _getCategoryName(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.shiftChanges:
        return 'Shift Changes';
      case NotificationCategory.geofence:
        return 'Location Updates';
      case NotificationCategory.compliance:
        return 'Compliance Alerts';
      case NotificationCategory.approvals:
        return 'Approvals';
      case NotificationCategory.messages:
        return 'Messages';
      case NotificationCategory.payments:
        return 'Payments';
      case NotificationCategory.system:
        return 'System';
    }
  }

  String _getChannelName(BuildContext context, NotificationChannel channel) {
    switch (channel) {
      case NotificationChannel.push:
        return AppLocalizations.of(context)!.pushNotification;
      case NotificationChannel.sms:
        return 'SMS';
      case NotificationChannel.email:
        return 'Email';
    }
  }
}


/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [NotificationSettingsView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class NotificationSettingsView extends StatelessWidget {


  const NotificationSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _NotificationSettingsViewBody(),
    );
  }
}
