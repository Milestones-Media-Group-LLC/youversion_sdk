import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/youversion_transport.dart';
import 'fonts_models.dart';

/// L1 Nano-Service interface covering all 3 Fonts API endpoints.
abstract interface class FontsNanoService implements YouVersionNanoService {
  /// `GET /v1/fonts` — Lists supported font families.
  Future<List<FontFamily>> listFonts();

  /// `GET /v1/fonts/{font_id}` — Retrieves details for a single font family.
  Future<FontFamily> getFont(int fontId);

  /// `GET /v1/fonts/{font_id}/stylesheet` — Fetches the browser-consumable
  /// `text/css` `@font-face` stylesheet, authenticating via `app_key`.
  Future<String> getFontStylesheet(int fontId, {String? appKey});

  /// Builds the direct stylesheet URI (useful for `<link rel="stylesheet">`).
  Uri stylesheetUri(int fontId, {String? appKey});
}

/// Default HTTP implementation of [FontsNanoService].
final class HttpFontsNanoService implements FontsNanoService {
  /// Creates an [HttpFontsNanoService] bound to a [YouVersionTransport].
  const HttpFontsNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.fonts',
        resourceGroup: 'fonts',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.appKeyQuery,
        endpoints: const <String>[
          'GET /v1/fonts',
          'GET /v1/fonts/{font_id}',
          'GET /v1/fonts/{font_id}/stylesheet',
        ],
        capabilities: const <String>[
          'list_fonts',
          'get_font',
          'font_stylesheet',
        ],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<List<FontFamily>> listFonts() async {
    final json = await _transport.getJson('/v1/fonts');
    return readModelList<FontFamily>(json, 'data', FontFamily.fromJson);
  }

  @override
  Future<FontFamily> getFont(int fontId) async {
    final json = await _transport.getJson('/v1/fonts/$fontId');
    return FontFamily.fromJson(json);
  }

  @override
  Future<String> getFontStylesheet(int fontId, {String? appKey}) async {
    final effectiveKey = appKey ?? _transport.config.appKey;
    return _transport.getText(
      '/v1/fonts/$fontId/stylesheet',
      queryParameters: <String, Object?>{'app_key': effectiveKey},
      accept: 'text/css',
      includeAuthHeaders: false,
    );
  }

  @override
  Uri stylesheetUri(int fontId, {String? appKey}) {
    final effectiveKey = appKey ?? _transport.config.appKey;
    return _transport.buildUri(
      '/v1/fonts/$fontId/stylesheet',
      queryParameters: <String, Object?>{'app_key': effectiveKey},
    );
  }
}
