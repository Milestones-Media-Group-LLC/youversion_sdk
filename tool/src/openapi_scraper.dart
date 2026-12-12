part of '../check_api_sync.dart';

Future<Map<String, Object?>> _fetchLiveSnapshot() async {
  final client = HttpClient();
  try {
    final schemasHtml = await _httpGet(client, '$_docsOrigin/api/~schemas');
    final slugs = _extractApiSlugs(schemasHtml);
    final endpoints = SplayTreeMap<String, Object?>();
    var apiVersion = 'v1';

    for (final slug in slugs) {
      final html = await _httpGet(client, '$_docsOrigin/api/$slug');
      final windowData = _extractWindowData(html, '/api/$slug');
      final extracted = _extractTagOperations(windowData);
      if (extracted.version != null) apiVersion = extracted.version!;
      endpoints.addAll(extracted.operations);
    }

    final schemasData = _extractWindowData(schemasHtml, '/api/~schemas');
    final schemas = _extractComponentSchemas(schemasData);

    return <String, Object?>{
      'source': '$_docsOrigin/api/',
      'api_version': apiVersion,
      'slugs': slugs,
      'endpoints': endpoints,
      'schemas': schemas,
    };
  } finally {
    client.close(force: true);
  }
}

Future<String> _httpGet(HttpClient client, String url) async {
  final req = await client
      .getUrl(Uri.parse(url))
      .timeout(const Duration(seconds: 20));
  req.headers.set(HttpHeaders.userAgentHeader, 'youversion-sdk-sync/0.1');
  req.headers.set(HttpHeaders.acceptHeader, 'text/html');
  final res = await req.close().timeout(const Duration(seconds: 20));
  final body = await utf8.decoder
      .bind(res)
      .join()
      .timeout(const Duration(seconds: 20));
  if (res.statusCode != 200) {
    throw HttpException('HTTP ${res.statusCode} fetching $url');
  }
  return body;
}

List<String> _extractApiSlugs(String html) {
  final found = SplayTreeSet<String>();
  for (final match in RegExp(r'/api/([a-z0-9_-]+)').allMatches(html)) {
    final slug = match.group(1);
    if (slug != null && !slug.startsWith('~')) found.add(slug);
  }
  if (found.isEmpty) {
    throw const FormatException('No /api/<slug> links discovered in ~schemas.');
  }
  return found.toList();
}

Map<String, Object?> _extractWindowData(String html, String context) {
  const marker = 'window.DATA=';
  final startIdx = html.indexOf(marker);
  if (startIdx == -1) {
    throw FormatException('Missing window.DATA payload in $context.');
  }
  final jsonStart = startIdx + marker.length;
  final endIdx = html.indexOf('</script>', jsonStart);
  if (endIdx == -1) {
    throw FormatException('Unterminated window.DATA script tag in $context.');
  }
  final decoded = jsonDecode(html.substring(jsonStart, endIdx));
  if (decoded is! Map<String, Object?>) {
    throw FormatException('Expected window.DATA JSON object in $context.');
  }
  return decoded;
}

({String? version, Map<String, Object?> operations}) _extractTagOperations(
  Map<String, Object?> windowData,
) {
  String? version;
  final opsOut = SplayTreeMap<String, Object?>();
  final queries = windowData['queries'];
  if (queries is! List<Object?>) return (version: null, operations: opsOut);

  for (final item in queries) {
    final schema = _schemaNodeFromQuery(item);
    if (schema == null) continue;
    final rawVer = schema['version'];
    if (rawVer is String && rawVer.isNotEmpty) version = rawVer;
    final tag = schema['tag'];
    if (tag is! Map<String, Object?>) continue;
    final tagName = tag['name']?.toString() ?? '';
    final ops = tag['operations'];
    if (ops is! List<Object?>) continue;
    for (final op in ops) {
      if (op is! Map<String, Object?>) continue;
      final method = op['method']?.toString().toUpperCase() ?? 'GET';
      final path = op['path']?.toString() ?? '';
      opsOut['$method $path'] = _normalizeOperation(tagName, op);
    }
  }
  return (version: version, operations: opsOut);
}

Map<String, Object?> _normalizeOperation(
  String tagName,
  Map<String, Object?> op,
) {
  final params = <Map<String, Object?>>[];
  final rawParams = op['parameters'];
  if (rawParams is List<Object?>) {
    for (final p in rawParams) {
      if (p is! Map<String, Object?>) continue;
      params.add(<String, Object?>{
        'name': p['name']?.toString() ?? '',
        'in': p['in']?.toString() ?? '',
        'required': p['required'] == true,
      });
    }
    params.sort(
      (a, b) => '${a['in']}:${a['name']}'.compareTo('${b['in']}:${b['name']}'),
    );
  }
  final responses = SplayTreeSet<String>();
  final rawResp = op['responses'];
  if (rawResp is List<Object?>) {
    for (final r in rawResp) {
      if (r is Map<String, Object?> && r['statusCode'] != null) {
        responses.add(r['statusCode'].toString());
      }
    }
  }
  return <String, Object?>{
    'tag': tagName,
    'deprecated': op['deprecated'] == true,
    'has_request_body': op['requestBody'] != null,
    'parameters': params,
    'responses': responses.toList(),
  };
}

Map<String, Object?> _extractComponentSchemas(Map<String, Object?> windowData) {
  final out = SplayTreeMap<String, Object?>();
  final queries = windowData['queries'];
  if (queries is! List<Object?>) return out;
  for (final item in queries) {
    final schemaNode = _schemaNodeFromQuery(item);
    final components = schemaNode?['components'];
    if (components is! Map<String, Object?>) continue;
    final list = components['schemas'];
    if (list is! List<Object?>) continue;
    for (final entry in list) {
      if (entry is! Map<String, Object?>) continue;
      final name = entry['name']?.toString();
      final body = entry['schema'];
      if (name == null || body is! Map<String, Object?>) continue;
      out[name] = _normalizeSchema(body);
    }
  }
  return out;
}

Map<String, Object?> _normalizeSchema(Map<String, Object?> schema) {
  final requiredFields = SplayTreeSet<String>();
  final rawReq = schema['required'];
  if (rawReq is List<Object?>) {
    for (final r in rawReq) {
      if (r != null) requiredFields.add(r.toString());
    }
  }
  final propsOut = SplayTreeMap<String, Object?>();
  final rawProps = schema['properties'];
  if (rawProps is Map<String, Object?>) {
    for (final entry in rawProps.entries) {
      final v = entry.value;
      propsOut[entry.key] = v is Map<String, Object?> ? _summarizeProp(v) : v;
    }
  }
  return <String, Object?>{
    if (schema['type'] != null) 'type': schema['type'],
    if (schema['enum'] is List<Object?>)
      'enum': [for (final e in schema['enum'] as List<Object?>) e.toString()],
    if (requiredFields.isNotEmpty) 'required': requiredFields.toList(),
    if (propsOut.isNotEmpty) 'properties': propsOut,
  };
}

Map<String, Object?> _summarizeProp(Map<String, Object?> prop) {
  final items = prop['items'];
  return <String, Object?>{
    if (prop['type'] != null) 'type': prop['type'],
    if (prop['nullable'] == true) 'nullable': true,
    if (prop['enum'] is List<Object?>)
      'enum': [for (final e in prop['enum'] as List<Object?>) e.toString()],
    if (items is Map<String, Object?> && items['type'] != null)
      'items_type': items['type'],
  };
}

Map<String, Object?>? _schemaNodeFromQuery(Object? item) {
  if (item is! Map<String, Object?>) return null;
  final state = item['state'];
  if (state is! Map<String, Object?>) return null;
  final data = state['data'];
  if (data is! Map<String, Object?>) return null;
  final schema = data['schema'];
  return schema is Map<String, Object?> ? schema : null;
}

Set<String> _readSdkDescriptorEndpoints(Directory root) {
  final servicesDir = Directory(
    '${root.path}/packages/youversion_platform_sdk/lib/src/services',
  );
  final found = SplayTreeSet<String>();
  if (!servicesDir.existsSync()) return found;
  final listPattern = RegExp(
    r'endpoints:\s*(?:const\s*<String>)?\[([^\]]+)\]',
    dotAll: true,
  );
  final strPattern = RegExp(r'''['"]([A-Z]+\s+/[^'"]+)['"]''');
  for (final entity in servicesDir.listSync(
    recursive: true,
    followLinks: false,
  )) {
    if (entity is! File || !entity.path.endsWith('_service.dart')) continue;
    final content = entity.readAsStringSync();
    final block = listPattern.firstMatch(content)?.group(1);
    if (block == null) continue;
    for (final m in strPattern.allMatches(block)) {
      found.add(m.group(1)!);
    }
  }
  return found;
}
