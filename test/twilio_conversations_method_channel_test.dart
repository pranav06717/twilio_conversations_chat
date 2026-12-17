import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twilio_conversations_chat/twilio_conversations_chat_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final MethodChannelTwilioConversations platform =
      MethodChannelTwilioConversations();
  const MethodChannel channel = MethodChannel('twilio_conversations');

  final List<MethodCall> log = <MethodCall>[];

  setUp(() {
    log.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          log.add(methodCall);
          switch (methodCall.method) {
            case 'getPlatformVersion':
              return 'Android 14';
            case 'initialize':
              return null;
            case 'shutdown':
              return null;
            case 'updateToken':
              return null;
            case 'getConversation':
              return {
                'sid': 'CH123',
                'friendlyName': 'Test Conversation',
                'uniqueName': 'test-unique',
                'status': 'joined',
              };
            case 'getMyConversations':
              return [
                {
                  'sid': 'CH123',
                  'friendlyName': 'Test Conversation',
                  'status': 'joined',
                },
              ];
            case 'createConversation':
              return {
                'sid': 'CH456',
                'friendlyName': methodCall.arguments['friendlyName'],
                'status': 'joined',
              };
            case 'joinConversation':
              return null;
            case 'leaveConversation':
              return null;
            case 'addParticipant':
              return {
                'sid': 'MB123',
                'conversationSid': methodCall.arguments['conversationSid'],
                'identity': methodCall.arguments['identity'],
              };
            case 'removeParticipant':
              return null;
            case 'getParticipants':
              return [
                {
                  'sid': 'MB123',
                  'conversationSid': 'CH123',
                  'identity': 'user1@example.com',
                },
              ];
            case 'sendMessage':
              return {
                'sid': 'IM123',
                'conversationSid': methodCall.arguments['conversationSid'],
                'body': methodCall.arguments['body'],
                'messageIndex': 0,
              };
            case 'getMessages':
              return [
                {
                  'sid': 'IM123',
                  'conversationSid': 'CH123',
                  'body': 'Hello',
                  'messageIndex': 0,
                },
              ];
            default:
              return null;
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('getPlatformVersion', () async {
    expect(await platform.getPlatformVersion(), 'Android 14');
  });

  test('initialize and shutdown', () async {
    await platform.initialize('mock-token-xyz');
    expect(log.last.method, 'initialize');
    expect(log.last.arguments, {'token': 'mock-token-xyz'});

    await platform.shutdown();
    expect(log.last.method, 'shutdown');
  });

  test('getConversation & createConversation', () async {
    final conv = await platform.getConversation('CH123');
    expect(conv.sid, 'CH123');
    expect(conv.friendlyName, 'Test Conversation');

    final created = await platform.createConversation(friendlyName: 'New Room');
    expect(created.sid, 'CH456');
    expect(created.friendlyName, 'New Room');
  });

  test('participants & messages', () async {
    final participant = await platform.addParticipant(
      'CH123',
      'alice@test.com',
    );
    expect(participant.identity, 'alice@test.com');

    final participants = await platform.getParticipants('CH123');
    expect(participants.length, 1);
    expect(participants.first.identity, 'user1@example.com');

    final msg = await platform.sendMessage('CH123', 'Hello test!');
    expect(msg.body, 'Hello test!');

    final messages = await platform.getMessages('CH123', count: 10);
    expect(messages.length, 1);
    expect(messages.first.body, 'Hello');
  });
}
