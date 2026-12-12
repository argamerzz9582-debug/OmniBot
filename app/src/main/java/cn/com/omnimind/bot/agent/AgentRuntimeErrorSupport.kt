package cn.com.omnimind.bot.agent

import cn.com.omnimind.bot.agent.runtime.NaRuntimeFailure
import cn.com.omnimind.bot.agent.runtime.naRuntimeFailureKinds
import cn.com.omnimind.bot.agent.runtime.naRuntimeFailureMessage
import cn.com.omnimind.bot.agent.runtime.naRuntimeFailurePhases
import com.agentclientprotocol.protocol.JsonRpcException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive

/** An installed Harness failed its host-owned version/compatibility check. */
internal class AgentRuntimeUpgradeRequiredException(agentName: String) : IllegalStateException(
    "$agentName runtime needs an upgrade. Open Agent mode settings and update or reinstall it.",
)

/**
 * Converts known provider and transport failures into user-facing messages
 * at the existing ACP boundary without changing retry or task ownership.
 */
internal object AgentRuntimeErrorSupport {
    const val PROVIDER_TLS_CERTIFICATE_FAILURE = "provider_tls_certificate_failure"
    const val PROVIDER_NOT_BOUND = "provider_not_bound"
    const val PROVIDER_AUTHENTICATION_FAILED = "provider_authentication_failed"
    const val PROVIDER_QUOTA_EXCEEDED = "provider_quota_exceeded"
    const val PROVIDER_RATE_LIMITED = "provider_rate_limited"
    const val PROVIDER_REQUEST_LIMITED = "provider_request_limited"
    const val PROVIDER_SERVICE_UNAVAILABLE = "provider_service_unavailable"
    const val PROVIDER_REQUEST_REJECTED = "provider_request_rejected"
    const val PROVIDER_UNAVAILABLE = "provider_unavailable"
    const val PROVIDER_MODEL_UNAVAILABLE = "provider_model_unavailable"
    const val PROVIDER_STREAM_INTERRUPTED = "provider_stream_interrupted"
    const val PROVIDER_STREAM_IDLE_TIMEOUT = "provider_stream_idle_timeout"
    const val PROVIDER_REQUEST_TIMEOUT = "provider_request_timeout"
    const val PROVIDER_TOOL_CALL_INCOMPLETE = "provider_tool_call_incomplete"
    const val HARNESS_PREPARATION_IN_PROGRESS = "harness_preparation_in_progress"
    const val HARNESS_PROFILE_MISSING = "harness_profile_missing"
    const val HARNESS_UPGRADE_REQUIRED = "harness_upgrade_required"
    const val AGENT_IDENTITY_REQUIRED = "agent_identity_required"
    const val AGENT_OWNER_CONFLICT = "agent_owner_conflict"

    private const val CERTIFICATE_ERROR_MESSAGE =
        "Provider HTTPS certificate validation failed. Enable automatic date and time in system settings and verify the current time; " +
            "if the time is correct, check the Provider certificate chain. Certificate validation will not be disabled."

    fun userFacingMessage(error: Throwable): String? {
        val kind = failureKind(error)
        if (kind in naRuntimeFailureKinds) return naRuntimeFailureMessage(kind!!)
        return when (kind) {
            PROVIDER_QUOTA_EXCEEDED ->
                "The model provider quota is exhausted. Check your account balance or quota and try again."
            PROVIDER_RATE_LIMITED ->
                "The model provider has rate-limited requests. Please try again later."
            PROVIDER_REQUEST_LIMITED ->
                "The model provider rejected this request due to usage limits. Check your quota and request rate, then try again."
            PROVIDER_SERVICE_UNAVAILABLE -> "The model provider is temporarily unavailable. Try again later or use a different model connection."
            PROVIDER_REQUEST_REJECTED -> "The model provider rejected this request. Check the model and request configuration."
            PROVIDER_TLS_CERTIFICATE_FAILURE -> CERTIFICATE_ERROR_MESSAGE
            PROVIDER_AUTHENTICATION_FAILED ->
                "Provider authentication failed. Check the selected Provider key and authentication headers."
            PROVIDER_NOT_BOUND ->
                "The Agent Provider/model is not aligned with the Dispatch Model (scene.dispatch.model). " +
                    "Harness installation does not depend on this binding. Check the default Provider and model, then try again."
            PROVIDER_UNAVAILABLE ->
                "The shared Agent Provider is unavailable or its credentials are incomplete. Check the Provider configuration and try again."
            PROVIDER_MODEL_UNAVAILABLE ->
                "The provider rejected the selected model. This turn has stopped. Select an available model and try again."
            PROVIDER_STREAM_IDLE_TIMEOUT ->
                "The Provider has not sent a streaming update for a while. Check the endpoint, model, and network, then try again."
            PROVIDER_REQUEST_TIMEOUT ->
                "The provider request timed out. Try again later. This does not mean the key is invalid or the model list is empty."
            PROVIDER_STREAM_INTERRUPTED ->
                "The connection was interrupted while the model was responding. This turn has stopped. Check your network and try again; incomplete tool calls will not run."
            PROVIDER_TOOL_CALL_INCOMPLETE ->
                "The Provider returned an incomplete tool call with no tool name; " +
                    "retry this turn. If the issue persists, check that the Provider forwards tool_calls/function.name correctly."
            HARNESS_PREPARATION_IN_PROGRESS ->
                "Another Harness is being installed or prepared. Switching now will not wait for it. Try again later, " +
                    "or switch to a Harness that is already installed."
            HARNESS_PROFILE_MISSING ->
                "The official ACP profile for this Harness is not installed. In Agent settings, select “Install/Prepare Harness”, " +
                    "then try again. The app will not replace the Harness plugin workflow with a private script."
            HARNESS_UPGRADE_REQUIRED ->
                "This assistant runtime needs an upgrade. Upgrade or reinstall it in assistant settings."
            AGENT_IDENTITY_REQUIRED ->
                "This conversation has no available assistant owner. You can still view its history; start a new conversation to continue."
            AGENT_OWNER_CONFLICT ->
                "The requested assistant does not match the conversation owner. Open the corresponding conversation or start a new one."
            else -> null
        }
    }

    fun failureKind(error: Throwable): String? {
        generateSequence(error) { it.cause }.take(16)
            .filterIsInstance<NaRuntimeFailure>()
            .firstOrNull { it.failureKind in naRuntimeFailureKinds }
            ?.let { return it.failureKind }
        providerResponseFailureKind(error)?.let { return it }
        return when {
            errorMessages(error).any { it.contains("agent_identity_required:") } -> AGENT_IDENTITY_REQUIRED
            errorMessages(error).any { it.contains("agent_owner_conflict:") } -> AGENT_OWNER_CONFLICT
            isCertificateValidationFailure(error) -> PROVIDER_TLS_CERTIFICATE_FAILURE
            isAuthenticationFailure(error) -> PROVIDER_AUTHENTICATION_FAILED
            isProviderNotBound(error) -> PROVIDER_NOT_BOUND
            isProviderModelUnavailable(error) -> PROVIDER_MODEL_UNAVAILABLE
            isStreamIdleTimeout(error) -> PROVIDER_STREAM_IDLE_TIMEOUT
            isRequestTimeout(error) -> PROVIDER_REQUEST_TIMEOUT
            isProviderUnavailable(error) -> PROVIDER_UNAVAILABLE
            isStreamInterrupted(error) -> PROVIDER_STREAM_INTERRUPTED
            isIncompleteToolCall(error) -> PROVIDER_TOOL_CALL_INCOMPLETE
            isHarnessPreparationInProgress(error) -> HARNESS_PREPARATION_IN_PROGRESS
            isHarnessProfileMissing(error) -> HARNESS_PROFILE_MISSING
            generateSequence(error) { it.cause }.any { it is AgentRuntimeUpgradeRequiredException } ->
                HARNESS_UPGRADE_REQUIRED
            else -> null
        }
    }

    // Preserve classification in the official JSON-RPC error, before the SDK
    // serializes away Kotlin exception types. This is diagnostic data, not a turn state.
    fun acpPromptFailure(message: String, cause: Throwable?): JsonRpcException {
        val kind = cause?.let(::failureKind)
        return JsonRpcException(-32603, message,
            kind?.let { JsonObject(mapOf("failureKind" to JsonPrimitive(it))) })
    }

    private val knownFailureKinds = naRuntimeFailureKinds + setOf(
        PROVIDER_QUOTA_EXCEEDED, PROVIDER_RATE_LIMITED, PROVIDER_REQUEST_LIMITED,
        PROVIDER_AUTHENTICATION_FAILED, PROVIDER_SERVICE_UNAVAILABLE, PROVIDER_REQUEST_REJECTED,
        PROVIDER_MODEL_UNAVAILABLE, PROVIDER_TLS_CERTIFICATE_FAILURE, PROVIDER_NOT_BOUND,
        PROVIDER_UNAVAILABLE, PROVIDER_STREAM_INTERRUPTED, PROVIDER_STREAM_IDLE_TIMEOUT,
        PROVIDER_REQUEST_TIMEOUT, PROVIDER_TOOL_CALL_INCOMPLETE,
        HARNESS_PREPARATION_IN_PROGRESS, HARNESS_PROFILE_MISSING, HARNESS_UPGRADE_REQUIRED,
        AGENT_IDENTITY_REQUIRED, AGENT_OWNER_CONFLICT,
    )

    /** No arbitrary messages, request arguments, URLs or credentials enter the journal. */
    fun boundaryFailureDetails(method: String, error: Throwable): Map<String, Any> = buildMap {
        put("method", method.takeIf { it in diagnosticMethods } ?: "other")
        put("exceptionType", error.javaClass.name)
        error.cause?.let { put("causeType", it.javaClass.name) }
        failureKind(error)?.let { put("failureKind", it) }
        val causes = generateSequence(error) { it.cause }.take(16).toList()
        causes.filterIsInstance<NaRuntimeFailure>().firstOrNull()?.let { failure ->
            failure.phase?.takeIf { it in naRuntimeFailurePhases }?.let { put("phase", it) }
            failure.statusCode?.takeIf { it in 100..599 }?.let { put("httpStatus", it) }
        }
        val callSites = causes.asSequence().flatMap { it.stackTrace.asSequence() }
            .filter { it.className.startsWith("cn.com.omnimind.bot.") }
            .map { "${it.className}.${it.methodName}:${it.lineNumber}" }
            .distinct().take(6).joinToString(" <- ")
        if (callSites.isNotEmpty()) put("callSites", callSites)
    }

    private val diagnosticMethods = setOf(
        "status", "disconnect", "initialize", "authenticate", "logout", "model/list",
        "collaborationMode/list", "config/read", "agent/list", "agent/refresh",
        "agent/checkUpdates", "agent/save", "agent/delete", "agent/test", "agent/prepare",
        "agent/uninstall", "agent/config/read", "agent/config/write", "agent/config/rollback",
        "config/na/personal", "config/remote/read", "config/remote/write", "config/remote/test",
        "config/remote/fs/list", "config/remote/fs/read", "config/remote/fs/write",
        "config/remote/fs/move", "config/remote/fs/delete", "providers/list", "providers/set",
        "providers/disable", "session/new", "session/load", "session/resume", "session/read",
        "session/list", "session/fork", "session/close", "session/delete", "session/set_mode",
        "session/set_config_option", "session/archive", "session/unarchive", "session/name/set",
        "session/prompt", "session/cancel", "\$/cancel_request", "review/start", "notifyAcpExtension",
    )

    private fun providerResponseFailureKind(error: Throwable): String? {
        for (cause in generateSequence(error) { it.cause }) {
            val status: Int?
            val code: String?
            when (cause) {
                is JsonRpcException -> {
                    val kind = ((cause.data as? JsonObject)?.get("failureKind") as? JsonPrimitive)?.content
                    if (kind in knownFailureKinds) return kind
                    continue
                }
                is AgentProviderStreamException -> {
                    status = cause.statusCode
                    code = cause.providerCode
                }
                is AgentStreamRequestException -> {
                    status = cause.statusCode
                    code = runCatching {
                        val root = Json.parseToJsonElement(cause.responseBody.orEmpty()) as? JsonObject
                        val detail = root?.get("error") as? JsonObject
                        (detail?.get("code") as? JsonPrimitive)?.content
                            ?: (detail?.get("type") as? JsonPrimitive)?.content
                            ?: (root?.get("code") as? JsonPrimitive)?.content
                    }.getOrNull()
                }
                else -> continue
            }
            when (code?.lowercase()) {
                "insufficient_quota", "quota_exceeded", "quota_exhausted",
                "insufficient_balance", "billing_hard_limit_reached" -> return PROVIDER_QUOTA_EXCEEDED
                "rate_limit_exceeded", "rate_limit_error" -> return PROVIDER_RATE_LIMITED
                "authentication_error", "invalid_api_key" -> return PROVIDER_AUTHENTICATION_FAILED
                "model_not_found" -> return PROVIDER_MODEL_UNAVAILABLE
            }
            when (status) {
                401 -> return PROVIDER_AUTHENTICATION_FAILED
                429 -> return PROVIDER_REQUEST_LIMITED
                400, 403, 422 -> return PROVIDER_REQUEST_REJECTED
                in 500..599 -> return PROVIDER_SERVICE_UNAVAILABLE
            }
        }
        return null
    }

    private fun isRequestTimeout(error: Throwable): Boolean =
        generateSequence(error) { it.cause }.any { it is java.net.SocketTimeoutException }

    /** Preserve the complete provider diagnostic while removing credentials. */
    fun safeDiagnosticMessage(error: Throwable): String {
        val raw = generateSequence(error) { it.cause }
            .mapNotNull { it.message?.trim()?.takeIf(String::isNotEmpty) }
            .distinct()
            .joinToString("; ")
            .ifBlank { error.javaClass.simpleName }
        val redacted = raw
            .replace(
                Regex("Bearer\\s+[A-Za-z0-9._~+/=-]+", RegexOption.IGNORE_CASE),
                "Bearer ***"
            )
            .replace(
                Regex(
                    "(api[_-]?key|token|authorization)\\s*[:=]\\s*[^,;\\s]+",
                    RegexOption.IGNORE_CASE
                ),
                "\\$1=***"
            )
        return redacted
    }

    private fun isAuthenticationFailure(error: Throwable): Boolean =
        errorMessages(error).any {
            it.contains("authenticationerror") || it.contains("authentication_error") ||
                it.contains("invalid api key") || it.contains("incorrect api key") ||
                it.contains("身份验证失败") ||
                Regex("(?:failed|失败)\\s*\\(401\\)").containsMatchIn(it)
        }

    private fun isProviderNotBound(error: Throwable): Boolean =
        errorMessages(error).any {
            it.contains("not bound to scene.dispatch.model") ||
                it.contains("provider is not bound") ||
                it.contains("scene.dispatch.model") &&
                it.contains("no verified provider/model binding")
        }

    private fun isProviderModelUnavailable(error: Throwable): Boolean =
        errorMessages(error).any {
            (it.contains("bound agent model") &&
                (it.contains("not available") || it.contains("no model"))) ||
                (it.contains("chat completion stream request failed(404)") &&
                    (it.contains("invalid model") || it.contains("model_not_found")))
        }

    private fun isProviderUnavailable(error: Throwable): Boolean =
        errorMessages(error).any {
            it.contains("provider") &&
                (it.contains("unavailable") ||
                    it.contains("no usable credentials") ||
                    it.contains("not configured"))
        }

    private fun isStreamInterrupted(error: Throwable): Boolean =
        generateSequence(error) { it.cause }.any { candidate ->
            candidate is AgentStreamRequestException &&
                (candidate.statusCode == null || candidate.statusCode in 200..299) &&
                listOf("software caused connection abort", "connection reset", "stream was reset", "unexpected end of stream", "broken pipe")
                    .any { candidate.reason.contains(it, ignoreCase = true) }
        }

    private fun isStreamIdleTimeout(error: Throwable): Boolean =
        generateSequence(error) { it.cause }.any {
            it.message.orEmpty().contains(
                "chat completion stream idle timeout",
                ignoreCase = true,
            )
        }

    private fun errorMessages(error: Throwable): Sequence<String> =
        generateSequence(error) { it.cause }
            .map { it.message.orEmpty().lowercase() }

    private fun isIncompleteToolCall(error: Throwable): Boolean =
        generateSequence(error) { it.cause }.any { candidate ->
            candidate is AgentIncompleteToolCallException ||
                Regex("tool_call\\[\\d+] missing function\\.name", RegexOption.IGNORE_CASE)
                    .containsMatchIn(candidate.message.orEmpty())
        }

    private fun isHarnessPreparationInProgress(error: Throwable): Boolean =
        errorMessages(error).any {
            it.contains("harness preparation is already running") ||
                it.contains("harness preparation in progress")
        }

    private fun isHarnessProfileMissing(error: Throwable): Boolean =
        errorMessages(error).any {
            it.contains("profile \"acp\" does not exist") ||
                it.contains("profile 'acp' does not exist")
        }

    private fun isCertificateValidationFailure(error: Throwable): Boolean {
        return generateSequence(error) { it.cause }.any { candidate ->
            val className = candidate.javaClass.name.lowercase()
            val message = candidate.message.orEmpty().lowercase()
            className.contains("sslhandshakeexception") ||
                className.contains("certpathvalidatorexception") ||
                message.contains("trust anchor") ||
                message.contains("unable to find valid certification path") ||
                message.contains("certpath") ||
                message.contains("certificate chain") ||
                message.contains("chain validation failed") ||
                message.contains("pkix")
        }
    }
}
