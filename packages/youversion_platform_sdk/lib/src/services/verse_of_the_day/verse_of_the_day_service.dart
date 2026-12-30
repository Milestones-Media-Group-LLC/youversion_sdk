import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/youversion_transport.dart';
import 'verse_of_the_day_models.dart';

/// L1 Nano-Service interface covering both Verse of the Day endpoints.
abstract interface class VerseOfTheDayNanoService
    implements YouVersionNanoService {
  /// `GET /v1/verse-of-the-days` — Retrieves the Verse of the Day calendar
  /// for the full year.
  Future<List<VerseOfTheDay>> listVerseOfTheDays({
    List<String>? languageRanges,
  });

  /// `GET /v1/verse-of-the-days/{day}` — Retrieves the Verse of the Day for a
  /// specific day-of-year (`1..366`).
  Future<VerseOfTheDay> getVerseOfTheDay(
    int day, {
    List<String>? languageRanges,
  });
}

/// Default HTTP implementation of [VerseOfTheDayNanoService].
final class HttpVerseOfTheDayNanoService implements VerseOfTheDayNanoService {
  /// Creates an [HttpVerseOfTheDayNanoService] bound to a [YouVersionTransport].
  const HttpVerseOfTheDayNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.verse_of_the_day',
        resourceGroup: 'verse of the days',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.appKeyOnly,
        endpoints: const <String>[
          'GET /v1/verse-of-the-days',
          'GET /v1/verse-of-the-days/{day}',
        ],
        capabilities: const <String>[
          'verse_of_the_day_calendar',
          'verse_of_the_day_by_day',
        ],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<List<VerseOfTheDay>> listVerseOfTheDays({
    List<String>? languageRanges,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/verse-of-the-days',
      queryParameters: <String, Object?>{'language_ranges[]': languageRanges},
    );
    if (json == null) return const <VerseOfTheDay>[];
    return readModelList<VerseOfTheDay>(json, 'data', VerseOfTheDay.fromJson);
  }

  @override
  Future<VerseOfTheDay> getVerseOfTheDay(
    int day, {
    List<String>? languageRanges,
  }) async {
    final json = await _transport.getJson(
      '/v1/verse-of-the-days/$day',
      queryParameters: <String, Object?>{'language_ranges[]': languageRanges},
    );
    return VerseOfTheDay.fromJson(json);
  }
}
