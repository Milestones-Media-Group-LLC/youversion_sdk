part of '../youversion_contract.dart';

/// Searches Bible verses (`GET /v1/search-verses`).
@immutable
final class SearchVersesIntent extends YouVersionIntent {
  const SearchVersesIntent({
    required this.query,
    required this.bibleId,
    this.userIntent,
    this.pageSize,
    this.pageToken,
  });

  final String query;
  final int bibleId;
  final String? userIntent;
  final int? pageSize;
  final String? pageToken;
}

/// Executes unified search (`GET /v1/search-unified`).
@immutable
final class SearchUnifiedIntent extends YouVersionIntent {
  const SearchUnifiedIntent({
    required this.query,
    required this.bibleId,
    required this.languageRanges,
    this.userIntent,
    this.fields,
  });

  final String query;
  final int bibleId;
  final List<String> languageRanges;
  final String? userIntent;
  final List<String>? fields;
}

/// Searches biblical topics (`GET /v1/search-topics`).
@immutable
final class SearchTopicsIntent extends YouVersionIntent {
  const SearchTopicsIntent({required this.query, required this.languageRanges});

  final String query;
  final List<String> languageRanges;
}

/// Requests query suggestions (`GET /v1/search-queries`).
@immutable
final class SearchQueriesIntent extends YouVersionIntent {
  const SearchQueriesIntent({
    required this.languageRanges,
    this.query,
    this.trending,
  });

  final List<String> languageRanges;
  final String? query;
  final bool? trending;
}

/// Lists verse-art images (`GET /v1/images`).
@immutable
final class ListImagesIntent extends YouVersionIntent {
  const ListImagesIntent({
    this.passageId,
    this.languageRanges,
    this.pageSize,
    this.pageToken,
  });

  final String? passageId;
  final List<String>? languageRanges;
  final int? pageSize;
  final String? pageToken;
}

/// Fetches a single verse-art image (`GET /v1/images/{image_id}`).
@immutable
final class GetImageIntent extends YouVersionIntent {
  const GetImageIntent(this.imageId);
  final String imageId;
}

/// Lists videos (`GET /v1/videos`).
@immutable
final class ListVideosIntent extends YouVersionIntent {
  const ListVideosIntent({
    this.pageSize,
    this.pageToken,
    this.organizationIds,
    this.playlistIds,
    this.languageRanges,
    this.runtimeRanges,
    this.acceptLanguage,
  });

  final int? pageSize;
  final String? pageToken;
  final List<String>? organizationIds;
  final List<int>? playlistIds;
  final List<String>? languageRanges;
  final List<String>? runtimeRanges;
  final String? acceptLanguage;
}

/// Fetches a single video (`GET /v1/videos/{video_id}`).
@immutable
final class GetVideoIntent extends YouVersionIntent {
  const GetVideoIntent(this.videoId, {this.acceptLanguage});
  final String videoId;
  final String? acceptLanguage;
}

/// Lists supported font families (`GET /v1/fonts`).
@immutable
final class ListFontsIntent extends YouVersionIntent {
  const ListFontsIntent();
}

/// Fetches a font CSS stylesheet (`GET /v1/fonts/{font_id}/stylesheet`).
@immutable
final class GetFontStylesheetIntent extends YouVersionIntent {
  const GetFontStylesheetIntent(this.fontId, {this.appKey});
  final int fontId;
  final String? appKey;
}

/// Lists supported languages (`GET /v1/languages`).
@immutable
final class ListLanguagesIntent extends YouVersionIntent {
  const ListLanguagesIntent({
    this.pageSize,
    this.allPages = false,
    this.fields,
    this.pageToken,
    this.country,
    this.biblesAvailable,
    this.imagesAvailable,
    this.acceptLanguage,
  });

  final int? pageSize;
  final bool allPages;
  final List<String>? fields;
  final String? pageToken;
  final String? country;
  final bool? biblesAvailable;
  final bool? imagesAvailable;
  final String? acceptLanguage;
}

/// Lists licenses (`GET /v1/licenses`).
@immutable
final class ListLicensesIntent extends YouVersionIntent {
  const ListLicensesIntent({
    this.bibleId,
    this.developerId,
    this.allAvailable,
    this.contentType,
    this.bearerToken,
  });

  final int? bibleId;
  final String? developerId;
  final bool? allAvailable;
  final String? contentType;
  final String? bearerToken;
}

/// Lists organizations (`GET /v1/organizations`).
@immutable
final class ListOrganizationsIntent extends YouVersionIntent {
  const ListOrganizationsIntent({
    this.bibleIds,
    this.pageSize,
    this.allPages = false,
    this.fields,
    this.pageToken,
    this.acceptLanguage,
  });

  final List<int>? bibleIds;
  final int? pageSize;
  final bool allPages;
  final List<String>? fields;
  final String? pageToken;
  final String? acceptLanguage;
}
