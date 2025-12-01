import 'dart:async';

import 'package:synchronized/extension.dart';

import 'package:whixp/src/exception.dart';
import 'package:whixp/src/handler/handler.dart';
import 'package:whixp/src/log/log.dart';
import 'package:whixp/src/stanza/error.dart';
import 'package:whixp/src/stanza/mixins.dart';
import 'package:whixp/src/stanza/node.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/transport.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

/// IQ stanzas, or info/query stanzas, are XMPP's method of requesting and
/// modifying information, similar to HTTP's GET and POST methods.
///
/// Each __<iq>__ stanza must have an 'id' value which associates the stanza
/// with the response stanza. XMPP entities must always be given a response
/// IQ stanza with a type of 'result' after sending a stanza 'get' or 'set'.
///
/// Must use cases for IQ stanzas will involve adding a <query> element whose
/// namespace indicates the type of information desired. However, some custom
/// XMPP applications use IQ stanzas as a carrier stanza for an
/// application-specific protocol instead.
///
/// ### Example:
/// ```xml
/// <iq to="vsevex@localhost" type="get" id="412415323632">
///   <query xmlns="http://jabber.org/protocol/disco#items" />
/// </iq>
///
/// <iq type='set' id='bind_1'>
///   <bind xmlns='urn:ietf:params:xml:ns:xmpp-bind'/>
/// </iq>
/// ```
///
/// For more information on "id" and "type" please refer to [XML stanzas](https://xmpp.org/rfcs/rfc3920.html#stanzas)
class IQ extends Stanza with Attributes {
  static const String _name = 'iq';

  /// Constructs an IQ stanza.
  IQ({bool generateID = false}) {
    if (generateID) id = WhixpUtils.generateUniqueID();
    _handlerID = WhixpUtils.generateUniqueID('handler');
  }

  /// `Error` stanza associated with this IQ stanza, if any.
  ErrorStanza? error;

  /// Payload of the IQ stanza.
  Stanza? payload;

  /// Any other XML node associated with this IQ stanza.
  Node? any;

  String? _handlerID;

  /// Constructs an IQ stanza from a string representation.
  ///
  /// Throws [WhixpInternalException] if the input XML is invalid.
  factory IQ.fromString(String stanza) {
    try {
      final root = xml.XmlDocument.parse(stanza).rootElement;

      return IQ.fromXML(root);
    } catch (_) {
      throw WhixpInternalException.invalidXML();
    }
  }

  /// Constructs an IQ stanza from an XML element node.
  ///
  /// Throws [WhixpInternalException] if the provided XML node is invalid.
  factory IQ.fromXML(xml.XmlElement node) {
    if (node.localName != _name) {
      throw WhixpInternalException.invalidNode(node.localName, _name);
    }

    final iq = IQ();
    iq.loadAttributes(node);

    for (final child in node.children.whereType<xml.XmlElement>()) {
      switch (child.localName) {
        case 'error':
          iq.error = ErrorStanza.fromXML(child);
        default:
          try {
            final tag = WhixpUtils.generateNamespacedElement(child);

            iq.payload = Stanza.payloadFromXML(tag, child);
          } on WhixpException catch (exception) {
            iq.any = Node.fromXML(child);
            Log.instance.warning(exception.message);
          }
      }
    }

    return iq;
  }

  /// Converts the IQ stanza to its XML representation.
  @override
  xml.XmlElement toXML() {
    final dictionary = attributeHash;
    final builder = WhixpUtils.makeGenerator();

    builder.element(_name, attributes: dictionary);
    final root = builder.buildDocument().rootElement;

    if (payload != null) root.children.add(payload!.toXML().copy());
    if (error != null) root.children.add(error!.toXML().copy());
    if (any != null) root.children.add(any!.toXML().copy());

    return root;
  }

  /// Sends an IQ stanza over the XML stream.
  ///
  /// A callback handler can be provided that will be executed when the IQ
  /// stanza's result reply is received.
  ///
  /// Returns a [FutureOr] which result will be set to the result IQ if it is
  /// of type 'get' or 'set' (when it is received), or a [Future] with the
  /// result set to null if it has another type.
  ///
  /// You can set the return of the callback return type you have provided or
  /// just avoid this.
  FutureOr<IQ> send<T>({
    /// Sync or async callback function which accepts the incoming "result"
    /// iq stanza.
    FutureOr<T> Function(IQ iq)? callback,

    /// Callback to be triggered when there is a failure occured.
    ///
    /// It is handy way of handling the failure, 'cause the [Completer] can not
    /// handle the uncaught exceptions.
    FutureOr<void> Function(ErrorStanza error)? failureCallback,

    /// Whenever there is a timeout, this callback method will be called.
    FutureOr<void> Function()? timeoutCallback,

    /// The length of time (in seconds) to wait for a response before the
    /// [timeoutCallback] is called, instead of the sync callback. Defaults to
    /// `10` seconds.
    int timeout = 5,
  }) async {
    // 使用单一 Completer 避免竞态条件
    final resultCompleter = Completer<IQ>();
    // 标记是否已处理（原子状态）
    var isHandled = false;

    Handler? handler;

    // callbackTimeout 必须在 successCallback 之前声明，因为 successCallback 中会引用它
    void callbackTimeout() {
      // 防止竞态：如果已处理则跳过
      if (isHandled || resultCompleter.isCompleted) return;
      isHandled = true;

      // 移除 handler
      Transport.instance().removeHandler(_handlerID!);

      // 执行超时回调
      if (timeoutCallback != null) {
        try {
          timeoutCallback.call();
        } catch (e) {
          Log.instance.error('IQ timeoutCallback error: $e');
        }
      }

      // 用超时异常完成 Completer
      if (!resultCompleter.isCompleted) {
        resultCompleter.completeError(StanzaException.timeout(this));
      }
    }

    Future<void> successCallback(IQ iq) async {
      // 防止竞态：如果已处理则跳过
      if (isHandled || resultCompleter.isCompleted) return;
      isHandled = true;

      final responseType = iq.type;

      // 先取消超时调度，避免竞态
      Transport.instance().cancelSchedule(_handlerID!);
      // 移除 handler，避免重复触发
      Transport.instance().removeHandler(_handlerID!);

      if (responseType == 'result') {
        resultCompleter.complete(iq);
        // 执行成功回调
        if (callback != null) {
          try {
            await callback.call(iq);
          } catch (e) {
            Log.instance.error('IQ callback error: $e');
          }
        }
      } else if (responseType == 'error') {
        resultCompleter.complete(iq);
        // 执行失败回调
        if (failureCallback != null && iq.error != null) {
          try {
            await failureCallback.call(iq.error!);
          } catch (e) {
            Log.instance.error('IQ failureCallback error: $e');
          }
        }
      } else {
        // 非 result/error 类型，重新注册 handler 等待正确响应
        isHandled = false; // 重置状态
        handler = Handler(
          _handlerID!,
          (stanza) => Future.microtask(() => successCallback(stanza as IQ)),
        )..id(id!);

        Transport.instance()
          ..registerHandler(handler!)
          ..schedule(handler!.name, callbackTimeout, seconds: timeout);
      }
    }

    if (<String>{'get', 'set'}.contains(type)) {
      handler = Handler(
        _handlerID!,
        (iq) => Future.microtask(() => successCallback(iq as IQ)),
      )..id(id!);

      Transport.instance()
        ..registerHandler(handler!)
        ..schedule(handler!.name, callbackTimeout, seconds: timeout);
    }
    Transport.instance().send(this);

    return synchronized(() => resultCompleter.future);
  }

  /// Sets an error for this IQ stanza.
  void makeError(ErrorStanza error) {
    type = 'error';
    this.error = error;
  }

  /// Returns the name of the IQ stanza.
  @override
  String get name => _name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IQ &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          id == other.id &&
          payload == other.payload &&
          error == other.error &&
          any == other.any;

  @override
  int get hashCode =>
      type.hashCode ^
      id.hashCode ^
      payload.hashCode ^
      error.hashCode ^
      any.hashCode;
}
