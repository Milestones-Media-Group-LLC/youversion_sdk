import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/scripture_models.dart';
import '../../core/youversion_pagination.dart';
import '../../core/youversion_transport.dart';
import 'bibles_models.dart';

/// L1 Nano-Service interface covering all 10 Bibles API endpoints.
abstract interface class BiblesNanoService implements YouVersionNanoService {
  /// `GET /v1/bibles` — Lists available Bible versions filtered by
  /// [languageRanges] and optional parameters.
  Future<YouVersionPage<Bible>> listBibles({
    required List<String> languageRanges,
    bool? allAvailable,
    int? licenseId,
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
  });

  /// `GET /v1/bibles/{bible_id}` — Retrieves metadata for a single Bible.
  Future<Bible> getBible(int bibleId);

  /// `GET /v1/bibles/{bible_id}/index` — Retrieves the complete book/chapter/
  /// verse index for [bibleId].
  Future<BibleIndex> getBibleIndex(int bibleId);

  /// `GET /v1/bibles/{bible_id}/passages/{passage_id}` — Retrieves passage
  /// content in plain text or HTML.
  Future<Passage> getPassage(
    int bibleId,
    String passageId, {
    PassageFormat? format,
    bool? includeHeadings,
    bool? includeNotes,
  });

  /// `GET /v1/bibles/{bible_id}/books` — Lists books in [bibleId].
  Future<List<Book>> listBooks(int bibleId, {BibleCanon? canon});

  /// `GET /v1/bibles/{bible_id}/books/{book_id}` — Retrieves book details.
  Future<Book> getBook(int bibleId, String bookId);

  /// `GET /v1/bibles/{bible_id}/books/{book_id}/chapters` — Lists chapters in
  /// [bookId].
  Future<List<Chapter>> listChapters(int bibleId, String bookId);

  /// `GET /v1/bibles/{bible_id}/books/{book_id}/chapters/{chapter_id}` —
  /// Retrieves chapter metadata and verse references.
  Future<Chapter> getChapter(int bibleId, String bookId, String chapterId);

  /// `GET /v1/bibles/{bible_id}/books/{book_id}/chapters/{chapter_id}/verses`
  /// — Lists verses in [chapterId].
  Future<List<Verse>> listVerses(int bibleId, String bookId, String chapterId);

  /// `GET /v1/bibles/{bible_id}/books/{book_id}/chapters/{chapter_id}/verses/{verse_id}`
  /// — Retrieves metadata for a specific verse.
  Future<Verse> getVerse(
    int bibleId,
    String bookId,
    String chapterId,
    String verseId,
  );
}

/// Default HTTP implementation of [BiblesNanoService].
final class HttpBiblesNanoService implements BiblesNanoService {
  /// Creates an [HttpBiblesNanoService] bound to a [YouVersionTransport].
  const HttpBiblesNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor
  serviceDescriptor = YouVersionServiceDescriptor(
    id: 'youversion.service.bibles',
    resourceGroup: 'bibles',
    version: '1.0.0',
    authRequirement: YouVersionAuthRequirement.appKeyOnly,
    endpoints: const <String>[
      'GET /v1/bibles',
      'GET /v1/bibles/{bible_id}',
      'GET /v1/bibles/{bible_id}/index',
      'GET /v1/bibles/{bible_id}/passages/{passage_id}',
      'GET /v1/bibles/{bible_id}/books',
      'GET /v1/bibles/{bible_id}/books/{book_id}',
      'GET /v1/bibles/{bible_id}/books/{book_id}/chapters',
      'GET /v1/bibles/{bible_id}/books/{book_id}/chapters/{chapter_id}',
      'GET /v1/bibles/{bible_id}/books/{book_id}/chapters/{chapter_id}/verses',
      'GET /v1/bibles/{bible_id}/books/{book_id}/chapters/{chapter_id}/verses/{verse_id}',
    ],
    capabilities: const <String>[
      'bibles_catalog',
      'bible_index',
      'passages',
      'books',
      'chapters',
      'verses',
    ],
  );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<YouVersionPage<Bible>> listBibles({
    required List<String> languageRanges,
    bool? allAvailable,
    int? licenseId,
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/bibles',
      queryParameters: <String, Object?>{
        'all_available': allAvailable,
        'language_ranges[]': languageRanges,
        'license_id': licenseId,
        'page_size': pageSize?.wireValue,
        'fields[]': fields,
        'page_token': pageToken,
      },
    );
    if (json == null) return const YouVersionPage<Bible>.empty();
    return YouVersionPage<Bible>(
      data: readModelList<Bible>(json, 'data', Bible.fromJson),
      nextPageToken: readNullableString(json, 'next_page_token'),
      totalSize: readNullableInt(json, 'total_size'),
    );
  }

  @override
  Future<Bible> getBible(int bibleId) async {
    final json = await _transport.getJson('/v1/bibles/$bibleId');
    return Bible.fromJson(json);
  }

  @override
  Future<BibleIndex> getBibleIndex(int bibleId) async {
    final json = await _transport.getJson('/v1/bibles/$bibleId/index');
    return BibleIndex.fromJson(json);
  }

  @override
  Future<Passage> getPassage(
    int bibleId,
    String passageId, {
    PassageFormat? format,
    bool? includeHeadings,
    bool? includeNotes,
  }) async {
    final encodedPassage = HttpYouVersionTransport.encodePathSegment(passageId);
    final json = await _transport.getJson(
      '/v1/bibles/$bibleId/passages/$encodedPassage',
      queryParameters: <String, Object?>{
        'format': format?.wireValue,
        'include_headings': includeHeadings,
        'include_notes': includeNotes,
      },
    );
    return Passage.fromJson(json);
  }

  @override
  Future<List<Book>> listBooks(int bibleId, {BibleCanon? canon}) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/bibles/$bibleId/books',
      queryParameters: <String, Object?>{'canon': canon?.wireValue},
    );
    if (json == null) return const <Book>[];
    return readModelList<Book>(json, 'data', Book.fromJson);
  }

  @override
  Future<Book> getBook(int bibleId, String bookId) async {
    final encodedBook = HttpYouVersionTransport.encodePathSegment(bookId);
    final json = await _transport.getJson(
      '/v1/bibles/$bibleId/books/$encodedBook',
    );
    return Book.fromJson(json);
  }

  @override
  Future<List<Chapter>> listChapters(int bibleId, String bookId) async {
    final encodedBook = HttpYouVersionTransport.encodePathSegment(bookId);
    final json = await _transport.getJsonOrEmpty(
      '/v1/bibles/$bibleId/books/$encodedBook/chapters',
    );
    if (json == null) return const <Chapter>[];
    return readModelList<Chapter>(json, 'data', Chapter.fromJson);
  }

  @override
  Future<Chapter> getChapter(
    int bibleId,
    String bookId,
    String chapterId,
  ) async {
    final encodedBook = HttpYouVersionTransport.encodePathSegment(bookId);
    final encodedChapter = HttpYouVersionTransport.encodePathSegment(chapterId);
    final json = await _transport.getJson(
      '/v1/bibles/$bibleId/books/$encodedBook/chapters/$encodedChapter',
    );
    return Chapter.fromJson(json);
  }

  @override
  Future<List<Verse>> listVerses(
    int bibleId,
    String bookId,
    String chapterId,
  ) async {
    final encodedBook = HttpYouVersionTransport.encodePathSegment(bookId);
    final encodedChapter = HttpYouVersionTransport.encodePathSegment(chapterId);
    final json = await _transport.getJsonOrEmpty(
      '/v1/bibles/$bibleId/books/$encodedBook/chapters/$encodedChapter/verses',
    );
    if (json == null) return const <Verse>[];
    return readModelList<Verse>(json, 'data', Verse.fromJson);
  }

  @override
  Future<Verse> getVerse(
    int bibleId,
    String bookId,
    String chapterId,
    String verseId,
  ) async {
    final encodedBook = HttpYouVersionTransport.encodePathSegment(bookId);
    final encodedChapter = HttpYouVersionTransport.encodePathSegment(chapterId);
    final encodedVerse = HttpYouVersionTransport.encodePathSegment(verseId);
    final json = await _transport.getJson(
      '/v1/bibles/$bibleId/books/$encodedBook/chapters/$encodedChapter/verses/$encodedVerse',
    );
    return Verse.fromJson(json);
  }
}
