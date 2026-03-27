#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; StripHeaderAttributes.ahk
; Standalone Forge tool script
; Location: Root\Tools\StripHeaderAttributes\StripHeaderAttributes.ahk
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\EditorFunctions.ahk
#Include ..\..\Core\GUIFunctions.ahk

SHA_Main()

; ----------------------------------------------------------
; Main
; ----------------------------------------------------------

SHA_Main() {
    toolName := 'StripHeaderAttributes'
    systemConfig := ''
    toolConfig := Map()
    editorHwnd := 0
    operationMode := ''
    sourceText := ''
    outputText := ''

    try {
        launch := SHA_ParseLaunchContext()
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

        outputText := SHA_RemoveHeaderAttributes(sourceText)

        if (outputText = sourceText) {
            WriteLogEntry('No header attributes were found.')
        }
        else {
            WriteLogEntry('Header attributes removed successfully.')
        }

        if editorHwnd {
            try WinActivate('ahk_id ' editorHwnd)
            Sleep(120)
        }

        if (operationMode = 'Selection') {
            if !ReplaceSelectionWithText(outputText, 1, sourceText) {
                WriteErrorEntry('Failed to replace the selected text in the editor.')
                ToolFailAndExit('The header attributes were removed, but the selected text could not be replaced in the editor.', toolName)
                return
            }
        }
        else {
            if !SelectAllAndReplace(outputText, 1.5) {
                WriteErrorEntry('Failed to replace the full document in the editor.')
                ToolFailAndExit('The header attributes were removed, but the full document could not be replaced in the editor.', toolName)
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
            ToolFailAndExit('Unhandled exception in Strip Header Attributes.', toolName, err)
            return
        }

        MsgBox("Strip Header Attributes failed.`n`n" err.Message, 'Forge Strip Header Attributes', 'Iconx')
        ExitApp
    }
}

; ----------------------------------------------------------
; Launch context
; ----------------------------------------------------------

SHA_ParseLaunchContext() {
    ctx := Map()
    ctx['ToolName'] := 'StripHeaderAttributes'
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

SHA_RemoveHeaderAttributes(html) {
    return RegExReplace(html, '(?is)<h([1-6])\b[^>]*>', '<h$1>')
}
