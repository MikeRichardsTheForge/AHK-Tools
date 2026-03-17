#Requires AutoHotkey v2.0

#Requires AutoHotkey v2.0

; ==========================================================
; GuiFunctions.ahk
; Shared Forge GUI library
; ==========================================================
;
; Responsibilities
; - Build Forge-compliant GUI shells
; - Apply background / logo / icon / title placement
; - Enforce 15 px grid alignment
; - Reserve branding region and footer region
; - Build the standard footer
; - Provide standard source / target picker rows
; - Default target folder to source folder
;
; Dependencies
; - ForgeUtilities.ahk
;   ResolveRelativePath()
;   CombinePath()
;   EnsureDirectoryExists()
;   FileExistsSafe()
;   IsBlank()
; - LoggingFunctions.ahk (optional at runtime, only if caller wires Open Log)
; ==========================================================

; ----------------------------------------------------------
; Public API
; ----------------------------------------------------------

ForgeGui_CreateWindow(titleText, toolIconPath := '', options := '') {
    cfg := ForgeGui_BuildOptions(options)

    guiObj := Gui('+Resize MinSize900x640', titleText)
    guiObj.BackColor := 'FFFFFF'

    ; Font fallback chain
    titleFont := ForgeGui_ResolveTitleFont(cfg)
    bodyFont := ForgeGui_ResolveBodyFont(cfg)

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
    state['ToolIconPath'] := toolIconPath != '' ? toolIconPath : cfg['ToolIconPath']
    state['TargetFolderPath'] := ''
    state['LogPath'] := ''
    state['OutputPath'] := ''
    state['FooterButtons'] := Map()
    state['Controls'] := Map()
    state['TitleFont'] := titleFont
    state['BodyFont'] := bodyFont
    state['ContentLeft'] := cfg['Grid']
    state['ContentTop'] := 90
    state['ContentRight'] := cfg['Width'] - cfg['Grid']
    state['ContentBottom'] := cfg['Height'] - 120
    state['FooterTop'] := cfg['Height'] - 95
    state['BrandingLeft'] := cfg['Grid']
    state['BrandingBottomOffset'] := 50

    ; Attach state to gui
    guiObj.__ForgeState := state

    ; Base font for normal controls
    guiObj.SetFont('s10', bodyFont)

    ; Background
    ForgeGui_AddBackground(guiObj, cfg['BackgroundPath'])

    ; Header
    ForgeGui_AddStandardHeader(guiObj, titleText, state['ToolIconPath'])

    ; Footer shell
    ForgeGui_AddStandardFooter(guiObj)

    ; Resize handler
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
        'Bottom', state['ContentBottom'],
        'Width', state['ContentRight'] - state['ContentLeft'],
        'Height', state['ContentBottom'] - state['ContentTop']
    )
}

ForgeGui_GetNextY(guiObj) {
    state := guiObj.__ForgeState
    return state.Has('NextY') ? state['NextY'] : state['ContentTop']
}

ForgeGui_SetNextY(guiObj, y) {
    state := guiObj.__ForgeState
    state['NextY'] := y
}

ForgeGui_AdvanceY(guiObj, amount) {
    state := guiObj.__ForgeState
    currentY := ForgeGui_GetNextY(guiObj)
    state['NextY'] := currentY + amount
    return state['NextY']
}

ForgeGui_AddLabel(guiObj, text, x, y, w := 120, h := 23, extraOptions := '') {
    guiObj.SetFont('s10', guiObj.__ForgeState['BodyFont'])
    return guiObj.AddText('x' x ' y' y ' w' w ' h' h ' ' extraOptions, text)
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
    return guiObj.AddCheckbox('x' x ' y' y ' w' w ' h' h ' ' extraOptions, text)
}

ForgeGui_AddRadio(guiObj, text, x, y, w := 220, h := 23, extraOptions := '') {
    guiObj.SetFont('s10', guiObj.__ForgeState['BodyFont'])
    return guiObj.AddRadio('x' x ' y' y ' w' w ' h' h ' ' extraOptions, text)
}

ForgeGui_AddDropDown(guiObj, items, x, y, w := 220, h := 160, extraOptions := '') {
    guiObj.SetFont('s10', guiObj.__ForgeState['BodyFont'])
    return guiObj.AddDropDownList('x' x ' y' y ' w' w ' r10 ' extraOptions, items)
}

ForgeGui_AddSourceFileRow(guiObj, rowY := '', labelText := 'Source file') {
    state := guiObj.__ForgeState
    grid := state['Grid']

    y := rowY = '' ? ForgeGui_GetNextY(guiObj) : rowY

    left := state['ContentLeft']
    right := state['ContentRight']
    labelW := 120
    browseW := 90
    gap := grid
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

    ForgeGui_SetNextY(guiObj, y + 38)

    return Map('Label', lbl, 'Edit', edt, 'Button', btn)
}

ForgeGui_AddTargetFolderRow(guiObj, rowY := '', labelText := 'Target folder') {
    state := guiObj.__ForgeState
    grid := state['Grid']

    y := rowY = '' ? ForgeGui_GetNextY(guiObj) : rowY

    left := state['ContentLeft']
    right := state['ContentRight']
    labelW := 120
    browseW := 90
    gap := grid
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

    ForgeGui_SetNextY(guiObj, y + 38)

    return Map('Label', lbl, 'Edit', edt, 'Button', btn)
}

ForgeGui_AddTargetFileNameRow(guiObj, rowY := '', labelText := 'Target file') {
    state := guiObj.__ForgeState

    y := rowY = '' ? ForgeGui_GetNextY(guiObj) : rowY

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

    ForgeGui_SetNextY(guiObj, y + 38)

    return Map('Label', lbl, 'Edit', edt)
}

ForgeGui_AddStandardSourceTargetBlock(guiObj, startY := '') {
    y := startY = '' ? ForgeGui_GetNextY(guiObj) : startY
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

    if logPath != '' {
        state['LogPath'] := logPath
    }

    ctrl := ForgeGui_GetControl(guiObj, 'FooterOpenLog')
    if !IsObject(ctrl) {
        return
    }

    if state['LogPath'] != '' && FileExist(state['LogPath']) {
        ctrl.Enabled := true
    }
    else {
        ctrl.Enabled := false
    }
}

ForgeGui_EnableOptionalFolderButton(guiObj, targetFolderPath := '') {
    state := guiObj.__ForgeState

    if targetFolderPath != '' {
        state['TargetFolderPath'] := targetFolderPath
    }

    ctrl := ForgeGui_GetControl(guiObj, 'FooterOpenFolder')
    if !IsObject(ctrl) {
        return
    }

    ctrl.Enabled := (state['TargetFolderPath'] != '' && DirExist(state['TargetFolderPath']))
}

ForgeGui_AddOptionalFooterButton(guiObj, buttonKey, buttonText, clickHandler, width := 110) {
    state := guiObj.__ForgeState

    btn := ForgeGui_CreateFooterButton(guiObj, buttonText, buttonKey, width)
    if IsObject(clickHandler) {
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

    q := Chr(34)
    Run(q path q)
    return true
}

ForgeGui_OpenTargetFolder(guiObj) {
    state := guiObj.__ForgeState
    if state['TargetFolderPath'] = '' {
        ctrl := ForgeGui_GetControl(guiObj, 'TargetFolderEdit')
        if IsObject(ctrl) {
            state['TargetFolderPath'] := ctrl.Value
        }
    }
    return ForgeGui_OpenPath(state['TargetFolderPath'])
}

; ----------------------------------------------------------
; Internal layout and header / footer
; ----------------------------------------------------------

ForgeGui_AddBackground(guiObj, backgroundPath) {
    if IsBlank(backgroundPath) || !FileExist(backgroundPath) {
        return ''
    }

    state := guiObj.__ForgeState
    ctrl := guiObj.AddPicture('x0 y0 w' state['Width'] ' h' state['Height'] ' 0xE', backgroundPath)
    state['Controls']['Background'] := ctrl
    return ctrl
}

ForgeGui_AddStandardHeader(guiObj, titleText, toolIconPath := '') {
    state := guiObj.__ForgeState
    grid := state['Grid']

    ; Title
    guiObj.SetFont('s39 Bold', state['TitleFont'])
    titleCtrl := guiObj.AddText('x15 y15 w650 h50 BackgroundTrans', titleText)
    state['Controls']['Title'] := titleCtrl

    ; Icon
    if !IsBlank(toolIconPath) && FileExist(toolIconPath) {
        iconX := state['Width'] - 95 - 64
        iconCtrl := guiObj.AddPicture('x' iconX ' y15 w64 h64 BackgroundTrans', toolIconPath)
        state['Controls']['ToolIcon'] := iconCtrl
    }

    ; Logo
    logoPath := state['LogoPath']
    if !IsBlank(logoPath) && FileExist(logoPath) {
        logoY := state['Height'] - 50 - 48
        logoCtrl := guiObj.AddPicture('x15 y' logoY ' w160 h48 BackgroundTrans', logoPath)
        state['Controls']['Logo'] := logoCtrl
        state['LogoX'] := 15
        state['LogoY'] := logoY
        state['LogoW'] := 160
        state['LogoH'] := 48
        state['BrandingProtectedRight'] := 15 + 160 + 15
    }
    else {
        state['BrandingProtectedRight'] := 190
    }

    ; Reset body font
    guiObj.SetFont('s10', state['BodyFont'])
}

ForgeGui_AddStandardFooter(guiObj, footerConfig := '') {
    state := guiObj.__ForgeState

    ; Status line
    statusCtrl := guiObj.AddText(
        'x' state['BrandingProtectedRight'] ' y' (state['FooterTop'] - 28) ' w420 h20 BackgroundTrans'
        , 'Status: Ready'
    )
    state['Controls']['StatusText'] := statusCtrl

    ; Core buttons
    runBtn := ForgeGui_CreateFooterButton(guiObj, 'Run', 'FooterRun', 110)
    logBtn := ForgeGui_CreateFooterButton(guiObj, 'Open Log', 'FooterOpenLog', 110)
    closeBtn := ForgeGui_CreateFooterButton(guiObj, 'Close', 'FooterClose', 110)

    logBtn.Enabled := false
    closeBtn.OnEvent('Click', (*) => ForgeGui_Close(guiObj))

    state['FooterButtons']['FooterRun'] := runBtn
    state['FooterButtons']['FooterOpenLog'] := logBtn
    state['FooterButtons']['FooterClose'] := closeBtn

    ForgeGui_ReflowFooter(guiObj)
}

ForgeGui_CreateFooterButton(guiObj, text, key, width := 110) {
    state := guiObj.__ForgeState
    y := state['FooterTop']
    btn := guiObj.AddButton('x0 y' y ' w' width ' h28', text)
    state['Controls'][key] := btn
    return btn
}

ForgeGui_ReflowFooter(guiObj) {
    state := guiObj.__ForgeState

    orderedKeys := []
    ; Right-to-left visual order means first item sits furthest right
    if state['FooterButtons'].Has('FooterClose')
        orderedKeys.Push('FooterClose')
    if state['FooterButtons'].Has('FooterOpenFolder')
        orderedKeys.Push('FooterOpenFolder')
    if state['FooterButtons'].Has('FooterOpenLog')
        orderedKeys.Push('FooterOpenLog')
    if state['FooterButtons'].Has('FooterRun')
        orderedKeys.Push('FooterRun')

    ; Any other optional buttons go between Run and Open Log unless otherwise added
    for key, _ in state['FooterButtons'] {
        if ArrayContains(orderedKeys, key) {
            continue
        }
        orderedKeys.Push(key)
    }

    rightX := state['Width'] - state['Grid']
    y := state['FooterTop']

    for _, key in orderedKeys {
        btn := state['FooterButtons'][key]
        pos := btn.Pos
        w := pos.W > 0 ? pos.W : 110
        x := rightX - w
        btn.Move(x, y, w)
        rightX := x - state['Grid']
    }

    ; Keep footer to the right of branding protection zone
    if rightX < state['BrandingProtectedRight'] {
        ; No hard failure, but footer has filled all available space.
        ; Tool authors should not add excessive footer buttons.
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
    state['ContentBottom'] := height - 120
    state['FooterTop'] := height - 95

    ; Background
    bg := ForgeGui_GetControl(guiObj, 'Background')
    if IsObject(bg) {
        bg.Move(0, 0, width, height)
    }

    ; Tool icon
    icon := ForgeGui_GetControl(guiObj, 'ToolIcon')
    if IsObject(icon) {
        icon.Move(width - 95 - 64, 15)
    }

    ; Logo
    logo := ForgeGui_GetControl(guiObj, 'Logo')
    if IsObject(logo) {
        logoY := height - 50 - 48
        logo.Move(15, logoY)
        state['LogoY'] := logoY
    }

    ; Footer status
    status := ForgeGui_GetControl(guiObj, 'StatusText')
    if IsObject(status) {
        status.Move(state['BrandingProtectedRight'], state['FooterTop'] - 28, 420)
    }

    ForgeGui_ReflowFooter(guiObj)
}

; ----------------------------------------------------------
; Source / target pickers
; ----------------------------------------------------------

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
        if ext != '' {
            targetFileEdit.Value := nameNoExt '.' ext
        }
        else {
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

; ----------------------------------------------------------
; Options and assets
; ----------------------------------------------------------

ForgeGui_BuildOptions(options := '') {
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

ForgeGui_DefaultBackgroundPath() {
    root := A_ScriptDir '\..'
    return root '\Assets\Background\ForgeBackground.jpg'
}

ForgeGui_DefaultLogoPath() {
    root := A_ScriptDir '\..'
    return root '\Assets\Branding\ForgeLogo.png'
}

ForgeGui_ResolveTitleFont(cfg) {
    ; AHK cannot reliably test installed fonts directly.
    ; Return preferred font name; Windows will fall back if needed.
    return cfg['TitleFontPreferred']
}

ForgeGui_ResolveBodyFont(cfg) {
    return cfg['BodyFontPreferred']
}