part of 'muc.dart';

/// MUC User extension for presence stanzas.
///
/// This is the `<x xmlns='http://jabber.org/protocol/muc#user'>` element
/// that appears in presence stanzas for MUC rooms.
///
/// ### Example XML:
/// ```xml
/// <presence to='room@conference.example.com/nickname'>
///   <x xmlns='http://jabber.org/protocol/muc#user'>
///     <item affiliation='member' role='participant'/>
///     <status code='110'/>
///   </x>
/// </presence>
/// ```
class MucUserX extends PresenceStanza {
  MucUserX({
    this.items = const [],
    this.statusCodes = const [],
    this.history,
    this.password,
    this.invite,
    this.decline,
    this.destroy,
  });

  /// List of MUC items (affiliation/role information)
  final List<MucItem> items;

  /// List of status codes
  final List<int> statusCodes;

  /// History configuration for joining
  final MucHistory? history;

  /// Room password (for joining password-protected rooms)
  final String? password;

  /// Invitation information
  final MucInvite? invite;

  /// Decline information
  final MucDecline? decline;

  /// Room destruction information
  final MucDestroy? destroy;

  @override
  xml.XmlElement toXML() {
    final builder = WhixpUtils.makeGenerator();

    builder.element(
      'x',
      attributes: {'xmlns': Muc.userNamespace},
      nest: () {
        // Add password if present (for joining)
        if (password?.isNotEmpty ?? false) {
          builder.element('password', nest: () => builder.text(password!));
        }

        // Add history configuration if present
        if (history != null) {
          builder.element(
            'history',
            attributes: history!.toAttributes(),
          );
        }

        // Add items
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

        // Add status codes
        for (final code in statusCodes) {
          builder.element('status', attributes: {'code': code.toString()});
        }

        // Add invite if present
        if (invite != null) {
          builder.element(
            'invite',
            attributes: {'to': invite!.to},
            nest: () {
              if (invite!.reason?.isNotEmpty ?? false) {
                builder.element('reason', nest: () => builder.text(invite!.reason!));
              }
            },
          );
        }

        // Add decline if present
        if (decline != null) {
          builder.element(
            'decline',
            attributes: {'to': decline!.to},
            nest: () {
              if (decline!.reason?.isNotEmpty ?? false) {
                builder.element('reason', nest: () => builder.text(decline!.reason!));
              }
            },
          );
        }

        // Add destroy if present
        if (destroy != null) {
          builder.element(
            'destroy',
            attributes: destroy!.jid != null ? {'jid': destroy!.jid!} : {},
            nest: () {
              if (destroy!.reason?.isNotEmpty ?? false) {
                builder.element('reason', nest: () => builder.text(destroy!.reason!));
              }
            },
          );
        }
      },
    );

    return builder.buildDocument().rootElement;
  }

  factory MucUserX.fromXML(xml.XmlElement node) {
    final items = <MucItem>[];
    final statusCodes = <int>[];
    MucHistory? history;
    String? password;
    MucInvite? invite;
    MucDecline? decline;
    MucDestroy? destroy;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      switch (child.localName) {
        case 'item':
          items.add(MucItem.fromXML(child));
        case 'status':
          final code = child.getAttribute('code');
          if (code != null) {
            statusCodes.add(int.parse(code));
          }
        case 'history':
          history = MucHistory.fromXML(child);
        case 'password':
          password = child.innerText;
        case 'invite':
          invite = MucInvite.fromXML(child);
        case 'decline':
          decline = MucDecline.fromXML(child);
        case 'destroy':
          destroy = MucDestroy.fromXML(child);
      }
    }

    return MucUserX(
      items: items,
      statusCodes: statusCodes,
      history: history,
      password: password,
      invite: invite,
      decline: decline,
      destroy: destroy,
    );
  }

  @override
  String get name => 'x';

  @override
  String get tag => mucUserTag;

  /// Check if this presence indicates self-presence (status code 110)
  bool get isSelfPresence => statusCodes.contains(110);

  /// Check if this presence indicates room was just created (status code 201)
  bool get isRoomCreated => statusCodes.contains(201);

  /// Check if the user has been kicked (status code 307)
  bool get isKicked => statusCodes.contains(307);

  /// Check if the user has been banned (status code 301)
  bool get isBanned => statusCodes.contains(301);

  /// Get the user's affiliation in the room
  MucAffiliation? get affiliation => items.isNotEmpty ? items.first.affiliation : null;

  /// Get the user's role in the room
  MucRole? get role => items.isNotEmpty ? items.first.role : null;

  /// Get the user's real JID (if available)
  String? get realJid => items.isNotEmpty ? items.first.jid : null;
}

/// MUC item containing affiliation and role information.
class MucItem {
  MucItem({
    this.affiliation,
    this.role,
    this.jid,
    this.nick,
    this.reason,
  });

  final MucAffiliation? affiliation;
  final MucRole? role;
  final String? jid;
  final String? nick;
  final String? reason;

  Map<String, String> toAttributes() {
    final attrs = <String, String>{};
    if (affiliation != null) attrs['affiliation'] = affiliation!.value;
    if (role != null) attrs['role'] = role!.value;
    if (jid != null) attrs['jid'] = jid!;
    if (nick != null) attrs['nick'] = nick!;
    return attrs;
  }

  factory MucItem.fromXML(xml.XmlElement node) {
    MucAffiliation? affiliation;
    MucRole? role;
    String? jid;
    String? nick;
    String? reason;

    for (final attr in node.attributes) {
      switch (attr.localName) {
        case 'affiliation':
          affiliation = MucAffiliation.fromString(attr.value);
        case 'role':
          role = MucRole.fromString(attr.value);
        case 'jid':
          jid = attr.value;
        case 'nick':
          nick = attr.value;
      }
    }

    // Check for reason child element
    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'reason') {
        reason = child.innerText;
      }
    }

    return MucItem(
      affiliation: affiliation,
      role: role,
      jid: jid,
      nick: nick,
      reason: reason,
    );
  }
}

/// MUC history configuration for joining rooms.
class MucHistory {
  MucHistory({
    this.maxChars,
    this.maxStanzas,
    this.seconds,
    this.since,
  });

  /// Maximum number of characters of history to retrieve
  final int? maxChars;

  /// Maximum number of stanzas of history to retrieve
  final int? maxStanzas;

  /// Maximum number of seconds of history to retrieve
  final int? seconds;

  /// Retrieve history since this datetime
  final DateTime? since;

  Map<String, String> toAttributes() {
    final attrs = <String, String>{};
    if (maxChars != null) attrs['maxchars'] = maxChars.toString();
    if (maxStanzas != null) attrs['maxstanzas'] = maxStanzas.toString();
    if (seconds != null) attrs['seconds'] = seconds.toString();
    if (since != null) attrs['since'] = since!.toUtc().toIso8601String();
    return attrs;
  }

  factory MucHistory.fromXML(xml.XmlElement node) {
    int? maxChars;
    int? maxStanzas;
    int? seconds;
    DateTime? since;

    for (final attr in node.attributes) {
      switch (attr.localName) {
        case 'maxchars':
          maxChars = int.tryParse(attr.value);
        case 'maxstanzas':
          maxStanzas = int.tryParse(attr.value);
        case 'seconds':
          seconds = int.tryParse(attr.value);
        case 'since':
          since = DateTime.tryParse(attr.value);
      }
    }

    return MucHistory(
      maxChars: maxChars,
      maxStanzas: maxStanzas,
      seconds: seconds,
      since: since,
    );
  }
}

/// MUC invitation information.
class MucInvite {
  MucInvite({
    required this.to,
    this.from,
    this.reason,
  });

  final String to;
  final String? from;
  final String? reason;

  factory MucInvite.fromXML(xml.XmlElement node) {
    String to = '';
    String? from;
    String? reason;

    for (final attr in node.attributes) {
      switch (attr.localName) {
        case 'to':
          to = attr.value;
        case 'from':
          from = attr.value;
      }
    }

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'reason') {
        reason = child.innerText;
      }
    }

    return MucInvite(to: to, from: from, reason: reason);
  }
}

/// MUC decline information.
class MucDecline {
  MucDecline({
    required this.to,
    this.from,
    this.reason,
  });

  final String to;
  final String? from;
  final String? reason;

  factory MucDecline.fromXML(xml.XmlElement node) {
    String to = '';
    String? from;
    String? reason;

    for (final attr in node.attributes) {
      switch (attr.localName) {
        case 'to':
          to = attr.value;
        case 'from':
          from = attr.value;
      }
    }

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'reason') {
        reason = child.innerText;
      }
    }

    return MucDecline(to: to, from: from, reason: reason);
  }
}

/// MUC room destruction information.
class MucDestroy {
  MucDestroy({
    this.jid,
    this.reason,
  });

  /// Alternative room JID
  final String? jid;

  /// Reason for destruction
  final String? reason;

  factory MucDestroy.fromXML(xml.XmlElement node) {
    String? jid;
    String? reason;

    for (final attr in node.attributes) {
      if (attr.localName == 'jid') {
        jid = attr.value;
      }
    }

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'reason') {
        reason = child.innerText;
      }
    }

    return MucDestroy(jid: jid, reason: reason);
  }
}

/// MUC basic extension (for initial join without user namespace).
///
/// This is the simple `<x xmlns='http://jabber.org/protocol/muc'>` element
/// used when initially joining a room.
///
/// ### Example XML:
/// ```xml
/// <presence to='room@conference.example.com/nickname'>
///   <x xmlns='http://jabber.org/protocol/muc'/>
/// </presence>
/// ```
class MucX extends PresenceStanza {
  MucX({
    this.history,
    this.password,
  });

  /// History configuration for joining
  final MucHistory? history;

  /// Room password
  final String? password;

  @override
  xml.XmlElement toXML() {
    final builder = WhixpUtils.makeGenerator();

    builder.element(
      'x',
      attributes: {'xmlns': Muc.namespace},
      nest: () {
        if (password?.isNotEmpty ?? false) {
          builder.element('password', nest: () => builder.text(password!));
        }
        if (history != null) {
          builder.element('history', attributes: history!.toAttributes());
        }
      },
    );

    return builder.buildDocument().rootElement;
  }

  factory MucX.fromXML(xml.XmlElement node) {
    MucHistory? history;
    String? password;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      switch (child.localName) {
        case 'history':
          history = MucHistory.fromXML(child);
        case 'password':
          password = child.innerText;
      }
    }

    return MucX(history: history, password: password);
  }

  @override
  String get name => 'x';

  @override
  String get tag => mucTag;
}
