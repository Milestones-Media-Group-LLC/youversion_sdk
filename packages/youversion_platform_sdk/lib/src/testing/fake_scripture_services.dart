import '../../core.dart';
import '../services/services_registry.dart';
import 'fake_service_controller.dart';
import 'youversion_fixtures.dart';

/// Stateful in-memory fake for [BiblesNanoService].
final class FakeBiblesNanoService implements BiblesNanoService {
  /// Creates a [FakeBiblesNanoService] backed by [controller].
  FakeBiblesNanoService(
    this.controller, {
    List<Bible>? bibles,
    BibleIndex? index,
    Passage? textPassage,
    Passage? htmlPassage,
  }) : _bibles = List<Bible>.of(
         bibles ??
             const <Bible>[
               YouVersionFixtures.bible,
               YouVersionFixtures.bibleSecondary,
             ],
       ),
       _index = index ?? YouVersionFixtures.bibleIndex,
       _textPassage = textPassage ?? YouVersionFixtures.passageText,
       _htmlPassage = htmlPassage ?? YouVersionFixtures.passageHtml;

  final FakeYouVersionController controller;
  final List<Bible> _bibles;
  final BibleIndex _index;
  final Passage _textPassage;
  final Passage _htmlPassage;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpBiblesNanoService.serviceDescriptor;

  /// Replaces the seeded Bibles list (used on `reset()`).
  void seedBibles(Iterable<Bible> bibles) {
    _bibles
      ..clear()
      ..addAll(bibles);
  }

  @override
  Future<YouVersionPage<Bible>> listBibles({
    required List<String> languageRanges,
    bool? allAvailable,
    int? licenseId,
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
  }) => controller.trace(descriptor.id, 'listBibles', () {
    final matching = _bibles.where((b) {
      if (languageRanges.isEmpty) return true;
      return b.languageTag == null || languageRanges.contains(b.languageTag);
    }).toList();
    final size = switch (pageSize) {
      PageSizeCount(:final count) => count,
      PageSizeAll() || null => null,
    };
    return controller.slicePage(matching, pageSize: size, pageToken: pageToken);
  }, arguments: <String, Object?>{'languageRanges': languageRanges});

  @override
  Future<Bible> getBible(int bibleId) => controller.trace(
    descriptor.id,
    'getBible',
    () => _requireBible(bibleId),
    arguments: <String, Object?>{'bibleId': bibleId},
  );

  @override
  Future<BibleIndex> getBibleIndex(int bibleId) =>
      controller.trace(descriptor.id, 'getBibleIndex', () {
        _requireBible(bibleId);
        return _index;
      }, arguments: <String, Object?>{'bibleId': bibleId});

  @override
  Future<Passage> getPassage(
    int bibleId,
    String passageId, {
    PassageFormat? format,
    bool? includeHeadings,
    bool? includeNotes,
  }) => controller.trace(
    descriptor.id,
    'getPassage',
    () {
      _requireBible(bibleId);
      final base = format == PassageFormat.html ? _htmlPassage : _textPassage;
      return base.id == passageId
          ? base
          : Passage(id: passageId, reference: passageId, content: base.content);
    },
    arguments: <String, Object?>{
      'bibleId': bibleId,
      'passageId': passageId,
      'format': format?.wireValue,
    },
  );

  @override
  Future<List<Book>> listBooks(int bibleId, {BibleCanon? canon}) =>
      controller.trace(descriptor.id, 'listBooks', () {
        _requireBible(bibleId);
        final books = _index.books ?? const <Book>[];
        if (canon == null) return books;
        return books.where((b) => b.canon == canon).toList();
      }, arguments: <String, Object?>{'bibleId': bibleId});

  @override
  Future<Book> getBook(int bibleId, String bookId) => controller.trace(
    descriptor.id,
    'getBook',
    () => _requireBook(bibleId, bookId),
    arguments: <String, Object?>{'bibleId': bibleId, 'bookId': bookId},
  );

  @override
  Future<List<Chapter>> listChapters(int bibleId, String bookId) =>
      controller.trace(
        descriptor.id,
        'listChapters',
        () => _requireBook(bibleId, bookId).chapters ?? const <Chapter>[],
        arguments: <String, Object?>{'bibleId': bibleId, 'bookId': bookId},
      );

  @override
  Future<Chapter> getChapter(int bibleId, String bookId, String chapterId) =>
      controller.trace(
        descriptor.id,
        'getChapter',
        () => _requireChapter(bibleId, bookId, chapterId),
        arguments: <String, Object?>{
          'bibleId': bibleId,
          'bookId': bookId,
          'chapterId': chapterId,
        },
      );

  @override
  Future<List<Verse>> listVerses(
    int bibleId,
    String bookId,
    String chapterId,
  ) => controller.trace(
    descriptor.id,
    'listVerses',
    () => _requireChapter(bibleId, bookId, chapterId).verses ?? const <Verse>[],
    arguments: <String, Object?>{
      'bibleId': bibleId,
      'bookId': bookId,
      'chapterId': chapterId,
    },
  );

  @override
  Future<Verse> getVerse(
    int bibleId,
    String bookId,
    String chapterId,
    String verseId,
  ) => controller.trace(descriptor.id, 'getVerse', () {
    final verses =
        _requireChapter(bibleId, bookId, chapterId).verses ?? const [];
    for (final v in verses) {
      if (v.id == verseId) return v;
    }
    throw YouVersionFixtures.notFoundException('Verse $verseId');
  }, arguments: <String, Object?>{'verseId': verseId});

  Bible _requireBible(int bibleId) {
    for (final b in _bibles) {
      if (b.id == bibleId) return b;
    }
    throw YouVersionFixtures.notFoundException('Bible $bibleId');
  }

  Book _requireBook(int bibleId, String bookId) {
    _requireBible(bibleId);
    for (final b in _index.books ?? const <Book>[]) {
      if (b.id == bookId) return b;
    }
    throw YouVersionFixtures.notFoundException('Book $bookId');
  }

  Chapter _requireChapter(int bibleId, String bookId, String chapterId) {
    final book = _requireBook(bibleId, bookId);
    for (final c in book.chapters ?? const <Chapter>[]) {
      if (c.id == chapterId) return c;
    }
    throw YouVersionFixtures.notFoundException('Chapter $chapterId');
  }
}

/// Stateful in-memory fake for [AudioBiblesNanoService].
final class FakeAudioBiblesNanoService implements AudioBiblesNanoService {
  /// Creates a [FakeAudioBiblesNanoService] backed by [controller].
  FakeAudioBiblesNanoService(
    this.controller, {
    List<AudioBible>? audioBibles,
    BibleIndex? index,
    AudioChapter? chapter,
  }) : _audioBibles = List<AudioBible>.of(
         audioBibles ?? <AudioBible>[YouVersionFixtures.audioBible],
       ),
       _index = index ?? YouVersionFixtures.bibleIndex,
       _chapter = chapter ?? YouVersionFixtures.audioChapter;

  final FakeYouVersionController controller;
  final List<AudioBible> _audioBibles;
  final BibleIndex _index;
  final AudioChapter _chapter;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpAudioBiblesNanoService.serviceDescriptor;

  @override
  Future<YouVersionPage<AudioBible>> listAudioBibles({
    int? bibleId,
    List<String>? languageRanges,
    List<String>? stableIds,
    int? pageSize,
    String? pageToken,
  }) => controller.trace(descriptor.id, 'listAudioBibles', () {
    final matching = _audioBibles.where((a) {
      if (bibleId != null && !a.bibleIds.contains(bibleId)) return false;
      if (languageRanges != null && !languageRanges.contains(a.languageTag)) {
        return false;
      }
      if (stableIds != null && !stableIds.contains(a.stableId)) return false;
      return true;
    }).toList();
    return controller.slicePage(
      matching,
      pageSize: pageSize,
      pageToken: pageToken,
    );
  });

  @override
  Future<AudioBible> getAudioBible(String audioBibleId) => controller.trace(
    descriptor.id,
    'getAudioBible',
    () => _requireAudioBible(audioBibleId),
    arguments: <String, Object?>{'audioBibleId': audioBibleId},
  );

  @override
  Future<BibleIndex> getAudioBibleIndex(String audioBibleId) =>
      controller.trace(descriptor.id, 'getAudioBibleIndex', () {
        _requireAudioBible(audioBibleId);
        return _index;
      }, arguments: <String, Object?>{'audioBibleId': audioBibleId});

  @override
  Future<List<Book>> listBooks(String audioBibleId) =>
      controller.trace(descriptor.id, 'listBooks', () {
        _requireAudioBible(audioBibleId);
        return _index.books ?? const <Book>[];
      }, arguments: <String, Object?>{'audioBibleId': audioBibleId});

  @override
  Future<Book> getBook(String audioBibleId, String bookId) => controller.trace(
    descriptor.id,
    'getBook',
    () {
      _requireAudioBible(audioBibleId);
      for (final b in _index.books ?? const <Book>[]) {
        if (b.id == bookId) return b;
      }
      throw YouVersionFixtures.notFoundException('Book $bookId');
    },
    arguments: <String, Object?>{
      'audioBibleId': audioBibleId,
      'bookId': bookId,
    },
  );

  @override
  Future<List<Chapter>> listChapters(String audioBibleId, String bookId) =>
      controller.trace(
        descriptor.id,
        'listChapters',
        () async => (await getBook(audioBibleId, bookId)).chapters ?? const [],
        arguments: <String, Object?>{
          'audioBibleId': audioBibleId,
          'bookId': bookId,
        },
      );

  @override
  Future<AudioChapter> getChapter(
    String audioBibleId,
    String bookId,
    String chapterId,
  ) => controller.trace(descriptor.id, 'getChapter', () {
    _requireAudioBible(audioBibleId);
    if (_chapter.id == chapterId) return _chapter;
    return AudioChapter(
      id: chapterId,
      passageId: '$bookId.$chapterId',
      durationMs: _chapter.durationMs,
      playbackSources: _chapter.playbackSources,
      timings: _chapter.timings,
    );
  }, arguments: <String, Object?>{'chapterId': chapterId});

  AudioBible _requireAudioBible(String id) {
    for (final a in _audioBibles) {
      if (a.id == id) return a;
    }
    throw YouVersionFixtures.notFoundException('AudioBible $id');
  }
}

/// Stateful in-memory fake for [VerseOfTheDayNanoService].
final class FakeVerseOfTheDayNanoService implements VerseOfTheDayNanoService {
  /// Creates a [FakeVerseOfTheDayNanoService] backed by [controller].
  FakeVerseOfTheDayNanoService(this.controller, {List<VerseOfTheDay>? entries})
    : _entries = List<VerseOfTheDay>.of(
        entries ?? YouVersionFixtures.verseOfTheDayCalendar,
      );

  final FakeYouVersionController controller;
  final List<VerseOfTheDay> _entries;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpVerseOfTheDayNanoService.serviceDescriptor;

  @override
  Future<List<VerseOfTheDay>> listVerseOfTheDays({
    List<String>? languageRanges,
  }) => controller.trace(
    descriptor.id,
    'listVerseOfTheDays',
    () => List<VerseOfTheDay>.unmodifiable(_entries),
    arguments: <String, Object?>{'languageRanges': languageRanges},
  );

  @override
  Future<VerseOfTheDay> getVerseOfTheDay(
    int day, {
    List<String>? languageRanges,
  }) => controller.trace(descriptor.id, 'getVerseOfTheDay', () {
    for (final entry in _entries) {
      if (entry.day == day) return entry;
    }
    throw YouVersionFixtures.notFoundException('Verse of the Day $day');
  }, arguments: <String, Object?>{'day': day});
}
