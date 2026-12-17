package com.vccl.twilioconversations.twilio_conversations

import com.twilio.util.ErrorInfo
import io.flutter.plugin.common.MethodChannel

object TwilioConversationErrorMapper {
    const val AUTHENTICATION_ERROR = "authentication_error"
    const val TOKEN_EXPIRED = "token_expired"
    const val TOKEN_ABOUT_TO_EXPIRE = "token_about_to_expire"
    const val SYNCHRONIZATION_FAILED = "synchronization_failed"
    const val CONNECTION_ERROR = "connection_error"
    const val CONVERSATION_NOT_FOUND = "conversation_not_found"
    const val PARTICIPANT_NOT_FOUND = "participant_not_found"
    const val MESSAGE_SEND_FAILED = "message_send_failed"
    const val MESSAGE_FETCH_FAILED = "message_fetch_failed"
    const val MEDIA_ERROR = "media_error"
    const val CLIENT_NOT_READY = "client_not_ready"
    const val NATIVE_SDK_ERROR = "native_sdk_error"

    fun toErrorCode(errorInfo: ErrorInfo?): String {
        if (errorInfo == null) return NATIVE_SDK_ERROR
        return when (errorInfo.code) {
            20101, 20104, 20107 -> TOKEN_EXPIRED
            20102, 20103 -> AUTHENTICATION_ERROR
            50100, 50107 -> CONVERSATION_NOT_FOUND
            50400, 50401 -> PARTICIPANT_NOT_FOUND
            50300 -> MESSAGE_SEND_FAILED
            50303 -> MESSAGE_FETCH_FAILED
            50000 -> SYNCHRONIZATION_FAILED
            else -> {
                val msg = errorInfo.message.lowercase()
                when {
                    msg.contains("token") && msg.contains("expired") -> TOKEN_EXPIRED
                    msg.contains("auth") || msg.contains("token") -> AUTHENTICATION_ERROR
                    msg.contains("conversation") && msg.contains("not found") -> CONVERSATION_NOT_FOUND
                    msg.contains("participant") && msg.contains("not found") -> PARTICIPANT_NOT_FOUND
                    msg.contains("synchroniz") -> SYNCHRONIZATION_FAILED
                    else -> NATIVE_SDK_ERROR
                }
            }
        }
    }

    fun toErrorMap(errorInfo: ErrorInfo): Map<String, Any?> {
        return mapOf(
            "code" to toErrorCode(errorInfo),
            "nativeCode" to errorInfo.code,
            "status" to errorInfo.status,
            "message" to errorInfo.message
        )
    }

    fun sendError(result: MethodChannel.Result, errorInfo: ErrorInfo) {
        val code = toErrorCode(errorInfo)
        result.error(
            code,
            errorInfo.message,
            mapOf("code" to errorInfo.code, "status" to errorInfo.status)
        )
    }

    fun sendCustomError(result: MethodChannel.Result, code: String, message: String, details: Any? = null) {
        result.error(code, message, details)
    }
}
