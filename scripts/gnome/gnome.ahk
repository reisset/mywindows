; GNOME-style workspaces and keybinds on Windows' own virtual desktops.
; Installed by mywindows; edits here are overwritten by `update`.
#Requires AutoHotkey v2.0
#SingleInstance Force
; A_PriorKey needs the hook to see every key, not only hotkeys
InstallKeybdHook

; exceptions.txt: exe names that don't open maximized
Exceptions := Map()
Exceptions.CaseSense := false
try Loop Read A_ScriptDir "\exceptions.txt" {
    line := Trim(A_LoopReadLine)
    if line != "" && SubStr(line, 1, 1) != ";"
        Exceptions[line] := true
}

; Shell hook: Windows messages us for every new top-level window
DllCall("RegisterShellHookWindow", "ptr", A_ScriptHwnd)
OnMessage(DllCall("RegisterWindowMessage", "str", "SHELLHOOK"), OnShell)

; Win tap = Task View. The unassigned key vkE8 makes Windows think Win was used
; in a combo, so Start stays closed; real Win+key combos still work.
~LWin::Send "{Blind}{vkE8}"
; ~ here too: swallowing the release would leave LWin stuck down
~LWin up:: {
    if A_PriorKey = "LWin"
        Send "#{Tab}"
}

^!Left::Send "^#{Left}"

; Past the last workspace a new one is made, unless the last is still empty
^!Right:: {
    if !OnLastDesktop()
        Send "^#{Right}"
    else if HasAppWindow()
        Send "^#d"
}

; Only app windows: closing the desktop would open the shutdown dialog
#q:: {
    try {
        hwnd := WinGetID("A")
        if IsAppWindow(hwnd)
            WinClose(hwnd)
    }
}

; The registry lists the desktop IDs in order, 16 bytes (32 hex chars) each.
; Nothing is there until a second desktop has existed.
OnLastDesktop() {
    key := "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VirtualDesktops"
    ids := RegRead(key, "VirtualDesktopIDs", "")
    if ids = ""
        return true
    ; An unknown current desktop never matches, so Right just moves right
    return SubStr(ids, -32) = RegRead(key, "CurrentVirtualDesktop", "")
}

; Windows on other desktops are cloaked, so this only counts the current one
HasAppWindow() {
    for hwnd in WinGetList() {
        try {
            cloaked := 0
            ; 14 = DWMWA_CLOAKED
            DllCall("dwmapi\DwmGetWindowAttribute", "ptr", hwnd, "uint", 14, "uint*", &cloaked, "uint", 4)
            if !cloaked && IsAppWindow(hwnd)
                return true
        }
    }
    return false
}

; A window you'd see in the taskbar. try: windows can vanish between calls and
; elevated ones refuse access.
IsAppWindow(hwnd) {
    try {
        ; visible, not a tool window, titled, unowned (4 = GW_OWNER)
        if !(WinGetStyle(hwnd) & 0x10000000) || (WinGetExStyle(hwnd) & 0x80)
            return false
        if WinGetTitle(hwnd) = "" || DllCall("GetWindow", "ptr", hwnd, "uint", 4, "ptr")
            return false
        return !(WinGetClass(hwnd) ~= "^(Progman|WorkerW|Shell_TrayWnd|Shell_SecondaryTrayWnd)$")
    }
    return false
}

OnShell(wParam, hwnd, *) {
    ; 1 = HSHELL_WINDOWCREATED; the delay lets the window finish setting up
    if wParam = 1
        SetTimer(MaximizeNew.Bind(hwnd), -50)
}

MaximizeNew(hwnd) {
    try {
        if !IsAppWindow(hwnd) || WinGetClass(hwnd) = "#32770"
            return
        ; main windows only: maximize box and resizable, not always-on-top
        ; (picture-in-picture)
        style := WinGetStyle(hwnd)
        if !(style & 0x10000) || !(style & 0x40000) || (WinGetExStyle(hwnd) & 0x8)
            return
        ; a held button means a browser tab is being dragged out
        if WinGetMinMax(hwnd) != 0 || GetKeyState("LButton", "P")
            return
        if !Exceptions.Has(WinGetProcessName(hwnd))
            WinMaximize(hwnd)
    }
}
