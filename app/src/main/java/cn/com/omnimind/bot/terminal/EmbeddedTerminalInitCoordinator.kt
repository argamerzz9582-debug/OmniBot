package cn.com.omnimind.bot.terminal

import android.content.Context
import cn.com.omnimind.baselib.util.OmniLog
import cn.com.omnimind.bot.termux.TermuxCommandRunner
import cn.com.omnimind.bot.termux.TermuxLiveEnvironmentResult
import com.ai.assistance.operit.terminal.TerminalManager
import com.ai.assistance.operit.terminal.setup.EnvironmentSetupLogic
import com.rk.terminal.runtime.TerminalDistribution
import com.rk.settings.Settings
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import kotlinx.coroutines.ensureActive
import kotlin.coroutines.coroutineContext

object EmbeddedTerminalInitCoordinator {
    private const val TAG = "EmbeddedTerminalInit"
    private const val MAX_INIT_LOG_LINES = 160

    private val BASE_PACKAGE_NAMES = listOf(
        "bash",
        "ca-certificates",
        "curl",
        "git",
        "gcompat",
        "glib",
        "nodejs",
        "npm",
        "python3",
        "py3-pip",
        "py3-virtualenv",
        "ripgrep",
        "tmux",
        "xz"
    )

    internal sealed interface PreparationRequest {
        data class Prepare(val packageIds: List<String>? = null) : PreparationRequest
        data class Switch(val distribution: TerminalDistribution.Spec) : PreparationRequest
    }

    private data class EmbeddedTerminalInitState(
        val request: PreparationRequest? = null,
        val running: Boolean = false,
        val completed: Boolean = false,
        val success: Boolean? = null,
        val progress: Double = 0.0,
        val stage: String = "",
        val logLines: List<String> = emptyList(),
        val startedAt: Long = 0L,
        val updatedAt: Long = 0L,
        val completedAt: Long? = null,
        val seenBasePackages: Set<String> = emptySet(),
        val phase: String? = null,
        val distribution: String? = null,
        val downloadedBytes: Long = 0L,
        val totalBytes: Long = 0L,
        val error: String? = null
    )

    private val mainScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val workerScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val stateLock = Any()
    private val listenerLock = Any()
    private val listeners = linkedSetOf<(Map<String, Any?>) -> Unit>()

    private var embeddedTerminalInitState = EmbeddedTerminalInitState()
    private var activeRun: CompletableDeferred<TermuxLiveEnvironmentResult>? = null
    private var activeJob: Job? = null

    fun addListener(listener: (Map<String, Any?>) -> Unit) {
        synchronized(listenerLock) {
            listeners.add(listener)
        }
    }

    fun removeListener(listener: (Map<String, Any?>) -> Unit) {
        synchronized(listenerLock) {
            listeners.remove(listener)
        }
    }

    fun buildSnapshot(): Map<String, Any?> {
        val snapshot = synchronized(stateLock) {
            embeddedTerminalInitState
        }
        return mapOf(
            "running" to snapshot.running,
            "completed" to snapshot.completed,
            "success" to snapshot.success,
            "progress" to snapshot.progress,
            "stage" to snapshot.stage,
            "logLines" to snapshot.logLines,
            "startedAt" to snapshot.startedAt.takeIf { it > 0L },
            "updatedAt" to snapshot.updatedAt.takeIf { it > 0L },
            "completedAt" to snapshot.completedAt,
            "phase" to snapshot.phase,
            "distribution" to snapshot.distribution,
            "downloadedBytes" to snapshot.downloadedBytes,
            "totalBytes" to snapshot.totalBytes,
            "error" to snapshot.error,
            "requestKind" to when (snapshot.request) {
                is PreparationRequest.Switch -> "switch"
                is PreparationRequest.Prepare -> "prepare"
                null -> null
            },
            "packageIds" to (snapshot.request as? PreparationRequest.Prepare)?.packageIds
        )
    }

    fun startInBackground(context: Context): Boolean {
        val appContext = context.applicationContext
        val run = synchronized(stateLock) {
            // Display callbacks do not erase a failure or restart installation.
            if (embeddedTerminalInitState.startedAt != 0L || activeRun?.isCompleted == false) {
                return false
            }
            reservePreparationLocked(appContext, PreparationRequest.Prepare())
        }
        EmbeddedTerminalInstallService.observe(appContext)
        run.second.start()
        return true
    }

    suspend fun prepare(
        context: Context,
        selectedPackageIds: List<String>? = null
    ): TermuxLiveEnvironmentResult {
        val appContext = context.applicationContext
        var worker: Job? = null
        val deferred = synchronized(stateLock) {
            activeRun?.takeIf { !it.isCompleted } ?: reservePreparationLocked(
                appContext,
                PreparationRequest.Prepare(selectedPackageIds?.toList())
            ).let { (result, job) ->
                worker = job
                result
            }
        }
        worker?.let {
            EmbeddedTerminalInstallService.observe(appContext)
            it.start()
        }
        val status = deferred.await()
        return if (worker == null && selectedPackageIds != null && status.success) {
            prepare(appContext, selectedPackageIds)
        } else status
    }

    suspend fun switchDistribution(
        context: Context,
        distribution: TerminalDistribution.Spec
    ): TermuxLiveEnvironmentResult = submit(context, PreparationRequest.Switch(distribution))

    internal suspend fun retry(
        context: Context,
        restoredRequest: PreparationRequest? = null
    ): TermuxLiveEnvironmentResult = submit(context, restoredRequest)

    private suspend fun submit(
        context: Context,
        requested: PreparationRequest?
    ): TermuxLiveEnvironmentResult {
        val appContext = context.applicationContext
        var worker: Job? = null
        val deferred = synchronized(stateLock) {
            // Resolve an in-app retry and admit it under the same lock. A new
            // request cannot replace its target between selection and admission.
            val request = requested ?: embeddedTerminalInitState.request ?: PreparationRequest.Prepare()
            val current = activeRun?.takeIf { !it.isCompleted }
            if (current != null) {
                if (embeddedTerminalInitState.request != request) {
                    return failure("Another terminal setup task is already running. Please try again later.")
                }
                current
            } else {
                reservePreparationLocked(appContext, request).let { (result, job) ->
                    worker = job
                    result
                }
            }
        }
        worker?.let {
            EmbeddedTerminalInstallService.observe(appContext)
            it.start()
        }
        return deferred.await()
    }

    fun cancelCurrent(): Boolean = synchronized(stateLock) {
        val job = activeJob?.takeIf { !it.isCompleted } ?: return false
        job.cancel(CancellationException("User canceled terminal environment setup"))
        true
    }

    /** Register cancellation ownership before making the worker runnable. */
    private fun reservePreparationLocked(
        context: Context,
        request: PreparationRequest
    ): Pair<CompletableDeferred<TermuxLiveEnvironmentResult>, Job> {
        val deferred = CompletableDeferred<TermuxLiveEnvironmentResult>()
        activeRun = deferred
        resetEmbeddedTerminalInitStateLocked(request)
        val job = workerScope.launch(start = CoroutineStart.LAZY) {
            try {
                val result = when (request) {
                    is PreparationRequest.Prepare -> runPreparation(context, request.packageIds)
                    is PreparationRequest.Switch -> runDistributionSwitch(context, request.distribution)
                }
                completeRun(deferred, result)
            } catch (error: CancellationException) {
                completeRun(deferred, failure("Terminal environment setup was canceled. Download progress has been preserved."), cancelled = true)
            } catch (error: Exception) {
                OmniLog.e(TAG, "Failed to prepare embedded terminal runtime", error)
                completeRun(deferred, failure(error.message ?: "Failed to check the embedded terminal environment"))
            }
        }
        activeJob = job
        // A lazy worker cancelled before start never enters its try/finally.
        // The same completion boundary also releases that reservation.
        job.invokeOnCompletion { error ->
            if (error is CancellationException) {
                completeRun(deferred, failure("Terminal environment setup was canceled. Download progress has been preserved."), cancelled = true)
            }
        }
        return deferred to job
    }

    private fun completeRun(
        deferred: CompletableDeferred<TermuxLiveEnvironmentResult>,
        status: TermuxLiveEnvironmentResult,
        cancelled: Boolean = false
    ) {
        synchronized(stateLock) {
            if (activeRun !== deferred || deferred.isCompleted) return
            emitEmbeddedTerminalInitProgress(
                kind = if (status.success) "status" else "error",
                message = status.message,
                phase = if (cancelled) "cancelled" else if (status.success) "ready" else "error",
                distribution = embeddedTerminalInitState.distribution,
                error = status.message.takeUnless { status.success }
            )
            markEmbeddedTerminalInitCompleted(status.success, status.message)
            activeRun = null
            activeJob = null
            deferred.complete(status)
        }
    }

    private fun failure(message: String) = TermuxLiveEnvironmentResult(
        success = false,
        wrapperReady = false,
        sharedStorageReady = false,
        message = message
    )

    private suspend fun runPreparation(
        context: Context,
        selectedPackageIds: List<String>?
    ): TermuxLiveEnvironmentResult {
        emitEmbeddedTerminalInitProgress(kind = "status", message = "Preparing the embedded terminal environment")
        val runtimeStatus = TermuxCommandRunner.prepareLiveEnvironment(
            context = context,
            installBasePackages = selectedPackageIds == null
        ) { progress ->
            emitEmbeddedTerminalInitProgress(
                kind = progress.kind.name.lowercase(),
                message = progress.message,
                phase = progress.phase,
                distribution = progress.distribution,
                downloadedBytes = progress.downloadedBytes,
                totalBytes = progress.totalBytes,
                explicitProgress = progress.progress,
                error = progress.error
            )
        }
        if (!runtimeStatus.success || selectedPackageIds == null) return runtimeStatus
        val setupResult = EmbeddedTerminalSetupManager(context).installPackages(selectedPackageIds) { kind, message ->
            emitEmbeddedTerminalInitProgress(kind = kind, message = message)
        }
        return TermuxLiveEnvironmentResult(
            success = setupResult.success,
            wrapperReady = runtimeStatus.wrapperReady,
            sharedStorageReady = runtimeStatus.sharedStorageReady,
            message = setupResult.message
        )
    }

    private suspend fun runDistributionSwitch(
        context: Context,
        distribution: TerminalDistribution.Spec
    ): TermuxLiveEnvironmentResult {
        emitEmbeddedTerminalInitProgress(
            kind = "status",
            message = "Preparing the ${distribution.displayName} terminal environment",
            phase = "checking",
            distribution = distribution.id
        )
        var runtimeFailureMessage: String? = null
        val manager = TerminalManager.getInstance(context)
        val initialized = manager.initializeEnvironment(distribution = distribution) { progress ->
            progress.error?.takeIf { it.isNotBlank() }?.let { runtimeFailureMessage = it }
            emitEmbeddedTerminalInitProgress(
                kind = if (progress.error == null) "status" else "error",
                message = progress.message,
                phase = progress.phase,
                distribution = progress.distribution,
                downloadedBytes = progress.downloadedBytes,
                totalBytes = progress.totalBytes,
                explicitProgress = progress.progress,
                error = progress.error
            )
        }
        if (!initialized) {
            return failure(runtimeFailureMessage ?: "Failed to prepare the ${distribution.displayName} terminal environment.")
        }
        emitEmbeddedTerminalInitProgress(
            kind = "status",
            message = "Verifying the ${distribution.displayName} terminal environment",
            phase = "verifying",
            distribution = distribution.id,
            explicitProgress = 0.98
        )
        val probe = manager.executeHiddenCommand(
            command = EnvironmentSetupLogic.buildInventoryProbeCommand(emptyList()),
            executorKey = "distribution-switch-${distribution.id}",
            timeoutMs = 60_000L,
            distribution = distribution
        )
        if (!probe.isOk || probe.exitCode != 0) {
            val details = probe.error.ifBlank {
                EmbeddedTerminalRuntime.sanitizeTerminalNoise(probe.output).trim().takeLast(800)
                    .ifBlank { "Runtime verification failed (exit code ${probe.exitCode})." }
            }
            return failure("Failed to verify the ${distribution.displayName} terminal environment: $details")
        }
        // Commit selection before publishing success or admitting another run.
        // A cancelled preparation leaves the previous distribution selected.
        coroutineContext.ensureActive()
        manager.closeAllSessions()
        Settings.terminal_distribution = distribution.workingMode
        Settings.working_Mode = distribution.workingMode
        return TermuxLiveEnvironmentResult(
            success = true,
            wrapperReady = true,
            sharedStorageReady = true,
            message = "The ${distribution.displayName} terminal environment is ready."
        )
    }

    private fun emitEmbeddedTerminalInitProgress(
        kind: String,
        message: String,
        phase: String? = null,
        distribution: String? = null,
        downloadedBytes: Long = 0L,
        totalBytes: Long = 0L,
        explicitProgress: Double? = null,
        error: String? = null
    ) {
        if (message.isBlank()) {
            return
        }
        updateEmbeddedTerminalInitState(
            kind,
            message,
            phase,
            distribution,
            downloadedBytes,
            totalBytes,
            explicitProgress,
            error
        )
        val payload = mapOf(
            "kind" to kind,
            "message" to message,
            "timestamp" to System.currentTimeMillis(),
            "phase" to phase,
            "distribution" to distribution,
            "downloadedBytes" to downloadedBytes,
            "totalBytes" to totalBytes,
            "progress" to explicitProgress,
            "error" to error
        )
        dispatchProgress(payload)
    }

    private fun dispatchProgress(payload: Map<String, Any?>) {
        val currentListeners = synchronized(listenerLock) {
            listeners.toList()
        }
        if (currentListeners.isEmpty()) {
            return
        }
        mainScope.launch {
            currentListeners.forEach { listener ->
                runCatching {
                    listener(payload)
                }
            }
        }
    }

    private fun resetEmbeddedTerminalInitStateLocked(request: PreparationRequest) {
        val now = System.currentTimeMillis()
        embeddedTerminalInitState = EmbeddedTerminalInitState(
            request = request,
            distribution = (request as? PreparationRequest.Switch)?.distribution?.id
                ?: TerminalDistribution.selected().id,
            running = true,
            completed = false,
            success = null,
            progress = 0.02,
            stage = "Getting ready",
            logLines = listOf("[System] Starting embedded terminal environment setup..."),
            startedAt = now,
            updatedAt = now
        )
    }

    private fun updateEmbeddedTerminalInitState(
        kind: String,
        message: String,
        phase: String?,
        distribution: String?,
        downloadedBytes: Long,
        totalBytes: Long,
        explicitProgress: Double?,
        error: String?
    ) {
        val normalizedMessage = message.trim()
        if (normalizedMessage.isBlank()) {
            return
        }

        val normalizedLines = normalizeEmbeddedTerminalInitLines(normalizedMessage)
        if (normalizedLines.isEmpty()) {
            return
        }

        synchronized(stateLock) {
            val now = System.currentTimeMillis()
            val current =
                if (embeddedTerminalInitState.startedAt == 0L) {
                    EmbeddedTerminalInitState(
                        running = true,
                        startedAt = now,
                        updatedAt = now
                    )
                } else {
                    embeddedTerminalInitState
                }

            val nextSeenBasePackages =
                if (kind == "output") {
                    current.seenBasePackages + extractSeenBasePackages(normalizedLines)
                } else {
                    current.seenBasePackages
                }

            val derivedProgress = explicitProgress?.let { downloadProgress ->
                // Runtime download occupies the preparation section before package setup.
                0.14 + downloadProgress.coerceIn(0.0, 1.0) * 0.42
            } ?: deriveEmbeddedTerminalInitProgress(
                kind = kind,
                message = normalizedMessage,
                seenBasePackages = nextSeenBasePackages,
                currentProgress = current.progress
            )

            embeddedTerminalInitState = current.copy(
                running = true,
                completed = false,
                success = null,
                progress = maxOf(current.progress, derivedProgress).coerceAtMost(0.99),
                stage = if (kind == "output") current.stage else normalizedMessage,
                logLines = mergeEmbeddedTerminalInitLogLines(
                    current.logLines,
                    formatEmbeddedTerminalInitLogLines(kind, normalizedLines)
                ),
                updatedAt = now,
                seenBasePackages = nextSeenBasePackages,
                phase = phase ?: current.phase,
                distribution = distribution ?: current.distribution,
                downloadedBytes = downloadedBytes,
                totalBytes = totalBytes,
                error = error ?: current.error
            )
        }
    }

    private fun markEmbeddedTerminalInitCompleted(
        success: Boolean,
        finalMessage: String
    ) {
        val normalizedMessage = finalMessage.trim().ifBlank {
            if (success) {
                "The embedded terminal environment and required Agent CLI packages are ready."
            } else {
                "Failed to check the embedded terminal environment"
            }
        }
        synchronized(stateLock) {
            val now = System.currentTimeMillis()
            val current = embeddedTerminalInitState
            embeddedTerminalInitState = current.copy(
                running = false,
                completed = true,
                success = success,
                progress = if (success) 1.0 else current.progress.coerceAtLeast(0.02),
                stage = normalizedMessage,
                updatedAt = now,
                completedAt = now,
                phase = if (success) "ready" else current.phase.takeIf { it == "cancelled" } ?: "error",
                error = normalizedMessage.takeUnless { success }
            )
        }
        val completed = buildSnapshot()
        // Publish after committing the terminal snapshot. Consumers may read
        // the snapshot from this callback, including when startup had no waiter.
        dispatchProgress(
            mapOf(
                "kind" to if (success) "status" else "error",
                "message" to normalizedMessage,
                "timestamp" to System.currentTimeMillis(),
                "phase" to completed["phase"],
                "distribution" to completed["distribution"],
                "error" to normalizedMessage.takeUnless { success }
            )
        )
    }

    private fun normalizeEmbeddedTerminalInitLines(message: String): List<String> {
        return message
            .replace("\r\n", "\n")
            .replace('\r', '\n')
            .split('\n')
            .map { it.trimEnd() }
            .filter { it.isNotBlank() }
    }

    private fun formatEmbeddedTerminalInitLogLines(
        kind: String,
        lines: List<String>
    ): List<String> {
        val prefix =
            when (kind) {
                "error" -> "[Error] "
                "output" -> ""
                else -> "[Stage] "
            }
        return lines.map { line -> "$prefix$line" }
    }

    private fun mergeEmbeddedTerminalInitLogLines(
        currentLines: List<String>,
        appendedLines: List<String>
    ): List<String> {
        if (appendedLines.isEmpty()) {
            return currentLines
        }
        val merged = currentLines + appendedLines
        return if (merged.size > MAX_INIT_LOG_LINES) {
            merged.takeLast(MAX_INIT_LOG_LINES)
        } else {
            merged
        }
    }

    private fun extractSeenBasePackages(lines: List<String>): Set<String> {
        val lowerCaseLines = lines.map { it.lowercase() }
        return BASE_PACKAGE_NAMES.filter { packageName ->
            val lowerPackageName = packageName.lowercase()
            lowerCaseLines.any { line ->
                line.contains(lowerPackageName) &&
                    (
                        line.contains("fetch ") ||
                            line.contains("installing ") ||
                            line.contains("upgrading ") ||
                            line.contains("get:") ||
                            line.contains("selecting previously") ||
                            line.contains("unpacking") ||
                            line.contains("setting up") ||
                            line.contains("preparing to unpack")
                        )
            }
        }.toSet()
    }

    private fun deriveEmbeddedTerminalInitProgress(
        kind: String,
        message: String,
        seenBasePackages: Set<String>,
        currentProgress: Double
    ): Double {
        val normalizedMessage = message.trim()
        val stageProgress =
            when {
                normalizedMessage.contains("Preparing the embedded terminal environment") -> 0.04
                normalizedMessage.contains("Preparing the workspace and runtime directories") -> 0.10
                normalizedMessage.contains("Initializing the host terminal runtime") -> 0.14
                normalizedMessage.contains("Verifying terminal runtime resources") -> 0.24
                normalizedMessage.contains("Installing terminal runtime resources") -> 0.42
                normalizedMessage.contains("Host terminal environment verification complete") -> 0.60
                normalizedMessage.contains("Checking required Agent CLI packages") -> 0.68
                normalizedMessage.contains("Required Agent CLI packages are ready") -> 0.96
                normalizedMessage.contains("Installing required Agent CLI packages") -> 0.72
                normalizedMessage.contains("Required Agent CLI package installation complete") -> 0.98
                normalizedMessage.contains("Checking the selected development tools") -> 0.64
                normalizedMessage.contains("Installing the selected development tools") -> 0.72
                normalizedMessage.contains("Verifying the selected development tools") -> 0.96
                normalizedMessage.contains("Development environment setup completed") -> 0.99
                normalizedMessage.contains("The selected development tools are ready") -> 0.99
                normalizedMessage.contains("are ready") -> 1.0
                else -> null
            }
        if (stageProgress != null) {
            return stageProgress
        }

        if (kind == "output" && seenBasePackages.isNotEmpty()) {
            val packageRatio = seenBasePackages.size.toDouble() / BASE_PACKAGE_NAMES.size.toDouble()
            val outputProgress = 0.72 + packageRatio * 0.22
            return maxOf(currentProgress, outputProgress)
        }

        if (kind == "output" && currentProgress >= 0.72) {
            return (currentProgress + 0.004).coerceAtMost(0.94)
        }

        return currentProgress
    }
}
