param([switch]$Tray)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Windows.Forms;

[ComImport, Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"),
 InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IDesktopWallpaper {
    void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitor,
                      [MarshalAs(UnmanagedType.LPWStr)] string path);
    void GetWallpaper(); void GetMonitorDevicePathAt(); void GetMonitorDevicePathCount();
    void GetMonitorRECT(); void SetBackgroundColor(); void GetBackgroundColor();
    void SetPosition(); void GetPosition();
    void SetSlideshow(IntPtr items);
    void GetSlideshow();
    void SetSlideshowOptions(uint options, uint tickMs);
    void GetSlideshowOptions(); void AdvanceSlideshow();
    uint GetStatus();
}

public static class Wallpaper {
    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    static extern void SHCreateItemFromParsingName(string path, IntPtr bc, ref Guid iid, out IntPtr item);
    [DllImport("shell32.dll", PreserveSig = false)]
    static extern void SHCreateShellItemArrayFromShellItem(IntPtr item, ref Guid iid, out IntPtr array);

    static IDesktopWallpaper Create() {
        return (IDesktopWallpaper)Activator.CreateInstance(
            Type.GetTypeFromCLSID(new Guid("C2CF3110-460E-4fc1-B9D0-8A1C0C9CC4BD")));
    }
    public static bool IsSlideshow() { return (Create().GetStatus() & 2) != 0; }
    public static void SetPicture(string path) { Create().SetWallpaper(null, path); }
    public static void SetFolder(string folder, uint tickMs) {
        Guid itemId = new Guid("43826d1e-e718-42ee-bc55-a1e261c37bfe");
        Guid arrayId = new Guid("b63ea76d-1f85-456f-a19c-48159efa858b");
        IntPtr item, array;
        SHCreateItemFromParsingName(folder, IntPtr.Zero, ref itemId, out item);
        SHCreateShellItemArrayFromShellItem(item, ref arrayId, out array);
        IDesktopWallpaper w = Create();
        w.SetSlideshow(array);
        w.SetSlideshowOptions(0, tickMs);
        Marshal.Release(array);
        Marshal.Release(item);
    }
}

public class HotkeyForm : Form {
    [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr h, int id, uint mods, uint key);
    [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h, int id);
    public event EventHandler Hotkey;
    protected override void WndProc(ref Message m) {
        if (m.Msg == 0x0312 && Hotkey != null) Hotkey(this, EventArgs.Empty);
        base.WndProc(ref m);
    }
}
'@

$created = $false
$mutex = New-Object Threading.Mutex($true, "WallpaperToggleApp", [ref]$created)
if (-not $created) {
    [void][Windows.Forms.MessageBox]::Show("Already running. Open it from the tray icon.")
    return
}

# Settings (Mods: 1 = Alt, 2 = Ctrl, 4 = Shift)
$dir = "$env:APPDATA\WallpaperToggle"
$file = "$dir\config.json"
$cfg = @{ Picture = ""; Folder = ""; Minutes = 10; Mods = 3; Key = 87 }
if (Test-Path $file) {
    (Get-Content $file -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $cfg[$_.Name] = $_.Value }
}
function Save-Config {
    New-Item -ItemType Directory -Force $dir | Out-Null
    $cfg | ConvertTo-Json | Set-Content $file -Encoding UTF8
}

function Show-Message($text) { [void][Windows.Forms.MessageBox]::Show($text, "Wallpaper Toggle") }

function Switch-Wallpaper {
    try {
        if ([Wallpaper]::IsSlideshow()) {
            if (-not $cfg.Picture -or -not (Test-Path -LiteralPath $cfg.Picture)) { Show-Message "Choose a picture first."; return }
            [Wallpaper]::SetPicture($cfg.Picture)
        } else {
            if (-not $cfg.Folder -or -not (Test-Path -LiteralPath $cfg.Folder)) { Show-Message "Choose a slideshow folder first."; return }
            [Wallpaper]::SetFolder($cfg.Folder, [uint32]($cfg.Minutes * 60000))
        }
    } catch { Show-Message "Could not switch wallpaper: $_" }
}

function Get-HotkeyText {
    $parts = @()
    if ($cfg.Mods -band 2) { $parts += "Ctrl" }
    if ($cfg.Mods -band 1) { $parts += "Alt" }
    if ($cfg.Mods -band 4) { $parts += "Shift" }
    $parts += ([Windows.Forms.Keys][int]$cfg.Key).ToString()
    $parts -join " + "
}

function Register-Key {
    [void][HotkeyForm]::UnregisterHotKey($form.Handle, 1)
    # 0x4000 = don't repeat while held
    if (-not [HotkeyForm]::RegisterHotKey($form.Handle, 1, [uint32]($cfg.Mods -bor 0x4000), [uint32]$cfg.Key)) {
        Show-Message "$(Get-HotkeyText) is in use by Windows or another app. Pick a different one."
    }
}

# Window
$form = New-Object HotkeyForm
$form.Text = "Wallpaper Toggle"
$form.ClientSize = New-Object Drawing.Size(440, 250)
$form.FormBorderStyle = "FixedSingle"
$form.MaximizeBox = $false
$form.StartPosition = "CenterScreen"

function Add-Control($type, $text, $x, $y, $w) {
    $c = New-Object "Windows.Forms.$type"
    $c.Text = $text
    $c.SetBounds($x, $y, $w, 26)
    $form.Controls.Add($c)
    $c
}

[void](Add-Control Label "Picture" 12 18 70)
$picBox = Add-Control TextBox $cfg.Picture 85 15 250
$picBtn = Add-Control Button "Choose..." 345 14 80
[void](Add-Control Label "Folder" 12 56 70)
$dirBox = Add-Control TextBox $cfg.Folder 85 53 250
$dirBtn = Add-Control Button "Choose..." 345 52 80
[void](Add-Control Label "Minutes" 12 94 70)
$mins = Add-Control NumericUpDown "" 85 91 70
$mins.Minimum = 1; $mins.Maximum = 1440; $mins.Value = $cfg.Minutes
[void](Add-Control Label "Hotkey" 12 132 70)
$keyBox = Add-Control TextBox (Get-HotkeyText) 85 129 250
$keyBtn = Add-Control Button "Change" 345 128 80
$boot = Add-Control CheckBox "Run when Windows starts" 85 166 250
$now = Add-Control Button "Toggle now" 85 205 120
$picBox.ReadOnly = $true; $dirBox.ReadOnly = $true; $keyBox.ReadOnly = $true

$picBtn.Add_Click({
    $d = New-Object Windows.Forms.OpenFileDialog
    $d.Filter = "Images|*.jpg;*.jpeg;*.png;*.bmp"
    if ($d.ShowDialog() -eq "OK") { $cfg.Picture = $d.FileName; $picBox.Text = $d.FileName; Save-Config }
})
$dirBtn.Add_Click({
    $d = New-Object Windows.Forms.FolderBrowserDialog
    if ($d.ShowDialog() -eq "OK") { $cfg.Folder = $d.SelectedPath; $dirBox.Text = $d.SelectedPath; Save-Config }
})
$mins.Add_ValueChanged({ $cfg.Minutes = [int]$mins.Value; Save-Config })
$now.Add_Click({ Switch-Wallpaper })

# Hotkey capture
$state = @{ Capturing = $false }
$keyBtn.Add_Click({
    [void][HotkeyForm]::UnregisterHotKey($form.Handle, 1)
    $state.Capturing = $true
    $keyBox.Text = "Press keys (Esc cancels)"
    $keyBox.Focus()
})
$keyBox.Add_PreviewKeyDown({ if ($state.Capturing) { $_.IsInputKey = $true } })
$keyBox.Add_KeyDown({
    if (-not $state.Capturing) { return }
    $_.SuppressKeyPress = $true
    $code = [int]$_.KeyCode
    if ($code -in 16, 17, 18, 91, 92) { return }   # wait for a non-modifier key
    if ($code -ne 27) {
        $mods = 0
        if ($_.Alt) { $mods += 1 }
        if ($_.Control) { $mods += 2 }
        if ($_.Shift) { $mods += 4 }
        $cfg.Mods = $mods; $cfg.Key = $code; Save-Config
    }
    $state.Capturing = $false
    $keyBox.Text = Get-HotkeyText
    Register-Key
})
$keyBox.Add_Leave({
    if ($state.Capturing) { $state.Capturing = $false; $keyBox.Text = Get-HotkeyText; Register-Key }
})

# Auto-start (current user only)
$run = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$boot.Checked = [bool](Get-ItemProperty $run -Name WallpaperToggle -ErrorAction SilentlyContinue)
$boot.Add_CheckedChanged({
    if ($boot.Checked) {
        $cmd = "conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File `"$PSCommandPath`" -Tray"
        Set-ItemProperty $run -Name WallpaperToggle -Value $cmd
    } else {
        Remove-ItemProperty $run -Name WallpaperToggle -ErrorAction SilentlyContinue
    }
})

# Tray icon; closing the window keeps the app running
$icon = New-Object Windows.Forms.NotifyIcon
$icon.Icon = [Drawing.SystemIcons]::Application
$icon.Text = "Wallpaper Toggle"
$icon.Visible = $true
$menu = New-Object Windows.Forms.ContextMenuStrip
$open = { $form.Show(); $form.WindowState = "Normal"; $form.Activate() }
[void]$menu.Items.Add("Settings", $null, $open)
[void]$menu.Items.Add("Toggle now", $null, { Switch-Wallpaper })
[void]$menu.Items.Add("Exit", $null, { $icon.Visible = $false; [Windows.Forms.Application]::Exit() })
$icon.ContextMenuStrip = $menu
$icon.Add_DoubleClick($open)
$form.Add_FormClosing({ if ($_.CloseReason -eq "UserClosing") { $_.Cancel = $true; $form.Hide() } })
$form.Add_Hotkey({ Switch-Wallpaper })

Register-Key
if (-not $Tray) { $form.Show() }
[Windows.Forms.Application]::Run()
$icon.Dispose()
