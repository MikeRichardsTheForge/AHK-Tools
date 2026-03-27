#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; WrapBibliography.ahk
; Standalone Forge tool script
; Location: Root\Tools\WrapBibliography\WrapBibliography.ahk
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\EditorFunctions.ahk
#Include ..\..\Core\GUIFunctions.ahk

WBG_Main()

; ----------------------------------------------------------
; Main
; ----------------------------------------------------------

WBG_Main() {
    toolName := 'WrapBibliography'
    systemConfig := ''
    toolConfig := Map()
    editorHwnd := 0
    sourceText := ''
    outputText := ''

    try {
        launch := WBG_ParseLaunchContext()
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

        ; This tool requires an explicit selection.
        sourceText := GetExplicitSelectionText(1.5, systemConfig)

        if IsBlank(sourceText) {
            WriteErrorEntry('No explicit selection was detected.')
            ToolFailAndExit('Wrap Bibliography requires selected text to work.', toolName)
            return
        }

        WriteContextEntry('OperationMode', 'Selection')
        WriteContextEntry('InputLength', StrLen(sourceText))

        outputText := WBG_WrapBibliography(sourceText)
        WriteLogEntry('Bibliography wrapper applied successfully.')

        if editorHwnd {
            try WinActivate('ahk_id ' editorHwnd)
            Sleep(120)
        }

        if !ReplaceSelectionWithText(outputText, 1, sourceText) {
            WriteErrorEntry('Failed to replace the selected text in the editor.')
            ToolFailAndExit('The bibliography wrapper was applied, but the selected text could not be replaced in the editor.', toolName)
            return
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
            ToolFailAndExit('Unhandled exception in Wrap Bibliography.', toolName, err)
            return
        }

        MsgBox("Wrap Bibliography failed.`n`n" err.Message, 'Forge Wrap Bibliography', 'Iconx')
        ExitApp
    }
}

; ----------------------------------------------------------
; Launch context
; ----------------------------------------------------------

WBG_ParseLaunchContext() {
    ctx := Map()
    ctx['ToolName'] := 'WrapBibliography'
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

WBG_WrapBibliography(html) {
    return "<div class='forge-bibliography'>`r`n" html "`r`n</div>"
}
