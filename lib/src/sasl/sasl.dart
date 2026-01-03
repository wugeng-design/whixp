import 'dart:math' as math;

import 'package:whixp/src/exception.dart';
import 'package:whixp/src/log/log.dart';
import 'package:whixp/src/plugins/mechanisms/feature.dart';
import 'package:whixp/src/sasl/scram.dart';
import 'package:whixp/src/utils/src/stringprep.dart';
import 'package:whixp/src/utils/utils.dart';
import 'package:whixp/src/whixp.dart';

part 'mechanism.dart';

class SASL {
  SASL(this._base) {
    _scram = Scram(_base);
    _registerMechanisms();
  }

  final WhixpBase _base;
  late final Scram _scram;

  final _mechanisms = <String, Mechanism>{};

  /// Register a single [SASL] `mechanism`, to be supported by this client.
  void _registerMechanism(Mechanism mechanism) =>
      _mechanisms[mechanism.name] = mechanism;

  /// Register the SASL `mechanisms` which will be supported by this instance of
  /// [Whixp] (i.e. which this XMPP client will support).
  void _registerMechanisms() {
    /// The list of all available authentication mechanisms.
    late final mechanismList = <Mechanism>[
      _SASLExternal(_base),
      _SASLAnonymous(_base),
      _SASLPlain(_base),
      _SASLXOAuth2(_base),
      _SASLOAuthBearer(_base),
      _SASLSHA1(_base, scram: _scram),
      _SASLSHA256(_base, scram: _scram),
      _SASLSHA384(_base, scram: _scram),
      _SASLSHA512(_base, scram: _scram),
    ];
    mechanismList.map((mechanism) => _registerMechanism(mechanism)).toList();
  }

  /// Sorts a list of objects with prototype SASLMechanism according to their
  /// properties.
  List<Mechanism?> _sortMechanismsByPriority(List<Mechanism> mechanisms) {
    /// Iterate over all the available mechanisms.
    for (int i = 0; i < mechanisms.length - 1; i++) {
      int higher = i;
      for (int j = i + 1; j < mechanisms.length; ++j) {
        if (mechanisms[j].priority! > mechanisms[higher].priority!) {
          higher = j;
        }
      }
      if (higher != i) {
        final swap = mechanisms[i];
        mechanisms[i] = mechanisms[higher];
        mechanisms[higher] = swap;
      }
    }
    return mechanisms;
  }

  Mechanism choose(
    Iterable<String> mechanisms,
    SASLCallback saslCallback,
    SecurityCallback securityCallback, [
    String? minimumMechanism,
  ]) {
    Set<String> availableMechanisms = _mechanisms.keys.toSet();
    availableMechanisms = Set<String>.from(availableMechanisms)
        .intersection(Set<String>.from(mechanisms));

    final filteredList = _sortMechanismsByPriority(
      _mechanisms.entries
          .where((entry) => availableMechanisms.contains(entry.key))
          .map((entry) => entry.value)
          .toList(),
    );

    final bestMech = filteredList.isEmpty ? null : filteredList.first;

    if (bestMech == null) {
      throw SASLException.noAppropriateMechanism();
    }

    try {
      final credentials = saslCallback(
        bestMech._requiredCredentials,
        bestMech._optionalCredentials,
      );

      final creds = <String>{'username', 'password', 'authzid'};
      for (final required in bestMech._requiredCredentials) {
        if (!credentials.containsKey(required)) {
          throw SASLException.missingCredentials(required, mech: bestMech);
        }
      }

      for (final optional in bestMech._optionalCredentials) {
        if (!credentials.containsKey(optional)) {
          credentials[optional] = '';
        }
      }

      for (final credential in credentials.entries) {
        if (creds.contains(credential.key) &&
            (credential.value?.isNotEmpty ?? false)) {
          credentials[credential.key] =
              StringPreparationProfiles().saslPrep(credential.value!);
        } else {
          credentials[credential.key] = credential.value;
        }
      }

      final securityOptions = securityCallback(bestMech._securityOptions);

      return bestMech.._setup(credentials, securityOptions.keys.toSet());
    } on Exception {
      rethrow;
    }
  }
}

class _SASLAnonymous extends Mechanism {
  _SASLAnonymous(super.client) : super(name: 'ANONYMOUS', priority: 10);

  @override
  String process([String? challenge]) => 'Anonymous';

  @override
  String challenge(String challenge) {
    throw SASLException.unimplementedChallenge(name);
  }
}

class _SASLPlain extends Mechanism {
  _SASLPlain(super.client)
      : super(
          name: 'PLAIN',
          priority: 50,
          requiredCredentials: {'username', 'password'},
          optionalCredentials: {'authzid'},
          securityOptions: <String>{
            'encrypted',
            'encryptedPlain',
            'unencryptedPlain',
          },
        );

  @override
  void _setup(
    Map<String, String?> credentials, [
    Set<String>? securityOptions,
  ]) {
    super._setup(credentials, securityOptions);
    if (!_securityOptions.contains('encrypted')) {
      if (!_securityOptions.contains('unencryptedPlain')) {
        throw SASLException.cancelled('PLAIN without encryption');
      }
    } else {
      if (!_securityOptions.contains('encryptedPlain')) {
        throw SASLException.cancelled('PLAIN with encryption');
      }
    }
  }

  @override
  String process([String? challenge]) {
    final authzid = _base.credentials['authzid']!;
    final username = _base.credentials['username'];
    final password = _base.credentials['password'];

    // DEBUG: 打印认证信息（用于排查认证失败问题）
    Log.instance.warning(
      'SASL PLAIN Auth - username: $username, '
      'password: ${password?.substring(0, math.min(20, password?.length ?? 0))}... '
      '(len: ${password?.length}), '
      'authzid: $authzid, '
      'domain: ${_base.requestedJID?.domain}',
    );

    String auth =
        (authzid != '$username@${_base.requestedJID?.domain}') ? authzid : '';
    auth = '$auth\u0000';
    auth = '$auth$username';
    auth = '$auth\u0000';
    auth = '$auth$password';

    final result = const WhixpUtils().utf16to8(auth);
    Log.instance.warning('SASL PLAIN Auth - encoded length: ${result.length}');
    return result;
  }

  @override
  String challenge(String challenge) {
    throw SASLException.unimplementedChallenge(name);
  }
}

class _SASLSHA1 extends Mechanism {
  _SASLSHA1(super.client, {required this.scram})
      : super(
          name: 'SCRAM-SHA-1',
          priority: 80,
          requiredCredentials: {'username', 'password'},
          optionalCredentials: {'authzid'},
          securityOptions: {'encrypted', 'unencryptedScram'},
        );

  final Scram scram;

  @override
  String process() => scram.clientChallenge();

  @override
  String challenge(String challenge) =>
      scram.scramResponse(challenge, 'SHA-1', 160);
}

class _SASLSHA256 extends Mechanism {
  _SASLSHA256(super.client, {required this.scram})
      : super(
          name: 'SCRAM-SHA-256',
          priority: 70,
          requiredCredentials: {'username', 'password'},
          optionalCredentials: {'authzid'},
          securityOptions: {'encrypted', 'unencryptedScram'},
        );

  final Scram scram;

  @override
  String process() => scram.clientChallenge();

  @override
  String challenge(String challenge) =>
      scram.scramResponse(challenge, 'SHA-256', 256);
}

class _SASLSHA384 extends Mechanism {
  _SASLSHA384(super.client, {required this.scram})
      : super(
          name: 'SCRAM-SHA-384',
          priority: 71,
          requiredCredentials: {'username', 'password'},
          optionalCredentials: {'authzid'},
          securityOptions: {'encrypted', 'unencryptedScram'},
        );

  final Scram scram;

  @override
  String process() => scram.clientChallenge();

  @override
  String challenge(String challenge) =>
      scram.scramResponse(challenge, 'SHA-384', 384);
}

class _SASLSHA512 extends Mechanism {
  _SASLSHA512(super.client, {required this.scram})
      : super(
          name: 'SCRAM-SHA-512',
          priority: 72,
          requiredCredentials: {'username', 'password'},
          optionalCredentials: {'authzid'},
          securityOptions: {'encrypted', 'unencryptedScram'},
        );

  final Scram scram;

  @override
  String process() => scram.clientChallenge();

  @override
  String challenge(String challenge) =>
      scram.scramResponse(challenge, 'SHA-512', 512);
}

/// SASL EXTERNAL mechanism for client certificate authentication.
///
/// Used when the server authenticates the client based on external means,
/// typically a TLS client certificate.
class _SASLExternal extends Mechanism {
  _SASLExternal(super.client)
      : super(
          name: 'EXTERNAL',
          priority: 10,
          optionalCredentials: {'authzid'},
          securityOptions: {'encrypted'},
        );

  @override
  String process([String? challenge]) {
    // Return authzid if provided, otherwise empty string
    final authzid = _base.credentials['authzid'];
    return authzid ?? '';
  }

  @override
  String challenge(String challenge) {
    // EXTERNAL typically doesn't have a challenge-response flow
    throw SASLException.unimplementedChallenge(name);
  }
}

/// SASL OAUTHBEARER mechanism (RFC 7628).
///
/// Used for OAuth 2.0 Bearer Token authentication.
/// The token should be provided in credentials as 'oauth_token'.
class _SASLOAuthBearer extends Mechanism {
  _SASLOAuthBearer(super.client)
      : super(
          name: 'OAUTHBEARER',
          priority: 40,
          requiredCredentials: {'oauth_token'},
          optionalCredentials: {'authzid'},
          securityOptions: {'encrypted'},
        );

  @override
  String process([String? challenge]) {
    final token = _base.credentials['oauth_token'];
    final authzid = _base.credentials['authzid'];

    if (token == null || token.isEmpty) {
      throw SASLException.missingCredentials('oauth_token');
    }

    // RFC 7628 format: n,[a]authzid,^Aauth=Bearer <token>^A^A
    // Where ^A is \x01 (ASCII SOH)
    final StringBuffer buffer = StringBuffer();
    buffer.write('n,');
    if (authzid != null && authzid.isNotEmpty) {
      buffer.write('a=$authzid');
    }
    buffer.write(',\x01auth=Bearer $token\x01\x01');

    return buffer.toString();
  }

  @override
  String challenge(String challenge) {
    // Handle error response from server
    // The challenge contains JSON with error information
    Log.instance.warning('OAUTHBEARER challenge received: $challenge');
    // Return empty response to indicate we cannot continue
    return '\x01';
  }
}

/// SASL X-OAUTH2 mechanism (Google-style OAuth2).
///
/// A non-standard OAuth2 mechanism used by some services (e.g., Google Talk).
/// The token should be provided in credentials as 'oauth_token'.
class _SASLXOAuth2 extends Mechanism {
  _SASLXOAuth2(super.client)
      : super(
          name: 'X-OAUTH2',
          priority: 30,
          requiredCredentials: {'username', 'oauth_token'},
          securityOptions: {'encrypted'},
        );

  @override
  String process([String? challenge]) {
    final username = _base.credentials['username'];
    final token = _base.credentials['oauth_token'];

    if (username == null || username.isEmpty) {
      throw SASLException.missingCredentials('username');
    }
    if (token == null || token.isEmpty) {
      throw SASLException.missingCredentials('oauth_token');
    }

    // X-OAUTH2 format: \0username\0token
    return '\x00$username\x00$token';
  }

  @override
  String challenge(String challenge) {
    throw SASLException.unimplementedChallenge(name);
  }
}
