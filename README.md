# Wallpaper Toggle

A small Windows app, written in PowerShell, that switches your desktop between a single picture and a slideshow. Use a global hotkey (Ctrl + Alt + W by default, easily changed in the settings window), the tray icon or the Toggle now button.

## Requirements

- Windows 10 or 11
- Windows PowerShell (`powershell.exe`, built into Windows)

## Install

1. Save the script as `ToggleWallpaper.ps1` in a permanent place, such as `C:\Scripts`.
2. Make sure the name doesn't end in `.ps1.txt`.

## Run

Press **Win + R**, paste this line and press Enter:

```
conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "C:\Scripts\ToggleWallpaper.ps1"
```

This opens the settings window without a console window. Change the path if you saved the script elsewhere. To start it with a double-click later, create a desktop shortcut using the same line.

To see error messages while troubleshooting, run this in PowerShell instead, and keep that window open:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -STA -File "C:\Scripts\ToggleWallpaper.ps1"
```

`-ExecutionPolicy Bypass` applies to this run only. A work or school policy can still block the script.

## First-time setup

1. **Picture:** click **Choose...** and pick a JPG, PNG or BMP file.
2. **Folder:** click **Choose...** and pick the folder of slideshow images.
3. **Minutes:** set how often the slideshow changes (1 to 1440, default 10). A new value applies the next time you switch to the slideshow.
4. **Hotkey:** to change it, click **Change** and press your new keys. Press **Esc** to cancel. Ctrl, Alt and Shift combinations work; the Windows key can't be used as a modifier. Avoid a single letter, because it would be captured in every app.
5. **Run when Windows starts:** tick this to have the app start in the tray when you sign in.

Settings save automatically.

## Daily use

- **Switch wallpaper:** press the hotkey, click **Toggle now**, or right-click the tray icon and choose **Toggle now**.
- **Close the window:** the app keeps running in the tray.
- **Reopen settings:** double-click the tray icon, or right-click it and choose **Settings**.
- **Quit:** right-click the tray icon and choose **Exit**.

The tray icon is the generic Windows application icon. It may be hidden under the **^** arrow on the taskbar.

## Troubleshooting

| Problem | What to try |
|---|---|
| "Already running" | Open the app from the tray icon. |
| Hotkey is in use | Click **Change** and pick different keys. |
| "Choose a picture first" or "Choose a slideshow folder first" | Select it again. The saved file or folder may have been moved. |
| Doesn't start with Windows after moving the script | Run it from the new location, then untick and tick **Run when Windows starts**. |

## Uninstall

1. Untick **Run when Windows starts**.
2. Choose **Exit** from the tray menu.
3. Delete the script and the settings folder, `%APPDATA%\WallpaperToggle`.

## Development Note

AI-assisted development. The code was reviewed and tested by the author.

---

<p align="center">
  <a href="https://github.com/arrianmunsod">
    <strong>← BACK TO ARRIAN'S GITHUB PROFILE</strong>
  </a>
  <br>
  <sub>Explore more projects, scripts, and technical documentation.</sub>
</p>
