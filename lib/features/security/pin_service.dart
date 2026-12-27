import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PinService {
  static const FlutterSecureStorage _storage =
      FlutterSecureStorage();

  static const String _pinHashKey = 'smart_budget_pin_hash';
  static const String _pinSaltKey = 'smart_budget_pin_salt';

  final Pbkdf2 _algorithm = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 600000,
    bits: 256,
  );

  Future<void> savePin(String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw ArgumentError('Le PIN doit contenir exactement 4 chiffres.');
    }

    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));

    final hash = await _algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );

    final hashBytes = await hash.extractBytes();

    await _storage.write(
      key: _pinSaltKey,
      value: base64Encode(salt),
    );

    await _storage.write(
      key: _pinHashKey,
      value: base64Encode(hashBytes),
    );
  }

  Future<bool> verifyPin(String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      return false;
    }

    final storedSalt = await _storage.read(key: _pinSaltKey);
    final storedHash = await _storage.read(key: _pinHashKey);

    if (storedSalt == null || storedHash == null) {
      return false;
    }

    final salt = base64Decode(storedSalt);

    final hash = await _algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );

    final hashBytes = await hash.extractBytes();

    final storedHashBytes = base64Decode(storedHash);

    if (hashBytes.length != storedHashBytes.length) {
      return false;
    }

    int difference = 0;

    for (int i = 0; i < hashBytes.length; i++) {
      difference |= hashBytes[i] ^ storedHashBytes[i];
    }

    return difference == 0;
  }

  Future<bool> hasPin() async {
    final hash = await _storage.read(key: _pinHashKey);
    return hash != null;
  }

  Future<void> deletePin() async {
    await _storage.delete(key: _pinHashKey);
    await _storage.delete(key: _pinSaltKey);
  }
}
