import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:googleapis_auth/auth_io.dart';

import '../../features/booking/data/repositories/vendor_token_repository.dart';

/// Sends best-effort FCM HTTP v1 push notifications to registered vendor
/// devices when a customer completes a booking.
class FcmSenderService {
  static const String _serviceAccountAssetPath =
      'assets/firebase/service_account.json';
  static const List<String> _scopes = [
    'https://www.googleapis.com/auth/firebase.messaging',
  ];
  static const String _androidChannelId = 'vendor_bookings';

  final VendorTokenRepository _tokenRepository;

  FcmSenderService({VendorTokenRepository? tokenRepository})
    : _tokenRepository = tokenRepository ?? VendorTokenRepository();

  /// Notifies all registered vendor devices of a new booking.
  ///
  /// Best-effort: catches all errors (including a missing service-account
  /// asset) and never throws to the caller.
  Future<void> notifyNewBooking({
    required String venueId,
    required String roomName,
    required String venueName,
    required String dateLabel,
    required String slotLabel,
    required int guests,
  }) async {
    AutoRefreshingAuthClient? client;
    try {
      debugPrint('FcmSenderService: starting notifyNewBooking');
      final rawJson = await rootBundle.loadString(_serviceAccountAssetPath);
      final jsonMap = jsonDecode(rawJson) as Map<String, dynamic>;
      final projectId = jsonMap['project_id'] as String?;
      if (projectId == null || projectId.isEmpty) {
        debugPrint('FcmSenderService: missing project_id');
        return;
      }

      final tokens = await _tokenRepository.fetchTokens();
      debugPrint('FcmSenderService: fetched ${tokens.length} vendor token(s)');
      if (tokens.isEmpty) return;

      final credentials = ServiceAccountCredentials.fromJson(jsonMap);
      client = await clientViaServiceAccount(credentials, _scopes);

      final endpoint = Uri.parse(
        'https://fcm.googleapis.com/v1/projects/$projectId/messages:send',
      );
      final guestWord = guests == 1 ? 'guest' : 'guests';
      final bodyText =
          '$roomName at $venueName, $dateLabel, $slotLabel, $guests $guestWord';

      for (final token in tokens) {
        await _sendToToken(
          client: client,
          endpoint: endpoint,
          token: token,
          bodyText: bodyText,
          venueId: venueId,
        );
      }
    } catch (e) {
      debugPrint('FcmSenderService: notification skipped (${e.runtimeType})');
    } finally {
      client?.close();
    }
  }

  Future<void> _sendToToken({
    required AutoRefreshingAuthClient client,
    required Uri endpoint,
    required String token,
    required String bodyText,
    required String venueId,
  }) async {
    try {
      final payload = jsonEncode({
        'message': {
          'token': token,
          'notification': {'title': 'New booking', 'body': bodyText},
          'data': {'venueId': venueId},
          'android': {
            'priority': 'HIGH',
            'notification': {'channel_id': _androidChannelId},
          },
        },
      });

      final response = await client.post(
        endpoint,
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: payload,
      );
      debugPrint('FcmSenderService: FCM response ${response.statusCode}');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final summary = _extractErrorSummary(response.body);
        if (summary != null) {
          debugPrint('FcmSenderService: FCM error ($summary)');
        }
      }

      if (_isUnregisteredResponse(response.statusCode, response.body)) {
        try {
          await _tokenRepository.deleteToken(token);
        } catch (e) {
          debugPrint(
            'FcmSenderService: failed to delete stale token (${e.runtimeType})',
          );
        }
      }
    } catch (e) {
      debugPrint('FcmSenderService: send failed (${e.runtimeType})');
    }
  }

  bool _isUnregisteredResponse(int statusCode, String responseBody) {
    if (statusCode == 404) return true;
    if (statusCode != 400) return false;

    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is! Map<String, dynamic>) return false;
      final error = decoded['error'];
      if (error is! Map<String, dynamic>) return false;
      final details = error['details'];
      if (details is! List) return false;
      for (final item in details) {
        if (item is Map<String, dynamic> &&
            item['errorCode'] == 'UNREGISTERED') {
          return true;
        }
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  String? _extractErrorSummary(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is! Map<String, dynamic>) return null;
      final error = decoded['error'];
      if (error is! Map<String, dynamic>) return null;
      final status = error['status'];
      final message = error['message'];
      return '$status: $message';
    } catch (_) {
      return null;
    }
  }
}
