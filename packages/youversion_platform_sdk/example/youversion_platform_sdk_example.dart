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
    stderr.writeln(_describeException(err));
  } finally {
    client.close();
  }
}

String _describeException(YouVersionApiException err) => switch (err) {
  YouVersionAuthException(:final statusCode) =>
    'Auth failure ($statusCode): check credentials (${err.code}).',
  YouVersionRateLimitException(:final retryAfter) =>
    'Rate limited (retry after: $retryAfter): ${err.message}',
  YouVersionNotFoundException() => 'Not found: ${err.message}',
  YouVersionValidationException(:final message) => 'Validation error: $message',
  YouVersionClientException(:final statusCode, :final message) =>
    'Client error ($statusCode): $message',
  YouVersionServerException(:final statusCode, :final message) =>
    'Upstream server error ($statusCode): $message',
  YouVersionNetworkException(:final message) => 'Network failure: $message',
  YouVersionTimeoutException(:final timeout) =>
    'Timed out (${timeout?.inSeconds}s): ${err.message}',
  YouVersionDecodingException(:final message) => 'Decoding error: $message',
  YouVersionUnknownException(:final message) => 'Unexpected error: $message',
};
