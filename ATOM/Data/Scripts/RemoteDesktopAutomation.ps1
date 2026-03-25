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
	[DllImport("user32.dll")] 
	public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam); 
} 
"@ 
Add-Type -TypeDefinition $classDefinition 
$types = [System.AppDomain]::CurrentDomain.GetAssemblies() | ForEach-Object { $_.GetTypes() }  
$classType = $types | Where-Object { $_.Name -eq $className } 
$classInstance = [Activator]::CreateInstance($classType) 

$currUser = (whoami) -split '\\' | Select-Object -Last 1
$month = (Get-Date).ToString("MMM")
$WM_CLOSE = [UInt32]0x0010 

$signature = @'
[DllImport("user32.dll", SetLastError = true)]
public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, int dwExtraInfo);
'@

$WinAPI = Add-Type -MemberDefinition $signature -Name "Keyboard" -Namespace "WinAPI" -PassThru

function Send-KeyPress { 
	param([string]$keyPress, [int]$delay = 400) 	 
	Start-Sleep -Milliseconds $delay 
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)  
	Start-Sleep -Milliseconds $delay 
}

$server = "EX01.dev.rtx.ippd"
$username = "admt4_admin1"
$password = 'Pa$$word1234!@#$'

<#
cmdkey /delete:"TERMSRV/$server" | Out-Null
cmdkey /generic:"TERMSRV/$server" /user:"$username" /pass:"$password" | Out-Null
#$null = [System.Diagnostics.Process]::Start("mstsc", "/v:$server /f")
#>

Start-Process "mstsc.exe"

$timeout = 10 
$elapsed = 0 
$visibleFound = $false
$remoteOpened = $false
while ($elapsed -lt $timeout -and -not $visibleFound) { 
	Start-Sleep -Seconds 1 
	$processes = Get-Process -Name mstsc -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
	if ($processes) { 
		foreach ($process in $processes) { 
	        	$hWnd = $process.MainWindowHandle 
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd)) 
	        	if (-not $isMinimized) { 
	        		Write-Output "Found visible window: $($process.MainWindowTitle)" 
				# set app as active window 
				$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
				$visibleFound = $true 
				break 
	        	} 
		} 
	} 
	$elapsed++ 
}
  
if (-not $visibleFound) { 
	throw "No Remote Desktop window visible." 
}

Send-KeyPress "{TAB}"
Send-KeyPress " "
Set-Clipboard -Value $server
Send-KeyPress "^v"
Send-KeyPress "{TAB}"
Set-Clipboard -Value $username
Send-KeyPress "^v"
Send-KeyPress "{ENTER}"
[System.Windows.Forms.Clipboard]::Clear()
Start-Sleep -Seconds 5
Set-Clipboard -Value $password
Send-KeyPress "^v"
Send-KeyPress "{ENTER}"

Start-Sleep -Seconds 6

$remoteOpened = $false
 
	Start-Sleep -Seconds 1 
	$processes = Get-Process -Name mstsc -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
	if ($processes) { 
		foreach ($process in $processes) { 
	        	$hWnd = $process.MainWindowHandle 
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd)) 
	        	if (-not $isMinimized -and $process.MainWindowTitle.Contains("$server")) { 
	        		Write-Output "Found $server window." 
				# set app as active window 
				$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
				$remoteOpened = $true 
				break 
	        	} 
		} 
	}

if (-not $remoteOpened) { 
	throw "No Remote Desktop $server window visible." 
}

$processes = Get-Process -Name mstsc -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } 
if ($processes) { 
	foreach ($process in $processes) { 
		$hWnd = $process.MainWindowHandle 
        	$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd)) 
        	if (-not $isMinimized) { 
	        	$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero)) 
			Send-KeyPress "{ENTER}"
        	} 
	} 
}

Start-Sleep -Seconds 1

$elapsed = 0 
$visibleFound = $true 
while ($elapsed -lt 3 -and $visibleFound) { 
	$visibleFound = $false
	Start-Sleep -Seconds 1 
	$processes = Get-Process -Name mstsc -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
	if ($processes) { 
		Write-Output "Remote Desktop Processes found."
		foreach ($process in $processes) { 
	        	$hWnd = $process.MainWindowHandle 
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd)) 
	        	if (-not $isMinimized) { 
	        		Write-Output "Found visible window: $($process.MainWindowTitle)" 
				# set app as active window 
				$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd)) 
				$visibleFound = $true
	        	} 
		} 
	}
	else {
		$visibleFound = $false
		Write-Output "No Remote Desktop connections."
	}
	$elapsed++ 
} 
  
if (-not $visibleFound) { 
	Write-Output "No Remote Desktop window visible." 
}
else {
	throw "Remote Desktop session is still running/visible."
}

$null = cmdkey /delete:TERMSRV/$server
}
catch {
	Write-Error "$_"
	$processes = Get-Process -Name mstsc -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } 
	if ($processes) { 
		foreach ($process in $processes) { 
			$hWnd = $process.MainWindowHandle 
	        	$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd)) 
	        	if (-not $isMinimized) { 
		        	$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero)) 
				if ($remoteOpened) {
					Send-KeyPress "{ENTER}"
				}
	        	} 
		} 
	}
	$null = cmdkey /delete:TERMSRV/$server
	Exit
}