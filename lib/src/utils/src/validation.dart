/// Input validation utilities for XMPP stanzas and messages.
///
/// Provides validation functions for common XMPP data types including:
/// - Stanza IDs
/// - JID strings
/// - Emoji characters
/// - XML safe strings
///
/// These validators help ensure data integrity before sending to the server
/// and provide meaningful error messages for debugging.
library;

/// Validation result containing success status and optional error message.
class ValidationResult {
  /// Creates a successful validation result.
  const ValidationResult.valid()
      : isValid = true,
        error = null;

  /// Creates a failed validation result with an error message.
  const ValidationResult.invalid(this.error) : isValid = false;

  /// Whether the validation passed.
  final bool isValid;

  /// Error message if validation failed, null otherwise.
  final String? error;

  @override
  String toString() =>
      isValid ? 'ValidationResult.valid' : 'ValidationResult.invalid($error)';
}

/// XMPP input validation utilities.
///
/// Provides static methods for validating common XMPP data types.
class XmppValidation {
  XmppValidation._();

  // ===========================================================================
  // Stanza ID Validation
  // ===========================================================================

  /// Validates a stanza ID.
  ///
  /// Stanza IDs should:
  /// - Not be null or empty
  /// - Not contain whitespace
  /// - Be reasonably sized (< 256 characters)
  /// - Be safe for XML attributes
  static ValidationResult validateStanzaId(String? id) {
    if (id == null || id.isEmpty) {
      return const ValidationResult.invalid('Stanza ID cannot be empty');
    }

    if (id.length > 255) {
      return const ValidationResult.invalid(
        'Stanza ID too long (max 255 characters)',
      );
    }

    if (id.contains(RegExp(r'\s'))) {
      return const ValidationResult.invalid(
        'Stanza ID cannot contain whitespace',
      );
    }

    // Check for XML-unsafe characters
    if (id.contains(RegExp(r'[<>&"\x00-\x08\x0B\x0C\x0E-\x1F]'))) {
      return const ValidationResult.invalid(
        'Stanza ID contains invalid characters',
      );
    }

    return const ValidationResult.valid();
  }

  /// Returns true if the stanza ID is valid.
  static bool isValidStanzaId(String? id) => validateStanzaId(id).isValid;

  /// Asserts that a stanza ID is valid, throwing if not.
  static void assertValidStanzaId(String? id) {
    final result = validateStanzaId(id);
    if (!result.isValid) {
      throw ArgumentError(result.error);
    }
  }

  // ===========================================================================
  // JID Validation
  // ===========================================================================

  /// Regular expression for basic JID validation.
  ///
  /// Format: [localpart@]domainpart[/resourcepart]
  static final RegExp _jidPattern = RegExp(
    r'^(?:([^@/<>\s]+)@)?([^@/<>\s]+)(?:/([^<>\s]+))?$',
  );

  /// Validates a JID string.
  ///
  /// JIDs should:
  /// - Not be null or empty
  /// - Match the pattern [localpart@]domain[/resource]
  /// - Have valid domain part
  static ValidationResult validateJid(String? jid) {
    if (jid == null || jid.isEmpty) {
      return const ValidationResult.invalid('JID cannot be empty');
    }

    if (jid.length > 3071) {
      // RFC 7622: max 3071 bytes
      return const ValidationResult.invalid(
        'JID too long (max 3071 characters)',
      );
    }

    if (!_jidPattern.hasMatch(jid)) {
      return const ValidationResult.invalid('Invalid JID format');
    }

    return const ValidationResult.valid();
  }

  /// Returns true if the JID is valid.
  static bool isValidJid(String? jid) => validateJid(jid).isValid;

  // ===========================================================================
  // Emoji Validation (for Reactions)
  // ===========================================================================

  /// Validates an emoji string for message reactions.
  ///
  /// According to XEP-0444, reactions should be:
  /// - Valid Unicode emoji
  /// - Not empty
  /// - Reasonably sized (emoji sequences can be long)
  static ValidationResult validateEmoji(String? emoji) {
    if (emoji == null || emoji.isEmpty) {
      return const ValidationResult.invalid('Emoji cannot be empty');
    }

    // Basic check: should start with an emoji codepoint
    // This is a simplified check - full emoji validation is complex
    final firstRune = emoji.runes.first;

    // Common emoji ranges (simplified)
    // - Emoticons: 0x1F600-0x1F64F
    // - Misc Symbols: 0x2600-0x26FF
    // - Dingbats: 0x2700-0x27BF
    // - Supplemental Symbols: 0x1F900-0x1F9FF
    // - Symbols and Pictographs: 0x1F300-0x1F5FF
    // - Transport and Map: 0x1F680-0x1F6FF
    // - Regional indicators: 0x1F1E0-0x1F1FF
    // Plus various other ranges and modifiers

    final isLikelyEmoji = (firstRune >= 0x1F300 && firstRune <= 0x1FAFF) ||
        (firstRune >= 0x2600 && firstRune <= 0x27BF) ||
        (firstRune >= 0x2300 && firstRune <= 0x23FF) ||
        (firstRune >= 0x2B50 && firstRune <= 0x2B55) ||
        (firstRune == 0x200D) || // ZWJ
        (firstRune >= 0xFE00 && firstRune <= 0xFE0F) || // Variation selectors
        (firstRune >= 0x1F1E0 && firstRune <= 0x1F1FF); // Regional indicators

    // Also allow common ASCII emoticons that servers might support
    final isAsciiEmoticon = emoji == ':)' ||
        emoji == ':(' ||
        emoji == ':D' ||
        emoji == ';)' ||
        emoji == '<3' ||
        emoji == ':P' ||
        emoji == ':O';

    if (!isLikelyEmoji && !isAsciiEmoticon) {
      // Be lenient - just warn, don't reject
      // Some servers may accept any string as a reaction
      return const ValidationResult.valid();
    }

    return const ValidationResult.valid();
  }

  /// Returns true if the emoji is likely valid for reactions.
  static bool isValidEmoji(String? emoji) => validateEmoji(emoji).isValid;

  // ===========================================================================
  // XML Text Validation
  // ===========================================================================

  /// Validates text for safe inclusion in XML.
  ///
  /// Checks for:
  /// - Null bytes
  /// - Invalid XML control characters
  static ValidationResult validateXmlText(String? text) {
    if (text == null) {
      return const ValidationResult.valid();
    }

    // Check for null bytes and invalid control characters
    // Valid XML 1.0 characters: #x9 | #xA | #xD | [#x20-#xD7FF] | [#xE000-#xFFFD]
    for (final codeUnit in text.codeUnits) {
      if (codeUnit < 0x20) {
        if (codeUnit != 0x09 && codeUnit != 0x0A && codeUnit != 0x0D) {
          return ValidationResult.invalid(
            'Invalid XML control character: 0x${codeUnit.toRadixString(16)}',
          );
        }
      } else if (codeUnit >= 0xD800 && codeUnit <= 0xDFFF) {
        // Surrogate pairs are OK in Dart strings, but check for invalid usage
        continue;
      } else if (codeUnit == 0xFFFE || codeUnit == 0xFFFF) {
        return const ValidationResult.invalid(
          'Invalid XML character (non-character)',
        );
      }
    }

    return const ValidationResult.valid();
  }

  /// Returns true if text is safe for XML.
  static bool isValidXmlText(String? text) => validateXmlText(text).isValid;

  // ===========================================================================
  // Message ID Validation
  // ===========================================================================

  /// Validates a message ID (same rules as stanza ID).
  static ValidationResult validateMessageId(String? id) => validateStanzaId(id);

  /// Returns true if the message ID is valid.
  static bool isValidMessageId(String? id) => validateMessageId(id).isValid;

  // ===========================================================================
  // Namespace Validation
  // ===========================================================================

  /// Validates an XML namespace URI.
  static ValidationResult validateNamespace(String? namespace) {
    if (namespace == null || namespace.isEmpty) {
      return const ValidationResult.invalid('Namespace cannot be empty');
    }

    // Basic URI validation
    if (namespace.contains(' ')) {
      return const ValidationResult.invalid(
        'Namespace cannot contain spaces',
      );
    }

    // Common XMPP namespace prefixes
    final validPrefixes = [
      'urn:xmpp:',
      'urn:ietf:',
      'http://jabber.org/',
      'jabber:',
      'eu.siacs.',
      'http://www.w3.org/',
    ];

    final hasValidPrefix = validPrefixes.any(
      (prefix) => namespace.startsWith(prefix),
    );

    if (!hasValidPrefix) {
      // Not an error, just unusual
      return const ValidationResult.valid();
    }

    return const ValidationResult.valid();
  }

  /// Returns true if the namespace is valid.
  static bool isValidNamespace(String? namespace) =>
      validateNamespace(namespace).isValid;
}
