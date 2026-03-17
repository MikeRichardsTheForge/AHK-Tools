#Requires AutoHotkey v2.0

; ==========================================================
; ForgeUtilities.ahk
; Shared generic utility functions for Forge tools
; ==========================================================
;
; Responsibilities
; - Path and directory helpers
; - Safe low-level file operations
; - Generic text and value helpers
; - Timestamp helpers
; - Temp and backup path builders
;
; Must NOT contain
; - INI parsing
; - Logging session logic
; - Editor integration
; - GUI construction
; - HTML-specific transformations
; - Pandoc execution
; ==========================================================


; ----------------------------------------------------------
; Path helpers
; ----------------------------------------------------------

ResolveRelativePath(baseDir, relativePath) {
    if IsBlank(relativePath) {
        return baseDir
    }

    if PathIsAbsolute(relativePath) {
        return relativePath
    }

    return CombinePath(baseDir, relativePath)
}

CombinePath(part1, part2) {
    if IsBlank(part1) {
        return part2
    }

    if IsBlank(part2) {
        return part1
    }

    left := RTrim(part1, '\')
    right := LTrim(part2, '\')

    return left '\' right
}

GetParentDir(path) {
    SplitPath(path, , &dir)
    return dir
}

PathIsAbsolute(path) {
    if IsBlank(path) {
        return false
    }

    if RegExMatch(path, 'i)^[A-Z]:\\') {
        return true
    }

    if SubStr(path, 1, 2) = '\\' {
        return true
    }

    return false
}


; ----------------------------------------------------------
; Directory helpers
; ----------------------------------------------------------

EnsureDirectoryExists(path) {
    if IsBlank(path) {
        return false
    }

    if DirExist(path) {
        return true
    }

    DirCreate(path)
    return DirExist(path) ? true : false
}

DirExistsSafe(path) {
    if IsBlank(path) {
        return false
    }

    return DirExist(path) ? true : false
}

CreateDirectoryTree(path) {
    return EnsureDirectoryExists(path)
}


; ----------------------------------------------------------
; File helpers
; ----------------------------------------------------------

FileExistsSafe(path) {
    if IsBlank(path) {
        return false
    }

    return FileExist(path) ? true : false
}

FileDeleteIfExists(path) {
    if IsBlank(path) {
        return false
    }

    if !FileExist(path) {
        return false
    }

    FileDelete(path)
    return true
}

FileCopySafe(source, target, overwrite := true) {
    if !FileExist(source) {
        throw Error('Source file not found: ' source)
    }

    targetDir := GetParentDir(target)
    if !IsBlank(targetDir) {
        EnsureDirectoryExists(targetDir)
    }

    FileCopy(source, target, overwrite)
    return target
}

FileMoveSafe(source, target, overwrite := true) {
    if !FileExist(source) {
        throw Error('Source file not found: ' source)
    }

    targetDir := GetParentDir(target)
    if !IsBlank(targetDir) {
        EnsureDirectoryExists(targetDir)
    }

    FileMove(source, target, overwrite)
    return target
}

FileReadSafe(path, encoding := 'UTF-8') {
    if !FileExist(path) {
        throw Error('File not found: ' path)
    }

    return FileRead(path, encoding)
}

FileWriteSafe(path, text, encoding := 'UTF-8') {
    targetDir := GetParentDir(path)
    if !IsBlank(targetDir) {
        EnsureDirectoryExists(targetDir)
    }

    if FileExist(path) {
        FileDelete(path)
    }

    FileAppend(text, path, encoding)
    return path
}

FileAppendSafe(path, text, encoding := 'UTF-8') {
    targetDir := GetParentDir(path)
    if !IsBlank(targetDir) {
        EnsureDirectoryExists(targetDir)
    }

    FileAppend(text, path, encoding)
    return path
}


; ----------------------------------------------------------
; Safe naming helpers
; ----------------------------------------------------------

SafeFileName(name) {
    if IsBlank(name) {
        return ''
    }

    return RegExReplace(name, '[\\/:*?<>|"]', '_')
}

SafeFolderName(name) {
    if IsBlank(name) {
        return ''
    }

    return RegExReplace(name, '[\\/:*?<>|"]', '_')
}


; ----------------------------------------------------------
; Text helpers
; ----------------------------------------------------------

NormaliseLineEndings(text) {
    text := StrReplace(text, '`r`n', '`n')
    text := StrReplace(text, '`r', '`n')
    return StrReplace(text, '`n', '`r`n')
}

IsBlank(value) {
    try {
        return Trim(String(value)) = ''
    }
    catch {
        return true
    }
}

TrimString(value) {
    try {
        return Trim(String(value))
    }
    catch {
        return ''
    }
}

TrimArrayValues(arr) {
    if !IsObject(arr) {
        return arr
    }

    out := []

    for _, item in arr {
        out.Push(TrimString(item))
    }

    return out
}


; ----------------------------------------------------------
; Date/time helpers
; ----------------------------------------------------------

GetDisplayTimestamp() {
    return FormatTime(, 'yyyy-MM-dd HH:mm:ss')
}

GetFileSafeTimestamp() {
    return FormatTime(, 'yyyy-MM-dd_HH-mm-ss')
}

GetDateStamp() {
    return FormatTime(, 'yyyy-MM-dd')
}


; ----------------------------------------------------------
; Generic value helpers
; ----------------------------------------------------------

ValueOrDefault(value, defaultValue) {
    return IsBlank(value) ? defaultValue : value
}

MapHasValue(mapObj, key, defaultValue := '') {
    if !IsObject(mapObj) {
        return defaultValue
    }

    if !mapObj.Has(key) {
        return defaultValue
    }

    value := mapObj[key]
    return IsBlank(value) ? defaultValue : value
}

ArrayContains(arr, needle) {
    if !IsObject(arr) {
        return false
    }

    for _, item in arr {
        if item = needle {
            return true
        }
    }

    return false
}


; ----------------------------------------------------------
; Temp and backup path helpers
; ----------------------------------------------------------

BuildTempFilePath(baseDir, prefix := 'forge', ext := 'tmp') {
    EnsureDirectoryExists(baseDir)

    safePrefix := SafeFileName(prefix)
    safeExt := SafeFileName(ext)

    if IsBlank(safePrefix) {
        safePrefix := 'forge'
    }

    if IsBlank(safeExt) {
        safeExt := 'tmp'
    }

    return CombinePath(baseDir, safePrefix '_' GetFileSafeTimestamp() '_' Random(1000, 9999) '.' safeExt)
}

BuildBackupFilePath(originalPath, suffix := 'backup') {
    if IsBlank(originalPath) {
        throw Error('Original path was blank.')
    }

    SplitPath(originalPath, &fileName, &dir, &ext, &nameNoExt)

    safeSuffix := SafeFileName(suffix)
    if IsBlank(safeSuffix) {
        safeSuffix := 'backup'
    }

    backupName := nameNoExt '_' safeSuffix '_' GetFileSafeTimestamp()

    if !IsBlank(ext) {
        backupName .= '.' ext
    }

    return CombinePath(dir, backupName)
}