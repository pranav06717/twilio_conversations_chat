import 'dart:convert';
import 'client_status.dart';

class TwilioConversation {
  final String sid;
  final String? uniqueName;
  final String? friendlyName;
  final Map<String, dynamic>? attributes;
  final TwilioConversationStatus status;
  final DateTime? dateCreated;
  final DateTime? dateUpdated;
  final DateTime? lastMessageDate;
  final int? lastMessageIndex;

  const TwilioConversation({
    required this.sid,
    this.uniqueName,
    this.friendlyName,
    this.attributes,
    this.status = TwilioConversationStatus.unknown,
    this.dateCreated,
    this.dateUpdated,
    this.lastMessageDate,
    this.lastMessageIndex,
  });

  factory TwilioConversation.fromMap(Map<String, dynamic> map) {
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

    return TwilioConversation(
      sid: map['sid'] as String? ?? '',
      uniqueName: map['uniqueName'] as String?,
      friendlyName: map['friendlyName'] as String?,
      attributes: parsedAttributes,
      status: TwilioConversationStatus.fromString(map['status'] as String?),
      dateCreated:
          map['dateCreated'] != null
              ? DateTime.tryParse(map['dateCreated'].toString())
              : null,
      dateUpdated:
          map['dateUpdated'] != null
              ? DateTime.tryParse(map['dateUpdated'].toString())
              : null,
      lastMessageDate:
          map['lastMessageDate'] != null
              ? DateTime.tryParse(map['lastMessageDate'].toString())
              : null,
      lastMessageIndex:
          map['lastMessageIndex'] is num
              ? (map['lastMessageIndex'] as num).toInt()
              : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sid': sid,
      'uniqueName': uniqueName,
      'friendlyName': friendlyName,
      'attributes': attributes,
      'status': status.value,
      'dateCreated': dateCreated?.toIso8601String(),
      'dateUpdated': dateUpdated?.toIso8601String(),
      'lastMessageDate': lastMessageDate?.toIso8601String(),
      'lastMessageIndex': lastMessageIndex,
    };
  }

  @override
  String toString() =>
      'TwilioConversation(sid: $sid, friendlyName: $friendlyName, uniqueName: $uniqueName, status: ${status.value})';
}
