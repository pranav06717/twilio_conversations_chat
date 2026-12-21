import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'src/models/conversation.dart';
import 'src/models/participant.dart';
import 'src/models/message.dart';
import 'src/models/events.dart';
import 'twilio_conversations_chat_method_channel.dart';

/// Platform interface that platform-specific implementations of
/// `twilio_conversations_chat` must extend.
abstract class TwilioConversationsPlatform extends PlatformInterface {
  /// Constructs a [TwilioConversationsPlatform].
  TwilioConversationsPlatform() : super(token: _token);

  static final Object _token = Object();

  static TwilioConversationsPlatform _instance =
      MethodChannelTwilioConversations();

  /// The default instance of [TwilioConversationsPlatform] to use.
  ///
  /// Defaults to [MethodChannelTwilioConversations] on mobile platforms and is
  /// overridden by `TwilioConversationsWeb` on the web.
  static TwilioConversationsPlatform get instance => _instance;

  /// Sets the active [TwilioConversationsPlatform] implementation.
  ///
  /// Platform implementations must extend [TwilioConversationsPlatform] rather
  /// than implement it directly.
  static set instance(TwilioConversationsPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Returns the underlying platform version string, or `null` if unavailable.
  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }

  /// Initializes the Twilio Conversations client with an Access Token.
  Future<void> initialize(String token) {
    throw UnimplementedError('initialize() has not been implemented.');
  }

  /// Shuts down the Twilio Conversations client and releases resources.
  Future<void> shutdown() {
    throw UnimplementedError('shutdown() has not been implemented.');
  }

  /// Updates the client's Access Token before or after expiration.
  Future<void> updateToken(String token) {
    throw UnimplementedError('updateToken() has not been implemented.');
  }

  /// Fetches a conversation by its SID or unique name.
  Future<TwilioConversation> getConversation(String sidOrUniqueName) {
    throw UnimplementedError('getConversation() has not been implemented.');
  }

  /// Fetches all conversations the current user is participating in.
  Future<List<TwilioConversation>> getMyConversations() {
    throw UnimplementedError('getMyConversations() has not been implemented.');
  }

  /// Creates a new conversation with optional names and custom attributes.
  Future<TwilioConversation> createConversation({
    String? friendlyName,
    String? uniqueName,
    Map<String, dynamic>? attributes,
  }) {
    throw UnimplementedError('createConversation() has not been implemented.');
  }

  /// Joins the conversation identified by [conversationSid].
  Future<void> joinConversation(String conversationSid) {
    throw UnimplementedError('joinConversation() has not been implemented.');
  }

  /// Leaves the conversation identified by [conversationSid].
  Future<void> leaveConversation(String conversationSid) {
    throw UnimplementedError('leaveConversation() has not been implemented.');
  }

  /// Adds a participant with [identity] to [conversationSid].
  Future<TwilioParticipant> addParticipant(
    String conversationSid,
    String identity, {
    Map<String, dynamic>? attributes,
  }) {
    throw UnimplementedError('addParticipant() has not been implemented.');
  }

  /// Removes [participantSid] from [conversationSid].
  Future<void> removeParticipant(
    String conversationSid,
    String participantSid,
  ) {
    throw UnimplementedError('removeParticipant() has not been implemented.');
  }

  /// Lists all participants in [conversationSid].
  Future<List<TwilioParticipant>> getParticipants(String conversationSid) {
    throw UnimplementedError('getParticipants() has not been implemented.');
  }

  /// Sends a text message with [body] to [conversationSid].
  Future<TwilioMessage> sendMessage(
    String conversationSid,
    String body, {
    Map<String, dynamic>? attributes,
  }) {
    throw UnimplementedError('sendMessage() has not been implemented.');
  }

  /// Retrieves messages from [conversationSid], optionally limited to [count].
  Future<List<TwilioMessage>> getMessages(
    String conversationSid, {
    int? count,
  }) {
    throw UnimplementedError('getMessages() has not been implemented.');
  }

  /// Broadcast stream of normalized [TwilioConversationEvent] updates.
  Stream<TwilioConversationEvent> get events {
    throw UnimplementedError('events has not been implemented.');
  }
}
