#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; HighlightBuilder.ahk
; Standalone Forge tool script
; Purpose: wrap the explicit selection in either an
; editor note or disclaimer div.
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\EditorFunctions.ahk
#Include ..\..\Core\GUIFunctions.ahk

global HB_Result := Map(
    'Status', 'CANCEL',
    'OutText', '',
    'Message', 'Cancelled.',
    'LogLines', []
)

global HB_GuiState := Map()

HB_Main()

HB_Main() {
    toolName := 'HighlightBuilder'
    systemConfig := ''
    toolConfig := Map()
    editorHwnd := 0

    try {
        launch := HB_ParseLaunchContext()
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
            ToolFailAndExit('No supported editor is currently active.', toolName)
            return
        }

        activeApp := GetActiveApplicationHumanName(systemConfig)
        activeMachine := GetActiveApplicationMachineName(systemConfig)
        editorHwnd := WinExist('A')

        WriteContextEntry('ActiveApplication', activeApp)
        WriteContextEntry('ActiveMachineName', activeMachine)
        WriteContextEntry('EditorHwnd', editorHwnd)

        selectedText := GetExplicitSelectionText(1.5, systemConfig)

        if IsBlank(selectedText) {
            WriteErrorEntry('No selected text was detected.')
            ToolFailAndExit('Highlight Builder requires selected text to work.', toolName)
            return
        }

        WriteContextEntry('SelectedTextLength', StrLen(selectedText))

        result := HB_ShowGui(selectedText, systemConfig)

        if !IsObject(result) {
            DiscardLogBuffer()
            return
        }

        if result['Status'] = 'CANCEL' {
            WriteWarningEntry('User cancelled Highlight Builder.')
            DiscardLogBuffer()
            return
        }

        for _, line in result['LogLines'] {
            WriteLogEntry(line)
        }

        if result['Status'] != 'OK' {
            WriteErrorEntry(result['Message'])
            ToolFailAndExit('', toolName)
            return
        }

        if IsBlank(result['OutText']) {
            WriteErrorEntry('Highlight Builder produced no output.')
            ToolFailAndExit('Highlight Builder produced no output.', toolName)
            return
        }

        if editorHwnd {
            try WinActivate('ahk_id ' editorHwnd)
            Sleep(120)
        }

        if !ReplaceSelectionWithText(result['OutText'], 1, selectedText) {
            WriteErrorEntry('Failed to replace the selected text in the editor.')
            ToolFailAndExit('The highlight was built, but the selected text could not be replaced in the editor.', toolName)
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
            ToolFailAndExit('Unhandled exception in Highlight Builder.', toolName, err)
            return
        }

        MsgBox('Highlight Builder failed.`n`n' err.Message, 'Forge Highlight Builder', 'Iconx')
        ExitApp
    }
}

HB_ParseLaunchContext() {
    ctx := Map()
    ctx['ToolName'] := 'HighlightBuilder'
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

HB_ShowGui(initialText, systemConfig) {
    global HB_Result, HB_GuiState

    HB_Result := Map(
        'Status', 'CANCEL',
        'OutText', '',
        'Message', 'Cancelled.',
        'LogLines', []
    )

    toolIconPath := HB_GetToolIconPath(systemConfig)

    guiObj := ForgeGui_CreateWindow('Highlight Builder', toolIconPath)
    guiObj.OnEvent('Close', HB_OnGuiClose)

    bounds := ForgeGui_GetContentBounds(guiObj)
    left := bounds['Left']
    top := bounds['Top']

    HB_GuiState := Map()
    HB_GuiState['Gui'] := guiObj
    HB_GuiState['SelectedText'] := initialText

    guiObj.AddText('x' left ' y' top ' w120 h23 Right BackgroundTrans', 'Highlight type')

    ddlItems := ['Editor note', 'Disclaimer']
    ddlType := ForgeGui_AddDropDown(guiObj, ddlItems, left + 135, top, 260, 'Choose1 vHB_HighlightType')
    ddlType.OnEvent('Change', HB_OnTypeChanged)

    previewY := top + 40
    guiObj.AddText('x' left ' y' previewY ' w120 h23 Right BackgroundTrans', 'HTML')
    initialOutText := HB_BuildWrappedHtml('Editor note', initialText)
    edtHtml := ForgeGui_AddMultilineEdit(guiObj, left + 135, previewY, 430, 180, initialOutText, 'vHB_OutputHtml WantTab')

    ForgeGui_SetNextY(guiObj, previewY + 195)

    HB_GuiState['TypeDropdown'] := ddlType
    HB_GuiState['OutputEdit'] := edtHtml

    runBtn := ForgeGui_GetControl(guiObj, 'FooterRun')
    logBtn := ForgeGui_GetControl(guiObj, 'FooterOpenLog')

    if IsObject(runBtn) {
        runBtn.Text := 'Apply'
        runBtn.OnEvent('Click', HB_OnApply)
    }

    if IsObject(logBtn) {
        logBtn.OnEvent('Click', (*) => OpenCurrentLog())
    }

    ForgeGui_SetStatus(guiObj, 'Ready')
    ForgeGui_Show(guiObj)

    WinWaitClose('ahk_id ' guiObj.Hwnd)
    return HB_Result
}

HB_OnGuiClose(guiObj) {
    global HB_Result

    if !IsObject(HB_Result) {
        return
    }

    if HB_Result['Status'] = 'OK' {
        return
    }

    HB_Result['Status'] := 'CANCEL'
    HB_Result['OutText'] := ''
    HB_Result['Message'] := 'Cancelled.'
    HB_Result['LogLines'] := ['User cancelled the tool.']
}

HB_OnApply(ctrl, *) {
    global HB_Result, HB_GuiState

    guiObj := ctrl.Gui
    ddlType := HB_GuiState['TypeDropdown']
    edtHtml := HB_GuiState['OutputEdit']
    selectedType := ddlType.Text
    selectedText := HB_GuiState['SelectedText']
    cssClass := HB_GetCssClassForType(selectedType)

    if IsBlank(cssClass) {
        MsgBox('Please select a highlight type.', 'Forge Highlight Builder', 'Icon!')
        ForgeGui_SetStatus(guiObj, 'No highlight type selected')
        return
    }

    if IsBlank(selectedText) {
        MsgBox('No selected text is available to wrap.', 'Forge Highlight Builder', 'Iconx')
        ForgeGui_SetStatus(guiObj, 'No selected text available')
        return
    }

    outText := Trim(edtHtml.Value, '`r`n`t ')

    if IsBlank(outText) {
        MsgBox('The HTML box is empty.', 'Forge Highlight Builder', 'Icon!')
        ForgeGui_SetStatus(guiObj, 'No HTML to insert')
        return
    }

    logLines := []
    logLines.Push('Mode: Interactive GUI')
    logLines.Push('HighlightType: ' selectedType)
    logLines.Push('CssClass: ' cssClass)
    logLines.Push('OutputEditedInGui: ' ((outText = HB_BuildWrappedHtml(selectedType, selectedText)) ? 'No' : 'Yes'))

    HB_Result['Status'] := 'OK'
    HB_Result['OutText'] := outText
    HB_Result['Message'] := 'Highlight HTML built successfully.'
    HB_Result['LogLines'] := logLines

    ForgeGui_SetStatus(guiObj, 'Highlight built successfully')
    guiObj.Destroy()
}

HB_OnTypeChanged(ctrl, *) {
    global HB_GuiState

    if !IsObject(HB_GuiState) || !HB_GuiState.Has('OutputEdit') || !HB_GuiState.Has('SelectedText') {
        return
    }

    selectedType := ctrl.Text
    selectedText := HB_GuiState['SelectedText']
    HB_GuiState['OutputEdit'].Value := HB_BuildWrappedHtml(selectedType, selectedText)
    ForgeGui_SetStatus(ctrl.Gui, 'HTML updated for ' selectedType)
}

HB_BuildWrappedHtml(selectedType, selectedText) {
    cssClass := HB_GetCssClassForType(selectedType)
    if IsBlank(cssClass) || IsBlank(selectedText) {
        return ''
    }

    return "<div class='" cssClass "'>" selectedText "</div>"
}

HB_GetCssClassForType(selectedType) {
    switch selectedType {
        case 'Editor note':
            return 'forge-editor-note'
        case 'Disclaimer':
            return 'forge-disclaimer'
        default:
            return ''
    }
}

HB_GetToolIconPath(systemConfig) {
    if !IsObject(systemConfig) || !systemConfig.Has('AssetsDir') {
        return ''
    }

    candidates := [
        CombinePath(CombinePath(systemConfig['AssetsDir'], 'ToolIcons'), 'HighlightBuilder.png'),
        CombinePath(CombinePath(systemConfig['AssetsDir'], 'Icons'), 'HighlightBuilder.png'),
        CombinePath(CombinePath(systemConfig['AssetsDir'], 'Tools'), 'HighlightBuilder.png')
    ]

    for _, path in candidates {
        if FileExist(path) {
            return path
        }
    }

    return ''
}
