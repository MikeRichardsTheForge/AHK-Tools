#Requires AutoHotkey v2.0

; ==========================================================
; GuiFunctions.ahk
; Shared Forge GUI library
; AutoHotkey v2.0 only
; ==========================================================

ForgeGui_CreateWindow(titleText, toolIconPath := '', options := unset) {
    cfg := ForgeGui_BuildOptions(IsSet(options) ? options : Map())

    guiObj := Gui('+Resize MinSize900x640', titleText)
    guiObj.BackColor := 'FFFFFF'

    state := Map()
    state['Gui'] := guiObj
    state['TitleText'] := titleText
    state['Grid'] := cfg['Grid']
    state['Margin'] := cfg['Grid']
    state['GroupGap'] := cfg['Grid'] * 2
    state['Width'] := cfg['Width']
    state['Height'] := cfg['Height']
    state['BackgroundPath'] := cfg['BackgroundPath']
    state['LogoPath'] := cfg['LogoPath']
    state['ToolIconPath'] := !IsBlank(toolIconPath) ? toolIconPath : cfg['ToolIconPath']
    state['TargetFolderPath'] := ''
    state['LogPath'] := ''
    state['OutputPath'] := ''
    state['FooterButtons'] := Map()
    state['Controls'] := Map()
    state['TitleFont'] := ForgeGui_ResolveTitleFont(cfg)
    state['BodyFont'] := ForgeGui_ResolveBodyFont(cfg)

    state['IconW'] := 86
    state['IconH'] := 86

    ; Header / content layout
    state['HeaderTop'] := 15
    state['HeaderHeight'] := 120
    state['HeaderBodyGap'] := 30
    state['ContentLeft'] := cfg['Grid']
    state['ContentTop'] := state['HeaderTop'] + state['HeaderHeight'] + state['HeaderBodyGap']
    state['ContentRight'] := cfg['Width'] - cfg['Grid']

    ; Bottom layout
    state['FooterButtonHeight'] := 28
    state['FooterBottomMargin'] := 15
    state['FooterButtonY'] := state['Height'] - state['FooterBottomMargin'] - state['FooterButtonHeight']

    ; Logo layout
    state['LogoX'] := 15
    state['LogoW'] := 160
    state['LogoH'] := 48
    state['LogoY'] := state['Height'] - 15 - state['LogoH']
    state['BrandingProtectedRight'] := state['LogoX'] + state['LogoW'] + 15

    state['NextY'] := state['ContentTop']

    guiObj.__ForgeState := state
    guiObj.SetFont('s10', state['BodyFont'])

    ForgeGui_AddBackground(guiObj, cfg['BackgroundPath'])
    ForgeGui_AddStandardHeader(guiObj, titleText, state['ToolIconPath'])
    ForgeGui_AddStandardFooter(guiObj)

    guiObj.OnEvent('Size', ForgeGui_HandleResize)

    return guiObj
}

ForgeGui_Show(guiObj, width := '', height := '') {
    state := guiObj.__ForgeState
    w := width = '' ? state['Width'] : width
    h := height = '' ? state['Height'] : height
    guiObj.Show('w' w ' h' h)
}

ForgeGui_Close(guiObj) {
    try guiObj.Destroy()
}

ForgeGui_SetStatus(guiObj, text) {
    ctrl := ForgeGui_GetControl(guiObj, 'StatusText')
    if IsObject(ctrl) {
        ctrl.Text := 'Status: ' text
        ForgeGui_RepositionStatus(guiObj)
    }
}

ForgeGui_EnableControl(ctrl) {
    try ctrl.Enabled := true
}

ForgeGui_DisableControl(ctrl) {
    try ctrl.Enabled := false
}

ForgeGui_ShowControl(ctrl) {
    try ctrl.Visible := true
}

ForgeGui_HideControl(ctrl) {
    try ctrl.Visible := false
}

ForgeGui_GetContentBounds(guiObj) {
    state := guiObj.__ForgeState
    return Map(
        'Left', state['ContentLeft'],
        'Top', state['ContentTop'],
        'Right', state['ContentRight'],
        'Width', state['ContentRight'] - state['ContentLeft']
    )
}

ForgeGui_GetNextY(guiObj) {
    return guiObj.__ForgeState['NextY']
}

ForgeGui_SetNextY(guiObj, y) {
    guiObj.__ForgeState['NextY'] := y
    ForgeGui_RepositionStatus(guiObj)
}

ForgeGui_AdvanceY(guiObj, amount) {
    state := guiObj.__ForgeState
    state['NextY'] := state['NextY'] + amount
    ForgeGui_RepositionStatus(guiObj)
    return state['NextY']
}

ForgeGui_AddLabel(guiObj, text, x, y, w := 120, h := 23, extraOptions := '') {
    guiObj.SetFont('s10', guiObj.__ForgeState['BodyFont'])
    ; Right-aligned by default so labels sit neatly against the related control
    return guiObj.AddText('x' x ' y' y ' w' w ' h' h ' Right BackgroundTrans ' extraOptions, text)
}

ForgeGui_AddEdit(guiObj, x, y, w := 500, h := 23, initialValue := '', extraOptions := '') {
    guiObj.SetFont('s10', guiObj.__ForgeState['BodyFont'])
    return guiObj.AddEdit('x' x ' y' y ' w' w ' h' h ' ' extraOptions, initialValue)
}

ForgeGui_AddMultilineEdit(guiObj, x, y, w := 500, h := 120, initialValue := '', extraOptions := '') {
    guiObj.SetFont('s10', guiObj.__ForgeState['BodyFont'])
    return guiObj.AddEdit('x' x ' y' y ' w' w ' h' h ' Multi ' extraOptions, initialValue)
}

ForgeGui_AddButton(guiObj, text, x, y, w := 110, h := 28, extraOptions := '') {
    guiObj.SetFont('s10', guiObj.__ForgeState['BodyFont'])
    return guiObj.AddButton('x' x ' y' y ' w' w ' h' h ' ' extraOptions, text)
}

ForgeGui_AddCheckbox(guiObj, text, x, y, w := 220, h := 23, extraOptions := '') {
    guiObj.SetFont('s10', guiObj.__ForgeState['BodyFont'])

    useTransparentLabel := InStr(extraOptions, 'BackgroundTrans') > 0
    cleanOptions := Trim(StrReplace(extraOptions, 'BackgroundTrans', ''))

    if !useTransparentLabel {
        return guiObj.AddCheckbox('x' x ' y' y ' w' w ' h' h ' ' cleanOptions, text)
    }

    boxW := 18
    textGap := 6
    textX := x + boxW + textGap
    textW := Max(0, w - (boxW + textGap))

    chk := guiObj.AddCheckbox('x' x ' y' y ' w' boxW ' h' h ' ' cleanOptions, '')
    txt := guiObj.AddText('x' textX ' y' y ' w' textW ' h' h ' BackgroundTrans', text)

    txt.OnEvent('Click', (*) => ForgeGui_ToggleCheckboxProxy(chk))

    try chk.__ForgeProxyLabel := txt

    return chk
}

ForgeGui_ToggleCheckboxProxy(chk) {
    try {
        chk.Value := !chk.Value
        chk.Focus()
    }
}

ForgeGui_SetCheckboxText(ctrl, newText) {
    try {
        proxyLabel := ctrl.__ForgeProxyLabel
        if IsObject(proxyLabel) {
            proxyLabel.Text := newText
            return
        }
    }
    ctrl.Text := newText
}


ForgeGui_AddRadio(guiObj, text, x, y, w := 220, h := 23, extraOptions := '') {
    guiObj.SetFont('s10', guiObj.__ForgeState['BodyFont'])
    return guiObj.AddRadio('x' x ' y' y ' w' w ' h' h ' ' extraOptions, text)
}

ForgeGui_AddDropDown(guiObj, items, x, y, w := 220, extraOptions := '') {
    guiObj.SetFont('s10', guiObj.__ForgeState['BodyFont'])
    return guiObj.AddDropDownList('x' x ' y' y ' w' w ' r10 ' extraOptions, items)
}

ForgeGui_AddSourceFileRow(guiObj, rowY := '', labelText := 'Source file') {
    state := guiObj.__ForgeState
    y := rowY = '' ? state['NextY'] : Max(rowY, state['ContentTop'])

    left := state['ContentLeft']
    right := state['ContentRight']
    labelW := 120
    browseW := 90
    gap := state['Grid']
    editX := left + labelW + gap
    browseX := right - browseW
    editW := browseX - editX - gap

    lbl := ForgeGui_AddLabel(guiObj, labelText, left, y, labelW)
    edt := ForgeGui_AddEdit(guiObj, editX, y, editW, 23)
    btn := ForgeGui_AddButton(guiObj, 'Browse...', browseX, y - 2, browseW, 28)

    btn.OnEvent('Click', (*) => ForgeGui_HandleBrowseSourceFile(guiObj))

    state['Controls']['SourceLabel'] := lbl
    state['Controls']['SourceEdit'] := edt
    state['Controls']['SourceBrowse'] := btn
    state['NextY'] := y + 38
    ForgeGui_RepositionStatus(guiObj)

    return Map('Label', lbl, 'Edit', edt, 'Button', btn)
}

ForgeGui_AddTargetFolderRow(guiObj, rowY := '', labelText := 'Target folder') {
    state := guiObj.__ForgeState
    y := rowY = '' ? state['NextY'] : Max(rowY, state['ContentTop'])

    left := state['ContentLeft']
    right := state['ContentRight']
    labelW := 120
    browseW := 90
    gap := state['Grid']
    editX := left + labelW + gap
    browseX := right - browseW
    editW := browseX - editX - gap

    lbl := ForgeGui_AddLabel(guiObj, labelText, left, y, labelW)
    edt := ForgeGui_AddEdit(guiObj, editX, y, editW, 23)
    btn := ForgeGui_AddButton(guiObj, 'Browse...', browseX, y - 2, browseW, 28)

    btn.OnEvent('Click', (*) => ForgeGui_HandleBrowseTargetFolder(guiObj))

    state['Controls']['TargetFolderLabel'] := lbl
    state['Controls']['TargetFolderEdit'] := edt
    state['Controls']['TargetFolderBrowse'] := btn
    state['NextY'] := y + 38
    ForgeGui_RepositionStatus(guiObj)

    return Map('Label', lbl, 'Edit', edt, 'Button', btn)
}

ForgeGui_AddTargetFileNameRow(guiObj, rowY := '', labelText := 'Target file') {
    state := guiObj.__ForgeState
    y := rowY = '' ? state['NextY'] : Max(rowY, state['ContentTop'])

    left := state['ContentLeft']
    right := state['ContentRight']
    labelW := 120
    gap := state['Grid']
    editX := left + labelW + gap
    editW := right - editX

    lbl := ForgeGui_AddLabel(guiObj, labelText, left, y, labelW)
    edt := ForgeGui_AddEdit(guiObj, editX, y, editW, 23)

    state['Controls']['TargetFileLabel'] := lbl
    state['Controls']['TargetFileEdit'] := edt
    state['NextY'] := y + 38
    ForgeGui_RepositionStatus(guiObj)

    return Map('Label', lbl, 'Edit', edt)
}

ForgeGui_AddStandardSourceTargetBlock(guiObj, startY := '') {
    state := guiObj.__ForgeState

    if startY = '' {
        y := state['ContentTop']
    } else {
        ; Enforce the library-computed content start so old hard-coded
        ; values cannot crowd the header.
        y := Max(startY, state['ContentTop'])
    }

    ForgeGui_AddSourceFileRow(guiObj, y)
    ForgeGui_AddTargetFolderRow(guiObj)
    ForgeGui_AddTargetFileNameRow(guiObj)
    ForgeGui_AdvanceY(guiObj, 15)

    return Map(
        'SourceEdit', ForgeGui_GetControl(guiObj, 'SourceEdit'),
        'TargetFolderEdit', ForgeGui_GetControl(guiObj, 'TargetFolderEdit'),
        'TargetFileEdit', ForgeGui_GetControl(guiObj, 'TargetFileEdit')
    )
}

ForgeGui_EnableLogButton(guiObj, logPath := '') {
    state := guiObj.__ForgeState
    if !IsBlank(logPath) {
        state['LogPath'] := logPath
    }

    ctrl := ForgeGui_GetControl(guiObj, 'FooterOpenLog')
    if !IsObject(ctrl) {
        return
    }

    ctrl.Enabled := (!IsBlank(state['LogPath']) && FileExist(state['LogPath']))
}

ForgeGui_EnableOptionalFolderButton(guiObj, targetFolderPath := '') {
    state := guiObj.__ForgeState
    if !IsBlank(targetFolderPath) {
        state['TargetFolderPath'] := targetFolderPath
    }

    ctrl := ForgeGui_GetControl(guiObj, 'FooterOpenFolder')
    if !IsObject(ctrl) {
        return
    }

    ctrl.Enabled := (!IsBlank(state['TargetFolderPath']) && DirExist(state['TargetFolderPath']))
}

ForgeGui_AddOptionalFooterButton(guiObj, buttonKey, buttonText, clickHandler := unset, width := 110) {
    state := guiObj.__ForgeState

    btn := ForgeGui_CreateFooterButton(guiObj, buttonText, buttonKey, width)
    if IsSet(clickHandler) && IsObject(clickHandler) {
        btn.OnEvent('Click', clickHandler)
    }

    state['FooterButtons'][buttonKey] := btn
    ForgeGui_ReflowFooter(guiObj)

    return btn
}

ForgeGui_GetControl(guiObj, controlKey) {
    state := guiObj.__ForgeState
    if state['Controls'].Has(controlKey) {
        return state['Controls'][controlKey]
    }
    if state['FooterButtons'].Has(controlKey) {
        return state['FooterButtons'][controlKey]
    }
    return ''
}

ForgeGui_OpenPath(path) {
    if IsBlank(path) {
        return false
    }
    if !FileExist(path) && !DirExist(path) {
        return false
    }

    Run('"' path '"')
    return true
}

ForgeGui_OpenTargetFolder(guiObj) {
    state := guiObj.__ForgeState

    if IsBlank(state['TargetFolderPath']) {
        ctrl := ForgeGui_GetControl(guiObj, 'TargetFolderEdit')
        if IsObject(ctrl) {
            state['TargetFolderPath'] := ctrl.Value
        }
    }

    return ForgeGui_OpenPath(state['TargetFolderPath'])
}

ForgeGui_AddBackground(guiObj, backgroundPath) {
    if IsBlank(backgroundPath) || !FileExist(backgroundPath) {
        return ''
    }

    state := guiObj.__ForgeState
    ctrl := guiObj.AddPicture('x0 y0 w' state['Width'] ' h' state['Height'], backgroundPath)
    state['Controls']['Background'] := ctrl
    return ctrl
}

ForgeGui_AddStandardHeader(guiObj, titleText, toolIconPath := '') {
    state := guiObj.__ForgeState

    guiObj.SetFont('s39 Bold', state['TitleFont'])
    titleCtrl := guiObj.AddText('x15 y15 w650 h100 +0x200 BackgroundTrans', titleText)
    state['Controls']['Title'] := titleCtrl

    if !IsBlank(toolIconPath) && FileExist(toolIconPath) {
        iconX := state['Width'] - 15 - state['IconW']
        iconCtrl := guiObj.AddPicture('x' iconX ' y15 w' state['IconW'] ' h' state['IconH'] ' BackgroundTrans', toolIconPath)
        state['Controls']['ToolIcon'] := iconCtrl
    }

    logoPath := state['LogoPath']
    if !IsBlank(logoPath) && FileExist(logoPath) {
        logoY := state['Height'] - 15 - state['LogoH']
        logoCtrl := guiObj.AddPicture('x' state['LogoX'] ' y' logoY ' w' state['LogoW'] ' h' state['LogoH'] ' BackgroundTrans', logoPath)
        state['Controls']['Logo'] := logoCtrl
        state['LogoY'] := logoY
        state['BrandingProtectedRight'] := state['LogoX'] + state['LogoW'] + 15
    }

    guiObj.SetFont('s10', state['BodyFont'])
}

ForgeGui_AddStandardFooter(guiObj) {
    state := guiObj.__ForgeState

    statusCtrl := guiObj.AddText(
        'x' state['ContentLeft'] ' y' (state['NextY'] + 15) ' w420 h20 BackgroundTrans',
        'Status: Ready'
    )
    state['Controls']['StatusText'] := statusCtrl

    runBtn := ForgeGui_CreateFooterButton(guiObj, 'Run', 'FooterRun', 110)
    logBtn := ForgeGui_CreateFooterButton(guiObj, 'Open Log', 'FooterOpenLog', 110)
    closeBtn := ForgeGui_CreateFooterButton(guiObj, 'Close', 'FooterClose', 110)

    logBtn.Enabled := false
    closeBtn.OnEvent('Click', (*) => ForgeGui_Close(guiObj))

    state['FooterButtons']['FooterRun'] := runBtn
    state['FooterButtons']['FooterOpenLog'] := logBtn
    state['FooterButtons']['FooterClose'] := closeBtn

    ForgeGui_RepositionStatus(guiObj)
    ForgeGui_ReflowFooter(guiObj)
}

ForgeGui_CreateFooterButton(guiObj, text, key, width := 110) {
    state := guiObj.__ForgeState
    y := state['Height'] - state['FooterBottomMargin'] - state['FooterButtonHeight']
    btn := guiObj.AddButton('x0 y' y ' w' width ' h' state['FooterButtonHeight'], text)
    state['Controls'][key] := btn
    return btn
}

ForgeGui_RepositionStatus(guiObj) {
    state := guiObj.__ForgeState
    status := ForgeGui_GetControl(guiObj, 'StatusText')
    if !IsObject(status) {
        return
    }

    statusY := state['NextY'] + 15
    maxStatusY := state['Height'] - state['FooterBottomMargin'] - state['FooterButtonHeight'] - 30

    if statusY > maxStatusY {
        statusY := maxStatusY
    }

    status.Move(state['ContentLeft'], statusY, 420, 20)
}

ForgeGui_ReflowFooter(guiObj) {
    state := guiObj.__ForgeState

    orderedKeys := []

    if state['FooterButtons'].Has('FooterClose')
        orderedKeys.Push('FooterClose')
    if state['FooterButtons'].Has('FooterOpenFolder')
        orderedKeys.Push('FooterOpenFolder')
    if state['FooterButtons'].Has('FooterOpenLog')
        orderedKeys.Push('FooterOpenLog')
    if state['FooterButtons'].Has('FooterRun')
        orderedKeys.Push('FooterRun')

    for key, _ in state['FooterButtons'] {
        if ArrayContains(orderedKeys, key) {
            continue
        }
        orderedKeys.Push(key)
    }

    rightX := state['Width'] - state['Grid']
    y := state['Height'] - state['FooterBottomMargin'] - state['FooterButtonHeight']

    for _, key in orderedKeys {
        btn := state['FooterButtons'][key]

        btn.GetPos(&x, &oldY, &w, &h)
        if w <= 0
            w := 110
        if h <= 0
            h := state['FooterButtonHeight']

        newX := rightX - w
        btn.Move(newX, y, w, h)
        rightX := newX - state['Grid']
    }
}

ForgeGui_HandleResize(guiObj, minMax, width, height) {
    if minMax = -1 {
        return
    }

    state := guiObj.__ForgeState
    state['Width'] := width
    state['Height'] := height
    state['ContentRight'] := width - state['Grid']
    state['FooterButtonY'] := height - state['FooterBottomMargin'] - state['FooterButtonHeight']
    state['LogoY'] := height - 15 - state['LogoH']

    bg := ForgeGui_GetControl(guiObj, 'Background')
    if IsObject(bg) {
        bg.Move(0, 0, width, height)
    }

    icon := ForgeGui_GetControl(guiObj, 'ToolIcon')
    if IsObject(icon) {
        icon.Move(width - 15 - state['IconW'], 15, state['IconW'], state['IconH'])
    }

    logo := ForgeGui_GetControl(guiObj, 'Logo')
    if IsObject(logo) {
        logo.Move(state['LogoX'], state['LogoY'], state['LogoW'], state['LogoH'])
    }

    ForgeGui_RepositionStatus(guiObj)
    ForgeGui_ReflowFooter(guiObj)
}

ForgeGui_HandleBrowseSourceFile(guiObj) {
    state := guiObj.__ForgeState

    sourceEdit := ForgeGui_GetControl(guiObj, 'SourceEdit')
    targetFolderEdit := ForgeGui_GetControl(guiObj, 'TargetFolderEdit')
    targetFileEdit := ForgeGui_GetControl(guiObj, 'TargetFileEdit')

    startDir := ''
    if IsObject(sourceEdit) && !IsBlank(sourceEdit.Value) {
        SplitPath(sourceEdit.Value, , &startDir)
    }

    selected := FileSelect(1, startDir, 'Select source file', 'All Files (*.*)')
    if selected = '' {
        return
    }

    if IsObject(sourceEdit) {
        sourceEdit.Value := selected
    }

    SplitPath(selected, &fileName, &sourceDir, &ext, &nameNoExt)

    if IsObject(targetFolderEdit) {
        targetFolderEdit.Value := sourceDir
    }

    state['TargetFolderPath'] := sourceDir
    ForgeGui_EnableOptionalFolderButton(guiObj, sourceDir)

    if IsObject(targetFileEdit) && IsBlank(targetFileEdit.Value) {
        if !IsBlank(ext) {
            targetFileEdit.Value := nameNoExt '.' ext
        } else {
            targetFileEdit.Value := fileName
        }
    }

    ForgeGui_SetStatus(guiObj, 'Source selected')
}

ForgeGui_HandleBrowseTargetFolder(guiObj) {
    state := guiObj.__ForgeState
    targetFolderEdit := ForgeGui_GetControl(guiObj, 'TargetFolderEdit')

    startDir := state['TargetFolderPath']
    if IsBlank(startDir) && IsObject(targetFolderEdit) && !IsBlank(targetFolderEdit.Value) {
        startDir := targetFolderEdit.Value
    }

    selected := DirSelect(startDir, 0, 'Select target folder')
    if selected = '' {
        return
    }

    if IsObject(targetFolderEdit) {
        targetFolderEdit.Value := selected
    }

    state['TargetFolderPath'] := selected
    ForgeGui_EnableOptionalFolderButton(guiObj, selected)
    ForgeGui_SetStatus(guiObj, 'Target folder selected')
}

ForgeGui_BuildOptions(options) {
    cfg := Map()
    cfg['Grid'] := 15
    cfg['Width'] := 980
    cfg['Height'] := 700
    cfg['BackgroundPath'] := ForgeGui_DefaultBackgroundPath()
    cfg['LogoPath'] := ForgeGui_DefaultLogoPath()
    cfg['ToolIconPath'] := ''
    cfg['TitleFontPreferred'] := 'Montserrat'
    cfg['TitleFontFallback'] := 'Segoe UI'
    cfg['BodyFontPreferred'] := 'Segoe UI'
    cfg['BodyFontFallback'] := 'Arial'

    if IsObject(options) {
        for key, value in options {
            cfg[key] := value
        }
    }

    return cfg
}

ForgeGui_ShowErrorDialog(toolName, message, logPath := '') {
    dlgTitle := 'Forge Error'
    if !IsBlank(toolName) {
        dlgTitle := 'Forge ' toolName
    }

    hasLogFile := (!IsBlank(logPath) && FileExist(logPath))
    logFolder := ''
    hasLogFolder := false

    if hasLogFile {
        SplitPath(logPath, , &logFolder)
        hasLogFolder := (!IsBlank(logFolder) && DirExist(logFolder))
    }

    guiObj := Gui('+Owner +AlwaysOnTop -MinimizeBox -MaximizeBox', dlgTitle)
    guiObj.BackColor := 'FFFFFF'
    guiObj.MarginX := 15
    guiObj.MarginY := 15
    guiObj.SetFont('s10', 'Segoe UI')

    titleCtrl := guiObj.AddText('x15 y15 w520 h24', toolName ' failed')
    guiObj.SetFont('s10', 'Segoe UI')

    msgCtrl := guiObj.AddEdit('x15 y45 w520 h110 ReadOnly -Wrap', message)

    logLabel := guiObj.AddText('x15 y165 w520 h20', hasLogFile ? 'Log file:' : 'Log file: Not available')
    logPathCtrl := guiObj.AddEdit('x15 y188 w520 h48 ReadOnly -Wrap', hasLogFile ? logPath : '')

    openLogBtn := guiObj.AddButton('x195 y248 w110 h28', 'Open Log')
    openFolderBtn := guiObj.AddButton('x315 y248 w110 h28', 'Open Folder')
    closeBtn := guiObj.AddButton('x425 y248 w110 h28 Default', 'Close')

    openLogBtn.Enabled := hasLogFile
    openFolderBtn.Enabled := hasLogFolder

    openLogBtn.OnEvent('Click', (*) => ForgeGui_OpenPath(logPath))
    openFolderBtn.OnEvent('Click', (*) => ForgeGui_OpenPath(logFolder))
    closeBtn.OnEvent('Click', (*) => guiObj.Destroy())
    guiObj.OnEvent('Close', (*) => guiObj.Destroy())
    guiObj.OnEvent('Escape', (*) => guiObj.Destroy())

    guiObj.Show('w550 h295 Center')
    WinWaitClose('ahk_id ' guiObj.Hwnd)
}

ForgeGui_DefaultBackgroundPath() {
    rootDir := ForgeGui_GetRootDir()
    return CombinePath(CombinePath(CombinePath(rootDir, 'Assets'), 'Background'), 'ForgeBackground.jpg')
}

ForgeGui_DefaultLogoPath() {
    rootDir := ForgeGui_GetRootDir()
    return CombinePath(CombinePath(CombinePath(rootDir, 'Assets'), 'Branding'), 'ForgeLogo.png')
}

ForgeGui_GetCoreDir() {
    SplitPath(A_LineFile, , &coreDir)
    return coreDir
}

ForgeGui_GetRootDir() {
    coreDir := ForgeGui_GetCoreDir()
    SplitPath(coreDir, , &rootDir)
    return rootDir
}

ForgeGui_ResolveTitleFont(cfg) {
    return cfg['TitleFontPreferred']
}

ForgeGui_ResolveBodyFont(cfg) {
    return cfg['BodyFontPreferred']
}