import Foundation
import Flutter
import TwilioConversationsClient

public class MessageManager {
    private let clientManager: ConversationsClientManager

    public init(clientManager: ConversationsClientManager) {
        self.clientManager = clientManager
    }

    public static func serializeMessage(_ message: TCHMessage, conversationSid: String? = nil) -> [String: Any?] {
        let attrString = TwilioConversationErrorMapper.serializeAttributes(message.attributes())

        let mediaList = message.attachedMedia
        let hasMedia = !mediaList.isEmpty
        let firstMedia = mediaList.first

        return [
            "sid": message.sid ?? "",
            "conversationSid": conversationSid ?? message.participant?.conversation?.sid ?? "",
            "author": message.author,
            "body": message.body,
            "messageIndex": message.index?.intValue ?? 0,
            "attributes": attrString,
            "dateCreated": message.dateCreated,
            "dateUpdated": message.dateUpdated,
            "hasMedia": hasMedia,
            "mediaContentType": firstMedia?.contentType,
            "mediaSid": firstMedia?.sid,
            "mediaFilename": firstMedia?.filename,
            "mediaSize": firstMedia != nil ? Int(firstMedia!.size) : nil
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

    public func sendMessage(
        conversationSid: String,
        body: String,
        attributes: [String: Any?]?,
        result: @escaping FlutterResult
    ) {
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

            let builder = conversation.prepareMessage().setBody(body)
            if let jsonAttributes = TwilioConversationErrorMapper.toJsonAttributes(attributes) {
                var attrError: TCHError? = nil
                _ = builder.setAttributes(jsonAttributes, error: &attrError)
                if let attrError = attrError {
                    DispatchQueue.main.async {
                        TwilioConversationErrorMapper.sendError(result: result, error: attrError)
                    }
                    return
                }
            }

            _ = builder.buildAndSend { (msgResult, message) in
                DispatchQueue.main.async {
                    if msgResult.isSuccessful, let message = message {
                        result(MessageManager.serializeMessage(message, conversationSid: conversation.sid ?? conversationSid))
                    } else if let error = msgResult.error {
                        TwilioConversationErrorMapper.sendError(result: result, error: error)
                    } else {
                        TwilioConversationErrorMapper.sendCustomError(
                            result: result,
                            code: TwilioConversationErrorMapper.messageSendFailed,
                            message: "Failed to send message"
                        )
                    }
                }
            }
        }
    }

    public func getMessages(
        conversationSid: String,
        count: Int?,
        result: @escaping FlutterResult
    ) {
        guard checkReady(result: result), let client = clientManager.client else { return }

        let messageCount = UInt(max(count ?? 50, 0))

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

            conversation.getLastMessages(withCount: messageCount) { (msgResult, messages) in
                DispatchQueue.main.async {
                    if msgResult.isSuccessful, let messages = messages {
                        let resolvedSid = conversation.sid ?? conversationSid
                        let serialized = messages.map {
                            MessageManager.serializeMessage($0, conversationSid: resolvedSid)
                        }
                        result(serialized)
                    } else if let error = msgResult.error {
                        TwilioConversationErrorMapper.sendError(result: result, error: error)
                    } else {
                        result([])
                    }
                }
            }
        }
    }
}
