part of '../youversion_contract.dart';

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
