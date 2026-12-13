import 'package:test/test.dart';
import 'package:youversion_platform_sdk/testing.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

void main() {
  group('FakeYouVersionClient & YouVersionFixtures', () {
    test(
      'registers all 16 descriptors / 58 routes and exercises every domain',
      () async {
        final fake = FakeYouVersionClient.seeded();
        final client = fake.client;

        expect(client.registry.descriptors, hasLength(16));
        final routes = <String>{
          for (final desc in client.registry.descriptors) ...desc.endpoints,
        };
        expect(routes, hasLength(58));

        // Bibles + multi-page YouVersionPaginator
        final allBibles = await YouVersionPaginator.collectAll<Bible>(
          (token) => client.bibles.listBibles(
            languageRanges: const <String>['en'],
            pageSize: YouVersionPageSize.count(1),
            pageToken: token,
          ),
        );
        expect(allBibles.map((b) => b.id), const <int>[12, 3034]);
        expect((await client.bibles.getBible(12)).abbreviation, 'ASV');
        expect((await client.bibles.getBibleIndex(12)).books, isNotEmpty);
        expect(
          (await client.bibles.getPassage(
            12,
            'JHN.3.16',
            format: PassageFormat.html,
          )).content,
          contains('<div>'),
        );
        expect((await client.bibles.listBooks(12)).first.id, 'JHN');
        expect((await client.bibles.getBook(12, 'JHN')).title, 'John');
        expect((await client.bibles.listChapters(12, 'JHN')).first.id, '3');
        expect(
          (await client.bibles.getChapter(12, 'JHN', '3')).passageId,
          'JHN.3',
        );
        expect((await client.bibles.listVerses(12, 'JHN', '3')).first.id, '16');
        expect(
          (await client.bibles.getVerse(12, 'JHN', '3', '16')).title,
          '16',
        );

        // Audio Bibles + VOTD
        final abPage = await client.audioBibles.listAudioBibles(bibleId: 12);
        final abId = abPage.data.single.id;
        expect(
          (await client.audioBibles.getAudioBible(abId)).stableId,
          'asv-audio',
        );
        expect(
          (await client.audioBibles.getAudioBibleIndex(abId)).books,
          isNotEmpty,
        );
        expect((await client.audioBibles.listBooks(abId)).first.id, 'JHN');
        expect((await client.audioBibles.getBook(abId, 'JHN')).id, 'JHN');
        expect(
          (await client.audioBibles.listChapters(abId, 'JHN')).first.id,
          '3',
        );
        expect(
          (await client.audioBibles.getChapter(abId, 'JHN', '3')).durationMs,
          152726,
        );
        expect(await client.verseOfTheDay.listVerseOfTheDays(), hasLength(2));
        expect(
          (await client.verseOfTheDay.getVerseOfTheDay(1)).passageId,
          'ISA.43.18-19',
        );

        // Search (6 endpoints) + Media + Fonts + Catalog
        expect(
          await client.search.listSearchQueries(languageRanges: const ['en']),
          isNotEmpty,
        );
        expect(
          (await client.search.searchVerses(query: 'love', bibleId: 12)).verses,
          hasLength(2),
        );
        expect(
          (await client.search.searchTopics(
            query: 'love',
            languageRanges: const ['en'],
          )).topics,
          hasLength(1),
        );
        expect(
          (await client.search.searchImages(query: 'love', bibleId: 12)).images,
          hasLength(1),
        );
        expect(
          (await client.search.searchVideos(query: 'love')).videos,
          hasLength(1),
        );
        expect(
          (await client.search.searchUnified(
            query: 'love',
            bibleId: 12,
            languageRanges: const ['en'],
          )).videos,
          hasLength(1),
        );
        expect((await client.images.listImages()).data, hasLength(1));
        expect((await client.images.getImage('img-1')).passageId, 'JHN.3.16');
        expect((await client.videos.listVideos()).data, hasLength(1));
        expect((await client.videos.getVideo('vid-1')).runtime, 180);
        expect(await client.fonts.listFonts(), hasLength(1));
        expect((await client.fonts.getFont(1)).slug, 'untitled-serif');
        expect(await client.fonts.getFontStylesheet(1), contains('@font-face'));
        expect(
          client.fonts.stylesheetUri(1, appKey: 'k').queryParameters['app_key'],
          'k',
        );
        expect((await client.languages.listLanguages()).data, hasLength(1));
        expect(
          (await client.languages.getLanguage('en')).localizedName,
          'English',
        );
        expect(await client.licenses.listLicenses(bibleId: 12), hasLength(1));

        final orgId = YouVersionFixtures.organization.id;
        expect(
          (await client.organizations.listOrganizations()).data,
          hasLength(1),
        );
        expect(
          (await client.organizations.getOrganization(orgId)).name,
          'Public Domain',
        );
        expect(
          (await client.organizations.listOrganizationBibles(orgId)).data,
          hasLength(1),
        );
        expect(
          (await client.organizations.listOrganizationPlaylists(orgId)).data,
          hasLength(1),
        );
        expect(
          (await client.organizations.getOrganizationPlaylist(
            orgId,
            101,
          )).title,
          'Gospel Essentials',
        );

        // Auth Sign-In OIDC/PKCE, DataExchange, Apps, Permissions
        final authUri = client.auth.buildAuthorizeUri(
          YouVersionAuthorizeRequest(
            redirectUri: Uri.parse('https://app.example.com/cb'),
            state: 'fake-state',
            nonce: YouVersionAuthFixtures.sampleNonce,
            codeChallenge: 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
          ),
        );
        expect(authUri.path, '/auth/authorize');
        expect(
          client.auth.buildCallbackReplayUri(state: 'fake-state').path,
          '/auth/callback',
        );
        expect(
          client.auth.parseCallbackUri(
            Uri.parse('https://app.example.com/cb?state=fake-state'),
            expectedState: 'fake-state',
          ),
          isA<YouVersionAuthStateCallback>(),
        );
        expect(
          (await client.auth.exchangeAuthorizationCode(
            code: 'fake-code',
            redirectUri: Uri.parse('https://app.example.com/cb'),
            codeVerifier: 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk',
          )).accessToken,
          'fake_access_token_sample',
        );
        expect(
          (await client.auth.refreshToken(
            refreshToken: 'fake_refresh_token_sample',
          )).accessToken,
          'fake_refreshed_access_token',
        );
        expect(
          (await client.auth.getOidcConfiguration()).issuer,
          YouVersionIdTokenClaims.defaultIssuer,
        );
        expect((await client.auth.getJwks()).keys, hasLength(1));

        expect(
          (await client.dataExchange.createToken(
            requestedPermissions: const ['notes'],
          )).token,
          'dx_token_sample',
        );
        expect(
          await client.dataExchange.getApprovalPage(token: 'dx'),
          isA<DataExchangeApprovalPage>(),
        );
        final completedDx = await client.dataExchange.completeApproval(
          token: 'dx',
        );
        expect(completedDx.callbackResult, isA<DataExchangeCallbackGranted>());
        expect(
          completedDx.callbackResult.status,
          DataExchangeCallbackStatus.granted,
        );
        expect(
          (await client.apps.getApp('test-app-id')).status,
          AppStatus.live,
        );
        expect(
          (await client.permissions.getAppPermissions(
            'test-app-id',
          )).permissions,
          contains('notes'),
        );
      },
    );

    test('supports stateful Highlights & Notes CRUD and clear flags', () async {
      final fake = FakeYouVersionClient.seeded();
      final client = fake.client;

      // Highlights create -> list -> delete -> empty
      await client.highlights.createHighlight(
        const HighlightCreateRequest(
          requestId: 'req-h1',
          highlight: Highlight(
            bibleId: 12,
            passageId: 'ROM.8.28',
            color: 'aaffaa',
          ),
        ),
      );
      expect(
        await client.highlights.listHighlights(
          bibleId: 12,
          passageId: 'ROM.8.28',
        ),
        hasLength(1),
      );
      await client.highlights.deleteHighlight(
        bibleId: 12,
        passageId: 'ROM.8.28',
      );
      expect(
        await client.highlights.listHighlights(
          bibleId: 12,
          passageId: 'ROM.8.28',
        ),
        isEmpty,
      );

      // Notes create -> list -> get -> update with clearFlags -> delete -> 404
      final created = await client.notes.createNote(
        NoteCreateRequest(
          requestId: 'req-n1',
          title: 'Initial Title',
          content: 'Walking in love',
          color: 'ffffff',
          passage: const NotePassage(bibleId: 12, passageId: 'EPH.5.2'),
          languageTag: 'en',
          tags: const <String>['love'],
        ),
      );
      expect(
        (await client.notes.listNotes(passageId: 'EPH.5.2')).data.single.id,
        created.id,
      );
      expect((await client.notes.getNote(created.id)).title, 'Initial Title');

      final updated = await client.notes.updateNote(
        created.id,
        NoteUpdateRequest(
          content: 'Updated body',
          clearTitle: true,
          clearColor: true,
          clearTags: true,
        ),
      );
      expect(updated.title, isNull);
      expect(updated.color, isNull);
      expect(updated.tags, isNull);
      expect(updated.content, 'Updated body');

      await client.notes.deleteNote(created.id);
      await expectLater(
        () => client.notes.getNote(created.id),
        throwsA(
          isA<YouVersionNotFoundException>().having(
            (e) => e.isNotFound,
            'isNotFound',
            isTrue,
          ),
        ),
      );
    });

    test('records calls, injects faults, and resets cleanly', () async {
      final fake = FakeYouVersionClient.seeded();

      // failNext (one-shot)
      fake.controller.failNext(YouVersionFixtures.invalidApiKeyException());
      await expectLater(
        () => fake.client.verseOfTheDay.getVerseOfTheDay(1),
        throwsA(
          isA<YouVersionAuthException>()
              .having((e) => e.isAuthError, 'isAuthError', isTrue)
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
              .having((e) => e.code, 'code', 'oauth.v2.InvalidApiKey'),
        ),
      );
      expect((await fake.client.verseOfTheDay.getVerseOfTheDay(1)).day, 1);

      // failOperation (one-shot) and failService (persistent until cleared/reset)
      fake.controller.failOperation(
        HttpFontsNanoService.serviceDescriptor.id,
        'listFonts',
        YouVersionFixtures.rateLimitedException(
          retryAfter: const Duration(seconds: 7),
        ),
        once: true,
      );
      await expectLater(
        () => fake.client.fonts.listFonts(),
        throwsA(
          isA<YouVersionRateLimitException>()
              .having((e) => e.isRetryable, 'isRetryable', isTrue)
              .having(
                (e) => e.retryAfter,
                'retryAfter',
                const Duration(seconds: 7),
              ),
        ),
      );
      expect(await fake.client.fonts.listFonts(), hasLength(1));

      fake.controller.failService(
        HttpAppsNanoService.serviceDescriptor.id,
        YouVersionFixtures.notFoundException('App'),
      );
      await expectLater(
        () => fake.client.apps.getApp('test-app-id'),
        throwsA(isA<YouVersionNotFoundException>()),
      );

      expect(
        fake.controller.calls.map((c) => '${c.serviceId}:${c.operation}'),
        contains('youversion.service.fonts:listFonts'),
      );

      await fake.client.highlights.deleteHighlight(
        bibleId: 12,
        passageId: 'JHN.3.16',
      );
      fake.reset();
      expect(fake.controller.calls, isEmpty);
      expect(
        (await fake.client.apps.getApp('test-app-id')).appId,
        'test-app-id',
      );
      expect(
        await fake.client.highlights.listHighlights(
          bibleId: 12,
          passageId: 'JHN.3.16',
        ),
        hasLength(1),
      );
    });
  });
}
