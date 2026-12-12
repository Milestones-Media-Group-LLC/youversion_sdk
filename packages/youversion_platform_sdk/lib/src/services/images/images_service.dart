import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/youversion_pagination.dart';
import '../../core/youversion_transport.dart';
import 'images_models.dart';

/// L1 Nano-Service interface covering both Images API endpoints.
abstract interface class ImagesNanoService implements YouVersionNanoService {
  /// `GET /v1/images` — Lists verse-art images optionally filtered by
  /// [passageId] and [languageRanges].
  Future<YouVersionPage<VerseImage>> listImages({
    String? passageId,
    List<String>? languageRanges,
    int? pageSize,
    String? pageToken,
  });

  /// `GET /v1/images/{image_id}` — Resolves a verse-art image ID to full
  /// metadata.
  Future<VerseImage> getImage(String imageId);
}

/// Default HTTP implementation of [ImagesNanoService].
final class HttpImagesNanoService implements ImagesNanoService {
  /// Creates an [HttpImagesNanoService] bound to a [YouVersionTransport].
  const HttpImagesNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.images',
        resourceGroup: 'images',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.appKeyOnly,
        endpoints: const <String>[
          'GET /v1/images',
          'GET /v1/images/{image_id}',
        ],
        capabilities: const <String>['list_images', 'get_image'],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<YouVersionPage<VerseImage>> listImages({
    String? passageId,
    List<String>? languageRanges,
    int? pageSize,
    String? pageToken,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/images',
      queryParameters: <String, Object?>{
        'passage_id': passageId,
        'language_ranges[]': languageRanges,
        'page_size': pageSize,
        'page_token': pageToken,
      },
    );
    if (json == null) return const YouVersionPage<VerseImage>.empty();
    return YouVersionPage<VerseImage>(
      data: readModelList<VerseImage>(json, 'data', VerseImage.fromJson),
      nextPageToken: readNullableString(json, 'next_page_token'),
      totalSize: readNullableInt(json, 'total_size'),
    );
  }

  @override
  Future<VerseImage> getImage(String imageId) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(imageId);
    final json = await _transport.getJson('/v1/images/$encodedId');
    return VerseImage.fromJson(json);
  }
}
