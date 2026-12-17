import Foundation
import Flutter
import TwilioConversationsClient

enum TwilioConversationErrorMapper {
    static let authenticationError = "authentication_error"
    static let tokenExpired = "token_expired"
    static let tokenAboutToExpire = "token_about_to_expire"
    static let synchronizationFailed = "synchronization_failed"
    static let connectionError = "connection_error"
    static let conversationNotFound = "conversation_not_found"
    static let participantNotFound = "participant_not_found"
    static let messageSendFailed = "message_send_failed"
    static let messageFetchFailed = "message_fetch_failed"
    static let mediaError = "media_error"
    static let clientNotReady = "client_not_ready"
    static let nativeSdkError = "native_sdk_error"

    static func toErrorCode(_ error: TCHError?) -> String {
        guard let error = error else { return nativeSdkError }
        switch error.code {
        case 20101, 20104, 20107:
            return tokenExpired
        case 20102, 20103:
            return authenticationError
        case 50100, 50107:
            return conversationNotFound
        case 50400, 50401:
            return participantNotFound
        case 50300:
            return messageSendFailed
        case 50303:
            return messageFetchFailed
        case 50000:
            return synchronizationFailed
        default:
            let desc = error.localizedDescription.lowercased()
            if desc.contains("token") && desc.contains("expired") {
                return tokenExpired
            } else if desc.contains("auth") || desc.contains("token") {
                return authenticationError
            } else if desc.contains("conversation") && desc.contains("not found") {
                return conversationNotFound
            } else if desc.contains("participant") && desc.contains("not found") {
                return participantNotFound
            } else if desc.contains("synchroniz") {
                return synchronizationFailed
            }
            return nativeSdkError
        }
    }

    static func toErrorMap(_ error: TCHError) -> [String: Any?] {
        return [
            "code": toErrorCode(error),
            "nativeCode": error.code,
            "message": error.localizedDescription
        ]
    }

    static func sendError(result: @escaping FlutterResult, error: TCHError) {
        let code = toErrorCode(error)
        result(FlutterError(
            code: code,
            message: error.localizedDescription,
            details: ["code": error.code]
        ))
    }

    static func sendCustomError(result: @escaping FlutterResult, code: String, message: String, details: Any? = nil) {
        result(FlutterError(
            code: code,
            message: message,
            details: details
        ))
    }

    static func toJsonAttributes(_ attributes: [String: Any?]?) -> TCHJsonAttributes? {
        guard let attributes = attributes, !attributes.isEmpty else { return nil }
        var cleaned: [String: Any] = [:]
        for (key, value) in attributes {
            cleaned[key] = value ?? NSNull()
        }
        return TCHJsonAttributes(dictionary: cleaned)
    }

    static func serializeAttributes(_ attributes: TCHJsonAttributes?) -> String? {
        guard let attributes = attributes else { return nil }
        if let string = attributes.string {
            return string
        }
        if let dict = attributes.dictionary,
           let data = try? JSONSerialization.data(withJSONObject: dict, options: []),
           let jsonString = String(data: data, encoding: .utf8) {
            return jsonString
        }
        return nil
    }
}
