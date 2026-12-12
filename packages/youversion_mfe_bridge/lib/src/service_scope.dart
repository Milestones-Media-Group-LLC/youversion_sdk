import 'dart:async';

/// Disposer callback invoked in LIFO order when a [YouVersionServiceScope] is
/// disposed.
typedef YouVersionScopeDisposer = FutureOr<void> Function();

/// Pure-Dart hierarchical dependency injection scope for headless MFE hosts
/// and nano-services.
final class YouVersionServiceScope {
  /// Creates a root or child [YouVersionServiceScope].
  YouVersionServiceScope({YouVersionServiceScope? parent}) : _parent = parent;

  final YouVersionServiceScope? _parent;
  final Map<Type, Object> _singletons = <Type, Object>{};
  final Map<Type, Object Function()> _lazyFactories =
      <Type, Object Function()>{};
  final List<YouVersionScopeDisposer> _disposers = <YouVersionScopeDisposer>[];
  final List<YouVersionServiceScope> _children = <YouVersionServiceScope>[];
  bool _disposed = false;

  /// Whether [dispose] has been called on this scope.
  bool get isDisposed => _disposed;

  /// Registers an eagerly created singleton [instance] of type [T].
  void registerSingleton<T extends Object>(
    T instance, {
    YouVersionScopeDisposer? dispose,
  }) {
    _ensureActive();
    _singletons[T] = instance;
    if (dispose != null) {
      _disposers.add(dispose);
    }
  }

  /// Registers a lazily instantiated singleton factory for type [T].
  void registerLazySingleton<T extends Object>(
    T Function() factory, {
    YouVersionScopeDisposer? dispose,
  }) {
    _ensureActive();
    _lazyFactories[T] = factory;
    if (dispose != null) {
      _disposers.add(dispose);
    }
  }

  /// Resolves an instance of [T] from this scope or any ancestor scope, or
  /// `null` when absent.
  T? maybeGet<T extends Object>() {
    _ensureActive();
    final direct = _singletons[T];
    if (direct is T) return direct;

    final factory = _lazyFactories.remove(T);
    if (factory != null) {
      final created = factory() as T;
      _singletons[T] = created;
      return created;
    }

    return _parent?.maybeGet<T>();
  }

  /// Resolves an instance of [T], throwing [StateError] when absent.
  T get<T extends Object>() {
    final value = maybeGet<T>();
    if (value == null) {
      throw StateError('No instance registered for $T in scope.');
    }
    return value;
  }

  /// Creates an isolated child scope that inherits lookups from this scope.
  YouVersionServiceScope createChildScope() {
    _ensureActive();
    final child = YouVersionServiceScope(parent: this);
    _children.add(child);
    return child;
  }

  /// Disposes child scopes and registered disposers in reverse registration
  /// order (LIFO).
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;

    for (final child in _children.reversed.toList()) {
      await child.dispose();
    }
    _children.clear();

    for (final disposer in _disposers.reversed.toList()) {
      await disposer();
    }
    _disposers.clear();
    _lazyFactories.clear();
    _singletons.clear();
  }

  void _ensureActive() {
    if (_disposed) {
      throw StateError('YouVersionServiceScope has already been disposed.');
    }
  }
}
