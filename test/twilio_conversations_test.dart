import 'package:flutter_test/flutter_test.dart';
import 'package:twilio_conversations_chat/twilio_conversations_chat.dart';
import 'package:twilio_conversations_chat/twilio_conversations_chat_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockTwilioConversationsPlatform
    with MockPlatformInterfaceMixin
    implements TwilioConversationsPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('Android 14');

  @override
  Future<void> initialize(String token) => Future.value();

  @override
  Future<void> shutdown() => Future.value();

  @override
  Future<void> updateToken(String token) => Future.value();

  @override
  Future<TwilioConversation> getConversation(String sidOrUniqueName) =>
      Future.value(
        const TwilioConversation(sid: 'CH123', friendlyName: 'Mock Room'),
      );

  @override
  Future<List<TwilioConversation>> getMyConversations() => Future.value([
    const TwilioConversation(sid: 'CH123', friendlyName: 'Mock Room'),
  ]);

  @override
  Future<TwilioConversation> createConversation({
    String? friendlyName,
    String? uniqueName,
    Map<String, dynamic>? attributes,
  }) => Future.value(
    TwilioConversation(
      sid: 'CH999',
      friendlyName: friendlyName,
      uniqueName: uniqueName,
      attributes: attributes,
    ),
  );

  @override
  Future<void> joinConversation(String conversationSid) => Future.value();

  @override
  Future<void> leaveConversation(String conversationSid) => Future.value();

  @override
  Future<TwilioParticipant> addParticipant(
    String conversationSid,
    String identity, {
    Map<String, dynamic>? attributes,
  }) => Future.value(
    TwilioParticipant(
      sid: 'MB123',
      conversationSid: conversationSid,
      identity: identity,
      attributes: attributes,
    ),
  );

  @override
  Future<void> removeParticipant(
    String conversationSid,
    String participantSid,
  ) => Future.value();

  @override
  Future<List<TwilioParticipant>> getParticipants(String conversationSid) =>
      Future.value([
        TwilioParticipant(
          sid: 'MB123',
          conversationSid: conversationSid,
          identity: 'alice@example.com',
        ),
      ]);

  @override
  Future<TwilioMessage> sendMessage(
    String conversationSid,
    String body, {
    Map<String, dynamic>? attributes,
  }) => Future.value(
    TwilioMessage(
      sid: 'IM123',
      conversationSid: conversationSid,
      body: body,
      attributes: attributes,
    ),
  );

  @override
  Future<List<TwilioMessage>> getMessages(
    String conversationSid, {
    int? count,
  }) => Future.value([
    TwilioMessage(
      sid: 'IM123',
      conversationSid: conversationSid,
      body: 'Hello World',
    ),
  ]);

  @override
  Stream<TwilioConversationEvent> get events => Stream.fromIterable([
    const ClientReadyEvent(status: TwilioClientSynchronizationStatus.completed),
  ]);
}

void main() {
  final TwilioConversationsPlatform initialPlatform =
      TwilioConversationsPlatform.instance;

  test('$MethodChannelTwilioConversations is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelTwilioConversations>());
  });

  group('TwilioConversations public API tests', () {
    final fakePlatform = MockTwilioConversationsPlatform();
    setUp(() {
      TwilioConversationsPlatform.instance = fakePlatform;
    });

    test('getPlatformVersion', () async {
      expect(
        await TwilioConversations.instance.getPlatformVersion(),
        'Android 14',
      );
    });

    test('conversation lifecycle', () async {
      final conv = await TwilioConversations.instance.createConversation(
        friendlyName: 'Test Room',
      );
      expect(conv.sid, 'CH999');
      expect(conv.friendlyName, 'Test Room');

      final fetched = await TwilioConversations.instance.getConversation(
        'CH123',
      );
      expect(fetched.sid, 'CH123');

      final myConversations =
          await TwilioConversations.instance.getMyConversations();
      expect(myConversations.length, 1);
    });

    test('participant and message operations', () async {
      final participant = await TwilioConversations.instance.addParticipant(
        'CH123',
        'bob@test.com',
      );
      expect(participant.identity, 'bob@test.com');

      final message = await TwilioConversations.instance.sendMessage(
        'CH123',
        'Test message',
      );
      expect(message.body, 'Test message');

      final messages = await TwilioConversations.instance.getMessages('CH123');
      expect(messages.length, 1);
      expect(messages.first.body, 'Hello World');
    });

    test('events stream', () async {
      final event = await TwilioConversations.instance.events.first;
      expect(event, isA<ClientReadyEvent>());
      expect(
        (event as ClientReadyEvent).status,
        TwilioClientSynchronizationStatus.completed,
      );
    });
  });
}
