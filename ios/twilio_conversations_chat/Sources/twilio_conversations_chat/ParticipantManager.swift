import Foundation
import Flutter
import TwilioConversationsClient

public class ParticipantManager {
    private let clientManager: ConversationsClientManager

    public init(clientManager: ConversationsClientManager) {
        self.clientManager = clientManager
    }

    public static func serializeParticipant(_ participant: TCHParticipant) -> [String: Any?] {
        let attrString = TwilioConversationErrorMapper.serializeAttributes(participant.attributes())

        return [
            "sid": participant.sid ?? "",
            "conversationSid": participant.conversation?.sid ?? "",
            "identity": participant.identity,
            "attributes": attrString,
            "lastReadMessageIndex": participant.lastReadMessageIndex?.intValue,
            "lastReadTimestamp": participant.lastReadTimestamp,
            "dateCreated": participant.dateCreated,
            "dateUpdated": participant.dateUpdated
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

    public func addParticipant(
        conversationSid: String,
        identity: String,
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

            let participantAttributes = TwilioConversationErrorMapper.toJsonAttributes(attributes)

            conversation.addParticipant(byIdentity: identity, attributes: participantAttributes) { partResult in
                DispatchQueue.main.async {
                    if partResult.isSuccessful {
                        if let participant = conversation.participant(withIdentity: identity) {
                            result(ParticipantManager.serializeParticipant(participant))
                        } else {
                            result([
                                "sid": "",
                                "conversationSid": conversation.sid ?? conversationSid,
                                "identity": identity,
                                "attributes": TwilioConversationErrorMapper.serializeAttributes(participantAttributes),
                                "lastReadMessageIndex": nil,
                                "lastReadTimestamp": nil,
                                "dateCreated": nil,
                                "dateUpdated": nil
                            ])
                        }
                    } else if let error = partResult.error {
                        TwilioConversationErrorMapper.sendError(result: result, error: error)
                    } else {
                        TwilioConversationErrorMapper.sendCustomError(
                            result: result,
                            code: TwilioConversationErrorMapper.nativeSdkError,
                            message: "Failed to add participant"
                        )
                    }
                }
            }
        }
    }

    public func removeParticipant(
        conversationSid: String,
        participantSid: String,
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

            guard let participant = conversation.participant(withSid: participantSid) else {
                DispatchQueue.main.async {
                    TwilioConversationErrorMapper.sendCustomError(
                        result: result,
                        code: TwilioConversationErrorMapper.participantNotFound,
                        message: "Participant \(participantSid) not found"
                    )
                }
                return
            }

            DispatchQueue.main.async {
                conversation.removeParticipant(participant) { [conversation, participant] removeResult in
                    _ = conversation
                    _ = participant
                    DispatchQueue.main.async {
                        if removeResult.isSuccessful {
                            result(nil)
                        } else if let error = removeResult.error {
                            TwilioConversationErrorMapper.sendError(result: result, error: error)
                        } else {
                            TwilioConversationErrorMapper.sendCustomError(
                                result: result,
                                code: TwilioConversationErrorMapper.nativeSdkError,
                                message: "Failed to remove participant"
                            )
                        }
                    }
                }
            }
        }
    }

    public func getParticipants(conversationSid: String, result: @escaping FlutterResult) {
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

            let participants = conversation.participants()
            let serialized = participants.map { ParticipantManager.serializeParticipant($0) }
            DispatchQueue.main.async {
                result(serialized)
            }
        }
    }
}
