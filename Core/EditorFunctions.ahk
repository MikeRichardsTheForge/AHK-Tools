#Requires AutoHotkey v2.0

; ==========================================================
; EditorFunctions.ahk
; Shared Forge editor integration library
; ==========================================================
;
; Responsibilities
; - Detect supported host applications
; - Validate that a supported editor is active
; - Safely back up and restore the clipboard
; - Copy selected text from the active editor
; - Replace selected text or insert text at cursor
; - Provide standard editor-facing helper functions for tools
;
; Dependencies
; - ConfigFunctions.ahk
;   GetApplicationHumanName()
; - ForgeUtilities.ahk
;   IsBlank()
; ==========================================================


; ----------------------------------------------------------
; Application detection
; ----------------------------------------------------------

DetectSupportedApplication(systemConfig) {
    if !IsObject(systemConfig) {
        return ''
    }

    if !systemConfig.Has('Applications') {
        return ''
    }

    apps := systemConfig['Applications']
    if !IsObject(apps) {
        return ''
    }

    for _, app in apps {
        if !IsObject(app) {
            continue
        }

        if !app.Has('MachineName') {
            continue
        }

        machineName := app['MachineName']
        if IsBlank(machineName) {
            continue
        }

        if WinActive('ahk_exe ' machineName) {
            return machineName
        }
    }

    return ''
}

IsSupportedApplicationActive(systemConfig) {
    return DetectSupportedApplication(systemConfig) != ''
}

GetActiveApplicationMachineName(systemConfig) {
    return DetectSupportedApplication(systemConfig)
}

GetActiveApplicationHumanName(systemConfig) {
    machineName := GetActiveApplicationMachineName(systemConfig)

    if IsBlank(machineName) {
        return ''
    }

    return GetApplicationHumanName(machineName, systemConfig.Has('SystemIniPath') ? systemConfig['SystemIniPath'] : '')
}


; ----------------------------------------------------------
; Validation helpers
; ----------------------------------------------------------

RequireSupportedApplication(systemConfig) {
    if IsSupportedApplicationActive(systemConfig) {
        return true
    }

    MsgBox('No supported editor is currently active.', 'Forge Tools', 'Icon!')
    return false
}

RequireSelectedText(timeoutSeconds := 1) {
    text := GetSelectedText(timeoutSeconds)

    if IsBlank(text) {
        MsgBox('No selected text was detected.', 'Forge Tools', 'Icon!')
        return ''
    }

    return text
}


; ----------------------------------------------------------
; Clipboard safety
; ----------------------------------------------------------

BackupClipboard() {
    return ClipboardAll()
}

RestoreClipboard(savedClipboard) {
    A_Clipboard := savedClipboard
    Sleep(50)
    return true
}

ClearClipboard() {
    A_Clipboard := ''
    return true
}

CopySelectionToClipboard(timeoutSeconds := 1) {
    ClearClipboard()
    Send('^c')

    if !ClipWait(timeoutSeconds) {
        return false
    }

    return true
}

WaitForClipboardText(timeoutSeconds := 1) {
    return ClipWait(timeoutSeconds)
}


; ----------------------------------------------------------
; Selection and replacement
; ----------------------------------------------------------

GetSelectedText(timeoutSeconds := 1) {
    savedClipboard := BackupClipboard()

    try {
        if !CopySelectionToClipboard(timeoutSeconds) {
            RestoreClipboard(savedClipboard)
            return ''
        }

        text := A_Clipboard
        RestoreClipboard(savedClipboard)
        return text
    }
    catch {
        RestoreClipboard(savedClipboard)
        return ''
    }
}

ReplaceSelectionWithText(text, timeoutSeconds := 1) {
    savedClipboard := BackupClipboard()

    try {
        ; Confirm there is a real selection to replace
        if !CopySelectionToClipboard(timeoutSeconds) {
            RestoreClipboard(savedClipboard)
            return false
        }

        selectedText := A_Clipboard
        if IsBlank(selectedText) {
            RestoreClipboard(savedClipboard)
            return false
        }

        ; Load replacement text into clipboard
        A_Clipboard := text
        if !ClipWait(timeoutSeconds) {
            RestoreClipboard(savedClipboard)
            return false
        }

        ; Explicitly remove the selected text, then paste replacement
        Send('{Delete}')
        Sleep(50)
        Send('^v')
        Sleep(80)

        RestoreClipboard(savedClipboard)
        return true
    }
    catch {
        RestoreClipboard(savedClipboard)
        return false
    }
}

InsertTextAtCursor(text, timeoutSeconds := 1) {
    savedClipboard := BackupClipboard()

    try {
        A_Clipboard := text

        if !ClipWait(timeoutSeconds) {
            RestoreClipboard(savedClipboard)
            return false
        }

        Send('^v')
        Sleep(80)

        RestoreClipboard(savedClipboard)
        return true
    }
    catch {
        RestoreClipboard(savedClipboard)
        return false
    }
}

SelectAll() {
    Send('^a')
    Sleep(80)
    return true
}

SelectAllAndReplace(text, timeoutSeconds := 1) {
    SelectAll()
    return ReplaceSelectionWithText(text, timeoutSeconds)
}

GetAllText(timeoutSeconds := 1.5) {
    savedClipboard := BackupClipboard()

    try {
        SelectAll()
        Sleep(150)

        if !CopySelectionToClipboard(timeoutSeconds) {
            RestoreClipboard(savedClipboard)
            return ''
        }

        text := A_Clipboard
        RestoreClipboard(savedClipboard)
        return text
    }
    catch {
        RestoreClipboard(savedClipboard)
        return ''
    }
}

GetExplicitSelectionText(timeoutSeconds := 1.5, systemConfig := unset) {
    savedClipboard := BackupClipboard()

    try {
        ; First: copy whatever the editor thinks is "selected"
        if !CopySelectionToClipboard(timeoutSeconds) {
            RestoreClipboard(savedClipboard)
            return ''
        }

        selectedText := A_Clipboard

        ; If that is blank, there is definitely no selection
        if IsBlank(selectedText) {
            RestoreClipboard(savedClipboard)
            return ''
        }

        ; VS Code can copy the current line when nothing is explicitly selected.
        ; Detect that case only for VS Code and treat it as no selection.
        if IsSet(systemConfig) && IsObject(systemConfig) {
            activeApp := GetActiveApplicationMachineName(systemConfig)

            if (activeApp = 'Code.exe') {
                ; Preserve the first captured value
                implicitCopy := selectedText

                ; Now capture the current line explicitly via Ctrl+L then Ctrl+C
                ClearClipboard()
                Send('^l')
                Sleep(100)
                Send('^c')

                if !ClipWait(timeoutSeconds) {
                    RestoreClipboard(savedClipboard)
                    return implicitCopy
                }

                lineText := A_Clipboard

                ; Collapse the temporary line selection so we do not leave the editor selected
                Send('{Right}')
                Sleep(50)

                ; If the implicit copy equals the explicit current-line copy,
                ; assume there was no real selection.
                if (implicitCopy = lineText) {
                    RestoreClipboard(savedClipboard)
                    return ''
                }

                RestoreClipboard(savedClipboard)
                return implicitCopy
            }
        }

        RestoreClipboard(savedClipboard)
        return selectedText
    }
    catch {
        RestoreClipboard(savedClipboard)
        return ''
    }
}

; ----------------------------------------------------------
; Optional convenience helpers
; ----------------------------------------------------------

CanPasteToActiveApplication(systemConfig) {
    return IsSupportedApplicationActive(systemConfig)
}

GetSelectionLength(timeoutSeconds := 1) {
    text := GetSelectedText(timeoutSeconds)
    return StrLen(text)
}