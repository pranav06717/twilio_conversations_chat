import 'dart:convert';

class TwilioParticipant {
  final String sid;
  final String conversationSid;
  final String? identity;
  final Map<String, dynamic>? attributes;
  final int? lastReadMessageIndex;
  final DateTime? lastReadTimestamp;
  final DateTime? dateCreated;
  final DateTime? dateUpdated;

  const TwilioParticipant({
    required this.sid,
    required this.conversationSid,
    this.identity,
    this.attributes,
    this.lastReadMessageIndex,
    this.lastReadTimestamp,
    this.dateCreated,
    this.dateUpdated,
  });

  factory TwilioParticipant.fromMap(Map<String, dynamic> map) {
    Map<String, dynamic>? parsedAttributes;
    final rawAttributes = map['attributes'];
    if (rawAttributes is Map) {
      parsedAttributes = Map<String, dynamic>.from(rawAttributes);
    } else if (rawAttributes is String && rawAttributes.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawAttributes);
        if (decoded is Map) {
          parsedAttributes = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {
        parsedAttributes = {'raw': rawAttributes};
      }
    }

    return TwilioParticipant(
      sid: map['sid'] as String? ?? '',
      conversationSid: map['conversationSid'] as String? ?? '',
      identity: map['identity'] as String?,
      attributes: parsedAttributes,
      lastReadMessageIndex:
          map['lastReadMessageIndex'] is num
              ? (map['lastReadMessageIndex'] as num).toInt()
              : null,
      lastReadTimestamp:
          map['lastReadTimestamp'] != null
              ? DateTime.tryParse(map['lastReadTimestamp'].toString())
              : null,
      dateCreated:
          map['dateCreated'] != null
              ? DateTime.tryParse(map['dateCreated'].toString())
              : null,
      dateUpdated:
          map['dateUpdated'] != null
              ? DateTime.tryParse(map['dateUpdated'].toString())
              : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sid': sid,
      'conversationSid': conversationSid,
      'identity': identity,
      'attributes': attributes,
      'lastReadMessageIndex': lastReadMessageIndex,
      'lastReadTimestamp': lastReadTimestamp?.toIso8601String(),
      'dateCreated': dateCreated?.toIso8601String(),
      'dateUpdated': dateUpdated?.toIso8601String(),
    };
  }

  @override
  String toString() =>
      'TwilioParticipant(sid: $sid, conversationSid: $conversationSid, identity: $identity)';
}
