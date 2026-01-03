/// XHTML-IM Plugin (XEP-0071)
///
/// Provides support for rich text messaging using XHTML.
///
/// Note: XHTML-IM is deprecated in favor of other rich text formats,
/// but is still used by some clients for backwards compatibility.
library;

import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

/// Namespace constants for XHTML-IM
class XhtmlImNamespace {
  /// XHTML-IM namespace (XEP-0071)
  static const String xhtmlIm = 'http://jabber.org/protocol/xhtml-im';

  /// XHTML namespace
  static const String xhtml = 'http://www.w3.org/1999/xhtml';
}

/// Represents an XHTML-IM body element.
///
/// This stanza wraps XHTML content for rich text messaging.
///
/// Example:
/// ```xml
/// <html xmlns='http://jabber.org/protocol/xhtml-im'>
///   <body xmlns='http://www.w3.org/1999/xhtml'>
///     <p style='font-weight:bold'>Hello!</p>
///   </body>
/// </html>
/// ```
class XhtmlIm extends Stanza {
  /// Constructs an [XhtmlIm] stanza.
  XhtmlIm({this.body});

  /// The XHTML body content.
  final XhtmlBody? body;

  /// Constructs an [XhtmlIm] stanza from XML.
  factory XhtmlIm.fromXML(xml.XmlElement node) {
    XhtmlBody? body;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'body') {
        body = XhtmlBody.fromXML(child);
      }
    }

    return XhtmlIm(body: body);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      name,
      namespace: XhtmlImNamespace.xhtmlIm,
    );
    if (body != null) {
      element.children.add(body!.toXML().copy());
    }
    return element;
  }

  @override
  String get name => 'html';
}

/// Represents the XHTML body content.
class XhtmlBody extends Stanza {
  /// Constructs an [XhtmlBody] stanza.
  XhtmlBody({this.content, this.rawXml});

  /// Plain text content extracted from XHTML.
  final String? content;

  /// Raw XHTML content.
  final String? rawXml;

  /// Constructs an [XhtmlBody] stanza from XML.
  factory XhtmlBody.fromXML(xml.XmlElement node) {
    // Extract text content from XHTML
    final content = _extractText(node);
    // Keep raw XML for full XHTML support
    final rawXml = node.innerXml;

    return XhtmlBody(content: content, rawXml: rawXml);
  }

  /// Recursively extracts text content from an XML element.
  static String _extractText(xml.XmlElement element) {
    final buffer = StringBuffer();
    for (final child in element.children) {
      if (child is xml.XmlText) {
        buffer.write(child.value);
      } else if (child is xml.XmlElement) {
        // Add space before block elements
        if (_isBlockElement(child.localName)) {
          if (buffer.isNotEmpty) buffer.write(' ');
        }
        buffer.write(_extractText(child));
      }
    }
    return buffer.toString().trim();
  }

  /// Check if an element is a block-level HTML element.
  static bool _isBlockElement(String tagName) {
    return const {
      'p',
      'div',
      'br',
      'h1',
      'h2',
      'h3',
      'h4',
      'h5',
      'h6',
      'blockquote',
      'pre',
      'li',
    }.contains(tagName.toLowerCase());
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      name,
      namespace: XhtmlImNamespace.xhtml,
    );
    if (rawXml != null && rawXml!.isNotEmpty) {
      try {
        final parsed = xml.XmlDocumentFragment.parse(rawXml!);
        for (final child in parsed.children) {
          element.children.add(child.copy());
        }
      } catch (_) {
        // Fallback to text content
        if (content != null) {
          final p = xml.XmlElement(xml.XmlName('p'));
          p.children.add(xml.XmlText(content!));
          element.children.add(p);
        }
      }
    } else if (content != null) {
      final p = xml.XmlElement(xml.XmlName('p'));
      p.children.add(xml.XmlText(content!));
      element.children.add(p);
    }
    return element;
  }

  @override
  String get name => 'body';
}
