import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/scripture_models.dart';
import '../../core/youversion_pagination.dart';
import '../../core/youversion_transport.dart';
import 'organizations_models.dart';

/// L1 Nano-Service interface covering all 5 Organizations API endpoints.
abstract interface class OrganizationsNanoService
    implements YouVersionNanoService {
  /// `GET /v1/organizations` — Lists organizations optionally filtered by
  /// [bibleIds].
  Future<YouVersionPage<Organization>> listOrganizations({
    List<int>? bibleIds,
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
    String? acceptLanguage,
  });

  /// `GET /v1/organizations/{organization_id}` — Retrieves a single
  /// organization by UUID.
  Future<Organization> getOrganization(
    String organizationId, {
    String? acceptLanguage,
  });

  /// `GET /v1/organizations/{organization_id}/bibles` — Lists Bibles owned by
  /// [organizationId].
  Future<YouVersionPage<Bible>> listOrganizationBibles(
    String organizationId, {
    int? pageSize,
    String? pageToken,
  });

  /// `GET /v1/organizations/{organization_id}/playlists` — Lists playlists
  /// owned by [organizationId].
  Future<YouVersionPage<Playlist>> listOrganizationPlaylists(
    String organizationId, {
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
    String? acceptLanguage,
  });

  /// `GET /v1/organizations/{organization_id}/playlists/{playlist_id}` —
  /// Retrieves a single playlist by ID.
  Future<Playlist> getOrganizationPlaylist(
    String organizationId,
    int playlistId, {
    String? acceptLanguage,
  });
}

/// Default HTTP implementation of [OrganizationsNanoService].
final class HttpOrganizationsNanoService implements OrganizationsNanoService {
  /// Creates an [HttpOrganizationsNanoService] bound to a [YouVersionTransport].
  const HttpOrganizationsNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.organizations',
        resourceGroup: 'organizations',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.appKeyOnly,
        endpoints: const <String>[
          'GET /v1/organizations',
          'GET /v1/organizations/{organization_id}',
          'GET /v1/organizations/{organization_id}/bibles',
          'GET /v1/organizations/{organization_id}/playlists',
          'GET /v1/organizations/{organization_id}/playlists/{playlist_id}',
        ],
        capabilities: const <String>[
          'list_organizations',
          'get_organization',
          'organization_bibles',
          'organization_playlists',
          'organization_playlist_detail',
        ],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Future<YouVersionPage<Organization>> listOrganizations({
    List<int>? bibleIds,
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
    String? acceptLanguage,
  }) async {
    final json = await _transport.getJsonOrEmpty(
      '/v1/organizations',
      queryParameters: <String, Object?>{
        'bible_ids[]': bibleIds,
        'page_size': pageSize?.wireValue,
        'fields[]': fields,
        'page_token': pageToken,
      },
      acceptLanguage: acceptLanguage,
    );
    if (json == null) return const YouVersionPage<Organization>.empty();
    return YouVersionPage<Organization>(
      data: readModelList<Organization>(json, 'data', Organization.fromJson),
      nextPageToken: readNullableString(json, 'next_page_token'),
      totalSize: readNullableInt(json, 'total_size'),
    );
  }

  @override
  Future<Organization> getOrganization(
    String organizationId, {
    String? acceptLanguage,
  }) async {
    final encodedOrg = HttpYouVersionTransport.encodePathSegment(
      organizationId,
    );
    final json = await _transport.getJson(
      '/v1/organizations/$encodedOrg',
      acceptLanguage: acceptLanguage,
    );
    return Organization.fromJson(json);
  }

  @override
  Future<YouVersionPage<Bible>> listOrganizationBibles(
    String organizationId, {
    int? pageSize,
    String? pageToken,
  }) async {
    final encodedOrg = HttpYouVersionTransport.encodePathSegment(
      organizationId,
    );
    final json = await _transport.getJson(
      '/v1/organizations/$encodedOrg/bibles',
      queryParameters: <String, Object?>{
        'page_size': pageSize,
        'page_token': pageToken,
      },
    );
    return YouVersionPage<Bible>(
      data: readModelList<Bible>(json, 'data', Bible.fromJson),
      nextPageToken: readNullableString(json, 'next_page_token'),
      totalSize: readNullableInt(json, 'total_size'),
    );
  }

  @override
  Future<YouVersionPage<Playlist>> listOrganizationPlaylists(
    String organizationId, {
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
    String? acceptLanguage,
  }) async {
    final encodedOrg = HttpYouVersionTransport.encodePathSegment(
      organizationId,
    );
    final json = await _transport.getJsonOrEmpty(
      '/v1/organizations/$encodedOrg/playlists',
      queryParameters: <String, Object?>{
        'page_size': pageSize?.wireValue,
        'fields[]': fields,
        'page_token': pageToken,
      },
      acceptLanguage: acceptLanguage,
    );
    if (json == null) return const YouVersionPage<Playlist>.empty();
    return YouVersionPage<Playlist>(
      data: readModelList<Playlist>(json, 'data', Playlist.fromJson),
      nextPageToken: readNullableString(json, 'next_page_token'),
      totalSize: readNullableInt(json, 'total_size'),
    );
  }

  @override
  Future<Playlist> getOrganizationPlaylist(
    String organizationId,
    int playlistId, {
    String? acceptLanguage,
  }) async {
    final encodedOrg = HttpYouVersionTransport.encodePathSegment(
      organizationId,
    );
    final json = await _transport.getJson(
      '/v1/organizations/$encodedOrg/playlists/$playlistId',
      acceptLanguage: acceptLanguage,
    );
    return Playlist.fromJson(json);
  }
}
