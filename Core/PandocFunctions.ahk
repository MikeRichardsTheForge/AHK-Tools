#Requires AutoHotkey v2.0

; ==========================================================
; PandocFunctions.ahk
; Shared Forge Pandoc integration library
; ==========================================================
;
; Responsibilities
; - Validate Pandoc availability on PATH
; - Convert DOCX to HTML
; - Convert Markdown to DOCX
; - Support future batch conversion workflows
; - Open generated files in a text editor rather than a browser
;
; Dependencies
; - ForgeUtilities.ahk
;   CombinePath()
;   EnsureDirectoryExists()
;   FileDeleteIfExists()
;   FileExistsSafe()
;   IsBlank()
; ==========================================================

Pandoc_IsAvailable() {
    return Pandoc_CommandExists('pandoc')
}

Pandoc_ConvertDocxToHtml(sourceFile, outputFile, standaloneHtml := false, extractMedia := true, forceUtf8Charset := true, mediaFolder := '') {
    result := Pandoc_CreateResult()

    if IsBlank(sourceFile) {
        result['Message'] := 'No source DOCX file was supplied.'
        return result
    }

    if !FileExist(sourceFile) {
        result['Message'] := 'Source DOCX file not found: ' sourceFile
        return result
    }

    if IsBlank(outputFile) {
        result['Message'] := 'No output HTML file was supplied.'
        return result
    }

    outputDir := GetParentDir(outputFile)
    if !IsBlank(outputDir) {
        EnsureDirectoryExists(outputDir)
    }

    if extractMedia {
        if IsBlank(mediaFolder) {
            mediaFolder := CombinePath(outputDir, 'Media')
        }
        if !IsBlank(mediaFolder) {
            EnsureDirectoryExists(mediaFolder)
        }
    }
    else {
        mediaFolder := ''
    }

    command := 'pandoc ' . Pandoc_Quote(sourceFile) . ' -f docx -t html5 '

    if standaloneHtml {
        command .= '-s '
    }

    if extractMedia {
        command .= '--extract-media=' Pandoc_Quote(mediaFolder) ' '
    }

    if forceUtf8Charset && standaloneHtml {
        command .= '--metadata charset=UTF-8 '
    }

    command .= '-o ' Pandoc_Quote(outputFile)

    runResult := Pandoc_RunCommand(command)

    result['Command'] := command
    result['StdOut'] := runResult['StdOut']
    result['StdErr'] := runResult['StdErr']
    result['ExitCode'] := runResult['ExitCode']
    result['OutputFile'] := outputFile
    result['MediaFolder'] := mediaFolder

    if runResult['LaunchError'] != '' {
        result['Message'] := runResult['LaunchError']
        return result
    }

    if runResult['ExitCode'] != 0 {
        result['Message'] := !IsBlank(runResult['StdErr'])
            ? Trim(runResult['StdErr'])
            : 'Pandoc returned exit code ' runResult['ExitCode'] '.'
        return result
    }

    if !FileExist(outputFile) {
        result['Message'] := 'Pandoc reported success but the output HTML file was not created.'
        return result
    }

    result['Success'] := true
    result['Message'] := 'Conversion completed successfully.'
    return result
}

Pandoc_ConvertMarkdownToDocx(sourceFile, outputFile, referenceDocx := '') {
    result := Pandoc_CreateResult()

    if IsBlank(sourceFile) {
        result['Message'] := 'No source Markdown file was supplied.'
        return result
    }

    if !FileExist(sourceFile) {
        result['Message'] := 'Source Markdown file not found: ' sourceFile
        return result
    }

    if IsBlank(outputFile) {
        result['Message'] := 'No output DOCX file was supplied.'
        return result
    }

    outputDir := GetParentDir(outputFile)
    if !IsBlank(outputDir) {
        EnsureDirectoryExists(outputDir)
    }

    command := 'pandoc '
        . Pandoc_Quote(sourceFile)
        . ' -f markdown -t docx '

    if !IsBlank(referenceDocx) {
        command .= '--reference-doc=' Pandoc_Quote(referenceDocx) ' '
    }

    command .= '-o ' Pandoc_Quote(outputFile)

    runResult := Pandoc_RunCommand(command)

    result['Command'] := command
    result['StdOut'] := runResult['StdOut']
    result['StdErr'] := runResult['StdErr']
    result['ExitCode'] := runResult['ExitCode']
    result['OutputFile'] := outputFile

    if runResult['LaunchError'] != '' {
        result['Message'] := runResult['LaunchError']
        return result
    }

    if runResult['ExitCode'] != 0 {
        result['Message'] := !IsBlank(runResult['StdErr'])
            ? Trim(runResult['StdErr'])
            : 'Pandoc returned exit code ' runResult['ExitCode'] '.'
        return result
    }

    if !FileExist(outputFile) {
        result['Message'] := 'Pandoc reported success but the output DOCX file was not created.'
        return result
    }

    result['Success'] := true
    result['Message'] := 'Conversion completed successfully.'
    return result
}

Pandoc_ConvertMarkdownFilesToDocx(fileList, targetFolder, referenceDocx := '') {
    results := []

    if !IsObject(fileList) {
        return results
    }

    EnsureDirectoryExists(targetFolder)

    for _, sourceFile in fileList {
        SplitPath(sourceFile, , , , &nameNoExt)
        outputFile := CombinePath(targetFolder, nameNoExt '.docx')
        results.Push(Pandoc_ConvertMarkdownToDocx(sourceFile, outputFile, referenceDocx))
    }

    return results
}

Pandoc_OpenFileInPreferredEditor(filePath, systemConfig := '') {
    if IsBlank(filePath) || !FileExist(filePath) {
        return false
    }

    editorCommand := Pandoc_GetPreferredEditorCommand(systemConfig)

    if !IsBlank(editorCommand) {
        try {
            Run(editorCommand ' ' Pandoc_Quote(filePath))
            return true
        }
    }

    try {
        Run('notepad.exe ' Pandoc_Quote(filePath))
        return true
    }
    catch {
        return false
    }
}

Pandoc_GetPreferredEditorCommand(systemConfig := '') {
    ; Strong preference for VS Code when available because it opens HTML as text.
    if Pandoc_CommandExists('code') {
        return 'code'
    }

    if IsObject(systemConfig) && systemConfig.Has('Applications') {
        for _, app in systemConfig['Applications'] {
            if !IsObject(app) || !app.Has('MachineName') {
                continue
            }

            machineName := app['MachineName']
            if IsBlank(machineName) {
                continue
            }

            if StrLower(machineName) = 'code.exe' {
                return machineName
            }
        }

        for _, app in systemConfig['Applications'] {
            if !IsObject(app) || !app.Has('MachineName') {
                continue
            }

            machineName := app['MachineName']
            if IsBlank(machineName) {
                continue
            }

            if StrLower(machineName) = 'devenv.exe' {
                return machineName
            }
        }
    }

    if Pandoc_CommandExists('Code.exe') {
        return 'Code.exe'
    }

    if Pandoc_CommandExists('devenv.exe') {
        return 'devenv.exe'
    }

    return ''
}

Pandoc_CommandExists(commandName) {
    if IsBlank(commandName) {
        return false
    }

    tempOut := CombinePath(A_Temp, 'forge_pandoc_where_' A_TickCount '.txt')
    shellCmd := A_ComSpec ' /c where ' commandName ' 1>' Pandoc_Quote(tempOut) ' 2>nul'

    try {
        exitCode := RunWait(shellCmd, , 'Hide')
    }
    catch {
        FileDeleteIfExists(tempOut)
        return false
    }

    FileDeleteIfExists(tempOut)
    return exitCode = 0
}

Pandoc_RunCommand(commandText) {
    result := Map()
    result['ExitCode'] := -1
    result['StdOut'] := ''
    result['StdErr'] := ''
    result['LaunchError'] := ''

    if !Pandoc_IsAvailable() {
        result['LaunchError'] := 'Pandoc could not be found on PATH.'
        return result
    }

    stdoutPath := CombinePath(A_Temp, 'forge_pandoc_stdout_' A_TickCount '.txt')
    stderrPath := CombinePath(A_Temp, 'forge_pandoc_stderr_' A_TickCount '.txt')
    shellCmd := A_ComSpec ' /c ' commandText ' 1>' Pandoc_Quote(stdoutPath) ' 2>' Pandoc_Quote(stderrPath)

    try {
        result['ExitCode'] := RunWait(shellCmd, , 'Hide')
    }
    catch as err {
        result['LaunchError'] := 'Failed to launch Pandoc. ' err.Message
        FileDeleteIfExists(stdoutPath)
        FileDeleteIfExists(stderrPath)
        return result
    }

    if FileExist(stdoutPath) {
        try result['StdOut'] := FileRead(stdoutPath, 'UTF-8')
        catch {
            try result['StdOut'] := FileRead(stdoutPath)
        }
    }

    if FileExist(stderrPath) {
        try result['StdErr'] := FileRead(stderrPath, 'UTF-8')
        catch {
            try result['StdErr'] := FileRead(stderrPath)
        }
    }

    FileDeleteIfExists(stdoutPath)
    FileDeleteIfExists(stderrPath)
    return result
}

Pandoc_CreateResult() {
    result := Map()
    result['Success'] := false
    result['Message'] := ''
    result['Command'] := ''
    result['StdOut'] := ''
    result['StdErr'] := ''
    result['ExitCode'] := -1
    result['OutputFile'] := ''
    result['MediaFolder'] := ''
    return result
}

Pandoc_Quote(value) {
    return '"' value '"'
}
