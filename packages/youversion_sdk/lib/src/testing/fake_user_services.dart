import '../../core.dart';
import '../services/services_registry.dart';
import 'fake_service_controller.dart';
import 'youversion_fixtures.dart';

/// Stateful in-memory fake for [DataExchangeNanoService].
final class FakeDataExchangeNanoService implements DataExchangeNanoService {
  /// Creates a [FakeDataExchangeNanoService] backed by [controller].
  FakeDataExchangeNanoService(
    this.controller, {
    DataExchangeToken? token,
    DataExchangeApprovalResponse? approvalResponse,
    DataExchangeRedirect? completeRedirect,
  }) : token = token ?? YouVersionFixtures.dataExchangeToken,
       approvalResponse =
           approvalResponse ??
           const DataExchangeApprovalPage(
             html: '<html><body>Approve permissions</body></html>',
           ),
       completeRedirect =
           completeRedirect ??
           DataExchangeRedirect(
             location: Uri.parse(
               'https://app.example.com/callback?data_exchange_status=granted&granted_permissions=highlights,notes',
             ),
             callbackResult: DataExchangeCallbackResult(
               status: DataExchangeCallbackStatus.granted,
               grantedPermissions: const <String>['highlights', 'notes'],
             ),
           );

  final FakeYouVersionController controller;
  DataExchangeToken token;
  DataExchangeApprovalResponse approvalResponse;
  DataExchangeRedirect completeRedirect;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpDataExchangeNanoService.serviceDescriptor;

  @override
  Future<DataExchangeToken> createToken({
    required List<String> requestedPermissions,
    String? bearerToken,
    String? appKey,
    String? appId,
  }) => controller.trace(
    descriptor.id,
    'createToken',
    () => token,
    arguments: <String, Object?>{'requestedPermissions': requestedPermissions},
  );

  @override
  Future<DataExchangeApprovalResponse> getApprovalPage({
    required String token,
    String? appKey,
    String? appId,
  }) => controller.trace(
    descriptor.id,
    'getApprovalPage',
    () => approvalResponse,
    arguments: <String, Object?>{'token': token},
  );

  @override
  Future<DataExchangeRedirect> completeApproval({
    String? token,
    String? bearerToken,
    String? appKey,
    String? appId,
  }) => controller.trace(
    descriptor.id,
    'completeApproval',
    () => completeRedirect,
    arguments: <String, Object?>{'token': token},
  );
}

/// Stateful in-memory fake for [AppsNanoService].
final class FakeAppsNanoService implements AppsNanoService {
  /// Creates a [FakeAppsNanoService] backed by [controller].
  FakeAppsNanoService(this.controller, {List<AppSummary>? apps})
    : _apps = <String, AppSummary>{
        for (final app
            in apps ?? const <AppSummary>[YouVersionFixtures.appSummary])
          app.appId: app,
      };

  final FakeYouVersionController controller;
  final Map<String, AppSummary> _apps;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpAppsNanoService.serviceDescriptor;

  @override
  Future<AppSummary> getApp(String appId) =>
      controller.trace(descriptor.id, 'getApp', () {
        final found = _apps[appId];
        if (found == null) {
          throw YouVersionFixtures.notFoundException('App $appId');
        }
        return found;
      }, arguments: <String, Object?>{'appId': appId});
}

/// Stateful in-memory fake for [PermissionsNanoService].
final class FakePermissionsNanoService implements PermissionsNanoService {
  /// Creates a [FakePermissionsNanoService] backed by [controller].
  FakePermissionsNanoService(
    this.controller, {
    AppPermissions? defaultPermissions,
  }) : defaultPermissions =
           defaultPermissions ?? YouVersionFixtures.appPermissions;

  final FakeYouVersionController controller;
  AppPermissions defaultPermissions;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpPermissionsNanoService.serviceDescriptor;

  @override
  Future<AppPermissions> getAppPermissions(
    String appId, {
    String? bearerToken,
  }) => controller.trace(
    descriptor.id,
    'getAppPermissions',
    () => defaultPermissions,
    arguments: <String, Object?>{'appId': appId},
  );
}

/// Stateful in-memory CRUD fake for [HighlightsNanoService].
final class FakeHighlightsNanoService implements HighlightsNanoService {
  /// Creates a [FakeHighlightsNanoService] seeded with initial highlights.
  FakeHighlightsNanoService(this.controller, {List<Highlight>? initial}) {
    reset(initial: initial);
  }

  final FakeYouVersionController controller;
  final Map<String, Highlight> _highlights = <String, Highlight>{};

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpHighlightsNanoService.serviceDescriptor;

  /// Restores stored highlights to [initial] (or [YouVersionFixtures.highlight]).
  void reset({List<Highlight>? initial}) {
    _highlights.clear();
    for (final h
        in initial ?? const <Highlight>[YouVersionFixtures.highlight]) {
      _highlights['${h.bibleId}:${h.passageId}'] = h;
    }
  }

  @override
  Future<List<Highlight>> listHighlights({
    required int bibleId,
    required String passageId,
    String? bearerToken,
  }) => controller.trace(descriptor.id, 'listHighlights', () {
    final hit = _highlights['$bibleId:$passageId'];
    return hit == null ? const <Highlight>[] : <Highlight>[hit];
  }, arguments: <String, Object?>{'bibleId': bibleId, 'passageId': passageId});

  @override
  Future<Highlight> createHighlight(
    HighlightCreateRequest request, {
    String? bearerToken,
  }) => controller.trace(descriptor.id, 'createHighlight', () {
    final key = '${request.highlight.bibleId}:${request.highlight.passageId}';
    _highlights[key] = request.highlight;
    return request.highlight;
  }, arguments: <String, Object?>{'requestId': request.requestId});

  @override
  Future<void> deleteHighlight({
    required String passageId,
    required int bibleId,
    String? bearerToken,
  }) => controller.trace(descriptor.id, 'deleteHighlight', () {
    _highlights.remove('$bibleId:$passageId');
  }, arguments: <String, Object?>{'bibleId': bibleId, 'passageId': passageId});
}

/// Stateful in-memory CRUD fake for [NotesNanoService].
final class FakeNotesNanoService implements NotesNanoService {
  /// Creates a [FakeNotesNanoService] seeded with initial notes.
  FakeNotesNanoService(this.controller, {List<Note>? initial}) {
    reset(initial: initial);
  }

  final FakeYouVersionController controller;
  final Map<String, Note> _notes = <String, Note>{};
  int _nextId = 100;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpNotesNanoService.serviceDescriptor;

  /// Restores stored notes to [initial] (or [YouVersionFixtures.note]).
  void reset({List<Note>? initial}) {
    _notes.clear();
    _nextId = 100;
    for (final note in initial ?? <Note>[YouVersionFixtures.note]) {
      _notes[note.id] = note;
    }
  }

  @override
  Future<YouVersionPage<Note>> listNotes({
    String? passageId,
    int? bibleId,
    int? pageSize,
    String? pageToken,
    String? bearerToken,
  }) => controller.trace(descriptor.id, 'listNotes', () {
    final matching = _notes.values.where((n) {
      if (passageId != null && n.passage?.passageId != passageId) {
        return false;
      }
      if (bibleId != null && n.passage?.bibleId != bibleId) return false;
      return true;
    }).toList();
    return controller.slicePage(
      matching,
      pageSize: pageSize,
      pageToken: pageToken,
    );
  }, arguments: <String, Object?>{'passageId': passageId, 'bibleId': bibleId});

  @override
  Future<Note> createNote(NoteCreateRequest request, {String? bearerToken}) =>
      controller.trace(descriptor.id, 'createNote', () {
        final now = DateTime.now().toUtc();
        final id = 'note-${++_nextId}';
        final note = Note(
          id: id,
          title: request.title,
          content: request.content,
          color: request.color,
          passage: request.passage,
          languageTag: request.languageTag,
          tags: request.tags,
          status: request.status,
          createdDt: now,
          updatedDt: now,
        );
        _notes[id] = note;
        return note;
      }, arguments: <String, Object?>{'requestId': request.requestId});

  @override
  Future<Note> getNote(String noteId, {String? bearerToken}) =>
      controller.trace(descriptor.id, 'getNote', () {
        final found = _notes[noteId];
        if (found == null) {
          throw YouVersionFixtures.notFoundException('Note $noteId');
        }
        return found;
      }, arguments: <String, Object?>{'noteId': noteId});

  @override
  Future<Note> updateNote(
    String noteId,
    NoteUpdateRequest request, {
    String? bearerToken,
  }) => controller.trace(descriptor.id, 'updateNote', () {
    final existing = _notes[noteId];
    if (existing == null) {
      throw YouVersionFixtures.notFoundException('Note $noteId');
    }
    final updated = Note(
      id: existing.id,
      title: request.clearTitle ? null : (request.title ?? existing.title),
      content: request.content ?? existing.content,
      color: request.clearColor ? null : (request.color ?? existing.color),
      passage: request.passage ?? existing.passage,
      languageTag: request.clearLanguageTag
          ? null
          : (request.languageTag ?? existing.languageTag),
      tags: request.clearTags ? null : (request.tags ?? existing.tags),
      status: request.status ?? existing.status,
      createdDt: existing.createdDt,
      updatedDt: DateTime.now().toUtc(),
    );
    _notes[noteId] = updated;
    return updated;
  }, arguments: <String, Object?>{'noteId': noteId});

  @override
  Future<void> deleteNote(String noteId, {String? bearerToken}) =>
      controller.trace(descriptor.id, 'deleteNote', () {
        if (_notes.remove(noteId) == null) {
          throw YouVersionFixtures.notFoundException('Note $noteId');
        }
      }, arguments: <String, Object?>{'noteId': noteId});
}
