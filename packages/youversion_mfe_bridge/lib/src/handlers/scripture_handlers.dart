import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

import 'handler_support.dart';

/// Binds scripture, audio Bible, and Verse of the Day contract intents.
List<YouVersionIntentSubscription> registerScriptureHandlers(
  MfeHandlerContext ctx,
) => <YouVersionIntentSubscription>[
  ..._registerBibleCoreHandlers(ctx),
  ..._registerBibleHierarchyHandlers(ctx),
  ..._registerAudioAndVotdHandlers(ctx),
];

List<YouVersionIntentSubscription> _registerBibleCoreHandlers(
  MfeHandlerContext ctx,
) {
  final bibles = ctx.client.bibles;
  return <YouVersionIntentSubscription>[
    ctx.bind<ListBiblesIntent, YouVersionPageResult>(
      bibles,
      'listBibles',
      (i) async => ctx.toPage(
        await bibles.listBibles(
          languageRanges: i.languageRanges,
          allAvailable: i.allAvailable,
          licenseId: i.licenseId,
          pageSize: ctx.resolvePageSize(i.allPages, i.pageSize),
          fields: i.fields,
          pageToken: i.pageToken,
        ),
        (b) => b.toJson(),
      ),
    ),
    ctx.bind<GetBibleIntent, YouVersionJsonResult>(
      bibles,
      'getBible',
      (i) async =>
          YouVersionJsonResult((await bibles.getBible(i.bibleId)).toJson()),
    ),
    ctx.bind<GetBibleIndexIntent, YouVersionJsonResult>(
      bibles,
      'getBibleIndex',
      (i) async => YouVersionJsonResult(
        (await bibles.getBibleIndex(i.bibleId)).toJson(),
      ),
    ),
    ctx.bind<GetPassageIntent, YouVersionJsonResult>(bibles, 'getPassage', (
      i,
    ) async {
      final passage = await bibles.getPassage(
        i.bibleId,
        i.passageId,
        format: PassageFormat.tryParse(i.format),
        includeHeadings: i.includeHeadings,
        includeNotes: i.includeNotes,
      );
      return YouVersionJsonResult(passage.toJson());
    }),
  ];
}

List<YouVersionIntentSubscription> _registerBibleHierarchyHandlers(
  MfeHandlerContext ctx,
) {
  final bibles = ctx.client.bibles;
  return <YouVersionIntentSubscription>[
    ctx.bind<ListBooksIntent, YouVersionListResult>(
      bibles,
      'listBooks',
      (i) async => ctx.toList(
        await bibles.listBooks(i.bibleId, canon: BibleCanon.tryParse(i.canon)),
        (b) => b.toJson(),
      ),
    ),
    ctx.bind<ListChaptersIntent, YouVersionListResult>(
      bibles,
      'listChapters',
      (i) async => ctx.toList(
        await bibles.listChapters(i.bibleId, i.bookId),
        (c) => c.toJson(),
      ),
    ),
    ctx.bind<ListVersesIntent, YouVersionListResult>(
      bibles,
      'listVerses',
      (i) async => ctx.toList(
        await bibles.listVerses(i.bibleId, i.bookId, i.chapterId),
        (v) => v.toJson(),
      ),
    ),
  ];
}

List<YouVersionIntentSubscription> _registerAudioAndVotdHandlers(
  MfeHandlerContext ctx,
) {
  final audio = ctx.client.audioBibles;
  final votd = ctx.client.verseOfTheDay;
  return <YouVersionIntentSubscription>[
    ctx.bind<ListAudioBiblesIntent, YouVersionPageResult>(
      audio,
      'listAudioBibles',
      (i) async => ctx.toPage(
        await audio.listAudioBibles(
          bibleId: i.bibleId,
          languageRanges: i.languageRanges,
          stableIds: i.stableIds,
          pageSize: i.pageSize,
          pageToken: i.pageToken,
        ),
        (a) => a.toJson(),
      ),
    ),
    ctx.bind<GetAudioChapterIntent, YouVersionJsonResult>(audio, 'getChapter', (
      i,
    ) async {
      final chapter = await audio.getChapter(
        i.audioBibleId,
        i.bookId,
        i.chapterId,
      );
      return YouVersionJsonResult(chapter.toJson());
    }),
    ctx.bind<GetVerseOfTheDayIntent, YouVersionJsonResult>(
      votd,
      'getVerseOfTheDay',
      (i) async {
        final entry = await votd.getVerseOfTheDay(
          i.day,
          languageRanges: i.languageRanges,
        );
        return YouVersionJsonResult(entry.toJson());
      },
    ),
    ctx.bind<ListVerseOfTheDaysIntent, YouVersionListResult>(
      votd,
      'listVerseOfTheDays',
      (i) async => ctx.toList(
        await votd.listVerseOfTheDays(languageRanges: i.languageRanges),
        (v) => v.toJson(),
      ),
    ),
  ];
}
