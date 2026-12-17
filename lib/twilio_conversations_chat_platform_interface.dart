import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'src/models/conversation.dart';
import 'src/models/participant.dart';
import 'src/models/message.dart';
import 'src/models/events.dart';
import 'twilio_conversations_chat_method_channel.dart';

abstract class TwilioConversationsPlatform extends PlatformInterface {
  TwilioConversationsPlatform() : super(token: _token);

  static final Object _token = Object();

  static TwilioConversationsPlatform _instance =
      MethodChannelTwilioConversations();

  static TwilioConversationsPlatform get instance => _instance;

  static set instance(TwilioConversationsPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }

  Future<void> initialize(String token) {
    throw UnimplementedError('initialize() has not been implemented.');
  }

  Future<void> shutdown() {
    throw UnimplementedError('shutdown() has not been implemented.');
  }

  Future<void> updateToken(String token) {
    throw UnimplementedError('updateToken() has not been implemented.');
  }

  Future<TwilioConversation> getConversation(String sidOrUniqueName) {
    throw UnimplementedError('getConversation() has not been implemented.');
  }

  Future<List<TwilioConversation>> getMyConversations() {
    throw UnimplementedError('getMyConversations() has not been implemented.');
  }

  Future<TwilioConversation> createConversation({
    String? friendlyName,
    String? uniqueName,
    Map<String, dynamic>? attributes,
  }) {
    throw UnimplementedError('createConversation() has not been implemented.');
  }

  Future<void> joinConversation(String conversationSid) {
    throw UnimplementedError('joinConversation() has not been implemented.');
  }

  Future<void> leaveConversation(String conversationSid) {
    throw UnimplementedError('leaveConversation() has not been implemented.');
  }

  Future<TwilioParticipant> addParticipant(
    String conversationSid,
    String identity, {
    Map<String, dynamic>? attributes,
  }) {
    throw UnimplementedError('addParticipant() has not been implemented.');
  }

  Future<void> removeParticipant(
    String conversationSid,
    String participantSid,
  ) {
    throw UnimplementedError('removeParticipant() has not been implemented.');
  }

  Future<List<TwilioParticipant>> getParticipants(String conversationSid) {
    throw UnimplementedError('getParticipants() has not been implemented.');
  }

  Future<TwilioMessage> sendMessage(
    String conversationSid,
    String body, {
    Map<String, dynamic>? attributes,
  }) {
    throw UnimplementedError('sendMessage() has not been implemented.');
  }

  Future<List<TwilioMessage>> getMessages(
    String conversationSid, {
    int? count,
  }) {
    throw UnimplementedError('getMessages() has not been implemented.');
  }

  Stream<TwilioConversationEvent> get events {
    throw UnimplementedError('events has not been implemented.');
  }
}
