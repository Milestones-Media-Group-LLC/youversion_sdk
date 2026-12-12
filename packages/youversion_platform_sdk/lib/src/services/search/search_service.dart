import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/youversion_transport.dart';
import 'search_models.dart';

/// L1 Nano-Service interface covering all 6 Search API endpoints.
abstract interface class SearchNanoService implements YouVersionNanoService {
  /// `GET /v1/search-queries` — Retrieves autocomplete or trending query
  /// suggestions.
  Future<List<SearchQuerySuggestion>> listSearchQueries({
    required List<String> languageRanges,
    String? query,
    bool? trending,
  });

  /// `GET /v1/search-verses` — Searches Bible passages/verses.
  Future<SearchVersesResponse> searchVerses({
    required String query,
    required int bibleId,
    SearchUserIntent? userIntent,
    int? pageSize,
    String? pageToken,
  });

  /// `GET /v1/search-topics` — Searches biblical topics.
  Future<SearchTopicsResponse> searchTopics({
    required String query,
    required List<String> languageRanges,
  });

  /// `GET /v1/search-images` — Searches verse-art images.
  Future<SearchImagesResponse> searchImages({
    required String query,
    required int bibleId,
    int? pageSize,
    String? pageToken,
  });

  /// `GET /v1/search-videos` — Searches videos.
  Future<SearchVideosResponse> searchVideos({
    required String query,
    List<String>? organizationIds,
    int? pageSize,
    String? pageToken,
    String? acceptLanguage,
  });

  /// `GET /v1/search-unified` — Executes unified search across verses,
  /// topics, images, and videos.
  Future<SearchUnifiedResponse> searchUnified({
    required String query,
    required int bibleId,
    required List<String> languageRanges,
    SearchUserIntent? userIntent,
    List<String>? fields,
  });
}

/// Default HTTP implementation of [SearchNanoService].
final class HttpSearchNanoService implements SearchNanoService {
  /// Creates an [HttpSearchNanoService] bound to a [YouVersionTransport].
  const HttpSearchNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.search',
        resourceGroup: 'search',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.appKeyOnly,
        endpoints: const <String>[
          'GET /v1/search-queries',
          'GET /v1/search-verses',
          'GET /v1/search-topics',
          'GET /v1/search-images',
          'GET /v1/search-videos',
          'GET /v1/search-unified',
        ],
        capabilities: const <String>[
          'search_queries',
          'search_verses',
          'search_topics',
          'search_images',
          'search_videos',
          'search_unified',
        ],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<List<SearchQuerySuggestion>> listSearchQueries({
    required List<String> languageRanges,
    String? query,
    bool? trending,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/search-queries',
      queryParameters: <String, Object?>{
        'language_ranges[]': languageRanges,
        'query': query,
        'trending': trending,
      },
    );
    if (json == null) return const <SearchQuerySuggestion>[];
    return readModelList<SearchQuerySuggestion>(
      json,
      'data',
      SearchQuerySuggestion.fromJson,
    );
  }

  @override
  Future<SearchVersesResponse> searchVerses({
    required String query,
    required int bibleId,
    SearchUserIntent? userIntent,
    int? pageSize,
    String? pageToken,
  }) async {
    final json = await _transport.getJson(
      '/v1/search-verses',
      queryParameters: <String, Object?>{
        'query': query,
        'bible_id': bibleId,
        'user_intent': userIntent?.wireValue,
        'page_size': pageSize,
        'page_token': pageToken,
      },
    );
    return SearchVersesResponse.fromJson(json);
  }

  @override
  Future<SearchTopicsResponse> searchTopics({
    required String query,
    required List<String> languageRanges,
  }) async {
    final json = await _transport.getJson(
      '/v1/search-topics',
      queryParameters: <String, Object?>{
        'query': query,
        'language_ranges[]': languageRanges,
      },
    );
    return SearchTopicsResponse.fromJson(json);
  }

  @override
  Future<SearchImagesResponse> searchImages({
    required String query,
    required int bibleId,
    int? pageSize,
    String? pageToken,
  }) async {
    final json = await _transport.getJson(
      '/v1/search-images',
      queryParameters: <String, Object?>{
        'query': query,
        'bible_id': bibleId,
        'page_size': pageSize,
        'page_token': pageToken,
      },
    );
    return SearchImagesResponse.fromJson(json);
  }

  @override
  Future<SearchVideosResponse> searchVideos({
    required String query,
    List<String>? organizationIds,
    int? pageSize,
    String? pageToken,
    String? acceptLanguage,
  }) async {
    final json = await _transport.getJson(
      '/v1/search-videos',
      queryParameters: <String, Object?>{
        'query': query,
        'organization_ids[]': organizationIds,
        'page_size': pageSize,
        'page_token': pageToken,
      },
      acceptLanguage: acceptLanguage,
    );
    return SearchVideosResponse.fromJson(json);
  }

  @override
  Future<SearchUnifiedResponse> searchUnified({
    required String query,
    required int bibleId,
    required List<String> languageRanges,
    SearchUserIntent? userIntent,
    List<String>? fields,
  }) async {
    final json = await _transport.getJson(
      '/v1/search-unified',
      queryParameters: <String, Object?>{
        'query': query,
        'bible_id': bibleId,
        'language_ranges[]': languageRanges,
        'user_intent': userIntent?.wireValue,
        'fields[]': fields,
      },
    );
    return SearchUnifiedResponse.fromJson(json);
  }
}
