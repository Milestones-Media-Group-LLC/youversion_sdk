import 'dart:io';

import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_mfe_bridge/youversion_mfe_bridge.dart';
import 'package:youversion_platform_sdk/testing.dart';

Future<void> main() async {
  final fake = FakeYouVersionClient.seeded();
  final host = YouVersionMfeHost.start(
    client: fake.client,
    closeClientOnDispose: true,
  );

  try {
    final resolution = await host.bus
        .dispatch<GetPassageIntent, YouVersionJsonResult>(
          const GetPassageIntent(
            bibleId: 12,
            passageId: 'JHN.3.16',
            format: 'text',
          ),
        );
    switch (resolution) {
      case YouVersionCompleted<YouVersionJsonResult>(:final result):
        stdout.writeln(
          'MFE passage (${result.data['reference']}): '
          '${result.data['content']}',
        );
      case YouVersionFaulted<YouVersionJsonResult>(:final code, :final message):
        stderr.writeln('MFE fault ($code): $message');
    }
  } finally {
    await host.dispose();
  }
}
