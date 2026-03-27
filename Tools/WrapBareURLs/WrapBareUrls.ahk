#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; WrapBareUrls.ahk
; Standalone Forge tool script
; Location: Root\Tools\WrapBareUrls\WrapBareUrls.ahk
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\EditorFunctions.ahk
#Include ..\..\Core\GUIFunctions.ahk

WBU_Main()

; ----------------------------------------------------------
; Main
; ----------------------------------------------------------

WBU_Main() {
    toolName := 'WrapBareUrls'
    systemConfig := ''
    toolConfig := Map()
    editorHwnd := 0
    operationMode := ''
    sourceText := ''
    outputText := ''

    try {
        launch := WBU_ParseLaunchContext()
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

        outputText := WBU_WrapBareUrlsInHtml(sourceText)

        if (outputText = sourceText) {
            WriteLogEntry('No bare URLs were found outside anchor tags.')
        }
        else {
            WriteLogEntry('Bare URLs wrapped successfully.')
        }

        if editorHwnd {
            try WinActivate('ahk_id ' editorHwnd)
            Sleep(120)
        }

        if (operationMode = 'Selection') {
            if !ReplaceSelectionWithText(outputText, 1, sourceText) {
                WriteErrorEntry('Failed to replace the selected text in the editor.')
                ToolFailAndExit('The URLs were wrapped, but the selected text could not be replaced in the editor.', toolName)
                return
            }
        }
        else {
            if !SelectAllAndReplace(outputText, 1.5) {
                WriteErrorEntry('Failed to replace the full document in the editor.')
                ToolFailAndExit('The URLs were wrapped, but the full document could not be replaced in the editor.', toolName)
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
            ToolFailAndExit('Unhandled exception in Wrap Bare URLs.', toolName, err)
            return
        }

        MsgBox("Wrap Bare URLs failed.`n`n" err.Message, 'Forge Wrap Bare URLs', 'Iconx')
        ExitApp
    }
}

; ----------------------------------------------------------
; Launch context
; ----------------------------------------------------------

WBU_ParseLaunchContext() {
    ctx := Map()
    ctx['ToolName'] := 'WrapBareUrls'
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

WBU_WrapBareUrlsInHtml(html) {
    out := ''
    pos := 1
    tagPos := 1
    inAnchor := false
    inScript := false
    inStyle := false

    while RegExMatch(html, '(?is)<[^>]+>', &tagMatch, tagPos) {
        tagStart := tagMatch.Pos[0]
        tagLen := tagMatch.Len[0]
        tagText := tagMatch[0]

        if (tagStart > pos) {
            textPart := SubStr(html, pos, tagStart - pos)
            if !inAnchor && !inScript && !inStyle {
                textPart := WBU_WrapBareUrlsInText(textPart)
            }
            out .= textPart
        }

        out .= tagText

        if RegExMatch(tagText, '(?is)^<a\b[^>]*>$') {
            inAnchor := true
        }
        else if RegExMatch(tagText, '(?is)^</a\s*>$') {
            inAnchor := false
        }
        else if RegExMatch(tagText, '(?is)^<script\b[^>]*>$') {
            inScript := true
        }
        else if RegExMatch(tagText, '(?is)^</script\s*>$') {
            inScript := false
        }
        else if RegExMatch(tagText, '(?is)^<style\b[^>]*>$') {
            inStyle := true
        }
        else if RegExMatch(tagText, '(?is)^</style\s*>$') {
            inStyle := false
        }

        pos := tagStart + tagLen
        tagPos := pos
    }

    if (pos <= StrLen(html)) {
        tail := SubStr(html, pos)
        if !inAnchor && !inScript && !inStyle {
            tail := WBU_WrapBareUrlsInText(tail)
        }
        out .= tail
    }

    return out
}

WBU_WrapBareUrlsInText(text) {
    out := ''
    scanPos := 1
    matchPos := 1
pattern := "(?i)\b((?:https?://|www\.)[^\s<>`"']+)"

    while RegExMatch(text, pattern, &urlMatch, matchPos) {
        rawUrl := urlMatch[1]
        fullPos := urlMatch.Pos[1]
        fullLen := urlMatch.Len[1]

        out .= SubStr(text, scanPos, fullPos - scanPos)

        trailing := ''
        linkText := rawUrl

        while RegExMatch(linkText, '[\.,;:!\?\)\]\}]+$') {
            trailing := SubStr(linkText, StrLen(linkText), 1) . trailing
            linkText := SubStr(linkText, 1, -1)
        }

        ; Avoid wrapping malformed matches that collapse to nothing.
        if IsBlank(linkText) {
            out .= rawUrl
        }
        else {
            href := RegExMatch(linkText, '(?i)^www\.') ? 'https://' linkText : linkText
            out .= "<a href='" href "'>" linkText "</a>" trailing
        }

        scanPos := fullPos + fullLen
        matchPos := scanPos
    }

    out .= SubStr(text, scanPos)
    return out
}
