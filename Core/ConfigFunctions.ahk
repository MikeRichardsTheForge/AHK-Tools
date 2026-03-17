#Requires AutoHotkey v2.0

; ==========================================================
; ConfigFunctions.ahk
; Shared Forge configuration library
; ==========================================================
;
; Responsibilities
; - Load system configuration from ForgeTools.ini
; - Discover registered tools from [Tool_*] sections
; - Load per-tool configuration from ToolName.ini
; - Expose generic INI helper functions
;
; Dependencies
; - ForgeUtilities.ahk
;   ResolveRelativePath()
;   EnsureDirectoryExists()
; ==========================================================

LoadSystemConfig() {
    rootDir := A_ScriptDir "\.."
    iniPath := rootDir "\ForgeTools.ini"

    if !FileExist(iniPath) {
        throw Error("System configuration file not found: " iniPath)
    }

    cfg := Map()

    cfg["RootDir"] := rootDir
    cfg["SystemIniPath"] := iniPath
    cfg["AppName"] := ReadIniValue(iniPath, "System", "AppName", "Forge Tools")
    cfg["Version"] := ReadIniValue(iniPath, "System", "Version", "1.0")
    cfg["LogsDir"] := ResolveRelativePath(rootDir, ReadIniValue(iniPath, "System", "LogsDir", "Logs"))
    cfg["ToolsDir"] := ResolveRelativePath(rootDir, ReadIniValue(iniPath, "System", "ToolsDir", "Tools"))
    cfg["AssetsDir"] := ResolveRelativePath(rootDir, ReadIniValue(iniPath, "System", "AssetsDir", "Assets"))

    cfg["Logging"] := LoadSystemLoggingConfig(iniPath)

    if cfg["Logging"]["LogsDir"] = "" {
        cfg["Logging"]["LogsDir"] := cfg["LogsDir"]
    }
    else {
        cfg["Logging"]["LogsDir"] := ResolveRelativePath(rootDir, cfg["Logging"]["LogsDir"])
    }

    if cfg["Logging"]["DefaultLogRetentionDays"] = "" {
        cfg["Logging"]["DefaultLogRetentionDays"] := Forge_Config_ToInteger(ReadIniValue(iniPath, "System", "DefaultLogRetentionDays", "30"), 30)
    }

    cfg["Applications"] := LoadSupportedApplications(iniPath)
    cfg["ToolRegistry"] := LoadToolRegistry(iniPath, cfg)

    EnsureDirectoryExists(cfg["LogsDir"])
    EnsureDirectoryExists(cfg["ToolsDir"])
    EnsureDirectoryExists(cfg["AssetsDir"])

    return cfg
}

LoadSystemLoggingConfig(systemIniPath := "") {
    if systemIniPath = "" {
        systemIniPath := Forge_Config_GetRootDir() "\ForgeTools.ini"
    }

    logCfg := Map()

    logCfg["LogsDir"] := ReadIniValue(systemIniPath, "Logging", "LogsDir", "")
    logCfg["LogOnSuccess"] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, "Logging", "LogOnSuccess", "0"), 0)
    logCfg["LogOnError"] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, "Logging", "LogOnError", "1"), 1)
    logCfg["DebugLogging"] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, "Logging", "DebugLogging", "0"), 0)
    logCfg["OpenLogOnError"] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, "Logging", "OpenLogOnError", "0"), 0)
    logCfg["OpenFolderOnError"] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, "Logging", "OpenFolderOnError", "0"), 0)
    logCfg["DefaultLogRetentionDays"] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, "Logging", "DefaultLogRetentionDays", "30"), 30)

    return logCfg
}

LoadSupportedApplications(systemIniPath := "") {
    if systemIniPath = "" {
        systemIniPath := Forge_Config_GetRootDir() "\ForgeTools.ini"
    }

    apps := []
    idx := 1

    loop {
        humanKey := "App" idx "HumanReadableName"
        machineKey := "App" idx "MachineName"

        humanName := ReadIniValue(systemIniPath, "Applications", humanKey, "")
        machineName := ReadIniValue(systemIniPath, "Applications", machineKey, "")

        if humanName = "" && machineName = "" {
            break
        }

        app := Map()
        app["HumanReadableName"] := humanName
        app["MachineName"] := machineName

        apps.Push(app)
        idx += 1
    }

    return apps
}

LoadToolRegistry(systemIniPath := "", systemConfig := "") {
    if systemIniPath = "" {
        systemIniPath := Forge_Config_GetRootDir() "\ForgeTools.ini"
    }

    registry := Map()
    sections := GetIniSections(systemIniPath)

    for _, sectionName in sections {
        if !Forge_Config_IsToolSection(sectionName) {
            continue
        }

        toolName := Forge_Config_ToolNameFromSection(sectionName)
        if toolName = "" {
            continue
        }

        tool := Map()
        tool["SectionName"] := sectionName
        tool["ToolName"] := toolName
        tool["Enabled"] := Forge_Config_ToInteger(ReadIniValue(systemIniPath, sectionName, "Enabled", "0"), 0)
        tool["Category"] := ReadIniValue(systemIniPath, sectionName, "Category", "General")
        tool["Description"] := ReadIniValue(systemIniPath, sectionName, "Description", "")
        tool["ActionFunction"] := ReadIniValue(systemIniPath, sectionName, "ActionFunction", "")
        tool["ToolIniPath"] := GetToolIniPath(toolName, systemConfig)

        registry[toolName] := tool
    }

    return registry
}

GetRegisteredTool(toolName, systemIniPath := "", systemConfig := "") {
    registry := LoadToolRegistry(systemIniPath, systemConfig)

    if registry.Has(toolName) {
        return registry[toolName]
    }

    return ""
}

GetRegisteredToolNames(systemIniPath := "", systemConfig := "") {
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

    cfg["ToolIniPath"] := toolIniPath
    cfg["ToolName"] := ReadIniValue(toolIniPath, "Tool", "ToolName", "")
    cfg["Version"] := ReadIniValue(toolIniPath, "Tool", "Version", "1.0")
    cfg["OperationalMode"] := ReadIniValue(toolIniPath, "Tool", "OperationalMode", "SelectionPreferred")
    cfg["Author"] := ReadIniValue(toolIniPath, "Tool", "Author", "The Forge")

    cfg["Logging"] := Map()
    cfg["Logging"]["LogOnSuccess"] := Forge_Config_ReadOptionalInteger(toolIniPath, "Logging", "LogOnSuccess")
    cfg["Logging"]["LogOnError"] := Forge_Config_ReadOptionalInteger(toolIniPath, "Logging", "LogOnError")
    cfg["Logging"]["DebugLogging"] := Forge_Config_ReadOptionalInteger(toolIniPath, "Logging", "DebugLogging")
    cfg["Logging"]["OpenLogOnError"] := Forge_Config_ReadOptionalInteger(toolIniPath, "Logging", "OpenLogOnError")
    cfg["Logging"]["OpenFolderOnError"] := Forge_Config_ReadOptionalInteger(toolIniPath, "Logging", "OpenFolderOnError")
    cfg["Logging"]["RetentionDays"] := Forge_Config_ReadOptionalInteger(toolIniPath, "Logging", "RetentionDays")
    cfg["Logging"]["LogsDir"] := ReadIniValue(toolIniPath, "Logging", "LogsDir", "")

    cfg["Behaviour"] := Map()
    cfg["Behaviour"]["CreateBackup"] := Forge_Config_ToInteger(ReadIniValue(toolIniPath, "Behaviour", "CreateBackup", "1"), 1)

    return cfg
}

GetToolIniPath(toolName, systemConfig := "") {
    if IsObject(systemConfig) && systemConfig.Has("ToolsDir") {
        toolsDir := systemConfig["ToolsDir"]
    }
    else {
        rootDir := Forge_Config_GetRootDir()
        toolsDir := ResolveRelativePath(rootDir, "Tools")
    }

    return toolsDir "\" toolName "\" toolName ".ini"
}

ToolConfigExists(toolName, systemConfig := "") {
    toolIniPath := GetToolIniPath(toolName, systemConfig)
    return FileExist(toolIniPath) ? true : false
}

GetIniSections(iniPath) {
    if !FileExist(iniPath) {
        throw Error("INI file not found: " iniPath)
    }

    text := FileRead(iniPath, "UTF-8")
    lines := StrSplit(text, "`n", "`r")
    sections := []

    for _, line in lines {
        line := Trim(line)

        if line = "" {
            continue
        }

        if SubStr(line, 1, 1) = ";" {
            continue
        }

        if RegExMatch(line, "^\[(.+)\]$", &m) {
            sections.Push(m[1])
        }
    }

    return sections
}

ReadIniValue(iniPath, section, key, default := "") {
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

    sentinel := "__FORGE_KEY_NOT_FOUND__"
    value := ReadIniValue(iniPath, sectionName, keyName, sentinel)

    return value != sentinel
}

GetApplicationByMachineName(machineName, systemIniPath := "") {
    apps := LoadSupportedApplications(systemIniPath)

    for _, app in apps {
        if app["MachineName"] = machineName {
            return app
        }
    }

    return ""
}

GetApplicationHumanName(machineName, systemIniPath := "") {
    app := GetApplicationByMachineName(machineName, systemIniPath)

    if IsObject(app) {
        return app["HumanReadableName"]
    }

    return ""
}

; ----------------------------------------------------------
; Internal helpers
; ----------------------------------------------------------

Forge_Config_GetRootDir() {
    return A_ScriptDir "\.."
}

Forge_Config_IsToolSection(sectionName) {
    return SubStr(sectionName, 1, 5) = "Tool_"
}

Forge_Config_ToolNameFromSection(sectionName) {
    if !Forge_Config_IsToolSection(sectionName) {
        return ""
    }

    return SubStr(sectionName, 6)
}

Forge_Config_ToInteger(value, defaultValue := 0) {
    if value = "" {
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
    sentinel := "__FORGE_INT_NOT_FOUND__"
    value := ReadIniValue(iniPath, sectionName, keyName, sentinel)

    if value = sentinel {
        return ""
    }

    return Forge_Config_ToInteger(value, "")
}