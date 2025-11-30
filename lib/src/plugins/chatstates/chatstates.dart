/// Chat State Notifications (XEP-0085)
///
/// This extension provides a mechanism for communicating the status of a
/// user in a chat session, including whether a user is composing a message,
/// has paused composing, is actively engaged in the conversation, etc.
///
/// ### Example usage:
/// ```dart
/// // Send composing notification
/// final message = Message()
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..makeChatState(ChatStateType.composing);
///
/// // Send active notification
/// final message = Message()
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..makeChatState(ChatStateType.active);
/// ```
///
/// See https://xmpp.org/extensions/xep-0085.html
library;

import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// Chat state types as defined in XEP-0085.
enum ChatStateType {
  /// User is actively participating in the chat session.
  active,

  /// User is composing a message.
  composing,

  /// User was composing but stopped for a while.
  paused,

  /// User has not interacted with the chat session for a while.
  inactive,

  /// User has ended the chat session.
  gone,
}

/// Extension on [Message] for XEP-0085 Chat State Notifications.
extension ChatStates on Message {
  /// Adds a chat state element to the message.
  ///
  /// [state] is the chat state to indicate.
  ///
  /// ### Example:
  /// ```xml
  /// <message to='user@example.com' type='chat'>
  ///   <composing xmlns='http://jabber.org/protocol/chatstates'/>
  /// </message>
  /// ```
  Message makeChatState(ChatStateType state) {
    addPayload(_ChatStateStanza(state));
    return this;
  }

  /// Convenience method to add 'active' chat state.
  Message get makeActive => makeChatState(ChatStateType.active);

  /// Convenience method to add 'composing' chat state.
  Message get makeComposing => makeChatState(ChatStateType.composing);

  /// Convenience method to add 'paused' chat state.
  Message get makePaused => makeChatState(ChatStateType.paused);

  /// Convenience method to add 'inactive' chat state.
  Message get makeInactive => makeChatState(ChatStateType.inactive);

  /// Convenience method to add 'gone' chat state.
  Message get makeGone => makeChatState(ChatStateType.gone);
}

/// Utility class for parsing chat state elements from XML.
class ChatStateParser {
  const ChatStateParser();

  static const _chatStateNames = ['active', 'composing', 'paused', 'inactive', 'gone'];

  /// Extracts the chat state from a message element.
  ///
  /// Returns null if no chat state is present.
  static ChatStateType? extractChatState(xml.XmlElement element) {
    for (final child in element.children.whereType<xml.XmlElement>()) {
      if (_chatStateNames.contains(child.localName) &&
          child.getAttribute('xmlns') == WhixpUtils.getNamespace('CHATSTATES')) {
        switch (child.localName) {
          case 'active':
            return ChatStateType.active;
          case 'composing':
            return ChatStateType.composing;
          case 'paused':
            return ChatStateType.paused;
          case 'inactive':
            return ChatStateType.inactive;
          case 'gone':
            return ChatStateType.gone;
        }
      }
    }
    return null;
  }

  /// Checks if a message contains a chat state notification.
  static bool hasChatState(xml.XmlElement element) {
    return extractChatState(element) != null;
  }
}
