import Flutter
import UIKit

public class TwilioConversationsPlugin: NSObject, FlutterPlugin {
    private var clientManager: ConversationsClientManager?
    private var conversationManager: ConversationManager?
    private var participantManager: ParticipantManager?
    private var messageManager: MessageManager?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let methodChannel = FlutterMethodChannel(name: "twilio_conversations", binaryMessenger: registrar.messenger())
        let eventChannel = FlutterEventChannel(name: "twilio_conversations/events", binaryMessenger: registrar.messenger())

        let instance = TwilioConversationsPlugin()
        let clientMgr = ConversationsClientManager()

        instance.clientManager = clientMgr
        instance.conversationManager = ConversationManager(clientManager: clientMgr)
        instance.participantManager = ParticipantManager(clientManager: clientMgr)
        instance.messageManager = MessageManager(clientManager: clientMgr)

        registrar.addMethodCallDelegate(instance, channel: methodChannel)
        eventChannel.setStreamHandler(clientMgr)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let clientMgr = clientManager,
              let convMgr = conversationManager,
              let partMgr = participantManager,
              let msgMgr = messageManager else {
            result(FlutterError(code: "not_initialized", message: "Plugin not initialized", details: nil))
            return
        }

        let args = call.arguments as? [String: Any]

        switch call.method {
        case "getPlatformVersion":
            result("iOS " + UIDevice.current.systemVersion)

        case "initialize":
            guard let token = args?["token"] as? String, !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                result(FlutterError(
                    code: TwilioConversationErrorMapper.authenticationError,
                    message: "Token cannot be null or empty",
                    details: nil
                ))
                return
            }
            clientMgr.initialize(token: token, result: result)

        case "updateToken":
            guard let token = args?["token"] as? String, !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                result(FlutterError(
                    code: TwilioConversationErrorMapper.authenticationError,
                    message: "Token cannot be null or empty",
                    details: nil
                ))
                return
            }
            clientMgr.updateToken(token: token, result: result)

        case "shutdown":
            clientMgr.shutdown(result: result)

        case "getConversation":
            guard let sidOrUniqueName = args?["sidOrUniqueName"] as? String, !sidOrUniqueName.isEmpty else {
                result(FlutterError(code: "invalid_argument", message: "sidOrUniqueName is required", details: nil))
                return
            }
            convMgr.getConversation(sidOrUniqueName: sidOrUniqueName, result: result)

        case "getMyConversations":
            convMgr.getMyConversations(result: result)

        case "createConversation":
            let friendlyName = args?["friendlyName"] as? String
            let uniqueName = args?["uniqueName"] as? String
            let attributes = args?["attributes"] as? [String: Any?]
            convMgr.createConversation(friendlyName: friendlyName, uniqueName: uniqueName, attributes: attributes, result: result)

        case "joinConversation":
            guard let conversationSid = args?["conversationSid"] as? String, !conversationSid.isEmpty else {
                result(FlutterError(code: "invalid_argument", message: "conversationSid is required", details: nil))
                return
            }
            convMgr.joinConversation(conversationSid: conversationSid, result: result)

        case "leaveConversation":
            guard let conversationSid = args?["conversationSid"] as? String, !conversationSid.isEmpty else {
                result(FlutterError(code: "invalid_argument", message: "conversationSid is required", details: nil))
                return
            }
            convMgr.leaveConversation(conversationSid: conversationSid, result: result)

        case "addParticipant":
            guard let conversationSid = args?["conversationSid"] as? String, !conversationSid.isEmpty,
                  let identity = args?["identity"] as? String, !identity.isEmpty else {
                result(FlutterError(code: "invalid_argument", message: "conversationSid and identity are required", details: nil))
                return
            }
            let attributes = args?["attributes"] as? [String: Any?]
            partMgr.addParticipant(conversationSid: conversationSid, identity: identity, attributes: attributes, result: result)

        case "removeParticipant":
            guard let conversationSid = args?["conversationSid"] as? String, !conversationSid.isEmpty,
                  let participantSid = args?["participantSid"] as? String, !participantSid.isEmpty else {
                result(FlutterError(code: "invalid_argument", message: "conversationSid and participantSid are required", details: nil))
                return
            }
            partMgr.removeParticipant(conversationSid: conversationSid, participantSid: participantSid, result: result)

        case "getParticipants":
            guard let conversationSid = args?["conversationSid"] as? String, !conversationSid.isEmpty else {
                result(FlutterError(code: "invalid_argument", message: "conversationSid is required", details: nil))
                return
            }
            partMgr.getParticipants(conversationSid: conversationSid, result: result)

        case "sendMessage":
            guard let conversationSid = args?["conversationSid"] as? String, !conversationSid.isEmpty,
                  let body = args?["body"] as? String, !body.isEmpty else {
                result(FlutterError(code: "invalid_argument", message: "conversationSid and non-empty body are required", details: nil))
                return
            }
            let attributes = args?["attributes"] as? [String: Any?]
            msgMgr.sendMessage(conversationSid: conversationSid, body: body, attributes: attributes, result: result)

        case "getMessages":
            guard let conversationSid = args?["conversationSid"] as? String, !conversationSid.isEmpty else {
                result(FlutterError(code: "invalid_argument", message: "conversationSid is required", details: nil))
                return
            }
            let count = args?["count"] as? Int
            msgMgr.getMessages(conversationSid: conversationSid, count: count, result: result)

        default:
            result(FlutterMethodNotImplemented)
        }
    }
}
