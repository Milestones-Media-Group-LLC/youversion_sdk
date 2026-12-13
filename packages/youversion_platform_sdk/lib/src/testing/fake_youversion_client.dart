import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../core.dart';
import '../client/youversion_client.dart';
import 'fake_auth_service.dart';
import 'fake_discovery_services.dart';
import 'fake_scripture_services.dart';
import 'fake_service_controller.dart';
import 'fake_user_services.dart';
import 'youversion_fixtures.dart';

/// Pre-wired [YouVersionClient] harness combining stateful in-memory fakes for
/// all 16 L1 nano-services with a shared [FakeYouVersionController].
final class FakeYouVersionClient {
  FakeYouVersionClient._({
    required this.controller,
    required this.client,
    required this.auth,
    required this.dataExchange,
    required this.apps,
    required this.permissions,
    required this.bibles,
    required this.audioBibles,
    required this.highlights,
    required this.notes,
    required this.search,
    required this.verseOfTheDay,
    required this.images,
    required this.videos,
    required this.fonts,
    required this.languages,
    required this.licenses,
    required this.organizations,
  });

  /// Creates a [FakeYouVersionClient] pre-seeded with realistic fixtures and an
  /// offline fallback HTTP guard (failing HTTP 501 if raw HTTP is hit).
  factory FakeYouVersionClient.seeded({
    String appKey = 'test-app-key',
    String? appId = 'test-app-id',
    String? bearerToken = 'test-bearer-token',
    YouVersionServiceBoundary? boundary,
  }) {
    final controller = FakeYouVersionController();
    final auth = FakeAuthNanoService(controller, defaultClientId: appKey);
    final dataExchange = FakeDataExchangeNanoService(controller);
    final apps = FakeAppsNanoService(controller);
    final permissions = FakePermissionsNanoService(controller);
    final bibles = FakeBiblesNanoService(controller);
    final audioBibles = FakeAudioBiblesNanoService(controller);
    final highlights = FakeHighlightsNanoService(controller);
    final notes = FakeNotesNanoService(controller);
    final search = FakeSearchNanoService(controller);
    final verseOfTheDay = FakeVerseOfTheDayNanoService(controller);
    final images = FakeImagesNanoService(controller);
    final videos = FakeVideosNanoService(controller);
    final fonts = FakeFontsNanoService(controller);
    final languages = FakeLanguagesNanoService(controller);
    final licenses = FakeLicensesNanoService(controller);
    final organizations = FakeOrganizationsNanoService(controller);

    final client = YouVersionClient(
      config: YouVersionClientConfig.sandbox(
        appKey: appKey,
        appId: appId,
        bearerToken: bearerToken,
      ),
      httpClient: MockClient(
        (request) async => http.Response(
          '{"message":"Unexpected raw HTTP request to ${request.url.path}"}',
          501,
        ),
      ),
      boundary: boundary,
      auth: auth,
      dataExchange: dataExchange,
      apps: apps,
      permissions: permissions,
      bibles: bibles,
      audioBibles: audioBibles,
      highlights: highlights,
      notes: notes,
      search: search,
      verseOfTheDay: verseOfTheDay,
      images: images,
      videos: videos,
      fonts: fonts,
      languages: languages,
      licenses: licenses,
      organizations: organizations,
    );

    return FakeYouVersionClient._(
      controller: controller,
      client: client,
      auth: auth,
      dataExchange: dataExchange,
      apps: apps,
      permissions: permissions,
      bibles: bibles,
      audioBibles: audioBibles,
      highlights: highlights,
      notes: notes,
      search: search,
      verseOfTheDay: verseOfTheDay,
      images: images,
      videos: videos,
      fonts: fonts,
      languages: languages,
      licenses: licenses,
      organizations: organizations,
    );
  }

  /// Call recorder and fault injection controller.
  final FakeYouVersionController controller;

  /// Ready-to-inject L2 [YouVersionClient] backed by all 16 fakes.
  final YouVersionClient client;

  final FakeAuthNanoService auth;
  final FakeDataExchangeNanoService dataExchange;
  final FakeAppsNanoService apps;
  final FakePermissionsNanoService permissions;
  final FakeBiblesNanoService bibles;
  final FakeAudioBiblesNanoService audioBibles;
  final FakeHighlightsNanoService highlights;
  final FakeNotesNanoService notes;
  final FakeSearchNanoService search;
  final FakeVerseOfTheDayNanoService verseOfTheDay;
  final FakeImagesNanoService images;
  final FakeVideosNanoService videos;
  final FakeFontsNanoService fonts;
  final FakeLanguagesNanoService languages;
  final FakeLicensesNanoService licenses;
  final FakeOrganizationsNanoService organizations;

  /// Clears call history/failures and restores default seeded fake state.
  void reset() {
    controller.reset();
    bibles.seedBibles(const <Bible>[
      YouVersionFixtures.bible,
      YouVersionFixtures.bibleSecondary,
    ]);
    highlights.reset();
    notes.reset();
  }
}
