param(
	[string]$appName,
	[string]$filePath,
	[int]$timeout = 10,
	[int]$delay = 400
)

# user cannot interact with system while running script since it requires key presses
# the app cannot have other instances visible
# can have user add wait time as max time they want to wait for step to complete
# app name will tell what app file should open in
# Notepad files currently launch alongside an untitled tab. this should not affect anything
# when opening HTML files, only works if file name is part of tab name

try {
Add-Type -AssemblyName System.Windows.Forms
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$className = "Class_$timestamp" 
$classDefinition = @" 
using System; 
using System.Text; 
using System.Runtime.InteropServices; 
public class $className {
	[DllImport("user32.dll")] 
	public static extern bool IsIconic(IntPtr hWnd); // checks if the given window is minimized
	[DllImport("user32.dll")]  
	public static extern bool SetForegroundWindow(IntPtr hWnd); // focuses given window
} 
"@ 
Add-Type -TypeDefinition $classDefinition 
$types = [System.AppDomain]::CurrentDomain.GetAssemblies() | ForEach-Object { $_.GetTypes() }  
$classType = $types | Where-Object { $_.Name -eq $className } 
$classInstance = [Activator]::CreateInstance($classType) 

function Send-KeyPress {
	param(
		[string]$keyPress
	)
	Start-Sleep -Milliseconds $delay
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)
	Start-Sleep -Milliseconds $delay
}

function Wait-ForFile {
	# match app name to find process
	$fileInApp = $false
	$elapsed = 0
	while (!$fileInApp -and $elapsed -lt ($timeout * 2)) {
		$processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }
		foreach ($proc in $processes) {
			# check if minimized
			$hWnd = $proc.MainWindowHandle
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
		       	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized -and $proc.MainWindowTitle.Contains("$fileName")) {
        		        Write-Output "$fileName has been detected as an open $appName window."
				$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
				$fileInApp = $true
        	      		return
        		}
		}
		$elapsed++
		Start-Sleep -Milliseconds 500
	}
	throw "$fileName not found in $appName, is not visible, or timed out."

}

if (!$appName) {
	throw "App name is required."
}
if (!$filePath) {
	throw "File path is required."
}

if (Test-Path "$filePath") {}
else {
	throw "$filePath does not exist."
}

$ext = [System.IO.Path]::GetExtension($filePath)  # file extension
if (Test-Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$ext\UserChoice") {
	$assoc = Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$ext\UserChoice"
	$progId = $assoc.ProgId.ToLower()
	Write-Output "Default app for $ext files is $progId."
}
$fileName = [System.IO.Path]::GetFileNameWithoutExtension($filePath)
Write-Output "$fileName"
$lowerApp = $appName.ToLower()

# only one Outlook instance can be open at once
if ($appName.ToUpper() -eq "OUTLOOK") {
	Write-Output "App is Outlook."
	Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force
}
$app = $null
if ($appName.ToLower() -eq "edge") {
	$app = "msedge"
}
if ($appName.ToLower() -eq "firefox" -or $appName.ToLower() -eq "chrome") {
	$app = $appName
}
if ($app) {
	$null = [System.Diagnostics.Process]::Start("$app", "--new-window --disable-session-crashed-bubble, `"$filePath`"")
}
else {
	if ($appName.ToLower() -eq "notepad") {
		$keepPath = $filePath
		$filePath = $appName
	}
	Send-KeyPress "^{ESC}"
	Set-Clipboard -Value "$filePath"
	Send-KeyPress "^v"
	Send-KeyPress "{ENTER}"
	if ($appName.ToLower() -eq "notepad") {
		Start-Sleep -Milliseconds ($delay * 2)
		Send-KeyPress "^o"
		Set-Clipboard -Value "$keepPath"
		Start-Sleep -Milliseconds ($delay * 2)
		Send-KeyPress "^v"
		Send-KeyPress "{ENTER}"
	}

}

# checking user-specified file opens in specified app and is visible
Wait-ForFile
}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	Exit
}