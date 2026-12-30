import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:youversion_platform_sdk/apps.dart';
import 'package:youversion_platform_sdk/core.dart';
import 'package:youversion_platform_sdk/data_exchange.dart';
import 'package:youversion_platform_sdk/highlights.dart';
import 'package:youversion_platform_sdk/notes.dart';
import 'package:youversion_platform_sdk/permissions.dart';

void main() {
  group('HttpDataExchangeNanoService (3 endpoints)', () {
    test('handles token creation, HTML approval page, and 303 redirects', () async {
      final requests = <http.Request>[];
      var getMode = 'html';

      final transport = HttpYouVersionTransport(
        config: YouVersionClientConfig.production(
          appKey: 'pub-key',
          appId: 'app-uuid',
          bearerToken: 'user-jwt',
        ),
        httpClient: MockClient((request) async {
          requests.add(request);
          if (request.method == 'POST' &&
              request.url.path == '/data-exchange/token') {
            return http.Response(
              jsonEncode(<String, Object?>{
                'token': 'dx_tok_1',
                'token_type': 'data_exchange',
                'expires_in': 300,
              }),
              201,
            );
          }
          if (request.method == 'GET' && request.url.path == '/data-exchange') {
            if (getMode == 'html') {
              return http.Response('<html>Approve highlights?</html>', 200);
            }
            return http.Response(
              '',
              303,
              headers: <String, String>{
                'location':
                    'https://app.example.com/cb?data_exchange_status=granted&granted_permissions=highlights',
              },
            );
          }
          if (request.method == 'POST' &&
              request.url.path == '/data-exchange') {
            return http.Response(
              '',
              303,
              headers: <String, String>{
                'location':
                    'https://app.example.com/cb?data_exchange_status=cancelled&denied_permissions=highlights&error=access_denied',
              },
            );
          }
          return http.Response('Bad request', 400);
        }),
      );

      final service = HttpDataExchangeNanoService(transport);

      final token = await service.createToken(
        requestedPermissions: const <String>['highlights'],
      );
      expect(token.token, 'dx_tok_1');
      expect(token.tokenType, 'data_exchange');
      expect(token.expiresIn, 300);
      expect(jsonDecode(requests.last.body), <String, Object?>{
        'requested_permissions': <String>['highlights'],
      });
      expect(requests.last.headers['authorization'], 'Bearer user-jwt');

      final page = await service.getApprovalPage(token: 'dx_tok_1');
      expect(page, isA<DataExchangeApprovalPage>());
      expect(
        (page as DataExchangeApprovalPage).html,
        '<html>Approve highlights?</html>',
      );
      expect(requests.last.followRedirects, isFalse);
      expect(requests.last.url.queryParameters['token'], 'dx_tok_1');
      expect(requests.last.url.queryParameters['x-yvp-app-key'], 'pub-key');

      getMode = 'redirect';
      final preApproved = await service.getApprovalPage(token: 'dx_tok_2');
      expect(preApproved, isA<DataExchangeRedirect>());
      final granted = preApproved as DataExchangeRedirect;
      expect(granted.callbackResult, isA<DataExchangeCallbackGranted>());
      expect(granted.callbackResult.status, DataExchangeCallbackStatus.granted);
      switch (granted.callbackResult) {
        case DataExchangeCallbackGranted(
          :final grantedPermissions,
          :final deniedPermissions,
        ):
          expect(grantedPermissions, const <String>['highlights']);
          expect(deniedPermissions, isEmpty);
        case DataExchangeCallbackCancelled() ||
            DataExchangeCallbackError() ||
            DataExchangeCallbackUnknown():
          fail('Expected DataExchangeCallbackGranted');
      }

      final cancelled = await service.completeApproval(token: 'dx_tok_1');
      expect(cancelled.callbackResult, isA<DataExchangeCallbackCancelled>());
      expect(
        cancelled.callbackResult.status,
        DataExchangeCallbackStatus.cancelled,
      );

      final errCallback = DataExchangeCallbackResult.fromUri(
        Uri.parse(
          'https://app.example.com/callback?data_exchange_status=error'
          '&error=access_denied&error_description=User%20denied',
        ),
      );
      expect(errCallback, isA<DataExchangeCallbackError>());
      expect(_describeCallback(errCallback), 'error:access_denied:User denied');

      final unknownCallback = DataExchangeCallbackResult.fromUri(
        Uri.parse(
          'https://app.example.com/callback?data_exchange_status=weird',
        ),
      );
      expect(unknownCallback, isA<DataExchangeCallbackUnknown>());
      expect(_describeCallback(unknownCallback), 'unknown:weird');

      // Missing Location header on 303 throws YouVersionDecodingException and redacts query keys.
      final badRedirectTransport = HttpYouVersionTransport(
        config: YouVersionClientConfig.production(
          appKey: 'pub-key-secret',
          appId: 'app-1',
        ),
        httpClient: MockClient((_) async => http.Response('', 303)),
      );
      await expectLater(
        () => HttpDataExchangeNanoService(
          badRedirectTransport,
        ).completeApproval(token: 'tok-secret'),
        throwsA(
          isA<YouVersionDecodingException>()
              .having((e) => e.statusCode, 'statusCode', 303)
              .having(
                (e) => e.uri?.queryParameters['x-yvp-app-key'],
                'redacted x-yvp-app-key',
                '<redacted>',
              )
              .having(
                (e) => e.uri?.queryParameters['token'],
                'redacted token',
                '<redacted>',
              ),
        ),
      );
    });
  });

  group('Apps and Permissions nano-services', () {
    test('fetches app summary and app permissions', () async {
      final transport = HttpYouVersionTransport(
        config: YouVersionClientConfig.production(
          appKey: 'app-key',
          bearerToken: 'user-jwt',
        ),
        httpClient: MockClient((request) async {
          if (request.url.path == '/v1/apps/app-123') {
            return http.Response(
              jsonEncode(<String, Object?>{
                'app_id': 'app-123',
                'name': 'Jesus + Football',
                'description': 'Discipleship app',
                'website_url': 'https://jesusandfootball.org',
                'status': 'live',
              }),
              200,
            );
          }
          if (request.url.path == '/v1/apps/app-123/permissions') {
            return http.Response(
              jsonEncode(<String, Object?>{
                'permissions': <String>['highlights'],
              }),
              200,
            );
          }
          return http.Response('Not found', 404);
        }),
      );

      final apps = HttpAppsNanoService(transport);
      final permissions = HttpPermissionsNanoService(transport);

      final app = await apps.getApp('app-123');
      expect(app.name, 'Jesus + Football');
      expect(app.status, AppStatus.live);
      expect(AppSummary.fromJson(app.toJson()), app);

      final perms = await permissions.getAppPermissions('app-123');
      expect(perms.permissions, const <String>['highlights']);
      expect(AppPermissions.fromJson(perms.toJson()), perms);
    });
  });

  group('HttpHighlightsNanoService (3 endpoints)', () {
    test('lists, creates, deletes highlights, and handles 204 list', () async {
      final requests = <http.Request>[];
      var empty = false;

      final transport = HttpYouVersionTransport(
        config: YouVersionClientConfig.production(
          appKey: 'k',
          bearerToken: 'user-jwt',
        ),
        httpClient: MockClient((request) async {
          requests.add(request);
          if (request.method == 'GET' && request.url.path == '/v1/highlights') {
            if (empty) return http.Response('', 204);
            return http.Response(
              jsonEncode(<String, Object?>{
                'data': <Map<String, Object?>>[
                  <String, Object?>{
                    'bible_id': 3034,
                    'passage_id': 'JHN.3.16',
                    'color': 'ffff00',
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'POST' &&
              request.url.path == '/v1/highlights') {
            return http.Response(
              jsonEncode(<String, Object?>{
                'bible_id': 3034,
                'passage_id': 'JHN.3.16',
                'color': 'ff00aa',
              }),
              201,
            );
          }
          if (request.method == 'DELETE' &&
              request.url.path == '/v1/highlights/JHN.3.16') {
            return http.Response('', 204);
          }
          return http.Response('Not found', 404);
        }),
      );

      final service = HttpHighlightsNanoService(transport);

      final items = await service.listHighlights(
        bibleId: 3034,
        passageId: 'JHN.3.16',
      );
      expect(items.single.color, 'ffff00');
      expect(requests.last.url.queryParameters['bible_id'], '3034');
      expect(requests.last.url.queryParameters['passage_id'], 'JHN.3.16');

      final created = await service.createHighlight(
        const HighlightCreateRequest(
          requestId: 'req-uuid-1',
          highlight: Highlight(
            bibleId: 3034,
            passageId: 'JHN.3.16',
            color: 'ff00aa',
          ),
        ),
      );
      expect(created.color, 'ff00aa');
      expect(jsonDecode(requests.last.body), <String, Object?>{
        'request_id': 'req-uuid-1',
        'highlight': <String, Object?>{
          'bible_id': 3034,
          'passage_id': 'JHN.3.16',
          'color': 'ff00aa',
        },
      });

      await service.deleteHighlight(passageId: 'JHN.3.16', bibleId: 3034);
      expect(requests.last.method, 'DELETE');
      expect(requests.last.url.queryParameters['bible_id'], '3034');

      empty = true;
      expect(
        await service.listHighlights(bibleId: 3034, passageId: 'JHN.3.16'),
        isEmpty,
      );
    });
  });

  group('HttpNotesNanoService (5 endpoints)', () {
    test(
      'covers list, create, get, patch (with explicit null clears), delete, and 204',
      () async {
        final requests = <http.Request>[];
        var empty = false;

        final sampleNote = <String, Object?>{
          'id': 'note-1',
          'title': 'Grace',
          'content': 'Saved by grace through faith.',
          'color': '4488ff',
          'passage': <String, Object?>{
            'bible_id': 3034,
            'passage_id': 'EPH.2.8',
          },
          'language_tag': 'en',
          'tags': <String>['grace'],
          'status': 'private',
          'created_dt': '2026-12-01T12:00:00Z',
          'updated_dt': null,
        };

        final transport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(
            appKey: 'k',
            bearerToken: 'user-jwt',
          ),
          httpClient: MockClient((request) async {
            requests.add(request);
            if (request.method == 'GET' && request.url.path == '/v1/notes') {
              if (empty) return http.Response('', 204);
              return http.Response(
                jsonEncode(<String, Object?>{
                  'data': <Map<String, Object?>>[sampleNote],
                  'next_page_token': 'n2',
                }),
                200,
              );
            }
            if (request.method == 'POST' && request.url.path == '/v1/notes') {
              return http.Response(jsonEncode(sampleNote), 201);
            }
            if (request.method == 'GET' &&
                request.url.path == '/v1/notes/note-1') {
              return http.Response(jsonEncode(sampleNote), 200);
            }
            if (request.method == 'PATCH' &&
                request.url.path == '/v1/notes/note-1') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  ...sampleNote,
                  'title': null,
                  'content': 'Updated note content',
                  'status': 'public',
                }),
                200,
              );
            }
            if (request.method == 'DELETE' &&
                request.url.path == '/v1/notes/note-1') {
              return http.Response('', 204);
            }
            return http.Response('Not found', 404);
          }),
        );

        final service = HttpNotesNanoService(transport);

        final page = await service.listNotes(
          passageId: 'EPH.2.8',
          bibleId: 3034,
          pageSize: 20,
        );
        expect(page.data.single.id, 'note-1');
        expect(page.nextPageToken, 'n2');

        final created = await service.createNote(
          NoteCreateRequest(
            requestId: 'req-note-1',
            title: 'Grace',
            content: 'Saved by grace through faith.',
            color: '4488ff',
            passage: const NotePassage(bibleId: 3034, passageId: 'EPH.2.8'),
            languageTag: 'en',
            tags: const <String>['grace'],
            status: NoteStatus.private,
          ),
        );
        expect(created.passage!.passageId, 'EPH.2.8');
        expect(Note.fromJson(created.toJson()), created);

        final fetched = await service.getNote('note-1');
        expect(fetched.title, 'Grace');

        final updated = await service.updateNote(
          'note-1',
          NoteUpdateRequest(
            content: 'Updated note content',
            status: NoteStatus.public,
            clearTitle: true,
          ),
        );
        expect(updated.title, isNull);
        expect(updated.status, NoteStatus.public);
        final patchBody =
            jsonDecode(requests.last.body) as Map<String, Object?>;
        expect(patchBody.containsKey('title'), isTrue);
        expect(patchBody['title'], isNull);
        expect(patchBody['content'], 'Updated note content');
        expect(patchBody.containsKey('color'), isFalse);

        await service.deleteNote('note-1');
        expect(requests.last.method, 'DELETE');

        empty = true;
        final emptyPage = await service.listNotes();
        expect(emptyPage.isEmpty, isTrue);
      },
    );
  });
}

String _describeCallback(DataExchangeCallbackResult result) => switch (result) {
  DataExchangeCallbackGranted(:final grantedPermissions) =>
    'granted:${grantedPermissions.join(",")}',
  DataExchangeCallbackCancelled() => 'cancelled',
  DataExchangeCallbackError(:final error, :final errorDescription) =>
    'error:$error:${errorDescription ?? ''}',
  DataExchangeCallbackUnknown(:final rawStatus) => 'unknown:${rawStatus ?? ''}',
};
