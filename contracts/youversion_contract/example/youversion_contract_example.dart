import 'dart:io';

import 'package:youversion_contract/youversion_contract.dart';

Future<void> main() async {
  final bus = InMemoryYouVersionIntentBus();
  final sub = bus.registerIntentHandler<GetBibleIntent, YouVersionJsonResult>(
    (intent) async => YouVersionJsonResult(<String, Object?>{
      'id': intent.bibleId,
      'abbreviation': 'ASV',
      'title': 'American Standard Version',
    }),
  );

  try {
    final resolution = await bus.dispatch<GetBibleIntent, YouVersionJsonResult>(
      const GetBibleIntent(12),
    );
    switch (resolution) {
      case YouVersionCompleted<YouVersionJsonResult>(:final result):
        stdout.writeln('Resolved Bible: ${result.data['title']}');
      case YouVersionFaulted<YouVersionJsonResult>(:final code, :final message):
        stderr.writeln('Contract fault ($code): $message');
    }
  } finally {
    sub.cancel();
    await bus.dispose();
  }
}
