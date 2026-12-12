import 'dart:io';

import 'package:youversion_platform_sdk/testing.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

Future<void> main() async {
  final apiKey = Platform.environment['YOUVERSION_API_KEY']?.trim() ?? '';
  final useLive = apiKey.isNotEmpty;

  final YouVersionClient client = useLive
      ? YouVersionClient(
          config: YouVersionClientConfig.production(appKey: apiKey),
        )
      : FakeYouVersionClient.seeded().client;

  try {
    final bible = await client.bibles.getBible(12);
    final passage = await client.bibles.getPassage(
      12,
      'JHN.3.16',
      format: PassageFormat.text,
    );
    stdout.writeln(
      '${useLive ? '[LIVE]' : '[FAKE]'} ${bible.abbreviation ?? bible.id}: '
      '${passage.reference ?? 'JHN.3.16'} -> ${passage.content ?? ''}',
    );
  } on YouVersionApiException catch (err) {
    stderr.writeln('API error: $err');
  } finally {
    client.close();
  }
}
