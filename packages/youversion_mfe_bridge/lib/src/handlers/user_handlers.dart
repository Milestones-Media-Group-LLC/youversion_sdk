import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

import 'handler_support.dart';

/// Binds user highlights, notes, app metadata, permissions, and data-exchange
/// contract intents.
List<YouVersionIntentSubscription> registerUserHandlers(
  MfeHandlerContext ctx,
) => <YouVersionIntentSubscription>[
  ..._registerHighlightHandlers(ctx),
  ..._registerNoteReadHandlers(ctx),
  ..._registerNoteWriteHandlers(ctx),
  ..._registerAppAndExchangeHandlers(ctx),
];

List<YouVersionIntentSubscription> _registerHighlightHandlers(
  MfeHandlerContext ctx,
) {
  final highlights = ctx.client.highlights;
  return <YouVersionIntentSubscription>[
    ctx.bind<ListHighlightsIntent, YouVersionListResult>(
      highlights,
      'listHighlights',
      (i) async => ctx.toList(
        await highlights.listHighlights(
          bibleId: i.bibleId,
          passageId: i.passageId,
          bearerToken: i.bearerToken,
        ),
        (h) => h.toJson(),
      ),
    ),
    ctx.bind<CreateHighlightIntent, YouVersionJsonResult>(
      highlights,
      'createHighlight',
      (i) => _createHighlight(ctx, i),
    ),
    ctx.bind<DeleteHighlightIntent, YouVersionEmptyResult>(
      highlights,
      'deleteHighlight',
      (i) => _deleteHighlight(ctx, i),
    ),
  ];
}

Future<YouVersionJsonResult> _createHighlight(
  MfeHandlerContext ctx,
  CreateHighlightIntent i,
) async {
  final created = await ctx.client.highlights.createHighlight(
    HighlightCreateRequest(
      requestId: i.requestId,
      highlight: Highlight(
        bibleId: i.bibleId,
        passageId: i.passageId,
        color: i.color,
      ),
    ),
    bearerToken: i.bearerToken,
  );
  _emitMutation(
    ctx,
    'highlight',
    'create',
    '${created.bibleId}:${created.passageId}',
  );
  return YouVersionJsonResult(created.toJson());
}

Future<YouVersionEmptyResult> _deleteHighlight(
  MfeHandlerContext ctx,
  DeleteHighlightIntent i,
) async {
  await ctx.client.highlights.deleteHighlight(
    passageId: i.passageId,
    bibleId: i.bibleId,
    bearerToken: i.bearerToken,
  );
  _emitMutation(ctx, 'highlight', 'delete', '${i.bibleId}:${i.passageId}');
  return const YouVersionEmptyResult();
}

List<YouVersionIntentSubscription> _registerNoteReadHandlers(
  MfeHandlerContext ctx,
) {
  final notes = ctx.client.notes;
  return <YouVersionIntentSubscription>[
    ctx.bind<ListNotesIntent, YouVersionPageResult>(
      notes,
      'listNotes',
      (i) async => ctx.toPage(
        await notes.listNotes(
          passageId: i.passageId,
          bibleId: i.bibleId,
          pageSize: i.pageSize,
          pageToken: i.pageToken,
          bearerToken: i.bearerToken,
        ),
        (n) => n.toJson(),
      ),
    ),
    ctx.bind<GetNoteIntent, YouVersionJsonResult>(
      notes,
      'getNote',
      (i) async => YouVersionJsonResult(
        (await notes.getNote(i.noteId, bearerToken: i.bearerToken)).toJson(),
      ),
    ),
  ];
}

List<YouVersionIntentSubscription> _registerNoteWriteHandlers(
  MfeHandlerContext ctx,
) {
  final notes = ctx.client.notes;
  return <YouVersionIntentSubscription>[
    ctx.bind<CreateNoteIntent, YouVersionJsonResult>(notes, 'createNote', (
      i,
    ) async {
      final created = await notes.createNote(
        NoteCreateRequest(
          requestId: i.requestId,
          title: i.title,
          content: i.content,
          color: i.color,
          passage: _notePassage(i.bibleId, i.passageId),
          languageTag: i.languageTag,
          tags: i.tags,
          status: NoteStatus.fromWire(i.status),
        ),
        bearerToken: i.bearerToken,
      );
      _emitMutation(ctx, 'note', 'create', created.id);
      return YouVersionJsonResult(created.toJson());
    }),
    ctx.bind<UpdateNoteIntent, YouVersionJsonResult>(notes, 'updateNote', (
      i,
    ) async {
      final updated = await notes.updateNote(
        i.noteId,
        NoteUpdateRequest(
          title: i.title,
          content: i.content,
          color: i.color,
          passage: _notePassage(i.bibleId, i.passageId),
          languageTag: i.languageTag,
          tags: i.tags,
          status: i.status == null ? null : NoteStatus.fromWire(i.status),
          clearTitle: i.clearTitle,
          clearColor: i.clearColor,
          clearLanguageTag: i.clearLanguageTag,
          clearTags: i.clearTags,
        ),
        bearerToken: i.bearerToken,
      );
      _emitMutation(ctx, 'note', 'update', updated.id);
      return YouVersionJsonResult(updated.toJson());
    }),
    ctx.bind<DeleteNoteIntent, YouVersionEmptyResult>(notes, 'deleteNote', (
      i,
    ) async {
      await notes.deleteNote(i.noteId, bearerToken: i.bearerToken);
      _emitMutation(ctx, 'note', 'delete', i.noteId);
      return const YouVersionEmptyResult();
    }),
  ];
}

List<YouVersionIntentSubscription> _registerAppAndExchangeHandlers(
  MfeHandlerContext ctx,
) => <YouVersionIntentSubscription>[
  ctx.bind<GetAppIntent, YouVersionJsonResult>(
    ctx.client.apps,
    'getApp',
    (i) async =>
        YouVersionJsonResult((await ctx.client.apps.getApp(i.appId)).toJson()),
  ),
  ctx.bind<GetAppPermissionsIntent, YouVersionJsonResult>(
    ctx.client.permissions,
    'getAppPermissions',
    (i) async => YouVersionJsonResult(
      (await ctx.client.permissions.getAppPermissions(
        i.appId,
        bearerToken: i.bearerToken,
      )).toJson(),
    ),
  ),
  ctx.bind<CreateDataExchangeTokenIntent, YouVersionJsonResult>(
    ctx.client.dataExchange,
    'createToken',
    (i) async {
      final token = await ctx.client.dataExchange.createToken(
        requestedPermissions: i.requestedPermissions,
        bearerToken: i.bearerToken,
        appKey: i.appKey,
        appId: i.appId,
      );
      _emitMutation(ctx, 'data_exchange_token', 'create', null);
      return YouVersionJsonResult(token.toJson());
    },
  ),
];

NotePassage? _notePassage(int? bibleId, String? passageId) =>
    bibleId != null && passageId != null
    ? NotePassage(bibleId: bibleId, passageId: passageId)
    : null;

void _emitMutation(
  MfeHandlerContext ctx,
  String resourceType,
  String operation,
  String? resourceId,
) {
  ctx.bus.fireEvent(
    YouVersionResourceMutatedEvent(
      resourceType: resourceType,
      operation: operation,
      resourceId: resourceId,
    ),
  );
}
