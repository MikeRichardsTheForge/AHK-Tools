#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; DocxToHtml.ahk
; Forge DOCX to HTML conversion tool
; ==========================================================
;
; Location:
;   Root\Tools\DocxToHtml\DocxToHtml.ahk
;
; Requires:
;   Root\Core\ForgeUtilities.ahk
;   Root\Core\ConfigFunctions.ahk
;   Root\Core\LoggingFunctions.ahk
;   Root\Core\GuiFunctions.ahk
;   Root\Core\PandocFunctions.ahk
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\GuiFunctions.ahk
#Include ..\..\Core\PandocFunctions.ahk

global g_DocxToHtml := Map()

DocxToHtml_Main()

DocxToHtml_Main() {
    global g_DocxToHtml

    try {
        launch := DocxToHtml_ParseLaunchArgs(A_Args)
        systemConfig := !IsBlank(launch['SystemIniPath']) ? LoadSystemConfig() : LoadSystemConfig()
        toolIniPath := !IsBlank(launch['ToolIniPath']) ? launch['ToolIniPath'] : GetToolIniPath('DocxToHtml', systemConfig)
        toolConfig := LoadToolConfig(toolIniPath)

        InitializeLogBuffer('DocxToHtml', systemConfig, toolConfig)
        WriteLogDivider('TOOL START')
        WriteContextEntry('ScriptPath', A_ScriptFullPath)
        WriteContextEntry('ToolIniPath', toolIniPath)

        g_DocxToHtml['SystemConfig'] := systemConfig
        g_DocxToHtml['ToolConfig'] := toolConfig
        g_DocxToHtml['ToolIniPath'] := toolIniPath
        g_DocxToHtml['OutputFile'] := ''
        g_DocxToHtml['OutputFolder'] := ''
        g_DocxToHtml['MediaFolder'] := ''

        DocxToHtml_ShowGui()
    }
    catch as err {
        DocxToHtml_HandleFatalError(err)
    }
}

DocxToHtml_ShowGui() {
    global g_DocxToHtml

    guiObj := ForgeGui_CreateWindow('DOCX to HTML Converter')
    g_DocxToHtml['Gui'] := guiObj

    rows := ForgeGui_AddStandardSourceTargetBlock(guiObj)
    sourceEdit := rows['SourceEdit']
    targetFolderEdit := rows['TargetFolderEdit']
    targetFileEdit := rows['TargetFileEdit']

    state := guiObj.__ForgeState
    left := state['ContentLeft']
    y := ForgeGui_GetNextY(guiObj)
    labelW := 120
    gap := state['Grid']
    editX := left + labelW + gap

    standaloneChk := ForgeGui_AddCheckbox(guiObj, 'Standalone HTML', editX, y, 220, 23, 'BackgroundTrans Checked0')
    state['Controls']['StandaloneHtmlCheckbox'] := standaloneChk
    ForgeGui_AdvanceY(guiObj, 28)

    y := ForgeGui_GetNextY(guiObj)
    extractMediaChk := ForgeGui_AddCheckbox(guiObj, 'Extract media', editX, y, 220, 23, 'BackgroundTrans Checked')
    state['Controls']['ExtractMediaCheckbox'] := extractMediaChk
    ForgeGui_AdvanceY(guiObj, 28)

    y := ForgeGui_GetNextY(guiObj)
    utf8Chk := ForgeGui_AddCheckbox(guiObj, 'Force UTF-8 charset', editX, y, 220, 23, 'BackgroundTrans Checked')
    state['Controls']['ForceUtf8Checkbox'] := utf8Chk
    ForgeGui_AdvanceY(guiObj, 38)

    openFolderBtn := ForgeGui_AddOptionalFooterButton(guiObj, 'FooterOpenFolder', 'Open Target Folder', (*) => DocxToHtml_OpenTargetFolder(), 140)
    openFileBtn := ForgeGui_AddOptionalFooterButton(guiObj, 'FooterOpenTargetFile', 'Open Target File', (*) => DocxToHtml_OpenTargetFile(), 140)
    openFolderBtn.Enabled := false
    openFileBtn.Enabled := false

    runBtn := ForgeGui_GetControl(guiObj, 'FooterRun')
    if IsObject(runBtn) {
        runBtn.Text := 'Convert'
        runBtn.OnEvent('Click', (*) => DocxToHtml_RunConversion())
    }

    openLogBtn := ForgeGui_GetControl(guiObj, 'FooterOpenLog')
    if IsObject(openLogBtn) {
        openLogBtn.OnEvent('Click', (*) => OpenCurrentLog())
    }

    ; Do not add custom browse handlers here. The shared GUI library already
    ; wires the browse buttons, and adding tool-level handlers causes the
    ; duplicate file picker behaviour.
    sourceEdit.OnEvent('Change', (*) => DocxToHtml_HandleSourcePathChange())
    targetFolderEdit.OnEvent('Change', (*) => DocxToHtml_RefreshDerivedPaths())
    targetFileEdit.OnEvent('Change', (*) => DocxToHtml_RefreshDerivedPaths())

    guiObj.OnEvent('Close', (*) => ExitApp())
    ForgeGui_SetStatus(guiObj, 'Ready')
    ForgeGui_Show(guiObj)
}

DocxToHtml_ParseLaunchArgs(args) {
    parsed := Map()
    parsed['ToolName'] := ''
    parsed['SystemIniPath'] := ''
    parsed['ToolIniPath'] := ''

    idx := 1
    while idx <= args.Length {
        arg := args[idx]
        if arg = '--tool-name' && idx < args.Length {
            parsed['ToolName'] := args[idx + 1]
            idx += 2
            continue
        }
        if arg = '--system-ini' && idx < args.Length {
            parsed['SystemIniPath'] := args[idx + 1]
            idx += 2
            continue
        }
        if arg = '--tool-ini' && idx < args.Length {
            parsed['ToolIniPath'] := args[idx + 1]
            idx += 2
            continue
        }
        idx += 1
    }

    return parsed
}

DocxToHtml_HandleSourcePathChange() {
    global g_DocxToHtml

    guiObj := g_DocxToHtml['Gui']
    sourceEdit := ForgeGui_GetControl(guiObj, 'SourceEdit')
    targetFolderEdit := ForgeGui_GetControl(guiObj, 'TargetFolderEdit')
    targetFileEdit := ForgeGui_GetControl(guiObj, 'TargetFileEdit')

    sourceFile := Trim(sourceEdit.Value)
    if IsBlank(sourceFile) {
        DocxToHtml_RefreshDerivedPaths()
        return
    }

    SplitPath(sourceFile, &fileName, &sourceDir, &ext, &nameNoExt)
    if IsObject(targetFolderEdit) {
        targetFolderEdit.Value := sourceDir
    }
    if IsObject(targetFileEdit) {
        targetFileEdit.Value := nameNoExt '.html'
    }

    guiObj.__ForgeState['TargetFolderPath'] := sourceDir
    DocxToHtml_RefreshDerivedPaths()
    ForgeGui_SetStatus(guiObj, 'Source document selected')
}

DocxToHtml_RefreshDerivedPaths() {
    global g_DocxToHtml

    guiObj := g_DocxToHtml['Gui']
    targetFolderEdit := ForgeGui_GetControl(guiObj, 'TargetFolderEdit')
    targetFileEdit := ForgeGui_GetControl(guiObj, 'TargetFileEdit')
    openFileBtn := ForgeGui_GetControl(guiObj, 'FooterOpenTargetFile')

    targetFolder := IsObject(targetFolderEdit) ? Trim(targetFolderEdit.Value) : ''
    targetName := IsObject(targetFileEdit) ? Trim(targetFileEdit.Value) : ''

    outputFile := ''
    mediaFolder := ''

    if !IsBlank(targetFolder) && !IsBlank(targetName) {
        outputFile := CombinePath(targetFolder, targetName)
        mediaFolder := CombinePath(targetFolder, 'Media')
    }

    g_DocxToHtml['OutputFile'] := outputFile
    g_DocxToHtml['OutputFolder'] := targetFolder
    g_DocxToHtml['MediaFolder'] := mediaFolder

    ForgeGui_EnableOptionalFolderButton(guiObj, targetFolder)

    if IsObject(openFileBtn) {
        openFileBtn.Enabled := (!IsBlank(outputFile) && FileExist(outputFile))
    }
}

DocxToHtml_RunConversion() {
    global g_DocxToHtml

    guiObj := g_DocxToHtml['Gui']
    systemConfig := g_DocxToHtml['SystemConfig']
    sourceEdit := ForgeGui_GetControl(guiObj, 'SourceEdit')
    targetFolderEdit := ForgeGui_GetControl(guiObj, 'TargetFolderEdit')
    targetFileEdit := ForgeGui_GetControl(guiObj, 'TargetFileEdit')
    standaloneChk := ForgeGui_GetControl(guiObj, 'StandaloneHtmlCheckbox')
    extractMediaChk := ForgeGui_GetControl(guiObj, 'ExtractMediaCheckbox')
    utf8Chk := ForgeGui_GetControl(guiObj, 'ForceUtf8Checkbox')
    openFileBtn := ForgeGui_GetControl(guiObj, 'FooterOpenTargetFile')

    sourceFile := Trim(sourceEdit.Value)
    targetFolder := Trim(targetFolderEdit.Value)
    targetName := Trim(targetFileEdit.Value)
    standaloneHtml := IsObject(standaloneChk) ? !!standaloneChk.Value : false
    extractMedia := IsObject(extractMediaChk) ? !!extractMediaChk.Value : true
    forceUtf8Charset := IsObject(utf8Chk) ? !!utf8Chk.Value : true

    WriteLogDivider('RUN REQUEST')
    WriteContextEntry('SourceFile', sourceFile)
    WriteContextEntry('TargetFolder', targetFolder)
    WriteContextEntry('TargetName', targetName)
    WriteContextEntry('StandaloneHtml', standaloneHtml)
    WriteContextEntry('ExtractMedia', extractMedia)
    WriteContextEntry('ForceUtf8Charset', forceUtf8Charset)

    if IsBlank(sourceFile) {
        ForgeGui_SetStatus(guiObj, 'Please select a source DOCX file')
        return
    }

    if !FileExist(sourceFile) {
        ForgeGui_SetStatus(guiObj, 'Source DOCX file not found')
        return
    }

    SplitPath(sourceFile, , , &sourceExt)
    if StrLower(sourceExt) != 'docx' {
        ForgeGui_SetStatus(guiObj, 'The source file must be a DOCX document')
        return
    }

    if IsBlank(targetFolder) {
        ForgeGui_SetStatus(guiObj, 'Please specify a target folder')
        return
    }

    if IsBlank(targetName) {
        ForgeGui_SetStatus(guiObj, 'Please specify a target filename')
        return
    }

    if !RegExMatch(targetName, 'i)\.html?$') {
        targetName .= '.html'
        targetFileEdit.Value := targetName
    }

    if RegExMatch(targetName, '[\\/:*?"<>|]') {
        ForgeGui_SetStatus(guiObj, 'The target filename contains invalid characters')
        return
    }

    DocxToHtml_RefreshDerivedPaths()
    outputFile := g_DocxToHtml['OutputFile']
    mediaFolder := extractMedia ? g_DocxToHtml['MediaFolder'] : ''

    WriteContextEntry('OutputFile', outputFile)
    WriteContextEntry('MediaFolder', mediaFolder)

    if !Pandoc_IsAvailable() {
        WriteErrorEntry('Pandoc could not be found on PATH.')
        logPath := WriteErrorLog()
        ForgeGui_EnableLogButton(guiObj, logPath)
        ForgeGui_SetStatus(guiObj, 'Pandoc is not available on PATH')
        return
    }

    ForgeGui_SetStatus(guiObj, 'Running Pandoc conversion...')

    try {
        result := Pandoc_ConvertDocxToHtml(sourceFile, outputFile, standaloneHtml, extractMedia, forceUtf8Charset, mediaFolder)
        WriteContextEntry('PandocCommand', result['Command'])
        WriteContextEntry('PandocExitCode', result['ExitCode'])

        if !IsBlank(result['StdOut']) {
            WriteContextEntry('PandocStdOut', StrReplace(Trim(result['StdOut']), '`r`n', ' | '))
        }
        if !IsBlank(result['StdErr']) {
            WriteContextEntry('PandocStdErr', StrReplace(Trim(result['StdErr']), '`r`n', ' | '))
        }

        if result['Success'] {
            g_DocxToHtml['OutputFile'] := outputFile
            g_DocxToHtml['OutputFolder'] := targetFolder
            g_DocxToHtml['MediaFolder'] := mediaFolder

            ForgeGui_EnableOptionalFolderButton(guiObj, targetFolder)
            if IsObject(openFileBtn) {
                openFileBtn.Enabled := true
            }

            ForgeGui_SetStatus(guiObj, 'Conversion successful')
            WriteLogEntry('DOCX to HTML conversion completed successfully.')
            return
        }

        WriteErrorEntry('Pandoc conversion failed: ' result['Message'])
        logPath := WriteErrorLog()
        ForgeGui_EnableLogButton(guiObj, logPath)
        ForgeGui_SetStatus(guiObj, 'Conversion failed')
        MsgBox(result['Message'], systemConfig['AppName'], 'Iconx')
    }
    catch as err {
        WriteErrorEntry('Unhandled conversion failure.', err)
        logPath := WriteErrorLog()
        ForgeGui_EnableLogButton(guiObj, logPath)
        ForgeGui_SetStatus(guiObj, 'Conversion failed')
        MsgBox(err.Message, systemConfig['AppName'], 'Iconx')
    }
}

DocxToHtml_OpenTargetFolder() {
    global g_DocxToHtml

    targetFolder := g_DocxToHtml['OutputFolder']
    if IsBlank(targetFolder) || !DirExist(targetFolder) {
        return
    }

    Run('explorer.exe ' '"' targetFolder '"')
}

DocxToHtml_OpenTargetFile() {
    global g_DocxToHtml

    outputFile := g_DocxToHtml['OutputFile']
    if IsBlank(outputFile) || !FileExist(outputFile) {
        return
    }

    if !Pandoc_OpenFileInPreferredEditor(outputFile, g_DocxToHtml['SystemConfig']) {
        MsgBox('Could not open the generated HTML file in an editor.', g_DocxToHtml['SystemConfig']['AppName'], 'Icon!')
    }
}

DocxToHtml_HandleFatalError(err) {
    try {
        systemConfig := LoadSystemConfig()
        toolIniPath := GetToolIniPath('DocxToHtml', systemConfig)
        toolConfig := LoadToolConfig(toolIniPath)
        InitializeLogBuffer('DocxToHtml', systemConfig, toolConfig)
        WriteErrorEntry('Fatal error in DocxToHtml.', err)
        logPath := WriteErrorLog()

        msg := 'A fatal error occurred in DocxToHtml.`n`n' err.Message
        if !IsBlank(logPath) {
            msg .= '`n`nLog: ' logPath
        }

        MsgBox(msg, systemConfig['AppName'], 'Iconx')
    }
    catch {
        MsgBox('A fatal error occurred in DocxToHtml.`n`n' err.Message, 'Forge Tools', 'Iconx')
    }
}
