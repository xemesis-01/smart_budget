import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// Real PIN logic with a cheap hash, so the flows stay quick to run.
class FastCryptography extends DartCryptography {
  FastCryptography() : super();

  @override
  Pbkdf2 pbkdf2({
    required MacAlgorithm macAlgorithm,
    required int iterations,
    required int bits,
  }) =>
      super.pbkdf2(macAlgorithm: macAlgorithm, iterations: 1, bits: bits);
}
