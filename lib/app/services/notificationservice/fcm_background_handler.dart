import 'dart:convert';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:carenest/app/features/notifications/models/notification_model.dart';
import 'package:carenest/app/services/notificationservice/local_notification_service.dart';
import 'package:carenest/firebase_options.dart';

/// FCM handler for messages delivered while the app is terminated or in the
/// background.
///
/// The handler runs in its own isolate, so it cannot read app state. It
/// persists the notification for replay on next launch and also posts a local
/// notification so the OS tray shows it consistently across Android versions.
///
/// This used to live inside `FirebaseMessagingService`, a class that was never
/// instantiated and requested `criticalAlert: true` — an entitlement the app
/// does not hold. Only the entry-point handler survived that cleanup.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  try {
    if (kIsWeb) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } else {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Firebase may already be initialised by the host isolate.
  }

  // Do not log the full payload: it can carry client names, addresses and
  // signed file URLs.
  debugPrint(
    'DEBUG_FCM: background message id=${message.messageId} '
    'type=${message.data['type'] ?? message.data['channelId']}',
  );

  final String? title =
      message.notification?.title ?? message.data['title']?.toString();
  final String? body =
      message.notification?.body ?? message.data['body']?.toString();

  if (title == null && body == null) {
    return;
  }

  final String resolvedTitle = title ?? 'New Notification';
  final String resolvedBody = body ?? '';
  final String channelId =
      message.data['channelId']?.toString() ?? 'timer_alerts';
  final String type =
      message.data['type']?.toString() ??
      message.data['channelId']?.toString() ??
      'general';

  final Map<String, dynamic> payloadData = {
    ...message.data,
    'title': resolvedTitle,
    'body': resolvedBody,
    'channelId': channelId,
    'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
    'type': type,
    'isForeground': 'false',
  };

  await storeBackgroundNotification(
    message.messageId ?? message.hashCode.toString(),
    resolvedTitle,
    resolvedBody,
    type,
    payloadData,
  );

  final localNotificationService = LocalNotificationService();
  await localNotificationService.initialize(requestPermissions: false);

  final notification = NotificationModel(
    id: message.messageId ?? message.hashCode.toString(),
    title: resolvedTitle,
    body: resolvedBody,
    timestamp: DateTime.now(),
    type: type,
    data: payloadData,
  );

  // Always display a local notification.
  // On Android, FCM background messages with a `notification` payload are
  // shown by the system tray automatically — but local notifications ensure
  // they appear on ALL Android versions with correct channel/sound settings.
  // The duplicate is prevented by using the same notification ID.
  await localNotificationService.createAndDisplayNotification(
    notification,
    payloadData,
  );
}

/// Persists a background-delivered notification so the in-app list can replay
/// it on next launch. Keeps the newest 50 entries.
Future<void> storeBackgroundNotification(
  String id,
  String? title,
  String? body,
  String type,
  Map<String, dynamic> data,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    // Force a reload to get the most recent list from disk before adding.
    await prefs.reload();

    final existingNotifications =
        prefs.getStringList('surface_notifications') ?? [];

    final notificationModel = NotificationModel(
      id: id,
      title: title ?? 'New Notification',
      body: body ?? '',
      timestamp: DateTime.now(),
      isRead: false, // Always unread when new
      type: type,
      data: data,
    );

    existingNotifications.add(json.encode(notificationModel.toJson()));

    if (existingNotifications.length > 50) {
      existingNotifications.removeRange(
        0,
        existingNotifications.length - 50,
      );
    }

    await prefs.setStringList('surface_notifications', existingNotifications);

    debugPrint('DEBUG_FCM: background notification stored: $id');
  } catch (e) {
    debugPrint('DEBUG_FCM: error storing background notification: $e');
  }
}
