#Requires AutoHotkey v2.0
#SingleInstance Force

ForgeRoot := A_ScriptDir '\..'
ForgeToolsPath := ForgeRoot '\ForgeTools.ahk'

if !FileExist(ForgeToolsPath) {
    MsgBox("ForgeTools.ahk not found at:`n" ForgeToolsPath, "Launcher", "Iconx")
    ExitApp
}

Run('"' ForgeToolsPath '" action StripHeaderAttributes')
ExitApp