import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';

class CryptoUtils {
  static const String _prefix = 'E2EE:';
  static const int _ivLength = 12;
  static const int _macLength = 16;

  static final _aesGcm = AesGcm.with256bits();
  static final _sha256 = Sha256();
  static final _secureRandom = Random.secure();
  static final Map<String, SecretKey> _keyCache = {};

  static Future<SecretKey> _deriveRoomKey(String roomId) async {
    final cached = _keyCache[roomId];
    if (cached != null) return cached;
    final hash = await _sha256.hash(utf8.encode('MissYou_E2EE_AES256_Key::$roomId'));
    final key = SecretKey(hash.bytes);
    _keyCache[roomId] = key;
    return key;
  }

  static Future<String> encrypt(String plainText, String roomId) async {
    if (plainText.trim().isEmpty || roomId.trim().isEmpty) return plainText;
    try {
      final key = await _deriveRoomKey(roomId);
      final nonce = List<int>.generate(_ivLength, (_) => _secureRandom.nextInt(256));
      final secretBox = await _aesGcm.encrypt(
        utf8.encode(plainText),
        secretKey: key,
        nonce: nonce,
      );
      final combined = Uint8List(_ivLength + secretBox.cipherText.length + _macLength);
      combined.setRange(0, _ivLength, secretBox.nonce);
      combined.setRange(_ivLength, _ivLength + secretBox.cipherText.length, secretBox.cipherText);
      combined.setRange(_ivLength + secretBox.cipherText.length, combined.length, secretBox.mac.bytes);
      return '$_prefix${base64Encode(combined)}';
    } catch (_) {
      return plainText;
    }
  }

  static Future<String> decrypt(String storedText, String roomId) async {
    if (!storedText.startsWith(_prefix) || roomId.trim().isEmpty) return storedText;
    try {
      final rawB64 = storedText.substring(_prefix.length);
      final combined = base64Decode(rawB64);
      if (combined.length <= _ivLength + _macLength) return storedText;

      final nonce = combined.sublist(0, _ivLength);
      final cipherText = combined.sublist(_ivLength, combined.length - _macLength);
      final macBytes = combined.sublist(combined.length - _macLength);

      final key = await _deriveRoomKey(roomId);
      final clearBytes = await _aesGcm.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes)),
        secretKey: key,
      );
      return utf8.decode(clearBytes);
    } catch (_) {
      return storedText;
    }
  }
}
