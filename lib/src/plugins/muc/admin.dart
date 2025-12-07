part of 'muc.dart';

/// P2-3: MUC 权限验证结果
class MucPermissionResult {
  const MucPermissionResult({
    required this.allowed,
    this.reason,
  });

  /// 操作是否被允许
  final bool allowed;

  /// 如果不允许，说明原因
  final String? reason;

  /// 允许的结果
  static const allowed_ = MucPermissionResult(allowed: true);

  /// 创建拒绝结果
  factory MucPermissionResult.denied(String reason) =>
      MucPermissionResult(allowed: false, reason: reason);
}

/// P2-3: MUC 权限验证器
///
/// 根据 XEP-0045 规范验证 MUC 操作权限
class MucPermissionValidator {
  /// Affiliation 权限等级 (数字越大权限越高)
  static const Map<MucAffiliation, int> _affiliationLevel = {
    MucAffiliation.owner: 4,
    MucAffiliation.admin: 3,
    MucAffiliation.member: 2,
    MucAffiliation.none: 1,
    MucAffiliation.outcast: 0,
  };

  /// Role 权限等级 (数字越大权限越高)
  static const Map<MucRole, int> _roleLevel = {
    MucRole.moderator: 3,
    MucRole.participant: 2,
    MucRole.visitor: 1,
    MucRole.none: 0,
  };

  /// P2-3: 验证是否可以踢出用户
  ///
  /// 只有 moderator 或更高权限可以踢人
  /// 不能踢出比自己权限高或相同的用户
  static MucPermissionResult canKick({
    required MucAffiliation callerAffiliation,
    required MucRole callerRole,
    required MucAffiliation targetAffiliation,
    required MucRole targetRole,
  }) {
    // 检查 role 权限：只有 moderator 可以踢人
    if (_roleLevel[callerRole]! < _roleLevel[MucRole.moderator]!) {
      return MucPermissionResult.denied(
        'P2-3: 需要 moderator 权限才能踢出用户',
      );
    }

    // 检查 affiliation：不能踢出比自己 affiliation 高或相同的用户
    if (_affiliationLevel[targetAffiliation]! >= _affiliationLevel[callerAffiliation]!) {
      return MucPermissionResult.denied(
        'P2-3: 不能踢出 affiliation 等于或高于自己的用户',
      );
    }

    return MucPermissionResult.allowed_;
  }

  /// P2-3: 验证是否可以封禁用户
  ///
  /// 只有 admin 或 owner 可以封禁
  /// 不能封禁比自己权限高或相同的用户
  static MucPermissionResult canBan({
    required MucAffiliation callerAffiliation,
    required MucAffiliation targetAffiliation,
  }) {
    // 检查 affiliation：只有 admin 或 owner 可以封禁
    if (_affiliationLevel[callerAffiliation]! < _affiliationLevel[MucAffiliation.admin]!) {
      return MucPermissionResult.denied(
        'P2-3: 需要 admin 或 owner 权限才能封禁用户',
      );
    }

    // 不能封禁权限相同或更高的用户
    if (_affiliationLevel[targetAffiliation]! >= _affiliationLevel[callerAffiliation]!) {
      return MucPermissionResult.denied(
        'P2-3: 不能封禁 affiliation 等于或高于自己的用户',
      );
    }

    return MucPermissionResult.allowed_;
  }

  /// P2-3: 验证是否可以修改用户 affiliation
  ///
  /// owner 可以设置任何 affiliation
  /// admin 只能设置 member/none/outcast，且不能操作 owner/admin
  static MucPermissionResult canChangeAffiliation({
    required MucAffiliation callerAffiliation,
    required MucAffiliation targetCurrentAffiliation,
    required MucAffiliation newAffiliation,
  }) {
    // 必须至少是 admin
    if (_affiliationLevel[callerAffiliation]! < _affiliationLevel[MucAffiliation.admin]!) {
      return MucPermissionResult.denied(
        'P2-3: 需要 admin 或 owner 权限才能修改 affiliation',
      );
    }

    // admin 不能操作 owner 或其他 admin
    if (callerAffiliation == MucAffiliation.admin) {
      if (_affiliationLevel[targetCurrentAffiliation]! >= _affiliationLevel[MucAffiliation.admin]!) {
        return MucPermissionResult.denied(
          'P2-3: admin 不能修改 owner 或其他 admin 的 affiliation',
        );
      }
      // admin 不能将用户提升为 admin 或 owner
      if (_affiliationLevel[newAffiliation]! >= _affiliationLevel[MucAffiliation.admin]!) {
        return MucPermissionResult.denied(
          'P2-3: admin 不能将用户提升为 admin 或 owner',
        );
      }
    }

    return MucPermissionResult.allowed_;
  }

  /// P2-3: 验证是否可以修改用户 role
  ///
  /// moderator 可以修改 participant/visitor 的 role
  /// 不能修改 affiliation 比自己高的用户的 role
  static MucPermissionResult canChangeRole({
    required MucAffiliation callerAffiliation,
    required MucRole callerRole,
    required MucAffiliation targetAffiliation,
    required MucRole targetRole,
    required MucRole newRole,
  }) {
    // 必须至少是 moderator
    if (_roleLevel[callerRole]! < _roleLevel[MucRole.moderator]!) {
      return MucPermissionResult.denied(
        'P2-3: 需要 moderator 权限才能修改 role',
      );
    }

    // 不能操作 affiliation 比自己高的用户
    if (_affiliationLevel[targetAffiliation]! > _affiliationLevel[callerAffiliation]!) {
      return MucPermissionResult.denied(
        'P2-3: 不能修改 affiliation 高于自己的用户的 role',
      );
    }

    // moderator 不能授予其他人 moderator 权限，除非自己是 admin/owner
    if (newRole == MucRole.moderator &&
        _affiliationLevel[callerAffiliation]! < _affiliationLevel[MucAffiliation.admin]!) {
      return MucPermissionResult.denied(
        'P2-3: 需要 admin 或 owner 权限才能授予 moderator',
      );
    }

    return MucPermissionResult.allowed_;
  }

  /// P2-3: 验证是否可以销毁房间
  ///
  /// 只有 owner 可以销毁房间
  static MucPermissionResult canDestroyRoom({
    required MucAffiliation callerAffiliation,
  }) {
    if (callerAffiliation != MucAffiliation.owner) {
      return MucPermissionResult.denied(
        'P2-3: 只有 owner 可以销毁房间',
      );
    }
    return MucPermissionResult.allowed_;
  }

  /// P2-3: 验证是否可以授予发言权
  static MucPermissionResult canGrantVoice({
    required MucRole callerRole,
    required MucAffiliation callerAffiliation,
  }) {
    if (_roleLevel[callerRole]! < _roleLevel[MucRole.moderator]!) {
      return MucPermissionResult.denied(
        'P2-3: 需要 moderator 权限才能授予发言权',
      );
    }
    return MucPermissionResult.allowed_;
  }

  /// P2-3: 验证是否可以撤销发言权
  static MucPermissionResult canRevokeVoice({
    required MucRole callerRole,
    required MucAffiliation callerAffiliation,
    required MucAffiliation targetAffiliation,
  }) {
    if (_roleLevel[callerRole]! < _roleLevel[MucRole.moderator]!) {
      return MucPermissionResult.denied(
        'P2-3: 需要 moderator 权限才能撤销发言权',
      );
    }
    // 不能撤销 member 及以上 affiliation 用户的发言权
    if (_affiliationLevel[targetAffiliation]! >= _affiliationLevel[MucAffiliation.member]!) {
      return MucPermissionResult.denied(
        'P2-3: 不能撤销 member 及以上 affiliation 用户的发言权',
      );
    }
    return MucPermissionResult.allowed_;
  }
}

/// MUC Admin query for managing room members.
///
/// Used for operations like:
/// - Kicking users (set role=none)
/// - Banning users (set affiliation=outcast)
/// - Changing affiliations (admin, member, etc.)
/// - Changing roles (moderator, participant, visitor)
///
/// ### Example XML (kick):
/// ```xml
/// <iq type='set' to='room@conference.example.com'>
///   <query xmlns='http://jabber.org/protocol/muc#admin'>
///     <item nick='baduser' role='none'>
///       <reason>Kicked for spamming</reason>
///     </item>
///   </query>
/// </iq>
/// ```
class MucAdminQuery extends IQStanza {
  MucAdminQuery({required this.items});

  final List<MucItem> items;

  @override
  String get namespace => Muc.adminNamespace;

  @override
  xml.XmlElement toXML() {
    final builder = WhixpUtils.makeGenerator();

    builder.element(
      'query',
      attributes: {'xmlns': Muc.adminNamespace},
      nest: () {
        for (final item in items) {
          builder.element(
            'item',
            attributes: item.toAttributes(),
            nest: () {
              if (item.reason?.isNotEmpty ?? false) {
                builder.element('reason', nest: () => builder.text(item.reason!));
              }
            },
          );
        }
      },
    );

    return builder.buildDocument().rootElement;
  }

  /// Parses a MUC Admin Query from XML.
  ///
  /// ### Example XML:
  /// ```xml
  /// <query xmlns='http://jabber.org/protocol/muc#admin'>
  ///   <item jid='alice@example.com' affiliation='member'/>
  ///   <item jid='bob@example.com' affiliation='admin'/>
  /// </query>
  /// ```
  factory MucAdminQuery.fromXML(xml.XmlElement node) {
    final items = <MucItem>[];

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'item') {
        items.add(MucItem.fromXML(child));
      }
    }

    return MucAdminQuery(items: items);
  }

  @override
  String get name => 'query';

  @override
  String get tag => mucAdminTag;

  /// Creates an IQ stanza for kicking a user from a room.
  ///
  /// [roomJid] The JID of the room.
  /// [nick] The nickname of the user to kick.
  /// [reason] Optional reason for kicking.
  static IQ createKickIQ({
    required String roomJid,
    required String nick,
    String? reason,
  }) {
    return _buildAdminIQ(
      roomJid: roomJid,
      item: MucItem(nick: nick, role: MucRole.none, reason: reason),
    );
  }

  /// Creates an IQ stanza for banning a user from a room.
  ///
  /// [roomJid] The JID of the room.
  /// [userJid] The bare JID of the user to ban.
  /// [reason] Optional reason for banning.
  static IQ createBanIQ({
    required String roomJid,
    required String userJid,
    String? reason,
  }) {
    return _buildAdminIQ(
      roomJid: roomJid,
      item: MucItem(jid: userJid, affiliation: MucAffiliation.outcast, reason: reason),
    );
  }

  /// Creates an IQ stanza for changing a user's affiliation.
  ///
  /// [roomJid] The JID of the room.
  /// [userJid] The bare JID of the user.
  /// [affiliation] The new affiliation.
  /// [reason] Optional reason for the change.
  static IQ createChangeAffiliationIQ({
    required String roomJid,
    required String userJid,
    required MucAffiliation affiliation,
    String? reason,
  }) {
    return _buildAdminIQ(
      roomJid: roomJid,
      item: MucItem(jid: userJid, affiliation: affiliation, reason: reason),
    );
  }

  /// Creates an IQ stanza for changing a user's role.
  ///
  /// [roomJid] The JID of the room.
  /// [nick] The nickname of the user.
  /// [role] The new role.
  /// [reason] Optional reason for the change.
  static IQ createChangeRoleIQ({
    required String roomJid,
    required String nick,
    required MucRole role,
    String? reason,
  }) {
    return _buildAdminIQ(
      roomJid: roomJid,
      item: MucItem(nick: nick, role: role, reason: reason),
    );
  }

  /// Creates an IQ stanza for granting voice to a user.
  ///
  /// [roomJid] The JID of the room.
  /// [nick] The nickname of the user.
  static IQ createGrantVoiceIQ({
    required String roomJid,
    required String nick,
  }) {
    return createChangeRoleIQ(
      roomJid: roomJid,
      nick: nick,
      role: MucRole.participant,
    );
  }

  /// Creates an IQ stanza for revoking voice from a user.
  ///
  /// [roomJid] The JID of the room.
  /// [nick] The nickname of the user.
  static IQ createRevokeVoiceIQ({
    required String roomJid,
    required String nick,
  }) {
    return createChangeRoleIQ(
      roomJid: roomJid,
      nick: nick,
      role: MucRole.visitor,
    );
  }

  /// Creates an IQ stanza for granting moderator status.
  ///
  /// [roomJid] The JID of the room.
  /// [nick] The nickname of the user.
  static IQ createGrantModeratorIQ({
    required String roomJid,
    required String nick,
  }) {
    return createChangeRoleIQ(
      roomJid: roomJid,
      nick: nick,
      role: MucRole.moderator,
    );
  }

  /// Creates an IQ stanza for revoking moderator status.
  ///
  /// [roomJid] The JID of the room.
  /// [nick] The nickname of the user.
  static IQ createRevokeModeratorIQ({
    required String roomJid,
    required String nick,
  }) {
    return createChangeRoleIQ(
      roomJid: roomJid,
      nick: nick,
      role: MucRole.participant,
    );
  }

  /// Builds an IQ stanza with MucAdminQuery payload.
  static IQ _buildAdminIQ({
    required String roomJid,
    required MucItem item,
  }) {
    final iq = IQ(generateID: true)
      ..type = 'set'
      ..to = JabberID(roomJid)
      ..payload = MucAdminQuery(items: [item]);
    return iq;
  }

  /// Creates an IQ stanza for querying users with a specific affiliation.
  ///
  /// This is used to get the list of members, admins, owners, or outcasts
  /// in a room. According to XEP-0045, only room admins and owners can
  /// query the member list.
  ///
  /// [roomJid] The JID of the room.
  /// [affiliation] The affiliation to query (member, admin, owner, outcast).
  ///
  /// ### Example XML:
  /// ```xml
  /// <iq type='get' to='room@conference.example.com'>
  ///   <query xmlns='http://jabber.org/protocol/muc#admin'>
  ///     <item affiliation='member'/>
  ///   </query>
  /// </iq>
  /// ```
  static IQ createQueryAffiliationsIQ({
    required String roomJid,
    required MucAffiliation affiliation,
  }) {
    final iq = IQ(generateID: true)
      ..type = 'get'
      ..to = JabberID(roomJid)
      ..payload = MucAdminQuery(items: [MucItem(affiliation: affiliation)]);
    return iq;
  }
}

/// MUC Owner query for room configuration and destruction.
///
/// Used for operations like:
/// - Destroying a room
/// - Getting/setting room configuration
///
/// ### Example XML (destroy):
/// ```xml
/// <iq type='set' to='room@conference.example.com'>
///   <query xmlns='http://jabber.org/protocol/muc#owner'>
///     <destroy jid='newroom@conference.example.com'>
///       <reason>Room closed</reason>
///     </destroy>
///   </query>
/// </iq>
/// ```
class MucOwnerQuery extends IQStanza {
  MucOwnerQuery({this.destroy, this.form});

  /// Room destruction information (for destroy requests/notifications)
  final MucDestroy? destroy;

  /// Room configuration form (for get/set configuration)
  final Form? form;

  @override
  String get namespace => Muc.ownerNamespace;

  @override
  xml.XmlElement toXML() {
    final builder = WhixpUtils.makeGenerator();

    builder.element(
      'query',
      attributes: {'xmlns': Muc.ownerNamespace},
    );

    final root = builder.buildDocument().rootElement;

    // Add destroy element if present
    if (destroy != null) {
      final destroyBuilder = WhixpUtils.makeGenerator();
      destroyBuilder.element(
        'destroy',
        attributes: destroy!.jid != null ? {'jid': destroy!.jid!} : {},
        nest: () {
          if (destroy!.reason?.isNotEmpty ?? false) {
            destroyBuilder.element('reason', nest: () => destroyBuilder.text(destroy!.reason!));
          }
        },
      );
      root.children.add(destroyBuilder.buildDocument().rootElement.copy());
    }

    // Add form element if present
    if (form != null) {
      root.children.add(form!.toXML().copy());
    }

    return root;
  }

  /// Parses a MUC Owner Query from XML.
  ///
  /// ### Example XML (room configuration):
  /// ```xml
  /// <query xmlns='http://jabber.org/protocol/muc#owner'>
  ///   <x xmlns='jabber:x:data' type='form'>
  ///     <field var='muc#roomconfig_roomname' type='text-single'>
  ///       <value>Test Room</value>
  ///     </field>
  ///   </x>
  /// </query>
  /// ```
  ///
  /// ### Example XML (destroy notification):
  /// ```xml
  /// <query xmlns='http://jabber.org/protocol/muc#owner'>
  ///   <destroy jid='newroom@conference.example.com'>
  ///     <reason>Room closed</reason>
  ///   </destroy>
  /// </query>
  /// ```
  factory MucOwnerQuery.fromXML(xml.XmlElement node) {
    MucDestroy? destroy;
    Form? form;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'destroy') {
        destroy = MucDestroy.fromXML(child);
      } else if (child.localName == 'x' &&
          child.getAttribute('xmlns') == 'jabber:x:data') {
        form = Form.fromXML(child);
      }
    }

    return MucOwnerQuery(destroy: destroy, form: form);
  }

  @override
  String get name => 'query';

  @override
  String get tag => mucOwnerTag;

  /// Creates an IQ stanza for destroying a room.
  ///
  /// [roomJid] The JID of the room to destroy.
  /// [alternateRoomJid] Optional JID of an alternate room to redirect users.
  /// [reason] Optional reason for destruction.
  static IQ createDestroyRoomIQ({
    required String roomJid,
    String? alternateRoomJid,
    String? reason,
  }) {
    final iq = IQ(generateID: true)
      ..type = 'set'
      ..to = JabberID(roomJid)
      ..payload = MucOwnerQuery(
        destroy: MucDestroy(jid: alternateRoomJid, reason: reason),
      );
    return iq;
  }

  /// Creates an IQ stanza for getting room configuration.
  ///
  /// [roomJid] The JID of the room.
  ///
  /// ### Example XML:
  /// ```xml
  /// <iq type='get' to='room@conference.example.com'>
  ///   <query xmlns='http://jabber.org/protocol/muc#owner'/>
  /// </iq>
  /// ```
  static IQ createGetConfigIQ({required String roomJid}) {
    final iq = IQ(generateID: true)
      ..type = 'get'
      ..to = JabberID(roomJid)
      ..payload = MucOwnerQuery();
    return iq;
  }

  /// Creates an IQ stanza for setting room configuration.
  ///
  /// [roomJid] The JID of the room.
  /// [form] The configuration form with submitted values.
  ///
  /// ### Example XML:
  /// ```xml
  /// <iq type='set' to='room@conference.example.com'>
  ///   <query xmlns='http://jabber.org/protocol/muc#owner'>
  ///     <x xmlns='jabber:x:data' type='submit'>
  ///       <field var='muc#roomconfig_roomname'>
  ///         <value>New Room Name</value>
  ///       </field>
  ///     </x>
  ///   </query>
  /// </iq>
  /// ```
  static IQ createSetConfigIQ({
    required String roomJid,
    required Form form,
  }) {
    final iq = IQ(generateID: true)
      ..type = 'set'
      ..to = JabberID(roomJid)
      ..payload = MucOwnerQuery(form: form);
    return iq;
  }
}
