import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

void main() {
  group('YouVersionClient composition host', () {
    test('registers all 16 resource groups and all 58 routes', () {
      final client = YouVersionClient.sandbox(
        appKey: 'sandbox-key',
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );

      expect(
        client.config.baseUri.toString(),
        'https://api-dev.youversion.com',
      );
      expect(client.registry.descriptors, hasLength(16));

      final endpoints = <String>{
        for (final desc in client.registry.descriptors) ...desc.endpoints,
      };
      expect(endpoints, hasLength(58));
      expect(endpoints, contains('POST /auth/token'));
      expect(endpoints, contains('GET /.well-known/openid-configuration'));
      expect(endpoints, contains('POST /data-exchange/token'));
      expect(
        endpoints,
        contains('GET /v1/bibles/{bible_id}/passages/{passage_id}'),
      );
      expect(
        endpoints,
        contains(
          'GET /v1/audio-bibles/{audio_bible_id}/books/{book_id}/chapters/{chapter_id}',
        ),
      );
      expect(endpoints, contains('GET /v1/fonts/{font_id}/stylesheet'));
      expect(
        endpoints,
        contains(
          'GET /v1/organizations/{organization_id}/playlists/{playlist_id}',
        ),
      );
    });

    test(
      'supports selective L1 nano-service replacement and boundary execution',
      () async {
        final diagnostics = <YouVersionServiceDiagnostic>[];
        final stubApps = _FakeAppsNanoService();

        final client = YouVersionClient(
          config: YouVersionClientConfig.production(appKey: 'prod-key'),
          httpClient: MockClient(
            (_) async => http.Response('{"message":"nope"}', 500),
          ),
          boundary: YouVersionServiceBoundary(onDiagnostic: diagnostics.add),
          apps: stubApps,
        );

        expect(client.registry.get<AppsNanoService>(), same(stubApps));

        final appOutcome = await client.execute<AppSummary>(
          service: client.apps,
          operation: 'getApp',
          action: () => client.apps.getApp('app-override'),
        );
        expect(appOutcome, isA<YouVersionSuccess<AppSummary>>());
        expect(
          (appOutcome as YouVersionSuccess<AppSummary>).value.name,
          'Override',
        );

        final failOutcome = await client.execute<Bible>(
          service: client.bibles,
          operation: 'getBible',
          action: () => client.bibles.getBible(3034),
        );
        expect(failOutcome, isA<YouVersionFailure<Bible>>());
        expect(diagnostics, hasLength(1));
        expect(diagnostics.single.serviceId, 'youversion.service.bibles');
        expect(diagnostics.single.exception.statusCode, 500);
      },
    );

    test(
      'closes owned http.Client and preserves externally injected client',
      () {
        final externalClient = _TrackingHttpClient();
        final withExternal = YouVersionClient(
          config: YouVersionClientConfig.production(appKey: 'k'),
          httpClient: externalClient,
        );
        withExternal.close();
        expect(externalClient.closed, isFalse);

        final ownedClient = YouVersionClient.production(appKey: 'k');
        ownedClient.close();
      },
    );
  });
}

final class _FakeAppsNanoService implements AppsNanoService {
  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpAppsNanoService.serviceDescriptor;

  @override
  Future<AppSummary> getApp(String appId) async =>
      AppSummary(appId: appId, name: 'Override');
}

final class _TrackingHttpClient extends http.BaseClient {
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw UnimplementedError();
  }

  @override
  void close() {
    closed = true;
    super.close();
  }
}
