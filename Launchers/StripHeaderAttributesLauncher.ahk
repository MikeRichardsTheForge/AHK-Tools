#Requires AutoHotkey v2.0
#SingleInstance Force

launcherDir := A_ScriptDir
SplitPath(launcherDir, , &forgeRoot)

forgeToolsPath := forgeRoot '\Core\ForgeTools.ahk'

if !FileExist(forgeToolsPath) {
    MsgBox("ForgeTools.ahk not found at:`n" forgeToolsPath, "Launcher", "Iconx")
    ExitApp
}

Run('"' ForgeToolsPath '" action StripHeaderAttributes')
ExitApp