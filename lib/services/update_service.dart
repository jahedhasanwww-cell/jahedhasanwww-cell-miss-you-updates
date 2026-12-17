import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_config.dart';
import '../models/app_models.dart';

class UpdateCheckResult {
  final AppUpdateInfo? updateInfo;
  final String? errorMessage;

  const UpdateCheckResult({this.updateInfo, this.errorMessage});
}

class UpdateService {
  static const _keyEtag = 'gh_latest_etag_v4';
  static const _keyJson = 'gh_latest_json_v4';

  static Future<({String versionName, int versionCode})> getAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return (
        versionName: info.version.isNotEmpty ? info.version : '4.2.0',
        versionCode: int.tryParse(info.buildNumber) ?? 40200,
      );
    } catch (_) {
      return (versionName: '4.2.0', versionCode: 40200);
    }
  }

  static Future<UpdateCheckResult> checkGitHubRelease({bool forceFresh = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEtag = forceFresh ? '' : (prefs.getString(_keyEtag) ?? '');
      final savedJson = prefs.getString(_keyJson) ?? '';

      final headers = <String, String>{
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'MissYouApp-Flutter-Updater',
      };
      if (savedEtag.isNotEmpty && savedJson.isNotEmpty) {
        headers['If-None-Match'] = savedEtag;
      }

      final resp = await http
          .get(Uri.parse(AppConfig.githubLatestReleaseApi), headers: headers)
          .timeout(const Duration(seconds: 15));

      String rawJson;
      if (resp.statusCode == 304) {
        rawJson = savedJson;
      } else if (resp.statusCode == 200) {
        rawJson = resp.body;
        final newEtag = resp.headers['etag'] ?? '';
        if (rawJson.isNotEmpty) {
          await prefs.setString(_keyEtag, newEtag);
          await prefs.setString(_keyJson, rawJson);
        }
      } else if (resp.statusCode == 404) {
        return const UpdateCheckResult();
      } else {
        return UpdateCheckResult(errorMessage: 'GitHub সার্ভার সাড়া দেয়নি (কোড: ${resp.statusCode})');
      }

      if (rawJson.isEmpty) return const UpdateCheckResult();
      final current = await getAppVersion();
      return UpdateCheckResult(updateInfo: _parseRelease(rawJson, current.versionName));
    } catch (_) {
      return const UpdateCheckResult(errorMessage: 'ইন্টারনেট কানেকশন চেক করুন');
    }
  }

  static AppUpdateInfo? _parseRelease(String rawJson, String currentVersion) {
    try {
      final obj = jsonDecode(rawJson) as Map<String, dynamic>;
      if (obj['draft'] == true || obj['prerelease'] == true) return null;

      final rawTag = (obj['tag_name'] as String?)?.trim() ?? '';
      final remoteVer = normalizeVersion(rawTag);
      if (remoteVer.isEmpty || !isVersionNewer(remoteVer, currentVersion)) return null;

      final assets = obj['assets'] as List? ?? [];
      String apkUrl = '';
      for (final a in assets) {
        if (a is! Map) continue;
        final name = (a['name'] as String? ?? '').toLowerCase();
        final url = (a['browser_download_url'] as String? ?? '').trim();
        if (url.startsWith('https://') && name.endsWith('.apk')) {
          apkUrl = url;
          break;
        }
      }
      if (apkUrl.isEmpty) return null;

      final body = (obj['body'] as String? ?? '').trim();
      final title = (obj['name'] as String? ?? '').trim();
      final force = body.toLowerCase().contains('#force') || body.toLowerCase().contains('[force]');
      final cleanNotes = body.replaceAll(RegExp(r'#force|\[force\]', caseSensitive: false), '').trim();

      return AppUpdateInfo(
        versionName: remoteVer,
        apkUrl: apkUrl,
        changelog: cleanNotes.isNotEmpty
            ? cleanNotes
            : (title.isNotEmpty ? title : 'নতুন ফিচার ও পারফরম্যান্স উন্নতি যুক্ত হয়েছে!'),
        forceUpdate: force,
      );
    } catch (_) {
      return null;
    }
  }

  static String normalizeVersion(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final m = RegExp(r'\d+(?:\.\d+)*').firstMatch(cleaned);
    return m?.group(0) ?? cleaned;
  }

  static bool isVersionNewer(String remoteVer, String currentVer) {
    final r = normalizeVersion(remoteVer).split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final c = normalizeVersion(currentVer).split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final maxLen = r.length > c.length ? r.length : c.length;
    for (int i = 0; i < maxLen; i++) {
      final rv = i < r.length ? r[i] : 0;
      final cv = i < c.length ? c[i] : 0;
      if (rv > cv) return true;
      if (rv < cv) return false;
    }
    return false;
  }
}
