import 'dart:math' as math;

import 'package:whixp/src/_static.dart';
import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/log/log.dart';
import 'package:whixp/src/plugins/features.dart';
import 'package:whixp/src/stanza/iq.dart';
import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/mixins.dart';
import 'package:whixp/src/stanza/presence.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/transport.dart';

final int _seq = math.pow(2, 32) as int;

class Session {
  Session(this.features);

  JabberID? bindJID;
  SMState? state;
  bool enabledOut = false;
  final StreamFeatures features;

  Future<bool> bind() async {
    final resource = Transport.instance().boundJID?.resource;
    Bind bind = const Bind();
    if (resource?.isNotEmpty ?? false) bind = Bind(resource: resource);

    final iq = IQ(generateID: true);
    iq.type = iqTypeSet;
    iq.payload = bind;

    final result = await iq.send();
    if (result.payload != null && result.error == null) {
      bindJID = JabberID((result.payload! as Bind).jid);
      if (!features.doesStreamManagement) {
        Transport.instance().emit('startSession');
      }
    } else {
      Log.instance.warning('IQ bind result is missing');
    }
    return false;
  }

  Future<bool> resume(
    String? fullJID, {
    required void Function() onResumeDone,
    required Future<bool> Function() onResumeFailed,
  }) async {
    Log.instance.info('══════════════════════════════════════════════════════');
    Log.instance.info('[SM] Stream Resume 尝试开始 | fullJID=$fullJID');

    if (fullJID?.isEmpty ?? true) {
      Log.instance.warning('[SM] ❌ Resume 跳过: fullJID 为空');
      return false;
    }
    if (!features.doesStreamManagement) {
      Log.instance.warning('[SM] ❌ Resume 跳过: 服务器不支持 Stream Management');
      return false;
    }

    Transport.instance()
        .callbacksBeforeStanzaSend
        .add((stanza) async => _handleOutgoing(fullJID, stanza as Stanza));

    state = await StreamManagement.getSMStateFromLocal(fullJID);
    if (state == null) {
      Log.instance.warning('[SM] ❌ Resume 跳过: 本地无 SMState (首次连接或已清除)');
      Log.instance.info('[SM] → 回退到正常流程 (enableStreamManagement)');
      return onResumeFailed.call();
    }

    Log.instance.info('[SM] ✓ 找到本地 SMState:');
    Log.instance.info('[SM]   - id (previd): ${state?.id}');
    Log.instance.info('[SM]   - handled (h): ${state?.handled}');
    Log.instance.info('[SM]   - sequence: ${state?.sequence}');
    Log.instance.info('[SM]   - lastAck: ${state?.lastAck}');

    final resume = SMResume(h: state?.handled, previd: state?.id);
    Log.instance.info('[SM] → 发送 <resume h="${state?.handled}" previd="${state?.id}"/>');

    final result = await Transport.instance().sendAwait<SMResumed, SMFailed>(
      'SM Resume Handler',
      resume,
      'sm:resumed',
      failurePacket: 'sm:failed',
    );

    if (result != null) {
      if (result is SMFailed) {
        Log.instance.warning('[SM] ❌ Resume 失败! 服务器返回 <failed/>');
        Log.instance.warning('[SM]   原因: ${result.cause?.content ?? "未知"}');
        Log.instance.info('[SM] → 回退到正常流程 (enableStreamManagement)');
        Log.instance.info('══════════════════════════════════════════════════════');
        // 🔧 修复：服务器返回 failed 时也需要回退到正常认证流程
        return await onResumeFailed.call();
      } else if (result is SMResumed) {
        Log.instance.info('[SM] ✅✅✅ Resume 成功! 服务器返回 <resumed/>');
        Log.instance.info('[SM]   服务器 h=${result.h}');
        Log.instance.info('[SM]   ⚡ 跳过 SASL/Bind，直接恢复会话!');

        // 🔧 处理服务器返回的 h 值，确认已收到的消息并重发未确认的
        await _handleResumedAck(fullJID, result.h);

        Log.instance.info('══════════════════════════════════════════════════════');
        onResumeDone.call();
        Transport.instance().emit('startSession');
      }
      return false;
    } else {
      Log.instance.warning('[SM] ❌ Resume 超时或无响应');
      Log.instance.info('[SM] → 回退到正常流程 (enableStreamManagement)');
      return await onResumeFailed.call();
    }
  }

  Future<bool> enableStreamManagement(
    Future<void> Function(Packet packet) onEnabled,
  ) async {
    Log.instance.info('[SM] enableStreamManagement() - 正常流程 (非 Resume)');

    if (!features.doesStreamManagement) {
      Log.instance.warning('[SM] ❌ 服务器不支持 Stream Management');
      return false;
    }

    const enable = SMEnable(resume: true);
    if (bindJID == null) {
      Log.instance.info('[SM] → 先执行 bind()...');
      await bind.call();
    }

    Log.instance.info('[SM] → 发送 <enable resume="true"/>');
    final result = await Transport.instance().sendAwait<SMEnabled, SMFailed>(
      'SM Enable Handler',
      enable,
      'sm:enabled',
      failurePacket: 'sm:failed',
    );

    if (result != null) {
      if (result is SMEnabled) {
        Log.instance.info('[SM] ✓ Stream Management 已启用');
        Log.instance.info('[SM]   - session id: ${result.id}');
        Log.instance.info('[SM]   - resume: ${result.resume}');
        Log.instance.info('[SM]   - max: ${result.max}');
      }
      await onEnabled.call(result);
      state = state?.copyWith(handled: 0);

      Log.instance.info('[SM] → 触发 startSession');
      Log.instance.info('══════════════════════════════════════════════════════');
      Transport.instance().emit('startSession');
    } else {
      Log.instance.warning('[SM] ❌ enableStreamManagement 无响应');
    }

    return false;
  }

  void sendAnswer() {
    final answer = SMAnswer(h: state?.handled ?? 0);
    return Transport.instance().send(answer);
  }

  void request() {
    Log.instance.warning('Requesting Ack');
    const request = SMRequest();
    return Transport.instance().send(request);
  }

  Future<void> handleAnswer(Packet packet, String? full) async {
    if (packet is! SMAnswer) return;
    if (packet.h == state?.lastAck) return;
    if (full?.isEmpty ?? true) return;

    int numAcked = ((packet.h ?? 0) - (state?.lastAck ?? 0)) % _seq;
    final unackeds = StreamManagement.unackeds;
    if (unackeds == null) {
      state = state?.copyWith(lastAck: packet.h);
      return saveSMState(full, state);
    }

    Log.instance.warning(
      'Acked: ${packet.h}, Last acked: ${state?.lastAck}, Unacked: ${unackeds.length}, Num acked: $numAcked, Remaining: ${unackeds.length - numAcked}',
    );

    if ((numAcked > unackeds.length) || numAcked < 0) {
      Log.instance.error(
        'Inconsistent sequence numbers from the server, ignoring and replacing ours with them',
      );
      numAcked = unackeds.length;
    }
    int sequence = state?.sequence ?? 1;
    for (int i = 0; i < numAcked; i++) {
      /// Pop and update sequence number
      final unacked = StreamManagement.popFromUnackeds();
      if (unacked?.isEmpty ?? true) return;
      sequence = sequence - 1;

      try {
        final raw = unacked!;
        late Stanza stanza;
        if (raw.startsWith('<message')) {
          stanza = Message.fromString(raw);
        } else if (raw.startsWith('<iq')) {
          stanza = IQ.fromString(raw);
        } else if (raw.startsWith('<presence')) {
          stanza = Presence.fromString(raw);
        } else {
          return Transport.instance().emit<String>('ackedRaw', data: raw);
        }

        Transport.instance().emit<Stanza>('ackedStanza', data: stanza);
      } catch (_) {
        Transport.instance().emit<String>('ackedRaw', data: unacked);
      }
    }

    state = state?.copyWith(lastAck: packet.h, sequence: sequence);
    await saveSMState(full, state);
  }

  /// 🔧 处理 Resume 成功后服务器返回的 h 值
  ///
  /// 根据 XEP-0198：
  /// - 服务器返回的 h 表示已收到的 stanza 数量
  /// - 客户端需要确认哪些消息已被服务器收到
  /// - 未被确认的消息需要重发
  Future<void> _handleResumedAck(String? fullJID, int? serverH) async {
    if (fullJID?.isEmpty ?? true) return;
    if (serverH == null) return;

    final lastAck = state?.lastAck ?? 0;
    final unackeds = StreamManagement.unackeds;

    if (unackeds == null || unackeds.isEmpty) {
      Log.instance.info('[SM] Resume ACK: 无未确认消息');
      state = state?.copyWith(lastAck: serverH);
      await saveSMState(fullJID, state);
      return;
    }

    // 计算服务器已确认的消息数量
    int numAcked = (serverH - lastAck) % _seq;

    Log.instance.info(
      '[SM] Resume ACK: 服务器h=$serverH, 本地lastAck=$lastAck, '
      '未确认队列=${unackeds.length}, 已确认=$numAcked',
    );

    if (numAcked < 0 || numAcked > unackeds.length) {
      Log.instance.warning('[SM] Resume ACK: h 值不一致，重置为队列长度');
      numAcked = unackeds.length;
    }

    // 从 unacked 队列中移除已确认的消息
    int sequence = state?.sequence ?? 1;
    for (int i = 0; i < numAcked; i++) {
      final unacked = StreamManagement.popFromUnackeds();
      if (unacked?.isEmpty ?? true) break;
      sequence = sequence - 1;
      Log.instance.info('[SM] Resume ACK: 确认消息 #${i + 1}');
    }

    // 更新状态
    state = state?.copyWith(lastAck: serverH, sequence: sequence);
    await saveSMState(fullJID, state);

    // 重发未被确认的消息
    final remaining = StreamManagement.unackeds;
    if (remaining != null && remaining.isNotEmpty) {
      Log.instance.info('[SM] Resume: 重发 ${remaining.length} 条未确认消息');
      for (final raw in remaining.values) {
        if (raw.isEmpty) continue;
        try {
          Transport.instance().sendRaw(raw);
          Log.instance.info('[SM] Resume: 重发消息完成');
        } catch (e) {
          Log.instance.error('[SM] Resume: 重发消息失败: $e');
        }
      }
    }
  }

  Future<Stanza> _handleOutgoing(String? fullJID, Stanza stanza) async {
    if (!enabledOut) return stanza;
    if (fullJID?.isEmpty ?? true) return stanza;

    if (stanza is Message || stanza is IQ || stanza is Presence) {
      final sequence = ((state?.sequence ?? 0) + 1) % _seq;
      state = state?.copyWith(sequence: sequence);
      await StreamManagement.saveUnackedToLocal(sequence, stanza);
      await saveSMState(fullJID, state);
      request();
    }

    return stanza;
  }

  Future<int?> increaseInbound(String? full) async {
    if (full?.isEmpty ?? true) return null;
    final handled = ((state?.handled ?? 0) + 1) % _seq;

    await saveSMState(full, state?.copyWith(handled: handled));

    return handled;
  }

  Future<void> saveSMState(String? fullJID, SMState? state) async {
    if ((fullJID?.isEmpty ?? true) || state == null) return;
    this.state = state;
    await StreamManagement.saveSMStateToLocal(fullJID!, state);
  }

  /// Clears state whenever the session ends.
  void clearSession() {
    bindJID = null;
    state = null;
    enabledOut = false;
  }

  bool get isSessionOpen => bindJID != null;
}

// Holds Stream Management information.
class SMState {
  final String id;
  final int sequence;
  final int handled;
  final int lastAck;

  const SMState(this.id, this.sequence, this.handled, this.lastAck);

  Map<String, dynamic> toJson() => {
        'id': id,
        'sequence': sequence,
        'handled': handled,
        'last_ack': lastAck,
      };

  SMState copyWith({String? id, int? sequence, int? handled, int? lastAck}) =>
      SMState(
        id ?? this.id,
        sequence ?? this.sequence,
        handled ?? this.handled,
        lastAck ?? this.lastAck,
      );

  factory SMState.fromJson(Map<String, dynamic> json) => SMState(
        json['id'] as String,
        json['sequence'] as int,
        json['handled'] as int,
        json['last_ack'] as int,
      );
}
