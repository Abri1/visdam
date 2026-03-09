extends Node

## Windows desktop wallpaper integration.
## Embeds the Godot window behind desktop icons.

var is_wallpaper_mode: bool = false
var embed_check_timer: float = 0.0
var helper_script_path: String = ""

func _ready() -> void:
	var all_args = OS.get_cmdline_args()
	var should_wallpaper = all_args.has("--wallpaper")
	if should_wallpaper:
		print("[Wallpaper] Wallpaper mode detected via CLI")
		await get_tree().create_timer(1.0).timeout
		activate_wallpaper()

func activate_wallpaper() -> void:
	## Embed the Godot window as desktop wallpaper.
	if is_wallpaper_mode:
		return
	_setup_wallpaper()

func re_embed() -> void:
	## Re-embed the window after a fullscreen app disrupts the Z-order.
	if not is_wallpaper_mode or helper_script_path == "":
		return
	print("[Wallpaper] Re-embedding after fullscreen app")
	var pid = OS.create_process("powershell.exe", [
		"-ExecutionPolicy", "Bypass",
		"-NoProfile",
		"-WindowStyle", "Hidden",
		"-File", helper_script_path
	])
	if pid > 0:
		await get_tree().create_timer(2.0).timeout
		var screen_size = DisplayServer.screen_get_size()
		DisplayServer.window_set_position(Vector2i.ZERO)
		DisplayServer.window_set_size(screen_size)
		print("[Wallpaper] Re-embedded and resized to: ", screen_size)

func deactivate_wallpaper() -> void:
	## Restore the window to a normal windowed state.
	if not is_wallpaper_mode:
		return
	is_wallpaper_mode = false

	# Restore window flags
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)

	# Restore window to normal size/position
	var screen_size = DisplayServer.screen_get_size()
	var win_size = Vector2i(1280, 720)
	var win_pos = Vector2i(
		(screen_size.x - win_size.x) / 2,
		(screen_size.y - win_size.y) / 2
	)
	DisplayServer.window_set_size(win_size)
	DisplayServer.window_set_position(win_pos)

	# Note: un-parenting from Progman requires a helper script or restart.
	# For now, we relaunch without --wallpaper flag if needed.
	print("[Wallpaper] Deactivated (window restored)")

func _setup_wallpaper() -> void:
	var hwnd = DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
	if hwnd == 0:
		print("[Wallpaper] ERROR: No window handle")
		return

	print("[Wallpaper] HWND: ", hwnd)

	var script_dir = OS.get_user_data_dir()
	helper_script_path = script_dir + "/wallpaper_helper.ps1"
	print("[Wallpaper] Writing script to: ", helper_script_path)

	_write_helper_script(helper_script_path, hwnd)

	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	print("[Wallpaper] Set borderless")

	var pid = OS.create_process("powershell.exe", [
		"-ExecutionPolicy", "Bypass",
		"-NoProfile",
		"-WindowStyle", "Hidden",
		"-File", helper_script_path
	])
	print("[Wallpaper] Launched PowerShell, PID: ", pid)

	if pid > 0:
		is_wallpaper_mode = true
		await get_tree().create_timer(3.0).timeout
		var screen_size = DisplayServer.screen_get_size()
		DisplayServer.window_set_position(Vector2i.ZERO)
		DisplayServer.window_set_size(screen_size)
		print("[Wallpaper] Embedded and resized to: ", screen_size)
	else:
		print("[Wallpaper] Failed to launch PowerShell")

func _write_helper_script(path: String, hwnd: int) -> void:
	var ps1 = ""
	ps1 += "Add-Type -AssemblyName System.Windows.Forms\n"
	ps1 += "\n"
	ps1 += "Add-Type -TypeDefinition @'\n"
	ps1 += "using System;\n"
	ps1 += "using System.Runtime.InteropServices;\n"
	ps1 += "public class WE {\n"
	ps1 += "    [DllImport(\"user32.dll\", SetLastError=true)] public static extern IntPtr FindWindow(string c, string w);\n"
	ps1 += "    [DllImport(\"user32.dll\", SetLastError=true)] public static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string w);\n"
	ps1 += "    [DllImport(\"user32.dll\", SetLastError=true)] public static extern IntPtr SetParent(IntPtr child, IntPtr parent);\n"
	ps1 += "    [DllImport(\"user32.dll\", SetLastError=true)] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);\n"
	ps1 += "    [DllImport(\"user32.dll\", SetLastError=true)] public static extern int SetWindowLong(IntPtr h, int idx, int val);\n"
	ps1 += "    [DllImport(\"user32.dll\", SetLastError=true)] public static extern int GetWindowLong(IntPtr h, int idx);\n"
	ps1 += "    [DllImport(\"user32.dll\", SetLastError=true, CharSet=CharSet.Auto)] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam, uint fuFlags, uint uTimeout, out IntPtr lpdwResult);\n"
	ps1 += "    [DllImport(\"user32.dll\")] public static extern bool ShowWindow(IntPtr h, int cmd);\n"
	ps1 += "}\n"
	ps1 += "'@ -Language CSharp\n"
	ps1 += "\n"
	ps1 += "$logFile = Join-Path ([System.IO.Path]::GetTempPath()) 'wallpaper_log.txt'\n"
	ps1 += "function Log($msg) { Add-Content -Path $logFile -Value \"$(Get-Date -Format 'HH:mm:ss') $msg\" }\n"
	ps1 += "Log 'Script started'\n"
	ps1 += "\n"
	ps1 += "$hwnd = [IntPtr]::new(" + str(hwnd) + ")\n"
	ps1 += "\n"
	ps1 += "$progman = [WE]::FindWindow('Progman', 'Program Manager')\n"
	ps1 += "if ($progman -eq [IntPtr]::Zero) {\n"
	ps1 += "    $progman = [WE]::FindWindow('Progman', $null)\n"
	ps1 += "}\n"
	ps1 += "if ($progman -eq [IntPtr]::Zero) { Log 'ERROR: Progman not found'; exit 1 }\n"
	ps1 += "Log \"Progman: $progman\"\n"
	ps1 += "\n"
	ps1 += "$result = [IntPtr]::Zero\n"
	ps1 += "[WE]::SendMessageTimeout($progman, 0x052C, [IntPtr]::Zero, [IntPtr]::Zero, 0x0000, 1000, [ref]$result) | Out-Null\n"
	ps1 += "Start-Sleep -Milliseconds 500\n"
	ps1 += "\n"
	ps1 += "$defView = [WE]::FindWindowEx($progman, [IntPtr]::Zero, 'SHELLDLL_DefView', $null)\n"
	ps1 += "$target = $progman\n"
	ps1 += "\n"
	ps1 += "if ($defView -ne [IntPtr]::Zero) {\n"
	ps1 += "    $ww = [WE]::FindWindowEx([IntPtr]::Zero, $progman, 'WorkerW', $null)\n"
	ps1 += "    if ($ww -ne [IntPtr]::Zero) { $target = $ww }\n"
	ps1 += "} else {\n"
	ps1 += "    $ww = [WE]::FindWindowEx([IntPtr]::Zero, [IntPtr]::Zero, 'WorkerW', $null)\n"
	ps1 += "    while ($ww -ne [IntPtr]::Zero) {\n"
	ps1 += "        $sv = [WE]::FindWindowEx($ww, [IntPtr]::Zero, 'SHELLDLL_DefView', $null)\n"
	ps1 += "        if ($sv -ne [IntPtr]::Zero) {\n"
	ps1 += "            $next = [WE]::FindWindowEx([IntPtr]::Zero, $ww, 'WorkerW', $null)\n"
	ps1 += "            if ($next -ne [IntPtr]::Zero) { $target = $next }\n"
	ps1 += "            break\n"
	ps1 += "        }\n"
	ps1 += "        $ww = [WE]::FindWindowEx([IntPtr]::Zero, $ww, 'WorkerW', $null)\n"
	ps1 += "    }\n"
	ps1 += "}\n"
	ps1 += "Log \"DefView: $defView  Target: $target\"\n"
	ps1 += "\n"
	ps1 += "$parentResult = [WE]::SetParent($hwnd, $target)\n"
	ps1 += "Log \"SetParent result: $parentResult (err: $([System.Runtime.InteropServices.Marshal]::GetLastWin32Error()))\"\n"
	ps1 += "\n"
	ps1 += "$ex = [WE]::GetWindowLong($hwnd, -20)\n"
	ps1 += "[WE]::SetWindowLong($hwnd, -20, ($ex -bor 0x00000080) -band (-bnot 0x00040000)) | Out-Null\n"
	ps1 += "\n"
	ps1 += "$w = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width\n"
	ps1 += "$h = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height\n"
	ps1 += "if ($defView -ne [IntPtr]::Zero) {\n"
	ps1 += "    [WE]::SetWindowPos($hwnd, $defView, 0, 0, $w, $h, 0x0050) | Out-Null\n"
	ps1 += "    Log 'Placed behind SHELLDLL_DefView'\n"
	ps1 += "} else {\n"
	ps1 += "    [WE]::SetWindowPos($hwnd, [IntPtr]::new(1), 0, 0, $w, $h, 0x0050) | Out-Null\n"
	ps1 += "    Log 'No DefView, using HWND_BOTTOM'\n"
	ps1 += "}\n"
	ps1 += "\n"
	ps1 += "[WE]::ShowWindow($hwnd, 5) | Out-Null\n"
	ps1 += "Log 'Embedding complete'\n"
	ps1 += "\n"
	ps1 += "exit 0\n"

	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(ps1)
		file.close()
		print("[Wallpaper] Script written OK")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.save_data()
		get_tree().quit()
