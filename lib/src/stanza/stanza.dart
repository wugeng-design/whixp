import 'package:whixp/src/_static.dart';
import 'package:whixp/src/exception.dart';
import 'package:whixp/src/plugins/features.dart';
import 'package:whixp/src/plugins/plugins.dart';
import 'package:whixp/src/stanza/forwarded.dart';
import 'package:whixp/src/stanza/mixins.dart';
import 'package:whixp/src/utils/utils.dart';
import 'package:xml/xml.dart' as xml;

/// This class is the base for all stanza types in `Whixp`.
/// Stanza objects carry the core XML packet structure and metadata.
abstract class Stanza with Packet {
  /// Default constructor for [Stanza] class.
  const Stanza();

  /// Constructs a specific [Stanza] object from an XML element.
  factory Stanza.payloadFromXML(String tag, xml.XmlElement node) {
    if (tag == bindTag) {
      return Bind.fromXML(node);
    } else if (tag == discoInformationTag) {
      return DiscoInformation.fromXML(node);
    } else if (tag == discoItemsTag) {
      return DiscoItems.fromXML(node);
    } else if (tag == versionTag) {
      return Version.fromXML(node);
    } else if (tag == formsTag) {
      return Form.fromXML(node);
    } else if (tag == tuneTag) {
      return Tune.fromXML(node);
    } else if (tag == moodTag) {
      return Mood.fromXML(node);
    } else if (tag == pubsubTag) {
      return PubSubStanza.fromXML(node);
    } else if (tag == pubsubOwnerTag) {
      return PubSubStanza.fromXML(node);
    } else if (tag == pubsubEventTag) {
      return PubSubEvent.fromXML(node);
    } else if (tag == stanzaIDTag) {
      return StanzaID.fromXML(node);
    } else if (tag == originIDTag) {
      return OriginID.fromXML(node);
    } else if (tag == vCard4Tag) {
      return VCard4.fromXML(node);
    } else if (tag == adhocCommandTag) {
      return Command.fromXML(node);
    } else if (tag == enableTag) {
      return Command.fromXML(node);
    } else if (tag == disableTag) {
      return Disable.fromXML(node);
    } else if (tag == delayTag) {
      return DelayStanza.fromXML(node);
    } else if (tag == carbonsSentTag) {
      return CarbonsSent.fromXML(node);
    } else if (tag == carbonsReceivedTag) {
      return CarbonsReceived.fromXML(node);
    } else if (tag == rsmSetTag) {
      return RSMSet.fromXML(node);
    } else if (tag == mamQueryTag || _isMamTag(tag, 'query')) {
      // ⚠️ 修复：支持MAM 1.0和MAM 2.0的query元素
      return MAMQuery.fromXML(node);
    } else if (tag == mamFinTag || _isMamTag(tag, 'fin')) {
      // ⚠️ 修复：支持MAM 1.0和MAM 2.0的fin元素
      return MAMFin.fromXML(node);
    } else if (tag == mamMetadataTag || _isMamTag(tag, 'metadata')) {
      // ⚠️ 修复：支持MAM 1.0和MAM 2.0的metadata元素
      return MAMMetadata.fromXML(node);
    } else if (tag == mamResultTag || _isMamTag(tag, 'result')) {
      // ⚠️ 修复：支持MAM 1.0和MAM 2.0的result元素
      return MAMResult.fromXML(node);
    } else if (tag == forwardedTag) {
      return Forwarded.fromXML(node);
    } else if (tag == inboxQueryTag) {
      return InboxQuery.fromXML(node);
    } else if (tag == inboxFinTag) {
      return InboxFin.fromXML(node);
    } else if (tag == inboxResultTag) {
      return InboxResult.fromXML(node);
    } else if (tag == mucTag) {
      return MucX.fromXML(node);
    } else if (tag == mucUserTag) {
      return MucUserX.fromXML(node);
    } else if (tag == mucAdminTag) {
      return MucAdminQuery.fromXML(node);
    } else if (tag == mucOwnerTag) {
      return MucOwnerQuery.fromXML(node);
    } else if (tag == rosterQueryTag) {
      return RosterQuery.fromXML(node);
    } else if (tag == privateStorageQueryTag) {
      return PrivateStorageQuery.fromXML(node);
    }
    // =========================================================================
    // IM XEP Extensions (Message payloads)
    // =========================================================================
    // XEP-0085: Chat State Notifications
    else if (tag == chatStateActiveTag ||
        tag == chatStateComposingTag ||
        tag == chatStatePausedTag ||
        tag == chatStateInactiveTag ||
        tag == chatStateGoneTag) {
      return ChatStateStanza.fromXML(node);
    }
    // XEP-0184: Message Delivery Receipts
    else if (tag == receiptRequestTag) {
      return ReceiptRequestStanza.fromXML(node);
    } else if (tag == receiptReceivedTag) {
      return ReceiptReceivedStanza.fromXML(node);
    }
    // XEP-0333: Chat Markers
    else if (tag == markerMarkableTag ||
        tag == markerReceivedTag ||
        tag == markerDisplayedTag ||
        tag == markerAcknowledgedTag) {
      return MarkerStanza.fromXML(node);
    }
    // XEP-0334: Message Processing Hints
    else if (tag == hintNoStoreTag ||
        tag == hintNoPermanentStoreTag ||
        tag == hintNoCopyTag ||
        tag == hintStoreTag) {
      return HintStanza.fromXML(node);
    }
    // XEP-0308: Last Message Correction
    else if (tag == correctionReplaceTag) {
      return CorrectionStanza.fromXML(node);
    }
    // XEP-0424: Message Retraction
    else if (tag == retractionRetractTag) {
      return RetractionStanza.fromXML(node);
    }
    // XEP-0428: Fallback Indication
    else if (tag == fallbackTag) {
      return FallbackStanza.fromXML(node);
    }
    // XEP-0461: Message Replies
    else if (tag == replyTag) {
      return ReplyStanza.fromXML(node);
    }
    // XEP-0066: Out of Band Data
    else if (tag == oobTag) {
      return OobStanza.fromXML(node);
    }
    // XEP-0372: References / XEP-0385: SIMS
    else if (tag == simsReferenceTag) {
      return SimsStanza.fromXML(node);
    }
    // XEP-0363: HTTP File Upload
    else if (tag == httpUploadRequestTag) {
      return HttpUploadRequest.fromXML(node);
    } else if (tag == httpUploadSlotTag) {
      return HttpUploadSlot.fromXML(node);
    }
    // XEP-0199: XMPP Ping
    else if (tag == pingTag) {
      return PingStanza.fromXML(node);
    }
    // XEP-0115: Entity Capabilities
    else if (tag == capsTag) {
      return CapsStanza.fromXML(node);
    }
    // XEP-0215: External Service Discovery
    else if (tag == extDiscoServicesTag) {
      return ExtDiscoServices.fromXML(node);
    }
    // XEP-0153: vCard-Based Avatars
    else if (tag == vcardUpdateTag) {
      return VCardUpdateStanza.fromXML(node);
    }
    // XEP-0012: Last Activity
    else if (tag == lastActivityTag) {
      return LastActivityStanza.fromXML(node);
    }
    // XEP-0071: XHTML-IM
    else if (tag == xhtmlImTag) {
      return XhtmlIm.fromXML(node);
    }
    // XEP-0444: Message Reactions
    else if (tag == reactionsTag) {
      return ReactionsStanza.fromXML(node);
    }
    // XEP-0191: Blocking Command
    else if (tag == blocklistTag) {
      return Blocklist.fromXML(node);
    } else if (tag == blockTag) {
      return Block.fromXML(node);
    } else if (tag == unblockTag) {
      return Unblock.fromXML(node);
    }
    // XEP-0224: Attention
    else if (tag == attentionTag) {
      return AttentionStanza.fromXML(node);
    }
    // XEP-0319: Last User Interaction (Idle)
    else if (tag == idleTag) {
      return IdleStanza.fromXML(node);
    }
    // XEP-0425: Message Moderation
    else if (tag == moderateTag) {
      return ModerateRequest.fromXML(node);
    } else if (tag == moderatedTag) {
      return ModeratedStanza.fromXML(node);
    }
    // XEP-0490: Message Displayed Synchronization
    else if (tag == mdsDisplayedTag) {
      return MdsDisplayed.fromXML(node);
    }
    // XEP-0384: OMEMO Encryption
    else if (_isOmemoTag(tag, 'devices')) {
      return OmemoDeviceListStanza.fromXML(node);
    } else if (_isOmemoTag(tag, 'bundle')) {
      return OmemoBundleStanza.fromXML(node);
    } else if (_isOmemoTag(tag, 'encrypted')) {
      return OmemoEncryptedStanza.fromXML(node);
    } else {
      throw WhixpInternalException.stanzaNotFound(
        node.localName,
        WhixpUtils.generateNamespacedElement(node),
      );
    }
  }

  /// 检查tag是否是MAM相关的tag（支持MAM 1.0和MAM 2.0）
  /// 
  /// [tag] 格式为 "{namespace}name"，例如 "{urn:xmpp:mam:1}result"
  /// [elementName] 是元素名称，例如 "result", "query", "fin", "metadata"
  static bool _isMamTag(String tag, String elementName) {
    // 检查tag是否匹配MAM命名空间（1.0或2.0）和指定的元素名称
    return tag.startsWith('{urn:xmpp:mam:') &&
           tag.endsWith('}$elementName');
  }

  /// 检查tag是否是OMEMO相关的tag（支持OMEMO 2.0和legacy）
  ///
  /// [tag] 格式为 "{namespace}name"
  /// [elementName] 是元素名称，例如 "devices", "bundle", "encrypted"
  static bool _isOmemoTag(String tag, String elementName) {
    // OMEMO 2.0: urn:xmpp:omemo:2
    // Legacy: eu.siacs.conversations.axolotl
    return (tag.startsWith('{urn:xmpp:omemo:') ||
            tag.startsWith('{eu.siacs.conversations.axolotl')) &&
           tag.endsWith('}$elementName');
  }
}

/// This class is the base for all message stanza types.
abstract class MessageStanza extends Stanza {
  const MessageStanza();

  /// Returns the XML tag associated with the [IQStanza] object.
  ///
  /// This tag represents the name of the XML element for the IQ stanza.
  ///
  /// Saves the tag in the given format "{namespace}name".
  String get tag;
}

/// This class is the base for all presence stanza types.
abstract class PresenceStanza extends Stanza {
  /// Returns the XML tag associated with the [IQStanza] object.
  ///
  /// This tag represents the name of the XML element for the IQ stanza.
  ///
  /// Saves the tag in the given format "{namespace}name".
  String get tag;
}

/// This class is the base for all IQ stanza types.
/// IQ stanzas are used to request, query, or command data from a server.
abstract class IQStanza extends Stanza {
  const IQStanza();

  /// Returns the namespace associated with the [IQStanza] object.
  ///
  /// The namespace is a unique identifier for the XML schema used in the
  /// stanza.
  String get namespace;

  /// Returns the XML tag associated with the [IQStanza] object.
  ///
  /// This tag represents the name of the XML element for the IQ stanza.
  ///
  /// Saves the tag in the given format "{namespace}name".
  String get tag;
}
