import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../app/router.dart';
import '../../features/venues/data/repositories/venue_repository.dart';
import '../../firebase_options.dart';

/// Top-level background message handler required by `firebase_messaging`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

/// Manages FCM permissions, vendor token registration, foreground local
/// notifications, and tap routing to [VenueBookingsScreen].
class PushNotificationService {
  static const String channelId = 'vendor_bookings';
  static const String channelName = 'Booking Notifications';
  static const String channelDescription =
      'Notifies the vendor when a customer creates a new booking.';

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _firestore;
  final VenueRepository _venueRepository;
  final FlutterLocalNotificationsPlugin _localNotifications;

  PushNotificationService({
    FirebaseMessaging? messaging,
    FirebaseFirestore? firestore,
    VenueRepository? venueRepository,
    FlutterLocalNotificationsPlugin? localNotifications,
  })  : _messaging = messaging ?? FirebaseMessaging.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _venueRepository = venueRepository ?? VenueRepository(),
        _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    await _requestPermissions();
    await _initLocalNotifications();
    await _registerToken();

    _messaging.onTokenRefresh.listen(_saveToken);

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleVenueNavigation(message.data['venueId'] as String?);
    });

    final initialMessage = await _messaging.getInitialMessage();
    final initialVenueId = initialMessage?.data['venueId'] as String?;
    if (initialVenueId != null && initialVenueId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleVenueNavigation(initialVenueId);
      });
    }
  }

  Future<void> _requestPermissions() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        _handleVenueNavigation(response.payload);
      },
    );

    const channel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: channelDescription,
      importance: Importance.high,
    );

    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(channel);
  }

  Future<void> _registerToken() async {
    final token = await _messaging.getToken();
    if (token != null) {
      await _saveToken(token);
    }
  }

  Future<void> _saveToken(String token) async {
    await _firestore.collection('vendorTokens').doc(token).set({
      'token': token,
      'platform': defaultTargetPlatform.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? 'New Booking';
    final body = notification?.body ?? 'A customer just booked a room.';
    final venueId = message.data['venueId'] as String?;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      id: message.hashCode,
      title: title,
      body: body,
      notificationDetails: details,
      payload: venueId,
    );
  }

  Future<void> _handleVenueNavigation(String? venueId) async {
    if (venueId == null || venueId.isEmpty) return;

    final venue = await _venueRepository.fetchById(venueId);
    if (venue == null) return;

    AppRouter.navigatorKey.currentState?.pushNamed<void>(
      AppRoutes.venueBookings,
      arguments: venue,
    );
  }
}
