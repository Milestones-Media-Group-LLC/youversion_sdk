import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

import 'handlers/auth_handlers.dart';
import 'handlers/discovery_handlers.dart';
import 'handlers/handler_support.dart';
import 'handlers/scripture_handlers.dart';
import 'handlers/user_handlers.dart';
import 'service_scope.dart';

/// Headless L3 MFE bridge wiring a [YouVersionClient] and all 16 L1
/// nano-services into a [YouVersionServiceScope] and [YouVersionIntentBus].
final class YouVersionMfeHost {
  YouVersionMfeHost._({
    required this.client,
    required this.bus,
    required this.scope,
    required bool ownsBus,
  }) : _ownsBus = ownsBus;

  /// Starts a [YouVersionMfeHost], registering [client] and all 16 L1
  /// nano-services in [scope] and binding contract intent handlers on [bus].
  factory YouVersionMfeHost.start({
    required YouVersionClient client,
    YouVersionIntentBus? bus,
    YouVersionServiceScope? parentScope,
    bool closeClientOnDispose = false,
  }) {
    final effectiveBus = bus ?? InMemoryYouVersionIntentBus();
    final scope = parentScope == null
        ? YouVersionServiceScope()
        : parentScope.createChildScope();
    final host = YouVersionMfeHost._(
      client: client,
      bus: effectiveBus,
      scope: scope,
      ownsBus: bus == null,
    );
    host._registerScope(closeClientOnDispose);
    host._bindHandlers();
    return host;
  }

  /// Active L2 composition host.
  final YouVersionClient client;

  /// Contract bus serving intents and emitting domain events.
  final YouVersionIntentBus bus;

  /// DI scope containing [client] and every L1 nano-service interface.
  final YouVersionServiceScope scope;

  final bool _ownsBus;
  final List<YouVersionIntentSubscription> _subscriptions =
      <YouVersionIntentSubscription>[];
  bool _disposed = false;

  void _registerScope(bool closeClientOnDispose) {
    scope.registerSingleton<YouVersionClient>(
      client,
      dispose: closeClientOnDispose ? client.close : null,
    );
    scope.registerSingleton<YouVersionIntentBus>(bus);
    scope.registerSingleton<YouVersionServiceRegistry>(client.registry);
    scope.registerSingleton<YouVersionServiceBoundary>(client.boundary);
    scope.registerSingleton<AuthNanoService>(client.auth);
    scope.registerSingleton<DataExchangeNanoService>(client.dataExchange);
    scope.registerSingleton<AppsNanoService>(client.apps);
    scope.registerSingleton<PermissionsNanoService>(client.permissions);
    scope.registerSingleton<BiblesNanoService>(client.bibles);
    scope.registerSingleton<AudioBiblesNanoService>(client.audioBibles);
    scope.registerSingleton<HighlightsNanoService>(client.highlights);
    scope.registerSingleton<NotesNanoService>(client.notes);
    scope.registerSingleton<SearchNanoService>(client.search);
    scope.registerSingleton<VerseOfTheDayNanoService>(client.verseOfTheDay);
    scope.registerSingleton<ImagesNanoService>(client.images);
    scope.registerSingleton<VideosNanoService>(client.videos);
    scope.registerSingleton<FontsNanoService>(client.fonts);
    scope.registerSingleton<LanguagesNanoService>(client.languages);
    scope.registerSingleton<LicensesNanoService>(client.licenses);
    scope.registerSingleton<OrganizationsNanoService>(client.organizations);
  }

  void _bindHandlers() {
    final ctx = MfeHandlerContext(client: client, bus: bus);
    _subscriptions.addAll(<YouVersionIntentSubscription>[
      ...registerAuthHandlers(ctx),
      ...registerScriptureHandlers(ctx),
      ...registerUserHandlers(ctx),
      ...registerDiscoveryHandlers(ctx),
    ]);
  }

  /// Unsubscribes all handlers, disposes [scope], and closes owned [bus] and
  /// [client] resources.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    await scope.dispose();
    if (_ownsBus) {
      await bus.dispose();
    }
  }
}
