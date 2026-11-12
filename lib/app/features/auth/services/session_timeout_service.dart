import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Enforces max session age and provides a single logout+cleanup path.
class SessionTimeoutService {
  SessionTimeoutService({
    SharedPreferencesUtils? sharedPrefs,
    FirebaseAuth? firebaseAuth,
  }) : _sharedPrefs = sharedPrefs ?? SharedPreferencesUtils(),
       _firebaseAuth = firebaseAuth;

  // Security requirement: users must re-authenticate after this duration.
  static const Duration maxSessionAge = Duration(hours: 10);
  static const String _kSessionStartedAtMsKey = 'sessionStartedAtMs';

  final SharedPreferencesUtils _sharedPrefs;
  final FirebaseAuth? _firebaseAuth;

  /// Resolved on demand rather than in the constructor.
  ///
  /// Building this service must not require Firebase to be initialised: the
  /// splash screen constructs it from a field initializer, so eagerly touching
  /// `FirebaseAuth.instance` here made the splash screen itself unconstructible
  /// whenever Firebase was not ready (and untestable in isolation).
  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;

  Future<void> markSessionStarted({DateTime? startedAt}) async {
    await _sharedPrefs.init();
    final startMs = (startedAt ?? DateTime.now()).millisecondsSinceEpoch;
    await _sharedPrefs.setInt(_kSessionStartedAtMsKey, startMs);
  }

  Future<void> clearSessionMetadata() async {
    await _sharedPrefs.init();
    await _sharedPrefs.remove(_kSessionStartedAtMsKey);
  }

  Future<DateTime?> getSessionStartedAt() async {
    await _sharedPrefs.init();

    final storedMs = _sharedPrefs.getInt(_kSessionStartedAtMsKey);
    if (storedMs != null && storedMs > 0) {
      return DateTime.fromMillisecondsSinceEpoch(storedMs);
    }

    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;

    try {
      final tokenResult = await firebaseUser.getIdTokenResult(false);
      final authTime = tokenResult.authTime;
      if (authTime != null) {
        await markSessionStarted(startedAt: authTime);
        return authTime;
      }
    } catch (e) {
      debugPrint(
        'SessionTimeoutService: failed to resolve authTime from token: $e',
      );
    }

    final lastSignInTime = firebaseUser.metadata.lastSignInTime;
    if (lastSignInTime != null) {
      await markSessionStarted(startedAt: lastSignInTime);
    }
    return lastSignInTime;
  }

  Future<bool> isSessionExpired({Duration? timeout}) async {
    final startedAt = await getSessionStartedAt();
    if (startedAt == null) return true;

    final effectiveTimeout = timeout ?? maxSessionAge;
    final elapsed = DateTime.now().difference(startedAt);
    return elapsed >= effectiveTimeout;
  }

  Future<bool> isSessionValid({Duration? timeout}) async {
    await _sharedPrefs.init();
    final cachedEmail = await _sharedPrefs.getUserEmailFromSharedPreferences();
    final firebaseUser = _auth.currentUser;

    if (firebaseUser == null) {
      // Firebase can drop its in-memory user before the cached session is
      // cleared. If the app has a local identity and the session age is still
      // valid, allow an offline start; the first API call will re-auth.
      if (cachedEmail != null && cachedEmail.isNotEmpty) {
        final expired = await isSessionExpired(timeout: timeout);
        if (!expired) {
          debugPrint(
            'SessionTimeoutService: no Firebase user; accepting cached session for $cachedEmail',
          );
          return true;
        }
      }
      debugPrint('SessionTimeoutService: no Firebase user, session invalid');
      return false;
    }

    final expired = await isSessionExpired(timeout: timeout);
    if (expired) {
      debugPrint(
        'SessionTimeoutService: session expired for user ${firebaseUser.email}',
      );
      return false;
    }

    try {
      final idToken = await firebaseUser.getIdToken(true);
      if (idToken == null || idToken.isEmpty) {
        debugPrint('SessionTimeoutService: Firebase ID token missing');
        return false;
      }
      return true;
    } catch (e) {
      // A network outage must not sign a worker out of an otherwise valid
      // session: they need the cached dashboard and the offline worked-time
      // queue. Only bypass token refresh when the device is actually offline
      // and the cached identity matches the Firebase user.
      final offline = await _isOffline();
      final cachedMatches =
          cachedEmail != null &&
          cachedEmail.isNotEmpty &&
          cachedEmail.toLowerCase() == (firebaseUser.email ?? '').toLowerCase();
      if (offline && cachedMatches) {
        debugPrint(
          'SessionTimeoutService: offline; accepting cached session for ${firebaseUser.email}',
        );
        return true;
      }
      debugPrint('SessionTimeoutService: token validation failed: $e');
      return false;
    }
  }

  Future<bool> _isOffline() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return !results.any((result) => result != ConnectivityResult.none);
    } catch (_) {
      // If connectivity cannot be determined, fail closed (normal validation).
      return false;
    }
  }

  Future<void> logoutAndClearSession({String? reason}) async {
    await _sharedPrefs.init();
    await clearSessionMetadata();
    await _sharedPrefs.clearAllUserData();

    // Drop the device push token so the expired session stops receiving this
    // account's notifications, then sign out of Firebase.
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('SessionTimeoutService: FCM token deletion failed: $e');
    }

    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('SessionTimeoutService: Firebase sign out failed: $e');
    }

    if (reason != null && reason.isNotEmpty) {
      debugPrint('SessionTimeoutService: session cleared ($reason)');
    }
  }
}
