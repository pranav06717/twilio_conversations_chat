import 'dart:convert';

class TwilioMessage {
  final String sid;
  final String conversationSid;
  final String? author;
  final String? body;
  final int messageIndex;
  final Map<String, dynamic>? attributes;
  final DateTime? dateCreated;
  final DateTime? dateUpdated;
  final bool hasMedia;
  final String? mediaContentType;
  final String? mediaSid;
  final String? mediaFilename;
  final int? mediaSize;

  const TwilioMessage({
    required this.sid,
    required this.conversationSid,
    this.author,
    this.body,
    this.messageIndex = 0,
    this.attributes,
    this.dateCreated,
    this.dateUpdated,
    this.hasMedia = false,
    this.mediaContentType,
    this.mediaSid,
    this.mediaFilename,
    this.mediaSize,
  });

  factory TwilioMessage.fromMap(Map<String, dynamic> map) {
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

    return TwilioMessage(
      sid: map['sid'] as String? ?? '',
      conversationSid: map['conversationSid'] as String? ?? '',
      author: map['author'] as String?,
      body: map['body'] as String?,
      messageIndex:
          map['messageIndex'] is num
              ? (map['messageIndex'] as num).toInt()
              : (map['index'] is num ? (map['index'] as num).toInt() : 0),
      attributes: parsedAttributes,
      dateCreated:
          map['dateCreated'] != null
              ? DateTime.tryParse(map['dateCreated'].toString())
              : null,
      dateUpdated:
          map['dateUpdated'] != null
              ? DateTime.tryParse(map['dateUpdated'].toString())
              : null,
      hasMedia: map['hasMedia'] as bool? ?? false,
      mediaContentType: map['mediaContentType'] as String?,
      mediaSid: map['mediaSid'] as String?,
      mediaFilename: map['mediaFilename'] as String?,
      mediaSize:
          map['mediaSize'] is num ? (map['mediaSize'] as num).toInt() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sid': sid,
      'conversationSid': conversationSid,
      'author': author,
      'body': body,
      'messageIndex': messageIndex,
      'attributes': attributes,
      'dateCreated': dateCreated?.toIso8601String(),
      'dateUpdated': dateUpdated?.toIso8601String(),
      'hasMedia': hasMedia,
      'mediaContentType': mediaContentType,
      'mediaSid': mediaSid,
      'mediaFilename': mediaFilename,
      'mediaSize': mediaSize,
    };
  }

  @override
  String toString() =>
      'TwilioMessage(sid: $sid, conversationSid: $conversationSid, author: $author, index: $messageIndex, body: $body)';
}
