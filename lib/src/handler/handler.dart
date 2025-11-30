import 'dart:async';

import 'package:whixp/src/handler/matcher.dart';
import 'package:whixp/src/stanza/mixins.dart';
import 'package:whixp/src/utils/utils.dart';

/// P2-2: Handler 生命周期回调类型定义
typedef HandlerLifecycleCallback = FutureOr<void> Function();

/// A handler for processing packets based on various matching criteria.
class Handler {
  /// Constructs a handler with a [name] and a [callback] function.
  ///
  /// P2-2 修复：添加可选的生命周期回调
  /// [onRegister] 当 Handler 被注册时调用
  /// [onUnregister] 当 Handler 被移除时调用
  Handler(
    this.name,
    this.callback, {
    this.onRegister,
    this.onUnregister,
  });

  /// The name of the handler.
  final String name;

  /// The callback function to be executed when a packet matches the handler's
  /// criteria.
  final FutureOr<void> Function(Packet packet) callback;

  /// P2-2 修复：注册时的回调
  final HandlerLifecycleCallback? onRegister;

  /// P2-2 修复：注销时的回调
  final HandlerLifecycleCallback? onUnregister;

  /// List of matchers added to the handler.
  final _matchers = <Matcher>[];

  /// P2-2 修复：是否已注册
  bool _isRegistered = false;

  /// P2-2 修复：获取是否已注册
  bool get isRegistered => _isRegistered;

  /// Adds a matcher to the handler.
  void addMatcher(Matcher matcher) => _matchers.add(matcher);

  /// P2-2 修复：触发注册回调
  FutureOr<void> notifyRegistered() async {
    _isRegistered = true;
    await onRegister?.call();
  }

  /// P2-2 修复：触发注销回调
  FutureOr<void> notifyUnregistered() async {
    _isRegistered = false;
    await onUnregister?.call();
  }

  /// Matches the incoming packet against the registered matchers.
  ///
  /// If a match is found, the associated callback function is executed. Returns
  /// `true` if a match is found, otherwise `false`.
  bool match(Packet packet) {
    for (final matcher in _matchers) {
      if (matcher.match(packet)) {
        callback.call(packet);
        return true;
      }
    }

    return false;
  }

  /// Adds a matcher that matches packets with a specific [name].
  void packet(String name) => addMatcher(NameMatcher(name));

  /// Adds a matcher that contains both success and failure stanza name(s).
  void sf(Tuple2<String, String> sf) =>
      addMatcher(SuccessAndFailureMatcher(sf));

  /// Adds a matcher that matches packets with a specific IQ [id].
  void id(String id) => addMatcher(IQIDMatcher(id));

  void descendant(String descendants) =>
      addMatcher(DescendantMatcher(descendants));

  /// Adds a matcher that matches packets based on their stanza [types].
  void stanzaType(List<String> types) =>
      addMatcher(NamespaceTypeMatcher(types));

  /// Adds a matcher that matches IQ packets based on their [namespaces].
  void iqNamespaces(List<String> namespaces) => addMatcher(
        NamespaceIQMatcher(
          namespaces.map((namespace) => namespace.toLowerCase()).toList(),
        ),
      );

  @override
  String toString() => 'Handler(name: $name, isRegistered: $_isRegistered)';
}
