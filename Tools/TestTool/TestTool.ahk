#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; TestTool.ahk
; Framework validation tool for Forge
; ==========================================================

#Include %A_ScriptDir%\..\..\Core\ForgeUtilities.ahk
#Include %A_ScriptDir%\..\..\Core\ConfigFunctions.ahk
#Include %A_ScriptDir%\..\..\Core\LoggingFunctions.ahk
#Include %A_ScriptDir%\..\..\Core\EditorFunctions.ahk
#Include %A_ScriptDir%\..\..\Core\GuiFunctions.ahk

global g_TestTool := Map()

TestTool_Main()

TestTool_Main() {
    global g_TestTool

    try {
        launch := TestTool_ParseArgs()

        systemConfig := LoadSystemConfig()

        toolIniPath := launch["ToolIniPath"]
        if IsBlank(toolIniPath) {
            toolIniPath := A_ScriptDir "\TestTool.ini"
        }

        toolConfig := LoadToolConfig(toolIniPath)

        g_TestTool["SystemConfig"] := systemConfig
        g_TestTool["ToolConfig"] := toolConfig
        g_TestTool["ToolIniPath"] := toolIniPath
        g_TestTool["ToolName"] := !IsBlank(MapHasValue(toolConfig, "ToolName", "")) ? toolConfig["ToolName"] : "TestTool"

        InitializeLogBuffer(g_TestTool["ToolName"], systemConfig, toolConfig)
        WriteLogDivider("TEST TOOL START")
        WriteContextEntry("ToolIniPath", toolIniPath)

        guiObj := TestTool_BuildGui()
        g_TestTool["Gui"] := guiObj

        ForgeGui_Show(guiObj)
    }
    catch as err {
        TestTool_HandleFatalError(err)
    }
}

TestTool_BuildGui() {
    global g_TestTool

    iconPath := A_ScriptDir "\TestToolIcon.png"
    if !FileExist(iconPath) {
        iconPath := ""
    }

    guiObj := ForgeGui_CreateWindow("Test Tool", iconPath)

    controls := ForgeGui_AddStandardSourceTargetBlock(guiObj, 105)

    ; Optional footer button: Open Folder
    openFolderBtn := ForgeGui_AddOptionalFooterButton(
        guiObj,
        "FooterOpenFolder",
        "Open Folder",
        TestTool_OnOpenFolderClick,
        110
    )
    openFolderBtn.Enabled := false

    ; Bind Run and Open Log
    runBtn := ForgeGui_GetControl(guiObj, "FooterRun")
    logBtn := ForgeGui_GetControl(guiObj, "FooterOpenLog")

    if IsObject(runBtn) {
        runBtn.OnEvent("Click", TestTool_OnRunClick)
    }

    if IsObject(logBtn) {
        logBtn.OnEvent("Click", TestTool_OnOpenLogClick)
    }

    ; Add a small notes field for testing multiline controls
    bounds := ForgeGui_GetContentBounds(guiObj)
    y := ForgeGui_GetNextY(guiObj)

    ForgeGui_AddLabel(guiObj, "Notes", bounds["Left"], y, 120)
    notesEdit := ForgeGui_AddMultilineEdit(guiObj, bounds["Left"] + 135, y, bounds["Width"] - 135, 180, "This is a framework test tool.")
    guiObj.__ForgeState["Controls"]["NotesEdit"] := notesEdit

    ForgeGui_SetNextY(guiObj, y + 200)
    ForgeGui_SetStatus(guiObj, "Ready")

    return guiObj
}

TestTool_OnRunClick(*) {
    global g_TestTool

    guiObj := g_TestTool["Gui"]

    try {
        ForgeGui_SetStatus(guiObj, "Running test...")
        WriteLogDivider("RUN CLICK")
        WriteLogEntry("Run button pressed.")

        sourceEdit := ForgeGui_GetControl(guiObj, "SourceEdit")
        targetFolderEdit := ForgeGui_GetControl(guiObj, "TargetFolderEdit")
        targetFileEdit := ForgeGui_GetControl(guiObj, "TargetFileEdit")
        notesEdit := ForgeGui_GetControl(guiObj, "NotesEdit")

        sourcePath := IsObject(sourceEdit) ? TrimString(sourceEdit.Value) : ""
        targetFolder := IsObject(targetFolderEdit) ? TrimString(targetFolderEdit.Value) : ""
        targetFileName := IsObject(targetFileEdit) ? TrimString(targetFileEdit.Value) : ""
        notesText := IsObject(notesEdit) ? notesEdit.Value : ""

        if IsBlank(sourcePath) {
            throw Error("No source file has been selected.")
        }

        if !FileExist(sourcePath) {
            throw Error("The selected source file does not exist: " sourcePath)
        }

        if IsBlank(targetFolder) {
            throw Error("No target folder has been selected.")
        }

        EnsureDirectoryExists(targetFolder)

        if IsBlank(targetFileName) {
            SplitPath(sourcePath, &sourceFileName, , &sourceExt, &sourceNameNoExt)
            targetFileName := sourceNameNoExt "_test_output.txt"
            if IsObject(targetFileEdit) {
                targetFileEdit.Value := targetFileName
            }
        }

        outputPath := CombinePath(targetFolder, targetFileName)

        WriteContextEntry("SourcePath", sourcePath)
        WriteContextEntry("TargetFolder", targetFolder)
        WriteContextEntry("TargetFileName", targetFileName)
        WriteContextEntry("OutputPath", outputPath)

        sourceContent := FileReadSafe(sourcePath, "UTF-8")

        outputText := ""
        outputText .= "Forge Test Tool Output`r`n"
        outputText .= "======================`r`n`r`n"
        outputText .= "Created: " GetDisplayTimestamp() "`r`n"
        outputText .= "Source file: " sourcePath "`r`n"
        outputText .= "Target folder: " targetFolder "`r`n"
        outputText .= "Target filename: " targetFileName "`r`n`r`n"
        outputText .= "Notes:`r`n"
        outputText .= notesText "`r`n`r`n"
        outputText .= "Source preview (first 500 characters):`r`n"
        outputText .= "--------------------------------------`r`n"
        outputText .= SubStr(sourceContent, 1, 500)

        FileWriteSafe(outputPath, outputText, "UTF-8")

        g_TestTool["OutputPath"] := outputPath
        g_TestTool["TargetFolderPath"] := targetFolder

        guiObj.__ForgeState["OutputPath"] := outputPath
        guiObj.__ForgeState["TargetFolderPath"] := targetFolder

        ForgeGui_EnableOptionalFolderButton(guiObj, targetFolder)
        ForgeGui_SetStatus(guiObj, "Test completed successfully")

        WriteLogEntry("Output written successfully.")
        WriteContextEntry("OutputPath", outputPath)

        ; Persist successful test logs if configured by ini
        DiscardLogBuffer()
    }
    catch as err {
        WriteErrorEntry("Test run failed.", err)
        logPath := WriteErrorLog()

        g_TestTool["LogPath"] := logPath
        guiObj.__ForgeState["LogPath"] := logPath

        ForgeGui_EnableLogButton(guiObj, logPath)
        ForgeGui_SetStatus(guiObj, "Test failed")

        MsgBox("The test run failed.`n`n" err.Message, "Test Tool", "Iconx")
    }
}

TestTool_OnOpenFolderClick(*) {
    global g_TestTool

    guiObj := g_TestTool["Gui"]
    ForgeGui_OpenTargetFolder(guiObj)
}

TestTool_OnOpenLogClick(*) {
    global g_TestTool

    if g_TestTool.Has("LogPath") && !IsBlank(g_TestTool["LogPath"]) && FileExist(g_TestTool["LogPath"]) {
        ForgeGui_OpenPath(g_TestTool["LogPath"])
    }
}

TestTool_HandleFatalError(err) {
    global g_TestTool

    try {
        if g_TestTool.Has("SystemConfig") && g_TestTool.Has("ToolConfig") {
            WriteErrorEntry("Fatal error in TestTool.", err)
            logPath := WriteErrorLog()

            if g_TestTool.Has("Gui") && IsObject(g_TestTool["Gui"]) {
                g_TestTool["Gui"].__ForgeState["LogPath"] := logPath
                ForgeGui_EnableLogButton(g_TestTool["Gui"], logPath)
                ForgeGui_SetStatus(g_TestTool["Gui"], "Fatal error")
            }
        }
    }
    catch {
        ; best effort only
    }

    MsgBox("A fatal error occurred in Test Tool.`n`n" err.Message, "Test Tool", "Iconx")
}

TestTool_ParseArgs() {
    result := Map()
    result["ToolName"] := ""
    result["SystemIniPath"] := ""
    result["ToolIniPath"] := ""

    i := 1
    while i <= A_Args.Length {
        key := A_Args[i]

        if i = A_Args.Length {
            break
        }

        value := A_Args[i + 1]

        switch key {
            case "--tool-name":
                result["ToolName"] := value
            case "--system-ini":
                result["SystemIniPath"] := value
            case "--tool-ini":
                result["ToolIniPath"] := value
        }

        i += 2
    }

    return result
}