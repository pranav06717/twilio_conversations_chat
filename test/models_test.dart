import 'package:flutter_test/flutter_test.dart';
import 'package:twilio_conversations_chat/twilio_conversations_chat.dart';

void main() {
  group('Model Serialization Tests', () {
    test('TwilioConversation serialization and deserialization', () {
      final map = {
        'sid': 'CH1234567890abcdef',
        'uniqueName': 'general-chat',
        'friendlyName': 'General Chat',
        'attributes': '{"topic":"development","level":1}',
        'status': 'joined',
        'dateCreated': '2026-09-15T12:00:00.000Z',
        'dateUpdated': '2026-09-15T12:30:00.000Z',
        'lastMessageDate': '2026-09-15T12:25:00.000Z',
        'lastMessageIndex': 42,
      };

      final conversation = TwilioConversation.fromMap(map);

      expect(conversation.sid, 'CH1234567890abcdef');
      expect(conversation.uniqueName, 'general-chat');
      expect(conversation.friendlyName, 'General Chat');
      expect(conversation.status, TwilioConversationStatus.joined);
      expect(conversation.attributes?['topic'], 'development');
      expect(conversation.attributes?['level'], 1);
      expect(conversation.lastMessageIndex, 42);

      final serialized = conversation.toMap();
      expect(serialized['sid'], 'CH1234567890abcdef');
      expect(serialized['status'], 'joined');
    });

    test('TwilioParticipant serialization and deserialization', () {
      final map = {
        'sid': 'MB1234567890abcdef',
        'conversationSid': 'CH1234567890abcdef',
        'identity': 'alice@example.com',
        'attributes': {'role': 'admin'},
        'lastReadMessageIndex': 10,
        'lastReadTimestamp': '2026-09-15T12:10:00.000Z',
      };

      final participant = TwilioParticipant.fromMap(map);

      expect(participant.sid, 'MB1234567890abcdef');
      expect(participant.conversationSid, 'CH1234567890abcdef');
      expect(participant.identity, 'alice@example.com');
      expect(participant.attributes?['role'], 'admin');
      expect(participant.lastReadMessageIndex, 10);
    });

    test('TwilioMessage serialization and deserialization', () {
      final map = {
        'sid': 'IM1234567890abcdef',
        'conversationSid': 'CH1234567890abcdef',
        'author': 'alice@example.com',
        'body': 'Hello world!',
        'messageIndex': 5,
        'attributes': {'type': 'greeting'},
        'hasMedia': false,
      };

      final message = TwilioMessage.fromMap(map);

      expect(message.sid, 'IM1234567890abcdef');
      expect(message.conversationSid, 'CH1234567890abcdef');
      expect(message.author, 'alice@example.com');
      expect(message.body, 'Hello world!');
      expect(message.messageIndex, 5);
      expect(message.attributes?['type'], 'greeting');
      expect(message.hasMedia, false);
    });

    test('TwilioConversationEvent parsing', () {
      final clientReadyMap = {
        'eventType': 'clientReady',
        'data': {'status': 'completed'},
      };
      final clientReadyEvent = TwilioConversationEvent.fromMap(clientReadyMap);
      expect(clientReadyEvent, isA<ClientReadyEvent>());
      expect(
        (clientReadyEvent as ClientReadyEvent).status,
        TwilioClientSynchronizationStatus.completed,
      );

      final msgAddedMap = {
        'eventType': 'messageAdded',
        'data': {
          'sid': 'IM999',
          'conversationSid': 'CH123',
          'body': 'Incoming message',
          'messageIndex': 12,
        },
      };
      final msgEvent = TwilioConversationEvent.fromMap(msgAddedMap);
      expect(msgEvent, isA<MessageAddedEvent>());
      expect((msgEvent as MessageAddedEvent).message.body, 'Incoming message');

      final errorMap = {
        'eventType': 'error',
        'data': {
          'code': 'synchronization_failed',
          'message': 'Failed to sync conversations',
        },
      };
      final errorEvent = TwilioConversationEvent.fromMap(errorMap);
      expect(errorEvent, isA<TwilioErrorEvent>());
      expect((errorEvent as TwilioErrorEvent).code, 'synchronization_failed');

      final syncStateMap = {
        'eventType': 'clientConnectionStateChanged',
        'data': {'connectionState': 'synchronizing'},
      };
      final syncStateEvent = TwilioConversationEvent.fromMap(syncStateMap);
      expect(syncStateEvent, isA<ClientConnectionStateChangedEvent>());
      expect(
        (syncStateEvent as ClientConnectionStateChangedEvent).connectionState,
        TwilioConnectionState.synchronizing,
      );

      final connErrorEvent = TwilioConversationEvent.fromMap({
        'eventType': 'clientConnectionStateChanged',
        'data': {'connectionState': 'error'},
      });
      expect(connErrorEvent, isA<ClientConnectionStateChangedEvent>());
      expect(
        (connErrorEvent as ClientConnectionStateChangedEvent).connectionState,
        TwilioConnectionState.error,
      );

      final updatedMsgEvent = TwilioConversationEvent.fromMap({
        'eventType': 'messageUpdated',
        'data': {
          'sid': 'IM999',
          'conversationSid': 'CH123',
          'body': 'Edited',
          'messageIndex': 12,
          'reason': 'BODY',
        },
      });
      expect(updatedMsgEvent, isA<MessageUpdatedEvent>());
      expect((updatedMsgEvent as MessageUpdatedEvent).reason, 'BODY');
    });
  });
}
