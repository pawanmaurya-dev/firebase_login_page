import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('Background message: ${message.messageId}');
}

@pragma('vm:entry-point')
void onBackgroundNotificationTap(NotificationResponse response) {
  debugPrint('Background tap: ${response.payload}');
}

class FirebaseMessagingService {
  FirebaseMessagingService._();
  static final instance = FirebaseMessagingService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifs =
  FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _androidChannel =
  AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'Used for important notifications.',
    importance: Importance.max,
    playSound: true,
  );

  Future<void> initialize() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await _requestPermission();
    await _setupLocalNotifications();
    _listenForeground();
    _listenOnMessageOpenedApp();
    await _checkInitialMessage();
    await _fetchToken();
  }

  Future<void> _requestPermission() async {
    final NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    debugPrint('Permission: ${settings.authorizationStatus}');
  }

  Future<void> _setupLocalNotifications() async {
    const AndroidInitializationSettings android =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    final InitializationSettings initSettings = InitializationSettings(
      android: android,
      iOS: ios,
    );

    await _localNotifs.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
      onDidReceiveBackgroundNotificationResponse: onBackgroundNotificationTap,
    );

    await _localNotifs
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_androidChannel);

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  void _listenForeground() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final RemoteNotification? notification = message.notification;
      if (notification == null) return;

      _localNotifs.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _androidChannel.id,
            _androidChannel.name,
            channelDescription: _androidChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode(message.data),
      );
    });
  }

  void _listenOnMessageOpenedApp() {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('Background → Foreground: ${message.data}');
      _handleNavigation(message.data);
    });
  }

  Future<void> _checkInitialMessage() async {
    final RemoteMessage? message = await _messaging.getInitialMessage();
    if (message != null) {
      debugPrint('Terminated → Open: ${message.data}');
      _handleNavigation(message.data);
    }
  }

  Future<void> _fetchToken() async {
    final String? token = await _messaging.getToken();
    debugPrint('FCM Token: $token');

    // Token refresh hone par automatically update karo
    _messaging.onTokenRefresh.listen((String newToken) async {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
          'fcmTokens': FieldValue.arrayUnion([newToken])
        }, SetOptions(merge: true));
        debugPrint('Token refreshed and saved: $newToken');
      }
    });
  }

  // Login ke baad call karo
  Future<void> saveToken() async {
    final String? token = await _messaging.getToken();
    final user = FirebaseAuth.instance.currentUser;

    if (user != null && token != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'fcmTokens': FieldValue.arrayUnion([token]),
        'email': user.email,                        // ✅ email
        'name': user.displayName ?? 'No Name',      // ✅ naam
        'lastLogin': FieldValue.serverTimestamp(),   // ✅ last login
      }, SetOptions(merge: true));

      debugPrint('Token saved: $token');
    }
  }

  // Logout ke baad call karo
  Future<void> deleteToken(String uid) async {
    final String? token = await _messaging.getToken();
    if (token != null) {
      // Sirf is device ka token hata do
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({
        'fcmTokens': FieldValue.arrayRemove([token])
      });
      // FCM se bhi delete karo
      await _messaging.deleteToken();
      debugPrint('Token deleted for user: $uid');
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    if (response.payload != null) {
      final Map<String, dynamic> data = jsonDecode(response.payload!);
      _handleNavigation(data);
    }
  }

  void _handleNavigation(Map<String, dynamic> data) {
    final String? screen = data['screen'];
    switch (screen) {
      case 'home':
        break;
      case 'otp':
        break;
      default:
        debugPrint('Unknown screen: $screen');
    }
  }
}