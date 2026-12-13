import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

part 'src/api_diff.dart';
part 'src/openapi_scraper.dart';

const String _defaultLockPath =
    '.context/contracts/youversion_openapi.lock.json';
const String _docsOrigin = 'https://developers.youversion.com';

Future<void> main(List<String> args) async {
  final options = _parseArgs(args);
  if (options == null) {
    exitCode = 1;
    return;
  }

  final root = Directory.current;
  final lockFile = File('${root.path}/${options.lockPath}');
  final sdkEndpoints = _readSdkDescriptorEndpoints(root);

  try {
    if (options.offline) {
      await _runOfflineCheck(lockFile, sdkEndpoints, options.reportPath);
      return;
    }
    if (options.writeLock) {
      await _runWriteLock(lockFile, sdkEndpoints);
      return;
    }
    await _runOnlineDiff(lockFile, sdkEndpoints, options.reportPath);
  } on Object catch (err) {
    stderr.writeln('API sync check failed with error: $err');
    exitCode = 1;
  }
}

final class _CliOptions {
  const _CliOptions({
    required this.offline,
    required this.writeLock,
    required this.lockPath,
    required this.reportPath,
  });

  final bool offline;
  final bool writeLock;
  final String lockPath;
  final String? reportPath;
}

_CliOptions? _parseArgs(List<String> args) {
  var offline = false;
  var writeLock = false;
  var lockPath = _defaultLockPath;
  String? reportPath;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--offline') {
      offline = true;
    } else if (arg == '--write-lock') {
      writeLock = true;
    } else if (arg == '--lock-file' && i + 1 < args.length) {
      lockPath = args[++i];
    } else if (arg == '--report-file' && i + 1 < args.length) {
      reportPath = args[++i];
    } else {
      stderr.writeln('Unknown or incomplete argument "$arg".');
      return null;
    }
  }
  if (offline && writeLock) {
    stderr.writeln('Cannot combine --offline and --write-lock.');
    return null;
  }
  return _CliOptions(
    offline: offline,
    writeLock: writeLock,
    lockPath: lockPath,
    reportPath: reportPath,
  );
}

Future<void> _runOfflineCheck(
  File lockFile,
  Set<String> sdkEndpoints,
  String? reportPath,
) async {
  if (!lockFile.existsSync()) {
    stderr.writeln('Missing OpenAPI lockfile at ${lockFile.path}.');
    exitCode = 2;
    return;
  }
  final locked = jsonDecode(lockFile.readAsStringSync());
  if (locked is! Map<String, Object?>) {
    stderr.writeln('Invalid OpenAPI lockfile JSON object.');
    exitCode = 2;
    return;
  }
  final sdkDiff = _diffSdkParity(locked, sdkEndpoints);
  final report = _formatSyncReport(sdkDiff: sdkDiff);
  if (reportPath != null) File(reportPath).writeAsStringSync('$report\n');
  if (!sdkDiff.isClean) {
    stderr.write(report);
    exitCode = 2;
    return;
  }
  final trackedCount = sdkEndpoints.where(_isOpenApiTrackedRoute).length;
  stdout.writeln(
    'OpenAPI lockfile offline parity verified '
    '($trackedCount OpenAPI endpoints synced; '
    '${sdkEndpoints.length} total SDK routes).',
  );
}

Future<void> _runWriteLock(File lockFile, Set<String> sdkEndpoints) async {
  final live = await _fetchLiveSnapshot();
  final sdkDiff = _diffSdkParity(live, sdkEndpoints);
  if (!sdkDiff.isClean) {
    stderr.write(_formatSyncReport(sdkDiff: sdkDiff));
    exitCode = 2;
    return;
  }
  lockFile.parent.createSync(recursive: true);
  const encoder = JsonEncoder.withIndent('  ');
  lockFile.writeAsStringSync('${encoder.convert(live)}\n');
  final endpoints = (live['endpoints'] as Map<String, Object?>).length;
  final schemas = (live['schemas'] as Map<String, Object?>).length;
  stdout.writeln(
    'Wrote ${lockFile.path} ($endpoints endpoints, $schemas schemas).',
  );
}

Future<void> _runOnlineDiff(
  File lockFile,
  Set<String> sdkEndpoints,
  String? reportPath,
) async {
  if (!lockFile.existsSync()) {
    stderr.writeln('Missing lockfile ${lockFile.path}. Run with --write-lock.');
    exitCode = 2;
    return;
  }
  final locked =
      jsonDecode(lockFile.readAsStringSync()) as Map<String, Object?>;
  final live = await _fetchLiveSnapshot();
  final drift = _diffSnapshots(locked, live);
  final sdkDiff = _diffSdkParity(live, sdkEndpoints);
  final hasDrift = drift.isNotEmpty || !sdkDiff.isClean;
  final report = _formatSyncReport(drift: drift, sdkDiff: sdkDiff);
  if (reportPath != null) File(reportPath).writeAsStringSync('$report\n');
  if (hasDrift) {
    stderr.write(report);
    exitCode = 2;
    return;
  }
  final trackedCount = sdkEndpoints.where(_isOpenApiTrackedRoute).length;
  stdout.writeln(
    'Upstream YouVersion OpenAPI schema matches lockfile and SDK '
    '($trackedCount OpenAPI endpoints synced; '
    '${sdkEndpoints.length} total SDK routes).',
  );
}
