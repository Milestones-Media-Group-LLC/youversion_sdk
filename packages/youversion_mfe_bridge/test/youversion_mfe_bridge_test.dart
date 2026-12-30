import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_mfe_bridge/youversion_mfe_bridge.dart';
import 'package:youversion_platform_sdk/testing.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

void main() {
  group('YouVersionServiceScope', () {
    test(
      'supports singleton, lazy singleton, parent lookup, and LIFO disposal',
      () async {
        final order = <String>[];
        final root = YouVersionServiceScope();
        root.registerSingleton<String>(
          'root-value',
          dispose: () => order.add('root'),
        );

        var lazyCalls = 0;
        root.registerLazySingleton<int>(() {
          lazyCalls++;
          return 42;
        }, dispose: () => order.add('lazy'));

        final child = root.createChildScope();
        child.registerSingleton<double>(
          3.14,
          dispose: () => order.add('child'),
        );

        expect(child.get<String>(), 'root-value');
        expect(child.get<int>(), 42);
        expect(child.get<int>(), 42);
        expect(lazyCalls, 1);
        expect(child.get<double>(), 3.14);
        expect(() => root.get<List<String>>(), throwsStateError);

        await root.dispose();
        expect(root.isDisposed, isTrue);
        expect(child.isDisposed, isTrue);
        expect(order, const <String>['child', 'lazy', 'root']);
        expect(() => root.get<String>(), throwsStateError);
      },
    );
  });

  group('YouVersionMfeHost', () {
    test(
      'registers all 16 services, dispatches intents, emits mutation & fault events',
      () async {
        var failNoteGet = false;

        final client = YouVersionClient.sandbox(
          appKey: 'mfe-app-key',
          bearerToken: 'user-jwt',
          httpClient: MockClient((request) async {
            if (request.method == 'GET' &&
                request.url.path == '/.well-known/openid-configuration') {
              return http.Response(
                jsonEncode(YouVersionAuthFixtures.oidcConfiguration.toJson()),
                200,
              );
            }
            if (request.method == 'GET' &&
                request.url.path == '/.well-known/jwks.json') {
              return http.Response(
                jsonEncode(YouVersionAuthFixtures.jwks.toJson()),
                200,
              );
            }
            if (request.method == 'POST' && request.url.path == '/auth/token') {
              final form = Uri.splitQueryString(request.body);
              return http.Response(
                jsonEncode(
                  form['grant_type'] == 'refresh_token'
                      ? YouVersionAuthFixtures.refreshedTokenResponse.toJson()
                      : YouVersionAuthFixtures.tokenResponse.toJson(),
                ),
                200,
              );
            }
            if (request.method == 'GET' &&
                request.url.path == '/v1/bibles/3034') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'id': 3034,
                  'abbreviation': 'BSB',
                  'title': 'Berean Standard Bible',
                }),
                200,
              );
            }
            if (request.method == 'POST' && request.url.path == '/v1/notes') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'id': 'note-99',
                  'content': 'Rooted in Christ.',
                  'status': 'private',
                }),
                201,
              );
            }
            if (request.method == 'GET' &&
                request.url.path == '/v1/notes/note-missing') {
              if (failNoteGet) {
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'code': 'note_not_found',
                    'message': 'Note does not exist',
                  }),
                  404,
                );
              }
            }
            if (request.method == 'GET' &&
                request.url.path == '/v1/fonts/1/stylesheet') {
              return http.Response('@font-face {}', 200);
            }
            return http.Response('{"message":"Unhandled"}', 404);
          }),
        );

        final host = YouVersionMfeHost.start(
          client: client,
          closeClientOnDispose: true,
        );

        expect(host.scope.get<YouVersionClient>(), same(client));
        expect(host.scope.get<AuthNanoService>(), same(client.auth));
        expect(host.scope.get<BiblesNanoService>(), same(client.bibles));
        expect(host.scope.get<NotesNanoService>(), same(client.notes));
        expect(
          host.scope.get<OrganizationsNanoService>(),
          same(client.organizations),
        );

        final mutations = <YouVersionResourceMutatedEvent>[];
        final faults = <YouVersionServiceFaultEvent>[];
        final mSub = host.bus.on<YouVersionResourceMutatedEvent>().listen(
          mutations.add,
        );
        final fSub = host.bus.on<YouVersionServiceFaultEvent>().listen(
          faults.add,
        );

        final oidcRes = await host.bus
            .dispatch<GetOidcConfigurationIntent, YouVersionJsonResult>(
              const GetOidcConfigurationIntent(),
            );
        expect(oidcRes, isA<YouVersionCompleted<YouVersionJsonResult>>());
        expect(
          (oidcRes as YouVersionCompleted<YouVersionJsonResult>)
              .result
              .data['issuer'],
          YouVersionIdTokenClaims.defaultIssuer,
        );

        final jwksRes = await host.bus
            .dispatch<GetJwksIntent, YouVersionJsonResult>(
              const GetJwksIntent(),
            );
        expect(jwksRes, isA<YouVersionCompleted<YouVersionJsonResult>>());

        final exRes = await host.bus
            .dispatch<ExchangeAuthCodeIntent, YouVersionJsonResult>(
              const ExchangeAuthCodeIntent(
                code: 'auth-code-1',
                redirectUri: 'https://app.example.com/cb',
                codeVerifier: 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk',
              ),
            );
        expect(exRes, isA<YouVersionCompleted<YouVersionJsonResult>>());

        final rfRes = await host.bus
            .dispatch<RefreshAuthTokenIntent, YouVersionJsonResult>(
              const RefreshAuthTokenIntent(
                refreshToken: 'fake_refresh_token_sample',
                scopes: <String>['openid'],
              ),
            );
        expect(rfRes, isA<YouVersionCompleted<YouVersionJsonResult>>());

        final bibleRes = await host.bus
            .dispatch<GetBibleIntent, YouVersionJsonResult>(
              const GetBibleIntent(3034),
            );
        expect(bibleRes, isA<YouVersionCompleted<YouVersionJsonResult>>());
        expect(
          (bibleRes as YouVersionCompleted<YouVersionJsonResult>)
              .result
              .data['abbreviation'],
          'BSB',
        );

        final cssRes = await host.bus
            .dispatch<GetFontStylesheetIntent, YouVersionTextResult>(
              const GetFontStylesheetIntent(1),
            );
        expect(cssRes, isA<YouVersionCompleted<YouVersionTextResult>>());
        expect(
          (cssRes as YouVersionCompleted<YouVersionTextResult>)
              .result
              .contentType,
          'text/css',
        );

        final noteRes = await host.bus
            .dispatch<CreateNoteIntent, YouVersionJsonResult>(
              const CreateNoteIntent(
                requestId: 'req-1',
                content: 'Rooted in Christ.',
              ),
            );
        expect(noteRes, isA<YouVersionCompleted<YouVersionJsonResult>>());

        failNoteGet = true;
        final missingRes = await host.bus
            .dispatch<GetNoteIntent, YouVersionJsonResult>(
              const GetNoteIntent('note-missing'),
            );
        expect(missingRes, isA<YouVersionFaulted<YouVersionJsonResult>>());
        final faulted = missingRes as YouVersionFaulted<YouVersionJsonResult>;
        expect(faulted.statusCode, 404);
        expect(faulted.code, 'note_not_found');

        await Future<void>.delayed(Duration.zero);
        expect(mutations, hasLength(3));
        expect(
          mutations.map((m) => '${m.resourceType}:${m.operation}'),
          const <String>[
            'auth_token:exchange',
            'auth_token:refresh',
            'note:create',
          ],
        );
        expect(mutations.last.resourceId, 'note-99');
        expect(faults, hasLength(1));
        expect(faults.single.serviceId, 'youversion.service.notes');
        expect(faults.single.statusCode, 404);

        await mSub.cancel();
        await fSub.cancel();
        await host.dispose();
      },
    );

    test(
      'works seamlessly offline with FakeYouVersionClient from testing.dart',
      () async {
        final fake = FakeYouVersionClient.seeded();
        final host = YouVersionMfeHost.start(client: fake.client);
        addTearDown(host.dispose);

        final res = await host.bus
            .dispatch<GetBibleIntent, YouVersionJsonResult>(
              const GetBibleIntent(12),
            );
        expect(res, isA<YouVersionCompleted<YouVersionJsonResult>>());
        expect(
          (res as YouVersionCompleted<YouVersionJsonResult>)
              .result
              .data['abbreviation'],
          'ASV',
        );

        fake.controller.failNext(YouVersionFixtures.invalidApiKeyException());
        final faultRes = await host.bus
            .dispatch<GetVerseOfTheDayIntent, YouVersionJsonResult>(
              const GetVerseOfTheDayIntent(1),
            );
        expect(faultRes, isA<YouVersionFaulted<YouVersionJsonResult>>());
        expect(
          (faultRes as YouVersionFaulted<YouVersionJsonResult>).code,
          'oauth.v2.InvalidApiKey',
        );
      },
    );
  });

  final liveApiKey =
      (Platform.environment['YOUVERSION_API_KEY'] ??
              Platform.environment['YOUVERSION_APP_KEY'] ??
              '')
          .trim();
  group(
    'YouVersionMfeHost live read-only smoke',
    skip: liveApiKey.isEmpty
        ? 'Set YOUVERSION_API_KEY to run live MFE bridge tests.'
        : null,
    () {
      test('dispatches read-only contract intents against live API', () async {
        final rawBase = (Platform.environment['YOUVERSION_BASE_URL'] ?? '')
            .trim();
        final baseUri = rawBase.isEmpty
            ? YouVersionEnvironment.production.baseUri
            : Uri.parse(rawBase);
        final host = YouVersionMfeHost.start(
          client: YouVersionClient(
            config: YouVersionClientConfig(
              baseUri: baseUri,
              appKey: liveApiKey,
            ),
          ),
          closeClientOnDispose: true,
        );
        addTearDown(host.dispose);

        final votd = await host.bus
            .dispatch<GetVerseOfTheDayIntent, YouVersionJsonResult>(
              const GetVerseOfTheDayIntent(1),
            );
        expect(votd, isA<YouVersionCompleted<YouVersionJsonResult>>());
        expect(
          (votd as YouVersionCompleted<YouVersionJsonResult>)
              .result
              .data['day'],
          1,
        );

        final passage = await host.bus
            .dispatch<GetPassageIntent, YouVersionJsonResult>(
              const GetPassageIntent(
                bibleId: 12,
                passageId: 'JHN.3.16',
                format: 'text',
              ),
            );
        expect(passage, isA<YouVersionCompleted<YouVersionJsonResult>>());
        expect(
          (passage as YouVersionCompleted<YouVersionJsonResult>)
              .result
              .data['id'],
          'JHN.3.16',
        );

        final css = await host.bus
            .dispatch<GetFontStylesheetIntent, YouVersionTextResult>(
              const GetFontStylesheetIntent(1),
            );
        expect(css, isA<YouVersionCompleted<YouVersionTextResult>>());
        expect(
          (css as YouVersionCompleted<YouVersionTextResult>).result.text,
          contains('@font-face'),
        );
      });
    },
  );
}
