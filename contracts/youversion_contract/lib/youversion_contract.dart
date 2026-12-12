import 'dart:async';

import 'package:meta/meta.dart';

/// Canonical contract identifier shared across hosts and MFEs.
const String youVersionContractName = 'youversion';

/// Semantic version of the `youversion_contract` surface.
const String youVersionContractVersion = '0.1.0';

/// Exhaustive sealed root for all cross-MFE YouVersion intents.
sealed class YouVersionIntent {
  const YouVersionIntent();
}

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

/// Searches Bible verses (`GET /v1/search-verses`).
@immutable
final class SearchVersesIntent extends YouVersionIntent {
  const SearchVersesIntent({
    required this.query,
    required this.bibleId,
    this.userIntent,
    this.pageSize,
    this.pageToken,
  });

  final String query;
  final int bibleId;
  final String? userIntent;
  final int? pageSize;
  final String? pageToken;
}

/// Executes unified search (`GET /v1/search-unified`).
@immutable
final class SearchUnifiedIntent extends YouVersionIntent {
  const SearchUnifiedIntent({
    required this.query,
    required this.bibleId,
    required this.languageRanges,
    this.userIntent,
    this.fields,
  });

  final String query;
  final int bibleId;
  final List<String> languageRanges;
  final String? userIntent;
  final List<String>? fields;
}

/// Searches biblical topics (`GET /v1/search-topics`).
@immutable
final class SearchTopicsIntent extends YouVersionIntent {
  const SearchTopicsIntent({required this.query, required this.languageRanges});

  final String query;
  final List<String> languageRanges;
}

/// Requests query suggestions (`GET /v1/search-queries`).
@immutable
final class SearchQueriesIntent extends YouVersionIntent {
  const SearchQueriesIntent({
    required this.languageRanges,
    this.query,
    this.trending,
  });

  final List<String> languageRanges;
  final String? query;
  final bool? trending;
}

/// Lists user highlights (`GET /v1/highlights`).
@immutable
final class ListHighlightsIntent extends YouVersionIntent {
  const ListHighlightsIntent({
    required this.bibleId,
    required this.passageId,
    this.bearerToken,
  });

  final int bibleId;
  final String passageId;
  final String? bearerToken;
}

/// Creates a user highlight (`POST /v1/highlights`).
@immutable
final class CreateHighlightIntent extends YouVersionIntent {
  const CreateHighlightIntent({
    required this.requestId,
    required this.bibleId,
    required this.passageId,
    required this.color,
    this.bearerToken,
  });

  final String requestId;
  final int bibleId;
  final String passageId;
  final String color;
  final String? bearerToken;
}

/// Deletes a user highlight (`DELETE /v1/highlights/{passage_id}`).
@immutable
final class DeleteHighlightIntent extends YouVersionIntent {
  const DeleteHighlightIntent({
    required this.passageId,
    required this.bibleId,
    this.bearerToken,
  });

  final String passageId;
  final int bibleId;
  final String? bearerToken;
}

/// Lists user notes (`GET /v1/notes`).
@immutable
final class ListNotesIntent extends YouVersionIntent {
  const ListNotesIntent({
    this.passageId,
    this.bibleId,
    this.pageSize,
    this.pageToken,
    this.bearerToken,
  });

  final String? passageId;
  final int? bibleId;
  final int? pageSize;
  final String? pageToken;
  final String? bearerToken;
}

/// Creates a user note (`POST /v1/notes`).
@immutable
final class CreateNoteIntent extends YouVersionIntent {
  const CreateNoteIntent({
    required this.requestId,
    required this.content,
    this.status = 'private',
    this.title,
    this.color,
    this.bibleId,
    this.passageId,
    this.languageTag,
    this.tags,
    this.bearerToken,
  });

  final String requestId;
  final String content;
  final String status;
  final String? title;
  final String? color;
  final int? bibleId;
  final String? passageId;
  final String? languageTag;
  final List<String>? tags;
  final String? bearerToken;
}

/// Fetches a single user note (`GET /v1/notes/{note_id}`).
@immutable
final class GetNoteIntent extends YouVersionIntent {
  const GetNoteIntent(this.noteId, {this.bearerToken});
  final String noteId;
  final String? bearerToken;
}

/// Partially updates a user note (`PATCH /v1/notes/{note_id}`).
@immutable
final class UpdateNoteIntent extends YouVersionIntent {
  const UpdateNoteIntent({
    required this.noteId,
    this.title,
    this.content,
    this.color,
    this.bibleId,
    this.passageId,
    this.languageTag,
    this.tags,
    this.status,
    this.clearTitle = false,
    this.clearColor = false,
    this.clearLanguageTag = false,
    this.clearTags = false,
    this.bearerToken,
  });

  final String noteId;
  final String? title;
  final String? content;
  final String? color;
  final int? bibleId;
  final String? passageId;
  final String? languageTag;
  final List<String>? tags;
  final String? status;
  final bool clearTitle;
  final bool clearColor;
  final bool clearLanguageTag;
  final bool clearTags;
  final String? bearerToken;
}

/// Deletes a user note (`DELETE /v1/notes/{note_id}`).
@immutable
final class DeleteNoteIntent extends YouVersionIntent {
  const DeleteNoteIntent(this.noteId, {this.bearerToken});
  final String noteId;
  final String? bearerToken;
}

/// Lists verse-art images (`GET /v1/images`).
@immutable
final class ListImagesIntent extends YouVersionIntent {
  const ListImagesIntent({
    this.passageId,
    this.languageRanges,
    this.pageSize,
    this.pageToken,
  });

  final String? passageId;
  final List<String>? languageRanges;
  final int? pageSize;
  final String? pageToken;
}

/// Fetches a single verse-art image (`GET /v1/images/{image_id}`).
@immutable
final class GetImageIntent extends YouVersionIntent {
  const GetImageIntent(this.imageId);
  final String imageId;
}

/// Lists videos (`GET /v1/videos`).
@immutable
final class ListVideosIntent extends YouVersionIntent {
  const ListVideosIntent({
    this.pageSize,
    this.pageToken,
    this.organizationIds,
    this.playlistIds,
    this.languageRanges,
    this.runtimeRanges,
    this.acceptLanguage,
  });

  final int? pageSize;
  final String? pageToken;
  final List<String>? organizationIds;
  final List<int>? playlistIds;
  final List<String>? languageRanges;
  final List<String>? runtimeRanges;
  final String? acceptLanguage;
}

/// Fetches a single video (`GET /v1/videos/{video_id}`).
@immutable
final class GetVideoIntent extends YouVersionIntent {
  const GetVideoIntent(this.videoId, {this.acceptLanguage});
  final String videoId;
  final String? acceptLanguage;
}

/// Lists supported font families (`GET /v1/fonts`).
@immutable
final class ListFontsIntent extends YouVersionIntent {
  const ListFontsIntent();
}

/// Fetches a font CSS stylesheet (`GET /v1/fonts/{font_id}/stylesheet`).
@immutable
final class GetFontStylesheetIntent extends YouVersionIntent {
  const GetFontStylesheetIntent(this.fontId, {this.appKey});
  final int fontId;
  final String? appKey;
}

/// Lists supported languages (`GET /v1/languages`).
@immutable
final class ListLanguagesIntent extends YouVersionIntent {
  const ListLanguagesIntent({
    this.pageSize,
    this.allPages = false,
    this.fields,
    this.pageToken,
    this.country,
    this.biblesAvailable,
    this.imagesAvailable,
    this.acceptLanguage,
  });

  final int? pageSize;
  final bool allPages;
  final List<String>? fields;
  final String? pageToken;
  final String? country;
  final bool? biblesAvailable;
  final bool? imagesAvailable;
  final String? acceptLanguage;
}

/// Lists licenses (`GET /v1/licenses`).
@immutable
final class ListLicensesIntent extends YouVersionIntent {
  const ListLicensesIntent({
    this.bibleId,
    this.developerId,
    this.allAvailable,
    this.contentType,
    this.bearerToken,
  });

  final int? bibleId;
  final String? developerId;
  final bool? allAvailable;
  final String? contentType;
  final String? bearerToken;
}

/// Lists organizations (`GET /v1/organizations`).
@immutable
final class ListOrganizationsIntent extends YouVersionIntent {
  const ListOrganizationsIntent({
    this.bibleIds,
    this.pageSize,
    this.allPages = false,
    this.fields,
    this.pageToken,
    this.acceptLanguage,
  });

  final List<int>? bibleIds;
  final int? pageSize;
  final bool allPages;
  final List<String>? fields;
  final String? pageToken;
  final String? acceptLanguage;
}

/// Fetches app metadata (`GET /v1/apps/{app_id}`).
@immutable
final class GetAppIntent extends YouVersionIntent {
  const GetAppIntent(this.appId);
  final String appId;
}

/// Fetches granted permissions (`GET /v1/apps/{app_id}/permissions`).
@immutable
final class GetAppPermissionsIntent extends YouVersionIntent {
  const GetAppPermissionsIntent(this.appId, {this.bearerToken});
  final String appId;
  final String? bearerToken;
}

/// Creates a data exchange token (`POST /data-exchange/token`).
@immutable
final class CreateDataExchangeTokenIntent extends YouVersionIntent {
  const CreateDataExchangeTokenIntent({
    required this.requestedPermissions,
    this.bearerToken,
    this.appKey,
    this.appId,
  });

  final List<String> requestedPermissions;
  final String? bearerToken;
  final String? appKey;
  final String? appId;
}

/// Exhaustive sealed root for all cross-MFE YouVersion results.
sealed class YouVersionResult {
  const YouVersionResult();
}

/// Single JSON object payload returned by an intent handler.
@immutable
final class YouVersionJsonResult extends YouVersionResult {
  /// Creates a JSON object result.
  YouVersionJsonResult(Map<String, Object?> data)
    : data = Map<String, Object?>.unmodifiable(data);

  final Map<String, Object?> data;
}

/// Collection of serialized JSON objects returned by an intent handler.
@immutable
final class YouVersionListResult extends YouVersionResult {
  /// Creates a list result.
  YouVersionListResult(List<Map<String, Object?>> items)
    : items = List<Map<String, Object?>>.unmodifiable(items);

  final List<Map<String, Object?>> items;
}

/// Paginated list of serialized JSON objects returned by an intent handler.
@immutable
final class YouVersionPageResult extends YouVersionResult {
  /// Creates a paginated result.
  YouVersionPageResult({
    required List<Map<String, Object?>> items,
    this.nextPageToken,
    this.totalSize,
  }) : items = List<Map<String, Object?>>.unmodifiable(items);

  final List<Map<String, Object?>> items;
  final String? nextPageToken;
  final int? totalSize;
}

/// Plain text or CSS stylesheet result returned by an intent handler.
@immutable
final class YouVersionTextResult extends YouVersionResult {
  /// Creates a text result.
  const YouVersionTextResult(this.text, {this.contentType = 'text/plain'});

  final String text;
  final String contentType;
}

/// Empty success result (e.g. HTTP 204 Delete).
@immutable
final class YouVersionEmptyResult extends YouVersionResult {
  /// Creates an empty result.
  const YouVersionEmptyResult();
}

/// Exhaustive sealed root for asynchronous domain events emitted on the bus.
sealed class YouVersionEvent {
  const YouVersionEvent();
}

/// Emitted after a write/mutation operation succeeds (`highlight`, `note`,
/// `data_exchange_token`).
@immutable
final class YouVersionResourceMutatedEvent extends YouVersionEvent {
  /// Creates a resource mutation event.
  const YouVersionResourceMutatedEvent({
    required this.resourceType,
    required this.operation,
    this.resourceId,
  });

  final String resourceType;
  final String operation;
  final String? resourceId;
}

/// Emitted when a nano-service boundary captures a fault during bus dispatch.
@immutable
final class YouVersionServiceFaultEvent extends YouVersionEvent {
  /// Creates a fault telemetry event.
  const YouVersionServiceFaultEvent({
    required this.serviceId,
    required this.operation,
    required this.code,
    required this.message,
    this.statusCode,
  });

  final String serviceId;
  final String operation;
  final String code;
  final String message;
  final int? statusCode;
}

/// Pure-Dart fault exception thrown inside intent handlers to transmit
/// structured status codes and error codes across [YouVersionIntentBus].
@immutable
final class YouVersionFaultException implements Exception {
  /// Creates a structured bus fault exception.
  const YouVersionFaultException({
    required this.code,
    required this.message,
    this.statusCode,
    this.cause,
  });

  final String code;
  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() =>
      'YouVersionFaultException(statusCode=$statusCode, code=$code: $message)';
}

/// Exhaustive resolution returned by [YouVersionIntentBus.dispatch].
sealed class YouVersionResolution<R extends YouVersionResult> {
  const YouVersionResolution();
}

/// Completed intent resolution containing typed [result].
@immutable
final class YouVersionCompleted<R extends YouVersionResult>
    extends YouVersionResolution<R> {
  /// Creates a completed resolution.
  const YouVersionCompleted(this.result);

  final R result;
}

/// Fault-contained intent failure returned without throwing to callers.
@immutable
final class YouVersionFaulted<R extends YouVersionResult>
    extends YouVersionResolution<R> {
  /// Creates a faulted resolution.
  const YouVersionFaulted({
    required this.code,
    required this.message,
    this.statusCode,
    this.cause,
  });

  final String code;
  final String message;
  final int? statusCode;
  final Object? cause;
}

/// Cancellation handle returned when registering an intent handler.
abstract interface class YouVersionIntentSubscription {
  /// Removes the registered handler from the bus.
  void cancel();
}

/// Typed intent/event contract bus decoupling feature MFEs from HTTP/SDK code.
abstract interface class YouVersionIntentBus {
  /// Registers an async handler for intent type [I] returning [R].
  YouVersionIntentSubscription registerIntentHandler<
    I extends YouVersionIntent,
    R extends YouVersionResult
  >(Future<R> Function(I intent) handler);

  /// Dispatches [intent] and returns either [YouVersionCompleted] or
  /// [YouVersionFaulted].
  Future<YouVersionResolution<R>> dispatch<
    I extends YouVersionIntent,
    R extends YouVersionResult
  >(I intent, {Duration? timeout});

  /// Subscribes to broadcast events of type [E].
  Stream<E> on<E extends YouVersionEvent>();

  /// Broadcasts an event to listeners.
  void fireEvent(YouVersionEvent event);

  /// Releases bus streams and registered handlers.
  Future<void> dispose();
}

/// Default in-memory [YouVersionIntentBus] implementation.
final class InMemoryYouVersionIntentBus implements YouVersionIntentBus {
  final Map<Type, Future<YouVersionResult> Function(YouVersionIntent)>
  _handlers = <Type, Future<YouVersionResult> Function(YouVersionIntent)>{};
  final StreamController<YouVersionEvent> _events =
      StreamController<YouVersionEvent>.broadcast();

  bool _disposed = false;

  @override
  YouVersionIntentSubscription registerIntentHandler<
    I extends YouVersionIntent,
    R extends YouVersionResult
  >(Future<R> Function(I intent) handler) {
    if (_disposed) {
      throw StateError('Cannot register handler on a disposed bus.');
    }
    Future<YouVersionResult> wrapper(YouVersionIntent intent) =>
        handler(intent as I);
    _handlers[I] = wrapper;
    return _Subscription(() {
      if (identical(_handlers[I], wrapper)) {
        _handlers.remove(I);
      }
    });
  }

  @override
  Future<YouVersionResolution<R>> dispatch<
    I extends YouVersionIntent,
    R extends YouVersionResult
  >(I intent, {Duration? timeout}) async {
    if (_disposed) {
      return YouVersionFaulted<R>(
        code: 'bus_disposed',
        message: 'Cannot dispatch ${intent.runtimeType} on a disposed bus.',
      );
    }
    final handler = _handlers[intent.runtimeType];
    if (handler == null) {
      return YouVersionFaulted<R>(
        code: 'unhandled_intent',
        message: 'No handler registered for ${intent.runtimeType}.',
      );
    }
    try {
      final future = handler(intent);
      final rawResult = timeout == null
          ? await future
          : await future.timeout(timeout);
      return YouVersionCompleted<R>(rawResult as R);
    } on TimeoutException catch (err) {
      return YouVersionFaulted<R>(
        code: 'timeout',
        message: 'Intent ${intent.runtimeType} timed out.',
        cause: err,
      );
    } on YouVersionFaultException catch (err) {
      return YouVersionFaulted<R>(
        code: err.code,
        message: err.message,
        statusCode: err.statusCode,
        cause: err.cause ?? err,
      );
    } on Object catch (err) {
      return YouVersionFaulted<R>(
        code: 'handler_error',
        message: err.toString(),
        cause: err,
      );
    }
  }

  @override
  Stream<E> on<E extends YouVersionEvent>() =>
      _events.stream.where((event) => event is E).cast<E>();

  @override
  void fireEvent(YouVersionEvent event) {
    if (!_disposed && !_events.isClosed) {
      _events.add(event);
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _handlers.clear();
    await _events.close();
  }
}

final class _Subscription implements YouVersionIntentSubscription {
  _Subscription(this._onCancel);

  final void Function() _onCancel;
  bool _cancelled = false;

  @override
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _onCancel();
  }
}
