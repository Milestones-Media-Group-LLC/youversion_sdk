import 'dart:async';

import 'package:meta/meta.dart';

part 'src/auth_intents.dart';
part 'src/contract_bus.dart';
part 'src/discovery_intents.dart';
part 'src/scripture_intents.dart';
part 'src/user_intents.dart';

/// Canonical contract identifier shared across hosts and MFEs.
const String youVersionContractName = 'youversion';

/// Semantic version of the `youversion_contract` surface.
const String youVersionContractVersion = '0.1.0';

/// Exhaustive sealed root for all cross-MFE YouVersion intents.
sealed class YouVersionIntent {
  const YouVersionIntent();
}
