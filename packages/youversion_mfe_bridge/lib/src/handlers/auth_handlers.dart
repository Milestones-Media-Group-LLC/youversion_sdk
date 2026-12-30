import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

import 'handler_support.dart';

/// Binds Sign-In OAuth/OIDC contract intents to [AuthNanoService].
List<YouVersionIntentSubscription> registerAuthHandlers(MfeHandlerContext ctx) {
  final auth = ctx.client.auth;
  return <YouVersionIntentSubscription>[
    ctx.bind<ExchangeAuthCodeIntent, YouVersionJsonResult>(
      auth,
      'exchangeAuthorizationCode',
      (i) => _exchangeCode(ctx, i),
    ),
    ctx.bind<RefreshAuthTokenIntent, YouVersionJsonResult>(
      auth,
      'refreshToken',
      (i) => _refreshToken(ctx, i),
    ),
    ctx.bind<GetOidcConfigurationIntent, YouVersionJsonResult>(
      auth,
      'getOidcConfiguration',
      (_) async =>
          YouVersionJsonResult((await auth.getOidcConfiguration()).toJson()),
    ),
    ctx.bind<GetJwksIntent, YouVersionJsonResult>(
      auth,
      'getJwks',
      (i) => _getJwks(auth, i),
    ),
  ];
}

Future<YouVersionJsonResult> _exchangeCode(
  MfeHandlerContext ctx,
  ExchangeAuthCodeIntent i,
) async {
  final redirectUri = _parseUri(i.redirectUri, 'redirectUri');
  final tokens = await ctx.client.auth.exchangeAuthorizationCode(
    code: i.code,
    redirectUri: redirectUri,
    codeVerifier: i.codeVerifier,
    clientId: i.clientId,
  );
  ctx.bus.fireEvent(
    const YouVersionResourceMutatedEvent(
      resourceType: 'auth_token',
      operation: 'exchange',
    ),
  );
  return YouVersionJsonResult(tokens.toJson());
}

Future<YouVersionJsonResult> _refreshToken(
  MfeHandlerContext ctx,
  RefreshAuthTokenIntent i,
) async {
  final parsedScopes = _parseScopes(i.scopes);
  final tokens = await ctx.client.auth.refreshToken(
    refreshToken: i.refreshToken,
    clientId: i.clientId,
    scopes: parsedScopes,
  );
  ctx.bus.fireEvent(
    const YouVersionResourceMutatedEvent(
      resourceType: 'auth_token',
      operation: 'refresh',
    ),
  );
  return YouVersionJsonResult(tokens.toJson());
}

Future<YouVersionJsonResult> _getJwks(
  AuthNanoService auth,
  GetJwksIntent i,
) async {
  final jwksUri = i.jwksUri == null ? null : _parseUri(i.jwksUri!, 'jwksUri');
  return YouVersionJsonResult((await auth.getJwks(jwksUri: jwksUri)).toJson());
}

Uri _parseUri(String raw, String field) {
  final parsed = Uri.tryParse(raw.trim());
  if (parsed == null || !parsed.hasScheme || parsed.scheme.isEmpty) {
    throw YouVersionValidationException(
      statusCode: 400,
      code: 'invalid_request',
      message: '$field must be an absolute URI.',
    );
  }
  return parsed;
}

Set<YouVersionOAuthScope>? _parseScopes(List<String>? rawScopes) {
  if (rawScopes == null) return null;
  final out = <YouVersionOAuthScope>{};
  for (final raw in rawScopes) {
    final parsed = YouVersionOAuthScope.tryFromWire(raw);
    if (parsed == null) {
      throw YouVersionValidationException(
        statusCode: 400,
        code: 'invalid_scope',
        message: 'Unsupported YouVersion OAuth scope "$raw".',
      );
    }
    out.add(parsed);
  }
  return out;
}
