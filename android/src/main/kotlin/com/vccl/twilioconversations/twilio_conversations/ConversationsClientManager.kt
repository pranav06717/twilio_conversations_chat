package com.vccl.twilioconversations.twilio_conversations

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.twilio.conversations.CallbackListener
import com.twilio.conversations.Conversation
import com.twilio.conversations.ConversationListener
import com.twilio.conversations.ConversationsClient
import com.twilio.conversations.ConversationsClientListener
import com.twilio.conversations.Message
import com.twilio.conversations.Participant
import com.twilio.conversations.StatusListener
import com.twilio.conversations.User
import com.twilio.util.ErrorInfo
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class ConversationsClientManager(private val context: Context) : ConversationsClientListener, EventChannel.StreamHandler {
    private val mainHandler = Handler(Looper.getMainLooper())
    var client: ConversationsClient? = null
        private set

    private var eventSink: EventChannel.EventSink? = null
    private val attachedConversationSids = mutableSetOf<String>()
    var isClientReady: Boolean = false
        private set

    fun isReady(): Boolean = client != null && isClientReady

    fun attachConversationListener(conversation: Conversation) {
        if (attachedConversationSids.add(conversation.sid)) {
            conversation.addListener(conversationListener)
        }
    }

    /**
     * Invokes [onReady] once [conversation] reaches [Conversation.SynchronizationStatus.ALL],
     * or [onFailure] if synchronization fails or times out.
     */
    fun whenConversationSynchronized(
        conversation: Conversation,
        timeoutMs: Long = 10000L,
        onReady: () -> Unit,
        onFailure: (String) -> Unit
    ) {
        if (conversation.synchronizationStatus.isAtLeast(Conversation.SynchronizationStatus.ALL)) {
            onReady()
            return
        }
        if (conversation.synchronizationStatus == Conversation.SynchronizationStatus.FAILED) {
            onFailure("Conversation synchronization failed")
            return
        }

        val completed = java.util.concurrent.atomic.AtomicBoolean(false)
        lateinit var tempListener: ConversationListener
        val timeoutRunnable = Runnable {
            if (completed.compareAndSet(false, true)) {
                try {
                    conversation.removeListener(tempListener)
                } catch (_: Exception) {
                }
                if (conversation.synchronizationStatus.isAtLeast(Conversation.SynchronizationStatus.ALL)) {
                    onReady()
                } else {
                    onFailure("Timed out waiting for conversation synchronization")
                }
            }
        }

        tempListener = object : ConversationListener {
            override fun onMessageAdded(message: Message) {}
            override fun onMessageUpdated(message: Message, reason: Message.UpdateReason) {}
            override fun onMessageDeleted(message: Message) {}
            override fun onParticipantAdded(participant: Participant) {}
            override fun onParticipantUpdated(participant: Participant, reason: Participant.UpdateReason) {}
            override fun onParticipantDeleted(participant: Participant) {}
            override fun onTypingStarted(conversation: Conversation, participant: Participant) {}
            override fun onTypingEnded(conversation: Conversation, participant: Participant) {}
            override fun onSynchronizationChanged(updated: Conversation) {
                if (updated.synchronizationStatus.isAtLeast(Conversation.SynchronizationStatus.ALL)) {
                    if (completed.compareAndSet(false, true)) {
                        mainHandler.removeCallbacks(timeoutRunnable)
                        try {
                            conversation.removeListener(this)
                        } catch (_: Exception) {
                        }
                        onReady()
                    }
                } else if (updated.synchronizationStatus == Conversation.SynchronizationStatus.FAILED) {
                    if (completed.compareAndSet(false, true)) {
                        mainHandler.removeCallbacks(timeoutRunnable)
                        try {
                            conversation.removeListener(this)
                        } catch (_: Exception) {
                        }
                        onFailure("Conversation synchronization failed")
                    }
                }
            }
        }

        conversation.addListener(tempListener)
        mainHandler.postDelayed(timeoutRunnable, timeoutMs)
    }

    fun initialize(token: String, result: MethodChannel.Result) {
        val properties = ConversationsClient.Properties.newBuilder().createProperties()

        ConversationsClient.create(
            context,
            token,
            properties,
            object : CallbackListener<ConversationsClient> {
                override fun onSuccess(createdClient: ConversationsClient) {
                    client = createdClient
                    attachedConversationSids.clear()
                    createdClient.addListener(this@ConversationsClientManager)

                    mainHandler.post {
                        result.success(null)
                    }
                }

                override fun onError(errorInfo: ErrorInfo) {
                    mainHandler.post {
                        TwilioConversationErrorMapper.sendError(result, errorInfo)
                    }
                }
            }
        )
    }

    fun updateToken(token: String, result: MethodChannel.Result) {
        val activeClient = client
        if (activeClient == null) {
            mainHandler.post {
                TwilioConversationErrorMapper.sendCustomError(
                    result,
                    TwilioConversationErrorMapper.CLIENT_NOT_READY,
                    "Client is not initialized"
                )
            }
            return
        }

        activeClient.updateToken(token, object : StatusListener {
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

    fun shutdown(result: MethodChannel.Result) {
        val activeClient = client
        if (activeClient != null) {
            try {
                activeClient.removeListener(this)
                activeClient.shutdown()
            } catch (_: Exception) {
            }
            client = null
            isClientReady = false
            attachedConversationSids.clear()
        }
        mainHandler.post {
            result.success(null)
        }
    }

    fun emitEvent(eventType: String, data: Map<String, Any?>) {
        mainHandler.post {
            eventSink?.success(
                mapOf(
                    "eventType" to eventType,
                    "data" to data
                )
            )
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    private val conversationListener = object : ConversationListener {
        override fun onMessageAdded(message: Message) {
            emitEvent("messageAdded", MessageManager.serializeMessage(message))
        }

        override fun onMessageUpdated(message: Message, reason: Message.UpdateReason) {
            val map = MessageManager.serializeMessage(message).toMutableMap()
            map["reason"] = reason.name
            emitEvent("messageUpdated", map)
        }

        override fun onMessageDeleted(message: Message) {
            emitEvent(
                "messageRemoved",
                mapOf(
                    "conversationSid" to (message.conversation?.sid ?: message.conversationSid ?: ""),
                    "messageSid" to message.sid
                )
            )
        }

        override fun onParticipantAdded(participant: Participant) {
            emitEvent("participantJoined", ParticipantManager.serializeParticipant(participant))
        }

        override fun onParticipantUpdated(participant: Participant, reason: Participant.UpdateReason) {
            val map = ParticipantManager.serializeParticipant(participant).toMutableMap()
            map["reason"] = reason.name
            emitEvent("participantUpdated", map)
        }

        override fun onParticipantDeleted(participant: Participant) {
            emitEvent(
                "participantLeft",
                mapOf(
                    "conversationSid" to (participant.conversation?.sid ?: ""),
                    "participantSid" to participant.sid
                )
            )
        }

        override fun onTypingStarted(conversation: Conversation, participant: Participant) {
            emitEvent(
                "typingStarted",
                mapOf(
                    "conversationSid" to conversation.sid,
                    "participantSid" to participant.sid,
                    "identity" to participant.identity
                )
            )
        }

        override fun onTypingEnded(conversation: Conversation, participant: Participant) {
            emitEvent(
                "typingEnded",
                mapOf(
                    "conversationSid" to conversation.sid,
                    "participantSid" to participant.sid,
                    "identity" to participant.identity
                )
            )
        }

        override fun onSynchronizationChanged(conversation: Conversation) {
            val map = ConversationManager.serializeConversation(conversation).toMutableMap()
            map["synchronizationStatus"] = conversation.synchronizationStatus.name
            emitEvent("conversationUpdated", map)
        }
    }

    // ConversationsClientListener callbacks
    override fun onConversationAdded(conversation: Conversation) {
        attachConversationListener(conversation)
        emitEvent("conversationAdded", ConversationManager.serializeConversation(conversation))
    }

    override fun onConversationUpdated(conversation: Conversation, reason: Conversation.UpdateReason) {
        attachConversationListener(conversation)
        val map = ConversationManager.serializeConversation(conversation).toMutableMap()
        map["reason"] = reason.name
        emitEvent("conversationUpdated", map)
    }

    override fun onConversationDeleted(conversation: Conversation) {
        attachedConversationSids.remove(conversation.sid)
        emitEvent("conversationRemoved", mapOf("conversationSid" to conversation.sid))
    }

    override fun onConversationSynchronizationChange(conversation: Conversation) {
        attachConversationListener(conversation)
        val map = ConversationManager.serializeConversation(conversation).toMutableMap()
        map["synchronizationStatus"] = conversation.synchronizationStatus.name
        emitEvent("conversationUpdated", map)
    }

    override fun onUserUpdated(user: User, reason: User.UpdateReason) {
        emitEvent(
            "userUpdated",
            mapOf(
                "identity" to user.identity,
                "friendlyName" to user.friendlyName,
                "reason" to reason.name
            )
        )
    }

    override fun onUserSubscribed(user: User) {
        // Optional user subscription
    }

    override fun onUserUnsubscribed(user: User) {
        // Optional user unsubscription
    }

    override fun onClientSynchronization(synchronizationStatus: ConversationsClient.SynchronizationStatus) {
        val statusStr = synchronizationStatus.name.lowercase()
        if (synchronizationStatus == ConversationsClient.SynchronizationStatus.COMPLETED) {
            isClientReady = true
            client?.myConversations?.forEach { attachConversationListener(it) }
            emitEvent("clientReady", mapOf("status" to "completed"))
        } else if (synchronizationStatus == ConversationsClient.SynchronizationStatus.FAILED) {
            isClientReady = false
            emitEvent("error", mapOf("code" to TwilioConversationErrorMapper.SYNCHRONIZATION_FAILED, "message" to "Client synchronization failed"))
        } else {
            emitEvent("clientConnectionStateChanged", mapOf("connectionState" to statusStr))
        }
    }

    override fun onNewMessageNotification(conversationSid: String?, messageSid: String?, messageIndex: Long) {
        // Handled via ConversationListener when synchronized
    }

    override fun onAddedToConversationNotification(conversationSid: String?) {
        // Handled via ConversationListener when synchronized
    }

    override fun onRemovedFromConversationNotification(conversationSid: String?) {
        // Handled via ConversationListener when synchronized
    }

    override fun onNotificationSubscribed() {
        // Optional push notification callback
    }

    override fun onNotificationFailed(errorInfo: ErrorInfo?) {
        if (errorInfo != null) {
            emitEvent("error", TwilioConversationErrorMapper.toErrorMap(errorInfo))
        }
    }

    override fun onTokenAboutToExpire() {
        emitEvent("clientTokenAboutToExpire", emptyMap())
    }

    override fun onTokenExpired() {
        emitEvent("clientTokenExpired", emptyMap())
    }

    override fun onConnectionStateChange(connectionState: ConversationsClient.ConnectionState) {
        emitEvent(
            "clientConnectionStateChanged",
            mapOf("connectionState" to connectionState.name.lowercase())
        )
    }

    override fun onError(errorInfo: ErrorInfo) {
        emitEvent("error", TwilioConversationErrorMapper.toErrorMap(errorInfo))
    }
}
