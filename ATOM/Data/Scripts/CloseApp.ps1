param(
	[string]$appName,
	[int]$save = 0,
	[int]$timeout = 10,
	[int]$delay = 400
)
# Should close only visible instance
	# closes all excel instances
# save indicates if the user wants to save any remaining unsaved changes
	# if yes and hasn't been saved before, will save as default name/type in default location
# good practice to close all apps you used in test at end to prevent possible interference with later tests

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
	public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
	[DllImport("user32.dll")]  
	public static extern bool SetForegroundWindow(IntPtr hWnd); // focuses given window
} 
"@ 
Add-Type -TypeDefinition $classDefinition 
$types = [System.AppDomain]::CurrentDomain.GetAssemblies() | ForEach-Object { $_.GetTypes() }  
$classType = $types | Where-Object { $_.Name -eq $className } 
$classInstance = [Activator]::CreateInstance($classType)
$WM_CLOSE = [UInt32]0x0010 

function Send-KeyPress {
	param(
		[string]$keyPress
	)
	Start-Sleep -Milliseconds $delay
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)
	Start-Sleep -Milliseconds $delay
}

function CloseApp {
	param(
        	[string]$appName
	)
	
	# visible processes w window titles
	$processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }

	# match app name to find process
	foreach ($proc in $processes) {
		Write-Output "Found $appName processes."
		# check if minimized
		$hWnd = $proc.MainWindowHandle
		$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
	       	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized) {
			Write-Output "Found visible $appName."
	                # close window
			$null = $classType.GetMethod("SetForegroundWindow").Invoke($classInstance, @($hWnd))
			$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero))
			if ($closed) {
				if ($appName.ToUpper() -eq "REMOTE DESKTOP") {
					if ($proc.MainWindowTitle -ne "Remote Desktop Connection") {
						Start-Sleep -Milliseconds ($delay * 2.5)
					        Send-KeyPress "{ENTER}"
					}
				}
				Start-Sleep -Milliseconds ($delay * 1.25)
				$process = Get-Process | Where-Object { $_.MainWindowHandle -eq $hWnd }
				if ($process -ne $null) {
					Write-Output "Still open."
					if ($save -eq 0) {
						Send-KeyPress "n"
					}
					else {
						Send-KeyPress "s"
						Start-Sleep -Milliseconds ($delay * 2)
						$process = Get-Process | Where-Object { $_.MainWindowHandle -eq $hWnd }
						if ($process -ne $null) {
							Send-KeyPress "{ENTER}"
						}
					}
				}
				Write-Output "Closed $appName."
				return
			}
			else {
				throw "Failed to close $appName."
			}
	        }
	}
	throw "Unable to find visible $appName."
}

if (!$appName) {
	throw "App name is required."
}

CloseApp -appName $appName

$foundApp = $true
$elapsed = 0
while ($foundApp -and $elapsed -lt ($timeout * 2)) {
	$processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }
	$foundApp = $false
	# match app name to find process
	foreach ($proc in $processes) {
		Write-Output "Found $appName processes."
		# check if minimized
		$hWnd = $proc.MainWindowHandle
		$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
	       	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized) {
			Write-Output "Found visible $appName."
			Write-Output "$($proc.MainWindowTitle)"
			$foundApp = $true
			break
		}
	}
	Start-Sleep -Milliseconds 500
	$elapsed++
}

if ($foundApp) {
	throw "Unable to close $appName."
}

}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	Exit
}