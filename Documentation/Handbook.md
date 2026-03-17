
# The Forge

# Forge AutoHotkey Tool Developer Handbook

Version: 1.0
Generated: 2026

---

# 1. Purpose

This handbook explains exactly how to develop a **Forge-compliant AutoHotkey v2 tool**.

It is written for developers who may not have prior knowledge of the Forge automation ecosystem.

The handbook provides **specific implementation patterns** so that tools can be created safely and consistently.

All tools must comply with the **Forge Tool Design Specification**.

---

# 2. Directory Structure

All Forge tools must use the following structure.

```
ForgeTools
│
├─ ForgeTools.ahk
├─ ForgeTools.ini
│
├─ Core
│   ├─ ForgeUtilities.ahk
│   ├─ EditorFunctions.ahk
│   ├─ ConfigFunctions.ahk
│   └─ LoggingFunctions.ahk
│
├─ Assets
│   ├─ Background
│   │   └─ ForgeBackground.jpg
│   │
│   ├─ Branding
│   │   └─ ForgeLogo.png
│   │
│   └─ Icons
│       └─ ToolName.png
│
└─ Tools
    └─ ToolName
        ├─ ToolName.ahk
        ├─ ToolName.ini
        └─ README.txt
```

No tool may place files outside this structure.

---

# 3. Creating a New Tool

## Step 1 — Create Tool Folder

Example:

```
Tools/FootnoteCleaner
```

## Step 2 — Create Required Files

```
FootnoteCleaner.ahk
FootnoteCleaner.ini
README.txt
```

## Step 3 — Create Tool Icon

Create a transparent PNG icon.

Place it in:

```
Assets/Icons/FootnoteCleaner.png
```

---

# 4. Tool Script Header

Every tool script must begin with a standard header.

```
; --------------------------------------------------
; Forge Tool: Footnote Cleaner
; Version: 1.0
; Operational Mode: SelectionPreferred
; Author: The Forge
; --------------------------------------------------
```

This information appears in logs and simplifies support.

---

# 5. Loading Configuration

All configuration must be loaded from INI files.

System configuration:

```
ForgeTools.ini
```

Tool configuration:

```
ToolName.ini
```

Example pattern:

```
systemConfig := LoadSystemConfig()
toolConfig := LoadToolConfig("FootnoteCleaner.ini")
```

Never hard-code configuration values.

---

# 6. Detecting Supported Applications

Editor support is defined in **ForgeTools.ini**.

Example:

```
[Applications]

App1HumanReadableName=Visual Studio Code
App1MachineName=Code.exe

App2HumanReadableName=Visual Studio
App2MachineName=devenv.exe
```

Example detection logic:

```
activeApp := DetectSupportedApplication()

if (!activeApp)
{
    MsgBox("This tool cannot run in the current application.")
    ExitApp
}
```

---

# 7. Selection Handling

Behaviour depends on the operational mode.

## Selection-Required

```
text := GetSelectedText()

if (text = "")
{
    MsgBox("No text selected.")
    ExitApp
}
```

## Selection-Preferred

```
text := GetSelectedText()

if (text = "")
{
    SelectAll()
    text := GetSelectedText()
}
```

---

# 8. Applying Transformations

Tool scripts should only implement **transformation logic**.

Example:

```
originalText := GetSelectedText()

processedText := FixFootnotes(originalText)

ReplaceSelectionWithText(processedText)
```

Text retrieval and replacement must always use the shared editor functions.

---

# 9. Logging Framework

Logging begins when the tool starts.

Example:

```
InitializeLogBuffer()

WriteLogEntry("Tool started")
WriteLogEntry("Operational mode: SelectionPreferred")
```

If execution fails:

```
WriteErrorLog()
```

Successful runs discard the log buffer.

---

# 10. GUI Construction

Each GUI includes three visual assets:

* Background image (JPG)
* Forge logo (transparent PNG)
* Tool icon (transparent PNG)

Typography requirements:

```
Font: Montserrat Bold
Size: 39 pt
```

Placement:

```
Title: 15px below title bar, 15px from left
Icon: 15px below title bar, 95px from right
Logo: 15px from left, 50px from bottom
```

---

# 11. Footer Implementation

Every GUI must implement the standard footer.

```
Status: Ready

[ Run Tool ]   [ Open Log ]   [ Open Folder ]   [ Close ]
```

Buttons must be arranged **right-to-left** to preserve space for the Forge logo.

---

# 12. Grid System

All GUIs must follow the Forge grid.

```
1 grid unit = 15 px
```

Spacing rules:

```
Control spacing: 15px
Group spacing: 30px
```

Developers should align all controls to the grid.

---

# 13. Writing the Tool README

Each tool must include a README.

Minimum contents:

```
Tool Name
Purpose
Operational mode
Example usage
Configuration options
Troubleshooting
Contact
```

Example contact:

```
the.forge@defence.gov.au
```

---

# 14. Testing Procedure

Before release perform the following tests.

1. Run tool with text selected
2. Run tool with no selection
3. Run tool with unsupported application active
4. Trigger error to confirm log creation
5. Verify icon placement
6. Verify footer buttons
7. Confirm grid alignment

---

# 15. Deployment

To deploy a tool:

1. Place tool folder inside `Tools`
2. Add tool icon to `Assets/Icons`
3. Confirm configuration loads
4. Update documentation if necessary

The tool will then function within the Forge tool ecosystem.

---

# Final Principle

A Forge tool must be usable by **non-technical staff**.

Users must be able to:

1. Launch the tool
2. Understand what it will modify
3. Run the tool safely
4. Access diagnostic logs if something fails

If a user cannot do this without training, the tool design is not compliant with the Forge standard.
