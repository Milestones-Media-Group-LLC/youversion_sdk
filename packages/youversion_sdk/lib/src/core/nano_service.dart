import 'package:meta/meta.dart';

import 'json_parsers.dart';
import 'youversion_exception.dart';

/// Current L0 SDK contract schema version checked by [YouVersionServiceRegistry].
const String youVersionSdkContractVersion = '1.0.0';

/// Authentication mode expected by a YouVersion resource group.
enum YouVersionAuthRequirement {
  /// Requires `x-yvp-app-key` header.
  appKeyOnly,

  /// Uses `app_key` query parameter (e.g. font CSS stylesheet requests).
  appKeyQuery,

  /// Supports `x-yvp-app-key` alone or combined with optional `Bearer` token.
  optionalUserBearer,

  /// Requires `x-yvp-app-key` and user-scoped OAuth/JWT `Bearer` token.
  userBearerRequired,

  /// Direct browser/token exchange endpoint accepting app query params or bearer.
  publicOrToken,
}

/// Declarative descriptor identifying an L1 domain nano-service, its semver
/// contract constraint, and the exact REST endpoints it owns.
@immutable
final class YouVersionServiceDescriptor {
  /// Creates a service descriptor.
  YouVersionServiceDescriptor({
    required this.id,
    required this.resourceGroup,
    required this.version,
    this.contractReq = '^1.0.0',
    required this.authRequirement,
    required List<String> endpoints,
    List<String> capabilities = const <String>[],
  }) : endpoints = List<String>.unmodifiable(endpoints),
       capabilities = List<String>.unmodifiable(capabilities);

  /// Stable nano-service identifier (e.g. `youversion.service.bibles`).
  final String id;

  /// Canonical OpenAPI resource group tag (e.g. `bibles`, `audio bibles`).
  final String resourceGroup;

  /// Implementation version of this nano-service.
  final String version;

  /// SemVer constraint required against [youVersionSdkContractVersion].
  final String contractReq;

  /// Primary authentication requirement for this domain.
  final YouVersionAuthRequirement authRequirement;

  /// Exact `"METHOD /path"` endpoints implemented by this nano-service.
  final List<String> endpoints;

  /// Descriptive capabilities exposed by this nano-service.
  final List<String> capabilities;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionServiceDescriptor &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          resourceGroup == other.resourceGroup &&
          version == other.version &&
          contractReq == other.contractReq &&
          authRequirement == other.authRequirement &&
          listEquals(endpoints, other.endpoints) &&
          listEquals(capabilities, other.capabilities);

  @override
  int get hashCode => Object.hash(
    id,
    resourceGroup,
    version,
    contractReq,
    authRequirement,
    hashList(endpoints),
    hashList(capabilities),
  );
}

/// Marker contract implemented by every L1 domain nano-service.
abstract interface class YouVersionNanoService {
  /// Descriptor declaring this service's ID, contract requirement, and routes.
  YouVersionServiceDescriptor get descriptor;
}

/// Diagnostic event emitted when [YouVersionServiceBoundary.run] traps a fault.
@immutable
final class YouVersionServiceDiagnostic {
  /// Creates a diagnostic record.
  const YouVersionServiceDiagnostic({
    required this.serviceId,
    required this.operation,
    required this.exception,
    required this.timestamp,
  });

  /// Identifier of the nano-service where the fault occurred.
  final String serviceId;

  /// Operation name passed to [YouVersionServiceBoundary.run].
  final String operation;

  /// Normalized API exception describing the fault.
  final YouVersionApiException exception;

  /// UTC timestamp when the fault was captured.
  final DateTime timestamp;
}

/// Exhaustive outcome union returned by [YouVersionServiceBoundary.run].
sealed class YouVersionOutcome<T> {
  const YouVersionOutcome();
}

/// Successful execution result wrapped by [YouVersionServiceBoundary].
@immutable
final class YouVersionSuccess<T> extends YouVersionOutcome<T> {
  /// Creates a successful outcome containing [value].
  const YouVersionSuccess(this.value);

  /// Produced domain value.
  final T value;
}

/// Isolated failure captured by [YouVersionServiceBoundary].
@immutable
final class YouVersionFailure<T> extends YouVersionOutcome<T> {
  /// Creates a failure outcome wrapping [exception].
  const YouVersionFailure(this.exception);

  /// Structured exception captured by the boundary.
  final YouVersionApiException exception;
}

/// Fault-containment boundary executing L1 nano-service calls and translating
/// unexpected exceptions into [YouVersionFailure] without crashing siblings.
final class YouVersionServiceBoundary {
  /// Creates a service boundary with an optional diagnostic callback.
  YouVersionServiceBoundary({this.onDiagnostic, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Optional observer invoked whenever a call fails inside [run].
  final void Function(YouVersionServiceDiagnostic diagnostic)? onDiagnostic;
  final DateTime Function() _clock;

  /// Runs [action] inside a fault-containing boundary, returning either
  /// [YouVersionSuccess] or [YouVersionFailure].
  Future<YouVersionOutcome<T>> run<T>({
    required String serviceId,
    required String operation,
    required Future<T> Function() action,
  }) async {
    try {
      final value = await action();
      return YouVersionSuccess<T>(value);
    } on YouVersionApiException catch (err) {
      onDiagnostic?.call(
        YouVersionServiceDiagnostic(
          serviceId: serviceId,
          operation: operation,
          exception: err,
          timestamp: _clock().toUtc(),
        ),
      );
      return YouVersionFailure<T>(err);
    } on FormatException catch (err) {
      final wrapped = YouVersionApiException(
        code: 'decoding_error',
        message: err.message,
        kind: YouVersionErrorKind.decoding,
        cause: err,
      );
      onDiagnostic?.call(
        YouVersionServiceDiagnostic(
          serviceId: serviceId,
          operation: operation,
          exception: wrapped,
          timestamp: _clock().toUtc(),
        ),
      );
      return YouVersionFailure<T>(wrapped);
    } on Object catch (err) {
      final wrapped = YouVersionApiException(
        code: 'service_boundary_error',
        message: err.toString(),
        kind: YouVersionErrorKind.unknown,
        cause: err,
      );
      onDiagnostic?.call(
        YouVersionServiceDiagnostic(
          serviceId: serviceId,
          operation: operation,
          exception: wrapped,
          timestamp: _clock().toUtc(),
        ),
      );
      return YouVersionFailure<T>(wrapped);
    }
  }
}

/// Validates semver contract compatibility and indexes registered L1
/// nano-services deterministically.
final class YouVersionServiceRegistry {
  /// Creates a registry and validates every service's uniqueness and contract.
  YouVersionServiceRegistry(
    Iterable<YouVersionNanoService> services, {
    this.contractVersion = youVersionSdkContractVersion,
  }) {
    final sorted = services.toList()
      ..sort((a, b) => a.descriptor.id.compareTo(b.descriptor.id));
    for (final service in sorted) {
      register(service);
    }
  }

  /// Active L0 contract version checked against each service's `contractReq`.
  final String contractVersion;

  final Map<String, YouVersionNanoService> _byId =
      <String, YouVersionNanoService>{};
  final Map<Type, YouVersionNanoService> _byType =
      <Type, YouVersionNanoService>{};

  /// Registers [service] after verifying unique ID and semver compatibility.
  void register(YouVersionNanoService service) {
    final desc = service.descriptor;
    if (_byId.containsKey(desc.id)) {
      throw StateError('Duplicate nano-service ID "${desc.id}".');
    }
    if (!contractVersionSatisfies(desc.contractReq, contractVersion)) {
      throw StateError(
        'Nano-service "${desc.id}" requires contract "${desc.contractReq}" '
        'which is incompatible with "$contractVersion".',
      );
    }
    _byId[desc.id] = service;
    _byType[service.runtimeType] = service;
  }

  /// Registered descriptors sorted deterministically by [YouVersionServiceDescriptor.id].
  List<YouVersionServiceDescriptor> get descriptors {
    final list = <YouVersionServiceDescriptor>[
      for (final svc in _byId.values) svc.descriptor,
    ]..sort((a, b) => a.id.compareTo(b.id));
    return List<YouVersionServiceDescriptor>.unmodifiable(list);
  }

  /// All registered service instances in deterministic ID order.
  List<YouVersionNanoService> get services =>
      List<YouVersionNanoService>.unmodifiable(
        descriptors.map((d) => _byId[d.id]!),
      );

  /// Looks up a service by its descriptor [id].
  YouVersionNanoService? byId(String id) => _byId[id];

  /// Looks up a registered nano-service by runtime or interface type [S].
  S? maybeGet<S extends YouVersionNanoService>() {
    final exact = _byType[S];
    if (exact is S) return exact;
    for (final service in _byId.values) {
      if (service is S) return service;
    }
    return null;
  }

  /// Looks up a registered nano-service of type [S], throwing if absent.
  S get<S extends YouVersionNanoService>() {
    final found = maybeGet<S>();
    if (found == null) {
      throw StateError('No nano-service registered for type $S.');
    }
    return found;
  }

  /// Evaluates `^M.m.p`, `>=M.m.p`, or exact `M.m.p` semver compatibility.
  static bool contractVersionSatisfies(String requirement, String actual) {
    final req = requirement.trim();
    final actualTuple = _parseSemver(actual.trim());
    if (actualTuple == null) return false;

    if (req.startsWith('^')) {
      final minTuple = _parseSemver(req.substring(1).trim());
      if (minTuple == null) return false;
      if (_compareSemver(actualTuple, minTuple) < 0) return false;
      if (minTuple.$1 > 0) {
        return actualTuple.$1 == minTuple.$1;
      }
      return actualTuple.$1 == 0 && actualTuple.$2 == minTuple.$2;
    }
    if (req.startsWith('>=')) {
      final minTuple = _parseSemver(req.substring(2).trim());
      if (minTuple == null) return false;
      return _compareSemver(actualTuple, minTuple) >= 0;
    }
    final exactTuple = _parseSemver(req);
    if (exactTuple == null) return false;
    return _compareSemver(actualTuple, exactTuple) == 0;
  }

  static (int, int, int)? _parseSemver(String raw) {
    final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)$').firstMatch(raw);
    if (match == null) return null;
    return (
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  static int _compareSemver((int, int, int) a, (int, int, int) b) {
    if (a.$1 != b.$1) return a.$1.compareTo(b.$1);
    if (a.$2 != b.$2) return a.$2.compareTo(b.$2);
    return a.$3.compareTo(b.$3);
  }
}
