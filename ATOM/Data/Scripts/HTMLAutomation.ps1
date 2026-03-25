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
}
"@
Add-Type -TypeDefinition $classDefinition
$types = [System.AppDomain]::CurrentDomain.GetAssemblies() | ForEach-Object { $_.GetTypes() } 
$classType = $types | Where-Object { $_.Name -eq $className }
$classInstance = [Activator]::CreateInstance($classType)
$WM_CLOSE = [UInt32]0x0010

$currUser = (whoami) -split '\\' | Select-Object -Last 1

function Send-KeyPress {
	param(
		[string]$keyPress,
		[int]$delay = 400
	)
	Start-Sleep -Milliseconds $delay
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)
	Start-Sleep -Milliseconds $delay
}

# Launch the Browser (Edge)
$null = [System.Diagnostics.Process]::Start("msedge", "--new-window --disable-session-crashed-bubble")

# wait for browser to open
$timeout = 20
$elapsed = 0
$visibleFound = $false
while ($elapsed -lt $timeout -and -not $visibleFound) {
	Start-Sleep -Milliseconds 500
	$edgeProcess = Get-Process -Name msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
	if ($edgeProcess) {
		foreach ($process in $edgeProcess) {
	        	$hWnd = $process.MainWindowHandle
		        $isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))

	        	if (-not $isMinimized) {
	        		Write-Output "Found visible Edge window: $($process.MainWindowTitle)"
				# Set Edge as the active window
				$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
				$visibleFound = $true
				Write-Output "visible at $elapsed"
				break
	        	}
		}
	}
	$elapsed++
}

if (-not $visibleFound) {
	throw "No Edge window visible."
}

if ($active) {Write-Output "Edge active."}
else {
    throw "Edge not active."
}

# delete file if exists
$path = "C:\Users\$currUser\Downloads\HTML 2xh2.html"
$folderPath = "C:\Users\$currUser\Downloads\HTML 2xh2_files"
if (Test-Path $path) {
	Write-Output "File already exists. Replacing..."
	Remove-Item -Path $path -Force
	Remove-Item -Path $folderPath -Recurse -Force
	if (Test-Path $path) {
		throw "Unable to remove $path"
	}
	else {
		Write-Output "HTML file removal successful."
	}
}

# Select application menu & NAVIGATE TO SAVE AS
Send-KeyPress "^s"

$saveDialog = $false
$elapsed = 0
$timeout = 20
[System.Windows.Forms.Clipboard]::Clear()
while(!$saveDialog -and $elapsed -lt $timeout) {
	Start-Sleep -Milliseconds 500
	$elapsed++
	Send-KeyPress "^a"
	Send-KeyPress "^c"
	$text = [System.Windows.Forms.Clipboard]::GetText()
	if ($text.Contains(".html") -or $text -eq "c" -or $text -eq "a") {
		Write-Output "$text & save dialog"
		$saveDialog = $true
	}
}
if (!$saveDialog) {
	throw "Save dialog did not open in 10 seconds."
}

# Enter File Name and Save
Set-Clipboard -Value $path
Send-KeyPress "^v"  # paste
Send-KeyPress "{ENTER}"

# check files are saved
$timeout = 20
$elapsed = 0

while (!(Test-Path $path) -and ($elapsed -lt $timeout)) {
	Start-Sleep -Milliseconds 500
	$elapsed++
}

if (Test-Path $path) {
	Write-Output "HTML file saved successfully."   
}
else {
	throw "HTML file NOT found."
}

# close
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