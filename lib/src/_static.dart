import 'package:whixp/src/utils/utils.dart';

const String $errorStanza = 'error';
const String $presence = 'presence';
const String $bind = 'bind';
const String $message = 'message';
const String $handshake = 'handshake';
const String $rosterQuery = 'query';
const String $rosterItem = 'rosterItem';

const String iqTypeError = "error";
const String iqTypeGet = "get";
const String iqTypeResult = "result";
const String iqTypeSet = "set";

const String messageTypeChat = "chat";
const String messageTypeError = "error";
const String messageTypeGroupchat = "groupchat";
const String messageTypeHeadline = "headline";
const String messageTypeNormal = "normal";

const String presenceTypeError = "error";
const String presenceTypeProbe = "probe";
const String presenceTypeSubscribe = "subscribe";
const String presenceTypeSubscribed = "subscribed";
const String presenceTypeUnavailable = "unavailable";
const String presenceTypeUnsubscribe = "unsubscribe";
const String presenceTypeUnsubscribed = "unsubscribed";

const String presenceShowChat = 'chat';
const String presenceShowAway = 'away';
const String presenceShowDnd = 'dnd';
const String presenceShowXa = 'xa';

const String errorAuth = 'auth';
const String errorCancel = 'cancel';
const String errorContinue = 'continue';
const String errorModify = 'modify';
const String errorWait = 'wait';

/// Tags for incoming stanza filtering.
String get discoInformationTag =>
    '{${WhixpUtils.getNamespace('DISCO_INFO')}}query';
String get discoItemsTag => '{${WhixpUtils.getNamespace('DISCO_ITEMS')}}query';
String get bindTag => '{${WhixpUtils.getNamespace('BIND')}}bind';
String get versionTag => '{jabber:iq:version}query';
String get formsTag => '{${WhixpUtils.getNamespace('FORMS')}}x';
String get tuneTag => '{http://jabber.org/protocol/tune}tune';
String get moodTag => '{http://jabber.org/protocol/mood}mood';
String get pubsubTag => '{${WhixpUtils.getNamespace('PUBSUB')}}pubsub';
String get pubsubOwnerTag =>
    '{${WhixpUtils.getNamespace('PUBSUB')}#owner}pubsub';
String get pubsubEventTag =>
    '{${WhixpUtils.getNamespace('PUBSUB')}#event}event';
String get vCard4Tag => '{urn:ietf:params:xml:ns:vcard-4.0}vcard';
String get vCardTag => '{vcard-temp}vCard';
String get adhocCommandTag => '{http://jabber.org/protocol/commands}command';
String get enableTag => '{urn:xmpp:push:0}enable';
String get disableTag => '{urn:xmpp:push:0}disable';
String get delayTag => '{urn:xmpp:delay}delay';
String get carbonsSentTag => '{urn:xmpp:carbons:2}sent';
String get carbonsReceivedTag => '{urn:xmpp:carbons:2}received';
String get stanzaIDTag => '{urn:xmpp:sid:0}stanza-id';
String get originIDTag => '{urn:xmpp:sid:0}origin-id';
String get rsmSetTag => '{http://jabber.org/protocol/rsm}set';
String get mamQueryTag => '{urn:xmpp:mam:2}query';
String get mamFinTag => '{urn:xmpp:mam:2}fin';
String get mamResultTag => '{urn:xmpp:mam:2}result';
String get mamMetadataTag => '{urn:xmpp:mam:2}metadata';
String get forwardedTag => '{urn:xmpp:forward:0}forwarded';
String get inboxQueryTag => '{erlang-solutions.com:xmpp:inbox:0}inbox';
String get inboxFinTag => '{erlang-solutions.com:xmpp:inbox:0}fin';
String get inboxResultTag => '{erlang-solutions.com:xmpp:inbox:0}result';

// MUC (Multi-User Chat) tags
String get mucTag => '{${WhixpUtils.getNamespace('MUC')}}x';
String get mucUserTag => '{${WhixpUtils.getNamespace('MUC')}#user}x';
String get mucOwnerTag => '{${WhixpUtils.getNamespace('MUC')}#owner}query';
String get mucAdminTag => '{${WhixpUtils.getNamespace('MUC')}#admin}query';

// Roster (Contact List) tag
String get rosterQueryTag => '{jabber:iq:roster}query';

// ============================================================================
// IM XEP Extension tags (for Message payloads)
// ============================================================================

// XEP-0085: Chat State Notifications
String get chatStateActiveTag =>
    '{${WhixpUtils.getNamespace('CHATSTATES')}}active';
String get chatStateComposingTag =>
    '{${WhixpUtils.getNamespace('CHATSTATES')}}composing';
String get chatStatePausedTag =>
    '{${WhixpUtils.getNamespace('CHATSTATES')}}paused';
String get chatStateInactiveTag =>
    '{${WhixpUtils.getNamespace('CHATSTATES')}}inactive';
String get chatStateGoneTag =>
    '{${WhixpUtils.getNamespace('CHATSTATES')}}gone';

// XEP-0184: Message Delivery Receipts
String get receiptRequestTag =>
    '{${WhixpUtils.getNamespace('RECEIPTS')}}request';
String get receiptReceivedTag =>
    '{${WhixpUtils.getNamespace('RECEIPTS')}}received';

// XEP-0333: Chat Markers
String get markerMarkableTag =>
    '{${WhixpUtils.getNamespace('MARKERS')}}markable';
String get markerReceivedTag =>
    '{${WhixpUtils.getNamespace('MARKERS')}}received';
String get markerDisplayedTag =>
    '{${WhixpUtils.getNamespace('MARKERS')}}displayed';
String get markerAcknowledgedTag =>
    '{${WhixpUtils.getNamespace('MARKERS')}}acknowledged';

// XEP-0334: Message Processing Hints
String get hintNoStoreTag => '{${WhixpUtils.getNamespace('HINTS')}}no-store';
String get hintNoPermanentStoreTag =>
    '{${WhixpUtils.getNamespace('HINTS')}}no-permanent-store';
String get hintNoCopyTag => '{${WhixpUtils.getNamespace('HINTS')}}no-copy';
String get hintStoreTag => '{${WhixpUtils.getNamespace('HINTS')}}store';

// XEP-0308: Last Message Correction
String get correctionReplaceTag =>
    '{${WhixpUtils.getNamespace('CORRECTIONS')}}replace';

// XEP-0424: Message Retraction
String get retractionRetractTag =>
    '{${WhixpUtils.getNamespace('RETRACT')}}retract';

// XEP-0428: Fallback Indication
String get fallbackTag => '{${WhixpUtils.getNamespace('FALLBACK')}}fallback';

// XEP-0461: Message Replies
String get replyTag => '{${WhixpUtils.getNamespace('REPLIES')}}reply';

// XEP-0066: Out of Band Data
String get oobTag => '{${WhixpUtils.getNamespace('OOB')}}x';

// XEP-0372: References / XEP-0385: SIMS
String get simsReferenceTag => '{urn:xmpp:reference:0}reference';

// XEP-0363: HTTP File Upload
String get httpUploadRequestTag =>
    '{${WhixpUtils.getNamespace('HTTP_UPLOAD')}}request';
String get httpUploadSlotTag =>
    '{${WhixpUtils.getNamespace('HTTP_UPLOAD')}}slot';

// XEP-0199: XMPP Ping
String get pingTag => '{${WhixpUtils.getNamespace('PING')}}ping';

// XEP-0115: Entity Capabilities
String get capsTag => '{${WhixpUtils.getNamespace('CAPS')}}c';

// XEP-0215: External Service Discovery
String get extDiscoServicesTag =>
    '{${WhixpUtils.getNamespace('EXTDISCO')}}services';

// XEP-0153: vCard-Based Avatars
String get vcardUpdateTag =>
    '{${WhixpUtils.getNamespace('VCARD_UPDATE')}}x';

// XEP-0012: Last Activity
String get lastActivityTag =>
    '{${WhixpUtils.getNamespace('LAST_ACTIVITY')}}query';

// XEP-0071: XHTML-IM
String get xhtmlImTag => '{http://jabber.org/protocol/xhtml-im}html';

// XEP-0444: Message Reactions
String get reactionsTag => '{urn:xmpp:reactions:0}reactions';

// XEP-0191: Blocking Command
String get blocklistTag => '{urn:xmpp:blocking}blocklist';
String get blockTag => '{urn:xmpp:blocking}block';
String get unblockTag => '{urn:xmpp:blocking}unblock';

// XEP-0224: Attention
String get attentionTag => '{urn:xmpp:attention:0}attention';

// XEP-0319: Last User Interaction (Idle)
String get idleTag => '{urn:xmpp:idle:1}idle';

// XEP-0425: Message Moderation
String get moderateTag => '{urn:xmpp:message-moderate:1}moderate';
String get moderatedTag => '{urn:xmpp:message-moderate:1}moderated';

// XEP-0490: Message Displayed Synchronization
String get mdsDisplayedTag => '{urn:xmpp:mds:displayed:0}displayed';

// Private Storage
String get privateStorageQueryTag => '{jabber:iq:private}query';

// XEP-0384: OMEMO Encryption
String get omemoDevicesTag => '{urn:xmpp:omemo:2}devices';
String get omemoBundleTag => '{urn:xmpp:omemo:2}bundle';
String get omemoEncryptedTag => '{urn:xmpp:omemo:2}encrypted';
String get omemoLegacyDevicesTag => '{eu.siacs.conversations.axolotl}devices';
String get omemoLegacyBundleTag => '{eu.siacs.conversations.axolotl}bundle';
String get omemoLegacyEncryptedTag => '{eu.siacs.conversations.axolotl}encrypted';

Set<String> get presenceTypes => <String>{
      'subscribe',
      'subscribed',
      'unsubscribe',
      'unsubscribed',
    };
