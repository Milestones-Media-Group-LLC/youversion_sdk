import 'dart:async';

import 'package:test/test.dart';
import 'package:youversion_contract/youversion_contract.dart';

void main() {
  group(
    'youversion_contract sealed hierarchy & InMemoryYouVersionIntentBus',
    () {
      test('exhaustive switch helpers cover sealed unions cleanly', () {
        const YouVersionIntent intent = GetBibleIntent(3034);
        final label = switch (intent) {
          ListBiblesIntent() => 'list_bibles',
          GetBibleIntent(:final bibleId) => 'bible:$bibleId',
          GetBibleIndexIntent() => 'index',
          GetPassageIntent() => 'passage',
          ListBooksIntent() => 'books',
          ListChaptersIntent() => 'chapters',
          ListVersesIntent() => 'verses',
          ListAudioBiblesIntent() => 'audio_bibles',
          GetAudioChapterIntent() => 'audio_chapter',
          GetVerseOfTheDayIntent() => 'votd',
          ListVerseOfTheDaysIntent() => 'votds',
          SearchVersesIntent() => 'search_verses',
          SearchUnifiedIntent() => 'search_unified',
          SearchTopicsIntent() => 'search_topics',
          SearchQueriesIntent() => 'search_queries',
          ListHighlightsIntent() => 'list_highlights',
          CreateHighlightIntent() => 'create_highlight',
          DeleteHighlightIntent() => 'delete_highlight',
          ListNotesIntent() => 'list_notes',
          CreateNoteIntent() => 'create_note',
          GetNoteIntent() => 'get_note',
          UpdateNoteIntent() => 'update_note',
          DeleteNoteIntent() => 'delete_note',
          ListImagesIntent() => 'list_images',
          GetImageIntent() => 'get_image',
          ListVideosIntent() => 'list_videos',
          GetVideoIntent() => 'get_video',
          ListFontsIntent() => 'list_fonts',
          GetFontStylesheetIntent() => 'font_css',
          ListLanguagesIntent() => 'list_languages',
          ListLicensesIntent() => 'list_licenses',
          ListOrganizationsIntent() => 'list_orgs',
          GetAppIntent() => 'get_app',
          GetAppPermissionsIntent() => 'get_perms',
          CreateDataExchangeTokenIntent() => 'dx_token',
          ExchangeAuthCodeIntent() => 'exchange_auth_code',
          RefreshAuthTokenIntent() => 'refresh_auth_token',
          GetOidcConfigurationIntent() => 'get_oidc_configuration',
          GetJwksIntent() => 'get_jwks',
        };
        expect(label, 'bible:3034');

        const secretVerifier = 'secret-pkce-verifier-value-for-redaction';
        const secretRefresh = 'secret-refresh-token-value-for-redaction';
        const ex = ExchangeAuthCodeIntent(
          code: 'secret-auth-code',
          redirectUri: 'https://app.example.com/cb',
          codeVerifier: secretVerifier,
        );
        expect(ex.toString(), isNot(contains('secret-auth-code')));
        expect(ex.toString(), isNot(contains(secretVerifier)));

        const rf = RefreshAuthTokenIntent(refreshToken: secretRefresh);
        expect(rf.toString(), isNot(contains(secretRefresh)));
      });

      test(
        'dispatches intents, traps faults and timeouts, and filters events',
        () async {
          final bus = InMemoryYouVersionIntentBus();
          final mutated = <YouVersionResourceMutatedEvent>[];
          final eventSub = bus.on<YouVersionResourceMutatedEvent>().listen(
            mutated.add,
          );

          final sub = bus
              .registerIntentHandler<GetBibleIntent, YouVersionJsonResult>(
                (intent) async => YouVersionJsonResult(<String, Object?>{
                  'id': intent.bibleId,
                }),
              );

          final ok = await bus.dispatch<GetBibleIntent, YouVersionJsonResult>(
            const GetBibleIntent(3034),
          );
          expect(ok, isA<YouVersionCompleted<YouVersionJsonResult>>());
          expect(
            (ok as YouVersionCompleted<YouVersionJsonResult>).result.data['id'],
            3034,
          );

          sub.cancel();
          final unhandled = await bus
              .dispatch<GetBibleIntent, YouVersionJsonResult>(
                const GetBibleIntent(3034),
              );
          expect(unhandled, isA<YouVersionFaulted<YouVersionJsonResult>>());
          expect(
            (unhandled as YouVersionFaulted<YouVersionJsonResult>).code,
            'unhandled_intent',
          );

          bus.registerIntentHandler<GetNoteIntent, YouVersionJsonResult>((
            _,
          ) async {
            throw const YouVersionFaultException(
              code: 'not_found',
              message: 'Missing note',
              statusCode: 404,
            );
          });
          final fault = await bus.dispatch<GetNoteIntent, YouVersionJsonResult>(
            const GetNoteIntent('missing'),
          );
          expect(fault, isA<YouVersionFaulted<YouVersionJsonResult>>());
          expect(
            (fault as YouVersionFaulted<YouVersionJsonResult>).statusCode,
            404,
          );
          expect(fault.code, 'not_found');

          bus.registerIntentHandler<ListFontsIntent, YouVersionListResult>((
            _,
          ) async {
            await Future<void>.delayed(const Duration(milliseconds: 60));
            return YouVersionListResult(const <Map<String, Object?>>[]);
          });
          final timedOut = await bus
              .dispatch<ListFontsIntent, YouVersionListResult>(
                const ListFontsIntent(),
                timeout: const Duration(milliseconds: 10),
              );
          expect(timedOut, isA<YouVersionFaulted<YouVersionListResult>>());
          expect(
            (timedOut as YouVersionFaulted<YouVersionListResult>).code,
            'timeout',
          );

          bus.fireEvent(
            const YouVersionResourceMutatedEvent(
              resourceType: 'note',
              operation: 'create',
              resourceId: 'n1',
            ),
          );
          await Future<void>.delayed(Duration.zero);
          expect(mutated, hasLength(1));
          expect(mutated.single.resourceId, 'n1');

          await eventSub.cancel();
          await bus.dispose();

          final afterDispose = await bus
              .dispatch<GetBibleIntent, YouVersionJsonResult>(
                const GetBibleIntent(111),
              );
          expect(afterDispose, isA<YouVersionFaulted<YouVersionJsonResult>>());
          expect(
            (afterDispose as YouVersionFaulted<YouVersionJsonResult>).code,
            'bus_disposed',
          );
        },
      );
    },
  );
}
