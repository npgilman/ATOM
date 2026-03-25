try {
$null = Add-Type -AssemblyName System.Windows.Forms

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$className = "Class_$timestamp"

$classDefinition = @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public class $className {
	[DllImport("user32.dll")] 
	public static extern bool SetForegroundWindow(IntPtr hWnd);
	[DllImport("user32.dll")]
	[return: MarshalAs(UnmanagedType.Bool)]
	public static extern bool IsIconic(IntPtr hWnd);  // checks if window minimized
	[DllImport("user32.dll")]
	public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam); // allows to close window
	[DllImport("user32.dll", CharSet = CharSet.Auto)]
	public static extern int GetWindowText(IntPtr hWnd, StringBuilder text, int count);
}
"@
Add-Type -TypeDefinition $classDefinition
$types = [System.AppDomain]::CurrentDomain.GetAssemblies() | ForEach-Object { $_.GetTypes() } 
$classType = $types | Where-Object { $_.Name -eq $className }
$classInstance = [Activator]::CreateInstance($classType)
$WM_CLOSE = [UInt32]0x0010

function Send-KeyPress {
	param(
		[string]$keyPress,
		[int]$delay = 400
	)
	Start-Sleep -Milliseconds $delay
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)
	Start-Sleep -Milliseconds $delay
}

# open with Edge
$url = "http://192.168.1.107:32768"
$null = [System.Diagnostics.Process]::Start("msedge", "--new-window --disable-session-crashed-bubble $url")

Start-Sleep -Seconds 2

$hWnd = $null

$edgeProcess = Get-Process -Name msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
if ($edgeProcess) {
	foreach ($process in $edgeProcess) {
	        $hWnd = $process.MainWindowHandle
	        $isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))

        	if (-not $isMinimized) {
	        	Write-Output "Found visible Edge window: $($process.MainWindowTitle)"
			# Set Edge as the active window
			$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
	        }
	}
}
else {
	throw "Edge not running."
}
if ($active) {Write-Output "Edge active."}
else {
	throw "Edge not active."
}

Write-Output "Edge detected, waiting for page load..."

$timeout = 20
$elapsed = 0
$title = [System.Text.StringBuilder]::new(256)
$null = $classType.GetMethod("GetWindowText").Invoke($classInstance, @($hWnd, $title, 256))
while ($title.ToString() -notlike "*Homepage*" -and $elapsed -lt $timeout) {
	$null = $classType.GetMethod("GetWindowText").Invoke($classInstance, @($hWnd, $title, 256))
	Start-Sleep -Milliseconds 500
	$elapsed++
}

if ($elapsed -ge $timeout) {
	Write-Output "Edge page did not load within 10 seconds."
	# click browser home
	Send-KeyPress "%{HOME}"
}
else {
	Write-Output "Edge page loaded."
}

Send-KeyPress "%{F4}"

# open with Firefox
$null = [system.Diagnostics.Process]::Start("firefox", "--new-window --no-remote $url")

Start-Sleep -Seconds 2

$hWnd = $null

$firefoxProcess = Get-Process -Name firefox -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
if ($firefoxProcess) {
	foreach ($process in $firefoxProcess) {
	        $hWnd = $process.MainWindowHandle
	        $isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))

        	if (-not $isMinimized) {
	        	Write-Output "Found visible Firefox window: $($process.MainWindowTitle)"
			# Set Firefox as the active window
			$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
	        }
	}
}
else {
	throw "Firefox not running."
}
if ($active) {Write-Output "Firefox active."}
else {
	throw "Firefox not active."
}

Write-Output "Firefox detected, waiting for page load..."

$timeout = 20
$elapsed = 0
$title = [System.Text.StringBuilder]::new(256)
$null = $classType.GetMethod("GetWindowText").Invoke($classInstance, @($hWnd, $title, 256))
while ($title.ToString() -notlike "*Homepage*" -and $elapsed -lt $timeout) {
	$null = $classType.GetMethod("GetWindowText").Invoke($classInstance, @($hWnd, $title, 256))
	Start-Sleep -Milliseconds 500
	$elapsed++
}

if ($elapsed -ge $timeout) {
	Write-Output "Firefox page did not load within 10 seconds."
	# click browser home
	Send-KeyPress "%{HOME}"
}
else {
	Write-Output "Firefox page loaded."
}

Send-KeyPress "%{F4}"

}
catch {
	Write-Error "$_"
	$edgeProcess = Get-Process -Name msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
	if ($edgeProcess) {
		foreach ($process in $edgeProcess) {
		        $hWnd = $process.MainWindowHandle
	        	$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))

	        	if (-not $isMinimized) {
		        	$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero))
	        	}
		}
	}
	Exit
}