#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; RemoveBlockQuotes.ahk
; Standalone Forge tool script
; Location: Root\Tools\RemoveBlockQuotes\RemoveBlockQuotes.ahk
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\EditorFunctions.ahk
#Include ..\..\Core\GUIFunctions.ahk

RBQ_Main()

; ----------------------------------------------------------
; Main
; ----------------------------------------------------------

RBQ_Main() {
    toolName := 'RemoveBlockQuotes'
    systemConfig := ''
    toolConfig := Map()
    editorHwnd := 0
    operationMode := ''
    sourceText := ''
    outputText := ''

    try {
        launch := RBQ_ParseLaunchContext()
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
            ToolFailAndExit('No supported editor is currently active.', toolName)
            return
        }

        activeApp := GetActiveApplicationHumanName(systemConfig)
        activeMachine := GetActiveApplicationMachineName(systemConfig)
        editorHwnd := WinExist('A')

        WriteContextEntry('ActiveApplication', activeApp)
        WriteContextEntry('ActiveMachineName', activeMachine)
        WriteContextEntry('EditorHwnd', editorHwnd)

        ; Selection preferred, but use explicit-selection detection so VS Code
        ; does not treat "copy current line" as a real selection.
        sourceText := GetExplicitSelectionText(1.5, systemConfig)

        if !IsBlank(sourceText) {
            operationMode := 'Selection'
            WriteLogEntry('Explicit selection detected. Processing selected text only.')
        }
        else {
            operationMode := 'WholeDocument'
            WriteLogEntry('No explicit selection detected. Processing whole document.')

            sourceText := GetAllText(1.5)

            if IsBlank(sourceText) {
                WriteErrorEntry('Could not retrieve text from the active editor.')
                ToolFailAndExit('No selected text was detected, and the full document could not be retrieved.', toolName)
                return
            }
        }

        WriteContextEntry('OperationMode', operationMode)
        WriteContextEntry('InputLength', StrLen(sourceText))

        outputText := RBQ_RemoveBlockQuoteTags(sourceText)

        if (outputText = sourceText) {
            WriteLogEntry('No blockquote tags were found.')
        }
        else {
            WriteLogEntry('Blockquote tags removed successfully.')
        }

        if editorHwnd {
            try WinActivate('ahk_id ' editorHwnd)
            Sleep(120)
        }

        if (operationMode = 'Selection') {
            if !ReplaceSelectionWithText(outputText, 1, sourceText) {
                WriteErrorEntry('Failed to replace the selected text in the editor.')
                ToolFailAndExit('The blockquote tags were removed, but the selected text could not be replaced in the editor.', toolName)
                return
            }
        }
        else {
            if !SelectAllAndReplace(outputText, 1.5) {
                WriteErrorEntry('Failed to replace the full document in the editor.')
                ToolFailAndExit('The blockquote tags were removed, but the full document could not be replaced in the editor.', toolName)
                return
            }
        }

        WriteLogEntry('Text replaced successfully.')
        WriteContextEntry('OutputLength', StrLen(outputText))

        successLogPath := WriteLogToDisk()
        if !IsBlank(successLogPath) {
            WriteContextEntry('LogPath', successLogPath)
        }

        ExitApp
    }
    catch as err {
        if IsObject(systemConfig) {
            ToolFailAndExit('Unhandled exception in Remove Block Quotes.', toolName, err)
            return
        }

        MsgBox("Remove Block Quotes failed.`n`n" err.Message, 'Forge Remove Block Quotes', 'Iconx')
        ExitApp
    }
}

; ----------------------------------------------------------
; Launch context
; ----------------------------------------------------------

RBQ_ParseLaunchContext() {
    ctx := Map()
    ctx['ToolName'] := 'RemoveBlockQuotes'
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

; ----------------------------------------------------------
; Core transformation
; ----------------------------------------------------------

RBQ_RemoveBlockQuoteTags(html) {
    html := RegExReplace(html, '(?is)<blockquote\b[^>]*>', '')
    html := RegExReplace(html, '(?is)</blockquote\s*>', '')
    return html
}