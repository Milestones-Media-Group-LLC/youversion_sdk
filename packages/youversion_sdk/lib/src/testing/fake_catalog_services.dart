part of 'fake_discovery_services.dart';

/// Stateful in-memory fake for [LanguagesNanoService].
final class FakeLanguagesNanoService implements LanguagesNanoService {
  /// Creates a [FakeLanguagesNanoService] backed by [controller].
  FakeLanguagesNanoService(this.controller, {List<Language>? languages})
    : _languages = List<Language>.of(
        languages ?? const <Language>[YouVersionFixtures.language],
      );

  final FakeYouVersionController controller;
  final List<Language> _languages;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpLanguagesNanoService.serviceDescriptor;

  @override
  Future<YouVersionPage<Language>> listLanguages({
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
    String? country,
    bool? biblesAvailable,
    bool? imagesAvailable,
    String? acceptLanguage,
  }) => controller.trace(descriptor.id, 'listLanguages', () {
    final size = switch (pageSize) {
      PageSizeCount(:final count) => count,
      PageSizeAll() || null => null,
    };
    return controller.slicePage(
      _languages,
      pageSize: size,
      pageToken: pageToken,
    );
  });

  @override
  Future<Language> getLanguage(String languageId, {String? acceptLanguage}) =>
      controller.trace(descriptor.id, 'getLanguage', () {
        for (final lang in _languages) {
          if (lang.id == languageId || lang.language == languageId) {
            return lang;
          }
        }
        throw YouVersionFixtures.notFoundException('Language $languageId');
      }, arguments: <String, Object?>{'languageId': languageId});
}

/// Stateful in-memory fake for [LicensesNanoService].
final class FakeLicensesNanoService implements LicensesNanoService {
  /// Creates a [FakeLicensesNanoService] backed by [controller].
  FakeLicensesNanoService(this.controller, {List<License>? licenses})
    : _licenses = List<License>.of(
        licenses ?? const <License>[YouVersionFixtures.license],
      );

  final FakeYouVersionController controller;
  final List<License> _licenses;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpLicensesNanoService.serviceDescriptor;

  @override
  Future<List<License>> listLicenses({
    int? bibleId,
    String? developerId,
    bool? allAvailable,
    String? contentType,
    String? bearerToken,
  }) => controller.trace(descriptor.id, 'listLicenses', () {
    if (bibleId == null) return List<License>.unmodifiable(_licenses);
    return _licenses
        .where((l) => l.bibleIds == null || l.bibleIds!.contains(bibleId))
        .toList();
  }, arguments: <String, Object?>{'bibleId': bibleId});
}

/// Stateful in-memory fake for [OrganizationsNanoService].
final class FakeOrganizationsNanoService implements OrganizationsNanoService {
  /// Creates a [FakeOrganizationsNanoService] backed by [controller].
  FakeOrganizationsNanoService(
    this.controller, {
    List<Organization>? organizations,
    List<Bible>? bibles,
    List<Playlist>? playlists,
  }) : _organizations = List<Organization>.of(
         organizations ?? const <Organization>[YouVersionFixtures.organization],
       ),
       _bibles = List<Bible>.of(
         bibles ?? const <Bible>[YouVersionFixtures.bible],
       ),
       _playlists = List<Playlist>.of(
         playlists ?? const <Playlist>[YouVersionFixtures.playlist],
       );

  final FakeYouVersionController controller;
  final List<Organization> _organizations;
  final List<Bible> _bibles;
  final List<Playlist> _playlists;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpOrganizationsNanoService.serviceDescriptor;

  @override
  Future<YouVersionPage<Organization>> listOrganizations({
    List<int>? bibleIds,
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
    String? acceptLanguage,
  }) => controller.trace(descriptor.id, 'listOrganizations', () {
    final size = switch (pageSize) {
      PageSizeCount(:final count) => count,
      PageSizeAll() || null => null,
    };
    return controller.slicePage(
      _organizations,
      pageSize: size,
      pageToken: pageToken,
    );
  });

  @override
  Future<Organization> getOrganization(
    String organizationId, {
    String? acceptLanguage,
  }) => controller.trace(
    descriptor.id,
    'getOrganization',
    () => _requireOrg(organizationId),
    arguments: <String, Object?>{'organizationId': organizationId},
  );

  @override
  Future<YouVersionPage<Bible>> listOrganizationBibles(
    String organizationId, {
    int? pageSize,
    String? pageToken,
  }) => controller.trace(descriptor.id, 'listOrganizationBibles', () {
    _requireOrg(organizationId);
    final matching = _bibles
        .where((b) => b.organizationId == organizationId)
        .toList();
    return controller.slicePage(
      matching,
      pageSize: pageSize,
      pageToken: pageToken,
    );
  }, arguments: <String, Object?>{'organizationId': organizationId});

  @override
  Future<YouVersionPage<Playlist>> listOrganizationPlaylists(
    String organizationId, {
    YouVersionPageSize? pageSize,
    List<String>? fields,
    String? pageToken,
    String? acceptLanguage,
  }) => controller.trace(descriptor.id, 'listOrganizationPlaylists', () {
    _requireOrg(organizationId);
    final size = switch (pageSize) {
      PageSizeCount(:final count) => count,
      PageSizeAll() || null => null,
    };
    return controller.slicePage(
      _playlists,
      pageSize: size,
      pageToken: pageToken,
    );
  }, arguments: <String, Object?>{'organizationId': organizationId});

  @override
  Future<Playlist> getOrganizationPlaylist(
    String organizationId,
    int playlistId, {
    String? acceptLanguage,
  }) => controller.trace(descriptor.id, 'getOrganizationPlaylist', () {
    _requireOrg(organizationId);
    for (final p in _playlists) {
      if (p.id == playlistId) return p;
    }
    throw YouVersionFixtures.notFoundException('Playlist $playlistId');
  }, arguments: <String, Object?>{'playlistId': playlistId});

  Organization _requireOrg(String organizationId) {
    for (final o in _organizations) {
      if (o.id == organizationId) return o;
    }
    throw YouVersionFixtures.notFoundException('Organization $organizationId');
  }
}
