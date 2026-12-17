import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'src/models/conversation.dart';
import 'src/models/participant.dart';
import 'src/models/message.dart';
import 'src/models/events.dart';
import 'src/models/errors.dart';
import 'twilio_conversations_chat_platform_interface.dart';

class MethodChannelTwilioConversations extends TwilioConversationsPlatform {
  @visibleForTesting
  final methodChannel = const MethodChannel('twilio_conversations');

  @visibleForTesting
  final eventChannel = const EventChannel('twilio_conversations/events');

  Stream<TwilioConversationEvent>? _eventStream;

  Future<T> _invoke<T>(String method, [dynamic arguments]) async {
    try {
      final result = await methodChannel.invokeMethod<T>(method, arguments);
      return result as T;
    } on PlatformException catch (e) {
      throw TwilioConversationException(
        code: e.code,
        message: e.message ?? 'Platform exception in $method',
        details: e.details,
      );
    } catch (e) {
      throw TwilioConversationException(
        code: TwilioErrorCodes.nativeSdkError,
        message: e.toString(),
      );
    }
  }

  @override
  Future<String?> getPlatformVersion() async {
    return _invoke<String?>('getPlatformVersion');
  }

  @override
  Future<void> initialize(String token) async {
    await _invoke<void>('initialize', {'token': token});
  }

  @override
  Future<void> shutdown() async {
    await _invoke<void>('shutdown');
  }

  @override
  Future<void> updateToken(String token) async {
    await _invoke<void>('updateToken', {'token': token});
  }

  @override
  Future<TwilioConversation> getConversation(String sidOrUniqueName) async {
    final result = await _invoke<Map<dynamic, dynamic>>('getConversation', {
      'sidOrUniqueName': sidOrUniqueName,
    });
    return TwilioConversation.fromMap(Map<String, dynamic>.from(result));
  }

  @override
  Future<List<TwilioConversation>> getMyConversations() async {
    final result = await _invoke<List<dynamic>>('getMyConversations');
    return result
        .whereType<Map>()
        .map(
          (map) => TwilioConversation.fromMap(Map<String, dynamic>.from(map)),
        )
        .toList();
  }

  @override
  Future<TwilioConversation> createConversation({
    String? friendlyName,
    String? uniqueName,
    Map<String, dynamic>? attributes,
  }) async {
    final result = await _invoke<Map<dynamic, dynamic>>('createConversation', {
      if (friendlyName != null) 'friendlyName': friendlyName,
      if (uniqueName != null) 'uniqueName': uniqueName,
      if (attributes != null) 'attributes': attributes,
    });
    return TwilioConversation.fromMap(Map<String, dynamic>.from(result));
  }

  @override
  Future<void> joinConversation(String conversationSid) async {
    await _invoke<void>('joinConversation', {
      'conversationSid': conversationSid,
    });
  }

  @override
  Future<void> leaveConversation(String conversationSid) async {
    await _invoke<void>('leaveConversation', {
      'conversationSid': conversationSid,
    });
  }

  @override
  Future<TwilioParticipant> addParticipant(
    String conversationSid,
    String identity, {
    Map<String, dynamic>? attributes,
  }) async {
    final result = await _invoke<Map<dynamic, dynamic>>('addParticipant', {
      'conversationSid': conversationSid,
      'identity': identity,
      if (attributes != null) 'attributes': attributes,
    });
    return TwilioParticipant.fromMap(Map<String, dynamic>.from(result));
  }

  @override
  Future<void> removeParticipant(
    String conversationSid,
    String participantSid,
  ) async {
    await _invoke<void>('removeParticipant', {
      'conversationSid': conversationSid,
      'participantSid': participantSid,
    });
  }

  @override
  Future<List<TwilioParticipant>> getParticipants(
    String conversationSid,
  ) async {
    final result = await _invoke<List<dynamic>>('getParticipants', {
      'conversationSid': conversationSid,
    });
    return result
        .whereType<Map>()
        .map((map) => TwilioParticipant.fromMap(Map<String, dynamic>.from(map)))
        .toList();
  }

  @override
  Future<TwilioMessage> sendMessage(
    String conversationSid,
    String body, {
    Map<String, dynamic>? attributes,
  }) async {
    final result = await _invoke<Map<dynamic, dynamic>>('sendMessage', {
      'conversationSid': conversationSid,
      'body': body,
      if (attributes != null) 'attributes': attributes,
    });
    return TwilioMessage.fromMap(Map<String, dynamic>.from(result));
  }

  @override
  Future<List<TwilioMessage>> getMessages(
    String conversationSid, {
    int? count,
  }) async {
    final result = await _invoke<List<dynamic>>('getMessages', {
      'conversationSid': conversationSid,
      if (count != null) 'count': count,
    });
    return result
        .whereType<Map>()
        .map((map) => TwilioMessage.fromMap(Map<String, dynamic>.from(map)))
        .toList();
  }

  @override
  Stream<TwilioConversationEvent> get events {
    _eventStream ??= eventChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return TwilioConversationEvent.fromMap(
          Map<String, dynamic>.from(event),
        );
      }
      return UnknownEvent('raw', {'data': event});
    });
    return _eventStream!;
  }
}
