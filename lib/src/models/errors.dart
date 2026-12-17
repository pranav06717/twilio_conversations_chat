class TwilioConversationException implements Exception {
  final String code;
  final String message;
  final dynamic details;

  const TwilioConversationException({
    required this.code,
    required this.message,
    this.details,
  });

  @override
  String toString() =>
      'TwilioConversationException($code): $message (details: $details)';
}

class TwilioErrorCodes {
  static const String authenticationError = 'authentication_error';
  static const String tokenExpired = 'token_expired';
  static const String tokenAboutToExpire = 'token_about_to_expire';
  static const String synchronizationFailed = 'synchronization_failed';
  static const String connectionError = 'connection_error';
  static const String conversationNotFound = 'conversation_not_found';
  static const String participantNotFound = 'participant_not_found';
  static const String messageSendFailed = 'message_send_failed';
  static const String messageFetchFailed = 'message_fetch_failed';
  static const String mediaError = 'media_error';
  static const String clientNotReady = 'client_not_ready';
  static const String nativeSdkError = 'native_sdk_error';
}
