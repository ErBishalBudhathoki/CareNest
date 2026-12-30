import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/services/location_publisher.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/notification_preferences.dart';
import '../viewmodels/notification_preferences_viewmodel.dart';

/// OS-level notification permission status for the rationale banner.
final _notificationPermissionProvider = FutureProvider<PermissionStatus>((
  ref,
) async {
  return Permission.notification.status;
});

class _NotificationSettingsViewBody extends ConsumerWidget {
  const _NotificationSettingsViewBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final preferencesState = ref.watch(
      notificationPreferencesViewModelProvider,
    );
    final preferencesNotifier = ref.read(
      notificationPreferencesViewModelProvider.notifier,
    );

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Notification Settings',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'NDIS // SYS',
                  style: t.mono(
                    size: 9.5,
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
      body: preferencesState.when(
        data: (preferences) => _buildSettings(context, ref, t, preferences),
        loading: () => Center(
          child: TerminalPanel(
            stripeColor: t.lime,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: t.lime,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'LOADING SETTINGS...',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: t.text,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
        ),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TerminalNoticeBanner(
                  label: 'ERROR',
                  message:
                      'Unable to load notification settings: ${error.toString()}',
                  isError: true,
                ),
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: 'Retry',
                  icon: Icons.refresh,
                  uppercase: false,
                  onPressed: () =>
                      ref.refresh(notificationPreferencesViewModelProvider),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: preferencesState.when(
        data: (_) => TerminalBottomActionBar(
          child: TerminalActionButton(
            label: preferencesNotifier.isSaving
                ? 'SAVING...'
                : preferencesNotifier.hasUnsavedChanges
                ? 'SAVE / UPDATE SETTINGS'
                : 'ALL CHANGES SAVED',
            icon: preferencesNotifier.isSaving ? null : Icons.check,
            isLoading: preferencesNotifier.isSaving,
            onPressed:
                (!preferencesNotifier.hasUnsavedChanges ||
                    preferencesNotifier.isSaving)
                ? null
                : () async {
                    final success = await preferencesNotifier.savePreferences();
                    if (!context.mounted) return;
                    final accent = success ? t.lime : t.error;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: t.card,
                        elevation: 0,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                          side: BorderSide(color: accent, width: 1.5),
                        ),
                        content: Row(
                          children: [
                            Container(width: 6, height: 6, color: accent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                success
                                    ? 'Notification settings saved.'
                                    : (preferencesNotifier.saveError ??
                                          'Failed to save notification settings.'),
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: t.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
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
    TerminalThemeContext t,
    NotificationPreferences preferences,
  ) {
    final activeChannels = <NotificationChannel>{};
    for (final category in NotificationCategory.values) {
      if (preferences.categoryEnabled[category] ?? true) {
        activeChannels.addAll(preferences.categoryChannels[category] ?? []);
      }
    }
    final activeCategories = NotificationCategory.values
        .where((c) => preferences.categoryEnabled[c] ?? true)
        .length;
    final totalCategories = NotificationCategory.values.length;
    final channelSummary = activeChannels.isEmpty
        ? 'NONE'
        : activeChannels.map((c) => c.name.toUpperCase()).join(' + ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        _buildStatusStrip(
          t,
          channelSummary: channelSummary,
          activeCount: activeCategories,
          totalCount: totalCategories,
        ),
        const SizedBox(height: 14),
        _buildPermissionBanner(context, ref, t),
        _buildCategoryGroup(context, ref, t, preferences),
        const SizedBox(height: 16),
        _buildQuietHoursGroup(context, ref, t, preferences),
        const SizedBox(height: 16),
        _buildGeofenceGroup(context, ref, t, preferences),
        const SizedBox(height: 16),
        _buildSmartFeaturesGroup(context, ref, t, preferences),
        const SizedBox(height: 16),
        _buildBehaviorGroup(context, ref, t, preferences),
      ],
    );
  }

  Widget _buildStatusStrip(
    TerminalThemeContext t, {
    required String channelSummary,
    required int activeCount,
    required int totalCount,
  }) {
    final active = activeCount.toString().padLeft(2, '0');
    final total = totalCount.toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: t.lime.withValues(alpha: t.isLight ? 0.14 : 0.16),
        border: Border.all(color: t.lime, width: 1.5),
      ),
      child: Row(
        children: [
          Container(width: 7, height: 7, color: t.lime),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'CHANNEL: $channelSummary',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w800,
                color: t.isLight ? t.text : t.lime,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$active/$total ACTIVE',
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: t.isLight ? t.text : t.lime,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }

  /// Banner shown when the OS notification permission isn't granted,
  /// with a direct path to fix it (in-app request or system settings).
  Widget _buildPermissionBanner(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
  ) {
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
          padding: const EdgeInsets.only(bottom: 14),
          child: TerminalPanel(
            color: t.orange.withValues(alpha: t.isLight ? 0.1 : 0.12),
            borderColor: t.orange,
            borderWidth: 1.5,
            stripeColor: t.orange,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      size: 18,
                      color: t.orange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.notificationsDisabledTitle.toUpperCase(),
                        style: t.display(
                          size: 13.5,
                          weight: FontWeight.w800,
                          color: t.text,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.notificationsDisabledMessage,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                TerminalActionButton(
                  label: permanentlyDenied
                      ? l10n.openSystemSettings
                      : l10n.enableAction,
                  icon: permanentlyDenied
                      ? Icons.settings_outlined
                      : Icons.notifications_active_outlined,
                  background: t.orange,
                  expand: false,
                  height: 36,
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

  Widget _buildGroupContainer(
    TerminalThemeContext t, {
    required String header,
    required String badgeLabel,
    required Color badgeColor,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: t.panel,
              border: Border(bottom: BorderSide(color: t.line, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    header.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 12.5,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TerminalStatusChip(
                  label: badgeLabel,
                  color: badgeColor,
                  fontSize: 9,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(color: t.line, height: 1, thickness: 1),
            children[i],
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryGroup(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    NotificationPreferences preferences,
  ) {
    final l10n = AppLocalizations.of(context)!;
    return _buildGroupContainer(
      t,
      header: '01 // Notification Categories',
      badgeLabel: 'LIVE',
      badgeColor: t.lime,
      children: NotificationCategory.values.map((category) {
        final isEnabled = preferences.categoryEnabled[category] ?? true;
        final channels = preferences.categoryChannels[category] ?? [];
        final accent = _getCategoryAccent(t, category);

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildIconBadge(
                    icon: _getCategoryIcon(category),
                    color: isEnabled ? accent : t.muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getCategoryName(category),
                          style: t.display(
                            size: 13.5,
                            weight: FontWeight.w700,
                            color: t.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isEnabled
                              ? l10n
                                    .channelsEnabled(channels.length)
                                    .toUpperCase()
                              : 'DISABLED',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: isEnabled ? accent : t.muted,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  BauhausSwitch(
                    value: isEnabled,
                    semanticLabel: _getCategoryName(category),
                    variant: BauhausSwitchVariant.primary,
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
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: NotificationChannel.values.map((channel) {
                    final selected = channels.contains(channel);
                    return InkWell(
                      onTap: () {
                        ref
                            .read(
                              notificationPreferencesViewModelProvider.notifier,
                            )
                            .toggleChannel(category, channel, !selected);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? accent.withValues(alpha: t.isLight ? 0.16 : 0.2)
                              : t.panel,
                          border: Border.all(
                            color: selected ? accent : t.line,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              color: selected ? accent : t.line,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _getChannelName(context, channel).toUpperCase(),
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: selected ? t.text : t.muted,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildQuietHoursGroup(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    NotificationPreferences preferences,
  ) {
    final quietHours = preferences.quietHours;
    return _buildGroupContainer(
      t,
      header: '02 // Quiet Hours',
      badgeLabel: '${quietHours.startTime}-${quietHours.endTime}',
      badgeColor: t.muted,
      children: [
        _buildToggleRow(
          t: t,
          title: AppLocalizations.of(context)!.enableQuietHours,
          subtitle: 'Silence non-urgent notifications',
          subtitleColor: t.muted,
          value: quietHours.enabled,
          icon: Icons.bedtime_outlined,
          iconColor: t.cobalt,
          variant: BauhausSwitchVariant.secondary,
          onChanged: (value) {
            ref
                .read(notificationPreferencesViewModelProvider.notifier)
                .updateQuietHours(quietHours.copyWith(enabled: value));
          },
        ),
        if (quietHours.enabled) ...[
          _buildActionRow(
            t: t,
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
          _buildActionRow(
            t: t,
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
    );
  }

  Widget _buildGeofenceGroup(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    NotificationPreferences preferences,
  ) {
    return _buildGroupContainer(
      t,
      header: '03 // Geofence Settings',
      badgeLabel: 'GPS',
      badgeColor: t.cobalt,
      children: [
        _buildToggleRow(
          t: t,
          title: 'Share Live Location',
          subtitle: 'Let your organisation see your location while on shift',
          subtitleColor: t.muted,
          value: preferences.locationSharingEnabled,
          icon: Icons.my_location_rounded,
          iconColor: t.lime,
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
        _buildToggleRow(
          t: t,
          title: 'Geofence Notifications',
          subtitle: 'Get notified when workers arrive or depart',
          subtitleColor: t.orange,
          value: preferences.geofenceEnabled,
          icon: Icons.location_on_outlined,
          iconColor: t.lime,
          variant: BauhausSwitchVariant.primary,
          onChanged: (value) {
            ref
                .read(notificationPreferencesViewModelProvider.notifier)
                .updateGeofenceEnabled(value);
          },
        ),
        if (preferences.geofenceEnabled)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildIconBadge(
                      icon: Icons.radar_outlined,
                      color: t.cobalt,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Geofence Radius',
                        style: t.display(
                          size: 13.5,
                          weight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                    ),
                    TerminalStatusChip(
                      label:
                          '${preferences.geofenceRadiusKm.toStringAsFixed(1)} KM',
                      color: t.cobalt,
                      fontSize: 10,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 6,
                    activeTrackColor: t.cobalt,
                    inactiveTrackColor: t.line,
                    thumbColor: t.lime,
                    thumbShape: _SquareSliderThumbShape(borderColor: t.line),
                    overlayShape: SliderComponentShape.noOverlay,
                    trackShape: const RectangularSliderTrackShape(),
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
    );
  }

  Widget _buildSmartFeaturesGroup(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    NotificationPreferences preferences,
  ) {
    return _buildGroupContainer(
      t,
      header: '04 // Smart Features',
      badgeLabel: 'AUTO',
      badgeColor: t.orange,
      children: [
        _buildToggleRow(
          t: t,
          title: 'Smart Timing',
          subtitle: 'Optimize notification delivery times',
          subtitleColor: t.muted,
          value: preferences.smartTimingEnabled,
          icon: Icons.psychology_outlined,
          iconColor: t.orange,
          variant: BauhausSwitchVariant.primary,
          onChanged: (value) {
            ref
                .read(notificationPreferencesViewModelProvider.notifier)
                .updateSmartTiming(value);
          },
        ),
      ],
    );
  }

  Widget _buildBehaviorGroup(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    NotificationPreferences preferences,
  ) {
    return _buildGroupContainer(
      t,
      header: '05 // Notification Behavior',
      badgeLabel: 'AUDIT',
      badgeColor: t.orange,
      children: [
        _buildToggleRow(
          t: t,
          title: 'Sound',
          value: preferences.soundEnabled,
          icon: Icons.volume_up_outlined,
          iconColor: t.cobalt,
          variant: BauhausSwitchVariant.secondary,
          onChanged: (value) {
            ref
                .read(notificationPreferencesViewModelProvider.notifier)
                .updateSound(value);
          },
        ),
        _buildToggleRow(
          t: t,
          title: 'Vibration',
          value: preferences.vibrationEnabled,
          icon: Icons.vibration_outlined,
          iconColor: t.cobalt,
          variant: BauhausSwitchVariant.secondary,
          onChanged: (value) {
            ref
                .read(notificationPreferencesViewModelProvider.notifier)
                .updateVibration(value);
          },
        ),
        _buildToggleRow(
          t: t,
          title: 'Badge',
          subtitle: 'Show unread count on app icon',
          subtitleColor: t.muted,
          value: preferences.badgeEnabled,
          icon: Icons.mark_unread_chat_alt_outlined,
          iconColor: t.cobalt,
          variant: BauhausSwitchVariant.secondary,
          onChanged: (value) {
            ref
                .read(notificationPreferencesViewModelProvider.notifier)
                .updateBadge(value);
          },
        ),
      ],
    );
  }

  Widget _buildIconBadge({required IconData icon, required Color color}) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }

  Widget _buildToggleRow({
    required TerminalThemeContext t,
    required String title,
    String? subtitle,
    Color? subtitleColor,
    required bool value,
    required IconData icon,
    required Color iconColor,
    required BauhausSwitchVariant variant,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildIconBadge(icon: icon, color: value ? iconColor : t.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle.toUpperCase(),
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w600,
                      color: subtitleColor ?? t.muted,
                      letterSpacing: 0.4,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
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
    required TerminalThemeContext t,
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            _buildIconBadge(icon: icon, color: t.lime),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: t.display(
                  size: 13.5,
                  weight: FontWeight.w700,
                  color: t.text,
                ),
              ),
            ),
            TerminalStatusChip(label: value, color: t.lime, fontSize: 10.5),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, color: t.muted, size: 18),
          ],
        ),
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

  Color _getCategoryAccent(
    TerminalThemeContext t,
    NotificationCategory category,
  ) {
    switch (category) {
      case NotificationCategory.shiftChanges:
      case NotificationCategory.approvals:
        return t.lime;
      case NotificationCategory.geofence:
      case NotificationCategory.messages:
      case NotificationCategory.payments:
        return t.cobalt;
      case NotificationCategory.compliance:
      case NotificationCategory.system:
        return t.orange;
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

class _SquareSliderThumbShape extends SliderComponentShape {
  const _SquareSliderThumbShape({required this.borderColor});

  final Color borderColor;
  static const double _size = 14;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size(_size, _size);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final rect = Rect.fromCenter(center: center, width: _size, height: _size);
    final fill = Paint()
      ..color = sliderTheme.thumbColor ?? borderColor
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = borderColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawRect(rect, fill);
    canvas.drawRect(rect, stroke);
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
      child: const _NotificationSettingsViewBody(),
    );
  }
}
