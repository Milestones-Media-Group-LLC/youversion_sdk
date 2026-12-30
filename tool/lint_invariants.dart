import 'dart:io';

part 'src/barberism_check.dart';

void main() {
  final root = Directory.current;
  final violations = <String>[];

  _checkPureDartImports(root, violations);
  _checkCorePurity(root, violations);
  _checkServiceIsolation(root, violations);
  _checkSealedContracts(root, violations);
  _checkContractPurity(root, violations);
  _checkVersionParity(root, violations);
  _checkScratchHygiene(root, violations);
  _checkBarberism(root, violations);

  if (violations.isNotEmpty) {
    stderr.writeln(
      'Invariant check failed with ${violations.length} violation(s):',
    );
    for (final v in violations) {
      stderr.writeln('  - $v');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln(
    'All architectural invariants (INV-01..INV-08) passed cleanly.',
  );
}

void _checkPureDartImports(Directory root, List<String> out) {
  for (final dirName in const ['contracts', 'packages', 'tool']) {
    _scanDartFiles(Directory('${root.path}/$dirName'), (file, content) {
      for (final uri in _extractImportUris(content)) {
        if (uri.startsWith('package:flutter') || uri == 'dart:ui') {
          out.add('INV-01 (${_rel(root, file)}): forbidden UI import "$uri".');
        }
      }
    });
  }
}

void _checkCorePurity(Directory root, List<String> out) {
  _scanDartFiles(
    Directory('${root.path}/packages/youversion_platform_sdk/lib/src/core'),
    (file, content) {
      for (final uri in _extractImportUris(content)) {
        final badPackage =
            uri.startsWith('package:youversion_platform_sdk/') &&
            uri != 'package:youversion_platform_sdk/core.dart';
        if (uri.contains('services/') ||
            uri.contains('client/') ||
            badPackage) {
          out.add(
            'INV-02 (${_rel(root, file)}): L0 core cannot import "$uri".',
          );
        }
      }
    },
  );
}

void _checkServiceIsolation(Directory root, List<String> out) {
  final servicesDir = Directory(
    '${root.path}/packages/youversion_platform_sdk/lib/src/services',
  );
  if (!servicesDir.existsSync()) return;
  for (final domainDir in servicesDir.listSync().whereType<Directory>()) {
    _checkDomainDirectory(root, domainDir, out);
  }
}

void _checkDomainDirectory(
  Directory root,
  Directory domainDir,
  List<String> out,
) {
  final domain = _baseName(domainDir.path);
  _scanDartFiles(domainDir, (file, content) {
    for (final uri in _extractImportUris(content)) {
      _validateServiceImport(root, file, domain, uri, out);
    }
  });
}

void _validateServiceImport(
  Directory root,
  File file,
  String domain,
  String uri,
  List<String> out,
) {
  final rel = _rel(root, file);
  if (uri.contains('/client/') ||
      uri == 'package:youversion_platform_sdk/youversion_platform_sdk.dart') {
    out.add('INV-03 ($rel): L1 service "$domain" cannot import client "$uri".');
  }
  if (uri.startsWith('../') && !uri.startsWith('../../core/')) {
    final segments = uri.split('/');
    final target = segments.length > 1 ? segments[1] : '';
    if (target.isNotEmpty && target != domain) {
      out.add('INV-03 ($rel): L1 service "$domain" cannot import "$uri".');
    }
  }
  if (uri.startsWith('package:youversion_platform_sdk/') &&
      uri != 'package:youversion_platform_sdk/core.dart' &&
      uri != 'package:youversion_platform_sdk/$domain.dart') {
    out.add('INV-03 ($rel): L1 service "$domain" cannot import "$uri".');
  }
}

void _checkSealedContracts(Directory root, List<String> out) {
  _checkSealedRootsInDir(root, 'contracts/youversion_contract/lib', const {
    'YouVersionIntent',
    'YouVersionResult',
    'YouVersionEvent',
    'YouVersionResolution',
  }, out);
  _checkSealedRootsInDir(root, 'packages/youversion_platform_sdk/lib', const {
    'YouVersionApiException',
    'YouVersionOutcome',
    'YouVersionPageSize',
    'DataExchangeApprovalResponse',
    'DataExchangeCallbackResult',
    'YouVersionAuthCallbackResult',
    'YouVersionIdTokenValidationResult',
  }, out);
}

void _checkSealedRootsInDir(
  Directory root,
  String relativeDir,
  Set<String> roots,
  List<String> out,
) {
  final classDecl = RegExp(
    r'^(?:[a-z]+\s+)*class\s+([A-Za-z0-9_]+)(?:<[^>]+>)?'
    r'(?:\s+extends\s+([A-Za-z0-9_]+)(?:<[^>]+>)?)?'
    r'(?:\s+implements\s+([A-Za-z0-9_<>,\s]+))?',
    multiLine: true,
  );
  final files = <File, String>{};
  final sealedNames = <String>{};
  _scanDartFiles(Directory('${root.path}/$relativeDir'), (file, content) {
    files[file] = content;
    for (final match in classDecl.allMatches(content)) {
      final line = _lineAtOffset(content, match.start);
      if (RegExp(r'\bsealed\s+class\b').hasMatch(line)) {
        sealedNames.add(match.group(1)!);
      }
    }
  });
  for (final entry in files.entries) {
    _validateSealedFile(
      root,
      entry.key,
      entry.value,
      roots,
      sealedNames,
      classDecl,
      out,
    );
  }
}

void _validateSealedFile(
  Directory root,
  File file,
  String content,
  Set<String> roots,
  Set<String> sealedNames,
  RegExp classDecl,
  List<String> out,
) {
  final allRoots = {...roots, ...sealedNames};
  for (final match in classDecl.allMatches(content)) {
    final name = match.group(1)!;
    final sup = match.group(2);
    final impls =
        match.group(3)?.split(',').map((s) => s.split('<').first.trim()) ??
        const [];
    final isMember =
        roots.contains(name) ||
        (sup != null && allRoots.contains(sup)) ||
        impls.any(allRoots.contains);
    if (!isMember) continue;
    final header = _headerAtOffset(content, match.start);
    if (!RegExp(r'\b(sealed|final)\s+class\b').hasMatch(header)) {
      out.add('INV-04 (${_rel(root, file)}): "$name" must be sealed or final.');
    }
  }
}

void _checkContractPurity(Directory root, List<String> out) {
  _scanDartFiles(Directory('${root.path}/contracts/youversion_contract'), (
    file,
    content,
  ) {
    for (final uri in _extractImportUris(content)) {
      final forbidden =
          uri.startsWith('package:http/') ||
          uri.startsWith('package:youversion_platform_sdk/') ||
          uri.startsWith('package:youversion_mfe_bridge/') ||
          uri.startsWith('package:flutter') ||
          uri == 'dart:ui';
      if (forbidden) {
        out.add(
          'INV-05 (${_rel(root, file)}): pure contract cannot import "$uri".',
        );
      }
    }
  });
}

void _checkVersionParity(Directory root, List<String> out) {
  final versionFile = File('${root.path}/VERSION');
  if (!versionFile.existsSync()) {
    out.add('INV-06: missing root VERSION file.');
  } else {
    final expected = versionFile.readAsStringSync().trim();
    final pubspecs = [
      File('${root.path}/pubspec.yaml'),
      ..._findPubspecs(Directory('${root.path}/contracts')),
      ..._findPubspecs(Directory('${root.path}/packages')),
    ];
    for (final pubspec in pubspecs) {
      _checkSinglePubspecVersion(root, pubspec, expected, out);
    }
  }
  for (final legacy in const ['lib', 'test']) {
    final full = '${root.path}/$legacy';
    if (Directory(full).existsSync() || File(full).existsSync()) {
      out.add('INV-06: forbidden root directory "$legacy" exists.');
    }
  }
}

void _checkSinglePubspecVersion(
  Directory root,
  File pubspec,
  String expected,
  List<String> out,
) {
  if (!pubspec.existsSync()) {
    out.add('INV-06: missing ${_rel(root, pubspec)}.');
    return;
  }
  final match = RegExp(
    r'^version:\s*([^\s#]+)',
    multiLine: true,
  ).firstMatch(pubspec.readAsStringSync());
  final actual = match?.group(1)?.replaceAll("'", '').replaceAll('"', '');
  if (actual != expected) {
    out.add(
      'INV-06 (${_rel(root, pubspec)}): "$actual" != VERSION "$expected".',
    );
  }
}

void _checkScratchHygiene(Directory root, List<String> out) {
  for (final entity in root.listSync(followLinks: false)) {
    final name = _baseName(entity.path);
    if (name.contains('scratch') && name != '.scratch') {
      out.add('INV-07: move scratch artifact "$name" into .scratch/.');
    }
  }
}

void _scanDartFiles(
  Directory dir,
  void Function(File file, String content) visitor,
) {
  if (!dir.existsSync()) return;
  final entries = dir.listSync(recursive: true, followLinks: false)
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final entity in entries) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final norm = entity.path.replaceAll('\\', '/');
    if (norm.contains('/.dart_tool/') || norm.contains('/build/')) continue;
    visitor(entity, entity.readAsStringSync());
  }
}

List<String> _extractImportUris(String content) => <String>[
  for (final m in RegExp(
    r'''(?:import|export)\s+['"]([^'"]+)['"]''',
  ).allMatches(content))
    if (m.group(1) != null) m.group(1)!,
];

List<File> _findPubspecs(Directory dir) {
  if (!dir.existsSync()) return const <File>[];
  return [
    for (final entry in dir.listSync(followLinks: false))
      if (entry is Directory && File('${entry.path}/pubspec.yaml').existsSync())
        File('${entry.path}/pubspec.yaml'),
  ]..sort((a, b) => a.path.compareTo(b.path));
}

String _lineAtOffset(String content, int offset) {
  final start = content.lastIndexOf('\n', offset);
  final end = content.indexOf('\n', offset);
  return content.substring(
    start == -1 ? 0 : start + 1,
    end == -1 ? content.length : end,
  );
}

String _headerAtOffset(String content, int offset) {
  final brace = content.indexOf('{', offset);
  return content.substring(offset, brace == -1 ? content.length : brace);
}

String _baseName(String path) {
  final norm = path.replaceAll('\\', '/');
  final idx = norm.lastIndexOf('/');
  return idx == -1 ? norm : norm.substring(idx + 1);
}

String _rel(Directory root, FileSystemEntity entity) {
  final rootPath = root.path.endsWith('/') ? root.path : '${root.path}/';
  return entity.path.startsWith(rootPath)
      ? entity.path.substring(rootPath.length)
      : entity.path;
}
