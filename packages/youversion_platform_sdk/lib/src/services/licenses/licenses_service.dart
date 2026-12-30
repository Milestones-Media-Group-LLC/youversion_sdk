import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/youversion_transport.dart';
import 'licenses_models.dart';

/// L1 Nano-Service interface covering the Licenses API endpoint.
abstract interface class LicensesNanoService implements YouVersionNanoService {
  /// `GET /v1/licenses` — Retrieves available or agreed content licenses.
  Future<List<License>> listLicenses({
    int? bibleId,
    String? developerId,
    bool? allAvailable,
    String? contentType,
    String? bearerToken,
  });
}

/// Default HTTP implementation of [LicensesNanoService].
final class HttpLicensesNanoService implements LicensesNanoService {
  /// Creates an [HttpLicensesNanoService] bound to a [YouVersionTransport].
  const HttpLicensesNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.licenses',
        resourceGroup: 'licenses',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.optionalUserBearer,
        endpoints: const <String>['GET /v1/licenses'],
        capabilities: const <String>['list_licenses'],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<List<License>> listLicenses({
    int? bibleId,
    String? developerId,
    bool? allAvailable,
    String? contentType,
    String? bearerToken,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/licenses',
      queryParameters: <String, Object?>{
        'bible_id': bibleId,
        'developer_id': developerId,
        'all_available': allAvailable,
        'content_type': contentType,
      },
      bearerToken: bearerToken,
    );
    if (json == null) return const <License>[];
    return readModelList<License>(json, 'data', License.fromJson);
  }
}
