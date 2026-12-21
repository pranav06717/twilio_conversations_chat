/// Flutter plugin for Twilio Conversations real-time chat, participants, and
/// messaging across Android, iOS, and Web.
library;

export 'src/models/client_status.dart';
export 'src/models/conversation.dart';
export 'src/models/participant.dart';
export 'src/models/message.dart';
export 'src/models/events.dart';
export 'src/models/errors.dart';
export 'twilio_conversations_chat_platform_interface.dart';

import 'src/models/conversation.dart';
import 'src/models/participant.dart';
import 'src/models/message.dart';
import 'src/models/events.dart';
import 'twilio_conversations_chat_platform_interface.dart';

/// Top-level facade for interacting with Twilio Conversations across Android,
/// iOS, and Web.
class TwilioConversations {
  /// Creates a [TwilioConversations] facade instance.
  TwilioConversations();

  /// Shared singleton instance of [TwilioConversations].
  static final TwilioConversations instance = TwilioConversations();

  /// Returns the underlying platform version string, or `null` if unavailable.
  Future<String?> getPlatformVersion() {
    return TwilioConversationsPlatform.instance.getPlatformVersion();
  }

  /// Initialize Twilio Conversations client with an Access Token.
  Future<void> initialize(String token) {
    return TwilioConversationsPlatform.instance.initialize(token);
  }

  /// Shutdown the Twilio client and release all native resources.
  Future<void> shutdown() {
    return TwilioConversationsPlatform.instance.shutdown();
  }

  /// Update the client's Access Token before or after expiration.
  Future<void> updateToken(String token) {
    return TwilioConversationsPlatform.instance.updateToken(token);
  }

  /// Fetch a conversation by its SID or unique name.
  Future<TwilioConversation> getConversation(String sidOrUniqueName) {
    return TwilioConversationsPlatform.instance.getConversation(
      sidOrUniqueName,
    );
  }

  /// Fetch all conversations the current user is participating in.
  Future<List<TwilioConversation>> getMyConversations() {
    return TwilioConversationsPlatform.instance.getMyConversations();
  }

  /// Create a new conversation.
  Future<TwilioConversation> createConversation({
    String? friendlyName,
    String? uniqueName,
    Map<String, dynamic>? attributes,
  }) {
    return TwilioConversationsPlatform.instance.createConversation(
      friendlyName: friendlyName,
      uniqueName: uniqueName,
      attributes: attributes,
    );
  }

  /// Join an existing conversation.
  Future<void> joinConversation(String conversationSid) {
    return TwilioConversationsPlatform.instance.joinConversation(
      conversationSid,
    );
  }

  /// Leave a conversation.
  Future<void> leaveConversation(String conversationSid) {
    return TwilioConversationsPlatform.instance.leaveConversation(
      conversationSid,
    );
  }

  /// Add a participant to a conversation by identity.
  Future<TwilioParticipant> addParticipant(
    String conversationSid,
    String identity, {
    Map<String, dynamic>? attributes,
  }) {
    return TwilioConversationsPlatform.instance.addParticipant(
      conversationSid,
      identity,
      attributes: attributes,
    );
  }

  /// Remove a participant from a conversation by participant SID.
  Future<void> removeParticipant(
    String conversationSid,
    String participantSid,
  ) {
    return TwilioConversationsPlatform.instance.removeParticipant(
      conversationSid,
      participantSid,
    );
  }

  /// List all participants in a conversation.
  Future<List<TwilioParticipant>> getParticipants(String conversationSid) {
    return TwilioConversationsPlatform.instance.getParticipants(
      conversationSid,
    );
  }

  /// Send a text message to a conversation.
  Future<TwilioMessage> sendMessage(
    String conversationSid,
    String body, {
    Map<String, dynamic>? attributes,
  }) {
    return TwilioConversationsPlatform.instance.sendMessage(
      conversationSid,
      body,
      attributes: attributes,
    );
  }

  /// Retrieve messages from a conversation.
  Future<List<TwilioMessage>> getMessages(
    String conversationSid, {
    int? count,
  }) {
    return TwilioConversationsPlatform.instance.getMessages(
      conversationSid,
      count: count,
    );
  }

  /// Stream of normalized Twilio Conversations events.
  Stream<TwilioConversationEvent> get events =>
      TwilioConversationsPlatform.instance.events;
}
