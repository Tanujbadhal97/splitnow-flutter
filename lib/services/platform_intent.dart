import 'package:flutter/services.dart';

class QrScanResult {
  final String? value;
  final bool cancelled;
  final String? error;
  const QrScanResult({this.value, this.cancelled = false, this.error});
}

class PlatformIntent {
  static const MethodChannel _channel = MethodChannel('run.cloud.splitnow/intent');

  static void setLinkListener(void Function(String link) onLink) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onLink' && call.arguments is String) {
        onLink(call.arguments as String);
      }
    });
  }

  static Future<String?> getInitialLink() async {
    try {
      return await _channel.invokeMethod<String?>('getInitialLink');
    } catch (_) {
      return null;
    }
  }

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

  static Future<bool> secureWrite(String value) async {
    try {
      return await _channel.invokeMethod<bool>('secureWrite', {'value': value}) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> secureRead() async {
    try {
      return await _channel.invokeMethod<String?>('secureRead');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> secureDelete() async {
    try {
      return await _channel.invokeMethod<bool>('secureDelete') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<QrScanResult> scanQr() async {
    try {
      final val = await _channel.invokeMethod<String?>('scanQr');
      if (val == null || val.trim().isEmpty) return const QrScanResult(cancelled: true);
      return QrScanResult(value: val.trim());
    } on PlatformException catch (e) {
      return QrScanResult(error: e.message ?? 'QR scanner unavailable. Paste invite code or link.');
    } catch (_) {
      return const QrScanResult(error: 'QR scanner unavailable. Paste invite code or link.');
    }
  }

  static Future<QrScanResult> scanQrFromGallery() async {
    try {
      final val = await _channel.invokeMethod<String?>('scanQrFromGallery');
      if (val == null || val.trim().isEmpty) return const QrScanResult(cancelled: true);
      return QrScanResult(value: val.trim());
    } on PlatformException catch (e) {
      if (e.code == 'NO_QR_FOUND') {
        return QrScanResult(error: e.message ?? 'No QR code found in this image.');
      }
      return QrScanResult(error: e.message ?? 'Could not scan QR from gallery.');
    } catch (_) {
      return const QrScanResult(error: 'Gallery QR scan unavailable on this device.');
    }
  }
}
