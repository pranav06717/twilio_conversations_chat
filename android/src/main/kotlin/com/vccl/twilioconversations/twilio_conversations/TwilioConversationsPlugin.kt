package com.vccl.twilioconversations.twilio_conversations

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

class TwilioConversationsPlugin : FlutterPlugin, MethodCallHandler {
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private lateinit var context: Context

    private var clientManager: ConversationsClientManager? = null
    private var conversationManager: ConversationManager? = null
    private var participantManager: ParticipantManager? = null
    private var messageManager: MessageManager? = null

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        context = flutterPluginBinding.applicationContext

        val cManager = ConversationsClientManager(context)
        clientManager = cManager
        conversationManager = ConversationManager(cManager)
        participantManager = ParticipantManager(cManager)
        messageManager = MessageManager(cManager)

        methodChannel = MethodChannel(flutterPluginBinding.binaryMessenger, "twilio_conversations")
        methodChannel.setMethodCallHandler(this)

        eventChannel = EventChannel(flutterPluginBinding.binaryMessenger, "twilio_conversations/events")
        eventChannel.setStreamHandler(cManager)
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        val cManager = clientManager ?: run {
            result.error("not_initialized", "Plugin not attached to engine", null)
            return
        }
        val convManager = conversationManager ?: run {
            result.error("not_initialized", "Plugin not attached to engine", null)
            return
        }
        val partManager = participantManager ?: run {
            result.error("not_initialized", "Plugin not attached to engine", null)
            return
        }
        val msgManager = messageManager ?: run {
            result.error("not_initialized", "Plugin not attached to engine", null)
            return
        }

        when (call.method) {
            "getPlatformVersion" -> {
                result.success("Android ${android.os.Build.VERSION.RELEASE}")
            }

            "initialize" -> {
                val token = call.argument<String>("token")
                if (token.isNullOrBlank()) {
                    result.error(
                        TwilioConversationErrorMapper.AUTHENTICATION_ERROR,
                        "Token cannot be null or empty",
                        null
                    )
                    return
                }
                cManager.initialize(token, result)
            }

            "updateToken" -> {
                val token = call.argument<String>("token")
                if (token.isNullOrBlank()) {
                    result.error(
                        TwilioConversationErrorMapper.AUTHENTICATION_ERROR,
                        "Token cannot be null or empty",
                        null
                    )
                    return
                }
                cManager.updateToken(token, result)
            }

            "shutdown" -> {
                cManager.shutdown(result)
            }

            "getConversation" -> {
                val sidOrUniqueName = call.argument<String>("sidOrUniqueName")
                if (sidOrUniqueName.isNullOrBlank()) {
                    result.error("invalid_argument", "sidOrUniqueName is required", null)
                    return
                }
                convManager.getConversation(sidOrUniqueName, result)
            }

            "getMyConversations" -> {
                convManager.getMyConversations(result)
            }

            "createConversation" -> {
                val friendlyName = call.argument<String>("friendlyName")
                val uniqueName = call.argument<String>("uniqueName")
                val attributes = call.argument<Map<String, Any?>>("attributes")
                convManager.createConversation(friendlyName, uniqueName, attributes, result)
            }

            "joinConversation" -> {
                val conversationSid = call.argument<String>("conversationSid")
                if (conversationSid.isNullOrBlank()) {
                    result.error("invalid_argument", "conversationSid is required", null)
                    return
                }
                convManager.joinConversation(conversationSid, result)
            }

            "leaveConversation" -> {
                val conversationSid = call.argument<String>("conversationSid")
                if (conversationSid.isNullOrBlank()) {
                    result.error("invalid_argument", "conversationSid is required", null)
                    return
                }
                convManager.leaveConversation(conversationSid, result)
            }

            "addParticipant" -> {
                val conversationSid = call.argument<String>("conversationSid")
                val identity = call.argument<String>("identity")
                val attributes = call.argument<Map<String, Any?>>("attributes")
                if (conversationSid.isNullOrBlank() || identity.isNullOrBlank()) {
                    result.error("invalid_argument", "conversationSid and identity are required", null)
                    return
                }
                partManager.addParticipant(conversationSid, identity, attributes, result)
            }

            "removeParticipant" -> {
                val conversationSid = call.argument<String>("conversationSid")
                val participantSid = call.argument<String>("participantSid")
                if (conversationSid.isNullOrBlank() || participantSid.isNullOrBlank()) {
                    result.error("invalid_argument", "conversationSid and participantSid are required", null)
                    return
                }
                partManager.removeParticipant(conversationSid, participantSid, result)
            }

            "getParticipants" -> {
                val conversationSid = call.argument<String>("conversationSid")
                if (conversationSid.isNullOrBlank()) {
                    result.error("invalid_argument", "conversationSid is required", null)
                    return
                }
                partManager.getParticipants(conversationSid, result)
            }

            "sendMessage" -> {
                val conversationSid = call.argument<String>("conversationSid")
                val body = call.argument<String>("body")
                val attributes = call.argument<Map<String, Any?>>("attributes")
                if (conversationSid.isNullOrBlank() || body == null) {
                    result.error("invalid_argument", "conversationSid and body are required", null)
                    return
                }
                msgManager.sendMessage(conversationSid, body, attributes, result)
            }

            "getMessages" -> {
                val conversationSid = call.argument<String>("conversationSid")
                val count = call.argument<Int>("count")
                if (conversationSid.isNullOrBlank()) {
                    result.error("invalid_argument", "conversationSid is required", null)
                    return
                }
                msgManager.getMessages(conversationSid, count, result)
            }

            else -> {
                result.notImplemented()
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        clientManager = null
        conversationManager = null
        participantManager = null
        messageManager = null
    }
}
