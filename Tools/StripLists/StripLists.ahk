#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; StripLists.ahk
; Standalone Forge tool script
; Location: Root\Tools\StripLists\StripLists.ahk
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\EditorFunctions.ahk


SL_Main()


SL_Main() {
    toolName := 'StripLists'
    systemConfig := ''
    toolConfig := Map()
    editorHwnd := 0

    try {
        launch := SL_ParseLaunchContext()
        toolName := launch['ToolName']

        systemConfig := LoadSystemConfig()

        if !IsBlank(launch['ToolIniPath']) && FileExist(launch['ToolIniPath']) {
            toolConfig := LoadToolConfig(launch['ToolIniPath'])
        } else {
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
            SL_FailAndExit('No supported editor is currently active.')
            return
        }

        activeApp := GetActiveApplicationHumanName(systemConfig)
        activeMachine := GetActiveApplicationMachineName(systemConfig)
        editorHwnd := WinExist('A')

        WriteContextEntry('ActiveApplication', activeApp)
        WriteContextEntry('ActiveMachineName', activeMachine)
        WriteContextEntry('EditorHwnd', editorHwnd)

        ; Match QuoteBuilder pattern exactly
        selectedText := GetSelectedText(1)

        if IsBlank(selectedText) {
            WriteErrorEntry('No selected text was detected.')
            SL_FailAndExit('No selected text was detected. Strip Lists only works on selected text.')
            return
        }

        WriteContextEntry('SelectedTextLength', StrLen(selectedText))

        processedText := SL_StripParagraphTagsInsideListItems(selectedText)

        if (processedText = selectedText) {
            WriteLogEntry('No paragraph tags were found inside list items.')
        } else {
            WriteLogEntry('Paragraph tags inside list items were removed.')
        }

        if editorHwnd {
            try WinActivate('ahk_id ' editorHwnd)
            Sleep(120)
        }

        if !ReplaceSelectionWithText(processedText, 1) {
            WriteErrorEntry('Failed to replace the selected text in the editor.')
            SL_FailAndExit('The list markup was processed, but the selected text could not be replaced in the editor.')
            return
        }

        WriteLogEntry('Selected text replaced successfully.')
        WriteContextEntry('OutputLength', StrLen(processedText))

        successLogPath := WriteLogToDisk()
        if !IsBlank(successLogPath) {
            WriteContextEntry('LogPath', successLogPath)
        }

        ExitApp
    }
    catch as err {
        if IsObject(systemConfig) {
            try {
                WriteErrorEntry('Unhandled exception in Strip Lists.', err)
                logPath := WriteErrorLog()

                msg := "Strip Lists failed.`n`n" err.Message
                if !IsBlank(logPath) {
                    msg .= "`n`nLog: " logPath
                }

                MsgBox(msg, 'Forge Strip Lists', 'Iconx')
                ExitApp
            }
        }

        MsgBox("Strip Lists failed.`n`n" err.Message, 'Forge Strip Lists', 'Iconx')
        ExitApp
    }
}

SL_FailAndExit(message) {
    logPath := WriteErrorLog()

    msg := message
    if !IsBlank(logPath) {
        msg .= "`n`nLog: " logPath
    }

    MsgBox(msg, 'Forge Strip Lists', 'Iconx')
    ExitApp
}

SL_ParseLaunchContext() {
    ctx := Map()
    ctx['ToolName'] := 'StripLists'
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

SL_StripParagraphTagsInsideListItems(html) {
    output := ''
    pos := 1
    length := StrLen(html)
    liDepth := 0

    while (pos <= length) {
        ch := SubStr(html, pos, 1)

        if (ch != '<') {
            output .= ch
            pos += 1
            continue
        }

        tagText := SL_ReadTag(html, pos, &tagEndPos)

        if (tagText = '') {
            output .= ch
            pos += 1
            continue
        }

        tagInfo := SL_ParseTag(tagText)

        if tagInfo['IsCommentOrDirective'] {
            output .= tagText
        }
        else if (tagInfo['Name'] = 'li') {
            if tagInfo['IsClosing'] {
                if (liDepth > 0) {
                    liDepth -= 1
                }
                output .= tagText
            } else {
                output .= tagText
                if !tagInfo['IsSelfClosing'] {
                    liDepth += 1
                }
            }
        }
        else if (tagInfo['Name'] = 'p') && (liDepth > 0) {
            ; Skip <p ...> and </p> when inside <li>...</li>
        }
        else {
            output .= tagText
        }

        pos := tagEndPos + 1
    }

    return output
}

SL_ReadTag(text, startPos, &endPos) {
    length := StrLen(text)

    if (SubStr(text, startPos, 1) != '<') {
        endPos := startPos
        return ''
    }

    inQuote := ''
    i := startPos

    while (i <= length) {
        ch := SubStr(text, i, 1)

        if (inQuote = '') {
            if (ch = '"') || (ch = "'") {
                inQuote := ch
            }
            else if (ch = '>') {
                endPos := i
                return SubStr(text, startPos, i - startPos + 1)
            }
        } else {
            if (ch = inQuote) {
                inQuote := ''
            }
        }

        i += 1
    }

    endPos := startPos
    return ''
}

SL_ParseTag(tagText) {
    info := Map()
    info['Name'] := ''
    info['IsClosing'] := false
    info['IsSelfClosing'] := false
    info['IsCommentOrDirective'] := false

    inner := Trim(SubStr(tagText, 2, StrLen(tagText) - 2))

    if IsBlank(inner) {
        return info
    }

    if (SubStr(inner, 1, 1) = '!') || (SubStr(inner, 1, 1) = '?') {
        info['IsCommentOrDirective'] := true
        return info
    }

    if (SubStr(inner, 1, 1) = '/') {
        info['IsClosing'] := true
        inner := LTrim(SubStr(inner, 2))
    }

    trimmedInner := RTrim(inner)
    if (SubStr(trimmedInner, -1) = '/') {
        info['IsSelfClosing'] := true
        inner := RTrim(SubStr(trimmedInner, 1, StrLen(trimmedInner) - 1))
    }

    if RegExMatch(inner, 'i)^([a-z0-9:_-]+)', &m) {
        info['Name'] := StrLower(m[1])
    }

    return info
}