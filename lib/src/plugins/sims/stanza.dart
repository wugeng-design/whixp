part of 'sims.dart';

/// SIMS stanza for media sharing (XEP-0385).
///
/// Contains rich media metadata like filename, size, thumbnail, dimensions.
class SimsStanza extends MessageStanza {
  const SimsStanza(this.media);

  /// The media information.
  final SimsMedia media;

  /// Parses a SIMS stanza from an XML element.
  factory SimsStanza.fromXML(xml.XmlElement node) {
    String? url;
    String? mimeType;
    String? fileName;
    int? fileSize;
    String? thumbnailUrl;
    int? width;
    int? height;
    int? duration;

    // Look for media-sharing element
    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'media-sharing' &&
          child.getAttribute('xmlns') == SimsNamespaces.sims) {
        // Parse file element
        for (final fileEl in child.children.whereType<xml.XmlElement>()) {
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
      }
    }

    return SimsStanza(SimsMedia(
      url: url ?? '',
      mimeType: mimeType,
      fileName: fileName,
      fileSize: fileSize,
      thumbnailUrl: thumbnailUrl,
      width: width,
      height: height,
      duration: duration,
    ));
  }

  @override
  xml.XmlElement toXML() {
    final builder = WhixpUtils.makeGenerator();

    builder.element(
      'reference',
      attributes: {
        'xmlns': SimsNamespaces.reference,
        'type': 'data',
      },
      nest: () {
        builder.element(
          'media-sharing',
          attributes: {'xmlns': SimsNamespaces.sims},
          nest: () {
            // File element (XEP-0234)
            builder.element(
              'file',
              attributes: {'xmlns': SimsNamespaces.jingleFileTransfer},
              nest: () {
                // media-type (MIME type)
                if (media.mimeType != null) {
                  builder.element('media-type', nest: () => builder.text(media.mimeType!));
                }

                // size (file size)
                if (media.fileSize != null) {
                  builder.element('size', nest: () => builder.text(media.fileSize.toString()));
                }

                // name (filename)
                if (media.fileName != null) {
                  builder.element('name', nest: () => builder.text(media.fileName!));
                }

                // thumbnail
                if (media.thumbnailUrl != null) {
                  final thumbAttrs = <String, String>{
                    'xmlns': SimsNamespaces.thumbs,
                    'uri': media.thumbnailUrl!,
                  };
                  if (media.width != null) {
                    thumbAttrs['width'] = media.width.toString();
                  }
                  if (media.height != null) {
                    thumbAttrs['height'] = media.height.toString();
                  }
                  builder.element('thumbnail', attributes: thumbAttrs);
                } else {
                  // If no thumbnail but has dimensions
                  if (media.width != null) {
                    builder.element('width', nest: () => builder.text(media.width.toString()));
                  }
                  if (media.height != null) {
                    builder.element('height', nest: () => builder.text(media.height.toString()));
                  }
                }

                // duration (for audio/video)
                if (media.duration != null) {
                  builder.element('length', nest: () => builder.text(media.duration.toString()));
                }
              },
            );

            // sources (source URL)
            builder.element('sources', nest: () {
              builder.element(
                'reference',
                attributes: {
                  'xmlns': SimsNamespaces.reference,
                  'uri': media.url,
                },
              );
            });
          },
        );
      },
    );

    return builder.buildDocument().rootElement;
  }

  @override
  String get name => 'reference';

  @override
  String get tag => '{${SimsNamespaces.reference}}reference';
}

/// Private alias for backward compatibility.
typedef _SimsStanza = SimsStanza;
