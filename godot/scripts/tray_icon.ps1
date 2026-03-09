param([string]$CmdFile, [string]$FsResultFile)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type -TypeDefinition @'
using System;
using System.Windows.Forms;
using System.Runtime.InteropServices;

public class HKForm : Form {
    [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr h, int id, uint mod, uint vk);
    [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h, int id);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hWnd, int nIndex);

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    public Action<int> OnHotKey;

    protected override void WndProc(ref Message m) {
        if (m.Msg == 0x0312 && OnHotKey != null) {
            OnHotKey(m.WParam.ToInt32());
        }
        base.WndProc(ref m);
    }

    protected override void OnFormClosed(FormClosedEventArgs e) {
        UnregisterHotKey(this.Handle, 1);
        UnregisterHotKey(this.Handle, 2);
        UnregisterHotKey(this.Handle, 3);
        base.OnFormClosed(e);
    }
}
'@ -ReferencedAssemblies System.Windows.Forms -Language CSharp

function Write-Cmd($cmd) {
    [System.IO.File]::AppendAllText($CmdFile, $cmd + [Environment]::NewLine)
}

# ─── Fullscreen detection ───
$shellApps = @('explorer','searchhost','shellexperiencehost','startmenuexperiencehost','textinputhost')
$godotPattern = 'godot'

function Check-Fullscreen {
    if (-not $FsResultFile) { return }
    try {
        $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $found = $false

        # Only check the foreground window — if a game is running, it's in the foreground
        $fgHwnd = [HKForm]::GetForegroundWindow()
        if ($fgHwnd -eq [IntPtr]::Zero) {
            [System.IO.File]::WriteAllText($FsResultFile, 'normal')
            return
        }

        # Get process name
        [uint32]$fgPid = 0
        [HKForm]::GetWindowThreadProcessId($fgHwnd, [ref]$fgPid) | Out-Null
        $fgProc = $null
        try { $fgProc = Get-Process -Id $fgPid -ErrorAction SilentlyContinue } catch {}
        if ($fgProc) {
            $name = $fgProc.ProcessName.ToLower()
            if ($name -in $shellApps -or $name -match $godotPattern) {
                [System.IO.File]::WriteAllText($FsResultFile, 'normal')
                return
            }
        }

        # Check if foreground window covers the screen
        $rect = New-Object HKForm+RECT
        [HKForm]::GetWindowRect($fgHwnd, [ref]$rect) | Out-Null
        $coversScreen = ($rect.Left -le 10 -and $rect.Top -le 10 -and $rect.Right -ge ($screen.Width - 10) -and $rect.Bottom -ge ($screen.Height - 10))

        if ($coversScreen) {
            # Check if it's a real fullscreen app (no title bar) vs just maximized
            $GWL_STYLE = -16
            $WS_CAPTION = 0x00C00000
            $style = [HKForm]::GetWindowLong($fgHwnd, $GWL_STYLE)
            $hasCaption = ($style -band $WS_CAPTION) -eq $WS_CAPTION

            if (-not $hasCaption) {
                # No title bar = likely a fullscreen game or borderless fullscreen
                $found = $true
            }
        }

        if ($found) {
            [System.IO.File]::WriteAllText($FsResultFile, 'fullscreen')
        } else {
            [System.IO.File]::WriteAllText($FsResultFile, 'normal')
        }
    } catch {}
}

# ─── Tray icon ───
$bmp = New-Object System.Drawing.Bitmap(32, 32)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.Clear([System.Drawing.Color]::FromArgb(10, 40, 80))

# Fish body
$bodyBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 100, 180, 255))
$g.FillEllipse($bodyBrush, 4, 8, 18, 14)

# Tail fin
$tailBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 60, 140, 230))
$tailPts = @(
    (New-Object System.Drawing.Point(20, 12)),
    (New-Object System.Drawing.Point(29, 6)),
    (New-Object System.Drawing.Point(29, 24)),
    (New-Object System.Drawing.Point(20, 18))
)
$g.FillPolygon($tailBrush, $tailPts)

# Dorsal fin
$finPts = @(
    (New-Object System.Drawing.Point(10, 9)),
    (New-Object System.Drawing.Point(16, 2)),
    (New-Object System.Drawing.Point(18, 9))
)
$g.FillPolygon($tailBrush, $finPts)

# Eye
$g.FillEllipse([System.Drawing.Brushes]::White, 7, 11, 7, 7)
$g.FillEllipse([System.Drawing.Brushes]::Black, 9, 13, 4, 4)

# Bubbles
$bubbleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(120, 180, 220, 255))
$g.FillEllipse($bubbleBrush, 2, 2, 4, 4)
$g.FillEllipse($bubbleBrush, 6, 0, 3, 3)

$g.Dispose()
$hIcon = $bmp.GetHicon()
$icon = [System.Drawing.Icon]::FromHandle($hIcon)

$tray = New-Object System.Windows.Forms.NotifyIcon
$tray.Icon = $icon
$tray.Text = 'Desktop Aquarium'
$tray.Visible = $true

# Context menu
$menu = New-Object System.Windows.Forms.ContextMenuStrip

$editItem = New-Object System.Windows.Forms.ToolStripMenuItem('Edit Tank  (Ctrl+Alt+E)')
$editItem.Add_Click({ Write-Cmd 'edit' })
$menu.Items.Add($editItem) | Out-Null

$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator)) | Out-Null

$feedItem = New-Object System.Windows.Forms.ToolStripMenuItem('Feed Fish  (Ctrl+Alt+F)')
$feedItem.Add_Click({ Write-Cmd 'feed' })
$menu.Items.Add($feedItem) | Out-Null

$tapItem = New-Object System.Windows.Forms.ToolStripMenuItem('Tap Glass  (Ctrl+Alt+T)')
$tapItem.Add_Click({ Write-Cmd 'tap' })
$menu.Items.Add($tapItem) | Out-Null

$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator)) | Out-Null

$lowPowerItem = New-Object System.Windows.Forms.ToolStripMenuItem('Low Power Mode')
$lowPowerItem.CheckOnClick = $true
$lowPowerItem.Add_Click({ Write-Cmd 'low_power' })
$menu.Items.Add($lowPowerItem) | Out-Null

$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator)) | Out-Null

$quitItem = New-Object System.Windows.Forms.ToolStripMenuItem('Quit Aquarium')
$quitItem.Add_Click({
    $tray.Visible = $false
    $tray.Dispose()
    Write-Cmd 'quit'
    [System.Windows.Forms.Application]::Exit()
})
$menu.Items.Add($quitItem) | Out-Null

$tray.ContextMenuStrip = $menu

# Show balloon tip so user knows the tray icon exists
$tray.BalloonTipTitle = 'Desktop Aquarium'
$tray.BalloonTipText = 'Ctrl+Alt+E to edit, Ctrl+Alt+F to feed, Ctrl+Alt+T to tap'
$tray.BalloonTipIcon = 'Info'
$tray.ShowBalloonTip(3000)

# Hidden form with proper WndProc override for global hotkeys
$form = New-Object HKForm
$form.ShowInTaskbar = $false
$form.WindowState = 'Minimized'
$form.Opacity = 0
$form.FormBorderStyle = 'None'
$form.Size = New-Object System.Drawing.Size(0, 0)

$form.OnHotKey = {
    param($id)
    if ($id -eq 1) { Write-Cmd 'feed' }
    elseif ($id -eq 2) { Write-Cmd 'tap' }
    elseif ($id -eq 3) { Write-Cmd 'edit' }
}

# Fullscreen check timer — runs every 3 seconds inside the message loop
$fsTimer = New-Object System.Windows.Forms.Timer
$fsTimer.Interval = 3000
$fsTimer.Add_Tick({ Check-Fullscreen })
$fsTimer.Start()

# Do an initial check right away
Check-Fullscreen

$form.Add_Shown({
    $form.Hide()
    # MOD_CONTROL=0x0002 | MOD_ALT=0x0001 = 0x0003
    [HKForm]::RegisterHotKey($form.Handle, 1, 0x0003, 0x46) | Out-Null  # Ctrl+Alt+F
    [HKForm]::RegisterHotKey($form.Handle, 2, 0x0003, 0x54) | Out-Null  # Ctrl+Alt+T
    [HKForm]::RegisterHotKey($form.Handle, 3, 0x0003, 0x45) | Out-Null  # Ctrl+Alt+E
})

[System.Windows.Forms.Application]::Run($form)

$fsTimer.Stop()
$fsTimer.Dispose()
$tray.Visible = $false
$tray.Dispose()
