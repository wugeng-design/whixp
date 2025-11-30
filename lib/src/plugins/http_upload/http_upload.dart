/// HTTP File Upload (XEP-0363)
///
/// This extension provides HTTP File Upload slot request functionality.
/// The application layer handles the actual HTTP PUT upload.
///
/// ### Example usage:
/// ```dart
/// // 1. Request upload slot
/// final iq = IQ(generateID: true)
///   ..type = 'get'
///   ..to = JabberID('upload.example.com');
/// iq.payload = HttpUploadRequest(
///   filename: 'photo.jpg',
///   size: 23456,
///   contentType: 'image/jpeg',
/// );
/// final result = await iq.send();
///
/// // 2. Extract slot from response
/// final slot = HttpUploadSlot.fromXML(result.payload!.toXML());
///
/// // 3. Use slot.putUrl and slot.headers for HTTP PUT (application layer)
/// ```
///
/// See https://xmpp.org/extensions/xep-0363.html
library;

import 'dart:collection';

import 'package:whixp/src/_static.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

final String _namespace = WhixpUtils.getNamespace('HTTP_UPLOAD');

/// Represents an HTTP Upload slot request (XEP-0363).
///
/// Used to request a slot from the HTTP upload service.
class HttpUploadRequest extends IQStanza {
  static const String _name = 'request';

  /// Constructs an HTTP upload request.
  ///
  /// [filename] The name of the file to upload.
  /// [size] The size of the file in bytes.
  /// [contentType] The MIME type of the file (optional).
  HttpUploadRequest({
    required this.filename,
    required this.size,
    this.contentType,
  });

  /// The filename to upload.
  final String filename;

  /// The file size in bytes.
  final int size;

  /// The MIME content-type (optional).
  final String? contentType;

  /// Constructs from XML element.
  factory HttpUploadRequest.fromXML(xml.XmlElement node) {
    final filename = node.getAttribute('filename') ?? '';
    final sizeStr = node.getAttribute('size') ?? '0';
    final contentType = node.getAttribute('content-type');

    return HttpUploadRequest(
      filename: filename,
      size: int.tryParse(sizeStr) ?? 0,
      contentType: contentType,
    );
  }

  @override
  xml.XmlElement toXML() {
    final attrs = HashMap<String, String>();
    attrs['xmlns'] = namespace;
    attrs['filename'] = filename;
    attrs['size'] = size.toString();
    if (contentType != null) {
      attrs['content-type'] = contentType!;
    }

    final builder = WhixpUtils.makeGenerator();
    builder.element(_name, attributes: attrs);
    return builder.buildDocument().rootElement;
  }

  @override
  String get name => _name;

  @override
  String get namespace => _namespace;

  @override
  String get tag => httpUploadRequestTag;
}

/// Represents an HTTP Upload slot response (XEP-0363).
///
/// Contains PUT and GET URLs for file upload/download.
class HttpUploadSlot extends IQStanza {
  static const String _name = 'slot';

  /// Constructs an HTTP upload slot.
  HttpUploadSlot({
    required this.putUrl,
    required this.getUrl,
    this.headers = const {},
  });

  /// The URL to PUT the file to.
  final String putUrl;

  /// The URL to GET the file from after upload.
  final String getUrl;

  /// Additional headers required for the PUT request.
  final Map<String, String> headers;

  /// Constructs from XML element.
  factory HttpUploadSlot.fromXML(xml.XmlElement node) {
    String? putUrl;
    String? getUrl;
    final headers = <String, String>{};

    for (final child in node.children.whereType<xml.XmlElement>()) {
      switch (child.localName) {
        case 'put':
          putUrl = child.getAttribute('url');
          // Parse headers
          for (final header in child.children.whereType<xml.XmlElement>()) {
            if (header.localName == 'header') {
              final headerName = header.getAttribute('name');
              final headerValue = header.innerText;
              if (headerName != null && headerValue.isNotEmpty) {
                headers[headerName] = headerValue;
              }
            }
          }
        case 'get':
          getUrl = child.getAttribute('url');
      }
    }

    return HttpUploadSlot(
      putUrl: putUrl ?? '',
      getUrl: getUrl ?? '',
      headers: headers,
    );
  }

  @override
  xml.XmlElement toXML() {
    final builder = WhixpUtils.makeGenerator();
    builder.element(_name, attributes: {'xmlns': namespace}, nest: () {
      // PUT element with optional headers
      builder.element('put', attributes: {'url': putUrl}, nest: () {
        for (final entry in headers.entries) {
          builder.element('header', attributes: {'name': entry.key}, nest: () {
            builder.text(entry.value);
          });
        }
      });
      // GET element
      builder.element('get', attributes: {'url': getUrl});
    });
    return builder.buildDocument().rootElement;
  }

  @override
  String get name => _name;

  @override
  String get namespace => _namespace;

  @override
  String get tag => httpUploadSlotTag;

  @override
  String toString() =>
      'HttpUploadSlot(putUrl: $putUrl, getUrl: $getUrl, headers: $headers)';
}

/// HTTP Upload error types (XEP-0363 Section 4).
enum HttpUploadErrorType {
  /// File is too large.
  fileTooLarge,

  /// Upload not allowed.
  notAllowed,

  /// Quota exceeded.
  quotaReached,

  /// Unknown error.
  unknown,
}

/// Represents an HTTP Upload error response.
class HttpUploadError {
  const HttpUploadError({
    required this.type,
    this.maxFileSize,
    this.retryAfter,
    this.text,
  });

  /// The error type.
  final HttpUploadErrorType type;

  /// Maximum allowed file size (for fileTooLarge).
  final int? maxFileSize;

  /// Seconds to wait before retrying (for quotaReached).
  final int? retryAfter;

  /// Human-readable error message.
  final String? text;

  /// Parses an error from an IQ error element.
  static HttpUploadError? fromXML(xml.XmlElement errorElement) {
    HttpUploadErrorType type = HttpUploadErrorType.unknown;
    int? maxFileSize;
    int? retryAfter;
    String? text;

    for (final child in errorElement.children.whereType<xml.XmlElement>()) {
      switch (child.localName) {
        case 'file-too-large':
          type = HttpUploadErrorType.fileTooLarge;
          final maxSizeEl = child.getElement('max-file-size');
          if (maxSizeEl != null) {
            maxFileSize = int.tryParse(maxSizeEl.innerText);
          }
        case 'not-allowed':
          type = HttpUploadErrorType.notAllowed;
        case 'resource-constraint':
          type = HttpUploadErrorType.quotaReached;
        case 'retry':
          retryAfter = int.tryParse(child.getAttribute('stamp') ?? '');
        case 'text':
          text = child.innerText;
      }
    }

    return HttpUploadError(
      type: type,
      maxFileSize: maxFileSize,
      retryAfter: retryAfter,
      text: text,
    );
  }

  @override
  String toString() =>
      'HttpUploadError(type: $type, maxFileSize: $maxFileSize, text: $text)';
}
