#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; StripHAttr.ahk
; Standalone Forge tool
; - If text is selected, only the selection is processed
; - If no text is selected, the full file is processed
; - Opening h1-h6 tags are reduced to plain <hX>
; ==========================================================

#Include ..\..\Core\ForgeUtilities.ahk
#Include ..\..\Core\ConfigFunctions.ahk
#Include ..\..\Core\LoggingFunctions.ahk
#Include ..\..\Core\EditorFunctions.ahk

StripHAttr_Main()

StripHAttr_Main() {
    toolName := 'StripHAttr'
    systemIniOverride := ''
    toolIniOverride := ''

    StripHAttr_ParseArgs(&toolName, &systemIniOverride, &toolIniOverride)

    try {
        systemConfig := StripHAttr_LoadSystemConfig(systemIniOverride)
        toolConfig := StripHAttr_LoadToolConfig(toolIniOverride)

        InitializeLogBuffer(toolName, systemConfig, toolConfig)
        WriteLogDivider('TOOL START')

        if !RequireSupportedApplication(systemConfig) {
            WriteWarningEntry('No supported editor is active.')
            DiscardLogBuffer()
            return
        }

        appName := GetActiveApplicationHumanName(systemConfig)
        if IsBlank(appName) {
            appName := GetActiveApplicationMachineName(systemConfig)
        }
        WriteContextEntry('ActiveApplication', appName)

        selectedText := GetSelectedText(0.75)
        selectionMode := !IsBlank(selectedText)

        if selectionMode {
            WriteLogEntry('Selection detected. Processing selection only.')
            result := StripHAttr_ProcessText(selectedText)

            if !result['DidChange'] {
                WriteContextEntry('Mode', 'Selection')
                WriteContextEntry('HeadersChanged', 0)
                WriteContextEntry('TagsMatched', result['TagCount'])
                WriteLogEntry('Selection contained no header attributes to remove.')
                MsgBox('No header attributes were found in the current selection.', systemConfig['AppName'], 'Iconi')
                DiscardLogBuffer()
                return
            }

            if !ReplaceSelectionWithText(result['Text'], 1) {
                throw Error('Could not replace the selected text in the active editor.')
            }

            WriteContextEntry('Mode', 'Selection')
            WriteContextEntry('HeadersChanged', result['ChangedCount'])
            WriteContextEntry('TagsMatched', result['TagCount'])
            WriteLogEntry('Selected text replaced successfully.')

            MsgBox('Done.`n`nSelection processed.`nHeaders changed: ' result['ChangedCount'], systemConfig['AppName'], 'Iconi')
            DiscardLogBuffer()
            return
        }

        WriteLogEntry('No selection detected. Selecting and processing full document.')
        result := StripHAttr_ProcessFullDocument()

        if !result['ReadSuccess'] {
            throw Error('No selection was detected, and the full document could not be read from the active editor.')
        }

        if !result['DidChange'] {
            WriteContextEntry('Mode', 'FullDocument')
            WriteContextEntry('HeadersChanged', 0)
            WriteContextEntry('TagsMatched', result['TagCount'])
            WriteLogEntry('Full document contained no header attributes to remove.')
            MsgBox('No header attributes were found in the document.', systemConfig['AppName'], 'Iconi')
            DiscardLogBuffer()
            return
        }

        if !result['ReplaceSuccess'] {
            throw Error('The full document was read successfully, but replacing it in the active editor failed.')
        }

        WriteContextEntry('Mode', 'FullDocument')
        WriteContextEntry('HeadersChanged', result['ChangedCount'])
        WriteContextEntry('TagsMatched', result['TagCount'])
        WriteLogEntry('Full document replaced successfully.')

        MsgBox('Done.`n`nDocument processed.`nHeaders changed: ' result['ChangedCount'], systemConfig['AppName'], 'Iconi')
        DiscardLogBuffer()
    }
    catch as err {
        if HasActiveLogBuffer() {
            WriteErrorEntry('StripHAttr failed.', err)
            logPath := WriteErrorLog()
        }
        else {
            logPath := ''
        }

        msg := 'StripHAttr failed.`n`n' err.Message
        if !IsBlank(logPath) {
            msg .= '`n`nLog: ' logPath
        }
        MsgBox(msg, 'Forge Tools', 'Iconx')
    }
}

StripHAttr_ProcessText(text) {
    changedCount := 0
    tagCount := 0
    pos := 1

    while RegExMatch(text, '(?is)<h([1-6])\b(?!\s*>)[^>]*>', &m, pos) {
        tagCount += 1
        WriteLogEntry('Match: ' m[0] ' -> <h' m[1] '>')
        pos := m.Pos + m.Len
    }

    cleaned := RegExReplace(text, '(?is)<h([1-6])\b(?!\s*>)[^>]*>', '<h$1>', &changedCount)

    result := Map()
    result['Text'] := cleaned
    result['ChangedCount'] := changedCount
    result['TagCount'] := tagCount
    result['DidChange'] := changedCount > 0
    return result
}

StripHAttr_ProcessFullDocument() {
    result := Map()
    result['ReadSuccess'] := false
    result['ReplaceSuccess'] := false
    result['DidChange'] := false
    result['ChangedCount'] := 0
    result['TagCount'] := 0

    SelectAll()
    Sleep(120)

    fullText := GetSelectedText(1.25)
    if IsBlank(fullText) {
        return result
    }

    result['ReadSuccess'] := true

    processed := StripHAttr_ProcessText(fullText)
    result['DidChange'] := processed['DidChange']
    result['ChangedCount'] := processed['ChangedCount']
    result['TagCount'] := processed['TagCount']

    if !processed['DidChange'] {
        return result
    }

    SelectAll()
    Sleep(120)
    result['ReplaceSuccess'] := ReplaceSelectionWithText(processed['Text'], 1.25)
    return result
}

StripHAttr_LoadSystemConfig(systemIniOverride := '') {
    if IsBlank(systemIniOverride) {
        return LoadSystemConfig()
    }

    rootDir := GetParentDir(systemIniOverride)
    rootDir := GetParentDir(rootDir)

    cfg := Map()
    cfg['CoreDir'] := GetParentDir(systemIniOverride)
    cfg['RootDir'] := rootDir
    cfg['SystemIniPath'] := systemIniOverride
    cfg['AppName'] := ReadIniValue(systemIniOverride, 'System', 'AppName', 'Forge Tools')
    cfg['Version'] := ReadIniValue(systemIniOverride, 'System', 'Version', '1.0')
    cfg['LogsDir'] := ResolveRelativePath(rootDir, ReadIniValue(systemIniOverride, 'System', 'LogsDir', 'Logs'))
    cfg['ToolsDir'] := ResolveRelativePath(rootDir, ReadIniValue(systemIniOverride, 'System', 'ToolsDir', 'Tools'))
    cfg['AssetsDir'] := ResolveRelativePath(rootDir, ReadIniValue(systemIniOverride, 'System', 'AssetsDir', 'Assets'))
    cfg['Logging'] := LoadSystemLoggingConfig(systemIniOverride, rootDir)
    if !cfg['Logging'].Has('LogsDir') || IsBlank(cfg['Logging']['LogsDir']) {
        cfg['Logging']['LogsDir'] := cfg['LogsDir']
    }
    cfg['Applications'] := LoadSupportedApplications(systemIniOverride)
    cfg['ToolRegistry'] := LoadToolRegistry(systemIniOverride, cfg)

    EnsureDirectoryExists(cfg['LogsDir'])
    EnsureDirectoryExists(cfg['ToolsDir'])
    EnsureDirectoryExists(cfg['AssetsDir'])

    return cfg
}

StripHAttr_LoadToolConfig(toolIniOverride := '') {
    if IsBlank(toolIniOverride) {
        return Map()
    }
    return LoadToolConfig(toolIniOverride)
}

StripHAttr_ParseArgs(&toolName, &systemIniPath, &toolIniPath) {
    idx := 1
    while idx <= A_Args.Length {
        arg := A_Args[idx]
        switch arg {
            case '--tool-name':
                if idx < A_Args.Length {
                    toolName := A_Args[idx + 1]
                    idx += 1
                }
            case '--system-ini':
                if idx < A_Args.Length {
                    systemIniPath := A_Args[idx + 1]
                    idx += 1
                }
            case '--tool-ini':
                if idx < A_Args.Length {
                    toolIniPath := A_Args[idx + 1]
                    idx += 1
                }
        }
        idx += 1
    }
}
