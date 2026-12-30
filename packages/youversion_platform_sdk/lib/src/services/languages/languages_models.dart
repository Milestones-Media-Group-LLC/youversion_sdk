import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// Writing direction for a [Language].
enum TextDirection {
  ltr('ltr'),
  rtl('rtl');

  const TextDirection(this.wireValue);

  /// Wire string value (`ltr` or `rtl`).
  final String wireValue;

  /// Parses [raw] into a [TextDirection], or `null` if unknown.
  static TextDirection? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in values) {
      if (value.wireValue == raw) return value;
    }
    return null;
  }
}

/// Language metadata (`Language`).
///
/// Fields outside `id` and `language` remain optional to support sparse
/// projections via `fields[]`.
@immutable
final class Language {
  /// Creates an immutable [Language].
  const Language({
    this.id,
    this.language,
    this.script,
    this.scriptName,
    this.aliases,
    this.displayNames,
    this.localizedName,
    this.scripts,
    this.variants,
    this.countries,
    this.textDirection,
    this.writingPopulation,
    this.speakingPopulation,
    this.defaultBibleId,
  });

  /// Parses a [Language] from JSON.
  factory Language.fromJson(Map<String, Object?> json) => Language(
    id: readNullableString(json, 'id'),
    language: readNullableString(json, 'language'),
    script: readNullableString(json, 'script'),
    scriptName: readNullableString(json, 'script_name'),
    aliases: readNullableStringList(json, 'aliases'),
    displayNames: readNullableStringMap(json, 'display_names'),
    localizedName: readNullableString(json, 'localized_name'),
    scripts: readNullableStringList(json, 'scripts'),
    variants: readNullableStringList(json, 'variants'),
    countries: readNullableStringList(json, 'countries'),
    textDirection: TextDirection.tryParse(
      readNullableString(json, 'text_direction'),
    ),
    writingPopulation: readNullableInt(json, 'writing_population'),
    speakingPopulation: readNullableInt(json, 'speaking_population'),
    defaultBibleId: readNullableInt(json, 'default_bible_id'),
  );

  final String? id;
  final String? language;
  final String? script;
  final String? scriptName;
  final List<String>? aliases;
  final Map<String, String>? displayNames;
  final String? localizedName;
  final List<String>? scripts;
  final List<String>? variants;
  final List<String>? countries;
  final TextDirection? textDirection;
  final int? writingPopulation;
  final int? speakingPopulation;
  final int? defaultBibleId;

  /// Serializes non-null fields to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    if (id != null) 'id': id,
    if (language != null) 'language': language,
    if (script != null) 'script': script,
    if (scriptName != null) 'script_name': scriptName,
    if (aliases != null) 'aliases': aliases,
    if (displayNames != null) 'display_names': displayNames,
    if (localizedName != null) 'localized_name': localizedName,
    if (scripts != null) 'scripts': scripts,
    if (variants != null) 'variants': variants,
    if (countries != null) 'countries': countries,
    if (textDirection != null) 'text_direction': textDirection!.wireValue,
    if (writingPopulation != null) 'writing_population': writingPopulation,
    if (speakingPopulation != null) 'speaking_population': speakingPopulation,
    if (defaultBibleId != null) 'default_bible_id': defaultBibleId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Language &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          language == other.language &&
          script == other.script &&
          scriptName == other.scriptName &&
          listEquals(aliases, other.aliases) &&
          mapEquals(displayNames, other.displayNames) &&
          localizedName == other.localizedName &&
          listEquals(scripts, other.scripts) &&
          listEquals(variants, other.variants) &&
          listEquals(countries, other.countries) &&
          textDirection == other.textDirection &&
          writingPopulation == other.writingPopulation &&
          speakingPopulation == other.speakingPopulation &&
          defaultBibleId == other.defaultBibleId;

  @override
  int get hashCode => Object.hash(
    id,
    language,
    script,
    scriptName,
    hashList(aliases),
    hashMap(displayNames),
    localizedName,
    hashList(scripts),
    hashList(variants),
    hashList(countries),
    textDirection,
    writingPopulation,
    speakingPopulation,
    defaultBibleId,
  );
}
