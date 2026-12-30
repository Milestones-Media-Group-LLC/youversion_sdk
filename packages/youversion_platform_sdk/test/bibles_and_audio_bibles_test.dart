import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:youversion_platform_sdk/audio_bibles.dart';
import 'package:youversion_platform_sdk/bibles.dart';
import 'package:youversion_platform_sdk/core.dart';

void main() {
  group('HttpBiblesNanoService (10 endpoints)', () {
    test(
      'covers all 10 Bible endpoints, query params, and 204 handling',
      () async {
        final requests = <http.Request>[];
        var returnNoContent = false;

        final transport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(appKey: 'app-key'),
          httpClient: MockClient((request) async {
            requests.add(request);
            if (returnNoContent) {
              return http.Response('', 204);
            }

            final path = request.url.path;
            if (path == '/v1/bibles') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'data': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': 3034,
                      'abbreviation': 'BSB',
                      'title': 'Berean Standard Bible',
                      'language_tag': 'en',
                      'books': <String>['GEN', 'JHN'],
                      'organization_id': null,
                    },
                  ],
                  'next_page_token': 'next-2',
                  'total_size': 1,
                }),
                200,
              );
            }
            if (path == '/v1/bibles/3034') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'id': 3034,
                  'abbreviation': 'BSB',
                  'title': 'Berean Standard Bible',
                  'publisher_name': 'Bible Hub',
                }),
                200,
              );
            }
            if (path == '/v1/bibles/3034/index') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'text_direction': 'ltr',
                  'books': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': 'JHN',
                      'title': 'John',
                      'canon': 'new_testament',
                      'intro': <String, Object?>{
                        'id': 'INTRO',
                        'passage_id': 'JHN.INTRO',
                        'title': 'Introduction',
                      },
                      'chapters': <Map<String, Object?>>[
                        <String, Object?>{
                          'id': '3',
                          'passage_id': 'JHN.3',
                          'title': 'John 3',
                          'verses': <Map<String, Object?>>[
                            <String, Object?>{
                              'id': '16',
                              'passage_id': 'JHN.3.16',
                              'title': '16',
                            },
                          ],
                        },
                      ],
                    },
                  ],
                }),
                200,
              );
            }
            if (path == '/v1/bibles/3034/passages/JHN.3.16') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'id': 'JHN.3.16',
                  'content': '<p>For God so loved the world...</p>',
                  'reference': 'John 3:16',
                }),
                200,
              );
            }
            if (path == '/v1/bibles/3034/books') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'data': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': 'JHN',
                      'title': 'John',
                      'canon': 'new_testament',
                    },
                  ],
                }),
                200,
              );
            }
            if (path == '/v1/bibles/3034/books/JHN') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'id': 'JHN',
                  'title': 'John',
                  'full_title': 'The Gospel According to John',
                  'abbreviation': 'Jhn',
                  'canon': 'new_testament',
                }),
                200,
              );
            }
            if (path == '/v1/bibles/3034/books/JHN/chapters') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'data': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': '3',
                      'passage_id': 'JHN.3',
                      'title': '3',
                    },
                  ],
                }),
                200,
              );
            }
            if (path == '/v1/bibles/3034/books/JHN/chapters/3') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'id': '3',
                  'passage_id': 'JHN.3',
                  'title': 'Chapter 3',
                  'verses': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': '16',
                      'passage_id': 'JHN.3.16',
                      'title': '16',
                    },
                  ],
                }),
                200,
              );
            }
            if (path == '/v1/bibles/3034/books/JHN/chapters/3/verses') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'data': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': '16',
                      'passage_id': 'JHN.3.16',
                      'title': '16',
                    },
                  ],
                }),
                200,
              );
            }
            if (path == '/v1/bibles/3034/books/JHN/chapters/3/verses/16') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'id': '16',
                  'passage_id': 'JHN.3.16',
                  'title': '16',
                }),
                200,
              );
            }
            return http.Response('Not found', 404);
          }),
        );

        final service = HttpBiblesNanoService(transport);

        final biblesPage = await service.listBibles(
          languageRanges: const <String>['en'],
          allAvailable: true,
          licenseId: 7,
          pageSize: const YouVersionPageSize.all(),
          fields: const <String>['id', 'title'],
          pageToken: 'tok-1',
        );
        expect(biblesPage.data.single.id, 3034);
        expect(biblesPage.nextPageToken, 'next-2');
        expect(requests.last.url.queryParameters['page_size'], '*');
        expect(requests.last.url.queryParametersAll['fields[]'], <String>[
          'id',
          'title',
        ]);
        expect(
          requests.last.url.queryParametersAll['language_ranges[]'],
          <String>['en'],
        );
        expect(requests.last.url.queryParameters['all_available'], 'true');
        expect(requests.last.url.queryParameters['license_id'], '7');
        expect(requests.last.url.queryParameters['page_token'], 'tok-1');

        final bible = await service.getBible(3034);
        expect(bible.abbreviation, 'BSB');
        expect(Bible.fromJson(bible.toJson()), bible);

        final index = await service.getBibleIndex(3034);
        expect(index.textDirection, 'ltr');
        expect(index.books!.single.canon, BibleCanon.newTestament);
        expect(BibleIndex.fromJson(index.toJson()), index);

        final passage = await service.getPassage(
          3034,
          'JHN.3.16',
          format: PassageFormat.html,
          includeHeadings: false,
          includeNotes: true,
        );
        expect(passage.reference, 'John 3:16');
        expect(requests.last.url.queryParameters['format'], 'html');
        expect(requests.last.url.queryParameters['include_headings'], 'false');
        expect(requests.last.url.queryParameters['include_notes'], 'true');
        expect(Passage.fromJson(passage.toJson()), passage);

        final books = await service.listBooks(
          3034,
          canon: BibleCanon.newTestament,
        );
        expect(books.single.id, 'JHN');
        expect(requests.last.url.queryParameters['canon'], 'new_testament');

        final book = await service.getBook(3034, 'JHN');
        expect(book.fullTitle, 'The Gospel According to John');
        expect(Book.fromJson(book.toJson()), book);

        final chapters = await service.listChapters(3034, 'JHN');
        expect(chapters.single.id, '3');

        final chapter = await service.getChapter(3034, 'JHN', '3');
        expect(chapter.verses!.single.passageId, 'JHN.3.16');
        expect(Chapter.fromJson(chapter.toJson()), chapter);

        final verses = await service.listVerses(3034, 'JHN', '3');
        expect(verses.single.id, '16');

        final verse = await service.getVerse(3034, 'JHN', '3', '16');
        expect(verse.passageId, 'JHN.3.16');
        expect(Verse.fromJson(verse.toJson()), verse);

        returnNoContent = true;
        final emptyBibles = await service.listBibles(
          languageRanges: const <String>['zz'],
        );
        expect(emptyBibles.isEmpty, isTrue);
        expect(await service.listBooks(3034), isEmpty);
        expect(await service.listChapters(3034, 'JHN'), isEmpty);
        expect(await service.listVerses(3034, 'JHN', '3'), isEmpty);
      },
    );
  });

  group('HttpAudioBiblesNanoService (7 endpoints)', () {
    test(
      'covers all 7 Audio Bible endpoints including timings and 204',
      () async {
        final requests = <http.Request>[];
        var emptyList = false;

        final transport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(appKey: 'app-key'),
          httpClient: MockClient((request) async {
            requests.add(request);
            if (emptyList) return http.Response('', 204);

            final path = request.url.path;
            if (path == '/v1/audio-bibles') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'data': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': 'aud-1',
                      'stable_id': 'Ab3dE5fG7hJ9kL2mN4pQ6g',
                      'title': 'BSB Audio',
                      'dramatized': false,
                      'has_timings': true,
                      'copyright': null,
                      'organization_id': null,
                      'bible_ids': <int>[3034],
                      'language_tag': 'en',
                    },
                  ],
                  'next_page_token': null,
                  'total_size': 1,
                }),
                200,
              );
            }
            if (path == '/v1/audio-bibles/aud-1') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'id': 'aud-1',
                  'stable_id': 'Ab3dE5fG7hJ9kL2mN4pQ6g',
                  'title': 'BSB Audio',
                  'dramatized': false,
                  'has_timings': true,
                  'copyright': 'Public Domain',
                  'organization_id': '05a9aa40-37b6-4e34-b9f1-a443fa4b1fff',
                  'bible_ids': <int>[3034],
                  'language_tag': 'en',
                }),
                200,
              );
            }
            if (path == '/v1/audio-bibles/aud-1/index') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'text_direction': 'ltr',
                  'books': <Map<String, Object?>>[
                    <String, Object?>{'id': 'JHN', 'title': 'John'},
                  ],
                }),
                200,
              );
            }
            if (path == '/v1/audio-bibles/aud-1/books') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'data': <Map<String, Object?>>[
                    <String, Object?>{'id': 'JHN', 'title': 'John'},
                  ],
                }),
                200,
              );
            }
            if (path == '/v1/audio-bibles/aud-1/books/JHN') {
              return http.Response(
                jsonEncode(<String, Object?>{'id': 'JHN', 'title': 'John'}),
                200,
              );
            }
            if (path == '/v1/audio-bibles/aud-1/books/JHN/chapters') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'data': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': '3',
                      'passage_id': 'JHN.3',
                      'title': '3',
                    },
                  ],
                }),
                200,
              );
            }
            if (path == '/v1/audio-bibles/aud-1/books/JHN/chapters/3') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'id': '3',
                  'passage_id': 'JHN.3',
                  'duration_ms': 92000,
                  'playback_sources': <Map<String, Object?>>[
                    <String, Object?>{
                      'url': 'https://cdn.example.com/jhn3.m3u8',
                      'format': 'hls',
                    },
                  ],
                  'timings': <Map<String, Object?>>[
                    <String, Object?>{
                      'passage_id': 'JHN.3.16',
                      'start_ms': 41000,
                      'end_ms': 49500,
                    },
                  ],
                }),
                200,
              );
            }
            return http.Response('Not found', 404);
          }),
        );

        final service = HttpAudioBiblesNanoService(transport);

        final list = await service.listAudioBibles(
          bibleId: 3034,
          languageRanges: const <String>['en'],
          stableIds: const <String>['Ab3dE5fG7hJ9kL2mN4pQ6g'],
          pageSize: 10,
          pageToken: 'p1',
        );
        expect(list.data.single.id, 'aud-1');
        expect(requests.last.url.queryParameters['bible_id'], '3034');
        expect(requests.last.url.queryParametersAll['stable_ids[]'], <String>[
          'Ab3dE5fG7hJ9kL2mN4pQ6g',
        ]);

        final detail = await service.getAudioBible('aud-1');
        expect(detail.hasTimings, isTrue);
        expect(AudioBible.fromJson(detail.toJson()), detail);

        final idx = await service.getAudioBibleIndex('aud-1');
        expect(idx.books!.single.id, 'JHN');

        final books = await service.listBooks('aud-1');
        expect(books.single.id, 'JHN');

        final book = await service.getBook('aud-1', 'JHN');
        expect(book.id, 'JHN');

        final chapters = await service.listChapters('aud-1', 'JHN');
        expect(chapters.single.passageId, 'JHN.3');

        final chapter = await service.getChapter('aud-1', 'JHN', '3');
        expect(chapter.durationMs, 92000);
        expect(chapter.playbackSources.single.format, AudioFormat.hls);
        expect(chapter.timings!.single.passageId, 'JHN.3.16');
        expect(AudioChapter.fromJson(chapter.toJson()), chapter);

        emptyList = true;
        final emptyPage = await service.listAudioBibles();
        expect(emptyPage.isEmpty, isTrue);
      },
    );
  });
}
