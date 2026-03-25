param(
	[string]$filePath,
	[int]$timeout = 10,
	[int]$delay = 400
)
# only have one new doc open at a time
# have to launch app first
# overwrites existing DB at given file path if exists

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
$appName = "Access"

function Send-KeyPress {
	param(
		[string]$keyPress
	)
	Start-Sleep -Milliseconds $delay
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)
	Start-Sleep -Milliseconds $delay
}

if (!$filePath) {
	throw "File path is required."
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

	
# delete files if exist
if (Test-Path $filePath) {
    Write-Output "File already exists. Replacing..."
    Remove-Item -Path $filePath -Force
	if (Test-Path $filePath) {
		throw "Unable to remove $filePath"
	}
	else {
		Write-Output "Access file removal successful."
	}
}

# create & navigate to save
Start-Sleep -Milliseconds ($delay * 3.75)
Send-KeyPress "{ENTER}"
Send-KeyPress "{TAB}"
Send-KeyPress "{ENTER}"

# save
Set-Clipboard -Value $filePath
Start-Sleep -Milliseconds ($delay * 5)
Send-KeyPress "^a^v"
Send-KeyPress "{ENTER}"
Send-KeyPress "{DOWN}"
Send-KeyPress "{ENTER}"

# confirm doc creation
$elapsed = 0

while (!(Test-Path $filePath) -and ($elapsed -lt ($timeout * 2))) {
    Start-Sleep -Milliseconds 500
    $elapsed++
}

if (Test-Path $filePath) {
	Write-Output "Access file saved successfully."   
}
else {
	throw "Access file NOT found."
}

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