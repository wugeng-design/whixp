/// vCard-Based Avatars (XEP-0153)
///
/// This extension provides a way to broadcast avatar updates via presence.
///
/// ### Example usage:
/// ```dart
/// // Parse vCard update from presence
/// final vcardUpdate = presence.get<VCardUpdateStanza>();
/// if (vcardUpdate != null) {
///   print('Photo hash: ${vcardUpdate.photoHash}');
/// }
///
/// // Add vCard update to presence
/// final presence = Presence()
///   ..addPayload(VCardUpdateStanza(photoHash: 'abc123...'));
/// ```
///
/// See https://xmpp.org/extensions/xep-0153.html
library;

import 'package:whixp/src/_static.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

final String _namespace = WhixpUtils.getNamespace('VCARD_UPDATE');

/// Represents a vCard-Based Avatar update stanza (XEP-0153).
///
/// Added to presence stanzas to advertise avatar changes.
/// The photo hash is the SHA-1 hash of the avatar image data.
class VCardUpdateStanza extends PresenceStanza {
  static const String _name = 'x';

  /// Constructs a vCard update stanza.
  ///
  /// [photoHash] The SHA-1 hash of the avatar image data.
  /// If null, indicates no avatar is set.
  /// If empty string, indicates the client is not yet ready to advertise.
  VCardUpdateStanza({this.photoHash});

  /// The SHA-1 hash of the avatar image data.
  ///
  /// - null: No avatar is set
  /// - empty string: Client not ready to advertise
  /// - hash value: SHA-1 hash of the avatar image
  final String? photoHash;

  /// Constructs from XML element.
  factory VCardUpdateStanza.fromXML(xml.XmlElement node) {
    String? photoHash;

    // Find the <photo> child element
    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'photo') {
        photoHash = child.innerText;
        break;
      }
    }

    return VCardUpdateStanza(photoHash: photoHash);
  }

  @override
  xml.XmlElement toXML() {
    final builder = WhixpUtils.makeGenerator();
    builder.element(
      _name,
      attributes: {'xmlns': _namespace},
      nest: () {
        if (photoHash != null) {
          builder.element('photo', nest: () => builder.text(photoHash!));
        }
      },
    );
    return builder.buildDocument().rootElement;
  }

  /// Whether the user has an avatar set.
  bool get hasAvatar => photoHash != null && photoHash!.isNotEmpty;

  @override
  String get name => _name;

  @override
  String get tag => vcardUpdateTag;

  @override
  String toString() => 'VCardUpdateStanza(photoHash: $photoHash)';
}
