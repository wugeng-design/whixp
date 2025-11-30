/// Stateless Inline Media Sharing (XEP-0385)
///
/// This extension provides rich media sharing with metadata like thumbnails,
/// dimensions, duration, etc.
///
/// ### Example usage:
/// ```dart
/// final message = Message()
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..makeSims(SimsMedia(
///     url: 'https://example.com/image.jpg',
///     mimeType: 'image/jpeg',
///     fileName: 'photo.jpg',
///     fileSize: 12345,
///     thumbnailUrl: 'https://example.com/thumb.jpg',
///     width: 800,
///     height: 600,
///   ));
/// ```
///
/// See https://xmpp.org/extensions/xep-0385.html
library;

import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/stanza.dart' show MessageStanza;
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// SIMS namespace constants.
class SimsNamespaces {
  SimsNamespaces._();

  /// XEP-0385: Stateless Inline Media Sharing
  static const String sims = 'urn:xmpp:sims:1';

  /// XEP-0372: References
  static const String reference = 'urn:xmpp:reference:0';

  /// XEP-0234: Jingle File Transfer (for file metadata)
  static const String jingleFileTransfer = 'urn:xmpp:jingle:apps:file-transfer:5';

  /// XEP-0264: Thumbnails
  static const String thumbs = 'urn:xmpp:thumbs:1';
}

/// Extension on [Message] for XEP-0385 SIMS.
extension Sims on Message {
  /// Adds SIMS (media sharing) data to this message.
  ///
  /// [media] The media information to share.
  Message makeSims(SimsMedia media) {
    addPayload(_SimsStanza(media));
    return this;
  }

  /// Creates a complete media message with both OOB and SIMS.
  ///
  /// This is the recommended way to share media for maximum compatibility.
  static Message createMediaMessage({
    required SimsMedia media,
    required String to,
    String? fallbackBody,
    String type = 'chat',
  }) {
    final message = Message(body: fallbackBody ?? media.url)
      ..to = JabberID(to)
      ..type = type;
    message.addPayload(_SimsStanza(media));
    return message;
  }
}

/// Media information for SIMS.
class SimsMedia {
  const SimsMedia({
    required this.url,
    this.mimeType,
    this.fileName,
    this.fileSize,
    this.thumbnailUrl,
    this.width,
    this.height,
    this.duration,
  });

  /// The URL of the media content.
  final String url;

  /// MIME type (e.g., 'image/jpeg', 'video/mp4').
  final String? mimeType;

  /// Original filename.
  final String? fileName;

  /// File size in bytes.
  final int? fileSize;

  /// Thumbnail URL.
  final String? thumbnailUrl;

  /// Width in pixels (for images/videos).
  final int? width;

  /// Height in pixels (for images/videos).
  final int? height;

  /// Duration in milliseconds (for audio/video).
  final int? duration;

  @override
  String toString() =>
      'SimsMedia(url: $url, mimeType: $mimeType, fileName: $fileName)';
}

/// Utility class for parsing SIMS elements from XML.
class SimsParser {
  const SimsParser();

  /// Extracts SIMS data from a message element.
  ///
  /// Returns null if no SIMS element is present.
  static SimsMedia? extractSims(xml.XmlElement element) {
    for (final child in element.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'reference' &&
          child.getAttribute('xmlns') == SimsNamespaces.reference) {
        final mediaSharing = child.children.whereType<xml.XmlElement>().firstWhere(
          (e) =>
              e.localName == 'media-sharing' &&
              e.getAttribute('xmlns') == SimsNamespaces.sims,
          orElse: () => xml.XmlElement(xml.XmlName('')),
        );

        if (mediaSharing.localName.isEmpty) continue;

        String? url;
        String? mimeType;
        String? fileName;
        int? fileSize;
        String? thumbnailUrl;
        int? width;
        int? height;
        int? duration;

        // Parse file element
        for (final fileEl in mediaSharing.children.whereType<xml.XmlElement>()) {
          if (fileEl.localName == 'file') {
            for (final prop in fileEl.children.whereType<xml.XmlElement>()) {
              switch (prop.localName) {
                case 'media-type':
                  mimeType = prop.innerText;
                case 'size':
                  fileSize = int.tryParse(prop.innerText);
                case 'name':
                  fileName = prop.innerText;
                case 'width':
                  width = int.tryParse(prop.innerText);
                case 'height':
                  height = int.tryParse(prop.innerText);
                case 'length':
                  duration = int.tryParse(prop.innerText);
                case 'thumbnail':
                  thumbnailUrl = prop.getAttribute('uri');
                  width ??= int.tryParse(prop.getAttribute('width') ?? '');
                  height ??= int.tryParse(prop.getAttribute('height') ?? '');
              }
            }
          } else if (fileEl.localName == 'sources') {
            for (final ref in fileEl.children.whereType<xml.XmlElement>()) {
              if (ref.localName == 'reference') {
                url = ref.getAttribute('uri');
              }
            }
          }
        }

        if (url != null) {
          return SimsMedia(
            url: url,
            mimeType: mimeType,
            fileName: fileName,
            fileSize: fileSize,
            thumbnailUrl: thumbnailUrl,
            width: width,
            height: height,
            duration: duration,
          );
        }
      }
    }
    return null;
  }

  /// Checks if a message contains SIMS data.
  static bool hasSims(xml.XmlElement element) {
    return extractSims(element) != null;
  }
}
