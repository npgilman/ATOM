param(
	[string]$appName,
	[int]$timeout = 10,
	[int]$delay = 400
)
# for Word, Excel, PPT (Notepad automatically has new doc when opening app)
# only have one new doc open at a time
# have to launch app first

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
	[DllImport("user32.dll")] 
	public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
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

function Wait-ForCreation {
	# match app name to find process
	$docMade = $false
	$elapsed = 0
	if ($appName.ToLower() -eq "word") {
		$fileName = "Document"
	}
	if ($appName.ToLower() -eq "powerpoint") {
		$fileName = "Presentation"
	}
	if ($appName.ToLower() -eq "excel") {
		$fileName = "Book"
	}

	while (!$docMade -and $elapsed -lt ($timeout * 2)) {
		$processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }
		foreach ($proc in $processes) {
			# check if minimized
			$hWnd = $proc.MainWindowHandle
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
		       	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized -and $proc.MainWindowTitle.Contains("$fileName")) {
        		        Write-Output "$appName window with $fileName in title has been detected."
				$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
				$docMade = $true
        	      		return
        		}
		}
		$elapsed++
		Start-Sleep -Milliseconds 500
	}
	throw "$fileName in $appName has not been created."

}

if (!$appName) {
	throw "App name is required."
}

	# connect to app
	$foundApp = $false
	$elapsed = 0
	$hWnd = $null
	while (!$foundApp -and $elapsed -lt ($timeout * 2)) {
		$processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }
		foreach ($proc in $processes) {
			# check if minimized
			$hWnd = $proc.MainWindowHandle
			$titleLower = $proc.MainWindowTitle.ToLower()
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
		       	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized) {
        		        Write-Output "Found visible $appName window."
				$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
				if (!$active) { throw "Could not focus $appName visible window."}
				$foundApp = $true
        	      		break
        		}
		}
		$elapsed++
		Start-Sleep -Milliseconds 500
	}
	if (!$foundApp) {
		throw "Couldn't find visible $appName in $timeout seconds."
	}

	Send-KeyPress "{ENTER}"

# confirm doc creation
Wait-ForCreation

}
catch {
	Write-Output "Error found!"
	Write-Error "$_"

	# visible processes w window titles
	$processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }
	$saved = "true"
	# match app name to find process
	foreach ($proc in $processes) {
		# check if minimized
		$hWnd = $proc.MainWindowHandle
		$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
	       	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized) {
			Write-Output "Found visible $appName."
			Write-Output "$($proc.MainWindowTitle)"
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
				if ($saved.ToLower() -eq "false") {
					Send-KeyPress "{RIGHT}{ENTER}"
				}
				Write-Output "Closed $appName."
			}
	        }
	}
	Exit
}