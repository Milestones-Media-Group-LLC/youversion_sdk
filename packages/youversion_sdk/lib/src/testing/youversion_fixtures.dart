import 'package:meta/meta.dart';

import '../../core.dart';
import '../services/services_registry.dart';

/// Realistic immutable domain fixtures and API exception helpers matching
/// live YouVersion Platform REST schemas.
@immutable
abstract final class YouVersionFixtures {
  /// Primary English Bible fixture (`id: 12`, ASV).
  static const Bible bible = Bible(
    id: 12,
    abbreviation: 'ASV',
    title: 'American Standard Version',
    localizedAbbreviation: 'ASV',
    localizedTitle: 'American Standard Version',
    languageTag: 'en',
    books: <String>['GEN', 'JHN'],
    organizationId: '9f91617a-b217-48c6-8311-72c19b90c3a7',
  );

  /// Secondary English Bible fixture (`id: 3034`, BSB) for pagination tests.
  static const Bible bibleSecondary = Bible(
    id: 3034,
    abbreviation: 'BSB',
    title: 'Berean Standard Bible',
    localizedAbbreviation: 'BSB',
    localizedTitle: 'Berean Standard Bible',
    languageTag: 'en',
    books: <String>['GEN', 'JHN'],
  );

  /// Verse fixture (`JHN.3.16`).
  static const Verse verse = Verse(
    id: '16',
    passageId: 'JHN.3.16',
    title: '16',
  );

  /// Chapter fixture (`JHN.3`).
  static const Chapter chapter = Chapter(
    id: '3',
    passageId: 'JHN.3',
    title: '3',
    verses: <Verse>[verse],
  );

  /// Book fixture (`John`).
  static const Book book = Book(
    id: 'JHN',
    title: 'John',
    fullTitle: 'The Gospel According to John',
    abbreviation: 'Jn',
    canon: BibleCanon.newTestament,
    chapters: <Chapter>[chapter],
  );

  /// Complete Bible index fixture.
  static const BibleIndex bibleIndex = BibleIndex(
    textDirection: 'ltr',
    books: <Book>[book],
  );

  /// Plain-text formatted passage (`JHN.3.16`).
  static const Passage passageText = Passage(
    id: 'JHN.3.16',
    reference: 'John 3:16',
    content:
        'For God so loved the world, that he gave his only begotten Son, '
        'that whosoever believeth on him should not perish, but have eternal life.',
  );

  /// HTML formatted passage (`JHN.3.16`).
  static const Passage passageHtml = Passage(
    id: 'JHN.3.16',
    reference: 'John 3:16',
    content:
        '<div><p><span class="yv-v" v="16"></span>For God so loved the world.'
        '</p></div>',
  );

  /// Audio Bible fixture linked to Bible `12`.
  static final AudioBible audioBible = AudioBible(
    id: 'audio-bible-en-12',
    stableId: 'asv-audio',
    title: 'American Standard Version Audio',
    dramatized: false,
    hasTimings: true,
    organizationId: '9f91617a-b217-48c6-8311-72c19b90c3a7',
    bibleIds: const <int>[12],
    languageTag: 'en',
  );

  /// Audio chapter playback fixture with CDN MP3 source and verse timing.
  static final AudioChapter audioChapter = AudioChapter(
    id: '3',
    passageId: 'JHN.3',
    durationMs: 152726,
    playbackSources: const <AudioPlaybackSource>[
      AudioPlaybackSource(
        url: 'https://cdn.youversion.com/audio-assets/asv/jhn-3.mp3',
        format: AudioFormat.mp3,
      ),
    ],
    timings: const <AudioTiming>[
      AudioTiming(passageId: 'JHN.3.16', startMs: 42000, endMs: 51000),
    ],
  );

  /// Verse of the Day entry for day 1 (`ISA.43.18-19`).
  static const VerseOfTheDay verseOfTheDay = VerseOfTheDay(
    day: 1,
    passageId: 'ISA.43.18-19',
  );

  /// Two-day Verse of the Day calendar snippet.
  static const List<VerseOfTheDay> verseOfTheDayCalendar = <VerseOfTheDay>[
    verseOfTheDay,
    VerseOfTheDay(day: 2, passageId: '2CO.4.16'),
  ];

  /// Highlight fixture on `JHN.3.16`.
  static const Highlight highlight = Highlight(
    bibleId: 12,
    passageId: 'JHN.3.16',
    color: 'ffef6c',
  );

  /// User note fixture on `JHN.3.16`.
  static final Note note = Note(
    id: 'note-1',
    title: 'God So Loved',
    content: 'Foundational verse on grace.',
    color: '4a90d9',
    passage: const NotePassage(bibleId: 12, passageId: 'JHN.3.16'),
    languageTag: 'en',
    tags: const <String>['gospel', 'grace'],
    status: NoteStatus.private,
  );

  /// Application metadata fixture.
  static const AppSummary appSummary = AppSummary(
    appId: 'test-app-id',
    name: 'Example YouVersion App',
    description: 'Pure-Dart SDK test application.',
    websiteUrl: 'https://developers.youversion.com',
    status: AppStatus.live,
  );

  /// Granted permissions fixture.
  static final AppPermissions appPermissions = AppPermissions(
    permissions: const <String>['highlights', 'notes'],
  );

  /// Single-use data exchange token fixture.
  static const DataExchangeToken dataExchangeToken = DataExchangeToken(
    token: 'dx_token_sample',
    tokenType: 'data_exchange',
    expiresIn: 300,
  );

  /// Query suggestion fixture.
  static const SearchQuerySuggestion searchQuerySuggestion =
      SearchQuerySuggestion(text: 'love is patient', source: 'community');

  /// Verse search response fixture.
  static final SearchVersesResponse searchVersesResponse = SearchVersesResponse(
    verses: const <SearchResultVerse>[
      SearchResultVerse(reference: 'JHN.3.16'),
      SearchResultVerse(reference: 'ROM.5.8'),
    ],
    userIntent: 'topical',
    didYouMean: const <String>[],
  );

  /// Topic search response fixture.
  static final SearchTopicsResponse searchTopicsResponse = SearchTopicsResponse(
    topics: <SearchResultTopic>[
      SearchResultTopic(
        id: 4,
        text: 'Love',
        subtopics: const <String>['compassion', 'respect'],
      ),
    ],
    didYouMean: const <String>[],
    totalSize: 1,
  );

  /// Image search response fixture.
  static final SearchImagesResponse searchImagesResponse = SearchImagesResponse(
    images: const <SearchResultImage>[
      SearchResultImage(id: 'img-1', passageId: 'JHN.3.16'),
    ],
  );

  /// Video search response fixture.
  static final SearchVideosResponse searchVideosResponse = SearchVideosResponse(
    videos: <Video>[video],
    didYouMean: const <String>[],
  );

  /// Unified search response fixture.
  static final SearchUnifiedResponse searchUnifiedResponse =
      SearchUnifiedResponse(
        verses: const <SearchResultVerse>[
          SearchResultVerse(reference: 'JHN.3.16'),
        ],
        topics: <SearchResultTopic>[
          SearchResultTopic(
            id: 4,
            text: 'Love',
            subtopics: const <String>['compassion'],
          ),
        ],
        images: const <SearchResultImage>[
          SearchResultImage(id: 'img-1', passageId: 'JHN.3.16'),
        ],
        videos: const <SearchResultVideo>[SearchResultVideo(id: 'vid-1')],
        userIntent: 'topical',
      );

  /// Verse-art image fixture.
  static const VerseImage verseImage = VerseImage(
    id: 'img-1',
    imageUrl: 'https://cdn.youversion.com/images/jhn-3-16.jpg',
    passageId: 'JHN.3.16',
    attribution: 'YouVersion',
    languageTag: 'en',
    width: 1080,
    height: 1080,
    aspectRatio: 1.0,
  );

  /// Video fixture.
  static final Video video = Video(
    id: 'vid-1',
    organizationId: '9f91617a-b217-48c6-8311-72c19b90c3a7',
    title: 'Introduction to John',
    description: 'Overview of the Gospel of John.',
    passageIds: const <String>['JHN.1.1'],
    languageTag: 'en',
    runtime: 180,
    orientation: VideoOrientation.landscape,
    thumbnail: const VideoThumbnail(
      url: 'https://cdn.youversion.com/videos/thumb.jpg',
      width: 1280,
      height: 720,
    ),
    playbackSources: const <VideoPlaybackSource>[
      VideoPlaybackSource(
        url: 'https://cdn.youversion.com/videos/john.m3u8',
        format: MediaFormat.hls,
      ),
    ],
    playbackPreviewSources: const <VideoPlaybackSource>[
      VideoPlaybackSource(
        url: 'https://cdn.youversion.com/videos/john-preview.mp4',
        format: MediaFormat.mp4,
      ),
    ],
    shareUrl: 'https://bible.com/videos/vid-1',
  );

  /// Font family fixture (`Untitled Serif`).
  static final FontFamily fontFamily = FontFamily(
    id: 1,
    slug: 'untitled-serif',
    family: 'Untitled Serif',
    variants: <FontVariant>[
      FontVariant(
        weight: 400,
        style: FontStyle.normal,
        sources: const <FontSource>[
          FontSource(
            format: FontFormat.woff2,
            url: 'https://cdn.youversion.com/fonts/untitled-serif/font.woff2',
          ),
        ],
      ),
    ],
  );

  /// Font `@font-face` CSS fixture.
  static const String fontStylesheetCss =
      "@font-face { font-family: 'Untitled Serif'; font-style: normal; "
      "font-weight: 400; src: url('https://cdn.youversion.com/fonts/untitled-serif/font.woff2') format('woff2'); }";

  /// Language metadata fixture (`en`).
  static const Language language = Language(
    id: 'en',
    language: 'en',
    script: 'Latn',
    scriptName: 'Latin',
    aliases: <String>['eng'],
    displayNames: <String, String>{'en': 'English'},
    localizedName: 'English',
    scripts: <String>['Latn'],
    variants: <String>[],
    countries: <String>['US', 'GB'],
    textDirection: TextDirection.ltr,
    defaultBibleId: 12,
  );

  /// Content license fixture (`id: 1`).
  static const License license = License(
    id: 1,
    name: 'Public Domain and Creative Commons',
    version: 1,
    uri: 'https://developers.youversion.com/',
    html: '<div>Public domain and Creative Commons content agreement.</div>',
    bibleIds: <int>[12, 3034],
  );

  /// Organization fixture (`Public Domain`).
  static const Organization organization = Organization(
    id: '9f91617a-b217-48c6-8311-72c19b90c3a7',
    name: 'Public Domain',
    primaryLanguage: 'en',
    websiteUrl: 'https://youversion.com',
  );

  /// Playlist fixture (`id: 101`).
  static const Playlist playlist = Playlist(
    id: 101,
    title: 'Gospel Essentials',
    description: 'Introductory Bible videos.',
    type: 'series',
    total: 1,
    videos: <String>['vid-1'],
  );

  /// Live-matched Apigee `401 InvalidApiKey` exception fixture.
  static YouVersionApiException invalidApiKeyException() =>
      const YouVersionApiException(
        statusCode: 401,
        code: 'oauth.v2.InvalidApiKey',
        message: 'Invalid ApiKey',
        kind: YouVersionErrorKind.unauthorized,
      );

  /// Rate limit (`429`) exception fixture.
  static YouVersionApiException rateLimitedException() =>
      const YouVersionApiException(
        statusCode: 429,
        code: 'http_429',
        message: 'Rate limit exceeded',
        kind: YouVersionErrorKind.rateLimited,
      );

  /// Not found (`404`) exception fixture for [resource].
  static YouVersionApiException notFoundException(String resource) =>
      YouVersionApiException(
        statusCode: 404,
        code: 'not_found',
        message: '$resource was not found.',
        kind: YouVersionErrorKind.notFound,
      );
}
