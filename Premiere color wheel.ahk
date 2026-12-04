; Premiere color wheel: mouse wheels drive Premiere 2027 (v27) Color Mode controls.
; AutoHotkey v2. Made for a Logitech MX Master series mouse (vertical wheel plus
; thumb wheel). See README.md for setup, use and recalibration.
;
; Only applies while Premiere is in front AND in Color Mode. Anywhere else
; (other apps, other Premiere modes) Caps Lock and the wheels are normal.
;
;   Hover a color control, then:
;   Caps Lock         grab: holds the mouse button down on the control (blue
;                     badge shows). Caps Lock again lets go. No capitals.
;   Vertical wheel    while holding: drag up/down    (primary value)
;   Thumb wheel       while holding: drag left/right (secondary value); set it
;                     to plain horizontal scroll for Premiere in Logi Options+
;   Ctrl + wheel      fine steps
;   Click or Esc      also lets go
;   Shift+Caps Lock   real Caps Lock, if ever needed in Color Mode
;
; One grab = one continuous drag, like holding the button by hand, so
; Premiere's Color HUD stays steady and the whole grab is one undo step. Moving
; the mouse while holding also drags the value (as it would by hand). On
; letting go the pointer returns to where the grab started.
; If the pointer reaches a screen edge, the script lets go, puts the pointer
; back on the control and grabs again (one brief HUD blink, one extra undo).
; It lets go by itself if Premiere leaves Color Mode or another app comes in
; front.
;
; Color Mode detection: reads Premiere's mode switcher (Import / Edit / Color /
; Export) at the top of the main window, not the workspace, so panel layouts
; don't matter. Only the active tab's label is bright; when "Color v" is the
; bright one, Premiere is in Color Mode. The window is read with PrintWindow,
; so it works even when covered. Positions are Premiere's own header positions
; at 200% Windows scaling; they scale with Windows scaling. If your setup
; differs (Premiere UI scale, language, a Premiere update): set DEBUG := true,
; switch to Color Mode, press Caps Lock, and read the "bright box" line in
; debug.log to get your COLOR_X / COLOR_W (steps in README.md).

#Requires AutoHotkey v2.0
#SingleInstance Force
CoordMode "Mouse", "Screen"

; ---- Tuning ----------------------------------------------------------------
PX_PER_TICK := 6      ; pixels per wheel tick
FINE_DIVISOR := 4     ; Ctrl held: PX_PER_TICK / FINE_DIVISOR (min 1 px)
INVERT_V := false     ; true: wheel up drags down
INVERT_H := false     ; true: thumb wheel right drags left
CHECK_MS := 1000      ; how often Color Mode is re-checked while holding

SHOW_BADGE := true    ; blue badge while holding
BADGE_GLYPH := "↻"    ; indicator symbol (circular arrow)
BADGE_SIZE := 20      ; badge diameter at 100% scaling (doubles at 200%)
BADGE_GAP := 6        ; gap between pointer and badge (up and left of the pointer,
                      ; clear of Premiere's tool hints, which appear below-right)
BADGE_BG := "2D8CEB", BADGE_FG := "FFFFFF"

; Mode tab geometry, client pixels at 200% scaling (measured on Premiere 27.0,
; English UI, default UI scale)
COLOR_X := 284        ; left edge of the bright "Color v" label
COLOR_W := 91         ; its width
SCAN_Y0 := 20, SCAN_Y1 := 55, SCAN_X1 := 700   ; header area scanned
BRIGHT := 185         ; 0-255 gray level that counts as the active (bright) label

DEBUG := false        ; log events to debug.log beside this script
Log(msg) {
    if DEBUG
        FileAppend FormatTime(, "HH:mm:ss") "." A_MSec " " msg "`n", A_ScriptDir "\debug.log", "UTF-8"
}

GroupAdd "Prem", "ahk_exe Adobe Premiere Pro.exe"
GroupAdd "Prem", "ahk_exe Adobe Premiere.exe"   ; in case the exe is renamed

; ---- State -----------------------------------------------------------------
global Holding := false
global StartX := 0, StartY := 0

A_IconTip := "Premiere color wheel (Caps Lock in Premiere Color Mode)"

IsColourMode() {
    if !WinActive("ahk_group Prem")
        return false
    hwnd := WinExist("Adobe Premiere ahk_group Prem")   ; main window (has the title)
    if !hwnd
        return false
    s := A_ScreenDPI / 192
    WinGetPos &wx, &wy, , , hwnd
    WinGetClientPos &cx, &cy, , , hwnd
    ox := cx - wx, oy := cy - wy                  ; client origin inside the window
    bw := ox + Round(SCAN_X1 * s), bh := oy + Round(SCAN_Y1 * s) + 1
    hdc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
    bi := Buffer(40, 0)
    NumPut("uint", 40, bi, 0), NumPut("int", bw, bi, 4), NumPut("int", -bh, bi, 8)
    NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
    bits := 0
    hbm := DllCall("CreateDIBSection", "ptr", hdc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr")
    obm := DllCall("SelectObject", "ptr", hdc, "ptr", hbm, "ptr")
    DllCall("PrintWindow", "ptr", hwnd, "ptr", hdc, "uint", 2)   ; 2 = full content
    minx := 99999, maxx := -1, lim := BRIGHT * 3
    y := oy + Round(SCAN_Y0 * s)
    while y < bh {
        row := bits + y * bw * 4
        x := ox
        while x < bw {
            p := NumGet(row, x * 4, "uint")
            if ((p & 0xFF) + ((p >> 8) & 0xFF) + ((p >> 16) & 0xFF)) >= lim {
                minx := Min(minx, x), maxx := Max(maxx, x)
            }
            x += 1
        }
        y += 2
    }
    DllCall("SelectObject", "ptr", hdc, "ptr", obm)
    DllCall("DeleteObject", "ptr", hbm)
    DllCall("DeleteDC", "ptr", hdc)
    if maxx < 0 {
        Log("bright box: none")
        return false
    }
    bx := (minx - ox) / s, bwid := (maxx - minx + 1) / s
    Log("bright box: x=" Round(bx) " w=" Round(bwid))
    return Abs(bx - COLOR_X) <= 20 && Abs(bwid - COLOR_W) <= 15
}

; Round badge with the indicator symbol; clicks pass straight through it.
; Shown once when the grab starts and left still until it ends.
MakeBadge() {
    sz := Round(BADGE_SIZE * A_ScreenDPI / 96)
    g := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20 +E0x08000000")
    g.BackColor := BADGE_BG
    g.MarginX := 0, g.MarginY := 0
    g.SetFont("s" Round(BADGE_SIZE * 0.65) " c" BADGE_FG, "Segoe UI Symbol")
    ; The font sits the glyph low and right; nudge it back to the center.
    dx := -Round(sz * 0.025), dy := -Round(sz * 0.15)
    g.AddText("x" dx " y" dy " w" sz " h" sz " Center +0x200 BackgroundTrans", BADGE_GLYPH)
    g.Show("NA Hide w" sz " h" sz)
    WinSetRegion("0-0 w" sz " h" sz " E", g)
    return {gui: g, size: sz}
}
global Badge := MakeBadge()

ShowBadge() {
    if !SHOW_BADGE
        return
    gap := Round(BADGE_GAP * A_ScreenDPI / 96)
    Badge.gui.Show("NA x" (StartX - Badge.size - gap) " y" (StartY - Badge.size - gap))
}

; ---- Grab / let go -----------------------------------------------------------
StartHold() {
    global Holding, StartX, StartY
    MouseGetPos &StartX, &StartY
    ShowBadge()
    Click "Down"
    Holding := true
    SetTimer Recheck, CHECK_MS
    Log("grab at " StartX "," StartY)
}

EndHold(sendUp := true) {
    global Holding
    if !Holding
        return
    SetTimer Recheck, 0
    Holding := false
    if sendUp
        Click "Up"
    Sleep 15
    MouseMove StartX, StartY, 0
    Badge.gui.Hide()
    Log("let go")
}

; Pointer stuck at a screen edge: let go, return to the control, grab again.
Regrab() {
    Log("edge: regrab")
    Click "Up"
    Sleep 15
    MouseMove StartX, StartY, 0
    Sleep 15
    Click "Down"
}

; Let go if Premiere is no longer in front or has left Color Mode.
Recheck() {
    if Holding && !IsColourMode()
        EndHold()
}

Tick(dirX, dirY) {
    step := PX_PER_TICK
    if GetKeyState("Ctrl", "P")
        step := Max(1, Round(PX_PER_TICK / FINE_DIVISOR))
    MouseGetPos &bx, &by
    ; Relative move, so it still works if Premiere locks or hides the pointer.
    DllCall("mouse_event", "UInt", 0x0001, "Int", dirX * step, "Int", dirY * step, "UInt", 0, "UPtr", 0)
    MouseGetPos &ax, &ay
    if (dirX && ax = bx) || (dirY && ay = by)
        Regrab()
}

; ---- Hotkeys -----------------------------------------------------------------
#HotIf Holding || IsColourMode()
CapsLock:: Holding ? EndHold() : StartHold()
+CapsLock:: SetCapsLockState(GetKeyState("CapsLock", "T") ? "Off" : "On")

#HotIf Holding
*WheelUp::    Tick(0, INVERT_V ?  1 : -1)
*WheelDown::  Tick(0, INVERT_V ? -1 :  1)
*WheelRight:: Tick(INVERT_H ? -1 :  1, 0)
*WheelLeft::  Tick(INVERT_H ?  1 : -1, 0)
Esc:: EndHold()
*LButton:: EndHold()
#HotIf
