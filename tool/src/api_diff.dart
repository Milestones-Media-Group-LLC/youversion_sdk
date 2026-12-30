part of '../check_api_sync.dart';

final class _SdkParityDiff {
  const _SdkParityDiff({required this.missingInSdk, required this.extraInSdk});

  final List<String> missingInSdk;
  final List<String> extraInSdk;

  bool get isClean => missingInSdk.isEmpty && extraInSdk.isEmpty;
}

_SdkParityDiff _diffSdkParity(
  Map<String, Object?> snapshot,
  Set<String> sdkEndpoints,
) {
  final rawEndpoints = snapshot['endpoints'];
  final upstreamCanonical = <String, String>{};
  if (rawEndpoints is Map<String, Object?>) {
    for (final key in rawEndpoints.keys) {
      upstreamCanonical[_canonicalRoute(key)] = key;
    }
  }
  final sdkCanonical = <String, String>{
    for (final ep in sdkEndpoints.where(_isOpenApiTrackedRoute))
      _canonicalRoute(ep): ep,
  };
  final missing = <String>[
    for (final entry in upstreamCanonical.entries)
      if (!sdkCanonical.containsKey(entry.key)) entry.value,
  ]..sort();
  final extra = <String>[
    for (final entry in sdkCanonical.entries)
      if (!upstreamCanonical.containsKey(entry.key)) entry.value,
  ]..sort();
  return _SdkParityDiff(missingInSdk: missing, extraInSdk: extra);
}

bool _isOpenApiTrackedRoute(String route) {
  final parts = route.trim().split(RegExp(r'\s+'));
  final path = parts.length > 1 ? parts[1] : parts[0];
  return !path.startsWith('/auth/') && !path.startsWith('/.well-known/');
}

String _canonicalRoute(String route) => route.replaceAll('_path}', '}').trim();

List<String> _diffSnapshots(
  Map<String, Object?> locked,
  Map<String, Object?> live,
) {
  final diffs = <String>[];
  if (locked['api_version'] != live['api_version']) {
    diffs.add(
      'API version changed: `${locked['api_version']}` -> `${live['api_version']}`',
    );
  }
  _diffMapSection(
    diffs,
    section: 'Endpoint',
    lockedMap: _asMap(locked['endpoints']),
    liveMap: _asMap(live['endpoints']),
    compareDetails: _compareEndpointDetails,
  );
  _diffMapSection(
    diffs,
    section: 'Schema',
    lockedMap: _asMap(locked['schemas']),
    liveMap: _asMap(live['schemas']),
    compareDetails: _compareSchemaDetails,
  );
  return diffs;
}

void _diffMapSection(
  List<String> out, {
  required String section,
  required Map<String, Object?> lockedMap,
  required Map<String, Object?> liveMap,
  required void Function(
    List<String> out,
    String key,
    Map<String, Object?> before,
    Map<String, Object?> after,
  )
  compareDetails,
}) {
  final allKeys = SplayTreeSet<String>()
    ..addAll(lockedMap.keys)
    ..addAll(liveMap.keys);
  for (final key in allKeys) {
    final before = lockedMap[key];
    final after = liveMap[key];
    if (before == null) {
      out.add('$section added upstream: `$key`');
    } else if (after == null) {
      out.add('$section removed upstream: `$key`');
    } else if (before is Map<String, Object?> &&
        after is Map<String, Object?>) {
      compareDetails(out, key, before, after);
    }
  }
}

void _compareEndpointDetails(
  List<String> out,
  String route,
  Map<String, Object?> before,
  Map<String, Object?> after,
) {
  if (before['deprecated'] != after['deprecated']) {
    out.add(
      'Endpoint `$route` deprecated changed: `${before['deprecated']}` -> `${after['deprecated']}`',
    );
  }
  if (before['has_request_body'] != after['has_request_body']) {
    out.add(
      'Endpoint `$route` requestBody changed: `${before['has_request_body']}` -> `${after['has_request_body']}`',
    );
  }
  final paramsBefore = _paramSignatures(before['parameters']);
  final paramsAfter = _paramSignatures(after['parameters']);
  for (final p in paramsAfter.difference(paramsBefore)) {
    out.add('Endpoint `$route` parameter added/changed: `$p`');
  }
  for (final p in paramsBefore.difference(paramsAfter)) {
    out.add('Endpoint `$route` parameter removed/changed: `$p`');
  }
  final respBefore = _stringSet(before['responses']);
  final respAfter = _stringSet(after['responses']);
  if (!respBefore.containsAll(respAfter) ||
      !respAfter.containsAll(respBefore)) {
    out.add(
      'Endpoint `$route` responses changed: `${respBefore.toList()}` -> `${respAfter.toList()}`',
    );
  }
}

void _compareSchemaDetails(
  List<String> out,
  String name,
  Map<String, Object?> before,
  Map<String, Object?> after,
) {
  if (jsonEncode(before) == jsonEncode(after)) return;
  final propsBefore = _asMap(before['properties']);
  final propsAfter = _asMap(after['properties']);
  for (final k in propsAfter.keys.where((k) => !propsBefore.containsKey(k))) {
    out.add('Schema `$name` added property `$k`');
  }
  for (final k in propsBefore.keys.where((k) => !propsAfter.containsKey(k))) {
    out.add('Schema `$name` removed property `$k`');
  }
  for (final k in propsAfter.keys.where(propsBefore.containsKey)) {
    if (jsonEncode(propsBefore[k]) != jsonEncode(propsAfter[k])) {
      out.add(
        'Schema `$name.$k` changed: `${jsonEncode(propsBefore[k])}` -> `${jsonEncode(propsAfter[k])}`',
      );
    }
  }
  if (jsonEncode(before['required']) != jsonEncode(after['required'])) {
    out.add(
      'Schema `$name` required changed: `${before['required']}` -> `${after['required']}`',
    );
  }
  if (jsonEncode(before['enum']) != jsonEncode(after['enum'])) {
    out.add(
      'Schema `$name` enum changed: `${before['enum']}` -> `${after['enum']}`',
    );
  }
}

Set<String> _paramSignatures(Object? raw) {
  final out = SplayTreeSet<String>();
  if (raw is! List<Object?>) return out;
  for (final item in raw) {
    if (item is Map<String, Object?>) {
      out.add('${item['in']}:${item['name']}:req=${item['required']}');
    }
  }
  return out;
}

Set<String> _stringSet(Object? raw) => SplayTreeSet<String>.from(
  raw is List<Object?> ? raw.map((e) => e.toString()) : const <String>[],
);

Map<String, Object?> _asMap(Object? raw) =>
    raw is Map<String, Object?> ? raw : const <String, Object?>{};

String _formatSyncReport({
  List<String> drift = const <String>[],
  required _SdkParityDiff sdkDiff,
}) {
  final buf = StringBuffer()..writeln('## YouVersion OpenAPI Sync Report');
  if (drift.isEmpty && sdkDiff.isClean) {
    buf.writeln('- No upstream OpenAPI drift detected.');
    return buf.toString();
  }
  if (drift.isNotEmpty) {
    buf.writeln('\n### Upstream Spec Drift (${drift.length})');
    for (final line in drift) {
      buf.writeln('- $line');
    }
  }
  if (sdkDiff.missingInSdk.isNotEmpty) {
    buf.writeln(
      '\n### Endpoints Missing in SDK (${sdkDiff.missingInSdk.length})',
    );
    for (final route in sdkDiff.missingInSdk) {
      buf.writeln('- `$route`');
    }
  }
  if (sdkDiff.extraInSdk.isNotEmpty) {
    buf.writeln(
      '\n### Extra SDK Endpoints Not Upstream (${sdkDiff.extraInSdk.length})',
    );
    for (final route in sdkDiff.extraInSdk) {
      buf.writeln('- `$route`');
    }
  }
  return buf.toString();
}
