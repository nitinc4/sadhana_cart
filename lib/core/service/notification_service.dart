import 'dart:developer';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:sadhana_cart/core/common model/admin/admin_model.dart';
import 'package:sadhana_cart/core/common model/notification/notification_model.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/features/notification/view model/notification_notifier.dart';

class NotificationService {
  NotificationService({required this.container}) {
    // keep a global instance for convenience so widgets can call the static API
    _instance = this;
  }

  final ProviderContainer container;

  // Keep a nullable global instance that will be set in main when the service is created
  static NotificationService? _instance;

  // ------------------ STATIC SETUP ------------------

  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static final Dio _dio = Dio();

  static const String _channelId = 'high_importance_channel';
  static const String _channelName = 'General Notifications';
  static const String _channelDesc = 'Used for important notifications';

  static const String notificationUrl =
      'https://sadhana-cart-notification.vercel.app/api/sendNotification';

  static const String adminCollection = 'admin';

  static final CollectionReference adminRef =
      FirebaseFirestore.instance.collection(adminCollection);

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  // ------------------ BACKGROUND HANDLER ------------------

  @pragma('vm:entry-point')
  static Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message,
  ) async {
    // Best-effort: try to persist the notification into the Hive box in the background isolate.
    try {
      final title = message.notification?.title ?? 'Notification';
      final body = message.notification?.body ?? 'You have a new message';
      final screen = message.data['screen'] ?? 'home';

      // Try to persist to Hive in background isolate
      try {
        await Hive.initFlutter();

        if (!Hive.isAdapterRegistered(8)) {
          Hive.registerAdapter(NotificationModelAdapter());
        }

        final box = await Hive.openBox<NotificationModel>('notificationBox');

        final model = NotificationModel(
          title: title,
          body: body,
          date: DateTime.now().toIso8601String(),
          screen: screen,
        );

        await box.add(model);

        await box.close();
      } catch (e) {
        // background persistence failed — continue to show notification regardless
        log('Background Hive persist failed: $e');
      }

      await _showLocalNotification(
        title: title,
        body: body,
        payload: message.data['screen'] ?? message.data['payload'] ?? screen,
      );
    } catch (e) {
      log('Background notification handler error: $e');
    }
  }

  // ------------------ INITIALIZE ------------------

  Future<void> initialize() async {
    try {
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );

      await _initializeLocalNotifications();
      await _createAndroidChannel();
      
      await _listenForegroundMessages();
      await _listenNotificationTap();
      await _handleToken();
      
      await subscribeToTopic('all_users');
    } catch (e, stackTrace) {
      debugPrint('Notification init error: $e\n$stackTrace');
    }
  }

  // ------------------ LOCAL NOTIFICATIONS ------------------

  static Future<void> _initializeLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    final initSettings = InitializationSettings(
      android: androidInit,
      iOS: Platform.isIOS ? iosInit : null,
      macOS: (Platform.isMacOS || Platform.isIOS) ? iosInit : null,
    );

    await _localNotificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) async {
        final payload = response.payload;
        if (payload != null && navigatorKey.currentState?.context != null) {
          // Ensure notification exists in Hive; if the service instance is available, persist a record.
          try {
            final screen = _parsePayloadToScreen(payload);
            // NotificationResponse doesn't provide the notification title directly.
            final title = 'Notification';
            // If we have a running instance we can persist the tap event as a notification model if missing.
            if (_instance != null) {
              final model = NotificationModel(
                title: title,
                body: '',
                date: DateTime.now().toIso8601String(),
                screen: screen,
              );
              _instance!.container
                  .read(notificationProvider.notifier)
                  .addNotification(model);
            }
          } catch (_) {}

          navigateWithRoute(
            context: navigatorKey.currentState!.context,
            screenPath: payload,
          );
        }
      },
    );
  }

  static Future<void> _createAndroidChannel() async {
    if (!Platform.isAndroid) return;

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.max,
    );

    await _localNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  static Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const details = NotificationDetails(android: androidDetails);

    await _localNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  // Instance-backed send that persists a NotificationModel then shows local notification.
  Future<void> _sendLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      // Persist to Hive via the provided container so the notification page shows it.
      final screen = _parsePayloadToScreen(payload);
      final model = NotificationModel(
        title: title,
        body: body,
        date: DateTime.now().toIso8601String(),
        screen: screen,
      );

      try {
        container.read(notificationProvider.notifier).addNotification(model);
      } catch (e) {
        log('Failed to persist notification to Hive: $e');
      }
    } catch (e) {
      log('Error building notification model: $e');
    }

    await _showLocalNotification(title: title, body: body, payload: payload);
  }

  // Backwards-compatible static API: if an instance exists use it, otherwise fallback to showing only.
  static Future<void> sendLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (_instance != null) {
      await _instance!._sendLocalNotification(
        title: title,
        body: body,
        payload: payload,
      );
    } else {
      await _showLocalNotification(title: title, body: body, payload: payload);
    }
  }

  // ------------------ FCM LISTENERS ------------------

  Future<void> _listenForegroundMessages() async {
    FirebaseMessaging.onMessage.listen(
      (RemoteMessage message) async {
        final notification = message.notification;
        if (notification == null) return;

        final screen = message.data['screen'] ?? 'home';

        final model = NotificationModel(
          title: notification.title ?? 'Notification',
          body: notification.body ?? '',
          date: DateTime.now().toIso8601String(),
          screen: screen,
        );

        // Persist via provider
        try {
          container.read(notificationProvider.notifier).addNotification(model);
        } catch (e) {
          log('Failed to add notification to provider: $e');
        }

        await _showLocalNotification(
          title: model.title,
          body: model.body,
          payload: screen,
        );
      },
      onError: (e) {
        log('FCM foreground message stream error (non-fatal): $e');
      },
      cancelOnError: false,
    );
  }

  Future<void> _listenNotificationTap() async {
    FirebaseMessaging.onMessageOpenedApp.listen(
      (RemoteMessage message) {
        final screen = message.data['screen'];
        if (screen != null && navigatorKey.currentState?.context != null) {
          navigateWithRoute(
            context: navigatorKey.currentState!.context,
            screenPath: screen,
          );
        }
      },
      onError: (e) {
        log('FCM message-opened-app stream error (non-fatal): $e');
      },
      cancelOnError: false,
    );
  }

  // ------------------ PERMISSIONS ------------------

  static Future<void> _requestPermissions() async {
    if (Platform.isIOS) {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    if (Platform.isAndroid) {
      await FirebaseMessaging.instance.requestPermission();
    }
  }

  // ------------------ TOKEN HANDLING ------------------

  Future<void> _handleToken() async {
    try {
      // This may fail on iOS simulators where APNs is not available.
      final token = await FirebaseMessaging.instance.getToken();
      final uid = FirebaseAuth.instance.currentUser?.uid;

      if (token != null && uid != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).update({
          'fcmToken': token,
        });
      }

      FirebaseMessaging.instance.onTokenRefresh.listen(
        (newToken) async {
          final uid = FirebaseAuth.instance.currentUser?.uid;
          if (uid != null) {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .update({'fcmToken': newToken});
          }
        },
        onError: (e) {
          log('FCM token refresh stream error (non-fatal): $e');
        },
        cancelOnError: false,
      );
    } catch (e) {
      debugPrint('Failed to get FCM token (expected on iOS simulator): $e');
    }
  }

  // ------------------ TOPICS ------------------

  static Future<void> subscribeToTopic(String topic) async {
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
    } catch (e) {
      debugPrint('Failed to subscribe to topic $topic: $e');
    }
  }

  static Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
    } catch (e) {
      debugPrint('Failed to unsubscribe from topic $topic: $e');
    }
  }

  // ------------------ SEND ADMIN NOTIFICATION ------------------

  static Future<void> sendNotificationToAdmin({
    required String title,
    required String message,
    required String screen,
  }) async {
    try {
      final snapshot = await adminRef.get();
      if (snapshot.docs.isEmpty) return;

      final admin =
          AdminModel.fromMap(snapshot.docs.first.data() as Map<String, dynamic>);

      await _dio.post(
        notificationUrl,
        options: Options(contentType: Headers.jsonContentType),
        data: {
          'title': title,
          'body': message,
          'fcmtoken': admin.fcmtoken,
          'screen': screen,
        },
      );
    } catch (e) {
      log('Admin notification error: $e');
    }
  }

  // ------------------ HELPERS ------------------

  static String _parsePayloadToScreen(String? payload) {
    if (payload == null || payload.isEmpty) return 'home';
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map && decoded['screen'] is String) {
        return decoded['screen'] as String;
      }
    } catch (_) {
      // not JSON
    }
    String screen = payload;
    if (!screen.startsWith('/')) {
      screen = '/$screen';
    }
    return screen;
  }

  /// Tries to send a local notification, retrying a few times if the
  /// NotificationService instance or local notifications plugin isn't ready.
  static Future<void> sendLocalNotificationWithRetry({
    required String title,
    required String body,
    String? payload,
    int retries = 3,
    Duration delay = const Duration(seconds: 1),
  }) async {
    for (int attempt = 0; attempt < retries; attempt++) {
      try {
        await sendLocalNotification(title: title, body: body, payload: payload);
        return;
      } catch (e) {
        log('sendLocalNotification attempt ${attempt + 1} failed: $e');
        if (attempt < retries - 1) {
          await Future.delayed(delay);
        }
      }
    }
    log('Failed to send local notification after $retries attempts');
  }
}
