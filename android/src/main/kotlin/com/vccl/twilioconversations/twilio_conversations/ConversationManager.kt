package com.vccl.twilioconversations.twilio_conversations

import android.os.Handler
import android.os.Looper
import com.twilio.conversations.Attributes
import com.twilio.conversations.CallbackListener
import com.twilio.conversations.Conversation
import com.twilio.conversations.StatusListener
import com.twilio.util.ErrorInfo
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class ConversationManager(private val clientManager: ConversationsClientManager) {
    private val mainHandler = Handler(Looper.getMainLooper())

    companion object {
        fun serializeConversation(conversation: Conversation): Map<String, Any?> {
            val attrString = try {
                conversation.attributes?.jsonObject?.toString() ?: conversation.attributes?.string
            } catch (_: Exception) {
                null
            }

            val statusStr = when (conversation.status) {
                Conversation.ConversationStatus.JOINED -> "joined"
                Conversation.ConversationStatus.NOT_PARTICIPATING -> "notParticipating"
                else -> "unknown"
            }

            return mapOf(
                "sid" to conversation.sid,
                "uniqueName" to conversation.uniqueName,
                "friendlyName" to conversation.friendlyName,
                "attributes" to attrString,
                "status" to statusStr,
                "dateCreated" to conversation.dateCreated,
                "dateUpdated" to conversation.dateUpdated,
                "lastMessageDate" to conversation.lastMessageDate?.toString(),
                "lastMessageIndex" to conversation.lastMessageIndex
            )
        }
    }

    private fun checkReady(result: MethodChannel.Result): Boolean {
        if (clientManager.client == null) {
            mainHandler.post {
                TwilioConversationErrorMapper.sendCustomError(
                    result,
                    TwilioConversationErrorMapper.CLIENT_NOT_READY,
                    "ConversationsClient is not initialized"
                )
            }
            return false
        }
        return true
    }

    fun getConversation(sidOrUniqueName: String, result: MethodChannel.Result) {
        if (!checkReady(result)) return
        val client = clientManager.client!!

        client.getConversation(sidOrUniqueName, object : CallbackListener<Conversation> {
            override fun onSuccess(conversation: Conversation) {
                clientManager.attachConversationListener(conversation)
                mainHandler.post {
                    result.success(serializeConversation(conversation))
                }
            }

            override fun onError(errorInfo: ErrorInfo) {
                mainHandler.post {
                    TwilioConversationErrorMapper.sendError(result, errorInfo)
                }
            }
        })
    }

    fun getMyConversations(result: MethodChannel.Result) {
        if (!checkReady(result)) return
        val client = clientManager.client!!

        try {
            val list = client.myConversations.map { serializeConversation(it) }
            mainHandler.post {
                result.success(list)
            }
        } catch (e: Exception) {
            mainHandler.post {
                TwilioConversationErrorMapper.sendCustomError(
                    result,
                    TwilioConversationErrorMapper.NATIVE_SDK_ERROR,
                    e.message ?: "Failed to retrieve my conversations"
                )
            }
        }
    }

    fun createConversation(
        friendlyName: String?,
        uniqueName: String?,
        attributes: Map<String, Any?>?,
        result: MethodChannel.Result
    ) {
        if (!checkReady(result)) return
        val client = clientManager.client!!

        val builder = client.conversationBuilder()
        val resolvedFriendlyName = when {
            !friendlyName.isNullOrBlank() -> friendlyName
            !uniqueName.isNullOrBlank() -> uniqueName
            else -> "New Conversation"
        }
        builder.withFriendlyName(resolvedFriendlyName)

        if (!uniqueName.isNullOrBlank()) {
            builder.withUniqueName(uniqueName)
        }
        if (attributes != null && attributes.isNotEmpty()) {
            builder.withAttributes(Attributes(JSONObject(attributes)))
        }

        builder.build(object : CallbackListener<Conversation> {
            override fun onSuccess(conversation: Conversation) {
                joinAndReturn(conversation, result)
            }

            override fun onError(errorInfo: ErrorInfo) {
                mainHandler.post {
                    TwilioConversationErrorMapper.sendError(result, errorInfo)
                }
            }
        })
    }

    private fun joinAndReturn(conversation: Conversation, result: MethodChannel.Result) {
        clientManager.attachConversationListener(conversation)
        conversation.join(object : StatusListener {
            override fun onSuccess() {
                mainHandler.post {
                    result.success(serializeConversation(conversation))
                }
            }

            override fun onError(errorInfo: ErrorInfo) {
                mainHandler.post {
                    result.success(serializeConversation(conversation))
                }
            }
        })
    }

    fun joinConversation(conversationSid: String, result: MethodChannel.Result) {
        if (!checkReady(result)) return
        val client = clientManager.client!!

        client.getConversation(conversationSid, object : CallbackListener<Conversation> {
            override fun onSuccess(conversation: Conversation) {
                clientManager.attachConversationListener(conversation)
                conversation.join(object : StatusListener {
                    override fun onSuccess() {
                        mainHandler.post {
                            result.success(null)
                        }
                    }

                    override fun onError(errorInfo: ErrorInfo) {
                        mainHandler.post {
                            TwilioConversationErrorMapper.sendError(result, errorInfo)
                        }
                    }
                })
            }

            override fun onError(errorInfo: ErrorInfo) {
                mainHandler.post {
                    TwilioConversationErrorMapper.sendError(result, errorInfo)
                }
            }
        })
    }

    fun leaveConversation(conversationSid: String, result: MethodChannel.Result) {
        if (!checkReady(result)) return
        val client = clientManager.client!!

        client.getConversation(conversationSid, object : CallbackListener<Conversation> {
            override fun onSuccess(conversation: Conversation) {
                conversation.leave(object : StatusListener {
                    override fun onSuccess() {
                        mainHandler.post {
                            result.success(null)
                        }
                    }

                    override fun onError(errorInfo: ErrorInfo) {
                        mainHandler.post {
                            TwilioConversationErrorMapper.sendError(result, errorInfo)
                        }
                    }
                })
            }

            override fun onError(errorInfo: ErrorInfo) {
                mainHandler.post {
                    TwilioConversationErrorMapper.sendError(result, errorInfo)
                }
            }
        })
    }
}
