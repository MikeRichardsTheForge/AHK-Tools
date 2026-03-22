#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; QuoteBuilder.ahk
; Standalone Forge tool script
; Location: Root\Tools\QuoteBuilder\QuoteBuilder.ahk
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\EditorFunctions.ahk
#Include ..\..\Core\GUIFunctions.ahk


global QB_Result := Map(
    'Status', 'CANCEL',
    'OutText', '',
    'Message', 'Cancelled.',
    'LogLines', []
)

global QB_GuiState := Map()

QB_Main()


; ----------------------------------------------------------
; Main
; ----------------------------------------------------------

QB_Main() {
    toolName := 'QuoteBuilder'
    systemConfig := ''
    toolConfig := Map()
    editorHwnd := 0

    try {
        launch := QB_ParseLaunchContext()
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
            QB_FailAndExit('No supported editor is currently active.')
            return
        }

        activeApp := GetActiveApplicationHumanName(systemConfig)
        activeMachine := GetActiveApplicationMachineName(systemConfig)
        editorHwnd := WinExist('A')

        WriteContextEntry('ActiveApplication', activeApp)
        WriteContextEntry('ActiveMachineName', activeMachine)
        WriteContextEntry('EditorHwnd', editorHwnd)

        selectedText := GetSelectedText(1)

        if IsBlank(selectedText) {
            WriteErrorEntry('No selected text was detected.')
            QB_FailAndExit('No selected text was detected. Quote Builder only works on selected text.')
            return
        }

        WriteContextEntry('SelectedTextLength', StrLen(selectedText))

        result := QB_ShowGui(selectedText, systemConfig)

        if !IsObject(result) {
            DiscardLogBuffer()
            return
        }

        if result['Status'] = 'CANCEL' {
            WriteWarningEntry('User cancelled Quote Builder.')
            DiscardLogBuffer()
            return
        }

        for _, line in result['LogLines'] {
            WriteLogEntry(line)
        }

        if result['Status'] != 'OK' {
            WriteErrorEntry(result['Message'])
            QB_FailAndExit(result['Message'])
            return
        }

        if IsBlank(result['OutText']) {
            WriteErrorEntry('Quote Builder produced no output.')
            QB_FailAndExit('Quote Builder produced no output.')
            return
        }

        if editorHwnd {
            try WinActivate('ahk_id ' editorHwnd)
            Sleep(120)
        }

        if !ReplaceSelectionWithText(result['OutText'], 1) {
            WriteErrorEntry('Failed to replace the selected text in the editor.')
            QB_FailAndExit('The quote was built, but the selected text could not be replaced in the editor.')
            return
        }

        WriteLogEntry('Selected text replaced successfully.')
        WriteContextEntry('OutputLength', StrLen(result['OutText']))

        successLogPath := WriteLogToDisk()
        if !IsBlank(successLogPath) {
            WriteContextEntry('LogPath', successLogPath)
        }

        ExitApp
    }
    catch as err {
        if IsObject(systemConfig) {
            try {
                WriteErrorEntry('Unhandled exception in Quote Builder.', err)
                logPath := WriteErrorLog()

                msg := "Quote Builder failed.`n`n" err.Message
                if !IsBlank(logPath) {
                    msg .= "`n`nLog: " logPath
                }

                MsgBox(msg, 'Forge Quote Builder', 'Iconx')
                ExitApp
            }
        }

        MsgBox("Quote Builder failed.`n`n" err.Message, 'Forge Quote Builder', 'Iconx')
        ExitApp
    }
}

QB_FailAndExit(message) {
    logPath := WriteErrorLog()

    msg := message
    if !IsBlank(logPath) {
        msg .= "`n`nLog: " logPath
    }

    MsgBox(msg, 'Forge Quote Builder', 'Iconx')
    ExitApp
}


; ----------------------------------------------------------
; Launch context
; ----------------------------------------------------------

QB_ParseLaunchContext() {
    ctx := Map()
    ctx['ToolName'] := 'QuoteBuilder'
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
; GUI
; ----------------------------------------------------------

QB_ShowGui(initialText, systemConfig) {
    global QB_Result, QB_GuiState

    QB_Result := Map(
        'Status', 'CANCEL',
        'OutText', '',
        'Message', 'Cancelled.',
        'LogLines', []
    )

    parsed := QB_ParseInitialSelection(initialText)
    toolIconPath := QB_GetToolIconPath(systemConfig)

    guiObj := ForgeGui_CreateWindow('Quote Builder', toolIconPath)
    guiObj.OnEvent('Close', QB_OnGuiClose)

    bounds := ForgeGui_GetContentBounds(guiObj)
    left := bounds['Left']
    top := bounds['Top']
    width := bounds['Width']

    QB_GuiState := Map()
    QB_GuiState['Gui'] := guiObj

    guiObj.AddText('x' left ' y' top ' w120 h23 Right BackgroundTrans', 'Quote type')
    rbLong := ForgeGui_AddRadio(guiObj, 'Long Quote', left + 135, top, 140, 23, 'Checked vQB_Long')
    rbShort := ForgeGui_AddRadio(guiObj, 'Short Quote', left + 285, top, 140, 23, 'vQB_Short')

    chkAttrib := ForgeGui_AddCheckbox(guiObj, 'Use attribution', left + 450, top, 300, 23, 'vQB_UseAttrib')
    if parsed.FoundAttrib {
        chkAttrib.Value := 1
    }

    quoteY := top + 38
    guiObj.AddText('x' left ' y' quoteY ' w120 h23 Right BackgroundTrans', 'Quote HTML')
    edtQuote := ForgeGui_AddMultilineEdit(guiObj, left + 135, quoteY, width - 135, 220, parsed.QuoteText, '-Wrap vQB_QuoteText')

    attribY := quoteY + 235
    guiObj.AddText('x' left ' y' attribY ' w120 h23 Right BackgroundTrans', 'Attribution')
    edtAttrib := ForgeGui_AddMultilineEdit(guiObj, left + 135, attribY, width - 135, 90, parsed.AttribText, '-Wrap vQB_AttribText')
    edtAttrib.Enabled := chkAttrib.Value = 1

    ; Keep library footer/status anchored at the correct vertical position.
    ForgeGui_SetNextY(guiObj, attribY + 105)

    QB_GuiState['LongRadio'] := rbLong
    QB_GuiState['ShortRadio'] := rbShort
    QB_GuiState['UseAttribCheckbox'] := chkAttrib
    QB_GuiState['QuoteEdit'] := edtQuote
    QB_GuiState['AttribEdit'] := edtAttrib
    QB_GuiState['PreviousAttribState'] := (chkAttrib.Value = 1)

    chkAttrib.OnEvent('Click', QB_OnToggleAttribution)

    runBtn := ForgeGui_GetControl(guiObj, 'FooterRun')
    logBtn := ForgeGui_GetControl(guiObj, 'FooterOpenLog')

    if IsObject(runBtn) {
        runBtn.Text := 'Apply'
        runBtn.OnEvent('Click', QB_OnApply)
    }

    if IsObject(logBtn) {
        logBtn.OnEvent('Click', (*) => OpenCurrentLog())
    }

    ForgeGui_SetStatus(guiObj, parsed.StatusMessage)
    ForgeGui_Show(guiObj)

    WinWaitClose('ahk_id ' guiObj.Hwnd)
    return QB_Result
}

QB_OnGuiClose(guiObj) {
    global QB_Result

    if !IsObject(QB_Result) {
        return
    }

    if QB_Result['Status'] = 'OK' {
        return
    }

    QB_Result['Status'] := 'CANCEL'
    QB_Result['OutText'] := ''
    QB_Result['Message'] := 'Cancelled.'
    QB_Result['LogLines'] := ['User cancelled the tool.']
}

QB_OnToggleAttribution(ctrl, *) {
    global QB_GuiState

    guiObj := ctrl.Gui
    nowChecked := (ctrl.Value = 1)
    previous := QB_GuiState['PreviousAttribState']

    if (nowChecked = previous) {
        return
    }

    quoteEdit := QB_GuiState['QuoteEdit']
    attribEdit := QB_GuiState['AttribEdit']

    if nowChecked {
        attribEdit.Enabled := true

        moved := QB_ExtractLastPBlock(quoteEdit.Value)

        if !moved.Found {
            ctrl.Value := 0
            attribEdit.Enabled := false
            QB_GuiState['PreviousAttribState'] := false
            ForgeGui_SetStatus(guiObj, 'No final paragraph found to move')
            return
        }

        quoteEdit.Value := moved.Remaining
        attribEdit.Value := moved.Block
        QB_GuiState['PreviousAttribState'] := true
        ForgeGui_SetStatus(guiObj, 'Moved final paragraph into attribution')
        return
    }

    attrib := Trim(attribEdit.Value)
    if !IsBlank(attrib) {
        quoteText := RTrim(quoteEdit.Value)
        if !IsBlank(quoteText) {
            quoteText .= "`r`n" attrib
        } else {
            quoteText := attrib
        }
        quoteEdit.Value := quoteText
    }

    attribEdit.Value := ''
    attribEdit.Enabled := false
    QB_GuiState['PreviousAttribState'] := false
    ForgeGui_SetStatus(guiObj, 'Attribution returned to quote')
}

QB_OnApply(ctrl, *) {
    global QB_Result, QB_GuiState

    guiObj := ctrl.Gui

    rawQuote := Trim(QB_GuiState['QuoteEdit'].Value)
    rawAttrib := Trim(QB_GuiState['AttribEdit'].Value)
    useAttrib := (QB_GuiState['UseAttribCheckbox'].Value = 1)
    isShort := (QB_GuiState['ShortRadio'].Value = 1)

    if IsBlank(rawQuote) {
        MsgBox('Quote HTML is empty. Nothing can be applied.', 'Forge Quote Builder', 'Icon!')
        ForgeGui_SetStatus(guiObj, 'Quote HTML is empty')
        return
    }

    quoteNum := isShort ? '1' : '2'
    outerClass := 'forge-quote' quoteNum
    textClass := 'forge-quote' quoteNum '-text'
    authorClass := 'forge-quote' quoteNum '-author-name'

    quoteBody := QB_PrepareQuoteBody(rawQuote)
    if IsBlank(quoteBody) {
        MsgBox('Quote Builder could not derive quote content.', 'Forge Quote Builder', 'Iconx')
        ForgeGui_SetStatus(guiObj, 'Could not derive quote content')
        return
    }

    outText := "<div class='" outerClass "'>`r`n"
        . "  <div class='" textClass "'>" quoteBody "</div>`r`n"

    attribBody := ''
    if useAttrib && !IsBlank(rawAttrib) {
        attribBody := QB_PrepareAttributionBody(rawAttrib)
        if !IsBlank(attribBody) {
            outText .= "  <div class='" authorClass "'>" attribBody "</div>`r`n"
        }
    }

    outText .= "</div>"

    logLines := []
    logLines.Push('Mode: Interactive GUI')
    logLines.Push('QuoteStyle: ' (quoteNum = '1' ? 'Short' : 'Long'))
    logLines.Push('AttributionEnabled: ' (useAttrib ? 'Yes' : 'No'))
    logLines.Push('QuoteMarkSplit: ' QB_BoolToYesNo(QB_HasQuotedStructure(rawQuote, rawAttrib)))
    logLines.Push('ParagraphStripping: Enabled')
    logLines.Push('QuoteMarksStripped: Enabled')

    QB_Result['Status'] := 'OK'
    QB_Result['OutText'] := outText
    QB_Result['Message'] := 'Quote HTML built successfully.'
    QB_Result['LogLines'] := logLines

    ForgeGui_SetStatus(guiObj, 'Quote built successfully')
    guiObj.Destroy()
}

QB_GetToolIconPath(systemConfig) {
    if !IsObject(systemConfig) || !systemConfig.Has('AssetsDir') {
        return ''
    }

    candidates := [
        CombinePath(CombinePath(systemConfig['AssetsDir'], 'ToolIcons'), 'QuoteBuilder.png'),
        CombinePath(CombinePath(systemConfig['AssetsDir'], 'Icons'), 'QuoteBuilder.png'),
        CombinePath(CombinePath(systemConfig['AssetsDir'], 'Tools'), 'QuoteBuilder.png')
    ]

    for _, path in candidates {
        if FileExist(path) {
            return path
        }
    }

    return ''
}


; ----------------------------------------------------------
; Quote-specific parsing helpers
; ----------------------------------------------------------

QB_ParseInitialSelection(initialText) {
    cleanedForDetection := QB_NormaliseForQuoteDetection(initialText)
    split := QB_SplitQuotedAttribution(cleanedForDetection)

    if split.Found {
        return {
            QuoteText: split.QuoteText,
            AttribText: split.AttribText,
            FoundAttrib: true,
            StatusMessage: 'Split quote and attribution from quotation marks'
        }
    }

    return {
        QuoteText: initialText,
        AttribText: '',
        FoundAttrib: false,
        StatusMessage: 'Ready'
    }
}

QB_NormaliseForQuoteDetection(text) {
    s := text
    s := RegExReplace(s, '(?is)</p\s*>', "`n")
    s := RegExReplace(s, '(?is)<p\b[^>]*>', '')
    s := StrReplace(s, "`r`n", "`n")
    s := StrReplace(s, "`r", "`n")
    s := RegExReplace(s, '[ \t]+', ' ')
    s := RegExReplace(s, '\n{3,}', "`n`n")
    return Trim(s)
}

QB_SplitQuotedAttribution(text) {
    s := Trim(text)
    if (s = '') {
        return { Found: false, QuoteText: '', AttribText: '' }
    }

    ; Double quotes / curly double quotes
    if RegExMatch(s, 's)^\s*[“"](.+?)[”"]\s*(?:[\-–—:]\s*)?(.+)\s*$', &m) {
        quoteText := Trim(m[1])
        attribText := Trim(m[2])
        if (quoteText != '' && attribText != '') {
            return { Found: true, QuoteText: quoteText, AttribText: attribText }
        }
    }

    ; Single quotes / curly single quotes only when they wrap the whole quote.
    if RegExMatch(s, "s)^\s*[‘'](.+?)[’']\s*(?:[\-–—:]\s*)?(.+)\s*$", &m2) {
        quoteText := Trim(m2[1])
        attribText := Trim(m2[2])
        if (quoteText != '' && attribText != '') {
            return { Found: true, QuoteText: quoteText, AttribText: attribText }
        }
    }

    return { Found: false, QuoteText: '', AttribText: '' }
}

QB_HasQuotedStructure(rawQuote, rawAttrib) {
    return (!IsBlank(rawAttrib))
}

QB_ExtractLastPBlock(html) {
    s := html

    if RegExMatch(s, '(?is)^(.*?)(<p\b[^>]*>.*?</p>)\s*$', &m) {
        return {
            Found: true,
            Block: Trim(m[2]),
            Remaining: RTrim(m[1])
        }
    }

    ; Plain-text fallback: split on final blank-line paragraph.
    plain := QB_ExtractLastBlankLineParagraph(s)
    if plain.Found {
        return plain
    }

    return { Found: false, Block: '', Remaining: html }
}

QB_ExtractLastBlankLineParagraph(text) {
    s := StrReplace(text, "`r`n", "`n")
    s := StrReplace(s, "`r", "`n")
    s := Trim(s)

    parts := QB_RegExSplit(s, '\n\s*\n+')
    if (parts.Length < 2) {
        return { Found: false, Block: '', Remaining: text }
    }

    last := Trim(parts[parts.Length])
    if (last = '') {
        return { Found: false, Block: '', Remaining: text }
    }

    rebuilt := ''
    Loop parts.Length - 1 {
        piece := Trim(parts[A_Index])
        if (piece = '') {
            continue
        }
        if (rebuilt != '') {
            rebuilt .= "`r`n`r`n"
        }
        rebuilt .= piece
    }

    return { Found: true, Block: last, Remaining: rebuilt }
}


; ----------------------------------------------------------
; Output preparation
; ----------------------------------------------------------

QB_PrepareQuoteBody(inputText) {
    s := Trim(inputText)
    if (s = '') {
        return ''
    }

    s := QB_NormaliseLineBreaks(s)

    ; Strip paragraph wrappers first.
    s := RegExReplace(s, '(?is)</p\s*>', "`n")
    s := RegExReplace(s, '(?is)<p\b[^>]*>', '')
    s := RegExReplace(s, '(?im)<p\b[^>\n\r]*', '')
    s := RegExReplace(s, '(?im)^\s*</p', '')
    s := RegExReplace(s, '(?im)</p\s*$', '')

    ; Remove quote marks now that structure has been determined.
    s := QB_StripQuoteMarks(s)

    ; Convert line structure to <br>.
    s := StrReplace(s, "`r`n", "`n")
    s := StrReplace(s, "`r", "`n")
    s := RegExReplace(s, '\n', "<br>`r`n")

    ; Tidy repeated or trailing breaks.
    s := QB_TidyQuoteBreaks(s)
    return s
}

QB_PrepareAttributionBody(inputText) {
    s := Trim(inputText)
    if (s = '') {
        return ''
    }

    s := QB_NormaliseLineBreaks(s)

    s := RegExReplace(s, '(?is)</p\s*>', ' ')
    s := RegExReplace(s, '(?is)<p\b[^>]*>', '')
    s := RegExReplace(s, '(?is)<p\b[^>]*', '')
    s := RegExReplace(s, '(?is)</p', '')
    s := QB_StripQuoteMarks(s)
    s := RegExReplace(s, '\s*\n\s*', ' ')
    s := RegExReplace(s, '\s{2,}', ' ')

    ; Tidy leading separators left behind after quote-based splitting.
    s := RegExReplace(s, '^[\s\-–—:;,]+', '')

    return Trim(s)
}

QB_StripQuoteMarks(text) {
    s := text

    ; Remove all double-quote glyphs. Forge CSS will style quotation marks.
    s := StrReplace(s, '"', '')
    s := StrReplace(s, '“', '')
    s := StrReplace(s, '”', '')
    s := StrReplace(s, '„', '')
    s := StrReplace(s, '‟', '')
    s := StrReplace(s, '«', '')
    s := StrReplace(s, '»', '')

    ; Remove single-quote glyphs when they are acting as quotation marks,
    ; but keep apostrophes inside words.
    s := RegExReplace(s, "(?<![A-Za-z0-9])[‘’'`´]")
    s := RegExReplace(s, "[‘’'`´](?![A-Za-z0-9])")

    return s
}


; ----------------------------------------------------------
; General helpers
; ----------------------------------------------------------

QB_NormaliseLineBreaks(s) {
    s := StrReplace(s, "`r`n", "`n")
    s := StrReplace(s, "`r", "`n")
    return s
}

QB_TidyQuoteBreaks(s) {
    s := Trim(s)
    s := RegExReplace(s, '(?i)(?:<br>\s*){3,}', "<br>`r`n<br>`r`n")
    s := RegExReplace(s, '(?is)^(<br>\s*)+', '')
    s := RegExReplace(s, '(?is)(<br>\s*)+$', '')
    return Trim(s)
}

QB_RegExSplit(haystack, pattern) {
    arr := []
    start := 1

    while RegExMatch(haystack, pattern, &m, start) {
        arr.Push(SubStr(haystack, start, m.Pos[0] - start))
        start := m.Pos[0] + m.Len[0]
    }

    arr.Push(SubStr(haystack, start))
    return arr
}

QB_BoolToYesNo(value) {
    return value ? 'Yes' : 'No'
}