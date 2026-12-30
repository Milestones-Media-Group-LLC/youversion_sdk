import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:youversion_platform_sdk/core.dart';
import 'package:youversion_platform_sdk/fonts.dart';
import 'package:youversion_platform_sdk/images.dart';
import 'package:youversion_platform_sdk/languages.dart';
import 'package:youversion_platform_sdk/licenses.dart';
import 'package:youversion_platform_sdk/organizations.dart';
import 'package:youversion_platform_sdk/search.dart';
import 'package:youversion_platform_sdk/verse_of_the_day.dart';
import 'package:youversion_platform_sdk/videos.dart';

void main() {
  final sampleVideoJson = <String, Object?>{
    'id': 'vid-1',
    'organization_id': '05a9aa40-37b6-4e34-b9f1-a443fa4b1fff',
    'title': 'Gospel Intro',
    'description': 'Overview',
    'passage_ids': <String>['JHN.1.1'],
    'language_tag': 'en',
    'runtime': 180,
    'orientation': 'landscape',
    'thumbnail': <String, Object?>{
      'url': 'https://cdn.example.com/thumb.jpg',
      'width': 1280,
      'height': 720,
    },
    'playback_sources': <Map<String, Object?>>[
      <String, Object?>{
        'url': 'https://cdn.example.com/video.m3u8',
        'format': 'hls',
      },
    ],
    'playback_preview_sources': <Map<String, Object?>>[
      <String, Object?>{
        'url': 'https://cdn.example.com/preview.mp4',
        'format': 'mp4',
      },
    ],
    'share_url': 'https://bible.com/videos/1',
  };

  group('HttpSearchNanoService (6 endpoints)', () {
    test('covers all 6 search endpoints and 204 empty queries', () async {
      final requests = <http.Request>[];
      var emptyQueries = false;

      final transport = HttpYouVersionTransport(
        config: YouVersionClientConfig.production(appKey: 'k'),
        httpClient: MockClient((request) async {
          requests.add(request);
          switch (request.url.path) {
            case '/v1/search-queries':
              if (emptyQueries) return http.Response('', 204);
              return http.Response(
                jsonEncode(<String, Object?>{
                  'data': <Map<String, Object?>>[
                    <String, Object?>{'text': 'hope', 'source': 'trending'},
                  ],
                }),
                200,
              );
            case '/v1/search-verses':
              return http.Response(
                jsonEncode(<String, Object?>{
                  'verses': <Map<String, Object?>>[
                    <String, Object?>{'reference': 'ROM.15.13'},
                  ],
                  'user_intent': 'topical',
                  'did_you_mean': const <String>[],
                  'search_instead_for': null,
                  'next_page_token': 'v2',
                }),
                200,
              );
            case '/v1/search-topics':
              return http.Response(
                jsonEncode(<String, Object?>{
                  'topics': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': 42,
                      'text': 'Hope',
                      'subtopics': <String>['Faith', 'Trust'],
                    },
                  ],
                  'did_you_mean': const <String>[],
                  'search_instead_for': null,
                  'total_size': 1,
                }),
                200,
              );
            case '/v1/search-images':
              return http.Response(
                jsonEncode(<String, Object?>{
                  'images': <Map<String, Object?>>[
                    <String, Object?>{'id': 'img-1', 'passage_id': 'ROM.15.13'},
                  ],
                  'next_page_token': null,
                }),
                200,
              );
            case '/v1/search-videos':
              return http.Response(
                jsonEncode(<String, Object?>{
                  'videos': <Map<String, Object?>>[sampleVideoJson],
                  'user_intent': null,
                  'did_you_mean': const <String>[],
                  'search_instead_for': null,
                  'next_page_token': null,
                }),
                200,
              );
            case '/v1/search-unified':
              return http.Response(
                jsonEncode(<String, Object?>{
                  'verses': <Map<String, Object?>>[
                    <String, Object?>{'reference': 'JHN.3.16'},
                  ],
                  'topics': <Map<String, Object?>>[
                    <String, Object?>{
                      'id': null,
                      'text': 'Love',
                      'subtopics': const <String>[],
                    },
                  ],
                  'images': <Map<String, Object?>>[
                    <String, Object?>{'id': 'img-2', 'passage_id': 'JHN.3.16'},
                  ],
                  'videos': <Map<String, Object?>>[
                    <String, Object?>{'id': 'vid-1'},
                  ],
                  'user_intent': 'reference',
                  'did_you_mean': const <String>[],
                  'search_instead_for': null,
                }),
                200,
              );
          }
          return http.Response('Not found', 404);
        }),
      );

      final service = HttpSearchNanoService(transport);

      final suggestions = await service.listSearchQueries(
        languageRanges: const <String>['en'],
        query: 'hop',
        trending: true,
      );
      expect(suggestions.single.text, 'hope');

      final verses = await service.searchVerses(
        query: 'hope',
        bibleId: 3034,
        userIntent: SearchUserIntent.topical,
        pageSize: 10,
      );
      expect(verses.verses.single.reference, 'ROM.15.13');
      expect(verses.nextPageToken, 'v2');

      final topics = await service.searchTopics(
        query: 'hope',
        languageRanges: const <String>['en'],
      );
      expect(topics.topics.single.id, 42);
      expect(topics.totalSize, 1);

      final images = await service.searchImages(query: 'hope', bibleId: 3034);
      expect(images.images.single.id, 'img-1');

      final videos = await service.searchVideos(
        query: 'gospel',
        organizationIds: const <String>['05a9aa40-37b6-4e34-b9f1-a443fa4b1fff'],
        acceptLanguage: 'en-US',
      );
      expect(videos.videos.single.orientation, VideoOrientation.landscape);
      expect(requests.last.headers['accept-language'], 'en-US');

      final unified = await service.searchUnified(
        query: 'John 3:16',
        bibleId: 3034,
        languageRanges: const <String>['en'],
        userIntent: SearchUserIntent.reference,
        fields: const <String>['verses', 'images'],
      );
      expect(unified.verses.single.reference, 'JHN.3.16');
      expect(unified.videos.single.id, 'vid-1');

      emptyQueries = true;
      expect(
        await service.listSearchQueries(languageRanges: const <String>['en']),
        isEmpty,
      );
    });
  });

  group('Verse of the Day, Images, Videos, Fonts', () {
    test(
      'covers VOTD, Images, Videos, and Fonts including CSS stylesheet',
      () async {
        final requests = <http.Request>[];
        var emptyMode = false;

        final transport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(appKey: 'my-app-key'),
          httpClient: MockClient((request) async {
            requests.add(request);
            if (emptyMode) return http.Response('', 204);

            switch (request.url.path) {
              case '/v1/verse-of-the-days':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'data': <Map<String, Object?>>[
                      <String, Object?>{
                        'day': 1,
                        'passage_id': 'GEN.1.1',
                        'image_id': 'img-1',
                      },
                    ],
                  }),
                  200,
                );
              case '/v1/verse-of-the-days/1':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'day': 1,
                    'passage_id': 'GEN.1.1',
                    'image_id': null,
                  }),
                  200,
                );
              case '/v1/images':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'data': <Map<String, Object?>>[
                      <String, Object?>{
                        'id': 'img-1',
                        'image_url': 'https://cdn.example.com/img-1.jpg',
                        'passage_id': 'GEN.1.1',
                        'attribution': 'YouVersion',
                        'language_tag': 'en',
                        'width': 1080,
                        'height': 1080,
                        'aspect_ratio': 1.0,
                      },
                    ],
                    'total_size': 1,
                    'next_page_token': null,
                  }),
                  200,
                );
              case '/v1/images/img-1':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'id': 'img-1',
                    'image_url': 'https://cdn.example.com/img-1.jpg',
                    'passage_id': 'GEN.1.1',
                    'attribution': 'YouVersion',
                    'language_tag': 'en',
                    'width': 1080,
                    'height': 1080,
                    'aspect_ratio': 1.0,
                  }),
                  200,
                );
              case '/v1/videos':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'data': <Map<String, Object?>>[sampleVideoJson],
                    'total_size': 1,
                    'next_page_token': null,
                  }),
                  200,
                );
              case '/v1/videos/vid-1':
                return http.Response(jsonEncode(sampleVideoJson), 200);
              case '/v1/fonts':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'data': <Map<String, Object?>>[
                      <String, Object?>{
                        'id': 1,
                        'slug': 'inter',
                        'family': 'Inter',
                        'variants': <Map<String, Object?>>[
                          <String, Object?>{
                            'weight': 400,
                            'style': 'normal',
                            'sources': <Map<String, Object?>>[
                              <String, Object?>{
                                'format': 'woff2',
                                'url': 'https://cdn.youversion.com/inter.woff2',
                              },
                            ],
                          },
                        ],
                      },
                    ],
                  }),
                  200,
                );
              case '/v1/fonts/1':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'id': 1,
                    'slug': 'inter',
                    'family': 'Inter',
                    'variants': const <Map<String, Object?>>[],
                  }),
                  200,
                );
              case '/v1/fonts/1/stylesheet':
                return http.Response(
                  '@font-face { font-family: "Inter"; }',
                  200,
                  headers: <String, String>{'content-type': 'text/css'},
                );
            }
            return http.Response('Not found', 404);
          }),
        );

        final votdSvc = HttpVerseOfTheDayNanoService(transport);
        final imgSvc = HttpImagesNanoService(transport);
        final vidSvc = HttpVideosNanoService(transport);
        final fontSvc = HttpFontsNanoService(transport);

        final votds = await votdSvc.listVerseOfTheDays(
          languageRanges: const <String>['en'],
        );
        expect(votds.single.day, 1);
        final dayOne = await votdSvc.getVerseOfTheDay(1);
        expect(dayOne.imageId, isNull);

        final images = await imgSvc.listImages(passageId: 'GEN.1.1');
        expect(images.data.single.aspectRatio, 1.0);
        final img = await imgSvc.getImage('img-1');
        expect(VerseImage.fromJson(img.toJson()), img);

        final videos = await vidSvc.listVideos(
          playlistIds: const <int>[12, 14],
          runtimeRanges: const <String>['0-300'],
          acceptLanguage: 'en',
        );
        expect(requests.last.url.queryParametersAll['playlist_ids[]'], <String>[
          '12',
          '14',
        ]);
        expect(
          requests.last.url.queryParametersAll['runtime_ranges[]'],
          <String>['0-300'],
        );
        expect(
          videos.data.single.playbackSources.single.format,
          MediaFormat.hls,
        );
        final vid = await vidSvc.getVideo('vid-1');
        expect(Video.fromJson(vid.toJson()), vid);

        final fonts = await fontSvc.listFonts();
        expect(
          fonts.single.variants.single.sources.single.format,
          FontFormat.woff2,
        );
        final font = await fontSvc.getFont(1);
        expect(font.slug, 'inter');

        final css = await fontSvc.getFontStylesheet(1);
        expect(css, contains('@font-face'));
        expect(requests.last.url.queryParameters['app_key'], 'my-app-key');
        expect(requests.last.headers.containsKey('x-yvp-app-key'), isFalse);
        expect(requests.last.headers['accept'], 'text/css');
        expect(
          fontSvc.stylesheetUri(1).toString(),
          'https://api.youversion.com/v1/fonts/1/stylesheet?app_key=my-app-key',
        );

        emptyMode = true;
        expect(await votdSvc.listVerseOfTheDays(), isEmpty);
        expect((await imgSvc.listImages()).isEmpty, isTrue);
        expect((await vidSvc.listVideos()).isEmpty, isTrue);
      },
    );
  });

  group('Languages, Licenses, Organizations', () {
    test(
      'covers Languages (2), Licenses (1), and Organizations (5) endpoints',
      () async {
        final requests = <http.Request>[];
        var emptyMode = false;

        final transport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(appKey: 'k'),
          httpClient: MockClient((request) async {
            requests.add(request);
            if (emptyMode) return http.Response('', 204);

            switch (request.url.path) {
              case '/v1/languages':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'data': <Map<String, Object?>>[
                      <String, Object?>{
                        'id': 'en',
                        'language': 'en',
                        'text_direction': 'ltr',
                        'display_names': <String, Object?>{'en': 'English'},
                        'default_bible_id': 3034,
                      },
                    ],
                    'next_page_token': null,
                    'total_size': 1,
                  }),
                  200,
                );
              case '/v1/languages/en':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'id': 'en',
                    'language': 'en',
                    'text_direction': 'ltr',
                    'countries': <String>['US'],
                  }),
                  200,
                );
              case '/v1/licenses':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'data': <Map<String, Object?>>[
                      <String, Object?>{
                        'id': 9,
                        'name': 'BSB License',
                        'version': 1,
                        'bible_ids': <int>[3034],
                        'content_types': <String, Object?>{'text': 1},
                        'agreed_dt': '2026-10-01T00:00:00Z',
                      },
                    ],
                  }),
                  200,
                );
              case '/v1/organizations':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'data': <Map<String, Object?>>[
                      <String, Object?>{
                        'id': '05a9aa40-37b6-4e34-b9f1-a443fa4b1fff',
                        'name': 'Life.Church',
                        'address': <String, Object?>{
                          'formatted_locality': 'Edmond, OK',
                          'country': <String, Object?>{
                            'short_name': 'US',
                            'long_name': 'United States',
                          },
                        },
                      },
                    ],
                    'next_page_token': null,
                  }),
                  200,
                );
              case '/v1/organizations/05a9aa40-37b6-4e34-b9f1-a443fa4b1fff':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'id': '05a9aa40-37b6-4e34-b9f1-a443fa4b1fff',
                    'name': 'Life.Church',
                  }),
                  200,
                );
              case '/v1/organizations/05a9aa40-37b6-4e34-b9f1-a443fa4b1fff/bibles':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'data': <Map<String, Object?>>[
                      <String, Object?>{'id': 111, 'abbreviation': 'KJV'},
                    ],
                    'total_size': 1,
                  }),
                  200,
                );
              case '/v1/organizations/05a9aa40-37b6-4e34-b9f1-a443fa4b1fff/playlists':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'data': <Map<String, Object?>>[
                      <String, Object?>{'id': 55, 'title': 'Gospels'},
                    ],
                  }),
                  200,
                );
              case '/v1/organizations/05a9aa40-37b6-4e34-b9f1-a443fa4b1fff/playlists/55':
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'id': 55,
                    'title': 'Gospels',
                    'description': null,
                    'type': 'video',
                    'total': 1,
                    'videos': <String>['vid-1'],
                  }),
                  200,
                );
            }
            return http.Response('Not found', 404);
          }),
        );

        final langSvc = HttpLanguagesNanoService(transport);
        final licSvc = HttpLicensesNanoService(transport);
        final orgSvc = HttpOrganizationsNanoService(transport);

        final langs = await langSvc.listLanguages(
          pageSize: const YouVersionPageSize.all(),
          fields: const <String>['id', 'language'],
          country: 'US',
          biblesAvailable: true,
          imagesAvailable: false,
          acceptLanguage: 'es',
        );
        expect(langs.data.single.textDirection, TextDirection.ltr);
        expect(requests.last.headers['accept-language'], 'es');

        final lang = await langSvc.getLanguage('en');
        expect(lang.countries, const <String>['US']);
        expect(Language.fromJson(lang.toJson()), lang);

        final licenses = await licSvc.listLicenses(
          bibleId: 3034,
          allAvailable: true,
        );
        expect(licenses.single.contentTypes, const <String, int>{'text': 1});
        expect(License.fromJson(licenses.single.toJson()), licenses.single);

        const orgId = '05a9aa40-37b6-4e34-b9f1-a443fa4b1fff';
        final orgs = await orgSvc.listOrganizations(
          bibleIds: const <int>[111, 206],
          pageSize: YouVersionPageSize.count(10),
        );
        expect(orgs.data.single.address!.country!.shortName, 'US');
        expect(requests.last.url.queryParametersAll['bible_ids[]'], <String>[
          '111',
          '206',
        ]);

        final org = await orgSvc.getOrganization(orgId);
        expect(org.name, 'Life.Church');

        final orgBibles = await orgSvc.listOrganizationBibles(orgId);
        expect(orgBibles.data.single.id, 111);

        final playlists = await orgSvc.listOrganizationPlaylists(
          orgId,
          fields: const <String>['id', 'title'],
        );
        expect(playlists.data.single.title, 'Gospels');
        expect(playlists.data.single.videos, isNull);

        final playlist = await orgSvc.getOrganizationPlaylist(orgId, 55);
        expect(playlist.videos, const <String>['vid-1']);
        expect(Playlist.fromJson(playlist.toJson()), playlist);

        emptyMode = true;
        expect((await langSvc.listLanguages()).isEmpty, isTrue);
        expect(await licSvc.listLicenses(), isEmpty);
        expect((await orgSvc.listOrganizations()).isEmpty, isTrue);
        expect((await orgSvc.listOrganizationPlaylists(orgId)).isEmpty, isTrue);
      },
    );
  });
}
