import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:logger/logger.dart';
import 'firebase_service.dart';

/// WHY kIsWeb GUARDS EVERYWHERE IN THIS FILE
/// -------------------------------------------
/// FirebaseMessaging on Flutter Web requires a registered
/// `firebase-messaging-sw.js` service worker plus a VAPID key — neither is
/// set up for this project yet, so every call that touches it
/// (requestPermission, getToken, onTokenRefresh, subscribe/unsubscribeToTopic)
/// throws `firebase_messaging/failed-service-worker-registration` and blocks
/// the app from ever reaching Login/Home when running on web.
///
/// Every messaging call in this class is wrapped in `if (!kIsWeb)` so the
/// app works identically on Android/iOS while being a safe no-op on web.
/// Firebase Auth and Firestore are untouched — this file only ever touched
/// FirebaseMessaging and local notifications.
///
/// TO RE-ENABLE ON WEB LATER: generate a VAPID key in Firebase Console >
/// Project Settings > Cloud Messaging > Web Push certificates, add
/// `web/firebase-messaging-sw.js`, pass the VAPID key to `getToken(vapidKey: ...)`,
/// then remove the `kIsWeb` guards below.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final Logger _logger = Logger();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    if (kIsWeb) {
      _logger.i('NotificationService: skipping FCM setup on web (no service worker/VAPID key configured yet)');
      _isInitialized = true;
      return;
    }

    try {
      // Request permission for iOS
      await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // Initialize local notifications (for foreground notifications)
      const initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initializationSettingsIOS = DarwinInitializationSettings();
      const initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );

      await _localNotifications.initialize(initializationSettings);

      // Configure foreground message handling
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Configure background message handling
      FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);

      // Get FCM token and persist it so Cloud Functions (escalation,
      // OD notifications, etc. — see functions/src/notify.js) can reach
      // this device. Silently skipped if nobody's logged in yet; callers
      // should also invoke this after login (see auth flow).
      final token = await _firebaseMessaging.getToken();
      _logger.i('FCM Token: $token');
      if (token != null) {
        await _persistTokenForCurrentUser(token);
      }

      // Keep Firestore in sync if FCM rotates the token later.
      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        onTokenRefresh(newToken);
        _persistTokenForCurrentUser(newToken);
      });

      _isInitialized = true;
      _logger.i('Notification service initialized successfully');
    } catch (e) {
      _logger.e('Failed to initialize notification service: $e');
      rethrow;
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    _logger.i('Received foreground message: ${message.notification?.title}');
    
    // Show local notification for foreground messages
    final notification = message.notification;
    if (notification != null) {
      await _showLocalNotification(
        title: notification.title ?? 'New Notification',
        body: notification.body ?? '',
        payload: message.data.toString(),
      );
    }
  }

  Future<void> _handleBackgroundMessage(RemoteMessage message) async {
    _logger.i('Received background message: ${message.notification?.title}');
    // Navigate to appropriate screen based on message data
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'attendance_app_channel',
      'Attendance App Notifications',
      channelDescription: 'Notifications for attendance updates',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  // Subscribe to a topic (e.g., a zone or subject)
  Future<void> subscribeToTopic(String topic) async {
    if (kIsWeb) return; // see class doc — no FCM on web yet
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      _logger.i('Subscribed to topic: $topic');
    } catch (e) {
      _logger.e('Failed to subscribe to topic $topic: $e');
    }
  }

  // Unsubscribe from a topic
  Future<void> unsubscribeFromTopic(String topic) async {
    if (kIsWeb) return; // see class doc — no FCM on web yet
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      _logger.i('Unsubscribed from topic: $topic');
    } catch (e) {
      _logger.e('Failed to unsubscribe from topic $topic: $e');
    }
  }

  // Get current FCM token
  Future<String?> getToken() async {
    if (kIsWeb) return null; // see class doc — no FCM on web yet
    return await _firebaseMessaging.getToken();
  }

  // Refresh FCM token (called when token is refreshed)
  void onTokenRefresh(String token) {
    _logger.i('FCM Token refreshed: $token');
  }

  /// Writes the current FCM token onto users/{uid}.fcmToken. Safe to call
  /// repeatedly (e.g. right after login, or from initialize()/onTokenRefresh)
  /// — it's a no-op if nobody is signed in yet.
  Future<void> _persistTokenForCurrentUser(String token) async {
    final uid = auth.FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseService().saveFcmToken(uid, token);
    } catch (e) {
      _logger.e('Failed to persist FCM token: $e');
    }
  }

  /// Call this right after a successful login, in case initialize() ran
  /// before the user was authenticated (e.g. app cold-start).
  Future<void> syncTokenAfterLogin() async {
    final token = await getToken();
    if (token != null) {
      await _persistTokenForCurrentUser(token);
    }
  }

  bool get isInitialized => _isInitialized;

  Future<void> dispose() async {
    await _localNotifications.cancelAll();
    _isInitialized = false;
  }
}
