import 'dart:async';

import 'package:meta/meta.dart';

import '../../core.dart';

/// Recorded invocation observed by [FakeYouVersionController].
@immutable
final class RecordedServiceCall {
  /// Creates a recorded service call entry.
  RecordedServiceCall({
    required this.serviceId,
    required this.operation,
    Map<String, Object?> arguments = const <String, Object?>{},
    required this.timestamp,
  }) : arguments = Map<String, Object?>.unmodifiable(arguments);

  /// Nano-service ID (e.g. `youversion.service.bibles`).
  final String serviceId;

  /// Invoked method name (e.g. `getBible`).
  final String operation;

  /// Unmodifiable snapshot of invocation arguments.
  final Map<String, Object?> arguments;

  /// UTC timestamp when the call started.
  final DateTime timestamp;
}

final class _FailureRule {
  const _FailureRule(this.error, {required this.once});

  final Exception error;
  final bool once;
}

/// Shared call recorder, deterministic paginator, and fault-injection controller
/// backing all 16 in-memory L1 fake services.
final class FakeYouVersionController {
  final List<RecordedServiceCall> _calls = <RecordedServiceCall>[];
  Exception? _nextFailure;
  final Map<String, _FailureRule> _serviceFailures = <String, _FailureRule>{};
  final Map<String, _FailureRule> _operationFailures = <String, _FailureRule>{};

  /// All calls observed since construction or the last [clearCalls] / [reset].
  List<RecordedServiceCall> get calls =>
      List<RecordedServiceCall>.unmodifiable(_calls);

  /// Clears recorded call history without removing configured failure rules.
  void clearCalls() {
    _calls.clear();
  }

  /// Injects a one-shot [error] on the very next call to any fake service.
  void failNext(Exception error) {
    _nextFailure = error;
  }

  /// Injects an [error] for all operations on [serviceId].
  ///
  /// When [once] is `true`, the failure triggers once and clears itself.
  void failService(String serviceId, Exception error, {bool once = false}) {
    _serviceFailures[serviceId] = _FailureRule(error, once: once);
  }

  /// Injects an [error] for a specific [operation] on [serviceId].
  ///
  /// When [once] is `true`, the failure triggers once and clears itself.
  void failOperation(
    String serviceId,
    String operation,
    Exception error, {
    bool once = false,
  }) {
    _operationFailures['$serviceId::$operation'] = _FailureRule(
      error,
      once: once,
    );
  }

  /// Removes all pending failure injections.
  void clearFailures() {
    _nextFailure = null;
    _serviceFailures.clear();
    _operationFailures.clear();
  }

  /// Clears both recorded calls and failure injections.
  void reset() {
    clearCalls();
    clearFailures();
  }

  /// Records a service call, applies injected faults, and runs [action].
  Future<T> trace<T>(
    String serviceId,
    String operation,
    FutureOr<T> Function() action, {
    Map<String, Object?> arguments = const <String, Object?>{},
  }) async {
    _calls.add(
      RecordedServiceCall(
        serviceId: serviceId,
        operation: operation,
        arguments: arguments,
        timestamp: DateTime.now().toUtc(),
      ),
    );
    final injected = _takeFailure(serviceId, operation);
    if (injected != null) throw injected;
    return await action();
  }

  /// Slices [items] deterministically using `offset:<n>` pagination tokens.
  YouVersionPage<T> slicePage<T>(
    List<T> items, {
    int? pageSize,
    String? pageToken,
  }) {
    final start = _parseOffset(pageToken).clamp(0, items.length);
    final limit = pageSize == null || pageSize <= 0
        ? items.length - start
        : pageSize;
    final end = (start + limit).clamp(start, items.length);
    final nextToken = end < items.length ? 'offset:$end' : null;
    return YouVersionPage<T>(
      data: items.sublist(start, end),
      nextPageToken: nextToken,
      totalSize: items.length,
    );
  }

  Exception? _takeFailure(String serviceId, String operation) {
    final next = _nextFailure;
    if (next != null) {
      _nextFailure = null;
      return next;
    }
    final opKey = '$serviceId::$operation';
    final opRule = _operationFailures[opKey];
    if (opRule != null) {
      if (opRule.once) _operationFailures.remove(opKey);
      return opRule.error;
    }
    final svcRule = _serviceFailures[serviceId];
    if (svcRule != null) {
      if (svcRule.once) _serviceFailures.remove(serviceId);
      return svcRule.error;
    }
    return null;
  }

  static int _parseOffset(String? pageToken) {
    if (pageToken == null || !pageToken.startsWith('offset:')) return 0;
    return int.tryParse(pageToken.substring('offset:'.length)) ?? 0;
  }
}
