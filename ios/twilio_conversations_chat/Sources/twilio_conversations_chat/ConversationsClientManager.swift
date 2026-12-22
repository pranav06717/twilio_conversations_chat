import Foundation
import Flutter
import TwilioConversationsClient

public class ConversationsClientManager: NSObject, TwilioConversationsClientDelegate, FlutterStreamHandler {
    public private(set) var client: TwilioConversationsClient?
    public private(set) var isClientReady: Bool = false
    
    private var eventSink: FlutterEventSink?
    private let lifecycleQueue = DispatchQueue(label: "com.vccl.twilioconversations.lifecycle")
    private var pendingInitResult: FlutterResult?
    private var initTimeoutWorkItem: DispatchWorkItem?
    private var initGeneration: UInt64 = 0
    private let initTimeoutSeconds: TimeInterval = 15.0

    public func isReady() -> Bool {
        return client != nil && isClientReady
    }

    private func finishInitializeLocked(with error: FlutterError?) {
        initTimeoutWorkItem?.cancel()
        initTimeoutWorkItem = nil
        guard let callback = pendingInitResult else { return }
        pendingInitResult = nil
        DispatchQueue.main.async {
            if let error = error {
                callback(error)
            } else {
                callback(nil)
            }
        }
    }

    private func teardownClientLocked() {
        if let existing = client {
            existing.delegate = nil
            existing.shutdown()
            client = nil
        }
        isClientReady = false
    }

    public func initialize(token: String, result: @escaping FlutterResult) {
        lifecycleQueue.async { [weak self] in
            guard let self = self else { return }

            self.initGeneration &+= 1
            let generation = self.initGeneration

            self.finishInitializeLocked(with: FlutterError(
                code: TwilioConversationErrorMapper.clientNotReady,
                message: "Initialization superseded by a new initialize call",
                details: nil
            ))
            self.teardownClientLocked()
            self.pendingInitResult = result

            let properties = TwilioConversationsClientProperties()

            TwilioConversationsClient.conversationsClient(
                withToken: token,
                properties: properties,
                delegate: self
            ) { [weak self] (clientResult, createdClient) in
                guard let self = self else { return }
                self.lifecycleQueue.async {
                    guard generation == self.initGeneration else {
                        if let orphanedClient = createdClient {
                            orphanedClient.delegate = nil
                            orphanedClient.shutdown()
                        }
                        return
                    }

                    if clientResult.isSuccessful, let createdClient = createdClient {
                        self.client = createdClient
                        if createdClient.synchronizationStatus == .completed {
                            self.isClientReady = true
                            self.emitEvent("clientReady", data: ["status": "completed"])
                            self.finishInitializeLocked(with: nil)
                        } else if createdClient.synchronizationStatus == .failed {
                            self.isClientReady = false
                            self.finishInitializeLocked(with: FlutterError(
                                code: TwilioConversationErrorMapper.synchronizationFailed,
                                message: "Client synchronization failed",
                                details: nil
                            ))
                        } else {
                            let timeoutItem = DispatchWorkItem { [weak self] in
                                guard let self = self, generation == self.initGeneration else { return }
                                self.finishInitializeLocked(with: FlutterError(
                                    code: TwilioConversationErrorMapper.synchronizationFailed,
                                    message: "Timed out waiting for client synchronization",
                                    details: nil
                                ))
                            }
                            self.initTimeoutWorkItem = timeoutItem
                            self.lifecycleQueue.asyncAfter(deadline: .now() + self.initTimeoutSeconds, execute: timeoutItem)
                        }
                    } else {
                        let flutterError: FlutterError
                        if let error = clientResult.error {
                            flutterError = FlutterError(
                                code: TwilioConversationErrorMapper.toErrorCode(error),
                                message: error.localizedDescription,
                                details: ["code": error.code]
                            )
                        } else {
                            flutterError = FlutterError(
                                code: TwilioConversationErrorMapper.authenticationError,
                                message: "Failed to initialize Twilio Conversations client",
                                details: nil
                            )
                        }
                        self.finishInitializeLocked(with: flutterError)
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
            self.initGeneration &+= 1
            self.finishInitializeLocked(with: FlutterError(
                code: TwilioConversationErrorMapper.clientNotReady,
                message: "Client was shut down during initialization",
                details: nil
            ))
            self.teardownClientLocked()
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

    // MARK: - Update Reason Mappers
    private static func mapConversationUpdate(_ updated: TCHConversationUpdate) -> String {
        switch updated {
        case .status:
            return "STATUS"
        case .friendlyName:
            return "FRIENDLY_NAME"
        case .attributes:
            return "ATTRIBUTES"
        case .uniqueName:
            return "UNIQUE_NAME"
        @unknown default:
            return "\(updated.rawValue)"
        }
    }

    private static func mapParticipantUpdate(_ updated: TCHParticipantUpdate) -> String {
        switch updated {
        case .attributes:
            return "ATTRIBUTES"
        case .lastReadMessageIndex:
            return "LAST_READ_MESSAGE_INDEX"
        case .lastReadTimestamp:
            return "LAST_READ_TIMESTAMP"
        @unknown default:
            return "\(updated.rawValue)"
        }
    }

    private static func mapMessageUpdate(_ updated: TCHMessageUpdate) -> String {
        switch updated {
        case .body:
            return "BODY"
        case .attributes:
            return "ATTRIBUTES"
        case .deliveryReceipt:
            return "DELIVERY_RECEIPT"
        @unknown default:
            return "\(updated.rawValue)"
        }
    }

    private static func mapUserUpdate(_ updated: TCHUserUpdate) -> String {
        switch updated {
        case .friendlyName:
            return "FRIENDLY_NAME"
        case .attributes:
            return "ATTRIBUTES"
        case .reachabilityOnline:
            return "REACHABILITY_ONLINE"
        @unknown default:
            return "\(updated.rawValue)"
        }
    }

    // MARK: - TwilioConversationsClientDelegate
    public func conversationsClient(_ client: TwilioConversationsClient, synchronizationStatusUpdated status: TCHClientSynchronizationStatus) {
        lifecycleQueue.async { [weak self] in
            guard let self = self else { return }
            if let current = self.client, current !== client {
                return
            }

            switch status {
            case .completed:
                self.isClientReady = true
                self.emitEvent("clientReady", data: ["status": "completed"])
                self.finishInitializeLocked(with: nil)
            case .failed:
                self.isClientReady = false
                self.emitEvent("error", data: [
                    "code": TwilioConversationErrorMapper.synchronizationFailed,
                    "message": "Client synchronization failed"
                ])
                self.finishInitializeLocked(with: FlutterError(
                    code: TwilioConversationErrorMapper.synchronizationFailed,
                    message: "Client synchronization failed",
                    details: nil
                ))
            case .started, .conversationsListCompleted:
                self.emitEvent("clientConnectionStateChanged", data: ["connectionState": "synchronizing"])
            @unknown default:
                break
            }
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
        map["reason"] = ConversationsClientManager.mapConversationUpdate(updated)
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
        map["reason"] = ConversationsClientManager.mapParticipantUpdate(updated)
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
        map["reason"] = ConversationsClientManager.mapMessageUpdate(updated)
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
            "reason": ConversationsClientManager.mapUserUpdate(updated)
        ])
    }

    public func conversationsClient(_ client: TwilioConversationsClient, errorReceived error: TCHError) {
        emitEvent("error", data: TwilioConversationErrorMapper.toErrorMap(error))
    }
}
