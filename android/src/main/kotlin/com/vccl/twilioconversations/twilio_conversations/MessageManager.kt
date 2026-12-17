package com.vccl.twilioconversations.twilio_conversations

import android.os.Handler
import android.os.Looper
import com.twilio.conversations.Attributes
import com.twilio.conversations.CallbackListener
import com.twilio.conversations.Conversation
import com.twilio.conversations.Message
import com.twilio.util.ErrorInfo
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MessageManager(private val clientManager: ConversationsClientManager) {
    private val mainHandler = Handler(Looper.getMainLooper())

    companion object {
        fun serializeMessage(message: Message): Map<String, Any?> {
            val attrString = try {
                message.attributes?.jsonObject?.toString() ?: message.attributes?.string
            } catch (_: Exception) {
                null
            }

            val mediaList = message.attachedMedia ?: emptyList()
            val hasMedia = mediaList.isNotEmpty()
            val media = mediaList.firstOrNull()

            return mapOf(
                "sid" to message.sid,
                "conversationSid" to (message.conversation?.sid ?: message.conversationSid ?: ""),
                "author" to message.author,
                "body" to message.body,
                "messageIndex" to message.messageIndex,
                "attributes" to attrString,
                "dateCreated" to message.dateCreated,
                "dateUpdated" to message.dateUpdated,
                "hasMedia" to hasMedia,
                "mediaContentType" to media?.contentType,
                "mediaSid" to media?.sid,
                "mediaFilename" to media?.filename,
                "mediaSize" to media?.size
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

    fun sendMessage(
        conversationSid: String,
        body: String,
        attributes: Map<String, Any?>?,
        result: MethodChannel.Result
    ) {
        if (!checkReady(result)) return
        val client = clientManager.client!!

        client.getConversation(conversationSid, object : CallbackListener<Conversation> {
            override fun onSuccess(conversation: Conversation) {
                try {
                    val builder = conversation.prepareMessage().setBody(body)
                    if (attributes != null && attributes.isNotEmpty()) {
                        builder.setAttributes(Attributes(JSONObject(attributes)))
                    }
                    val msg = builder.build()
                    msg.send(object : CallbackListener<Message> {
                        override fun onSuccess(sentMessage: Message) {
                            mainHandler.post {
                                result.success(serializeMessage(sentMessage))
                            }
                        }

                        override fun onError(errorInfo: ErrorInfo) {
                            mainHandler.post {
                                TwilioConversationErrorMapper.sendError(result, errorInfo)
                            }
                        }
                    })
                } catch (e: Exception) {
                    mainHandler.post {
                        TwilioConversationErrorMapper.sendCustomError(
                            result,
                            TwilioConversationErrorMapper.MESSAGE_SEND_FAILED,
                            e.message ?: "Failed to prepare and send message"
                        )
                    }
                }
            }

            override fun onError(errorInfo: ErrorInfo) {
                mainHandler.post {
                    TwilioConversationErrorMapper.sendError(result, errorInfo)
                }
            }
        })
    }

    fun getMessages(
        conversationSid: String,
        count: Int?,
        result: MethodChannel.Result
    ) {
        if (!checkReady(result)) return
        val client = clientManager.client!!

        val messageCount = count ?: 50

        client.getConversation(conversationSid, object : CallbackListener<Conversation> {
            override fun onSuccess(conversation: Conversation) {
                clientManager.whenConversationSynchronized(
                    conversation = conversation,
                    onReady = {
                        try {
                            conversation.getLastMessages(messageCount, object : CallbackListener<List<Message>> {
                                override fun onSuccess(messages: List<Message>) {
                                    val serialized = messages.map { serializeMessage(it) }
                                    mainHandler.post {
                                        result.success(serialized)
                                    }
                                }

                                override fun onError(errorInfo: ErrorInfo) {
                                    mainHandler.post {
                                        TwilioConversationErrorMapper.sendError(result, errorInfo)
                                    }
                                }
                            })
                        } catch (e: Exception) {
                            mainHandler.post {
                                TwilioConversationErrorMapper.sendCustomError(
                                    result,
                                    TwilioConversationErrorMapper.MESSAGE_FETCH_FAILED,
                                    e.message ?: "Failed to fetch messages"
                                )
                            }
                        }
                    },
                    onFailure = { reason ->
                        mainHandler.post {
                            TwilioConversationErrorMapper.sendCustomError(
                                result,
                                TwilioConversationErrorMapper.SYNCHRONIZATION_FAILED,
                                reason
                            )
                        }
                    }
                )
            }

            override fun onError(errorInfo: ErrorInfo) {
                mainHandler.post {
                    TwilioConversationErrorMapper.sendError(result, errorInfo)
                }
            }
        })
    }
}
