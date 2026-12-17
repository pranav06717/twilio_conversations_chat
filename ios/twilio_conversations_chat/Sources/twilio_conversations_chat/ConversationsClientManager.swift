import Foundation
import Flutter
import TwilioConversationsClient

public class ConversationsClientManager: NSObject, TwilioConversationsClientDelegate, FlutterStreamHandler {
    public private(set) var client: TwilioConversationsClient?
    public private(set) var isClientReady: Bool = false
    
    private var eventSink: FlutterEventSink?
    private let lifecycleQueue = DispatchQueue(label: "com.vccl.twilioconversations.lifecycle")

    public func isReady() -> Bool {
        return client != nil && isClientReady
    }

    public func initialize(token: String, result: @escaping FlutterResult) {
        lifecycleQueue.async { [weak self] in
            guard let self = self else { return }
            let properties = TwilioConversationsClientProperties()

            TwilioConversationsClient.conversationsClient(
                withToken: token,
                properties: properties,
                delegate: self
            ) { [weak self] (clientResult, createdClient) in
                guard let self = self else { return }
                if clientResult.isSuccessful, let createdClient = createdClient {
                    self.client = createdClient
                    if createdClient.synchronizationStatus == .completed {
                        self.isClientReady = true
                        self.emitEvent("clientReady", data: ["status": "completed"])
                    }
                    DispatchQueue.main.async {
                        result(nil)
                    }
                } else {
                    let error = clientResult.error
                    DispatchQueue.main.async {
                        if let error = error {
                            TwilioConversationErrorMapper.sendError(result: result, error: error)
                        } else {
                            TwilioConversationErrorMapper.sendCustomError(
                                result: result,
                                code: TwilioConversationErrorMapper.authenticationError,
                                message: "Failed to initialize Twilio Conversations client"
                            )
                        }
                    }
                }
            }
        }
    }

    public func updateToken(token: String, result: @escaping FlutterResult) {
        lifecycleQueue.async { [weak self] in
            guard let self = self, let client = self.client else {
                DispatchQueue.main.async {
                    TwilioConversationErrorMapper.sendCustomError(
                        result: result,
                        code: TwilioConversationErrorMapper.clientNotReady,
                        message: "Client is not initialized"
                    )
                }
                return
            }

            client.updateToken(token) { tokenResult in
                DispatchQueue.main.async {
                    if tokenResult.isSuccessful {
                        result(nil)
                    } else if let error = tokenResult.error {
                        TwilioConversationErrorMapper.sendError(result: result, error: error)
                    } else {
                        TwilioConversationErrorMapper.sendCustomError(
                            result: result,
                            code: TwilioConversationErrorMapper.tokenExpired,
                            message: "Failed to update token"
                        )
                    }
                }
            }
        }
    }

    public func shutdown(result: @escaping FlutterResult) {
        lifecycleQueue.async { [weak self] in
            guard let self = self else { return }
            if let client = self.client {
                client.delegate = nil
                client.shutdown()
                self.client = nil
                self.isClientReady = false
            }
            DispatchQueue.main.async {
                result(nil)
            }
        }
    }

    public func emitEvent(_ eventType: String, data: [String: Any?]) {
        DispatchQueue.main.async { [weak self] in
            self?.eventSink?([
                "eventType": eventType,
                "data": data
            ])
        }
    }

    // MARK: - FlutterStreamHandler
    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }

    // MARK: - TwilioConversationsClientDelegate
    public func conversationsClient(_ client: TwilioConversationsClient, synchronizationStatusUpdated status: TCHClientSynchronizationStatus) {
        switch status {
        case .completed:
            isClientReady = true
            emitEvent("clientReady", data: ["status": "completed"])
        case .failed:
            isClientReady = false
            emitEvent("error", data: [
                "code": TwilioConversationErrorMapper.synchronizationFailed,
                "message": "Client synchronization failed"
            ])
        case .started, .conversationsListCompleted:
            emitEvent("clientConnectionStateChanged", data: ["connectionState": "synchronizing"])
        @unknown default:
            break
        }
    }

    public func conversationsClient(_ client: TwilioConversationsClient, connectionStateUpdated state: TCHClientConnectionState) {
        var stateString = "unknown"
        switch state {
        case .connecting:
            stateString = "connecting"
        case .connected:
            stateString = "connected"
        case .reconnecting:
            stateString = "reconnecting"
        case .disconnected:
            stateString = "disconnected"
        case .denied:
            stateString = "denied"
        case .fatalError:
            stateString = "fatalError"
        case .unknown:
            stateString = "unknown"
        @unknown default:
            stateString = "unknown"
        }
        emitEvent("clientConnectionStateChanged", data: ["connectionState": stateString])
    }

    public func conversationsClientTokenWillExpire(_ client: TwilioConversationsClient) {
        emitEvent("clientTokenAboutToExpire", data: [:])
    }

    public func conversationsClientTokenExpired(_ client: TwilioConversationsClient) {
        emitEvent("clientTokenExpired", data: [:])
    }

    public func conversationsClient(_ client: TwilioConversationsClient, conversationAdded conversation: TCHConversation) {
        emitEvent("conversationAdded", data: ConversationManager.serializeConversation(conversation))
    }

    public func conversationsClient(_ client: TwilioConversationsClient, conversation: TCHConversation, updated: TCHConversationUpdate) {
        var map = ConversationManager.serializeConversation(conversation)
        map["reason"] = "\(updated.rawValue)"
        emitEvent("conversationUpdated", data: map)
    }

    public func conversationsClient(_ client: TwilioConversationsClient, conversationDeleted conversation: TCHConversation) {
        emitEvent("conversationRemoved", data: ["conversationSid": conversation.sid ?? ""])
    }

    public func conversationsClient(_ client: TwilioConversationsClient, conversation: TCHConversation, participantJoined participant: TCHParticipant) {
        emitEvent("participantJoined", data: ParticipantManager.serializeParticipant(participant))
    }

    public func conversationsClient(_ client: TwilioConversationsClient, conversation: TCHConversation, participant: TCHParticipant, updated: TCHParticipantUpdate) {
        var map = ParticipantManager.serializeParticipant(participant)
        map["reason"] = "\(updated.rawValue)"
        emitEvent("participantUpdated", data: map)
    }

    public func conversationsClient(_ client: TwilioConversationsClient, conversation: TCHConversation, participantLeft participant: TCHParticipant) {
        emitEvent("participantLeft", data: [
            "conversationSid": conversation.sid ?? "",
            "participantSid": participant.sid ?? ""
        ])
    }

    public func conversationsClient(_ client: TwilioConversationsClient, conversation: TCHConversation, messageAdded message: TCHMessage) {
        emitEvent("messageAdded", data: MessageManager.serializeMessage(message, conversationSid: conversation.sid))
    }

    public func conversationsClient(_ client: TwilioConversationsClient, conversation: TCHConversation, message: TCHMessage, updated: TCHMessageUpdate) {
        var map = MessageManager.serializeMessage(message, conversationSid: conversation.sid)
        map["reason"] = "\(updated.rawValue)"
        emitEvent("messageUpdated", data: map)
    }

    public func conversationsClient(_ client: TwilioConversationsClient, conversation: TCHConversation, messageDeleted message: TCHMessage) {
        emitEvent("messageRemoved", data: [
            "conversationSid": conversation.sid ?? "",
            "messageSid": message.sid ?? ""
        ])
    }

    public func conversationsClient(_ client: TwilioConversationsClient, typingStartedOn conversation: TCHConversation, participant: TCHParticipant) {
        emitEvent("typingStarted", data: [
            "conversationSid": conversation.sid ?? "",
            "participantSid": participant.sid ?? "",
            "identity": participant.identity ?? ""
        ])
    }

    public func conversationsClient(_ client: TwilioConversationsClient, typingEndedOn conversation: TCHConversation, participant: TCHParticipant) {
        emitEvent("typingEnded", data: [
            "conversationSid": conversation.sid ?? "",
            "participantSid": participant.sid ?? "",
            "identity": participant.identity ?? ""
        ])
    }

    public func conversationsClient(_ client: TwilioConversationsClient, user: TCHUser, updated: TCHUserUpdate) {
        emitEvent("userUpdated", data: [
            "identity": user.identity ?? "",
            "friendlyName": user.friendlyName ?? "",
            "reason": "\(updated.rawValue)"
        ])
    }

    public func conversationsClient(_ client: TwilioConversationsClient, errorReceived error: TCHError) {
        emitEvent("error", data: TwilioConversationErrorMapper.toErrorMap(error))
    }
}
