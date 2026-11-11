import 'package:flutter/services.dart';

class SmsAlertService {
  SmsAlertService._();
  static final SmsAlertService instance = SmsAlertService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.mobile_app/sms_alerts');

  Function(String message, String url)? onAlertTapped;

  void init({Function(String message, String url)? onThreatTapped}) {
    onAlertTapped = onThreatTapped;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onThreatAlertTapped') {
        final data = Map<String, dynamic>.from(call.arguments ?? {});
        final message = data['message']?.toString() ?? '';
        final url = data['url']?.toString() ?? '';
        if (onAlertTapped != null) {
          onAlertTapped!(message, url);
        }
      }
    });

    // Check for any pending threat from cold launch
    checkPendingThreat();
  }

  Future<void> requestPermissions() async {
    try {
      await _channel.invokeMethod('requestPermissions');
    } catch (_) {}
  }

  Future<void> simulateAlert({
    String sender = '(650) 555-1212',
    String message =
        'Account notice: Your payment is on hold due to a billing issue. Review your billing information here: https://update-cimbclicks-account.top/',
    String url = 'https://update-cimbclicks-account.top/',
  }) async {
    try {
      await _channel.invokeMethod('simulateAlert', {
        'sender': sender,
        'message': message,
        'url': url,
      });
    } catch (e) {
      // ignore
    }
  }

  Future<void> checkPendingThreat() async {
    try {
      final res = await _channel.invokeMethod('getPendingThreat');
      if (res != null) {
        final data = Map<String, dynamic>.from(res);
        final message = data['message']?.toString() ?? '';
        final url = data['url']?.toString() ?? '';
        if (onAlertTapped != null && message.isNotEmpty) {
          onAlertTapped!(message, url);
        }
      }
    } catch (_) {}
  }
}
