import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../core/app_config.dart';

class PushResult {
  final bool success;
  final int statusCode;
  final String detail;

  const PushResult({required this.success, required this.statusCode, required this.detail});
}

class PushService {
  static Future<PushResult> sendPush({
    required String targetUid,
    required String title,
    required String body,
    required String roomId,
    required String type,
    String? targetSubId,
    String? senderPhotoUrl,
    String? bigPictureUrl,
    String accentHex = '#D06A7E',
    Map<String, String> extraData = const {},
  }) async {
    if (targetUid.isEmpty && (targetSubId == null || targetSubId.isEmpty)) {
      return const PushResult(success: false, statusCode: 0, detail: 'পার্টনারের আইডি পাওয়া যায়নি');
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return const PushResult(success: false, statusCode: 401, detail: 'লগইন সেশন পাওয়া যায়নি');
      }
      final token = await user.getIdToken(false);
      if (token == null || token.isEmpty) {
        return const PushResult(success: false, statusCode: 401, detail: 'Firebase টোকেন তৈরি হয়নি');
      }

      final payload = <String, dynamic>{
        'targetUid': targetUid,
        'toUid': targetUid,
        if (targetSubId != null && targetSubId.isNotEmpty) 'targetSubId': targetSubId,
        'title': title,
        'body': body,
        'message': body,
        'roomId': roomId,
        'type': type,
        'accentColor': accentHex.replaceAll('#', ''),
        if (senderPhotoUrl != null && senderPhotoUrl.isNotEmpty) ...{
          'largeIcon': senderPhotoUrl,
          'senderPhotoUrl': senderPhotoUrl,
        },
        if (bigPictureUrl != null && bigPictureUrl.isNotEmpty) ...{
          'bigPicture': bigPictureUrl,
          'imageUrl': bigPictureUrl,
          'chatImageUrl': bigPictureUrl,
        },
        if (extraData.isNotEmpty) 'extraData': extraData,
      };

      final resp = await http
          .post(
            Uri.parse(AppConfig.pushWorkerUrl),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));

      Map<String, dynamic>? parsed;
      try {
        parsed = jsonDecode(resp.body) as Map<String, dynamic>;
      } catch (_) {}

      final okFlag = parsed?['ok'] == true || (parsed == null && resp.statusCode >= 200 && resp.statusCode < 300);
      final errMsg = (parsed?['error'] as String?) ?? '';

      if (resp.statusCode >= 200 && resp.statusCode < 300 && okFlag) {
        return PushResult(success: true, statusCode: resp.statusCode, detail: 'পুশ নোটিফিকেশন সফলভাবে পাঠানো হয়েছে');
      }

      return PushResult(success: false, statusCode: resp.statusCode, detail: errMsg.isNotEmpty ? errMsg : 'HTTP ${resp.statusCode}');
    } catch (e) {
      return PushResult(success: false, statusCode: -1, detail: e.toString());
    }
  }
}
