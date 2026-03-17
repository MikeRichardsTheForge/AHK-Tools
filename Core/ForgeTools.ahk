#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; ForgeTools.ahk
; Forge tool bootstrap and launcher
; Location: Root\Core\ForgeTools.ahk
; ==========================================================
;
; Responsibilities
; - Load shared libraries
; - Load system configuration from Root\ForgeTools.ini
; - Discover registered tools
; - List tools
; - Launch a selected tool
; - Log launcher failures
;
; This file must remain thin.
; ==========================================================


; ----------------------------------------------------------
; Library includes
; These are now sibling files in the same Core folder
; ----------------------------------------------------------

#Include %A_ScriptDir%\ForgeUtilities.ahk
#Include %A_ScriptDir%\ConfigFunctions.ahk
#Include %A_ScriptDir%\LoggingFunctions.ahk
#Include %A_ScriptDir%\EditorFunctions.ahk
#Include %A_ScriptDir%\GuiFunctions.ahk


; ----------------------------------------------------------
; Entry
; ----------------------------------------------------------

ForgeTools_Main()


; ----------------------------------------------------------
; Main
; ----------------------------------------------------------

ForgeTools_Main() {
    try {
        systemConfig := LoadSystemConfig()

        if A_Args.Length = 0 {
            ForgeTools_ShowHelp(systemConfig)
            return
        }

        command := StrLower(Trim(A_Args[1]))

        switch command {
            case 'list':
                ForgeTools_ListRegisteredTools(systemConfig)

            case 'action':
                if A_Args.Length < 2 {
                    MsgBox('No tool name was supplied.`n`nUse: ForgeTools.ahk action ToolName', systemConfig['AppName'], 'Icon!')
                    return
                }

                toolName := Trim(A_Args[2])
                ForgeTools_RunRegisteredTool(toolName, systemConfig)

            case 'help', '--help', '/?':
                ForgeTools_ShowHelp(systemConfig)

            default:
                MsgBox('Unknown command: ' command '`n`nUse: list, action, or help.', systemConfig['AppName'], 'Icon!')
        }
    }
    catch as err {
        ForgeTools_HandleFatalError(err)
    }
}


; ----------------------------------------------------------
; Tool listing
; ----------------------------------------------------------

ForgeTools_ListRegisteredTools(systemConfig) {
    registry := systemConfig['ToolRegistry']

    msg := systemConfig['AppName'] ' registered tools:`n`n'
    found := false

    for toolName, toolData in registry {
        enabledText := toolData['Enabled'] = 1 ? 'Enabled' : 'Disabled'
        description := toolData['Description']

        msg .= toolName ' [' enabledText ']'
        if !IsBlank(description) {
            msg .= ' — ' description
        }
        msg .= '`n'

        found := true
    }

    if !found {
        msg .= 'No tools were found in the registry.'
    }

    MsgBox(msg, systemConfig['AppName'], 'Iconi')
}


; ----------------------------------------------------------
; Tool launch
; ----------------------------------------------------------

ForgeTools_RunRegisteredTool(toolName, systemConfig) {
    tool := GetRegisteredTool(toolName, systemConfig['SystemIniPath'], systemConfig)

    if !IsObject(tool) {
        MsgBox('Tool not found in registry: ' toolName, systemConfig['AppName'], 'Icon!')
        return
    }

    if tool['Enabled'] != 1 {
        MsgBox('Tool is disabled: ' toolName, systemConfig['AppName'], 'Icon!')
        return
    }

    toolScriptPath := ForgeTools_GetToolScriptPath(toolName, systemConfig)
    toolIniPath := tool['ToolIniPath']
    toolConfig := LoadToolConfig(toolIniPath)

    InitializeLogBuffer(toolName, systemConfig, toolConfig)
    WriteLogDivider('CORE LAUNCH')
    WriteContextEntry('RequestedTool', toolName)
    WriteContextEntry('ToolScriptPath', toolScriptPath)
    WriteContextEntry('ToolIniPath', toolIniPath)

    if !FileExist(toolScriptPath) {
        WriteErrorEntry('Tool script was not found: ' toolScriptPath)
        logPath := WriteErrorLog()
        if !IsBlank(logPath) {
            ForgeGui_OpenPath(logPath)
        }
        MsgBox('Tool script not found:`n' toolScriptPath, systemConfig['AppName'], 'Iconx')
        return
    }

    q := Chr(34)

    launchCmd := q toolScriptPath q
        . ' --tool-name ' q toolName q
        . ' --system-ini ' q systemConfig['SystemIniPath'] q
        . ' --tool-ini ' q toolIniPath q

    WriteContextEntry('LaunchCommand', launchCmd)

    try {
        Run(launchCmd)
        WriteLogEntry('Tool launch command issued successfully.')
        DiscardLogBuffer()
    }
    catch as err {
        WriteErrorEntry('Tool launch failed.', err)
        logPath := WriteErrorLog()
        if !IsBlank(logPath) {
            ForgeGui_OpenPath(logPath)
        }
        MsgBox('Could not launch tool.`n`n' err.Message, systemConfig['AppName'], 'Iconx')
    }
}


; ----------------------------------------------------------
; Help
; ----------------------------------------------------------

ForgeTools_ShowHelp(systemConfig) {
    msg := systemConfig['AppName'] '`n'
        . 'Version ' systemConfig['Version'] '`n`n'
        . 'Commands:`n'
        . '  ForgeTools.ahk list`n'
        . '  ForgeTools.ahk action ToolName`n'
        . '  ForgeTools.ahk help`n`n'
        . 'Examples:`n'
        . '  ForgeTools.ahk list`n'
        . '  ForgeTools.ahk action TestTool'

    MsgBox(msg, systemConfig['AppName'], 'Iconi')
}


; ----------------------------------------------------------
; Fatal error handling
; ----------------------------------------------------------

ForgeTools_HandleFatalError(err) {
    try {
        systemConfig := LoadSystemConfig()
        InitializeLogBuffer('ForgeTools', systemConfig)
        WriteErrorEntry('Fatal error in ForgeTools.', err)
        logPath := WriteErrorLog()

        msg := 'A fatal error occurred in ForgeTools.`n`n'
            . err.Message

        if !IsBlank(logPath) {
            msg .= '`n`nLog: ' logPath
        }

        MsgBox(msg, 'Forge Tools', 'Iconx')
    }
    catch {
        MsgBox('A fatal error occurred in ForgeTools.`n`n' err.Message, 'Forge Tools', 'Iconx')
    }
}


; ----------------------------------------------------------
; Internal helpers
; ----------------------------------------------------------

ForgeTools_GetToolScriptPath(toolName, systemConfig) {
    toolsDir := systemConfig['ToolsDir']
    return toolsDir '\' toolName '\' toolName '.ahk'
}