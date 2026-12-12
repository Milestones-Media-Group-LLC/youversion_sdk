import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:test/test.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

final class _PacedLiveClient extends http.BaseClient {
  _PacedLiveClient() : _inner = http.Client();

  final http.Client _inner;
  static const Set<int> _retryableStatuses = <int>{429, 500, 502, 503, 504};

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final bodyBytes = request is http.Request ? request.bodyBytes : null;
    for (var attempt = 0; attempt < 3; attempt++) {
      final copy = _cloneRequest(request, bodyBytes);
      final response = await _inner.send(copy);
      if (!_retryableStatuses.contains(response.statusCode) || attempt == 2) {
        return response;
      }
      await response.stream.drain<void>();
      await Future<void>.delayed(_delayFor(response.headers, attempt));
    }
    throw StateError('Unreachable');
  }

  static http.BaseRequest _cloneRequest(
    http.BaseRequest original,
    List<int>? bodyBytes,
  ) {
    final clone = http.Request(original.method, original.url)
      ..followRedirects = original.followRedirects
      ..maxRedirects = original.maxRedirects
      ..persistentConnection = original.persistentConnection
      ..headers.addAll(original.headers);
    if (bodyBytes != null && bodyBytes.isNotEmpty) {
      clone.bodyBytes = bodyBytes;
    }
    return clone;
  }

  static Duration _delayFor(Map<String, String> headers, int attempt) {
    final retryAfter = headers['retry-after'] ?? headers['Retry-After'];
    final seconds = retryAfter == null ? null : int.tryParse(retryAfter.trim());
    if (seconds != null && seconds > 0) {
      return Duration(seconds: seconds > 10 ? 10 : seconds);
    }
    return Duration(seconds: attempt == 0 ? 1 : 3);
  }

  @override
  void close() {
    _inner.close();
  }
}

String _resolveApiKey() =>
    (Platform.environment['YOUVERSION_API_KEY'] ??
            Platform.environment['YOUVERSION_APP_KEY'] ??
            '')
        .trim();

Uri _resolveBaseUri() {
  final raw = (Platform.environment['YOUVERSION_BASE_URL'] ?? '').trim();
  return raw.isEmpty
      ? YouVersionEnvironment.production.baseUri
      : Uri.parse(raw);
}

void main() {
  final apiKey = _resolveApiKey();
  final skipReason = apiKey.isEmpty
      ? 'Set YOUVERSION_API_KEY to run live YouVersion API smoke tests.'
      : null;

  group('Live read-only YouVersion Platform API', skip: skipReason, () {
    late _PacedLiveClient liveHttp;
    late YouVersionClient client;

    setUp(() {
      liveHttp = _PacedLiveClient();
      client = YouVersionClient(
        config: YouVersionClientConfig(
          baseUri: _resolveBaseUri(),
          appKey: apiKey,
        ),
        httpClient: liveHttp,
      );
    });

    tearDown(() {
      client.close();
      liveHttp.close();
    });

    test('Bibles: covers all 10 read-only endpoints and pagination', () async {
      final page1 = await client.bibles.listBibles(
        languageRanges: const <String>['en'],
        pageSize: YouVersionPageSize.count(2),
      );
      expect(page1.data, isNotEmpty);

      if (page1.hasNextPage) {
        final page2 = await client.bibles.listBibles(
          languageRanges: const <String>['en'],
          pageSize: YouVersionPageSize.count(2),
          pageToken: page1.nextPageToken,
        );
        expect(page2.data, isNotEmpty);
      }

      final bibleId = page1.data.first.id!;
      final bible = await client.bibles.getBible(bibleId);
      expect(bible.id, bibleId);

      final index = await client.bibles.getBibleIndex(bibleId);
      expect(index.books, isNotEmpty);

      final textPassage = await client.bibles.getPassage(
        bibleId,
        'JHN.3.16',
        format: PassageFormat.text,
      );
      expect(textPassage.id, 'JHN.3.16');
      expect(textPassage.content, isNotEmpty);

      final htmlPassage = await client.bibles.getPassage(
        bibleId,
        'JHN.3.16',
        format: PassageFormat.html,
      );
      expect(htmlPassage.id, 'JHN.3.16');
      expect(htmlPassage.content, contains('<'));

      final books = await client.bibles.listBooks(bibleId);
      expect(books, isNotEmpty);
      final bookId = books.first.id!;

      final book = await client.bibles.getBook(bibleId, bookId);
      expect(book.id, bookId);

      final chapters = await client.bibles.listChapters(bibleId, bookId);
      expect(chapters, isNotEmpty);
      final chapterId = chapters.first.id!;

      final chapter = await client.bibles.getChapter(
        bibleId,
        bookId,
        chapterId,
      );
      expect(chapter.id, chapterId);

      final verses = await client.bibles.listVerses(bibleId, bookId, chapterId);
      expect(verses, isNotEmpty);
      final verseId = verses.first.id!;

      final verse = await client.bibles.getVerse(
        bibleId,
        bookId,
        chapterId,
        verseId,
      );
      expect(verse.id, verseId);
    });

    test('Audio Bibles: covers all 7 read-only endpoints', () async {
      final page = await client.audioBibles.listAudioBibles(
        languageRanges: const <String>['en'],
        pageSize: 2,
      );
      expect(page.data, isNotEmpty);
      final audioBibleId = page.data.first.id;

      final audioBible = await client.audioBibles.getAudioBible(audioBibleId);
      expect(audioBible.id, audioBibleId);

      final index = await client.audioBibles.getAudioBibleIndex(audioBibleId);
      expect(index.books, isNotEmpty);

      final books = await client.audioBibles.listBooks(audioBibleId);
      expect(books, isNotEmpty);
      final bookId = books.first.id!;

      final book = await client.audioBibles.getBook(audioBibleId, bookId);
      expect(book.id, bookId);

      final chapters = await client.audioBibles.listChapters(
        audioBibleId,
        bookId,
      );
      expect(chapters, isNotEmpty);
      final chapterId = chapters.first.id!;

      final chapter = await client.audioBibles.getChapter(
        audioBibleId,
        bookId,
        chapterId,
      );
      expect(chapter.id, chapterId);
      expect(chapter.playbackSources, isNotEmpty);
    });

    test('Verse of the Day: lists calendar and fetches day 1', () async {
      final calendar = await client.verseOfTheDay.listVerseOfTheDays();
      expect(calendar, isNotEmpty);

      final day1 = await client.verseOfTheDay.getVerseOfTheDay(1);
      expect(day1.day, 1);
      expect(day1.passageId, isNotEmpty);
    });

    test('Search: covers all 6 search endpoints', () async {
      final bibles = await client.bibles.listBibles(
        languageRanges: const <String>['en'],
        pageSize: YouVersionPageSize.count(1),
      );
      final bibleId = bibles.data.first.id!;

      final queries = await client.search.listSearchQueries(
        languageRanges: const <String>['en'],
        query: 'love',
      );
      expect(queries, isNotEmpty);

      final verses = await client.search.searchVerses(
        query: 'love',
        bibleId: bibleId,
        pageSize: 2,
      );
      expect(verses.verses, isNotEmpty);

      final topics = await client.search.searchTopics(
        query: 'love',
        languageRanges: const <String>['en'],
      );
      expect(topics.topics, isNotEmpty);

      final images = await client.search.searchImages(
        query: 'love',
        bibleId: bibleId,
        pageSize: 2,
      );
      expect(images.images, isNotEmpty);

      final videos = await client.search.searchVideos(
        query: 'love',
        pageSize: 2,
      );
      expect(videos.videos, isA<List<Video>>());

      final unified = await client.search.searchUnified(
        query: 'love',
        bibleId: bibleId,
        languageRanges: const <String>['en'],
      );
      expect(unified.verses, isNotEmpty);
    });

    test('Images, Videos, Fonts, Languages, and Licenses', () async {
      final imagesPage = await client.images.listImages(
        languageRanges: const <String>['en'],
        pageSize: 2,
      );
      expect(imagesPage.data, isNotEmpty);
      final image = await client.images.getImage(imagesPage.data.first.id);
      expect(image.id, imagesPage.data.first.id);
      expect(image.imageUrl, isNotEmpty);

      final videosPage = await client.videos.listVideos(pageSize: 2);
      if (videosPage.data.isNotEmpty) {
        final video = await client.videos.getVideo(videosPage.data.first.id);
        expect(video.id, videosPage.data.first.id);
      }

      final fonts = await client.fonts.listFonts();
      expect(fonts, isNotEmpty);
      final fontId = fonts.first.id;
      final font = await client.fonts.getFont(fontId);
      expect(font.id, fontId);
      final css = await client.fonts.getFontStylesheet(fontId);
      expect(css, contains('@font-face'));

      final languages = await client.languages.listLanguages(
        pageSize: YouVersionPageSize.count(2),
      );
      expect(languages.data, isNotEmpty);
      final english = await client.languages.getLanguage('en');
      expect(english.id, 'en');

      final licenses = await client.licenses.listLicenses();
      expect(licenses, isNotEmpty);
    });

    test(
      'Organizations: lists organizations and resolves org Bibles',
      () async {
        final bibles = await client.bibles.listBibles(
          languageRanges: const <String>['en'],
          pageSize: YouVersionPageSize.count(1),
        );
        final bibleId = bibles.data.first.id!;

        final orgs = await client.organizations.listOrganizations(
          bibleIds: <int>[bibleId],
          pageSize: YouVersionPageSize.count(2),
        );
        expect(orgs.data, isNotEmpty);
        final orgId = orgs.data.first.id;

        final org = await client.organizations.getOrganization(orgId);
        expect(org.id, orgId);

        final orgBibles = await client.organizations.listOrganizationBibles(
          orgId,
        );
        expect(orgBibles.data, isNotEmpty);

        final playlists = await client.organizations.listOrganizationPlaylists(
          orgId,
        );
        if (playlists.data.isNotEmpty) {
          final playlist = await client.organizations.getOrganizationPlaylist(
            orgId,
            playlists.data.first.id!,
          );
          expect(playlist.id, playlists.data.first.id);
        }
      },
    );

    test(
      'Invalid key surfaces structured Apigee 401 YouVersionApiException',
      () async {
        final badClient = YouVersionClient(
          config: YouVersionClientConfig(
            baseUri: _resolveBaseUri(),
            appKey: 'invalid-api-key-for-smoke-test',
          ),
        );
        try {
          await expectLater(
            () => badClient.verseOfTheDay.getVerseOfTheDay(1),
            throwsA(
              isA<YouVersionAuthException>()
                  .having((e) => e.statusCode, 'statusCode', 401)
                  .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
                  .having((e) => e.isAuthError, 'isAuthError', isTrue)
                  .having((e) => e.code, 'code', 'oauth.v2.InvalidApiKey')
                  .having((e) => e.message, 'message', 'Invalid ApiKey'),
            ),
          );
        } finally {
          badClient.close();
        }
      },
    );
  });
}
