param(
	[int]$timeout = 10,
	[int]$delay = 400,
	[string]$username,
	[string]$password,
	[string]$server
)
# the app cannot have other instances visible
# can have user add wait time as max time they want to wait for step to complete
# if parts of the script seem to be moving at wrong pace, change delay
	# e.g. typing in wrong place because started early = increase delay
	# e.g. seems to be long pause(s), test if decreasing delay affects consistency
# delay is in Milliseconds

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
	public static extern bool SetForegroundWindow(IntPtr hWnd); // focuses given window
	[DllImport("user32.dll")] 
	public static extern bool IsIconic(IntPtr hWnd); // checks if the given window is minimized
} 
"@ 
Add-Type -TypeDefinition $classDefinition 
$types = [System.AppDomain]::CurrentDomain.GetAssemblies() | ForEach-Object { $_.GetTypes() }  
$classType = $types | Where-Object { $_.Name -eq $className } 
$classInstance = [Activator]::CreateInstance($classType) 

function Escape-SendKeys {
    param([string]$text)
    return ($text -replace '([\+\^\%\~\(\)\{\}\[\]])', '{$1}')
}

function Send-KeyPress {
	param(
		[string]$keyPress
	)
	Start-Sleep -Milliseconds $delay
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)
	Start-Sleep -Milliseconds $delay
}

function Wait-ForApp {
	param(
        	[string]$appName,
	        [int]$timeoutSeconds = 10
	)

	$elapsed = 0 
	while ($elapsed -lt ($timeout * 2)) { 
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
                		return
		        }
	       	}
	} 
  
	throw "$appName did not open within $timeoutSeconds seconds."
}

	if (-not $server) {
		throw "Require server to launch Remote Desktop."
	}
	if (-not $username) {
		throw "Require username to launch Remote Desktop."
	}
	if (-not $password) {
		throw "Require password to launch Remote Desktop."
	}
	Start-Process "mstsc.exe"
	Wait-ForApp -appName "Remote Desktop" -timeoutSeconds $timeout

	Send-KeyPress "{TAB}"
	Send-KeyPress " "
	Set-Clipboard -Value $server
	Send-KeyPress "^a^v"
	Send-KeyPress "{TAB}"
	Set-Clipboard -Value $username
	Send-KeyPress "^a^v"
	Send-KeyPress "{ENTER}"

	# check if server exists
	Start-Sleep -Milliseconds ($delay * 5)
	Send-KeyPress "^a"
	Send-KeyPress "^c"
	$text = [System.Windows.Forms.Clipboard]::GetText()
	Write-Output "$text"
	if ($text.Contains("Remote Desktop can't find the computer `"$server`".")) {
		Send-KeyPress "{ENTER}"
		Send-KeyPress "%{F4}"
		throw "Remote Desktop can't find the computer $server."
	}
	Start-Sleep -Milliseconds ($delay * 4)
	$escapePass = Escape-SendKeys $password
	Set-Clipboard -Value $escapePass
	Send-KeyPress "^v"
	Send-KeyPress "{ENTER}"

	Start-Sleep -Milliseconds ($delay * 5)
	# checking if the connection actually launched or user not authorized
	Send-KeyPress "^a"
	Send-KeyPress "^c"
	$text = [System.Windows.Forms.Clipboard]::GetText()
	if ($text.Contains("The connection was denied because the user account is not authorized for remote login.")) {
		Send-KeyPress "{ENTER}"
		Send-KeyPress "%{F4}"
		throw "The connection was denied because the user account is not authorized for remote login."
	}
	
	Start-Sleep -Milliseconds ($delay * 10)
	$remoteOpened = $false
	$processes = Get-Process -Name mstsc -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
	if ($processes) { 
		foreach ($process in $processes) { 
	        	$hWnd = $process.MainWindowHandle 
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
			$procName = $process.MainWindowTitle.ToLower()
			$serverLow = $server.ToLower()
	        	if (-not $isMinimized -and $procName.Contains("$serverLow")) { 
	        		Write-Output "Found $server window." 
				# set app as active window 
				$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
				$remoteOpened = $true 
	        	} 
		} 
	}

if (-not $remoteOpened) { 
	throw "No Remote Desktop $server window visible." 
}
}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	Exit
}