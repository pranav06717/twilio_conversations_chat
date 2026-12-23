enum TwilioClientSynchronizationStatus {
  unknown,
  synchronizing,
  completed,
  failed;

  String get value => toString().split('.').last;

  static TwilioClientSynchronizationStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'synchronizing':
        return TwilioClientSynchronizationStatus.synchronizing;
      case 'completed':
        return TwilioClientSynchronizationStatus.completed;
      case 'failed':
        return TwilioClientSynchronizationStatus.failed;
      default:
        return TwilioClientSynchronizationStatus.unknown;
    }
  }
}

enum TwilioConnectionState {
  unknown,
  connecting,
  synchronizing,
  connected,
  reconnecting,
  disconnected,
  denied,
  error,
  fatalError;

  String get value => toString().split('.').last;

  static TwilioConnectionState fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'connecting':
        return TwilioConnectionState.connecting;
      case 'synchronizing':
        return TwilioConnectionState.synchronizing;
      case 'connected':
        return TwilioConnectionState.connected;
      case 'reconnecting':
        return TwilioConnectionState.reconnecting;
      case 'disconnected':
        return TwilioConnectionState.disconnected;
      case 'denied':
        return TwilioConnectionState.denied;
      case 'error':
        return TwilioConnectionState.error;
      case 'fatalerror':
      case 'fatal_error':
        return TwilioConnectionState.fatalError;
      default:
        return TwilioConnectionState.unknown;
    }
  }
}

enum TwilioConversationStatus {
  unknown,
  joined,
  notParticipating;

  String get value {
    switch (this) {
      case TwilioConversationStatus.joined:
        return 'joined';
      case TwilioConversationStatus.notParticipating:
        return 'notParticipating';
      case TwilioConversationStatus.unknown:
        return 'unknown';
    }
  }

  static TwilioConversationStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'joined':
        return TwilioConversationStatus.joined;
      case 'notparticipating':
      case 'not_participating':
        return TwilioConversationStatus.notParticipating;
      default:
        return TwilioConversationStatus.unknown;
    }
  }
}
