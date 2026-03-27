#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; StyleTables.ahk
; Standalone Forge tool script
; Location: Root\Tools\StyleTables\StyleTables.ahk
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\EditorFunctions.ahk
#Include ..\..\Core\GUIFunctions.ahk

STB_Main()

; ----------------------------------------------------------
; Main
; ----------------------------------------------------------

STB_Main() {
    toolName := 'StyleTables'
    systemConfig := ''
    toolConfig := Map()
    editorHwnd := 0
    sourceText := ''
    outputText := ''

    try {
        launch := STB_ParseLaunchContext()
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
            ToolFailAndExit('Style Tables requires selected text to work.', toolName)
            return
        }

        WriteContextEntry('OperationMode', 'Selection')
        WriteContextEntry('InputLength', StrLen(sourceText))

        if !STB_ContainsTable(sourceText) {
            WriteErrorEntry('No table was found in the selected text.')
            ToolFailAndExit('No table was found in the selected text.', toolName)
            return
        }

        outputText := STB_StyleTables(sourceText)

        if (outputText = sourceText) {
            WriteLogEntry('Table styling was already present or no changes were required.')
        }
        else {
            WriteLogEntry('Table styling applied successfully.')
        }

        if editorHwnd {
            try WinActivate('ahk_id ' editorHwnd)
            Sleep(120)
        }

        if !ReplaceSelectionWithText(outputText, 1, sourceText) {
            WriteErrorEntry('Failed to replace the selected text in the editor.')
            ToolFailAndExit('The table was styled, but the selected text could not be replaced in the editor.', toolName)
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
            ToolFailAndExit('Unhandled exception in Style Tables.', toolName, err)
            return
        }

        MsgBox("Style Tables failed.`n`n" err.Message, 'Forge Style Tables', 'Iconx')
        ExitApp
    }
}

; ----------------------------------------------------------
; Launch context
; ----------------------------------------------------------

STB_ParseLaunchContext() {
    ctx := Map()
    ctx['ToolName'] := 'StyleTables'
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

STB_ContainsTable(html) {
    return RegExMatch(html, '(?is)<table\b[^>]*>')
}

STB_StyleTables(html) {
    html := RegExReplace(html, '(?is)<table\b[^>]*>', "<table class='table forge-table'>")
    html := RegExReplace(html, "(?is)(<table class='table forge-table'>.*?</table>)", "<div class='forge-table-container'>$1</div>")
    return html
}
