import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:meta/meta.dart';

/// Immutable PKCE (`S256`) code verifier and challenge pair per RFC 7636.
@immutable
final class YouVersionPkcePair {
  /// Creates a PKCE pair.
  const YouVersionPkcePair({
    required this.codeVerifier,
    required this.codeChallenge,
    this.codeChallengeMethod = 'S256',
  });

  /// Secret high-entropy verifier sent during `POST /auth/token`.
  final String codeVerifier;

  /// Base64URL-encoded SHA-256 digest of [codeVerifier] sent during
  /// `GET /auth/authorize`.
  final String codeChallenge;

  /// PKCE challenge method (`S256`).
  final String codeChallengeMethod;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionPkcePair &&
          runtimeType == other.runtimeType &&
          codeVerifier == other.codeVerifier &&
          codeChallenge == other.codeChallenge &&
          codeChallengeMethod == other.codeChallengeMethod;

  @override
  int get hashCode =>
      Object.hash(codeVerifier, codeChallenge, codeChallengeMethod);

  @override
  String toString() =>
      'YouVersionPkcePair(method: $codeChallengeMethod, '
      'codeVerifier: <redacted>, codeChallenge: $codeChallenge)';
}

/// Pure-Dart PKCE (`S256`), CSRF `state`, OIDC `nonce`, and RFC 6234 SHA-256
/// helpers for YouVersion Platform Sign-In flows.
abstract final class YouVersionPkce {
  /// Maximum CSRF `state` length accepted by `/auth/authorize` in UTF-8 bytes.
  static const int maxStateUtf8Bytes = 256;

  /// Minimum PKCE `code_verifier` character length under RFC 7636.
  static const int minVerifierLength = 43;

  /// Maximum PKCE `code_verifier` character length under RFC 7636.
  static const int maxVerifierLength = 128;

  static final RegExp _verifierPattern = RegExp(r'^[A-Za-z0-9._~-]{43,128}$');

  static const List<int> _sha256Init = <int>[
    0x6a09e667,
    0xbb67ae85,
    0x3c6ef372,
    0xa54ff53a,
    0x510e527f,
    0x9b05688c,
    0x1f83d9ab,
    0x5be0cd19,
  ];

  static const List<int> _sha256K = <int>[
    0x428a2f98,
    0x71374491,
    0xb5c0fbcf,
    0xe9b5dba5,
    0x3956c25b,
    0x59f111f1,
    0x923f82a4,
    0xab1c5ed5,
    0xd807aa98,
    0x12835b01,
    0x243185be,
    0x550c7dc3,
    0x72be5d74,
    0x80deb1fe,
    0x9bdc06a7,
    0xc19bf174,
    0xe49b69c1,
    0xefbe4786,
    0x0fc19dc6,
    0x240ca1cc,
    0x2de92c6f,
    0x4a7484aa,
    0x5cb0a9dc,
    0x76f988da,
    0x983e5152,
    0xa831c66d,
    0xb00327c8,
    0xbf597fc7,
    0xc6e00bf3,
    0xd5a79147,
    0x06ca6351,
    0x14292967,
    0x27b70a85,
    0x2e1b2138,
    0x4d2c6dfc,
    0x53380d13,
    0x650a7354,
    0x766a0abb,
    0x81c2c92e,
    0x92722c85,
    0xa2bfe8a1,
    0xa81a664b,
    0xc24b8b70,
    0xc76c51a3,
    0xd192e819,
    0xd6990624,
    0xf40e3585,
    0x106aa070,
    0x19a4c116,
    0x1e376c08,
    0x2748774c,
    0x34b0bcb5,
    0x391c0cb3,
    0x4ed8aa4a,
    0x5b9cca4f,
    0x682e6ff3,
    0x748f82ee,
    0x78a5636f,
    0x84c87814,
    0x8cc70208,
    0x90befffa,
    0xa4506ceb,
    0xbef9a3f7,
    0xc67178f2,
  ];

  /// Generates a high-entropy PKCE verifier and `S256` challenge pair using
  /// [Random.secure] by default.
  static YouVersionPkcePair generatePair({
    int verifierByteLength = 32,
    Random? random,
  }) {
    if (verifierByteLength < 32 || verifierByteLength > 96) {
      throw RangeError.range(
        verifierByteLength,
        32,
        96,
        'verifierByteLength',
        'Must produce a verifier between 43 and 128 characters.',
      );
    }
    final verifier = base64UrlUnpadded(
      _randomBytes(verifierByteLength, random),
    );
    return YouVersionPkcePair(
      codeVerifier: verifier,
      codeChallenge: deriveChallenge(verifier),
    );
  }

  /// Computes the `S256` code challenge for an RFC 7636 [codeVerifier].
  static String deriveChallenge(String codeVerifier) {
    if (!_verifierPattern.hasMatch(codeVerifier)) {
      throw ArgumentError(
        'codeVerifier must contain 43..128 RFC 7636 unreserved ASCII '
            'characters [A-Za-z0-9._~-].',
        'codeVerifier',
      );
    }
    final digest = sha256Bytes(ascii.encode(codeVerifier));
    return base64UrlUnpadded(digest);
  }

  /// Generates a CSPRNG `state` token guaranteed to fit within YouVersion's
  /// 256-UTF-8-byte limit.
  static String generateState({int byteLength = 32, Random? random}) {
    if (byteLength < 16 || byteLength > 192) {
      throw RangeError.range(
        byteLength,
        16,
        192,
        'byteLength',
        'Must be between 16 and 192 bytes (<= 256 Base64URL UTF-8 bytes).',
      );
    }
    final value = base64UrlUnpadded(_randomBytes(byteLength, random));
    validateState(value);
    return value;
  }

  /// Generates a CSPRNG OIDC `nonce` token.
  static String generateNonce({int byteLength = 32, Random? random}) {
    if (byteLength < 16 || byteLength > 192) {
      throw RangeError.range(byteLength, 16, 192, 'byteLength');
    }
    return base64UrlUnpadded(_randomBytes(byteLength, random));
  }

  /// Validates that [state] is non-empty and at most [maxStateUtf8Bytes]
  /// UTF-8 encoded bytes.
  static void validateState(String state) {
    if (state.isEmpty) {
      throw ArgumentError.value(state, 'state', 'State must not be empty.');
    }
    final byteCount = utf8.encode(state).length;
    if (byteCount > maxStateUtf8Bytes) {
      throw ArgumentError.value(
        byteCount,
        'state',
        'State exceeds $maxStateUtf8Bytes UTF-8 bytes (got $byteCount).',
      );
    }
  }

  /// Encodes [bytes] using Base64URL without `=` padding per RFC 7636.
  static String base64UrlUnpadded(List<int> bytes) =>
      base64UrlEncode(bytes).replaceAll('=', '');

  /// Pure-Dart RFC 6234 SHA-256 digest working identically on VM, JS, and Wasm.
  static Uint8List sha256Bytes(List<int> input) {
    final padded = _padMessage(input);
    final hash = Uint32List.fromList(_sha256Init);
    final w = Uint32List(64);
    for (var offset = 0; offset < padded.length; offset += 64) {
      _compressBlock(padded, offset, hash, w);
    }
    final out = Uint8List(32);
    for (var i = 0; i < 8; i++) {
      final word = hash[i];
      final base = i * 4;
      out[base] = (word >>> 24) & 0xFF;
      out[base + 1] = (word >>> 16) & 0xFF;
      out[base + 2] = (word >>> 8) & 0xFF;
      out[base + 3] = word & 0xFF;
    }
    return out;
  }

  static Uint8List _randomBytes(int length, Random? random) {
    final rng = random ?? Random.secure();
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = rng.nextInt(256);
    }
    return out;
  }

  static Uint8List _padMessage(List<int> input) {
    final msgLen = input.length;
    final rem = (msgLen + 9) % 64;
    final padZeros = rem == 0 ? 0 : 64 - rem;
    final out = Uint8List(msgLen + 1 + padZeros + 8);
    out.setRange(0, msgLen, input);
    out[msgLen] = 0x80;

    final bitLen = msgLen * 8;
    final high = bitLen ~/ 0x100000000;
    final low = bitLen & 0xFFFFFFFF;
    final tail = out.length - 8;
    out[tail] = (high >>> 24) & 0xFF;
    out[tail + 1] = (high >>> 16) & 0xFF;
    out[tail + 2] = (high >>> 8) & 0xFF;
    out[tail + 3] = high & 0xFF;
    out[tail + 4] = (low >>> 24) & 0xFF;
    out[tail + 5] = (low >>> 16) & 0xFF;
    out[tail + 6] = (low >>> 8) & 0xFF;
    out[tail + 7] = low & 0xFF;
    return out;
  }

  static void _compressBlock(
    Uint8List block,
    int offset,
    Uint32List hash,
    Uint32List w,
  ) {
    for (var i = 0; i < 16; i++) {
      final j = offset + i * 4;
      w[i] =
          ((block[j] << 24) |
              (block[j + 1] << 16) |
              (block[j + 2] << 8) |
              block[j + 3]) &
          0xFFFFFFFF;
    }
    for (var i = 16; i < 64; i++) {
      final w15 = w[i - 15];
      final w2 = w[i - 2];
      final s0 = _rotr(w15, 7) ^ _rotr(w15, 18) ^ (w15 >>> 3);
      final s1 = _rotr(w2, 17) ^ _rotr(w2, 19) ^ (w2 >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xFFFFFFFF;
    }
    var a = hash[0];
    var b = hash[1];
    var c = hash[2];
    var d = hash[3];
    var e = hash[4];
    var f = hash[5];
    var g = hash[6];
    var h = hash[7];
    for (var i = 0; i < 64; i++) {
      final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final ch = (e & f) ^ ((~e & 0xFFFFFFFF) & g);
      final temp1 = (h + s1 + ch + _sha256K[i] + w[i]) & 0xFFFFFFFF;
      final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = (s0 + maj) & 0xFFFFFFFF;
      h = g;
      g = f;
      f = e;
      e = (d + temp1) & 0xFFFFFFFF;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & 0xFFFFFFFF;
    }
    hash[0] = (hash[0] + a) & 0xFFFFFFFF;
    hash[1] = (hash[1] + b) & 0xFFFFFFFF;
    hash[2] = (hash[2] + c) & 0xFFFFFFFF;
    hash[3] = (hash[3] + d) & 0xFFFFFFFF;
    hash[4] = (hash[4] + e) & 0xFFFFFFFF;
    hash[5] = (hash[5] + f) & 0xFFFFFFFF;
    hash[6] = (hash[6] + g) & 0xFFFFFFFF;
    hash[7] = (hash[7] + h) & 0xFFFFFFFF;
  }

  static int _rotr(int x, int n) =>
      (((x & 0xFFFFFFFF) >>> n) | (x << (32 - n))) & 0xFFFFFFFF;
}
