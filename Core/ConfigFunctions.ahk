#Requires AutoHotkey v2.0

; ==========================================================
; ConfigFunctions.ahk
; Shared Forge configuration library
; ==========================================================
;
; Responsibilities
; - Load system configuration from Core\ForgeTools.ini
; - Discover registered tools from [Tool_*] sections
; - Load per-tool configuration from ToolName.ini
; - Expose generic INI helper functions
;
; Important path rule
; - This library resolves paths from the location of THIS file,
;   not from A_ScriptDir, because tools run from different folders.
; ==========================================================


; ----------------------------------------------------------
; Public API
; ----------------------------------------------------------

LoadSystemConfig() {
    coreDir := Forge_Config_GetCoreDir()
    rootDir := Forge_Config_GetRootDir()
    systemIniPath := CombinePath(coreDir, 'ForgeTools.ini')

    if !FileExist(systemIniPath) {
        throw Error('ForgeTools.ini could not be found: ' systemIniPath)
    }

    cfg := Map()

    cfg['CoreDir'] := coreDir
    cfg['RootDir'] := rootDir
    cfg['SystemIniPath'] := systemIniPath

    cfg['AppName'] := ReadIniValue(systemIniPath, 'System', 'AppName', 'Forge Tools')
    cfg['Version'] := ReadIniValue(systemIniPath, 'System', 'Version', '1.0')

    ; These are relative to the ROOT unless already absolute
    cfg['LogsDir'] := ResolveRelativePath(rootDir, ReadIniValue(systemIniPath, 'System', 'LogsDir', 'Logs'))
    cfg['ToolsDir'] := ResolveRelativePath(rootDir, ReadIniValue(systemIniPath, 'System', 'ToolsDir', 'Tools'))
    cfg['AssetsDir'] := ResolveRelativePath(rootDir, ReadIniValue(systemIniPath, 'System', 'AssetsDir', 'Assets'))

    cfg['Logging'] := LoadSystemLoggingConfig(systemIniPath, rootDir)

    ; Ensure logging LogsDir is fully resolved
    if !cfg['Logging'].Has('LogsDir') || IsBlank(cfg['Logging']['LogsDir']) {
        cfg['Logging']['LogsDir'] := cfg['LogsDir']
    }

    cfg['Applications'] := LoadSupportedApplications(systemIniPath)
    cfg['ToolRegistry'] := LoadToolRegistry(systemIniPath, cfg)

    ; Ensure expected folders exist
    EnsureDirectoryExists(cfg['LogsDir'])
    EnsureDirectoryExists(cfg['ToolsDir'])
    EnsureDirectoryExists(cfg['AssetsDir'])

    return cfg
}

LoadSystemLoggingConfig(systemIniPath := '', rootDir := '') {
    if IsBlank(systemIniPath) {
        coreDir := Forge_Config_GetCoreDir()
        systemIniPath := CombinePath(coreDir, 'ForgeTools.ini')
    }

    if IsBlank(rootDir) {
        rootDir := Forge_Config_GetRootDir()
    }

    logCfg := Map()

    rawLogsDir := ReadIniValue(systemIniPath, 'Logging', 'LogsDir', '')
    if IsBlank(rawLogsDir) {
        logCfg['LogsDir'] := ''
    }
    else {
        logCfg['LogsDir'] := ResolveRelativePath(rootDir, rawLogsDir)
    }

    logCfg['LogOnSuccess'] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, 'Logging', 'LogOnSuccess', '0'), 0)
    logCfg['LogOnError'] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, 'Logging', 'LogOnError', '1'), 1)
    logCfg['DebugLogging'] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, 'Logging', 'DebugLogging', '0'), 0)
    logCfg['OpenLogOnError'] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, 'Logging', 'OpenLogOnError', '0'), 0)
    logCfg['OpenFolderOnError'] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, 'Logging', 'OpenFolderOnError', '0'), 0)
    logCfg['DefaultLogRetentionDays'] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, 'Logging', 'DefaultLogRetentionDays', '30'), 30)

    return logCfg
}

LoadSupportedApplications(systemIniPath := '') {
    if IsBlank(systemIniPath) {
        coreDir := Forge_Config_GetCoreDir()
        systemIniPath := CombinePath(coreDir, 'ForgeTools.ini')
    }

    apps := []
    idx := 1

    loop {
        humanKey := 'App' idx 'HumanReadableName'
        machineKey := 'App' idx 'MachineName'

        humanName := ReadIniValue(systemIniPath, 'Applications', humanKey, '')
        machineName := ReadIniValue(systemIniPath, 'Applications', machineKey, '')

        if IsBlank(humanName) && IsBlank(machineName) {
            break
        }

        app := Map()
        app['HumanReadableName'] := humanName
        app['MachineName'] := machineName

        apps.Push(app)
        idx += 1
    }

    return apps
}

LoadToolRegistry(systemIniPath := '', systemConfig := '') {
    if IsBlank(systemIniPath) {
        coreDir := Forge_Config_GetCoreDir()
        systemIniPath := CombinePath(coreDir, 'ForgeTools.ini')
    }

    registry := Map()
    sections := GetIniSections(systemIniPath)

    for _, sectionName in sections {
        if !Forge_Config_IsToolSection(sectionName) {
            continue
        }

        toolName := Forge_Config_ToolNameFromSection(sectionName)
        if IsBlank(toolName) {
            continue
        }

        tool := Map()
        tool['SectionName'] := sectionName
        tool['ToolName'] := toolName
        tool['Enabled'] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, sectionName, 'Enabled', '0'), 0)
        tool['Category'] := ReadIniValue(systemIniPath, sectionName, 'Category', 'General')
        tool['Description'] := ReadIniValue(systemIniPath, sectionName, 'Description', '')
        tool['ActionFunction'] := ReadIniValue(systemIniPath, sectionName, 'ActionFunction', '')
        tool['ToolIniPath'] := GetToolIniPath(toolName, systemConfig)

        registry[toolName] := tool
    }

    return registry
}

GetRegisteredTool(toolName, systemIniPath := '', systemConfig := '') {
    registry := LoadToolRegistry(systemIniPath, systemConfig)

    if registry.Has(toolName) {
        return registry[toolName]
    }

    return ''
}

GetRegisteredToolNames(systemIniPath := '', systemConfig := '') {
    registry := LoadToolRegistry(systemIniPath, systemConfig)
    names := []

    for toolName, _ in registry {
        names.Push(toolName)
    }

    return names
}

LoadToolConfig(toolIniPath) {
    cfg := Map()

    if !FileExist(toolIniPath) {
        return cfg
    }

    cfg['ToolIniPath'] := toolIniPath
    cfg['ToolName'] := ReadIniValue(toolIniPath, 'Tool', 'ToolName', '')
    cfg['Version'] := ReadIniValue(toolIniPath, 'Tool', 'Version', '1.0')
    cfg['OperationalMode'] := ReadIniValue(toolIniPath, 'Tool', 'OperationalMode', 'SelectionPreferred')
    cfg['Author'] := ReadIniValue(toolIniPath, 'Tool', 'Author', 'The Forge')

    cfg['Logging'] := Map()
    cfg['Logging']['LogOnSuccess'] := Forge_Config_ReadOptionalInteger(toolIniPath, 'Logging', 'LogOnSuccess')
    cfg['Logging']['LogOnError'] := Forge_Config_ReadOptionalInteger(toolIniPath, 'Logging', 'LogOnError')
    cfg['Logging']['DebugLogging'] := Forge_Config_ReadOptionalInteger(toolIniPath, 'Logging', 'DebugLogging')
    cfg['Logging']['OpenLogOnError'] := Forge_Config_ReadOptionalInteger(toolIniPath, 'Logging', 'OpenLogOnError')
    cfg['Logging']['OpenFolderOnError'] := Forge_Config_ReadOptionalInteger(toolIniPath, 'Logging', 'OpenFolderOnError')
    cfg['Logging']['RetentionDays'] := Forge_Config_ReadOptionalInteger(toolIniPath, 'Logging', 'RetentionDays')

    rawToolLogsDir := ReadIniValue(toolIniPath, 'Logging', 'LogsDir', '')
    if IsBlank(rawToolLogsDir) {
        cfg['Logging']['LogsDir'] := ''
    }
    else {
        ; Tool-specific logs dir resolves relative to the tool INI folder
        SplitPath(toolIniPath, , &toolDir)
        cfg['Logging']['LogsDir'] := ResolveRelativePath(toolDir, rawToolLogsDir)
    }

    cfg['Behaviour'] := Map()
    cfg['Behaviour']['CreateBackup'] := Forge_Config_ToInteger(ReadIniValue(toolIniPath, 'Behaviour', 'CreateBackup', '1'), 1)

    return cfg
}

GetToolIniPath(toolName, systemConfig := '') {
    toolsDir := ''

    if IsObject(systemConfig) && systemConfig.Has('ToolsDir') {
        toolsDir := systemConfig['ToolsDir']
    }
    else {
        rootDir := Forge_Config_GetRootDir()
        toolsDir := CombinePath(rootDir, 'Tools')
    }

    return CombinePath(CombinePath(toolsDir, toolName), toolName '.ini')
}

ToolConfigExists(toolName, systemConfig := '') {
    toolIniPath := GetToolIniPath(toolName, systemConfig)
    return FileExist(toolIniPath) ? true : false
}

GetIniSections(iniPath) {
    if !FileExist(iniPath) {
        throw Error('INI file not found: ' iniPath)
    }

    text := FileRead(iniPath, 'UTF-8')
    lines := StrSplit(text, '`n', '`r')
    sections := []

    for _, line in lines {
        line := Trim(line)

        if IsBlank(line) {
            continue
        }

        if SubStr(line, 1, 1) = ';' {
            continue
        }

        if RegExMatch(line, '^\[(.+)\]$', &m) {
            sections.Push(m[1])
        }
    }

    return sections
}

ReadIniValue(iniPath, section, key, default := '') {
    if !FileExist(iniPath) {
        return default
    }

    try {
        return IniRead(iniPath, section, key, default)
    }
    catch {
        return default
    }
}

SectionExists(iniPath, sectionName) {
    sections := GetIniSections(iniPath)

    for _, section in sections {
        if section = sectionName {
            return true
        }
    }

    return false
}

KeyExistsInSection(iniPath, sectionName, keyName) {
    if !SectionExists(iniPath, sectionName) {
        return false
    }

    sentinel := '__FORGE_KEY_NOT_FOUND__'
    value := ReadIniValue(iniPath, sectionName, keyName, sentinel)

    return value != sentinel
}

GetApplicationByMachineName(machineName, systemIniPath := '') {
    apps := LoadSupportedApplications(systemIniPath)

    for _, app in apps {
        if app['MachineName'] = machineName {
            return app
        }
    }

    return ''
}

GetApplicationHumanName(machineName, systemIniPath := '') {
    app := GetApplicationByMachineName(machineName, systemIniPath)

    if IsObject(app) {
        return app['HumanReadableName']
    }

    return ''
}


; ----------------------------------------------------------
; Internal helpers
; ----------------------------------------------------------

Forge_Config_GetCoreDir() {
    ; Use THIS library file location, not A_ScriptDir
    SplitPath(A_LineFile, , &coreDir)
    return coreDir
}

Forge_Config_GetRootDir() {
    coreDir := Forge_Config_GetCoreDir()
    SplitPath(coreDir, , &rootDir)
    return rootDir
}

Forge_Config_IsToolSection(sectionName) {
    return SubStr(sectionName, 1, 5) = 'Tool_'
}

Forge_Config_ToolNameFromSection(sectionName) {
    if !Forge_Config_IsToolSection(sectionName) {
        return ''
    }

    return SubStr(sectionName, 6)
}

Forge_Config_ToInteger(value, defaultValue := 0) {
    if value = '' {
        return defaultValue
    }

    try {
        return Integer(value)
    }
    catch {
        return defaultValue
    }
}

Forge_Config_ReadOptionalInteger(iniPath, sectionName, keyName) {
    sentinel := '__FORGE_INT_NOT_FOUND__'
    value := ReadIniValue(iniPath, sectionName, keyName, sentinel)

    if value = sentinel {
        return ''
    }

    return Forge_Config_ToInteger(value, '')
}