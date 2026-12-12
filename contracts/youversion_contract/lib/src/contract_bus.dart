part of '../youversion_contract.dart';

/// Exhaustive sealed root for all cross-MFE YouVersion results.
sealed class YouVersionResult {
  const YouVersionResult();
}

/// Single JSON object payload returned by an intent handler.
@immutable
final class YouVersionJsonResult extends YouVersionResult {
  /// Creates a JSON object result.
  YouVersionJsonResult(Map<String, Object?> data)
    : data = Map<String, Object?>.unmodifiable(data);

  final Map<String, Object?> data;
}

/// Collection of serialized JSON objects returned by an intent handler.
@immutable
final class YouVersionListResult extends YouVersionResult {
  /// Creates a list result.
  YouVersionListResult(List<Map<String, Object?>> items)
    : items = List<Map<String, Object?>>.unmodifiable(items);

  final List<Map<String, Object?>> items;
}

/// Paginated list of serialized JSON objects returned by an intent handler.
@immutable
final class YouVersionPageResult extends YouVersionResult {
  /// Creates a paginated result.
  YouVersionPageResult({
    required List<Map<String, Object?>> items,
    this.nextPageToken,
    this.totalSize,
  }) : items = List<Map<String, Object?>>.unmodifiable(items);

  final List<Map<String, Object?>> items;
  final String? nextPageToken;
  final int? totalSize;
}

/// Plain text or CSS stylesheet result returned by an intent handler.
@immutable
final class YouVersionTextResult extends YouVersionResult {
  /// Creates a text result.
  const YouVersionTextResult(this.text, {this.contentType = 'text/plain'});

  final String text;
  final String contentType;
}

/// Empty success result (e.g. HTTP 204 Delete).
@immutable
final class YouVersionEmptyResult extends YouVersionResult {
  /// Creates an empty result.
  const YouVersionEmptyResult();
}

/// Exhaustive sealed root for asynchronous domain events emitted on the bus.
sealed class YouVersionEvent {
  const YouVersionEvent();
}

/// Emitted after a write/mutation operation succeeds (`highlight`, `note`,
/// `data_exchange_token`).
@immutable
final class YouVersionResourceMutatedEvent extends YouVersionEvent {
  /// Creates a resource mutation event.
  const YouVersionResourceMutatedEvent({
    required this.resourceType,
    required this.operation,
    this.resourceId,
  });

  final String resourceType;
  final String operation;
  final String? resourceId;
}

/// Emitted when a nano-service boundary captures a fault during bus dispatch.
@immutable
final class YouVersionServiceFaultEvent extends YouVersionEvent {
  /// Creates a fault telemetry event.
  const YouVersionServiceFaultEvent({
    required this.serviceId,
    required this.operation,
    required this.code,
    required this.message,
    this.statusCode,
  });

  final String serviceId;
  final String operation;
  final String code;
  final String message;
  final int? statusCode;
}

/// Pure-Dart fault exception thrown inside intent handlers to transmit
/// structured status codes and error codes across [YouVersionIntentBus].
@immutable
final class YouVersionFaultException implements Exception {
  /// Creates a structured bus fault exception.
  const YouVersionFaultException({
    required this.code,
    required this.message,
    this.statusCode,
    this.cause,
  });

  final String code;
  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() =>
      'YouVersionFaultException(statusCode=$statusCode, code=$code: $message)';
}

/// Exhaustive resolution returned by [YouVersionIntentBus.dispatch].
sealed class YouVersionResolution<R extends YouVersionResult> {
  const YouVersionResolution();
}

/// Completed intent resolution containing typed [result].
@immutable
final class YouVersionCompleted<R extends YouVersionResult>
    extends YouVersionResolution<R> {
  /// Creates a completed resolution.
  const YouVersionCompleted(this.result);

  final R result;
}

/// Fault-contained intent failure returned without throwing to callers.
@immutable
final class YouVersionFaulted<R extends YouVersionResult>
    extends YouVersionResolution<R> {
  /// Creates a faulted resolution.
  const YouVersionFaulted({
    required this.code,
    required this.message,
    this.statusCode,
    this.cause,
  });

  final String code;
  final String message;
  final int? statusCode;
  final Object? cause;
}

/// Cancellation handle returned when registering an intent handler.
abstract interface class YouVersionIntentSubscription {
  /// Removes the registered handler from the bus.
  void cancel();
}

/// Typed intent/event contract bus decoupling feature MFEs from HTTP/SDK code.
abstract interface class YouVersionIntentBus {
  /// Registers an async handler for intent type [I] returning [R].
  YouVersionIntentSubscription registerIntentHandler<
    I extends YouVersionIntent,
    R extends YouVersionResult
  >(Future<R> Function(I intent) handler);

  /// Dispatches [intent] and returns either [YouVersionCompleted] or
  /// [YouVersionFaulted].
  Future<YouVersionResolution<R>> dispatch<
    I extends YouVersionIntent,
    R extends YouVersionResult
  >(I intent, {Duration? timeout});

  /// Subscribes to broadcast events of type [E].
  Stream<E> on<E extends YouVersionEvent>();

  /// Broadcasts an event to listeners.
  void fireEvent(YouVersionEvent event);

  /// Releases bus streams and registered handlers.
  Future<void> dispose();
}

/// Default in-memory [YouVersionIntentBus] implementation.
final class InMemoryYouVersionIntentBus implements YouVersionIntentBus {
  final Map<Type, Future<YouVersionResult> Function(YouVersionIntent)>
  _handlers = <Type, Future<YouVersionResult> Function(YouVersionIntent)>{};
  final StreamController<YouVersionEvent> _events =
      StreamController<YouVersionEvent>.broadcast();

  bool _disposed = false;

  @override
  YouVersionIntentSubscription registerIntentHandler<
    I extends YouVersionIntent,
    R extends YouVersionResult
  >(Future<R> Function(I intent) handler) {
    if (_disposed) {
      throw StateError('Cannot register handler on a disposed bus.');
    }
    Future<YouVersionResult> wrapper(YouVersionIntent intent) =>
        handler(intent as I);
    _handlers[I] = wrapper;
    return _Subscription(() {
      if (identical(_handlers[I], wrapper)) {
        _handlers.remove(I);
      }
    });
  }

  @override
  Future<YouVersionResolution<R>> dispatch<
    I extends YouVersionIntent,
    R extends YouVersionResult
  >(I intent, {Duration? timeout}) async {
    if (_disposed) {
      return YouVersionFaulted<R>(
        code: 'bus_disposed',
        message: 'Cannot dispatch ${intent.runtimeType} on a disposed bus.',
      );
    }
    final handler = _handlers[intent.runtimeType];
    if (handler == null) {
      return YouVersionFaulted<R>(
        code: 'unhandled_intent',
        message: 'No handler registered for ${intent.runtimeType}.',
      );
    }
    try {
      final future = handler(intent);
      final rawResult = timeout == null
          ? await future
          : await future.timeout(timeout);
      return YouVersionCompleted<R>(rawResult as R);
    } on TimeoutException catch (err) {
      return YouVersionFaulted<R>(
        code: 'timeout',
        message: 'Intent ${intent.runtimeType} timed out.',
        cause: err,
      );
    } on YouVersionFaultException catch (err) {
      return YouVersionFaulted<R>(
        code: err.code,
        message: err.message,
        statusCode: err.statusCode,
        cause: err.cause ?? err,
      );
    } on Object catch (err) {
      return YouVersionFaulted<R>(
        code: 'handler_error',
        message: err.toString(),
        cause: err,
      );
    }
  }

  @override
  Stream<E> on<E extends YouVersionEvent>() =>
      _events.stream.where((event) => event is E).cast<E>();

  @override
  void fireEvent(YouVersionEvent event) {
    if (!_disposed && !_events.isClosed) {
      _events.add(event);
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _handlers.clear();
    await _events.close();
  }
}

final class _Subscription implements YouVersionIntentSubscription {
  _Subscription(this._onCancel);

  final void Function() _onCancel;
  bool _cancelled = false;

  @override
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _onCancel();
  }
}
