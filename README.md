# Premiere color wheel

An AutoHotkey script that lets your mouse wheels drive the controls in Premiere's Color Mode, which normally need click-dragging. The vertical wheel sets a control's primary value, the thumb wheel its secondary value.

## What's in the folder

- `Premiere color wheel.ahk`: the script.
- `README.md`: this guide.
- `Premiere color wheel guide.pdf`: this guide as a PDF.

## System requirements

- Windows 10 or 11.
- Adobe Premiere 2027 (v27): the version with Color Mode and the Import / Edit / Color / Export mode switcher at the top of the window.
- A Logitech MX Master series mouse with a thumb (horizontal) wheel, and Logi Options+.
- AutoHotkey v2.

Other mice: the vertical wheel works with any mouse. The left/right drag needs a horizontal wheel or a wheel that tilts sideways.

## Installation

1. **Install AutoHotkey v2.** Download it only from the official site, https://www.autohotkey.com/ (free and open source). Choose v2, not v1.
2. **Set the thumb wheel in Logi Options+.** Horizontal scroll is the thumb wheel's default. If you have given it a different action for Premiere (zoom, tab switching and so on), set it back to plain horizontal scroll for Premiere, so the script receives it.
3. **Place and run the script.** Put `Premiere color wheel.ahk` in a folder of your choice and double-click it. A green "H" icon appears in the system tray. To stop the script, right-click that icon and choose Exit.
4. **Optional: start it with Windows.** Press Windows+R, type `shell:startup` and press Enter. In the folder that opens, add a shortcut to the script (right-click the script, Show more options > Create shortcut, then move the shortcut there).

## Recommended Premiere settings

These Color Control Options work well with the script:

| Option | Setting |
|---|---|
| Sensitivity | 100 |
| Horizontal sensitivity | 100 |
| Lock to angle or axis | Shift |
| Directional stability | 1 |
| Sensitivity modifier | Alt |
| Sensitivity multiplier | 100 |
| Nudge | -100 |
| Shift Nudge | 300% |

## How to use it

1. In Color Mode, hover the pointer over a color control.
2. Press **Caps Lock** to grab it. The script holds the mouse button down on the control, and a small blue ↻ badge appears up and left of the pointer.
3. Turn the **vertical wheel** to change the primary value (as if dragging up and down).
4. Turn the **thumb wheel** to change the secondary value (as if dragging left and right).
5. Hold **Ctrl** while turning either wheel for fine steps.
6. Press **Caps Lock** again, click, or press **Esc** to let go. The pointer returns to where you grabbed.

Good to know:

- One grab is one continuous drag, like holding the button by hand, so Premiere's Color HUD stays steady and the whole grab is one undo step.
- Caps Lock never turns on capitals in Color Mode. If you need real Caps Lock there, press **Shift+Caps Lock**.
- Outside Color Mode, and in other apps, Caps Lock and the wheels work as normal.

## Caveats

- **Color Mode detection.** The script knows Premiere is in Color Mode by reading the mode switcher at the top of the main window: only the active tab's label is bright, and it checks that the bright label sits where "Color" sits. Your panel layout doesn't matter. The positions (`COLOR_X` 284, `COLOR_W` 91) were measured at 200% Windows scaling and adjust to other Windows scaling settings. A different Premiere UI scale, a different language (a translated "Color" label has a different width) or a Premiere update may need recalibrating: see below.
- **Grab only over a color control.** Caps Lock presses the mouse button wherever the pointer is. Over anything other than a color control, it acts like a click or drag there (a button, a clip, the playhead). Undo with Ctrl+Z as usual.
- **Moving the mouse while holding also drags the value**, as it would by hand. Keep the mouse still while you use the wheels.
- **Screen edges.** If the pointer reaches the edge of the screen, the script lets go, puts the pointer back on the control and grabs again. You'll see the HUD blink briefly, and that adds an extra undo step.
- **Automatic let-go.** The script lets go by itself if Premiere leaves Color Mode or another app comes to the front. It checks once a second.
- **Caps Lock** is taken over only while Premiere is in front and in Color Mode.
- Not affiliated with Adobe or Logitech. Use at your own risk.

## Settings

Open the script in a text editor (Notepad is fine). The settings are at the top. After changing one, save, then right-click the tray icon and choose Reload Script.

| Setting | Default | What it does |
|---|---|---|
| `PX_PER_TICK` | 6 | Pixels dragged per wheel click. Higher = faster changes. |
| `FINE_DIVISOR` | 4 | With Ctrl held, the step is `PX_PER_TICK` divided by this (at least 1 pixel). |
| `INVERT_V` | false | `true` reverses the vertical wheel. |
| `INVERT_H` | false | `true` reverses the thumb wheel. |
| `SHOW_BADGE` | true | `false` hides the blue badge. |
| `BADGE_GLYPH` | ↻ | The symbol on the badge. |
| `BADGE_SIZE` | 20 | Badge diameter at 100% Windows scaling. |
| `BADGE_GAP` | 6 | Gap between the pointer and the badge. |
| `BADGE_BG`, `BADGE_FG` | 2D8CEB, FFFFFF | Badge background and symbol colors (hex). |

## Recalibrating Color Mode detection

If Caps Lock does nothing in Color Mode (or grabs in another mode), measure your own header:

1. Open the script in a text editor, change `DEBUG := false` to `DEBUG := true`, save, and reload the script from the tray icon.
2. In Premiere, switch to Color Mode. Press Caps Lock once with the pointer anywhere in Premiere, then Esc if it grabs.
3. Open `debug.log`, in the same folder as the script. Find the last line that reads `bright box: x=… w=…`.
4. Put the x value into `COLOR_X` and the w value into `COLOR_W`.
5. Check: switch to Edit, press Caps Lock, and look at the new `bright box` line. Its numbers should be clearly different (in English at default scale, Edit reads about x=217 w=72). If they are within about 20 of x and 15 of w, the script can't tell the modes apart reliably.
6. Set `DEBUG` back to `false`, save, reload, and delete `debug.log`.

If the log says `bright box: none`, the active label is dimmer than the script expects: lower `BRIGHT` (for example to 160) and try again. If the mode switcher sits lower or further right than usual (a large Premiere UI scale), raise `SCAN_Y1` and `SCAN_X1`. All these numbers are in 200%-scaling pixels whatever your Windows scaling; the script converts them.
