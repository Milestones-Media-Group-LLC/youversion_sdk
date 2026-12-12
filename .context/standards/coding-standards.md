# Coding Standards — `youversion_platform_sdk`

- **Dart SDK:** `^3.9.0` with workspace resolution (`resolution: workspace`) managed by Melos 8 (`^8.0.0`).
- **Strict Analyzer (`--fatal-infos`):** [`analysis_options.yaml`](../../analysis_options.yaml) enables `strict-casts: true`, `strict-inference: true`, `strict-raw-types: true`, `prefer_const_constructors`, `prefer_const_declarations`, `prefer_const_literals_to_create_immutables`, `prefer_final_locals`, `prefer_final_fields`, `always_declare_return_types`, and `avoid_print`.
- **Immutable Wire Models:** All domain DTOs are `@immutable final class` types with strict defensive `fromJson` factories, `toJson` serializers, and structural `==`/`hashCode` implementations.
- **No Raw HTTP/JSON Maps in Feature Consumers:** Feature consumers either import a focused `L1` nano-service entrypoint (`package:youversion_platform_sdk/bibles.dart`), `L2` `YouVersionClient`, or dispatch sealed `YouVersionIntent`s over `YouVersionIntentBus` (`package:youversion_contract/youversion_contract.dart`).
- **Testing Discipline:** All HTTP tests inject `package:http/testing.dart` `MockClient` and verify URLs, array query parameters, headers (`x-yvp-app-key`, `x-yvp-app-id`, `Authorization`, `Accept-Language`), `204 No Content` empty responses, `303` non-redirected callbacks, and `YouVersionApiException` handling.
- **Scratch Discipline:** Never leave temporary files outside `.scratch/`.
