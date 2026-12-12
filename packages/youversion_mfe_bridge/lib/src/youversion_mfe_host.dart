import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_sdk/youversion_sdk.dart';

import 'service_scope.dart';

/// Headless L3 MFE bridge wiring a [YouVersionClient] and all 15 L1
/// nano-services into a [YouVersionServiceScope] and [YouVersionIntentBus].
final class YouVersionMfeHost {
  YouVersionMfeHost._({
    required this.client,
    required this.bus,
    required this.scope,
    required bool ownsClient,
    required bool ownsBus,
  }) : _ownsClient = ownsClient,
       _ownsBus = ownsBus;

  /// Starts a [YouVersionMfeHost], registering [client] and all 15 L1
  /// nano-services in [scope] and binding contract intent handlers on [bus].
  factory YouVersionMfeHost.start({
    required YouVersionClient client,
    YouVersionIntentBus? bus,
    YouVersionServiceScope? parentScope,
    bool closeClientOnDispose = false,
  }) {
    final effectiveBus = bus ?? InMemoryYouVersionIntentBus();
    final scope = parentScope == null
        ? YouVersionServiceScope()
        : parentScope.createChildScope();
    final host = YouVersionMfeHost._(
      client: client,
      bus: effectiveBus,
      scope: scope,
      ownsClient: closeClientOnDispose,
      ownsBus: bus == null,
    );
    host._registerScope();
    host._bindHandlers();
    return host;
  }

  /// Active L2 composition host.
  final YouVersionClient client;

  /// Contract bus serving intents and emitting domain events.
  final YouVersionIntentBus bus;

  /// DI scope containing [client] and every L1 nano-service interface.
  final YouVersionServiceScope scope;

  final bool _ownsClient;
  final bool _ownsBus;
  final List<YouVersionIntentSubscription> _subscriptions =
      <YouVersionIntentSubscription>[];
  bool _disposed = false;

  void _registerScope() {
    scope.registerSingleton<YouVersionClient>(
      client,
      dispose: _ownsClient ? client.close : null,
    );
    scope.registerSingleton<YouVersionIntentBus>(bus);
    scope.registerSingleton<YouVersionServiceRegistry>(client.registry);
    scope.registerSingleton<YouVersionServiceBoundary>(client.boundary);
    scope.registerSingleton<DataExchangeNanoService>(client.dataExchange);
    scope.registerSingleton<AppsNanoService>(client.apps);
    scope.registerSingleton<PermissionsNanoService>(client.permissions);
    scope.registerSingleton<BiblesNanoService>(client.bibles);
    scope.registerSingleton<AudioBiblesNanoService>(client.audioBibles);
    scope.registerSingleton<HighlightsNanoService>(client.highlights);
    scope.registerSingleton<NotesNanoService>(client.notes);
    scope.registerSingleton<SearchNanoService>(client.search);
    scope.registerSingleton<VerseOfTheDayNanoService>(client.verseOfTheDay);
    scope.registerSingleton<ImagesNanoService>(client.images);
    scope.registerSingleton<VideosNanoService>(client.videos);
    scope.registerSingleton<FontsNanoService>(client.fonts);
    scope.registerSingleton<LanguagesNanoService>(client.languages);
    scope.registerSingleton<LicensesNanoService>(client.licenses);
    scope.registerSingleton<OrganizationsNanoService>(client.organizations);
  }

  void _bindHandlers() {
    _subscriptions.addAll(<YouVersionIntentSubscription>[
      bus.registerIntentHandler<ListBiblesIntent, YouVersionPageResult>(
        (intent) => _runInBoundary(
          service: client.bibles,
          operation: 'listBibles',
          action: () async {
            final pageSize = intent.allPages
                ? const YouVersionPageSize.all()
                : intent.pageSize == null
                ? null
                : YouVersionPageSize.count(intent.pageSize!);
            final page = await client.bibles.listBibles(
              languageRanges: intent.languageRanges,
              allAvailable: intent.allAvailable,
              licenseId: intent.licenseId,
              pageSize: pageSize,
              fields: intent.fields,
              pageToken: intent.pageToken,
            );
            return YouVersionPageResult(
              items: <Map<String, Object?>>[
                for (final item in page.data) item.toJson(),
              ],
              nextPageToken: page.nextPageToken,
              totalSize: page.totalSize,
            );
          },
        ),
      ),
      bus.registerIntentHandler<GetBibleIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.bibles,
          operation: 'getBible',
          action: () async {
            final bible = await client.bibles.getBible(intent.bibleId);
            return YouVersionJsonResult(bible.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<GetBibleIndexIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.bibles,
          operation: 'getBibleIndex',
          action: () async {
            final index = await client.bibles.getBibleIndex(intent.bibleId);
            return YouVersionJsonResult(index.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<GetPassageIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.bibles,
          operation: 'getPassage',
          action: () async {
            final passage = await client.bibles.getPassage(
              intent.bibleId,
              intent.passageId,
              format: PassageFormat.tryParse(intent.format),
              includeHeadings: intent.includeHeadings,
              includeNotes: intent.includeNotes,
            );
            return YouVersionJsonResult(passage.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<ListBooksIntent, YouVersionListResult>(
        (intent) => _runInBoundary(
          service: client.bibles,
          operation: 'listBooks',
          action: () async {
            final books = await client.bibles.listBooks(
              intent.bibleId,
              canon: BibleCanon.tryParse(intent.canon),
            );
            return YouVersionListResult(<Map<String, Object?>>[
              for (final book in books) book.toJson(),
            ]);
          },
        ),
      ),
      bus.registerIntentHandler<ListChaptersIntent, YouVersionListResult>(
        (intent) => _runInBoundary(
          service: client.bibles,
          operation: 'listChapters',
          action: () async {
            final chapters = await client.bibles.listChapters(
              intent.bibleId,
              intent.bookId,
            );
            return YouVersionListResult(<Map<String, Object?>>[
              for (final chapter in chapters) chapter.toJson(),
            ]);
          },
        ),
      ),
      bus.registerIntentHandler<ListVersesIntent, YouVersionListResult>(
        (intent) => _runInBoundary(
          service: client.bibles,
          operation: 'listVerses',
          action: () async {
            final verses = await client.bibles.listVerses(
              intent.bibleId,
              intent.bookId,
              intent.chapterId,
            );
            return YouVersionListResult(<Map<String, Object?>>[
              for (final verse in verses) verse.toJson(),
            ]);
          },
        ),
      ),
      bus.registerIntentHandler<ListAudioBiblesIntent, YouVersionPageResult>(
        (intent) => _runInBoundary(
          service: client.audioBibles,
          operation: 'listAudioBibles',
          action: () async {
            final page = await client.audioBibles.listAudioBibles(
              bibleId: intent.bibleId,
              languageRanges: intent.languageRanges,
              stableIds: intent.stableIds,
              pageSize: intent.pageSize,
              pageToken: intent.pageToken,
            );
            return YouVersionPageResult(
              items: <Map<String, Object?>>[
                for (final item in page.data) item.toJson(),
              ],
              nextPageToken: page.nextPageToken,
              totalSize: page.totalSize,
            );
          },
        ),
      ),
      bus.registerIntentHandler<GetAudioChapterIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.audioBibles,
          operation: 'getChapter',
          action: () async {
            final chapter = await client.audioBibles.getChapter(
              intent.audioBibleId,
              intent.bookId,
              intent.chapterId,
            );
            return YouVersionJsonResult(chapter.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<GetVerseOfTheDayIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.verseOfTheDay,
          operation: 'getVerseOfTheDay',
          action: () async {
            final votd = await client.verseOfTheDay.getVerseOfTheDay(
              intent.day,
              languageRanges: intent.languageRanges,
            );
            return YouVersionJsonResult(votd.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<ListVerseOfTheDaysIntent, YouVersionListResult>(
        (intent) => _runInBoundary(
          service: client.verseOfTheDay,
          operation: 'listVerseOfTheDays',
          action: () async {
            final items = await client.verseOfTheDay.listVerseOfTheDays(
              languageRanges: intent.languageRanges,
            );
            return YouVersionListResult(<Map<String, Object?>>[
              for (final item in items) item.toJson(),
            ]);
          },
        ),
      ),
      bus.registerIntentHandler<SearchVersesIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.search,
          operation: 'searchVerses',
          action: () async {
            final res = await client.search.searchVerses(
              query: intent.query,
              bibleId: intent.bibleId,
              userIntent: SearchUserIntent.tryParse(intent.userIntent),
              pageSize: intent.pageSize,
              pageToken: intent.pageToken,
            );
            return YouVersionJsonResult(res.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<SearchUnifiedIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.search,
          operation: 'searchUnified',
          action: () async {
            final res = await client.search.searchUnified(
              query: intent.query,
              bibleId: intent.bibleId,
              languageRanges: intent.languageRanges,
              userIntent: SearchUserIntent.tryParse(intent.userIntent),
              fields: intent.fields,
            );
            return YouVersionJsonResult(res.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<SearchTopicsIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.search,
          operation: 'searchTopics',
          action: () async {
            final res = await client.search.searchTopics(
              query: intent.query,
              languageRanges: intent.languageRanges,
            );
            return YouVersionJsonResult(res.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<SearchQueriesIntent, YouVersionListResult>(
        (intent) => _runInBoundary(
          service: client.search,
          operation: 'listSearchQueries',
          action: () async {
            final res = await client.search.listSearchQueries(
              languageRanges: intent.languageRanges,
              query: intent.query,
              trending: intent.trending,
            );
            return YouVersionListResult(<Map<String, Object?>>[
              for (final item in res) item.toJson(),
            ]);
          },
        ),
      ),
      bus.registerIntentHandler<ListHighlightsIntent, YouVersionListResult>(
        (intent) => _runInBoundary(
          service: client.highlights,
          operation: 'listHighlights',
          action: () async {
            final res = await client.highlights.listHighlights(
              bibleId: intent.bibleId,
              passageId: intent.passageId,
              bearerToken: intent.bearerToken,
            );
            return YouVersionListResult(<Map<String, Object?>>[
              for (final item in res) item.toJson(),
            ]);
          },
        ),
      ),
      bus.registerIntentHandler<CreateHighlightIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.highlights,
          operation: 'createHighlight',
          action: () async {
            final created = await client.highlights.createHighlight(
              HighlightCreateRequest(
                requestId: intent.requestId,
                highlight: Highlight(
                  bibleId: intent.bibleId,
                  passageId: intent.passageId,
                  color: intent.color,
                ),
              ),
              bearerToken: intent.bearerToken,
            );
            bus.fireEvent(
              YouVersionResourceMutatedEvent(
                resourceType: 'highlight',
                operation: 'create',
                resourceId: '${created.bibleId}:${created.passageId}',
              ),
            );
            return YouVersionJsonResult(created.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<DeleteHighlightIntent, YouVersionEmptyResult>(
        (intent) => _runInBoundary(
          service: client.highlights,
          operation: 'deleteHighlight',
          action: () async {
            await client.highlights.deleteHighlight(
              passageId: intent.passageId,
              bibleId: intent.bibleId,
              bearerToken: intent.bearerToken,
            );
            bus.fireEvent(
              YouVersionResourceMutatedEvent(
                resourceType: 'highlight',
                operation: 'delete',
                resourceId: '${intent.bibleId}:${intent.passageId}',
              ),
            );
            return const YouVersionEmptyResult();
          },
        ),
      ),
      bus.registerIntentHandler<ListNotesIntent, YouVersionPageResult>(
        (intent) => _runInBoundary(
          service: client.notes,
          operation: 'listNotes',
          action: () async {
            final page = await client.notes.listNotes(
              passageId: intent.passageId,
              bibleId: intent.bibleId,
              pageSize: intent.pageSize,
              pageToken: intent.pageToken,
              bearerToken: intent.bearerToken,
            );
            return YouVersionPageResult(
              items: <Map<String, Object?>>[
                for (final item in page.data) item.toJson(),
              ],
              nextPageToken: page.nextPageToken,
              totalSize: page.totalSize,
            );
          },
        ),
      ),
      bus.registerIntentHandler<CreateNoteIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.notes,
          operation: 'createNote',
          action: () async {
            final passage = intent.bibleId != null && intent.passageId != null
                ? NotePassage(
                    bibleId: intent.bibleId!,
                    passageId: intent.passageId!,
                  )
                : null;
            final created = await client.notes.createNote(
              NoteCreateRequest(
                requestId: intent.requestId,
                title: intent.title,
                content: intent.content,
                color: intent.color,
                passage: passage,
                languageTag: intent.languageTag,
                tags: intent.tags,
                status: NoteStatus.fromWire(intent.status),
              ),
              bearerToken: intent.bearerToken,
            );
            bus.fireEvent(
              YouVersionResourceMutatedEvent(
                resourceType: 'note',
                operation: 'create',
                resourceId: created.id,
              ),
            );
            return YouVersionJsonResult(created.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<GetNoteIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.notes,
          operation: 'getNote',
          action: () async {
            final note = await client.notes.getNote(
              intent.noteId,
              bearerToken: intent.bearerToken,
            );
            return YouVersionJsonResult(note.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<UpdateNoteIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.notes,
          operation: 'updateNote',
          action: () async {
            final passage = intent.bibleId != null && intent.passageId != null
                ? NotePassage(
                    bibleId: intent.bibleId!,
                    passageId: intent.passageId!,
                  )
                : null;
            final updated = await client.notes.updateNote(
              intent.noteId,
              NoteUpdateRequest(
                title: intent.title,
                content: intent.content,
                color: intent.color,
                passage: passage,
                languageTag: intent.languageTag,
                tags: intent.tags,
                status: intent.status == null
                    ? null
                    : NoteStatus.fromWire(intent.status),
                clearTitle: intent.clearTitle,
                clearColor: intent.clearColor,
                clearLanguageTag: intent.clearLanguageTag,
                clearTags: intent.clearTags,
              ),
              bearerToken: intent.bearerToken,
            );
            bus.fireEvent(
              YouVersionResourceMutatedEvent(
                resourceType: 'note',
                operation: 'update',
                resourceId: updated.id,
              ),
            );
            return YouVersionJsonResult(updated.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<DeleteNoteIntent, YouVersionEmptyResult>(
        (intent) => _runInBoundary(
          service: client.notes,
          operation: 'deleteNote',
          action: () async {
            await client.notes.deleteNote(
              intent.noteId,
              bearerToken: intent.bearerToken,
            );
            bus.fireEvent(
              YouVersionResourceMutatedEvent(
                resourceType: 'note',
                operation: 'delete',
                resourceId: intent.noteId,
              ),
            );
            return const YouVersionEmptyResult();
          },
        ),
      ),
      bus.registerIntentHandler<ListImagesIntent, YouVersionPageResult>(
        (intent) => _runInBoundary(
          service: client.images,
          operation: 'listImages',
          action: () async {
            final page = await client.images.listImages(
              passageId: intent.passageId,
              languageRanges: intent.languageRanges,
              pageSize: intent.pageSize,
              pageToken: intent.pageToken,
            );
            return YouVersionPageResult(
              items: <Map<String, Object?>>[
                for (final item in page.data) item.toJson(),
              ],
              nextPageToken: page.nextPageToken,
              totalSize: page.totalSize,
            );
          },
        ),
      ),
      bus.registerIntentHandler<GetImageIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.images,
          operation: 'getImage',
          action: () async {
            final image = await client.images.getImage(intent.imageId);
            return YouVersionJsonResult(image.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<ListVideosIntent, YouVersionPageResult>(
        (intent) => _runInBoundary(
          service: client.videos,
          operation: 'listVideos',
          action: () async {
            final page = await client.videos.listVideos(
              pageSize: intent.pageSize,
              pageToken: intent.pageToken,
              organizationIds: intent.organizationIds,
              playlistIds: intent.playlistIds,
              languageRanges: intent.languageRanges,
              runtimeRanges: intent.runtimeRanges,
              acceptLanguage: intent.acceptLanguage,
            );
            return YouVersionPageResult(
              items: <Map<String, Object?>>[
                for (final item in page.data) item.toJson(),
              ],
              nextPageToken: page.nextPageToken,
              totalSize: page.totalSize,
            );
          },
        ),
      ),
      bus.registerIntentHandler<GetVideoIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.videos,
          operation: 'getVideo',
          action: () async {
            final video = await client.videos.getVideo(
              intent.videoId,
              acceptLanguage: intent.acceptLanguage,
            );
            return YouVersionJsonResult(video.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<ListFontsIntent, YouVersionListResult>(
        (intent) => _runInBoundary(
          service: client.fonts,
          operation: 'listFonts',
          action: () async {
            final fonts = await client.fonts.listFonts();
            return YouVersionListResult(<Map<String, Object?>>[
              for (final font in fonts) font.toJson(),
            ]);
          },
        ),
      ),
      bus.registerIntentHandler<GetFontStylesheetIntent, YouVersionTextResult>(
        (intent) => _runInBoundary(
          service: client.fonts,
          operation: 'getFontStylesheet',
          action: () async {
            final css = await client.fonts.getFontStylesheet(
              intent.fontId,
              appKey: intent.appKey,
            );
            return YouVersionTextResult(css, contentType: 'text/css');
          },
        ),
      ),
      bus.registerIntentHandler<ListLanguagesIntent, YouVersionPageResult>(
        (intent) => _runInBoundary(
          service: client.languages,
          operation: 'listLanguages',
          action: () async {
            final pageSize = intent.allPages
                ? const YouVersionPageSize.all()
                : intent.pageSize == null
                ? null
                : YouVersionPageSize.count(intent.pageSize!);
            final page = await client.languages.listLanguages(
              pageSize: pageSize,
              fields: intent.fields,
              pageToken: intent.pageToken,
              country: intent.country,
              biblesAvailable: intent.biblesAvailable,
              imagesAvailable: intent.imagesAvailable,
              acceptLanguage: intent.acceptLanguage,
            );
            return YouVersionPageResult(
              items: <Map<String, Object?>>[
                for (final item in page.data) item.toJson(),
              ],
              nextPageToken: page.nextPageToken,
              totalSize: page.totalSize,
            );
          },
        ),
      ),
      bus.registerIntentHandler<ListLicensesIntent, YouVersionListResult>(
        (intent) => _runInBoundary(
          service: client.licenses,
          operation: 'listLicenses',
          action: () async {
            final licenses = await client.licenses.listLicenses(
              bibleId: intent.bibleId,
              developerId: intent.developerId,
              allAvailable: intent.allAvailable,
              contentType: intent.contentType,
              bearerToken: intent.bearerToken,
            );
            return YouVersionListResult(<Map<String, Object?>>[
              for (final item in licenses) item.toJson(),
            ]);
          },
        ),
      ),
      bus.registerIntentHandler<ListOrganizationsIntent, YouVersionPageResult>(
        (intent) => _runInBoundary(
          service: client.organizations,
          operation: 'listOrganizations',
          action: () async {
            final pageSize = intent.allPages
                ? const YouVersionPageSize.all()
                : intent.pageSize == null
                ? null
                : YouVersionPageSize.count(intent.pageSize!);
            final page = await client.organizations.listOrganizations(
              bibleIds: intent.bibleIds,
              pageSize: pageSize,
              fields: intent.fields,
              pageToken: intent.pageToken,
              acceptLanguage: intent.acceptLanguage,
            );
            return YouVersionPageResult(
              items: <Map<String, Object?>>[
                for (final item in page.data) item.toJson(),
              ],
              nextPageToken: page.nextPageToken,
              totalSize: page.totalSize,
            );
          },
        ),
      ),
      bus.registerIntentHandler<GetAppIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.apps,
          operation: 'getApp',
          action: () async {
            final app = await client.apps.getApp(intent.appId);
            return YouVersionJsonResult(app.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<GetAppPermissionsIntent, YouVersionJsonResult>(
        (intent) => _runInBoundary(
          service: client.permissions,
          operation: 'getAppPermissions',
          action: () async {
            final perms = await client.permissions.getAppPermissions(
              intent.appId,
              bearerToken: intent.bearerToken,
            );
            return YouVersionJsonResult(perms.toJson());
          },
        ),
      ),
      bus.registerIntentHandler<
        CreateDataExchangeTokenIntent,
        YouVersionJsonResult
      >(
        (intent) => _runInBoundary(
          service: client.dataExchange,
          operation: 'createToken',
          action: () async {
            final token = await client.dataExchange.createToken(
              requestedPermissions: intent.requestedPermissions,
              bearerToken: intent.bearerToken,
              appKey: intent.appKey,
              appId: intent.appId,
            );
            bus.fireEvent(
              const YouVersionResourceMutatedEvent(
                resourceType: 'data_exchange_token',
                operation: 'create',
              ),
            );
            return YouVersionJsonResult(token.toJson());
          },
        ),
      ),
    ]);
  }

  Future<T> _runInBoundary<T>({
    required YouVersionNanoService service,
    required String operation,
    required Future<T> Function() action,
  }) async {
    final outcome = await client.execute<T>(
      service: service,
      operation: operation,
      action: action,
    );
    switch (outcome) {
      case YouVersionSuccess<T>(:final value):
        return value;
      case YouVersionFailure<T>(:final exception):
        bus.fireEvent(
          YouVersionServiceFaultEvent(
            serviceId: service.descriptor.id,
            operation: operation,
            code: exception.code,
            message: exception.message,
            statusCode: exception.statusCode,
          ),
        );
        throw YouVersionFaultException(
          code: exception.code,
          message: exception.message,
          statusCode: exception.statusCode,
          cause: exception,
        );
    }
  }

  /// Unsubscribes all handlers, disposes [scope], and closes owned [bus] and
  /// [client] resources.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    await scope.dispose();
    if (_ownsBus) {
      await bus.dispose();
    }
  }
}
