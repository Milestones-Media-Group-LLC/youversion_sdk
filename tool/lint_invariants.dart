import 'dart:io';

void main() {
  final root = Directory.current;
  final violations = <String>[];

  // INV-01: Pure Dart everywhere (zero Flutter / dart:ui imports).
  for (final dirName in const ['contracts', 'packages', 'tool']) {
    _scanDartFiles(Directory('${root.path}/$dirName'), (file, content) {
      for (final uri in _extractImportUris(content)) {
        if (uri.startsWith('package:flutter') || uri == 'dart:ui') {
          violations.add(
            'INV-01 (${_rel(root, file)}): forbidden UI import "$uri".',
          );
        }
      }
    });
  }

  // INV-02: L0 Core purity (src/core/** never imports src/services/ or src/client/).
  _scanDartFiles(
    Directory('${root.path}/packages/youversion_sdk/lib/src/core'),
    (file, content) {
      for (final uri in _extractImportUris(content)) {
        if (uri.contains('services/') ||
            uri.contains('client/') ||
            (uri.startsWith('package:youversion_sdk/') &&
                uri != 'package:youversion_sdk/core.dart')) {
          violations.add(
            'INV-02 (${_rel(root, file)}): L0 core must not import "$uri".',
          );
        }
      }
    },
  );

  // INV-03: Strict L1 Nano-Service isolation (zero sibling domain or L2 client imports).
  final servicesRoot = Directory(
    '${root.path}/packages/youversion_sdk/lib/src/services',
  );
  if (servicesRoot.existsSync()) {
    for (final domainDir in servicesRoot.listSync().whereType<Directory>()) {
      final domainName = _baseName(domainDir.path);
      _scanDartFiles(domainDir, (file, content) {
        for (final uri in _extractImportUris(content)) {
          if (uri.contains('/client/') ||
              uri == 'package:youversion_sdk/youversion_sdk.dart') {
            violations.add(
              'INV-03 (${_rel(root, file)}): L1 service "$domainName" must not import L2 client "$uri".',
            );
          }
          if (uri.startsWith('../') && !uri.startsWith('../../core/')) {
            final segments = uri.split('/');
            final targetDomain = segments.length > 1 ? segments[1] : '';
            if (targetDomain.isNotEmpty && targetDomain != domainName) {
              violations.add(
                'INV-03 (${_rel(root, file)}): L1 service "$domainName" must not import sibling "$uri".',
              );
            }
          }
          if (uri.startsWith('package:youversion_sdk/') &&
              uri != 'package:youversion_sdk/core.dart' &&
              uri != 'package:youversion_sdk/$domainName.dart') {
            violations.add(
              'INV-03 (${_rel(root, file)}): L1 service "$domainName" must not import sibling package entrypoint "$uri".',
            );
          }
        }
      });
    }
  }

  // INV-04: Exhaustive sealed contract hierarchies in contracts/youversion_contract/lib/.
  final contractRoots = <String>{
    'YouVersionIntent',
    'YouVersionResult',
    'YouVersionEvent',
    'YouVersionResolution',
  };
  final classDeclRegex = RegExp(
    r'^(?:[a-z]+\s+)*class\s+([A-Za-z0-9_]+)(?:<[^>]+>)?(?:\s+extends\s+([A-Za-z0-9_]+))?(?:\s+implements\s+([A-Za-z0-9_,\s]+))?',
    multiLine: true,
  );
  _scanDartFiles(Directory('${root.path}/contracts/youversion_contract/lib'), (
    file,
    content,
  ) {
    final sealedNames = <String>{};
    for (final match in classDeclRegex.allMatches(content)) {
      final line = _lineAtOffset(content, match.start);
      if (RegExp(r'\bsealed\s+class\b').hasMatch(line)) {
        sealedNames.add(match.group(1)!);
      }
    }
    for (final match in classDeclRegex.allMatches(content)) {
      final fullHeader = _headerAtOffset(content, match.start);
      final className = match.group(1)!;
      final superName = match.group(2);
      final implList =
          match
              .group(3)
              ?.split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList() ??
          const <String>[];
      final isContractMember =
          contractRoots.contains(className) ||
          (superName != null &&
              (contractRoots.contains(superName) ||
                  sealedNames.contains(superName))) ||
          implList.any(
            (name) =>
                contractRoots.contains(name) || sealedNames.contains(name),
          );
      if (isContractMember &&
          !RegExp(r'\b(sealed|final)\s+class\b').hasMatch(fullHeader)) {
        violations.add(
          'INV-04 (${_rel(root, file)}): contract class "$className" must be sealed or final.',
        );
      }
    }
  });

  // INV-05: Contract purity (contracts/youversion_contract/ never imports http, sdk, bridge, or flutter).
  _scanDartFiles(Directory('${root.path}/contracts/youversion_contract'), (
    file,
    content,
  ) {
    for (final uri in _extractImportUris(content)) {
      if (uri.startsWith('package:http/') ||
          uri.startsWith('package:youversion_sdk/') ||
          uri.startsWith('package:youversion_mfe_bridge/') ||
          uri.startsWith('package:flutter') ||
          uri == 'dart:ui') {
        violations.add(
          'INV-05 (${_rel(root, file)}): pure contract must not import "$uri".',
        );
      }
    }
  });

  // INV-06: Workspace & VERSION parity; no legacy root lib/ or test/.
  final versionFile = File('${root.path}/VERSION');
  if (!versionFile.existsSync()) {
    violations.add('INV-06: missing root VERSION file.');
  } else {
    final expectedVersion = versionFile.readAsStringSync().trim();
    final pubspecs = <File>[
      File('${root.path}/pubspec.yaml'),
      ..._findPubspecs(Directory('${root.path}/contracts')),
      ..._findPubspecs(Directory('${root.path}/packages')),
    ];
    for (final pubspec in pubspecs) {
      if (!pubspec.existsSync()) {
        violations.add('INV-06: missing ${_rel(root, pubspec)}.');
        continue;
      }
      final content = pubspec.readAsStringSync();
      final versionMatch = RegExp(
        r"^version:\s*([^\s#]+)",
        multiLine: true,
      ).firstMatch(content);
      final actual = versionMatch
          ?.group(1)
          ?.replaceAll("'", '')
          .replaceAll('"', '');
      if (actual != expectedVersion) {
        violations.add(
          'INV-06 (${_rel(root, pubspec)}): version "$actual" != VERSION "$expectedVersion".',
        );
      }
    }
  }
  for (final legacy in const ['lib', 'test']) {
    final full = '${root.path}/$legacy';
    if (Directory(full).existsSync() || File(full).existsSync()) {
      violations.add('INV-06: forbidden root artifact "$legacy" exists.');
    }
  }

  // INV-07: No scratch files in root, packages, contracts, or tool.
  for (final entity in root.listSync(followLinks: false)) {
    final name = _baseName(entity.path);
    if (name.contains('scratch') && name != '.scratch') {
      violations.add('INV-07: move scratch artifact "$name" into .scratch/.');
    }
  }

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
    'All architectural invariants (INV-01..INV-07) passed cleanly.',
  );
}

void _scanDartFiles(
  Directory dir,
  void Function(File file, String content) visitor,
) {
  if (!dir.existsSync()) return;
  final entries = dir.listSync(recursive: true, followLinks: false)
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final entity in entries) {
    if (entity is File && entity.path.endsWith('.dart')) {
      final norm = entity.path.replaceAll('\\', '/');
      if (norm.contains('/.dart_tool/') || norm.contains('/build/')) continue;
      visitor(entity, entity.readAsStringSync());
    }
  }
}

List<String> _extractImportUris(String content) {
  final matches = RegExp(
    r'''(?:import|export)\s+['"]([^'"]+)['"]''',
  ).allMatches(content);
  return <String>[
    for (final m in matches)
      if (m.group(1) != null) m.group(1)!,
  ];
}

List<File> _findPubspecs(Directory dir) {
  if (!dir.existsSync()) return const <File>[];
  final result = <File>[];
  for (final entry in dir.listSync(followLinks: false)) {
    if (entry is Directory) {
      final candidate = File('${entry.path}/pubspec.yaml');
      if (candidate.existsSync()) {
        result.add(candidate);
      }
    }
  }
  result.sort((a, b) => a.path.compareTo(b.path));
  return result;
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
