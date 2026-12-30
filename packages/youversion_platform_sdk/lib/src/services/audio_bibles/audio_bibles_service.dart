import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/scripture_models.dart';
import '../../core/youversion_pagination.dart';
import '../../core/youversion_transport.dart';
import 'audio_bibles_models.dart';

/// L1 Nano-Service interface covering all 7 Audio Bibles API endpoints.
abstract interface class AudioBiblesNanoService
    implements YouVersionNanoService {
  /// `GET /v1/audio-bibles` — Lists available audio Bibles.
  Future<YouVersionPage<AudioBible>> listAudioBibles({
    int? bibleId,
    List<String>? languageRanges,
    List<String>? stableIds,
    int? pageSize,
    String? pageToken,
  });

  /// `GET /v1/audio-bibles/{audio_bible_id}` — Retrieves metadata for one
  /// audio Bible.
  Future<AudioBible> getAudioBible(String audioBibleId);

  /// `GET /v1/audio-bibles/{audio_bible_id}/index` — Retrieves the full book/
  /// chapter/verse index for [audioBibleId].
  Future<BibleIndex> getAudioBibleIndex(String audioBibleId);

  /// `GET /v1/audio-bibles/{audio_bible_id}/books` — Lists books in
  /// [audioBibleId].
  Future<List<Book>> listBooks(String audioBibleId);

  /// `GET /v1/audio-bibles/{audio_bible_id}/books/{book_id}` — Retrieves book
  /// metadata for [bookId] in [audioBibleId].
  Future<Book> getBook(String audioBibleId, String bookId);

  /// `GET /v1/audio-bibles/{audio_bible_id}/books/{book_id}/chapters` — Lists
  /// chapters in [bookId] for [audioBibleId].
  Future<List<Chapter>> listChapters(String audioBibleId, String bookId);

  /// `GET /v1/audio-bibles/{audio_bible_id}/books/{book_id}/chapters/{chapter_id}`
  /// — Retrieves playback sources and verse timings for [chapterId].
  Future<AudioChapter> getChapter(
    String audioBibleId,
    String bookId,
    String chapterId,
  );
}

/// Default HTTP implementation of [AudioBiblesNanoService].
final class HttpAudioBiblesNanoService implements AudioBiblesNanoService {
  /// Creates an [HttpAudioBiblesNanoService] bound to a [YouVersionTransport].
  const HttpAudioBiblesNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor
  serviceDescriptor = YouVersionServiceDescriptor(
    id: 'youversion.service.audio_bibles',
    resourceGroup: 'audio bibles',
    version: '1.0.0',
    authRequirement: YouVersionAuthRequirement.appKeyOnly,
    endpoints: const <String>[
      'GET /v1/audio-bibles',
      'GET /v1/audio-bibles/{audio_bible_id}',
      'GET /v1/audio-bibles/{audio_bible_id}/index',
      'GET /v1/audio-bibles/{audio_bible_id}/books',
      'GET /v1/audio-bibles/{audio_bible_id}/books/{book_id}',
      'GET /v1/audio-bibles/{audio_bible_id}/books/{book_id}/chapters',
      'GET /v1/audio-bibles/{audio_bible_id}/books/{book_id}/chapters/{chapter_id}',
    ],
    capabilities: const <String>[
      'audio_bibles_catalog',
      'audio_index',
      'audio_books',
      'audio_chapters',
      'audio_timings',
    ],
  );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<YouVersionPage<AudioBible>> listAudioBibles({
    int? bibleId,
    List<String>? languageRanges,
    List<String>? stableIds,
    int? pageSize,
    String? pageToken,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/audio-bibles',
      queryParameters: <String, Object?>{
        'bible_id': bibleId,
        'language_ranges[]': languageRanges,
        'stable_ids[]': stableIds,
        'page_size': pageSize,
        'page_token': pageToken,
      },
    );
    if (json == null) return const YouVersionPage<AudioBible>.empty();
    return YouVersionPage<AudioBible>(
      data: readModelList<AudioBible>(json, 'data', AudioBible.fromJson),
      nextPageToken: readNullableString(json, 'next_page_token'),
      totalSize: readNullableInt(json, 'total_size'),
    );
  }

  @override
  Future<AudioBible> getAudioBible(String audioBibleId) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(audioBibleId);
    final json = await _transport.getJson('/v1/audio-bibles/$encodedId');
    return AudioBible.fromJson(json);
  }

  @override
  Future<BibleIndex> getAudioBibleIndex(String audioBibleId) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(audioBibleId);
    final json = await _transport.getJson('/v1/audio-bibles/$encodedId/index');
    return BibleIndex.fromJson(json);
  }

  @override
  Future<List<Book>> listBooks(String audioBibleId) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(audioBibleId);
    final json = await _transport.getJson('/v1/audio-bibles/$encodedId/books');
    return readModelList<Book>(json, 'data', Book.fromJson);
  }

  @override
  Future<Book> getBook(String audioBibleId, String bookId) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(audioBibleId);
    final encodedBook = HttpYouVersionTransport.encodePathSegment(bookId);
    final json = await _transport.getJson(
      '/v1/audio-bibles/$encodedId/books/$encodedBook',
    );
    return Book.fromJson(json);
  }

  @override
  Future<List<Chapter>> listChapters(String audioBibleId, String bookId) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(audioBibleId);
    final encodedBook = HttpYouVersionTransport.encodePathSegment(bookId);
    final json = await _transport.getJson(
      '/v1/audio-bibles/$encodedId/books/$encodedBook/chapters',
    );
    return readModelList<Chapter>(json, 'data', Chapter.fromJson);
  }

  @override
  Future<AudioChapter> getChapter(
    String audioBibleId,
    String bookId,
    String chapterId,
  ) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(audioBibleId);
    final encodedBook = HttpYouVersionTransport.encodePathSegment(bookId);
    final encodedChapter = HttpYouVersionTransport.encodePathSegment(chapterId);
    final json = await _transport.getJson(
      '/v1/audio-bibles/$encodedId/books/$encodedBook/chapters/$encodedChapter',
    );
    return AudioChapter.fromJson(json);
  }
}
