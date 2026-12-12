import '../../core.dart';
import '../services/services_registry.dart';
import 'fake_service_controller.dart';
import 'youversion_fixtures.dart';

part 'fake_catalog_services.dart';

/// Stateful in-memory fake for [SearchNanoService].
final class FakeSearchNanoService implements SearchNanoService {
  /// Creates a [FakeSearchNanoService] backed by [controller].
  FakeSearchNanoService(
    this.controller, {
    List<SearchQuerySuggestion>? suggestions,
    SearchVersesResponse? versesResponse,
    SearchTopicsResponse? topicsResponse,
    SearchImagesResponse? imagesResponse,
    SearchVideosResponse? videosResponse,
    SearchUnifiedResponse? unifiedResponse,
  }) : suggestions = List<SearchQuerySuggestion>.of(
         suggestions ??
             const <SearchQuerySuggestion>[
               YouVersionFixtures.searchQuerySuggestion,
             ],
       ),
       versesResponse =
           versesResponse ?? YouVersionFixtures.searchVersesResponse,
       topicsResponse =
           topicsResponse ?? YouVersionFixtures.searchTopicsResponse,
       imagesResponse =
           imagesResponse ?? YouVersionFixtures.searchImagesResponse,
       videosResponse =
           videosResponse ?? YouVersionFixtures.searchVideosResponse,
       unifiedResponse =
           unifiedResponse ?? YouVersionFixtures.searchUnifiedResponse;

  final FakeYouVersionController controller;
  final List<SearchQuerySuggestion> suggestions;
  SearchVersesResponse versesResponse;
  SearchTopicsResponse topicsResponse;
  SearchImagesResponse imagesResponse;
  SearchVideosResponse videosResponse;
  SearchUnifiedResponse unifiedResponse;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpSearchNanoService.serviceDescriptor;

  @override
  Future<List<SearchQuerySuggestion>> listSearchQueries({
    required List<String> languageRanges,
    String? query,
    bool? trending,
  }) => controller.trace(
    descriptor.id,
    'listSearchQueries',
    () => List<SearchQuerySuggestion>.unmodifiable(suggestions),
    arguments: <String, Object?>{'query': query, 'trending': trending},
  );

  @override
  Future<SearchVersesResponse> searchVerses({
    required String query,
    required int bibleId,
    SearchUserIntent? userIntent,
    int? pageSize,
    String? pageToken,
  }) => controller.trace(
    descriptor.id,
    'searchVerses',
    () => versesResponse,
    arguments: <String, Object?>{'query': query, 'bibleId': bibleId},
  );

  @override
  Future<SearchTopicsResponse> searchTopics({
    required String query,
    required List<String> languageRanges,
  }) => controller.trace(
    descriptor.id,
    'searchTopics',
    () => topicsResponse,
    arguments: <String, Object?>{'query': query},
  );

  @override
  Future<SearchImagesResponse> searchImages({
    required String query,
    required int bibleId,
    int? pageSize,
    String? pageToken,
  }) => controller.trace(
    descriptor.id,
    'searchImages',
    () => imagesResponse,
    arguments: <String, Object?>{'query': query, 'bibleId': bibleId},
  );

  @override
  Future<SearchVideosResponse> searchVideos({
    required String query,
    List<String>? organizationIds,
    int? pageSize,
    String? pageToken,
    String? acceptLanguage,
  }) => controller.trace(
    descriptor.id,
    'searchVideos',
    () => videosResponse,
    arguments: <String, Object?>{'query': query},
  );

  @override
  Future<SearchUnifiedResponse> searchUnified({
    required String query,
    required int bibleId,
    required List<String> languageRanges,
    SearchUserIntent? userIntent,
    List<String>? fields,
  }) => controller.trace(
    descriptor.id,
    'searchUnified',
    () => unifiedResponse,
    arguments: <String, Object?>{'query': query, 'bibleId': bibleId},
  );
}

/// Stateful in-memory fake for [ImagesNanoService].
final class FakeImagesNanoService implements ImagesNanoService {
  /// Creates a [FakeImagesNanoService] backed by [controller].
  FakeImagesNanoService(this.controller, {List<VerseImage>? images})
    : _images = List<VerseImage>.of(
        images ?? const <VerseImage>[YouVersionFixtures.verseImage],
      );

  final FakeYouVersionController controller;
  final List<VerseImage> _images;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpImagesNanoService.serviceDescriptor;

  @override
  Future<YouVersionPage<VerseImage>> listImages({
    String? passageId,
    List<String>? languageRanges,
    int? pageSize,
    String? pageToken,
  }) => controller.trace(descriptor.id, 'listImages', () {
    final matching = _images.where((img) {
      if (passageId != null && img.passageId != passageId) return false;
      if (languageRanges != null && !languageRanges.contains(img.languageTag)) {
        return false;
      }
      return true;
    }).toList();
    return controller.slicePage(
      matching,
      pageSize: pageSize,
      pageToken: pageToken,
    );
  });

  @override
  Future<VerseImage> getImage(String imageId) =>
      controller.trace(descriptor.id, 'getImage', () {
        for (final img in _images) {
          if (img.id == imageId) return img;
        }
        throw YouVersionFixtures.notFoundException('Image $imageId');
      }, arguments: <String, Object?>{'imageId': imageId});
}

/// Stateful in-memory fake for [VideosNanoService].
final class FakeVideosNanoService implements VideosNanoService {
  /// Creates a [FakeVideosNanoService] backed by [controller].
  FakeVideosNanoService(this.controller, {List<Video>? videos})
    : _videos = List<Video>.of(videos ?? <Video>[YouVersionFixtures.video]);

  final FakeYouVersionController controller;
  final List<Video> _videos;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpVideosNanoService.serviceDescriptor;

  @override
  Future<YouVersionPage<Video>> listVideos({
    int? pageSize,
    String? pageToken,
    List<String>? organizationIds,
    List<int>? playlistIds,
    List<String>? languageRanges,
    List<String>? runtimeRanges,
    String? acceptLanguage,
  }) => controller.trace(descriptor.id, 'listVideos', () {
    final matching = _videos.where((v) {
      if (organizationIds != null &&
          !organizationIds.contains(v.organizationId)) {
        return false;
      }
      return true;
    }).toList();
    return controller.slicePage(
      matching,
      pageSize: pageSize,
      pageToken: pageToken,
    );
  });

  @override
  Future<Video> getVideo(String videoId, {String? acceptLanguage}) =>
      controller.trace(descriptor.id, 'getVideo', () {
        for (final video in _videos) {
          if (video.id == videoId) return video;
        }
        throw YouVersionFixtures.notFoundException('Video $videoId');
      }, arguments: <String, Object?>{'videoId': videoId});
}

/// Stateful in-memory fake for [FontsNanoService].
final class FakeFontsNanoService implements FontsNanoService {
  /// Creates a [FakeFontsNanoService] backed by [controller].
  FakeFontsNanoService(
    this.controller, {
    List<FontFamily>? fonts,
    String? stylesheetCss,
  }) : _fonts = List<FontFamily>.of(
         fonts ?? <FontFamily>[YouVersionFixtures.fontFamily],
       ),
       stylesheetCss = stylesheetCss ?? YouVersionFixtures.fontStylesheetCss;

  final FakeYouVersionController controller;
  final List<FontFamily> _fonts;
  String stylesheetCss;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpFontsNanoService.serviceDescriptor;

  @override
  Future<List<FontFamily>> listFonts() => controller.trace(
    descriptor.id,
    'listFonts',
    () => List<FontFamily>.unmodifiable(_fonts),
  );

  @override
  Future<FontFamily> getFont(int fontId) => controller.trace(
    descriptor.id,
    'getFont',
    () => _requireFont(fontId),
    arguments: <String, Object?>{'fontId': fontId},
  );

  @override
  Future<String> getFontStylesheet(int fontId, {String? appKey}) =>
      controller.trace(descriptor.id, 'getFontStylesheet', () {
        _requireFont(fontId);
        return stylesheetCss;
      }, arguments: <String, Object?>{'fontId': fontId});

  @override
  Uri stylesheetUri(int fontId, {String? appKey}) => Uri.https(
    'api.youversion.com',
    '/v1/fonts/$fontId/stylesheet',
    appKey == null ? null : <String, String>{'app_key': appKey},
  );

  FontFamily _requireFont(int fontId) {
    for (final f in _fonts) {
      if (f.id == fontId) return f;
    }
    throw YouVersionFixtures.notFoundException('Font $fontId');
  }
}
