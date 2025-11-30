# Whixp

![Github last build (main)][last_build]
[![License: MIT][license_badge]][license_link]
![GitHub Repo stars][star_count]

<div align="center">
    <img alt="whixp" src="https://dosybuck.s3.amazonaws.com/whixp/whixp_dark.svg">
</div>

## Introduction

Welcome to Whixp (**/wɪksp/**)!

Whixp is a lightweight and pure Dart library that allows you to connect to XMPP (Extensible Messaging and Presence Protocol) servers.

For learning how to use [Whixp](https://github.com/vsevex/whixp), see its [documentation](https://dosyllc.github.io/whixpdoc/).

Below is a visual demonstration showcasing the real-world application of the Whixp package.

[Whixp in use](https://dosybuck.s3.amazonaws.com/whixp/whixp.mp4).

## Features

**Connection Management**: Establishes secure connections to XMPP servers effortlessly. Manage connection states with ease: connect, disconnect, and handle reconnections properly.

**Stanza Handling**: Efficiently handles various XMPP stanzas, including IQ, message, and presence stanzas. You can customize stanza handling based on your application's requirements.

**Extensions Support**: Extensible architecture supports XMPP protocol extensions.

**Pure Dart implementation**: Written in pure Dart, enabling easy integration with Dart and Flutter projects.

**Lightweight**: Whixp is designed to be lightweight, providing a streamlined solution for XMPP connectivity without unnecessary dependencies or overhead.

## Supported XEPs

| XEP | Name | Status |
|-----|------|--------|
| XEP-0030 | Service Discovery | ✅ |
| XEP-0045 | Multi-User Chat (MUC) | ✅ |
| XEP-0048 | Bookmarks | ✅ |
| XEP-0066 | Out of Band Data | ✅ |
| XEP-0085 | Chat State Notifications | ✅ |
| XEP-0115 | Entity Capabilities | ✅ |
| XEP-0166 | Jingle | 🚧 Stub |
| XEP-0184 | Message Delivery Receipts | ✅ |
| XEP-0199 | XMPP Ping | ✅ |
| XEP-0215 | External Service Discovery | ✅ |
| XEP-0280 | Message Carbons | ✅ |
| XEP-0308 | Last Message Correction | ✅ |
| XEP-0313 | Message Archive Management (MAM) | ✅ |
| XEP-0333 | Chat Markers | ✅ |
| XEP-0334 | Message Processing Hints | ✅ |
| XEP-0363 | HTTP File Upload | ✅ |
| XEP-0384 | OMEMO Encryption | 🚧 Stub |
| XEP-0385 | Stateless Inline Media Sharing | ✅ |
| XEP-0424 | Message Retraction | ✅ |
| XEP-0461 | Message Replies | ✅ |

## Quick Start

### Basic Connection

```dart
import 'package:whixp/whixp.dart';

void main() {
  final whixp = Whixp(
    jabberID: 'user@example.com/resource',
    password: 'password',
    host: 'example.com',
    logger: Log(enableWarning: true, enableError: true, includeTimestamp: true),
    reconnectionPolicy: RandomBackoffReconnectionPolicy(0, 2),
  );

  whixp.addEventHandler('streamNegotiated', (_) => whixp.sendPresence());
  whixp.connect();
}
```

## API Usage Examples

### Chat State Notifications (XEP-0085)

Send typing indicators and chat states:

```dart
import 'package:whixp/whixp.dart';

// Send "composing" (typing) notification
final message = Message()
  ..to = JabberID('user@example.com')
  ..type = 'chat'
  ..makeComposing;

// Other states: makeActive, makePaused, makeInactive, makeGone
```

### Message Delivery Receipts (XEP-0184)

Request and send delivery receipts:

```dart
// Request a delivery receipt
final message = Message(body: 'Hello!')
  ..to = JabberID('user@example.com')
  ..type = 'chat'
  ..requestReceipt;

// Send delivery receipt acknowledgment
final receipt = Message()
  ..to = JabberID('sender@example.com')
  ..makeReceived('original-message-id');
```

### Chat Markers (XEP-0333)

Mark messages as read/displayed:

```dart
// Request marker on outgoing message
final message = Message(body: 'Hello')
  ..to = JabberID('user@example.com')
  ..type = 'chat'
  ..makeMarkable;

// Send "displayed" marker
final displayed = Message()
  ..to = JabberID('sender@example.com')
  ..makeDisplayed('original-message-id');
```

### Message Processing Hints (XEP-0334)

Control how messages are processed:

```dart
// Don't store this message (e.g., typing indicator)
final message = Message()
  ..to = JabberID('user@example.com')
  ..type = 'chat'
  ..makeChatState(ChatStateType.composing)
  ..addNoStore;

// Ensure message is stored
final important = Message(body: 'Important!')
  ..to = JabberID('user@example.com')
  ..type = 'chat'
  ..addStore;
```

### Message Replies (XEP-0461)

Reply to specific messages:

```dart
final reply = Message(body: 'I agree!')
  ..to = JabberID('user@example.com')
  ..type = 'chat'
  ..makeReply(toMessageId: 'original-msg-id', toJid: 'sender@example.com');
```

### Last Message Correction (XEP-0308)

Correct a previously sent message:

```dart
final correction = Message(body: 'Corrected text')
  ..to = JabberID('user@example.com')
  ..type = 'chat'
  ..makeCorrection('original-msg-id');
```

### Message Retraction (XEP-0424)

Retract (delete) a sent message:

```dart
final retraction = Retraction.createRetraction(
  messageId: 'msg-to-retract',
  to: 'user@example.com',
  type: 'chat',
);
```

### Out of Band Data (XEP-0066)

Share URLs/files:

```dart
final message = Message()
  ..to = JabberID('user@example.com')
  ..type = 'chat'
  ..makeOob(url: 'https://example.com/file.pdf', desc: 'Document');
```

### Stateless Inline Media Sharing (XEP-0385)

Share rich media with metadata:

```dart
final message = Message()
  ..to = JabberID('user@example.com')
  ..type = 'chat'
  ..makeSims(SimsMedia(
    url: 'https://example.com/image.jpg',
    mimeType: 'image/jpeg',
    fileName: 'photo.jpg',
    fileSize: 102400,
    width: 1920,
    height: 1080,
    thumbnailUrl: 'https://example.com/thumb.jpg',
  ));
```

### Roster Management

Manage contacts:

```dart
// Add contact and subscribe to presence
await RosterManager.addContactAndSubscribe(
  'friend@example.com',
  name: 'Friend Name',
  groups: ['Friends'],
);

// Get roster with version check
final (result, versionResult) = await RosterManager.getRosterWithVersionCheckSafe();
if (result.success) {
  for (final item in result.data!.items) {
    print('Contact: ${item.jid}');
  }
}

// Remove contact
await RosterManager.removeFromRoster('friend@example.com');
```

### Bookmarks (XEP-0048)

Manage conference bookmarks:

```dart
// Get bookmarks
final result = await BookmarksManager.getBookmarksSafe();
if (result.success) {
  for (final bookmark in result.data!) {
    print('Room: ${bookmark.jid}, Autojoin: ${bookmark.autojoin}');
  }
}

// Save bookmark
await BookmarksManager.saveBookmarksSafe([
  BookmarksManager.conferenceBookmark(
    jid: 'room@conference.example.com',
    name: 'My Room',
    nick: 'mynick',
    autojoin: true,
  ),
]);
```

### Message Carbons (XEP-0280)

Sync messages across devices:

```dart
// Enable carbons
await CarbonsManager.enableCarbonsSafe();

// Disable carbons
await CarbonsManager.disableCarbonsSafe();
```

### XMPP Ping (XEP-0199)

Check server/user connectivity:

```dart
// Ping the server (connection keep-alive)
final iq = IQ(generateID: true)
  ..type = 'get'
  ..to = JabberID('example.com');
iq.payload = const PingStanza();
final result = await iq.send();
// result.type == 'result' means server is alive

// Ping a specific user
final userPing = IQ(generateID: true)
  ..type = 'get'
  ..to = JabberID('user@example.com/resource');
userPing.payload = const PingStanza();
```

### Entity Capabilities (XEP-0115)

Advertise and discover capabilities:

```dart
// Add caps to presence
final presence = Presence()
  ..addPayload(CapsStanza(
    hash: 'sha-1',
    node: 'https://example.com/client',
    ver: 'QgayPKawpkPSDYmwT/WM94uAlu0=',
  ));

// Generate verification string
final ver = CapsVerifier.generateVerificationString(
  identities: [
    CapsIdentity(category: 'client', type: 'pc', name: 'MyClient'),
  ],
  features: ['http://jabber.org/protocol/disco#info', 'urn:xmpp:ping'],
);

// Parse caps from presence
final caps = CapsParser.extractCaps(presenceElement);
if (caps != null) {
  print('Disco node: ${caps.discoNode}');
}
```

### External Service Discovery (XEP-0215)

Discover STUN/TURN servers:

```dart
// Request all external services
final iq = IQ(generateID: true)
  ..type = 'get'
  ..to = JabberID('example.com');
iq.payload = ExtDiscoServices();
final result = await iq.send();

if (result.payload is ExtDiscoServices) {
  final services = result.payload as ExtDiscoServices;

  // Get STUN servers
  final stunServers = ExtDiscoManager.filterStunServices(services.services);
  for (final stun in stunServers) {
    print('STUN: ${stun.host}:${stun.port}');
  }

  // Get TURN servers (with credentials)
  final turnServers = ExtDiscoManager.filterTurnServices(services.services);
  for (final turn in turnServers) {
    print('TURN: ${turn.host}:${turn.port}');
    print('  Username: ${turn.username}');
  }
}
```

### HTTP File Upload (XEP-0363)

Request upload slot and upload files:

```dart
// 1. Create slot request IQ
final iq = IQ(generateID: true)
  ..type = 'get'
  ..to = JabberID('upload.example.com'); // Your upload service domain
iq.payload = HttpUploadRequest(
  filename: 'photo.jpg',
  size: 102400, // File size in bytes
  contentType: 'image/jpeg',
);

// 2. Send request and get slot
final result = await iq.send();
if (result.payload is HttpUploadSlot) {
  final slot = result.payload as HttpUploadSlot;

  // 3. Use PUT URL for HTTP upload (application layer)
  // slot.putUrl - URL to upload to
  // slot.getUrl - URL to share after upload
  // slot.headers - Required headers for PUT request

  print('PUT to: ${slot.putUrl}');
  print('GET URL: ${slot.getUrl}');
  print('Headers: ${slot.headers}');
}

// Handle errors
if (result.error != null) {
  final uploadError = HttpUploadError.fromXML(result.error!.toXML());
  if (uploadError?.type == HttpUploadErrorType.fileTooLarge) {
    print('File too large. Max: ${uploadError?.maxFileSize} bytes');
  }
}
```

### Multi-User Chat Admin (XEP-0045)

Room administration:

```dart
// Kick a user
final kickIQ = MucAdminQuery.createKickIQ(
  roomJid: 'room@conference.example.com',
  nick: 'baduser',
  reason: 'Spamming',
);

// Ban a user
final banIQ = MucAdminQuery.createBanIQ(
  roomJid: 'room@conference.example.com',
  userJid: 'baduser@example.com',
  reason: 'Repeated violations',
);

// Grant moderator
final modIQ = MucAdminQuery.createGrantModeratorIQ(
  roomJid: 'room@conference.example.com',
  nick: 'trusteduser',
);

// Check permissions before action
final canKick = MucPermissionValidator.canKick(
  callerAffiliation: MucAffiliation.admin,
  callerRole: MucRole.moderator,
  targetAffiliation: MucAffiliation.member,
  targetRole: MucRole.participant,
);
if (canKick.allowed) {
  // Proceed with kick
}
```

### Parsing Incoming Messages

Parse various message extensions:

```dart
void handleMessage(xml.XmlElement messageElement) {
  // Check for chat state
  final chatState = ChatStateParser.extractChatState(messageElement);
  if (chatState != null) {
    print('Chat state: $chatState');
  }

  // Check for receipt request
  if (ReceiptParser.hasReceiptRequest(messageElement)) {
    print('Receipt requested');
  }

  // Check for delivery receipt
  final receiptId = ReceiptParser.extractReceiptId(messageElement);
  if (receiptId != null) {
    print('Delivered: $receiptId');
  }

  // Check for markers
  final marker = MarkerParser.extractMarker(messageElement);
  if (marker != null) {
    print('Marker: ${marker.type} for ${marker.messageId}');
  }

  // Check for correction
  final correctionId = CorrectionParser.extractCorrectionId(messageElement);
  if (correctionId != null) {
    print('Correction of: $correctionId');
  }

  // Check for reply
  final reply = ReplyParser.extractReply(messageElement);
  if (reply != null) {
    print('Reply to: ${reply.toMessageId}');
  }

  // Check for retraction
  final retractionId = RetractionParser.extractRetractionId(messageElement);
  if (retractionId != null) {
    print('Retraction of: $retractionId');
  }
}
```

## Contributing to Whixp

I welcome and appreciate contributions from the community to enhance `Whixp`. Here's how you can get involved:

1. Bug Reports and Feature Requests: If you encounter any issues or have ideas for new features, feel free to open an issue on the [GitHub repository](https://github.com/vsevex/whixp/issues). Provide as much detail as possible to help us address your concerns effectively.
2. Pull Requests: If you have a fix or a new feature, you can create a pull request. Ensure your code adheres to the coding standards, includes relevant tests, and is well-documented. We encourage you to discuss major changes in an issue before starting to work on them.
3. Documentation: Improving and expanding the documentation is a great way to contribute. Whether it's correcting typos, clarifying instructions, or adding new examples, every contribution helps!
4. Testing: Help me ensure Whixp's reliability by writing and running tests. Contributing to test suite or reporting test results for different environments strengthens the project for everyone.
5. Spread the Word: If you find Whixp useful, consider sharing it with your peers. Writing blog posts, speaking at events, or creating tutorials can help others discover and utilize `Whixp`.

Thank you for helping make Whixp better for everyone!

[license_badge]: https://img.shields.io/badge/license-MIT-blue.svg
[license_link]: https://opensource.org/licenses/MIT
[star_count]: https://img.shields.io/github/stars/vsevex/whixp
[last_build]: https://img.shields.io/github/actions/workflow/status/vsevex/whixp/dart.yml
