import 'package:http/http.dart' as http;

import '../../apps.dart';
import '../../audio_bibles.dart';
import '../../bibles.dart';
import '../../core.dart';
import '../../data_exchange.dart';
import '../../fonts.dart';
import '../../highlights.dart';
import '../../images.dart';
import '../../languages.dart';
import '../../licenses.dart';
import '../../notes.dart';
import '../../organizations.dart';
import '../../permissions.dart';
import '../../search.dart';
import '../../verse_of_the_day.dart';
import '../../videos.dart';

/// L2 Composition Host unifying all 15 YouVersion L1 domain nano-services
/// over a shared [YouVersionTransport], [YouVersionServiceRegistry], and
/// [YouVersionServiceBoundary].
final class YouVersionClient {
  /// Creates a [YouVersionClient] configured by [config].
  ///
  /// Supply [httpClient] (e.g. `MockClient`) for testing or custom socket
  /// pooling, [transport] to replace the HTTP transport layer entirely, or
  /// individual L1 nano-service overrides to swap specific domains.
  YouVersionClient({
    required this.config,
    http.Client? httpClient,
    YouVersionTransport? transport,
    YouVersionServiceBoundary? boundary,
    DataExchangeNanoService? dataExchange,
    AppsNanoService? apps,
    PermissionsNanoService? permissions,
    BiblesNanoService? bibles,
    AudioBiblesNanoService? audioBibles,
    HighlightsNanoService? highlights,
    NotesNanoService? notes,
    SearchNanoService? search,
    VerseOfTheDayNanoService? verseOfTheDay,
    ImagesNanoService? images,
    VideosNanoService? videos,
    FontsNanoService? fonts,
    LanguagesNanoService? languages,
    LicensesNanoService? licenses,
    OrganizationsNanoService? organizations,
  }) : transport =
           transport ??
           HttpYouVersionTransport(config: config, httpClient: httpClient),
       boundary = boundary ?? YouVersionServiceBoundary() {
    this.dataExchange =
        dataExchange ?? HttpDataExchangeNanoService(this.transport);
    this.apps = apps ?? HttpAppsNanoService(this.transport);
    this.permissions =
        permissions ?? HttpPermissionsNanoService(this.transport);
    this.bibles = bibles ?? HttpBiblesNanoService(this.transport);
    this.audioBibles =
        audioBibles ?? HttpAudioBiblesNanoService(this.transport);
    this.highlights = highlights ?? HttpHighlightsNanoService(this.transport);
    this.notes = notes ?? HttpNotesNanoService(this.transport);
    this.search = search ?? HttpSearchNanoService(this.transport);
    this.verseOfTheDay =
        verseOfTheDay ?? HttpVerseOfTheDayNanoService(this.transport);
    this.images = images ?? HttpImagesNanoService(this.transport);
    this.videos = videos ?? HttpVideosNanoService(this.transport);
    this.fonts = fonts ?? HttpFontsNanoService(this.transport);
    this.languages = languages ?? HttpLanguagesNanoService(this.transport);
    this.licenses = licenses ?? HttpLicensesNanoService(this.transport);
    this.organizations =
        organizations ?? HttpOrganizationsNanoService(this.transport);

    registry = YouVersionServiceRegistry(<YouVersionNanoService>[
      this.dataExchange,
      this.apps,
      this.permissions,
      this.bibles,
      this.audioBibles,
      this.highlights,
      this.notes,
      this.search,
      this.verseOfTheDay,
      this.images,
      this.videos,
      this.fonts,
      this.languages,
      this.licenses,
      this.organizations,
    ]);
  }

  /// Creates a [YouVersionClient] targeting production (`https://api.youversion.com`).
  factory YouVersionClient.production({
    required String appKey,
    String? appId,
    String? bearerToken,
    YouVersionBearerTokenProvider? bearerTokenProvider,
    String? defaultAcceptLanguage,
    Duration requestTimeout = const Duration(seconds: 15),
    Map<String, String> defaultHeaders = const <String, String>{},
    http.Client? httpClient,
    YouVersionServiceBoundary? boundary,
  }) => YouVersionClient(
    config: YouVersionClientConfig.production(
      appKey: appKey,
      appId: appId,
      bearerToken: bearerToken,
      bearerTokenProvider: bearerTokenProvider,
      defaultAcceptLanguage: defaultAcceptLanguage,
      requestTimeout: requestTimeout,
      defaultHeaders: defaultHeaders,
    ),
    httpClient: httpClient,
    boundary: boundary,
  );

  /// Creates a [YouVersionClient] targeting sandbox (`https://api-dev.youversion.com`).
  factory YouVersionClient.sandbox({
    required String appKey,
    String? appId,
    String? bearerToken,
    YouVersionBearerTokenProvider? bearerTokenProvider,
    String? defaultAcceptLanguage,
    Duration requestTimeout = const Duration(seconds: 15),
    Map<String, String> defaultHeaders = const <String, String>{},
    http.Client? httpClient,
    YouVersionServiceBoundary? boundary,
  }) => YouVersionClient(
    config: YouVersionClientConfig.sandbox(
      appKey: appKey,
      appId: appId,
      bearerToken: bearerToken,
      bearerTokenProvider: bearerTokenProvider,
      defaultAcceptLanguage: defaultAcceptLanguage,
      requestTimeout: requestTimeout,
      defaultHeaders: defaultHeaders,
    ),
    httpClient: httpClient,
    boundary: boundary,
  );

  /// Active client configuration.
  final YouVersionClientConfig config;

  /// Shared HTTP transport instance.
  final YouVersionTransport transport;

  /// Fault containment boundary for isolated service calls.
  final YouVersionServiceBoundary boundary;

  /// Validated registry indexing all 15 L1 nano-services.
  late final YouVersionServiceRegistry registry;

  late final DataExchangeNanoService dataExchange;
  late final AppsNanoService apps;
  late final PermissionsNanoService permissions;
  late final BiblesNanoService bibles;
  late final AudioBiblesNanoService audioBibles;
  late final HighlightsNanoService highlights;
  late final NotesNanoService notes;
  late final SearchNanoService search;
  late final VerseOfTheDayNanoService verseOfTheDay;
  late final ImagesNanoService images;
  late final VideosNanoService videos;
  late final FontsNanoService fonts;
  late final LanguagesNanoService languages;
  late final LicensesNanoService licenses;
  late final OrganizationsNanoService organizations;

  /// Executes [action] inside [boundary] against [service], trapping failures
  /// into [YouVersionFailure].
  Future<YouVersionOutcome<T>> execute<T>({
    required YouVersionNanoService service,
    required String operation,
    required Future<T> Function() action,
  }) => boundary.run<T>(
    serviceId: service.descriptor.id,
    operation: operation,
    action: action,
  );

  /// Releases the underlying HTTP client when owned by [transport].
  void close() {
    transport.close();
  }
}
