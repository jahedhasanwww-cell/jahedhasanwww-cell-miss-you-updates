import 'package:flutter/services.dart';
import '../models/app_models.dart';

class NativeBridge {
  static const _channel = MethodChannel('com.missyou.couplechat/native');

  static void setVoicePlaybackListener(void Function(String? playingId) onChanged) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onVoicePlaybackChanged') {
        final args = call.arguments as Map?;
        onChanged(args?['playingId'] as String?);
      }
    });
  }

  static Future<Map<String, dynamic>> startBackgroundDownload({
    required String url,
    required String version,
  }) async {
    try {
      final res = await _channel.invokeMethod<Map>('startBackgroundDownload', {
        'url': url,
        'version': version,
      });
      return Map<String, dynamic>.from(res ?? {});
    } catch (e) {
      return {'started': false, 'error': e.toString()};
    }
  }

  static Future<DownloadStatusInfo> getDownloadStatus() async {
    try {
      final res = await _channel.invokeMethod<Map>('getDownloadStatus');
      final m = Map<String, dynamic>.from(res ?? {});
      return DownloadStatusInfo(
        status: (m['status'] as String?) ?? 'none',
        progress: (m['progress'] as num?)?.toInt() ?? 0,
        downloadedBytes: (m['downloadedBytes'] as num?)?.toInt() ?? 0,
        totalBytes: (m['totalBytes'] as num?)?.toInt() ?? 0,
        versionName: (m['versionName'] as String?) ?? '',
        filePath: (m['filePath'] as String?) ?? '',
      );
    } catch (_) {
      return const DownloadStatusInfo();
    }
  }

  static Future<bool> canInstallPackages() async {
    try {
      return (await _channel.invokeMethod<bool>('canInstallPackages')) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> openInstallPermissionSettings() async {
    try {
      await _channel.invokeMethod('openInstallPermissionSettings');
    } catch (_) {}
  }

  static Future<bool> installDownloadedApk({String? filePath}) async {
    try {
      return (await _channel.invokeMethod<bool>('installDownloadedApk', {
            'filePath': filePath ?? '',
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setScreenshotBlock(bool enabled) async {
    try {
      await _channel.invokeMethod('setScreenshotBlock', {'enabled': enabled});
    } catch (_) {}
  }

  static Future<void> saveNotifReplyContext({
    required String roomId,
    required String myUid,
    required String myName,
    required String partnerUid,
    required String partnerSubId,
    required String myPhotoUrl,
    required String partnerPhotoBase64,
    required String accentHex,
  }) async {
    try {
      await _channel.invokeMethod('saveNotifReplyContext', {
        'roomId': roomId,
        'myUid': myUid,
        'myName': myName,
        'partnerUid': partnerUid,
        'partnerSubId': partnerSubId,
        'myPhotoUrl': myPhotoUrl,
        'partnerPhotoBase64': partnerPhotoBase64,
        'accentHex': accentHex,
      });
    } catch (_) {}
  }

  static Future<bool> startVoiceRecord() async {
    try {
      return (await _channel.invokeMethod<bool>('startVoiceRecord')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<({String audioBase64, int durationSec})?> stopVoiceRecord() async {
    try {
      final res = await _channel.invokeMethod<Map>('stopVoiceRecord');
      if (res == null) return null;
      final b64 = (res['audioBase64'] as String?) ?? '';
      final dur = (res['durationSec'] as num?)?.toInt() ?? 1;
      if (b64.isEmpty) return null;
      return (audioBase64: b64, durationSec: dur);
    } catch (_) {
      return null;
    }
  }

  static Future<void> cancelVoiceRecord() async {
    try {
      await _channel.invokeMethod('cancelVoiceRecord');
    } catch (_) {}
  }

  static Future<String?> togglePlayVoice(String msgId, String audioBase64) async {
    try {
      return await _channel.invokeMethod<String>('togglePlayVoice', {
        'msgId': msgId,
        'audioBase64': audioBase64,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<void> stopPlayVoice() async {
    try {
      await _channel.invokeMethod('stopPlayVoice');
    } catch (_) {}
  }

  static Future<bool> saveImageToGallery(String base64) async {
    try {
      return (await _channel.invokeMethod<bool>('saveImageToGallery', {
            'base64': base64,
          })) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> updateHomeWidget({
    required String partnerName,
    required String partnerMood,
    required String myToday,
    required String partnerToday,
    required String statusLine,
  }) async {
    try {
      await _channel.invokeMethod('updateHomeWidget', {
        'partnerName': partnerName,
        'partnerMood': partnerMood,
        'myToday': myToday,
        'partnerToday': partnerToday,
        'statusLine': statusLine,
      });
    } catch (_) {}
  }
}
