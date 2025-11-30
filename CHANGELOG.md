# 2.2.0

## New Messaging Plugins

- **Chat State Notifications (XEP-0085)**
  - Send typing indicators: `composing`, `paused`, `active`, `inactive`, `gone`
  - Parse incoming chat states with `ChatStateParser`

- **Message Delivery Receipts (XEP-0184)**
  - Request delivery receipts with `requestReceipt`
  - Send receipt acknowledgments with `makeReceived()`
  - Parse receipts with `ReceiptParser`

- **Message Processing Hints (XEP-0334)**
  - Control message handling: `no-store`, `no-permanent-store`, `no-copy`, `store`
  - Parse hints with `HintParser`

- **Last Message Correction (XEP-0308)**
  - Correct previously sent messages with `makeCorrection()`
  - Detect corrections with `CorrectionParser`

- **Message Replies (XEP-0461)**
  - Reply to specific messages with `makeReply()`
  - Extract reply info with `ReplyParser`

- **Message Retraction (XEP-0424)**
  - Retract/delete messages with `makeRetraction()`
  - Detect retractions with `RetractionParser`

- **Out of Band Data (XEP-0066)**
  - Share URLs/files with `makeOob()`
  - Parse OOB data with `OobStanza.fromXML()`

- **Stateless Inline Media Sharing (XEP-0385)**
  - Share rich media with metadata (filename, size, dimensions, thumbnails)
  - Parse media with `SimsStanza.fromXML()`

- **HTTP File Upload (XEP-0363)**
  - Request upload slots with `HttpUploadRequest`
  - Parse slot responses with `HttpUploadSlot` (includes PUT/GET URLs and headers)
  - Handle upload errors with `HttpUploadError` (file-too-large, not-allowed, quota)
  - Note: whixp handles XMPP protocol; HTTP PUT upload is application layer responsibility

- **XMPP Ping (XEP-0199)**
  - Send ping requests with `PingStanza`
  - Use for connection keep-alive and user reachability checks
  - Simple IQ-based protocol

- **Entity Capabilities (XEP-0115)**
  - Advertise capabilities with `CapsStanza` in presence
  - Parse capabilities with `CapsParser.extractCaps()`
  - Generate verification strings with `CapsVerifier.generateVerificationString()`
  - Supports SHA-1 and SHA-256 hash algorithms

- **External Service Discovery (XEP-0215)**
  - Discover STUN/TURN servers with `ExtDiscoServices`
  - Parse service responses with `ExtService` (host, port, credentials, etc.)
  - Filter services with `ExtDiscoManager.filterStunServices()` / `filterTurnServices()`
  - Useful for Jingle WebRTC connections

## Enhanced Plugins

- **Chat Markers (XEP-0333)**
  - Added `MarkerStanza.fromXML()` for parsing incoming markers
  - Added `MarkerParser` utility class with `extractMarker()`, `isMarkable()`

- **MUC Admin Operations (XEP-0045)**
  - Added `MucPermissionValidator` for role/affiliation permission checks
  - Added `MucAdminQuery` with helper methods: `createKickIQ()`, `createBanIQ()`, `createChangeAffiliationIQ()`, `createChangeRoleIQ()`, `createGrantVoiceIQ()`, `createRevokeVoiceIQ()`, `createGrantModeratorIQ()`, `createRevokeModeratorIQ()`
  - Added `MucOwnerQuery` with `createDestroyRoomIQ()`

- **Roster Management**
  - Added `RosterManager` with safe error handling methods
  - Added roster versioning support (XEP-0237)
  - New methods: `getRosterSafe()`, `getRosterWithVersionCheckSafe()`, `addContactAndSubscribe()`

- **Bookmarks (XEP-0048)**
  - Added `BookmarksManager` with safe error handling
  - New methods: `getBookmarksSafe()`, `saveBookmarksSafe()`

- **Message Carbons (XEP-0280)**
  - Added `CarbonsManager` with safe error handling
  - New methods: `enableCarbonsSafe()`, `disableCarbonsSafe()`

## Core Improvements

- **Handler Lifecycle Management**
  - Added `onRegister`/`onUnregister` callbacks to `Handler`
  - Added `isRegistered` state tracking
  - Router now properly triggers lifecycle callbacks
  - Fixed: All matching handlers now receive packets (not just the first match)

- **Stanza Parsing**
  - Added `payloadFromXML()` support for all new stanza types
  - Cleaned up redundant imports in stanza.dart

## Interface Stubs (TODO)

- **Jingle (XEP-0166)** - Interface definitions for audio/video calls and file transfer
- **OMEMO (XEP-0384)** - Interface definitions for end-to-end encryption

These are placeholder interfaces for future implementation.

## Bug Fixes

- Fixed type errors in `RosterManager.getRosterWithVersionCheckSafe()`
- Fixed MAM query FORM_TYPE field missing var attribute
- Fixed MAM 1.0/2.0 result/query/fin/metadata element parsing
- Fixed STARTTLS negotiation issues

---

# 2.1.3

- **MongooseIM**
  - Add [Inbox](https://esl.github.io/MongooseDocs/latest/open-extensions/inbox/) plugin support

## 2.1.2+1

- **Documentation**
  - The documentation now includes several pages translated into Azerbaijani.

## 2.1.2 - 2024-09-24

- **Documentation**
  - The documentation [page](https://whixp.dosy.app/) is now live! Explore detailed instructions on how to use the package and its features.
- **Bug Fixes**
  - Fixed small bugs related to anonymous server connections.

## 2.1.1 - 2024-09-02

- **Added**

  - Message Archive Management (MAM) Support: Implemented support for the MAM extension, allowing users to archive and retrieve chat history more effectively.
  - Displayed Markers Support: Added functionality to handle displayed markers, improving message tracking and read receipt features.

- **Fixed**
  - Stream Management: Resolved issues related to resource binding conflicts that occurred without clearing the previous connection, enhancing overall stability and reliability.

## 2.1.0 - 2024-08-20

- Removed External Components Support: The external components section has been removed to streamline the core package functionality. If you rely on components, refer to the provided examples and code documentation for updated usage patterns.
- Updated Documentation: Expanded documentation to cover new extension support and breaking changes. Refer to the updated examples for proper implementation of new features and adjustments.

- **Breaking Changes**

  - External Components: The support for external components has been deprecated and removed. If you were using this feature, you will need to refactor your implementation. Updated examples are provided in the documentation to guide you through these changes.\
  - Protocol Extensions: Some existing extensions have undergone refactoring to align with the new architecture. Users should review their implementation of protocol extensions and refer to the updated documentation and examples to ensure compatibility.
  - Connection Management and Stanza Handling: The internal handling of connection states and stanzas has been revised. Users may need to update their event handling logic, particularly around connection re-establishment and custom stanza handling.

- **Deprecated**

  - Legacy vCard Support: The legacy vCard _(vCard-temp)_ support has been deprecated in favor of **vCard4 over PubSub**. Users are encouraged to migrate to the new implementation for better performance and flexibility.

- **Documentation**
  - Migration Guide: Included a migration guide in the documentation to help users transition from older versions to this release.

Ensure that you review the updated examples and documentation to adjust your implementation accordingly. If you encounter any issues, please report them via GitHub, and I will address them promptly.

## 2.0.1 - Partially Stable

- Added support for XMPP components.
- Added extension support to pubsub, pep, vcard-temp, and in-band registration as well as tune, ping, delay, stream management, etc.
- Provided more reliable communication using Dart Sockets.
- Changed certificate assignment from explicit to `dart:io`'s SecureContext
- Provided more Whixp-related examples and use cases.

## 2.0.1-beta1 - 2024-01-23

Everything is changed. I mean, literally everything. Can not even put it all into words, especially in here. So, go ahead and give it a try.

But remember, the package is still in beta and not quite ready for stable usage. Please consider this while exploring the new features and improvements. Your feedbacks and bug reports are highly appreciated to help me refine the package for a stable release.

## 0.1.0 - 2023-09-14

## Breaking

- **Event System Overhaul**
  The main eventing system has undergone a significant change. Previously, it used a static approach, but now it utilizes the 'EventsEmitter' class for event handling. This change may require updates to your event handling code.

  Please refer to the updated documentation for guidance on using the new event system.

## Deprecated

- **Extension Systems and Extensions Removal**
  The previously created extension systems and extensions have been deprecated in this release and will be entirely removed in the next release.

  It is recommended to prepare for this change by migrating your extensions to the new system that will be introduced in the upcoming version. Detailed instructions will be provided in the next release's documentation.

## 0.0.7 - 2023-08-08

- Added `CAPS` extension support.
- Added `Roster` extension support.

## 0.0.6 - 2023-07-18

- Added `Disco` extension support.
- Added `Registration` extension support.

## 0.0.55 - 2023-07-08

- Added Extension Attachment support.
- Added `vCard` support.
- Added `pubsub` support.

### Fixed

- Resolved various bugs that were affecting the stability and performance of the XMPP client.
- Improved error handling and messaging reliability.

## 0.0.5 - 2023-06-07

- Improved WebSocket connectivity for better reliability and performance.
- Enhanced exception handling to provide more informative error messages.
- Expanded the main constructor by adding a new parameter: `debugEnabled`.

## 0.0.1 - 2023-05-31

- Initial release of the `EchoX`.
- WebSocket connectivity to XMPP servers.
- Authentication mechanisms including `SASL-SCRAM` with SHA-1, PLAIN, and SHA-256.
- Basic XMPP protocol numbers for reference.
- Utility methods for common XMPP tasks.
- Tested on Openfire XMPP server.
