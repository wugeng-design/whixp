import 'package:whixp/src/_static.dart';
import 'package:whixp/src/handler/handler.dart';
import 'package:whixp/src/stanza/mixins.dart';
import 'package:whixp/src/transport.dart';
import 'package:whixp/whixp.dart';

/// A router for handling incoming packets by matching them with registered
/// handlers.
class Router {
  const Router();

  /// List of registered handlers for routing packets.
  static final _handlers = <Handler>[];

  /// Routes the incoming [packet] by matching it with registered handlers.
  ///
  /// If a matching handler is found, the packet is processed accordingly.
  ///
  /// If no matching handler is found, it checks if the packet is an IQ stanza
  /// with 'get' or 'set' type, and responds with a `feature-not-implemented`
  /// error if necessary.
  static void route(Packet packet) {
    if (_match(packet)) {
      return;
    }

    if (packet is IQ && [iqTypeGet, iqTypeSet].contains(packet.type)) {
      return _notImplemented(packet);
    }
  }

  /// Adds a [handler] to the list of registered handlers.
  ///
  /// P2-2 修复：在添加时调用 notifyRegistered 回调
  static void addHandler(Handler handler) {
    final found = _handlers.indexWhere((hndlr) => hndlr.name == handler.name);
    if (found == -1) {
      _handlers.add(handler);
      // P2-2 修复：触发注册回调
      handler.notifyRegistered();
      return;
    }
    // 替换已存在的 handler 时，先触发旧 handler 的注销回调
    final oldHandler = _handlers[found];
    oldHandler.notifyUnregistered();
    _handlers[found] = handler;
    // P2-2 修复：触发新 handler 的注册回调
    handler.notifyRegistered();
  }

  /// Removes a [handler] from the registered handlers list.
  ///
  /// P2-2 修复：在移除时调用 notifyUnregistered 回调
  static void removeHandler(String name) {
    final index = _handlers.indexWhere((handler) => handler.name == name);
    if (index != -1) {
      final handler = _handlers[index];
      // P2-2 修复：触发注销回调
      handler.notifyUnregistered();
      _handlers.removeAt(index);
    }
  }

  /// Clears all registered route handlers.
  ///
  /// P2-2 修复：清除前触发所有 handler 的注销回调
  static void clearHandlers() {
    for (final handler in _handlers) {
      handler.notifyUnregistered();
    }
    _handlers.clear();
  }

  /// Matches the incoming [packet] with registered handlers.
  ///
  /// Returns `true` if at least one matching handler is found, otherwise `false`.
  ///
  /// Note: All matching handlers will be called, not just the first one.
  /// This allows both internal handlers (like IQ.send callbacks) and
  /// external event handlers to receive the same packet.
  ///
  /// Note: We iterate over a copy of the handlers list to avoid concurrent
  /// modification errors when a handler callback removes itself from the list.
  static bool _match(Packet packet) {
    bool anyMatched = false;
    // Create a copy to avoid concurrent modification during iteration
    final handlersCopy = List<Handler>.from(_handlers);
    for (final handler in handlersCopy) {
      final match = handler.match(packet);
      if (match) anyMatched = true;
    }
    return anyMatched;
  }

  /// Sends a feature-not-implemented error response for the unhandled [iq].
  static void _notImplemented(IQ iq) {
    final error = ErrorStanza();
    error.code = 501;
    error.type = errorCancel;
    error.reason = 'feature-not-implemented';
    iq.makeError(error);
    Transport.instance().send(iq);
  }
}
