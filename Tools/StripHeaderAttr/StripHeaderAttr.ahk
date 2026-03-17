#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; StripHAttr.ahk
; Standalone Forge tool script
; Location: Root\Tools\StripHAttr\StripHAttr.ahk
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\EditorFunctions.ahk

StripHAttr_Main()

StripHAttr_Main() {
    toolName := 'StripHAttr'
    systemConfig := ''
    toolConfig := Map()
    timeoutSeconds := 1.5
    editorHwnd := 0

    try {
        launch := StripHAttr_ParseLaunchContext()
        toolName := launch['ToolName']

        systemConfig := LoadSystemConfig()

        if !IsBlank(launch['ToolIniPath']) && FileExist(launch['ToolIniPath']) {
            toolConfig := LoadToolConfig(launch['ToolIniPath'])
        }
        else {
            defaultToolIni := GetToolIniPath(toolName, systemConfig)
            if FileExist(defaultToolIni) {
                toolConfig := LoadToolConfig(defaultToolIni)
            }
        }

        InitializeLogBuffer(toolName, systemConfig, toolConfig)
        WriteContextEntry('ToolName', toolName)
        WriteContextEntry('ScriptPath', A_ScriptFullPath)

        if !RequireSupportedApplication(systemConfig) {
            WriteErrorEntry('No supported editor is active.')
            StripHAttr_FailAndExit('No supported editor is currently active.')
            return
        }

        activeApp := GetActiveApplicationHumanName(systemConfig)
        activeMachine := GetActiveApplicationMachineName(systemConfig)
        editorHwnd := WinExist('A')

        WriteContextEntry('ActiveApplication', activeApp)
        WriteContextEntry('ActiveMachineName', activeMachine)
        WriteContextEntry('EditorHwnd', editorHwnd)

        selectedText := GetExplicitSelectionText(timeoutSeconds, systemConfig)
        processMode := 'Selection'

        if IsBlank(selectedText) {
            processMode := 'FullDocument'
            sourceText := GetAllText(timeoutSeconds)
        }
        else {
            sourceText := selectedText
        }

        if IsBlank(sourceText) {
            WriteErrorEntry('No source text could be read from the editor.')
            StripHAttr_FailAndExit('No source text could be read from the editor.')
            return
        }

        WriteContextEntry('ProcessMode', processMode)
        WriteContextEntry('InputLength', StrLen(sourceText))

        replacementCount := 0
        outputText := RegExReplace(sourceText, '(?is)<h([1-6])\b(?!\s*>)[^>]*>', '<h$1>', &replacementCount)

        WriteContextEntry('ReplacementCount', replacementCount)
        WriteContextEntry('OutputLength', StrLen(outputText))

        if editorHwnd {
            try WinActivate('ahk_id ' editorHwnd)
            Sleep(120)
        }

        if (processMode = 'FullDocument') {
            if !SelectAllAndReplace(outputText, timeoutSeconds) {
                WriteErrorEntry('Failed to replace the full document in the editor.')
                StripHAttr_FailAndExit('The document was processed, but the full document could not be replaced in the editor.')
                return
            }
        }
        else {
            if !ReplaceSelectionWithText(outputText, timeoutSeconds) {
                WriteErrorEntry('Failed to replace the selected text in the editor.')
                StripHAttr_FailAndExit('The selection was processed, but the selected text could not be replaced in the editor.')
                return
            }
        }

        WriteLogEntry('Editor content replaced successfully.')

        successLogPath := WriteLogToDisk()
        if !IsBlank(successLogPath) {
            WriteContextEntry('LogPath', successLogPath)
        }

        ExitApp
    }
    catch as err {
        if IsObject(systemConfig) {
            try {
                WriteErrorEntry('Unhandled exception in StripHAttr.', err)
                logPath := WriteErrorLog()

                msg := 'StripHAttr failed.`n`n' err.Message
                if !IsBlank(logPath) {
                    msg .= '`n`nLog: ' logPath
                }

                MsgBox(msg, 'Forge StripHAttr', 'Iconx')
                ExitApp
            }
        }

        MsgBox('StripHAttr failed.`n`n' err.Message, 'Forge StripHAttr', 'Iconx')
        ExitApp
    }
}

StripHAttr_FailAndExit(message) {
    logPath := WriteErrorLog()

    msg := message
    if !IsBlank(logPath) {
        msg .= '`n`nLog: ' logPath
    }

    MsgBox(msg, 'Forge StripHAttr', 'Iconx')
    ExitApp
}

StripHAttr_ParseLaunchContext() {
    ctx := Map()
    ctx['ToolName'] := 'StripHAttr'
    ctx['SystemIniPath'] := ''
    ctx['ToolIniPath'] := ''

    idx := 1
    while idx <= A_Args.Length {
        arg := A_Args[idx]

        if (arg = '--tool-name') && (idx < A_Args.Length) {
            ctx['ToolName'] := A_Args[idx + 1]
            idx += 2
            continue
        }

        if (arg = '--system-ini') && (idx < A_Args.Length) {
            ctx['SystemIniPath'] := A_Args[idx + 1]
            idx += 2
            continue
        }

        if (arg = '--tool-ini') && (idx < A_Args.Length) {
            ctx['ToolIniPath'] := A_Args[idx + 1]
            idx += 2
            continue
        }

        idx += 1
    }

    return ctx
}
