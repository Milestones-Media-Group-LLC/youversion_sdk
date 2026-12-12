import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

/// Shared dispatch helpers passed to domain-scoped MFE intent registrars.
final class MfeHandlerContext {
  /// Creates an [MfeHandlerContext] wrapping [client] and [bus].
  const MfeHandlerContext({required this.client, required this.bus});

  /// L2 SDK client executing service calls.
  final YouVersionClient client;

  /// Contract bus for handler registration and domain event emission.
  final YouVersionIntentBus bus;

  /// Registers [I] -> [R] inside [client.boundary] fault containment.
  YouVersionIntentSubscription
  bind<I extends YouVersionIntent, R extends YouVersionResult>(
    YouVersionNanoService service,
    String operation,
    Future<R> Function(I intent) action,
  ) => bus.registerIntentHandler<I, R>(
    (intent) => runInBoundary(
      service: service,
      operation: operation,
      action: () => action(intent),
    ),
  );

  /// Executes [action] inside [client.boundary], emitting
  /// [YouVersionServiceFaultEvent] and mapping failures to
  /// [YouVersionFaultException].
  Future<T> runInBoundary<T>({
    required YouVersionNanoService service,
    required String operation,
    required Future<T> Function() action,
  }) async {
    final outcome = await client.execute<T>(
      service: service,
      operation: operation,
      action: action,
    );
    switch (outcome) {
      case YouVersionSuccess<T>(:final value):
        return value;
      case YouVersionFailure<T>(:final exception):
        bus.fireEvent(
          YouVersionServiceFaultEvent(
            serviceId: service.descriptor.id,
            operation: operation,
            code: exception.code,
            message: exception.message,
            statusCode: exception.statusCode,
          ),
        );
        throw YouVersionFaultException(
          code: exception.code,
          message: exception.message,
          statusCode: exception.statusCode,
          cause: exception,
        );
    }
  }

  /// Resolves SDK [YouVersionPageSize] from contract pagination flags.
  YouVersionPageSize? resolvePageSize(bool allPages, int? pageSize) {
    if (allPages) return const YouVersionPageSize.all();
    return pageSize == null ? null : YouVersionPageSize.count(pageSize);
  }

  /// Encodes a typed [YouVersionPage] into a contract [YouVersionPageResult].
  YouVersionPageResult toPage<T>(
    YouVersionPage<T> page,
    Map<String, Object?> Function(T item) encode,
  ) => YouVersionPageResult(
    items: <Map<String, Object?>>[for (final item in page.data) encode(item)],
    nextPageToken: page.nextPageToken,
    totalSize: page.totalSize,
  );

  /// Encodes a typed collection into a contract [YouVersionListResult].
  YouVersionListResult toList<T>(
    Iterable<T> items,
    Map<String, Object?> Function(T item) encode,
  ) => YouVersionListResult(<Map<String, Object?>>[
    for (final item in items) encode(item),
  ]);
}
