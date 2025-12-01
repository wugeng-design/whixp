import 'package:test/test.dart';

import 'package:whixp/src/plugins/http_upload/http_upload.dart';
import 'package:whixp/src/stanza/iq.dart';

import 'test_base.dart';

void main() {
  group('HTTP File Upload (XEP-0363) stanza test cases', () {
    group('HttpUploadRequest', () {
      test('generate upload request', () {
        final request = HttpUploadRequest(
          filename: 'photo.jpg',
          size: 23456,
          contentType: 'image/jpeg',
        );
        final iq = IQ()..payload = request;

        expect(iq.toXMLString(), contains('request'));
        expect(iq.toXMLString(), contains('urn:xmpp:http:upload:0'));
        expect(iq.toXMLString(), contains('filename="photo.jpg"'));
        expect(iq.toXMLString(), contains('size="23456"'));
        expect(iq.toXMLString(), contains('content-type="image/jpeg"'));
      });

      test('generate request without content-type', () {
        final request = HttpUploadRequest(
          filename: 'document.pdf',
          size: 100000,
        );
        final iq = IQ()..payload = request;

        expect(iq.toXMLString(), contains('filename="document.pdf"'));
        expect(iq.toXMLString(), isNot(contains('content-type')));
      });

      test('parse upload request', () {
        const xml = '<request xmlns="urn:xmpp:http:upload:0" '
            'filename="test.txt" size="1024" content-type="text/plain"/>';

        final request = HttpUploadRequest.fromXML(parseXMLFromString(xml));
        expect(request.filename, equals('test.txt'));
        expect(request.size, equals(1024));
        expect(request.contentType, equals('text/plain'));
      });
    });

    group('HttpUploadSlot', () {
      test('parse slot response', () {
        const xml = '<slot xmlns="urn:xmpp:http:upload:0">'
            '<put url="https://upload.example.com/abc123"/>'
            '<get url="https://download.example.com/abc123"/>'
            '</slot>';

        final slot = HttpUploadSlot.fromXML(parseXMLFromString(xml));
        expect(slot.putUrl, equals('https://upload.example.com/abc123'));
        expect(slot.getUrl, equals('https://download.example.com/abc123'));
        expect(slot.headers, isEmpty);
      });

      test('parse slot with headers', () {
        const xml = '<slot xmlns="urn:xmpp:http:upload:0">'
            '<put url="https://upload.example.com/xyz">'
            '<header name="Authorization">Bearer token123</header>'
            '<header name="Content-Type">image/png</header>'
            '</put>'
            '<get url="https://download.example.com/xyz"/>'
            '</slot>';

        final slot = HttpUploadSlot.fromXML(parseXMLFromString(xml));
        expect(slot.headers['Authorization'], equals('Bearer token123'));
        expect(slot.headers['Content-Type'], equals('image/png'));
      });

      test('generate slot element', () {
        final slot = HttpUploadSlot(
          putUrl: 'https://put.example.com/file',
          getUrl: 'https://get.example.com/file',
          headers: {'X-Custom': 'value'},
        );

        expect(slot.toXMLString(), contains('put'));
        expect(slot.toXMLString(), contains('get'));
        expect(slot.toXMLString(), contains('https://put.example.com/file'));
        expect(slot.toXMLString(), contains('https://get.example.com/file'));
      });

      test('toString representation', () {
        final slot = HttpUploadSlot(
          putUrl: 'https://put.example.com',
          getUrl: 'https://get.example.com',
        );

        expect(slot.toString(), contains('putUrl'));
        expect(slot.toString(), contains('getUrl'));
      });
    });

    group('HttpUploadError', () {
      test('parse file-too-large error', () {
        const xml = '<error type="modify">'
            '<not-acceptable xmlns="urn:ietf:params:xml:ns:xmpp-stanzas"/>'
            '<file-too-large xmlns="urn:xmpp:http:upload:0">'
            '<max-file-size>10485760</max-file-size>'
            '</file-too-large>'
            '<text>File exceeds maximum size</text>'
            '</error>';

        final error = HttpUploadError.fromXML(parseXMLFromString(xml));
        expect(error, isNotNull);
        expect(error!.type, equals(HttpUploadErrorType.fileTooLarge));
        expect(error.maxFileSize, equals(10485760));
        expect(error.text, equals('File exceeds maximum size'));
      });

      test('parse not-allowed error', () {
        const xml = '<error type="auth">'
            '<not-allowed xmlns="urn:ietf:params:xml:ns:xmpp-stanzas"/>'
            '</error>';

        final error = HttpUploadError.fromXML(parseXMLFromString(xml));
        expect(error, isNotNull);
        expect(error!.type, equals(HttpUploadErrorType.notAllowed));
      });

      test('parse quota exceeded error', () {
        const xml = '<error type="wait">'
            '<resource-constraint xmlns="urn:ietf:params:xml:ns:xmpp-stanzas"/>'
            '<text>Quota exceeded</text>'
            '</error>';

        final error = HttpUploadError.fromXML(parseXMLFromString(xml));
        expect(error, isNotNull);
        expect(error!.type, equals(HttpUploadErrorType.quotaReached));
      });
    });

    group('Roundtrip', () {
      test('request roundtrip', () {
        final original = HttpUploadRequest(
          filename: 'roundtrip.jpg',
          size: 5000,
          contentType: 'image/jpeg',
        );
        final xml = original.toXML();
        final parsed = HttpUploadRequest.fromXML(xml);

        expect(parsed.filename, equals(original.filename));
        expect(parsed.size, equals(original.size));
        expect(parsed.contentType, equals(original.contentType));
      });

      test('slot roundtrip', () {
        final original = HttpUploadSlot(
          putUrl: 'https://example.com/put',
          getUrl: 'https://example.com/get',
          headers: {'Auth': 'token'},
        );
        final xml = original.toXML();
        final parsed = HttpUploadSlot.fromXML(xml);

        expect(parsed.putUrl, equals(original.putUrl));
        expect(parsed.getUrl, equals(original.getUrl));
      });
    });
  });
}
