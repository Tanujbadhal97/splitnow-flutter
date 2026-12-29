import 'package:flutter/services.dart';

class PlatformIntent {
  static const MethodChannel _channel = MethodChannel('run.cloud.splitnow/intent');

  static Future<bool> openUrl(String url) async {
    try {
      final res = await _channel.invokeMethod<bool>('openUrl', {'url': url});
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> shareText(String text, {String subject = 'SplitNow'}) async {
    try {
      final res = await _channel.invokeMethod<bool>('shareText', {
        'text': text,
        'subject': subject,
      });
      return res ?? false;
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      return false;
    }
  }

  static Future<String?> getStorageDir() async {
    try {
      return await _channel.invokeMethod<String>('getStorageDir');
    } catch (_) {
      return null;
    }
  }
}
