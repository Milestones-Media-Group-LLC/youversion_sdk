import 'package:meta/meta.dart';

/// A single page of items returned by paginated YouVersion collection APIs.
@immutable
final class YouVersionPage<T> {
  /// Creates a [YouVersionPage] with an unmodifiable copy of [data].
  YouVersionPage({required List<T> data, this.nextPageToken, this.totalSize})
    : data = List<T>.unmodifiable(data);

  /// An empty page representing HTTP 204 No Content or zero matches.
  const YouVersionPage.empty()
    : data = const <Never>[],
      nextPageToken = null,
      totalSize = 0;

  /// Items contained in this page.
  final List<T> data;

  /// Opaque token to request the subsequent page, or `null` when exhausted.
  final String? nextPageToken;

  /// Optional total matching item count reported by the API.
  final int? totalSize;

  /// Whether a non-empty [nextPageToken] is available.
  bool get hasNextPage =>
      nextPageToken != null && nextPageToken!.trim().isNotEmpty;

  /// Whether [data] contains no items.
  bool get isEmpty => data.isEmpty;

  /// Whether [data] contains at least one item.
  bool get isNotEmpty => data.isNotEmpty;

  /// Number of items in this page.
  int get length => data.length;
}

/// Page size parameter for endpoints accepting either `1..99` or `"*"`.
sealed class YouVersionPageSize {
  const YouVersionPageSize();

  /// Requests a bounded page of [count] items (`1 <= count <= 99`).
  factory YouVersionPageSize.count(int count) = PageSizeCount;

  /// Requests all items via the wildcard `"*"` wire value (requires `fields[]`).
  const factory YouVersionPageSize.all() = PageSizeAll;

  /// Wire query parameter string transmitted as `page_size`.
  String get wireValue;
}

/// Concrete bounded `page_size` (`1..99`).
@immutable
final class PageSizeCount extends YouVersionPageSize {
  /// Creates a bounded page size in `1..99`.
  PageSizeCount(this.count) {
    if (count < 1 || count > 99) {
      throw RangeError.range(count, 1, 99, 'count');
    }
  }

  /// Requested page item limit.
  final int count;

  @override
  String get wireValue => count.toString();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PageSizeCount &&
          runtimeType == other.runtimeType &&
          count == other.count;

  @override
  int get hashCode => count.hashCode;

  @override
  String toString() => 'YouVersionPageSize.count($count)';
}

/// Wildcard `"*"` `page_size` requesting all available entries.
@immutable
final class PageSizeAll extends YouVersionPageSize {
  /// Creates a wildcard page size.
  const PageSizeAll();

  @override
  String get wireValue => '*';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PageSizeAll && runtimeType == other.runtimeType;

  @override
  int get hashCode => wireValue.hashCode;

  @override
  String toString() => 'YouVersionPageSize.all()';
}

/// Pagination traversal helpers with duplicate-token loop protection.
abstract final class YouVersionPaginator {
  /// Lazily yields pages starting from [initialPageToken] until exhausted or
  /// [maxPages] pages have been emitted.
  static Stream<YouVersionPage<T>> pages<T>(
    Future<YouVersionPage<T>> Function(String? pageToken) fetchPage, {
    String? initialPageToken,
    int? maxPages,
  }) async* {
    if (maxPages != null && maxPages < 1) {
      throw RangeError.value(maxPages, 'maxPages', 'Must be >= 1');
    }

    var currentToken = initialPageToken;
    var fetchedPages = 0;
    final seenTokens = <String>{};

    while (true) {
      if (maxPages != null && fetchedPages >= maxPages) {
        return;
      }
      final page = await fetchPage(currentToken);
      fetchedPages++;
      yield page;

      final next = page.nextPageToken?.trim();
      if (next == null || next.isEmpty) {
        return;
      }
      if (!seenTokens.add(next)) {
        return;
      }
      currentToken = next;
    }
  }

  /// Lazily yields individual items across all pages.
  static Stream<T> items<T>(
    Future<YouVersionPage<T>> Function(String? pageToken) fetchPage, {
    String? initialPageToken,
    int? maxPages,
  }) async* {
    await for (final page in pages<T>(
      fetchPage,
      initialPageToken: initialPageToken,
      maxPages: maxPages,
    )) {
      for (final item in page.data) {
        yield item;
      }
    }
  }

  /// Collects items across pages into an unmodifiable list, bounded by
  /// [maxPages] (defaults to `100` to prevent runaway pagination).
  static Future<List<T>> collectAll<T>(
    Future<YouVersionPage<T>> Function(String? pageToken) fetchPage, {
    String? initialPageToken,
    int maxPages = 100,
  }) async {
    final result = <T>[];
    await for (final item in items<T>(
      fetchPage,
      initialPageToken: initialPageToken,
      maxPages: maxPages,
    )) {
      result.add(item);
    }
    return List<T>.unmodifiable(result);
  }
}
