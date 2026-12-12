import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/youversion_transport.dart';
import 'highlights_models.dart';

/// L1 Nano-Service interface covering all 3 Highlights API endpoints.
abstract interface class HighlightsNanoService
    implements YouVersionNanoService {
  /// `GET /v1/highlights` — Lists highlights for [bibleId] and [passageId].
  Future<List<Highlight>> listHighlights({
    required int bibleId,
    required String passageId,
    String? bearerToken,
  });

  /// `POST /v1/highlights` — Creates a highlight for the authenticated user.
  Future<Highlight> createHighlight(
    HighlightCreateRequest request, {
    String? bearerToken,
  });

  /// `DELETE /v1/highlights/{passage_id}` — Deletes highlights on [passageId]
  /// for [bibleId].
  Future<void> deleteHighlight({
    required String passageId,
    required int bibleId,
    String? bearerToken,
  });
}

/// Default HTTP implementation of [HighlightsNanoService].
final class HttpHighlightsNanoService implements HighlightsNanoService {
  /// Creates an [HttpHighlightsNanoService] bound to a [YouVersionTransport].
  const HttpHighlightsNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.highlights',
        resourceGroup: 'highlights',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.userBearerRequired,
        endpoints: const <String>[
          'GET /v1/highlights',
          'POST /v1/highlights',
          'DELETE /v1/highlights/{passage_id}',
        ],
        capabilities: const <String>[
          'list_highlights',
          'create_highlight',
          'delete_highlight',
        ],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<List<Highlight>> listHighlights({
    required int bibleId,
    required String passageId,
    String? bearerToken,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/highlights',
      queryParameters: <String, Object?>{
        'bible_id': bibleId,
        'passage_id': passageId,
      },
      bearerToken: bearerToken,
    );
    if (json == null) return const <Highlight>[];
    return readModelList<Highlight>(json, 'data', Highlight.fromJson);
  }

  @override
  Future<Highlight> createHighlight(
    HighlightCreateRequest request, {
    String? bearerToken,
  }) async {
    final json = await _transport.postJson(
      '/v1/highlights',
      body: request.toJson(),
      bearerToken: bearerToken,
    );
    return Highlight.fromJson(json);
  }

  @override
  Future<void> deleteHighlight({
    required String passageId,
    required int bibleId,
    String? bearerToken,
  }) async {
    final encodedPassage = HttpYouVersionTransport.encodePathSegment(passageId);
    await _transport.deleteNoContent(
      '/v1/highlights/$encodedPassage',
      queryParameters: <String, Object?>{'bible_id': bibleId},
      bearerToken: bearerToken,
    );
  }
}
