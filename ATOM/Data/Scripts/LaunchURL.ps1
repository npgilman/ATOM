param(
	[string]$appName,
	[string]$url,
	[string]$tabName,
	[int]$timeout = 10,
	[int]$delay = 400
)

# user cannot interact with system while running script since it requires key presses
# the app cannot have other instances visible
# can have user add wait time as max time they want to wait for step to complete
# app name will tell what app url should open in
# urls have been tested for edge, chrome, firefox
# tabName does not have to be the complete tab name, any part will do
	# the more included, the better in case a similar-named tab is open/visible (e.g. from a previous unclosed test)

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

function Wait-ForURL {
	# match app name to find process
	$urlInApp = $false
	$elapsed = 0
	while (!$urlInApp -and $elapsed -lt ($timeout * 2)) {
		$processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }
		foreach ($proc in $processes) {
			# check if minimized
			$hWnd = $proc.MainWindowHandle
			$titleLower = $proc.MainWindowTitle.ToLower()
			$tabLower = $tabName.ToLower()
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
		       	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized -and $titleLower.Contains("$tabLower")) {
        		        Write-Output "$url or $tabName has been detected as an open $appName window."
				$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
				$urlInApp = $true
        	      		return
        		}
		}
		$elapsed++
		Start-Sleep -Milliseconds 500
	}
	throw "$url not found in $appName, is not visible, or timed out."
}

if (!$appName) {
	throw "App name is required."
}
if (!$url) {
	throw "URL is required."
}
if (!$tabName) {
	throw "Tab name is required."
}


if ($appName.ToLower() -eq "edge") {
	$app = "msedge"
}
else {
	$app = $appName
}
$null = [System.Diagnostics.Process]::Start("$app", "--new-window --disable-session-crashed-bubble $url")

# checking user-specified URL launches in specified app and is visible
Wait-ForURL
}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	Exit
}