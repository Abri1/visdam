Add-Type -AssemblyName System.Windows.Forms

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public class WPTest {
    [DllImport("user32.dll", SetLastError = true)]
    public static extern IntPtr FindWindow(string lpClassName, string lpWindowName);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern IntPtr FindWindowEx(IntPtr hwndParent, IntPtr hwndChildAfter, string lpszClass, string lpszWindow);

    [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
    public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam, uint fuFlags, uint uTimeout, out IntPtr lpdwResult);

    [DllImport("user32.dll")]
    public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
}
'@ -Language CSharp

Write-Output "=== Wallpaper Test ==="

$progman1 = [WPTest]::FindWindow("Progman", "Program Manager")
Write-Output "Progman (with name): $progman1"

$progman2 = [WPTest]::FindWindow("Progman", $null)
Write-Output "Progman (null name): $progman2"

if ($progman1 -ne [IntPtr]::Zero) {
    $progman = $progman1
} elseif ($progman2 -ne [IntPtr]::Zero) {
    $progman = $progman2
} else {
    Write-Output "ERROR: Cannot find Progman at all"
    Read-Host "Press Enter"
    exit 1
}

Write-Output "Using Progman: $progman"

# Send spawn WorkerW message
$result = [IntPtr]::Zero
[WPTest]::SendMessageTimeout($progman, 0x052C, [IntPtr]::Zero, [IntPtr]::Zero, 0x0000, 1000, [ref]$result) | Out-Null
Start-Sleep -Milliseconds 500

# Look for SHELLDLL_DefView
$defView = [WPTest]::FindWindowEx($progman, [IntPtr]::Zero, "SHELLDLL_DefView", $null)
Write-Output "SHELLDLL_DefView under Progman: $defView"

# Enumerate all windows to find SHELLDLL_DefView
$found = $false
[WPTest]::EnumWindows([WPTest+EnumWindowsProc]{
    param($hWnd, $lParam)
    $shell = [WPTest]::FindWindowEx($hWnd, [IntPtr]::Zero, "SHELLDLL_DefView", $null)
    if ($shell -ne [IntPtr]::Zero) {
        Write-Output "Found SHELLDLL_DefView under window: $hWnd"
        $workerW = [WPTest]::FindWindowEx([IntPtr]::Zero, $hWnd, "WorkerW", $null)
        Write-Output "WorkerW after that window: $workerW"
        $script:found = $true
    }
    return $true
}, [IntPtr]::Zero) | Out-Null

if (-not $found) {
    Write-Output "SHELLDLL_DefView not found under any window"
}

Write-Output "=== Test Complete ==="
Read-Host "Press Enter to close"
