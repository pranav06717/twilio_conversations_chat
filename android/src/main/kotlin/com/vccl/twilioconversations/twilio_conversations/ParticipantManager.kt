package com.vccl.twilioconversations.twilio_conversations

import android.os.Handler
import android.os.Looper
import com.twilio.conversations.Attributes
import com.twilio.conversations.CallbackListener
import com.twilio.conversations.Conversation
import com.twilio.util.ErrorInfo
import com.twilio.conversations.Participant
import com.twilio.conversations.StatusListener
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class ParticipantManager(private val clientManager: ConversationsClientManager) {
    private val mainHandler = Handler(Looper.getMainLooper())

    companion object {
        fun serializeParticipant(participant: Participant): Map<String, Any?> {
            val attrString = try {
                participant.attributes?.jsonObject?.toString() ?: participant.attributes?.string
            } catch (_: Exception) {
                null
            }

            return mapOf(
                "sid" to participant.sid,
                "conversationSid" to (participant.conversation?.sid ?: ""),
                "identity" to participant.identity,
                "attributes" to attrString,
                "lastReadMessageIndex" to participant.lastReadMessageIndex,
                "lastReadTimestamp" to participant.lastReadTimestamp,
                "dateCreated" to participant.dateCreated,
                "dateUpdated" to participant.dateUpdated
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

    fun addParticipant(
        conversationSid: String,
        identity: String,
        attributes: Map<String, Any?>?,
        result: MethodChannel.Result
    ) {
        if (!checkReady(result)) return
        val client = clientManager.client!!

        client.getConversation(conversationSid, object : CallbackListener<Conversation> {
            override fun onSuccess(conversation: Conversation) {
                val participantAttributes = if (attributes != null && attributes.isNotEmpty()) {
                    Attributes(JSONObject(attributes))
                } else {
                    null
                }

                conversation.addParticipantByIdentity(identity, participantAttributes, object : StatusListener {
                    override fun onSuccess() {
                        // Retrieve added participant to return full details
                        val participant = conversation.participantsList.find { it.identity == identity }
                        if (participant != null) {
                            mainHandler.post {
                                result.success(serializeParticipant(participant))
                            }
                        } else {
                            mainHandler.post {
                                result.success(
                                    mapOf(
                                        "sid" to "",
                                        "conversationSid" to conversationSid,
                                        "identity" to identity
                                    )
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

            override fun onError(errorInfo: ErrorInfo) {
                mainHandler.post {
                    TwilioConversationErrorMapper.sendError(result, errorInfo)
                }
            }
        })
    }

    fun removeParticipant(
        conversationSid: String,
        participantSid: String,
        result: MethodChannel.Result
    ) {
        if (!checkReady(result)) return
        val client = clientManager.client!!

        client.getConversation(conversationSid, object : CallbackListener<Conversation> {
            override fun onSuccess(conversation: Conversation) {
                try {
                    val participant = conversation.participantsList.find { it.sid == participantSid }
                    if (participant == null) {
                        mainHandler.post {
                            TwilioConversationErrorMapper.sendCustomError(
                                result,
                                TwilioConversationErrorMapper.PARTICIPANT_NOT_FOUND,
                                "Participant with SID $participantSid was not found in conversation $conversationSid"
                            )
                        }
                        return
                    }

                    conversation.removeParticipant(participant, object : StatusListener {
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
                } catch (e: Exception) {
                    mainHandler.post {
                        TwilioConversationErrorMapper.sendCustomError(
                            result,
                            TwilioConversationErrorMapper.NATIVE_SDK_ERROR,
                            e.message ?: "Failed to remove participant"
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

    fun getParticipants(conversationSid: String, result: MethodChannel.Result) {
        if (!checkReady(result)) return
        val client = clientManager.client!!

        client.getConversation(conversationSid, object : CallbackListener<Conversation> {
            override fun onSuccess(conversation: Conversation) {
                try {
                    val participants = conversation.participantsList.map { serializeParticipant(it) }
                    mainHandler.post {
                        result.success(participants)
                    }
                } catch (e: Exception) {
                    mainHandler.post {
                        TwilioConversationErrorMapper.sendCustomError(
                            result,
                            TwilioConversationErrorMapper.NATIVE_SDK_ERROR,
                            e.message ?: "Failed to list participants"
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
}
