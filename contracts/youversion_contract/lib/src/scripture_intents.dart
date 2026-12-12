part of '../youversion_contract.dart';

/// Requests a paginated list of Bibles (`GET /v1/bibles`).
@immutable
final class ListBiblesIntent extends YouVersionIntent {
  const ListBiblesIntent({
    required this.languageRanges,
    this.allAvailable,
    this.licenseId,
    this.pageSize,
    this.allPages = false,
    this.fields,
    this.pageToken,
  });

  final List<String> languageRanges;
  final bool? allAvailable;
  final int? licenseId;
  final int? pageSize;
  final bool allPages;
  final List<String>? fields;
  final String? pageToken;
}

/// Requests a single Bible by ID (`GET /v1/bibles/{bible_id}`).
@immutable
final class GetBibleIntent extends YouVersionIntent {
  const GetBibleIntent(this.bibleId);
  final int bibleId;
}

/// Requests the book/chapter/verse index (`GET /v1/bibles/{bible_id}/index`).
@immutable
final class GetBibleIndexIntent extends YouVersionIntent {
  const GetBibleIndexIntent(this.bibleId);
  final int bibleId;
}

/// Requests a formatted passage (`GET /v1/bibles/{bible_id}/passages/{passage_id}`).
@immutable
final class GetPassageIntent extends YouVersionIntent {
  const GetPassageIntent({
    required this.bibleId,
    required this.passageId,
    this.format,
    this.includeHeadings,
    this.includeNotes,
  });

  final int bibleId;
  final String passageId;
  final String? format;
  final bool? includeHeadings;
  final bool? includeNotes;
}

/// Requests books of a Bible (`GET /v1/bibles/{bible_id}/books`).
@immutable
final class ListBooksIntent extends YouVersionIntent {
  const ListBooksIntent({required this.bibleId, this.canon});
  final int bibleId;
  final String? canon;
}

/// Requests chapters of a book (`GET /v1/bibles/{bible_id}/books/{book_id}/chapters`).
@immutable
final class ListChaptersIntent extends YouVersionIntent {
  const ListChaptersIntent({required this.bibleId, required this.bookId});
  final int bibleId;
  final String bookId;
}

/// Requests verses of a chapter.
@immutable
final class ListVersesIntent extends YouVersionIntent {
  const ListVersesIntent({
    required this.bibleId,
    required this.bookId,
    required this.chapterId,
  });

  final int bibleId;
  final String bookId;
  final String chapterId;
}

/// Requests available audio Bibles (`GET /v1/audio-bibles`).
@immutable
final class ListAudioBiblesIntent extends YouVersionIntent {
  const ListAudioBiblesIntent({
    this.bibleId,
    this.languageRanges,
    this.stableIds,
    this.pageSize,
    this.pageToken,
  });

  final int? bibleId;
  final List<String>? languageRanges;
  final List<String>? stableIds;
  final int? pageSize;
  final String? pageToken;
}

/// Requests playback sources and timings for an audio chapter.
@immutable
final class GetAudioChapterIntent extends YouVersionIntent {
  const GetAudioChapterIntent({
    required this.audioBibleId,
    required this.bookId,
    required this.chapterId,
  });

  final String audioBibleId;
  final String bookId;
  final String chapterId;
}

/// Requests the Verse of the Day for [day] (`GET /v1/verse-of-the-days/{day}`).
@immutable
final class GetVerseOfTheDayIntent extends YouVersionIntent {
  const GetVerseOfTheDayIntent(this.day, {this.languageRanges});
  final int day;
  final List<String>? languageRanges;
}

/// Requests the full-year Verse of the Day calendar.
@immutable
final class ListVerseOfTheDaysIntent extends YouVersionIntent {
  const ListVerseOfTheDaysIntent({this.languageRanges});
  final List<String>? languageRanges;
}
