/// Exception thrown by `twilio_conversations_chat` when a native or SDK
/// operation fails.
class TwilioConversationException implements Exception {
  /// Normalized error code (see [TwilioErrorCodes]).
  final String code;

  /// Human-readable description of the error.
  final String message;

  /// Optional platform-specific diagnostic details.
  final dynamic details;

  /// Creates a [TwilioConversationException] with [code], [message], and
  /// optional [details].
  const TwilioConversationException({
    required this.code,
    required this.message,
    this.details,
  });

  @override
  String toString() =>
      'TwilioConversationException($code): $message (details: $details)';
}

/// Normalized string error codes emitted across Android, iOS, and Web.
class TwilioErrorCodes {
  /// Authentication failed due to an invalid or malformed Access Token.
  static const String authenticationError = 'authentication_error';

  /// The client Access Token has expired and must be refreshed.
  static const String tokenExpired = 'token_expired';

  /// The client Access Token is about to expire soon.
  static const String tokenAboutToExpire = 'token_about_to_expire';

  /// Client synchronization with Twilio Conversations failed.
  static const String synchronizationFailed = 'synchronization_failed';

  /// A network or signaling connection error occurred.
  static const String connectionError = 'connection_error';

  /// The requested conversation SID or unique name was not found.
  static const String conversationNotFound = 'conversation_not_found';

  /// The requested participant was not found in the conversation.
  static const String participantNotFound = 'participant_not_found';

  /// Sending a message to a conversation failed.
  static const String messageSendFailed = 'message_send_failed';

  /// Fetching messages from a conversation failed.
  static const String messageFetchFailed = 'message_fetch_failed';

  /// An error occurred while handling attached message media.
  static const String mediaError = 'media_error';

  /// An operation was invoked before the client finished initializing.
  static const String clientNotReady = 'client_not_ready';

  /// Fallback code for unexpected native or JS SDK errors.
  static const String nativeSdkError = 'native_sdk_error';
}
