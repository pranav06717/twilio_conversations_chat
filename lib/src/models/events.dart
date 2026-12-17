import 'client_status.dart';
import 'conversation.dart';
import 'participant.dart';
import 'message.dart';

sealed class TwilioConversationEvent {
  final String eventType;
  const TwilioConversationEvent(this.eventType);

  factory TwilioConversationEvent.fromMap(Map<String, dynamic> map) {
    final type = map['eventType'] as String? ?? '';
    final data =
        map['data'] is Map
            ? Map<String, dynamic>.from(map['data'] as Map)
            : <String, dynamic>{};

    switch (type) {
      case 'clientReady':
        return ClientReadyEvent(
          status: TwilioClientSynchronizationStatus.fromString(
            data['status'] as String?,
          ),
        );

      case 'clientConnectionStateChanged':
        return ClientConnectionStateChangedEvent(
          connectionState: TwilioConnectionState.fromString(
            data['connectionState'] as String?,
          ),
        );

      case 'clientTokenAboutToExpire':
        return const ClientTokenAboutToExpireEvent();

      case 'clientTokenExpired':
        return const ClientTokenExpiredEvent();

      case 'conversationAdded':
        return ConversationAddedEvent(
          conversation: TwilioConversation.fromMap(data),
        );

      case 'conversationRemoved':
        return ConversationRemovedEvent(
          conversationSid:
              data['conversationSid'] as String? ??
              data['sid'] as String? ??
              '',
        );

      case 'conversationUpdated':
        return ConversationUpdatedEvent(
          conversation: TwilioConversation.fromMap(data),
          reason: data['reason'] as String?,
        );

      case 'conversationJoined':
        return ConversationJoinedEvent(
          conversation: TwilioConversation.fromMap(data),
        );

      case 'conversationLeft':
        return ConversationLeftEvent(
          conversationSid:
              data['conversationSid'] as String? ??
              data['sid'] as String? ??
              '',
        );

      case 'participantJoined':
        return ParticipantJoinedEvent(
          participant: TwilioParticipant.fromMap(data),
        );

      case 'participantLeft':
        return ParticipantLeftEvent(
          conversationSid: data['conversationSid'] as String? ?? '',
          participantSid:
              data['participantSid'] as String? ?? data['sid'] as String? ?? '',
        );

      case 'participantUpdated':
        return ParticipantUpdatedEvent(
          participant: TwilioParticipant.fromMap(data),
          reason: data['reason'] as String?,
        );

      case 'messageAdded':
        return MessageAddedEvent(message: TwilioMessage.fromMap(data));

      case 'messageRemoved':
        return MessageRemovedEvent(
          conversationSid: data['conversationSid'] as String? ?? '',
          messageSid:
              data['messageSid'] as String? ?? data['sid'] as String? ?? '',
        );

      case 'messageUpdated':
        return MessageUpdatedEvent(
          message: TwilioMessage.fromMap(data),
          reason: data['reason'] as String?,
        );

      case 'typingStarted':
        return TypingStartedEvent(
          conversationSid: data['conversationSid'] as String? ?? '',
          participantSid: data['participantSid'] as String?,
          identity: data['identity'] as String?,
        );

      case 'typingEnded':
        return TypingEndedEvent(
          conversationSid: data['conversationSid'] as String? ?? '',
          participantSid: data['participantSid'] as String?,
          identity: data['identity'] as String?,
        );

      case 'userUpdated':
        return UserUpdatedEvent(
          identity: data['identity'] as String? ?? '',
          friendlyName: data['friendlyName'] as String?,
          reason: data['reason'] as String?,
        );

      case 'error':
        return TwilioErrorEvent(
          code: data['code'] as String? ?? 'unknown_error',
          message: data['message'] as String? ?? 'Unknown error occurred',
          details: data['details'],
        );

      default:
        return UnknownEvent(type, data);
    }
  }
}

class ClientReadyEvent extends TwilioConversationEvent {
  final TwilioClientSynchronizationStatus status;
  const ClientReadyEvent({required this.status}) : super('clientReady');
}

class ClientConnectionStateChangedEvent extends TwilioConversationEvent {
  final TwilioConnectionState connectionState;
  const ClientConnectionStateChangedEvent({required this.connectionState})
    : super('clientConnectionStateChanged');
}

class ClientTokenAboutToExpireEvent extends TwilioConversationEvent {
  const ClientTokenAboutToExpireEvent() : super('clientTokenAboutToExpire');
}

class ClientTokenExpiredEvent extends TwilioConversationEvent {
  const ClientTokenExpiredEvent() : super('clientTokenExpired');
}

class ConversationAddedEvent extends TwilioConversationEvent {
  final TwilioConversation conversation;
  const ConversationAddedEvent({required this.conversation})
    : super('conversationAdded');
}

class ConversationRemovedEvent extends TwilioConversationEvent {
  final String conversationSid;
  const ConversationRemovedEvent({required this.conversationSid})
    : super('conversationRemoved');
}

class ConversationUpdatedEvent extends TwilioConversationEvent {
  final TwilioConversation conversation;
  final String? reason;
  const ConversationUpdatedEvent({required this.conversation, this.reason})
    : super('conversationUpdated');
}

class ConversationJoinedEvent extends TwilioConversationEvent {
  final TwilioConversation conversation;
  const ConversationJoinedEvent({required this.conversation})
    : super('conversationJoined');
}

class ConversationLeftEvent extends TwilioConversationEvent {
  final String conversationSid;
  const ConversationLeftEvent({required this.conversationSid})
    : super('conversationLeft');
}

class ParticipantJoinedEvent extends TwilioConversationEvent {
  final TwilioParticipant participant;
  const ParticipantJoinedEvent({required this.participant})
    : super('participantJoined');
}

class ParticipantLeftEvent extends TwilioConversationEvent {
  final String conversationSid;
  final String participantSid;
  const ParticipantLeftEvent({
    required this.conversationSid,
    required this.participantSid,
  }) : super('participantLeft');
}

class ParticipantUpdatedEvent extends TwilioConversationEvent {
  final TwilioParticipant participant;
  final String? reason;
  const ParticipantUpdatedEvent({required this.participant, this.reason})
    : super('participantUpdated');
}

class MessageAddedEvent extends TwilioConversationEvent {
  final TwilioMessage message;
  const MessageAddedEvent({required this.message}) : super('messageAdded');
}

class MessageRemovedEvent extends TwilioConversationEvent {
  final String conversationSid;
  final String messageSid;
  const MessageRemovedEvent({
    required this.conversationSid,
    required this.messageSid,
  }) : super('messageRemoved');
}

class MessageUpdatedEvent extends TwilioConversationEvent {
  final TwilioMessage message;
  final String? reason;
  const MessageUpdatedEvent({required this.message, this.reason})
    : super('messageUpdated');
}

class TypingStartedEvent extends TwilioConversationEvent {
  final String conversationSid;
  final String? participantSid;
  final String? identity;
  const TypingStartedEvent({
    required this.conversationSid,
    this.participantSid,
    this.identity,
  }) : super('typingStarted');
}

class TypingEndedEvent extends TwilioConversationEvent {
  final String conversationSid;
  final String? participantSid;
  final String? identity;
  const TypingEndedEvent({
    required this.conversationSid,
    this.participantSid,
    this.identity,
  }) : super('typingEnded');
}

class UserUpdatedEvent extends TwilioConversationEvent {
  final String identity;
  final String? friendlyName;
  final String? reason;
  const UserUpdatedEvent({
    required this.identity,
    this.friendlyName,
    this.reason,
  }) : super('userUpdated');
}

class TwilioErrorEvent extends TwilioConversationEvent {
  final String code;
  final String message;
  final dynamic details;
  const TwilioErrorEvent({
    required this.code,
    required this.message,
    this.details,
  }) : super('error');
}

class UnknownEvent extends TwilioConversationEvent {
  final Map<String, dynamic> data;
  const UnknownEvent(super.eventType, this.data);
}
