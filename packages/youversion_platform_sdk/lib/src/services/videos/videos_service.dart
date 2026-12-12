import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/video_models.dart';
import '../../core/youversion_pagination.dart';
import '../../core/youversion_transport.dart';

/// L1 Nano-Service interface covering both Videos API endpoints.
abstract interface class VideosNanoService implements YouVersionNanoService {
  /// `GET /v1/videos` — Lists videos filtered by organization, playlist,
  /// language range, and runtime range.
  Future<YouVersionPage<Video>> listVideos({
    int? pageSize,
    String? pageToken,
    List<String>? organizationIds,
    List<int>? playlistIds,
    List<String>? languageRanges,
    List<String>? runtimeRanges,
    String? acceptLanguage,
  });

  /// `GET /v1/videos/{video_id}` — Retrieves a video by ID.
  Future<Video> getVideo(String videoId, {String? acceptLanguage});
}

/// Default HTTP implementation of [VideosNanoService].
final class HttpVideosNanoService implements VideosNanoService {
  /// Creates an [HttpVideosNanoService] bound to a [YouVersionTransport].
  const HttpVideosNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.videos',
        resourceGroup: 'videos',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.appKeyOnly,
        endpoints: const <String>[
          'GET /v1/videos',
          'GET /v1/videos/{video_id}',
        ],
        capabilities: const <String>['list_videos', 'get_video'],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<YouVersionPage<Video>> listVideos({
    int? pageSize,
    String? pageToken,
    List<String>? organizationIds,
    List<int>? playlistIds,
    List<String>? languageRanges,
    List<String>? runtimeRanges,
    String? acceptLanguage,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/videos',
      queryParameters: <String, Object?>{
        'page_size': pageSize,
        'page_token': pageToken,
        'organization_ids[]': organizationIds,
        'playlist_ids[]': playlistIds,
        'language_ranges[]': languageRanges,
        'runtime_ranges[]': runtimeRanges,
      },
      acceptLanguage: acceptLanguage,
    );
    if (json == null) return const YouVersionPage<Video>.empty();
    return YouVersionPage<Video>(
      data: readModelList<Video>(json, 'data', Video.fromJson),
      nextPageToken: readNullableString(json, 'next_page_token'),
      totalSize: readNullableInt(json, 'total_size'),
    );
  }

  @override
  Future<Video> getVideo(String videoId, {String? acceptLanguage}) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(videoId);
    final json = await _transport.getJson(
      '/v1/videos/$encodedId',
      acceptLanguage: acceptLanguage,
    );
    return Video.fromJson(json);
  }
}
