import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/youversion_pagination.dart';
import '../../core/youversion_transport.dart';
import 'notes_models.dart';

/// L1 Nano-Service interface covering all 5 Notes API endpoints.
abstract interface class NotesNanoService implements YouVersionNanoService {
  /// `GET /v1/notes` — Retrieves a paginated collection of notes.
  Future<YouVersionPage<Note>> listNotes({
    String? passageId,
    int? bibleId,
    int? pageSize,
    String? pageToken,
    String? bearerToken,
  });

  /// `POST /v1/notes` — Creates a new note.
  Future<Note> createNote(NoteCreateRequest request, {String? bearerToken});

  /// `GET /v1/notes/{note_id}` — Retrieves a note by ID.
  Future<Note> getNote(String noteId, {String? bearerToken});

  /// `PATCH /v1/notes/{note_id}` — Updates a note partially.
  Future<Note> updateNote(
    String noteId,
    NoteUpdateRequest request, {
    String? bearerToken,
  });

  /// `DELETE /v1/notes/{note_id}` — Deletes a note by ID.
  Future<void> deleteNote(String noteId, {String? bearerToken});
}

/// Default HTTP implementation of [NotesNanoService].
final class HttpNotesNanoService implements NotesNanoService {
  /// Creates an [HttpNotesNanoService] bound to a [YouVersionTransport].
  const HttpNotesNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.notes',
        resourceGroup: 'notes',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.userBearerRequired,
        endpoints: const <String>[
          'GET /v1/notes',
          'POST /v1/notes',
          'GET /v1/notes/{note_id}',
          'PATCH /v1/notes/{note_id}',
          'DELETE /v1/notes/{note_id}',
        ],
        capabilities: const <String>[
          'list_notes',
          'create_note',
          'get_note',
          'update_note',
          'delete_note',
        ],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<YouVersionPage<Note>> listNotes({
    String? passageId,
    int? bibleId,
    int? pageSize,
    String? pageToken,
    String? bearerToken,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/notes',
      queryParameters: <String, Object?>{
        'passage_id': passageId,
        'bible_id': bibleId,
        'page_size': pageSize,
        'page_token': pageToken,
      },
      bearerToken: bearerToken,
    );
    if (json == null) return const YouVersionPage<Note>.empty();
    return YouVersionPage<Note>(
      data: readModelList<Note>(json, 'data', Note.fromJson),
      nextPageToken: readNullableString(json, 'next_page_token'),
      totalSize: readNullableInt(json, 'total_size'),
    );
  }

  @override
  Future<Note> createNote(
    NoteCreateRequest request, {
    String? bearerToken,
  }) async {
    final json = await _transport.postJson(
      '/v1/notes',
      body: request.toJson(),
      bearerToken: bearerToken,
    );
    return Note.fromJson(json);
  }

  @override
  Future<Note> getNote(String noteId, {String? bearerToken}) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(noteId);
    final json = await _transport.getJson(
      '/v1/notes/$encodedId',
      bearerToken: bearerToken,
    );
    return Note.fromJson(json);
  }

  @override
  Future<Note> updateNote(
    String noteId,
    NoteUpdateRequest request, {
    String? bearerToken,
  }) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(noteId);
    final json = await _transport.patchJson(
      '/v1/notes/$encodedId',
      body: request.toJson(),
      bearerToken: bearerToken,
    );
    return Note.fromJson(json);
  }

  @override
  Future<void> deleteNote(String noteId, {String? bearerToken}) async {
    final encodedId = HttpYouVersionTransport.encodePathSegment(noteId);
    await _transport.deleteNoContent(
      '/v1/notes/$encodedId',
      bearerToken: bearerToken,
    );
  }
}
