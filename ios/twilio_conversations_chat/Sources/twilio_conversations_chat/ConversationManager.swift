import Foundation
import Flutter
import TwilioConversationsClient

public class ConversationManager {
    private let clientManager: ConversationsClientManager

    public init(clientManager: ConversationsClientManager) {
        self.clientManager = clientManager
    }

    public static func serializeConversation(_ conversation: TCHConversation) -> [String: Any?] {
        var statusStr = "unknown"
        switch conversation.status {
        case .joined:
            statusStr = "joined"
        case .notParticipating:
            statusStr = "notParticipating"
        @unknown default:
            statusStr = "unknown"
        }

        let attrString = TwilioConversationErrorMapper.serializeAttributes(conversation.attributes())
        let lastMessageDateStr = conversation.lastMessageDate.map { ISO8601DateFormatter().string(from: $0) }

        return [
            "sid": conversation.sid ?? "",
            "uniqueName": conversation.uniqueName,
            "friendlyName": conversation.friendlyName,
            "attributes": attrString,
            "status": statusStr,
            "dateCreated": conversation.dateCreated,
            "dateUpdated": conversation.dateUpdated,
            "lastMessageDate": lastMessageDateStr,
            "lastMessageIndex": conversation.lastMessageIndex?.intValue
        ]
    }

    private func checkReady(result: @escaping FlutterResult) -> Bool {
        guard clientManager.isReady() else {
            let message = clientManager.client == nil
                ? "ConversationsClient is not initialized"
                : "ConversationsClient is not synchronized yet"
            TwilioConversationErrorMapper.sendCustomError(
                result: result,
                code: TwilioConversationErrorMapper.clientNotReady,
                message: message
            )
            return false
        }
        return true
    }

    public func getConversation(sidOrUniqueName: String, result: @escaping FlutterResult) {
        guard checkReady(result: result), let client = clientManager.client else { return }

        client.conversation(withSidOrUniqueName: sidOrUniqueName) { (convResult, conversation) in
            DispatchQueue.main.async {
                if convResult.isSuccessful, let conversation = conversation {
                    result(ConversationManager.serializeConversation(conversation))
                } else if let error = convResult.error {
                    TwilioConversationErrorMapper.sendError(result: result, error: error)
                } else {
                    TwilioConversationErrorMapper.sendCustomError(
                        result: result,
                        code: TwilioConversationErrorMapper.conversationNotFound,
                        message: "Conversation \(sidOrUniqueName) not found"
                    )
                }
            }
        }
    }

    public func getMyConversations(result: @escaping FlutterResult) {
        guard checkReady(result: result), let client = clientManager.client else { return }

        let conversations = client.myConversations() ?? []
        let serialized = conversations.map { ConversationManager.serializeConversation($0) }
        DispatchQueue.main.async {
            result(serialized)
        }
    }

    public func createConversation(
        friendlyName: String?,
        uniqueName: String?,
        attributes: [String: Any?]?,
        result: @escaping FlutterResult
    ) {
        guard checkReady(result: result), let client = clientManager.client else { return }

        var options: [String: Any] = [:]
        if let friendlyName = friendlyName {
            options[TCHConversationOptionFriendlyName] = friendlyName
        }
        if let uniqueName = uniqueName {
            options[TCHConversationOptionUniqueName] = uniqueName
        }
        if let jsonAttributes = TwilioConversationErrorMapper.toJsonAttributes(attributes) {
            options[TCHConversationOptionAttributes] = jsonAttributes
        }

        client.createConversation(options: options) { (convResult, conversation) in
            if convResult.isSuccessful, let conversation = conversation {
                conversation.join { joinResult in
                    if !joinResult.isSuccessful {
                        let joinMsg = joinResult.error?.localizedDescription ?? "unknown error"
                        NSLog("TwilioConversations: Created conversation %@ but auto-join failed: %@", conversation.sid ?? "", joinMsg)
                    }
                    DispatchQueue.main.async {
                        result(ConversationManager.serializeConversation(conversation))
                    }
                }
            } else {
                DispatchQueue.main.async {
                    if let error = convResult.error {
                        TwilioConversationErrorMapper.sendError(result: result, error: error)
                    } else {
                        TwilioConversationErrorMapper.sendCustomError(
                            result: result,
                            code: TwilioConversationErrorMapper.nativeSdkError,
                            message: "Failed to create conversation"
                        )
                    }
                }
            }
        }
    }

    public func joinConversation(conversationSid: String, result: @escaping FlutterResult) {
        guard checkReady(result: result), let client = clientManager.client else { return }

        client.conversation(withSidOrUniqueName: conversationSid) { (convResult, conversation) in
            guard convResult.isSuccessful, let conversation = conversation else {
                DispatchQueue.main.async {
                    if let error = convResult.error {
                        TwilioConversationErrorMapper.sendError(result: result, error: error)
                    } else {
                        TwilioConversationErrorMapper.sendCustomError(
                            result: result,
                            code: TwilioConversationErrorMapper.conversationNotFound,
                            message: "Conversation \(conversationSid) not found"
                        )
                    }
                }
                return
            }

            DispatchQueue.main.async {
                var completed = false
                let timeoutItem = DispatchWorkItem {
                    guard !completed else { return }
                    completed = true
                    TwilioConversationErrorMapper.sendCustomError(
                        result: result,
                        code: TwilioConversationErrorMapper.nativeSdkError,
                        message: "Timed out waiting to join conversation \(conversationSid)"
                    )
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 15.0, execute: timeoutItem)

                conversation.join { [conversation] joinResult in
                    _ = conversation
                    DispatchQueue.main.async {
                        guard !completed else { return }
                        completed = true
                        timeoutItem.cancel()
                        if joinResult.isSuccessful {
                            result(nil)
                        } else if let error = joinResult.error {
                            TwilioConversationErrorMapper.sendError(result: result, error: error)
                        } else {
                            TwilioConversationErrorMapper.sendCustomError(
                                result: result,
                                code: TwilioConversationErrorMapper.nativeSdkError,
                                message: "Failed to join conversation"
                            )
                        }
                    }
                }
            }
        }
    }

    public func leaveConversation(conversationSid: String, result: @escaping FlutterResult) {
        guard checkReady(result: result), let client = clientManager.client else { return }

        client.conversation(withSidOrUniqueName: conversationSid) { (convResult, conversation) in
            guard convResult.isSuccessful, let conversation = conversation else {
                DispatchQueue.main.async {
                    if let error = convResult.error {
                        TwilioConversationErrorMapper.sendError(result: result, error: error)
                    } else {
                        TwilioConversationErrorMapper.sendCustomError(
                            result: result,
                            code: TwilioConversationErrorMapper.conversationNotFound,
                            message: "Conversation \(conversationSid) not found"
                        )
                    }
                }
                return
            }

            DispatchQueue.main.async {
                var completed = false
                let timeoutItem = DispatchWorkItem {
                    guard !completed else { return }
                    completed = true
                    TwilioConversationErrorMapper.sendCustomError(
                        result: result,
                        code: TwilioConversationErrorMapper.nativeSdkError,
                        message: "Timed out waiting to leave conversation \(conversationSid)"
                    )
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 15.0, execute: timeoutItem)

                conversation.leave { [conversation] leaveResult in
                    _ = conversation
                    DispatchQueue.main.async {
                        guard !completed else { return }
                        completed = true
                        timeoutItem.cancel()
                        if leaveResult.isSuccessful {
                            result(nil)
                        } else if let error = leaveResult.error {
                            TwilioConversationErrorMapper.sendError(result: result, error: error)
                        } else {
                            TwilioConversationErrorMapper.sendCustomError(
                                result: result,
                                code: TwilioConversationErrorMapper.nativeSdkError,
                                message: "Failed to leave conversation"
                            )
                        }
                    }
                }
            }
        }
    }
}
