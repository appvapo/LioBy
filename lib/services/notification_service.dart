import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Top-level background handler for FCM. Must be a top-level function.
@pragma('vm:entry-point')
Future<void> liobyFirebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // We only display a local notification; Firebase.initializeApp is handled by native on background.
  await NotificationService.instance._ensureInitializedLocal();
  final notification = message.notification;
  final title = notification?.title ?? message.data['title'] ?? 'Lioby';
  final body = notification?.body ?? message.data['body'] ?? '';
  await NotificationService.instance.showLocalNotification(title: title, body: body, payload: 'from_bg');
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  bool _localInitialized = false;
  bool _fcmInitialized = false;

  // Default Android channel
  static const AndroidNotificationChannel _defaultAndroidChannel = AndroidNotificationChannel(
    'lioby_default',
    'Notifications Lioby',
    description: 'Notifications générales de l\'application Lioby',
    importance: Importance.high,
    playSound: true,
    showBadge: true,
  );

  Future<void> initialize() async {
    await _ensureInitializedLocal();
    await _initializeFcm();
  }

  Future<void> _ensureInitializedLocal() async {
    if (_localInitialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    final darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    final initSettings = InitializationSettings(android: androidInit, iOS: darwinInit, macOS: darwinInit);
    await _local.initialize(initSettings, onDidReceiveNotificationResponse: (resp) async {
      // Handle taps
    }, onDidReceiveBackgroundNotificationResponse: (resp) async {
      // Handle background taps
    });
    // Create Android channel
    await _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(_defaultAndroidChannel);
    _localInitialized = true;
  }

  Future<void> _initializeFcm() async {
    if (_fcmInitialized) return;
    // Request user permission gracefully
    await requestPermission();

    // iOS/macOS: show foreground notifications as system banners
    await _messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);

    // Register background handler
    FirebaseMessaging.onBackgroundMessage(liobyFirebaseMessagingBackgroundHandler);

    // Listen foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final notification = message.notification;
      final title = notification?.title ?? message.data['title'] ?? 'Lioby';
      final body = notification?.body ?? message.data['body'] ?? '';
      await showLocalNotification(title: title, body: body, payload: 'from_fg');
    });

    // Token handling
    await _maybeSaveToken();
    _messaging.onTokenRefresh.listen((token) => _saveToken(token));

    _fcmInitialized = true;
  }

  Future<NotificationSettings> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    // Ask the iOS/macOS local notifications plugin for permissions if available.
    final ios = _local.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    await ios?.requestPermissions(alert: true, badge: true, sound: true);
    return settings;
  }

  Future<void> showLocalNotification({required String title, required String body, String? payload}) async {
    await _ensureInitializedLocal();

    final androidDetails = AndroidNotificationDetails(
      _defaultAndroidChannel.id,
      _defaultAndroidChannel.name,
      channelDescription: _defaultAndroidChannel.description,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      ticker: 'ticker',
    );
    const darwinDetails = DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true);
    final platform = NotificationDetails(android: androidDetails, iOS: darwinDetails, macOS: darwinDetails);
    await _local.show(DateTime.now().millisecondsSinceEpoch % 0x7FFFFFFF, title, body, platform, payload: payload);
  }

  Future<void> cancelAll() => _local.cancelAll();

  Future<void> _maybeSaveToken() async {
    try {
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser;
      final token = await _messaging.getToken();
      if (user != null && token != null) {
        await _saveToken(token);
      }
    } catch (_) {}
  }

  Future<void> _saveToken(String token) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final ref = FirebaseFirestore.instance.collection('users').doc(uid);
      await ref.set({
        'fcmTokens': FieldValue.arrayUnion([token]),
        'notificationsEnabled': true,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }
}
