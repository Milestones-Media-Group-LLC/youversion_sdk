import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/youversion_pagination.dart';
import '../../core/youversion_transport.dart';
import 'languages_models.dart';

/// L1 Nano-Service interface covering both Languages API endpoints.
abstract interface class LanguagesNanoService implements YouVersionNanoService {
  /// `GET /v1/languages` — Lists supported languages with optional country,
  /// availability, projection, and pagination filters.
  Future<YouVersionPage<Language>> listLanguages({
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
    String? country,
    bool? biblesAvailable,
    bool? imagesAvailable,
    String? acceptLanguage,
  });

  /// `GET /v1/languages/{language_id}` — Retrieves metadata for [languageId].
  Future<Language> getLanguage(String languageId, {String? acceptLanguage});
}

/// Default HTTP implementation of [LanguagesNanoService].
final class HttpLanguagesNanoService implements LanguagesNanoService {
  /// Creates an [HttpLanguagesNanoService] bound to a [YouVersionTransport].
  const HttpLanguagesNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.languages',
        resourceGroup: 'languages',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.appKeyOnly,
        endpoints: const <String>[
          'GET /v1/languages',
          'GET /v1/languages/{language_id}',
        ],
        capabilities: const <String>['list_languages', 'get_language'],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<YouVersionPage<Language>> listLanguages({
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
    String? country,
    bool? biblesAvailable,
    bool? imagesAvailable,
    String? acceptLanguage,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/languages',
      queryParameters: <String, Object?>{
        'page_size': pageSize?.wireValue,
        'fields[]': fields,
        'page_token': pageToken,
        'country': country,
        'bibles_available': biblesAvailable,
        'images_available': imagesAvailable,
      },
      acceptLanguage: acceptLanguage,
    );
    if (json == null) return const YouVersionPage<Language>.empty();
    return YouVersionPage<Language>(
      data: readModelList<Language>(json, 'data', Language.fromJson),
      nextPageToken: readNullableString(json, 'next_page_token'),
      totalSize: readNullableInt(json, 'total_size'),
    );
  }

  @override
  Future<Language> getLanguage(
    String languageId, {
    String? acceptLanguage,
  }) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(languageId);
    final json = await _transport.getJson(
      '/v1/languages/$encodedId',
      acceptLanguage: acceptLanguage,
    );
    return Language.fromJson(json);
  }
}
