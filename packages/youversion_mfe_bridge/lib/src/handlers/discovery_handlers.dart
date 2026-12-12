import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

import 'handler_support.dart';

/// Binds search, media (images/videos), fonts, languages, licenses, and
/// organizations contract intents.
List<YouVersionIntentSubscription> registerDiscoveryHandlers(
  MfeHandlerContext ctx,
) => <YouVersionIntentSubscription>[
  ..._registerSearchHandlers(ctx),
  ..._registerMediaHandlers(ctx),
  ..._registerFontHandlers(ctx),
  ..._registerCatalogHandlers(ctx),
];

List<YouVersionIntentSubscription> _registerSearchHandlers(
  MfeHandlerContext ctx,
) {
  final search = ctx.client.search;
  return <YouVersionIntentSubscription>[
    ctx.bind<SearchVersesIntent, YouVersionJsonResult>(search, 'searchVerses', (
      i,
    ) async {
      final res = await search.searchVerses(
        query: i.query,
        bibleId: i.bibleId,
        userIntent: SearchUserIntent.tryParse(i.userIntent),
        pageSize: i.pageSize,
        pageToken: i.pageToken,
      );
      return YouVersionJsonResult(res.toJson());
    }),
    ctx.bind<SearchUnifiedIntent, YouVersionJsonResult>(
      search,
      'searchUnified',
      (i) async {
        final res = await search.searchUnified(
          query: i.query,
          bibleId: i.bibleId,
          languageRanges: i.languageRanges,
          userIntent: SearchUserIntent.tryParse(i.userIntent),
          fields: i.fields,
        );
        return YouVersionJsonResult(res.toJson());
      },
    ),
    ctx.bind<SearchTopicsIntent, YouVersionJsonResult>(search, 'searchTopics', (
      i,
    ) async {
      final res = await search.searchTopics(
        query: i.query,
        languageRanges: i.languageRanges,
      );
      return YouVersionJsonResult(res.toJson());
    }),
    ctx.bind<SearchQueriesIntent, YouVersionListResult>(
      search,
      'listSearchQueries',
      (i) async => ctx.toList(
        await search.listSearchQueries(
          languageRanges: i.languageRanges,
          query: i.query,
          trending: i.trending,
        ),
        (q) => q.toJson(),
      ),
    ),
  ];
}

List<YouVersionIntentSubscription> _registerMediaHandlers(
  MfeHandlerContext ctx,
) {
  final images = ctx.client.images;
  final videos = ctx.client.videos;
  return <YouVersionIntentSubscription>[
    ctx.bind<ListImagesIntent, YouVersionPageResult>(
      images,
      'listImages',
      (i) async => ctx.toPage(
        await images.listImages(
          passageId: i.passageId,
          languageRanges: i.languageRanges,
          pageSize: i.pageSize,
          pageToken: i.pageToken,
        ),
        (img) => img.toJson(),
      ),
    ),
    ctx.bind<GetImageIntent, YouVersionJsonResult>(
      images,
      'getImage',
      (i) async =>
          YouVersionJsonResult((await images.getImage(i.imageId)).toJson()),
    ),
    ctx.bind<ListVideosIntent, YouVersionPageResult>(
      videos,
      'listVideos',
      (i) async => ctx.toPage(
        await videos.listVideos(
          pageSize: i.pageSize,
          pageToken: i.pageToken,
          organizationIds: i.organizationIds,
          playlistIds: i.playlistIds,
          languageRanges: i.languageRanges,
          runtimeRanges: i.runtimeRanges,
          acceptLanguage: i.acceptLanguage,
        ),
        (v) => v.toJson(),
      ),
    ),
    ctx.bind<GetVideoIntent, YouVersionJsonResult>(videos, 'getVideo', (
      i,
    ) async {
      final video = await videos.getVideo(
        i.videoId,
        acceptLanguage: i.acceptLanguage,
      );
      return YouVersionJsonResult(video.toJson());
    }),
  ];
}

List<YouVersionIntentSubscription> _registerFontHandlers(
  MfeHandlerContext ctx,
) => <YouVersionIntentSubscription>[
  ctx.bind<ListFontsIntent, YouVersionListResult>(
    ctx.client.fonts,
    'listFonts',
    (i) async =>
        ctx.toList(await ctx.client.fonts.listFonts(), (f) => f.toJson()),
  ),
  ctx.bind<GetFontStylesheetIntent, YouVersionTextResult>(
    ctx.client.fonts,
    'getFontStylesheet',
    (i) async {
      final css = await ctx.client.fonts.getFontStylesheet(
        i.fontId,
        appKey: i.appKey,
      );
      return YouVersionTextResult(css, contentType: 'text/css');
    },
  ),
];

List<YouVersionIntentSubscription> _registerCatalogHandlers(
  MfeHandlerContext ctx,
) => <YouVersionIntentSubscription>[
  ctx.bind<ListLanguagesIntent, YouVersionPageResult>(
    ctx.client.languages,
    'listLanguages',
    (i) async => ctx.toPage(
      await ctx.client.languages.listLanguages(
        pageSize: ctx.resolvePageSize(i.allPages, i.pageSize),
        fields: i.fields,
        pageToken: i.pageToken,
        country: i.country,
        biblesAvailable: i.biblesAvailable,
        imagesAvailable: i.imagesAvailable,
        acceptLanguage: i.acceptLanguage,
      ),
      (lang) => lang.toJson(),
    ),
  ),
  ctx.bind<ListLicensesIntent, YouVersionListResult>(
    ctx.client.licenses,
    'listLicenses',
    (i) async => ctx.toList(
      await ctx.client.licenses.listLicenses(
        bibleId: i.bibleId,
        developerId: i.developerId,
        allAvailable: i.allAvailable,
        contentType: i.contentType,
        bearerToken: i.bearerToken,
      ),
      (lic) => lic.toJson(),
    ),
  ),
  ctx.bind<ListOrganizationsIntent, YouVersionPageResult>(
    ctx.client.organizations,
    'listOrganizations',
    (i) async => ctx.toPage(
      await ctx.client.organizations.listOrganizations(
        bibleIds: i.bibleIds,
        pageSize: ctx.resolvePageSize(i.allPages, i.pageSize),
        fields: i.fields,
        pageToken: i.pageToken,
        acceptLanguage: i.acceptLanguage,
      ),
      (org) => org.toJson(),
    ),
  ),
];
