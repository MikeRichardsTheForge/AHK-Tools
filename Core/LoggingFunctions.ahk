#Requires AutoHotkey v2.0

; ==========================================================
; LoggingFunctions.ahk
; Shared Forge logging library
; ==========================================================
;
; Responsibilities
; - Start and manage an in-memory log session
; - Write formatted log entries
; - Persist logs on error, or optionally on success
; - Open the current log or log folder
; - Purge old logs
;
; Dependencies
; - ForgeUtilities.ahk
;   EnsureDirectoryExists()
;   FileDeleteIfExists()
;   SafeFileName()
;   GetDisplayTimestamp()
;   GetFileSafeTimestamp()
; ==========================================================

global g_LogState := ""

InitializeLogBuffer(toolName, systemConfig, toolConfig := unset) {
    global g_LogState

    g_LogState := Map()
    g_LogState["ToolName"] := toolName
    g_LogState["StartedAt"] := GetDisplayTimestamp()
    g_LogState["StartedAtFileSafe"] := GetFileSafeTimestamp()
    g_LogState["Entries"] := []
    g_LogState["HasWrittenFile"] := false
    g_LogState["SystemConfig"] := systemConfig
    g_LogState["ToolConfig"] := IsSet(toolConfig) && IsObject(toolConfig) ? toolConfig : Map()

    g_LogState["LogOnSuccess"] := Integer(Forge_Log_GetSetting("LogOnSuccess", systemConfig, g_LogState["ToolConfig"], 0))
    g_LogState["LogOnError"] := Integer(Forge_Log_GetSetting("LogOnError", systemConfig, g_LogState["ToolConfig"], 1))
    g_LogState["DebugLogging"] := Integer(Forge_Log_GetSetting("DebugLogging", systemConfig, g_LogState["ToolConfig"], 0))
    g_LogState["OpenLogOnError"] := Integer(Forge_Log_GetSetting("OpenLogOnError", systemConfig, g_LogState["ToolConfig"], 0))
    g_LogState["OpenFolderOnError"] := Integer(Forge_Log_GetSetting("OpenFolderOnError", systemConfig, g_LogState["ToolConfig"], 0))

    retentionDefault := Forge_Log_GetSetting("DefaultLogRetentionDays", systemConfig, unset, 30)
    g_LogState["RetentionDays"] := Integer(Forge_Log_GetSetting("RetentionDays", systemConfig, g_LogState["ToolConfig"], retentionDefault))

    logDirFallback := ""
    if IsObject(systemConfig) && systemConfig.Has("LogsDir") {
        logDirFallback := systemConfig["LogsDir"]
    }

    logDir := Forge_Log_GetSetting("LogsDir", systemConfig, g_LogState["ToolConfig"], logDirFallback)
    EnsureLogDirectoryExists(logDir)

    g_LogState["LogDir"] := logDir
    g_LogState["LogPath"] := logDir "\" BuildLogFileName(toolName, g_LogState["StartedAtFileSafe"])

    WriteLogDivider("SESSION START")
    WriteContextEntry("Tool", toolName)
    WriteContextEntry("Started", g_LogState["StartedAt"])

    if g_LogState["ToolConfig"].Has("Version") && g_LogState["ToolConfig"]["Version"] != "" {
        WriteContextEntry("Version", g_LogState["ToolConfig"]["Version"])
    }

    if g_LogState["ToolConfig"].Has("OperationalMode") && g_LogState["ToolConfig"]["OperationalMode"] != "" {
        WriteContextEntry("OperationalMode", g_LogState["ToolConfig"]["OperationalMode"])
    }

    if g_LogState["ToolConfig"].Has("Author") && g_LogState["ToolConfig"]["Author"] != "" {
        WriteContextEntry("Author", g_LogState["ToolConfig"]["Author"])
    }

    if g_LogState["ToolConfig"].Has("ToolIniPath") && g_LogState["ToolConfig"]["ToolIniPath"] != "" {
        WriteContextEntry("ToolIniPath", g_LogState["ToolConfig"]["ToolIniPath"])
    }

    if IsObject(systemConfig) && systemConfig.Has("SystemIniPath") && systemConfig["SystemIniPath"] != "" {
        WriteContextEntry("SystemIniPath", systemConfig["SystemIniPath"])
    }

    WriteContextEntry("LogPath", g_LogState["LogPath"])
}

HasActiveLogBuffer() {
    global g_LogState
    return IsObject(g_LogState)
}

ResetLogBuffer() {
    global g_LogState
    g_LogState := ""
}

DiscardLogBuffer() {
    global g_LogState

    if !IsObject(g_LogState) {
        return
    }

    WriteLogDivider("SESSION SUCCESS")
    WriteContextEntry("Ended", GetDisplayTimestamp())

    if g_LogState["LogOnSuccess"] = 1 {
        WriteLogEntry("Successful run configured to persist log.")
        WriteLogToDisk(true)
    }

    g_LogState := ""
}

WriteLogEntry(message, level := "INFO") {
    global g_LogState

    if !IsObject(g_LogState) {
        return
    }

    line := "[" GetDisplayTimestamp() "] [" level "] " message
    g_LogState["Entries"].Push(line)
}

WriteWarningEntry(message) {
    WriteLogEntry(message, "WARN")
}

WriteErrorEntry(message, err := unset) {
    WriteLogEntry(message, "ERROR")

    if !IsSet(err) {
        return
    }

    formatted := FormatExceptionForLog(err)
    if formatted = "" {
        return
    }

    lines := StrSplit(formatted, "`n", "`r")
    for _, line in lines {
        if Trim(line) != "" {
            WriteLogEntry(line, "ERROR")
        }
    }
}

WriteDebugEntry(message) {
    global g_LogState

    if !IsObject(g_LogState) {
        return
    }

    if g_LogState["DebugLogging"] != 1 {
        return
    }

    WriteLogEntry(message, "DEBUG")
}

WriteContextEntry(label, value, level := "INFO") {
    WriteLogEntry(label ": " value, level)
}

WriteLogDivider(label := "") {
    if label = "" {
        WriteLogEntry("--------------------------------------------------")
    }
    else {
        WriteLogEntry("--------------- " label " ---------------")
    }
}

WriteErrorLog() {
    global g_LogState

    if !IsObject(g_LogState) {
        return ""
    }

    if g_LogState["LogOnError"] != 1 {
        return ""
    }

    WriteLogDivider("SESSION FAILURE")
    WriteContextEntry("Ended", GetDisplayTimestamp())

    logPath := WriteLogToDisk(true)

    if g_LogState["OpenLogOnError"] = 1 {
        OpenCurrentLog()
    }

    if g_LogState["OpenFolderOnError"] = 1 {
        OpenLogFolder()
    }

    return logPath
}

WriteLogToDisk(force := false) {
    global g_LogState

    if !IsObject(g_LogState) {
        return ""
    }

    if !force && g_LogState["LogOnSuccess"] != 1 {
        return ""
    }

    out := ""
    for _, line in g_LogState["Entries"] {
        out .= line "`r`n"
    }

    FileDeleteIfExists(g_LogState["LogPath"])
    FileAppend(out, g_LogState["LogPath"], "UTF-8")
    g_LogState["HasWrittenFile"] := true

    return g_LogState["LogPath"]
}

GetCurrentLogPath() {
    global g_LogState

    if !IsObject(g_LogState) {
        return ""
    }

    return g_LogState["LogPath"]
}

OpenCurrentLog() {
    path := GetCurrentLogPath()

    if path = "" {
        return false
    }

    if !FileExist(path) {
        return false
    }

    q := Chr(34)
    Run(q path q)
    return true
}

OpenLogFolder() {
    global g_LogState

    if !IsObject(g_LogState) {
        return false
    }

    dir := g_LogState["LogDir"]

    if dir = "" {
        return false
    }

    if !DirExist(dir) {
        return false
    }

    q := Chr(34)
    Run(q dir q)
    return true
}

PurgeOldLogs(systemConfig, daysOverride := "") {
    logDir := ResolveLogDirectory(systemConfig)

    if !DirExist(logDir) {
        return 0
    }

    if daysOverride = "" {
        days := Integer(Forge_Log_GetSetting("DefaultLogRetentionDays", systemConfig, unset, 30))
    }
    else {
        days := Integer(daysOverride)
    }

    cutoff := DateAdd(A_Now, -days, "Days")
    removed := 0

    loop files logDir "\*.log", "F" {
        if A_LoopFileTimeModified < cutoff {
            try {
                FileDelete(A_LoopFileFullPath)
                removed += 1
            }
        }
    }

    return removed
}

CountExistingLogs(toolName := "", systemConfig := "") {
    if IsObject(systemConfig) {
        logDir := ResolveLogDirectory(systemConfig)
    }
    else {
        global g_LogState

        if !IsObject(g_LogState) {
            return 0
        }

        logDir := g_LogState["LogDir"]
    }

    if !DirExist(logDir) {
        return 0
    }

    if toolName = "" {
        pattern := "*.log"
    }
    else {
        pattern := SafeFileName(toolName) "_*.log"
    }

    count := 0

    loop files logDir "\" pattern, "F" {
        count += 1
    }

    return count
}

GetLogSessionValue(key, default := "") {
    global g_LogState

    if !IsObject(g_LogState) {
        return default
    }

    if g_LogState.Has(key) {
        return g_LogState[key]
    }

    return default
}

SetLogSessionValue(key, value) {
    global g_LogState

    if !IsObject(g_LogState) {
        return false
    }

    g_LogState[key] := value
    return true
}

CaptureException(err) {
    data := Map()

    try {
        data["Message"] := err.Message
    }
    catch {
        data["Message"] := ""
    }

    try {
        data["What"] := err.What
    }
    catch {
        data["What"] := ""
    }

    try {
        data["Extra"] := err.Extra
    }
    catch {
        data["Extra"] := ""
    }

    try {
        data["File"] := err.File
    }
    catch {
        data["File"] := ""
    }

    try {
        data["Line"] := err.Line
    }
    catch {
        data["Line"] := ""
    }

    try {
        data["Stack"] := err.Stack
    }
    catch {
        data["Stack"] := ""
    }

    return data
}

FormatExceptionForLog(err) {
    data := CaptureException(err)
    out := ""

    if data["Message"] != "" {
        out .= "Exception Message: " data["Message"] "`r`n"
    }

    if data["What"] != "" {
        out .= "What: " data["What"] "`r`n"
    }

    if data["Extra"] != "" {
        out .= "Extra: " data["Extra"] "`r`n"
    }

    if data["File"] != "" {
        out .= "File: " data["File"] "`r`n"
    }

    if data["Line"] != "" {
        out .= "Line: " data["Line"] "`r`n"
    }

    if data["Stack"] != "" {
        out .= "Stack: " data["Stack"] "`r`n"
    }

    return RTrim(out, "`r`n")
}

ResolveLogDirectory(systemConfig, toolConfig := unset) {
    fallback := ""
    if IsObject(systemConfig) && systemConfig.Has("LogsDir") {
        fallback := systemConfig["LogsDir"]
    }

    return Forge_Log_GetSetting("LogsDir", systemConfig, IsSet(toolConfig) ? toolConfig : unset, fallback)
}

BuildLogFileName(toolName, timestamp := "") {
    safeToolName := SafeFileName(toolName)

    if timestamp = "" {
        timestamp := GetFileSafeTimestamp()
    }

    return safeToolName "_" timestamp ".log"
}

EnsureLogDirectoryExists(path) {
    EnsureDirectoryExists(path)
}

Forge_Log_GetSetting(settingName, systemConfig, toolConfig := unset, defaultValue := "") {
    if IsSet(toolConfig) && IsObject(toolConfig) {
        if toolConfig.Has("Logging") && IsObject(toolConfig["Logging"]) {
            toolLogging := toolConfig["Logging"]

            if toolLogging.Has(settingName) && toolLogging[settingName] != "" {
                return toolLogging[settingName]
            }
        }
    }

    if IsObject(systemConfig) {
        if systemConfig.Has("Logging") && IsObject(systemConfig["Logging"]) {
            systemLogging := systemConfig["Logging"]

            if systemLogging.Has(settingName) && systemLogging[settingName] != "" {
                return systemLogging[settingName]
            }
        }
    }

    return defaultValue
}

ToolFailAndExit(message, toolName := 'Forge Tool', err := unset) {
    if !IsBlank(message) {
        if IsSet(err) {
            WriteErrorEntry(message, err)
        }
        else {
            WriteErrorEntry(message)
        }
    }

    logPath := WriteErrorLog()
    ForgeGui_ShowErrorDialog(toolName, message, logPath)
    ExitApp
}