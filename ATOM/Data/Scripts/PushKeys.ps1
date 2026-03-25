param(
	[string]$appName,
	[string]$text,
	[int]$timeout = 10,
	[int]$delay = 400
)
# send text user specifies to app specified
# this script has the greatest versatility
	# can be shortcuts, text to write directly, etc.
	# user can manually check how to use keys in app for expected result (e.g. finding what shortcut they need)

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
	public static extern bool SetForegroundWindow(IntPtr hWnd);
	[DllImport("user32.dll")] 
	public static extern bool GetForegroundWindow();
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

if (!$appName) {
	throw "appName required."
}

if (!$text) {
	throw "No text to type/keys to press specified."
}

	$foundApp = $false
	$elapsed = 0 
	while ($elapsed -lt ($timeout * 2) -and $foundApp -eq $false) { 
		Start-Sleep -Milliseconds 500
		$elapsed++

        	# visible processes w window titles
	        $processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }

		# match app name to find process
	        foreach ($proc in $processes) {
			# check if minimized
			$hWnd = $proc.MainWindowHandle
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))

	        	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized) {
		                Write-Output "$appName has been detected as an open window."
				# focus the app
					$active = $classType.GetMethod("SetForegroundWindow").Invoke($classInstance, @($proc.MainWindowHandle))
					if (-not $active) {throw "Couldn't activate visible $appName."}
				
				$foundApp = $true
                		break
		        }
	       	}
	} 

	if (-not $foundApp) {
		throw "$appName not found within $timeout seconds."
	}

	Send-KeyPress "$text"

}
catch {
	Write-Output "Error found!"
	Write-Error "$_"

	# visible processes w window titles
	$processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }

	# match app name to find process
	foreach ($proc in $processes) {
		# check if minimized
		$hWnd = $proc.MainWindowHandle
		$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
	       	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized) {
			Write-Output "Found visible $appName."
			Write-Output "$($proc.MainWindowTitle)"
	                # close window
			$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero))
			if ($closed) {
				if ($appName.ToUpper() -eq "REMOTE DESKTOP") {
					if ($proc.MainWindowTitle -ne "Remote Desktop Connection") {
						Start-Sleep -Milliseconds ($delay * 2.5)
					        Send-KeyPress "{ENTER}"
					}
				}
				Write-Output "Closed $appName."
			}
	        }
	}
	Exit
}