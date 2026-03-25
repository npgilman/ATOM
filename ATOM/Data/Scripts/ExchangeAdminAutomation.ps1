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

# Windows key
$VK_LWIN = 0x5B  

# release key
$KEYEVENTF_KEYUP = 0x2  

function Send-HeldKeyCombo {
    param (
        [byte]$holdKey,  # key to hold down
        [string]$pressKey  # key to press
    )

    # hold first key
    $WinAPI::keybd_event($holdKey, 0, 0, 0)

    # press 2nd key
    [System.Windows.Forms.SendKeys]::SendWait($pressKey)

    # release held key
    $WinAPI::keybd_event($holdKey, 0, $KEYEVENTF_KEYUP, 0)
}

$mouseType = ([System.Management.Automation.PSTypeName]'Mouse').Type 
if (-not $mouseType) { 
	Add-Type -TypeDefinition @" 
	using System; 
	using System.Runtime.InteropServices; 
	public class Mouse { 
		[DllImport("user32.dll", CharSet = CharSet.Auto, ExactSpelling = true)] 
	 	public static extern void SetCursorPos(int x, int y); 
 		[DllImport("user32.dll", CharSet = CharSet.Auto, ExactSpelling = true)] 
	 	public static extern void mouse_event(int dwFlags, int dx, int dy, int cButtons, int  	dwExtraInfo);
 		public const int leftDown = 0x02; 
	 	public const int leftUp = 0x04; 
 		public const int rightDown = 0x08; 
	 	public const int rightUp = 0x10; 
 		public const int wheel = 0x0800; 
 		public const int moveMouse = 0x01; 
	} 
"@
}

function Send-KeyPress { 
	param([string]$keyPress, [int]$delay = 400) 	 
	Start-Sleep -Milliseconds $delay 
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)  
	Start-Sleep -Milliseconds $delay 
}
$powerShell = $false

# remote into EX01

$server = "EX01.dev.rtx.ippd"
$username = "admt4_admin1"
# require escape characters for special characters
$password = "Pa`$`$word1234`!`@`#`$"
	Start-Process "mstsc.exe"
	$timeout = 10
	$elapsed = 0 
	$appFound = $false
	while ($elapsed -lt $timeout -and $appFound -eq $false) { 
		Start-Sleep -Seconds 1
		$elapsed++

        	# visible processes w window titles
	        $processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }

		# match app name to find process
	        foreach ($proc in $processes) {
			# check if minimized
			$hWnd = $proc.MainWindowHandle
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))

	        	if ($proc.MainWindowTitle -match [regex]::Escape("Remote Desktop") -and !$isMinimized) {
		                Write-Output "Remote Desktop has been detected as an open window."
				$appFound = $true
                		break
		        }
	       	}
	}
	if (!$appFound) {
		throw "Remote Desktop failed to open."
	}

	Send-KeyPress "{TAB}"
	Send-KeyPress " "
	Set-Clipboard -Value $server
	Send-KeyPress "^v"
	Send-KeyPress "{TAB}"
	Set-Clipboard -Value $username
	Send-KeyPress "^v"
	Send-KeyPress "{ENTER}"

	# check if server exists
	Start-Sleep -Seconds 2
	Send-KeyPress "^a"
	Send-KeyPress "^c"
	$text = [System.Windows.Forms.Clipboard]::GetText()
	Write-Output "$text"
	if ($text.Contains("Remote Desktop can't find the computer `"$server`".")) {
		Send-KeyPress "{ENTER}"
		Send-KeyPress "%{F4}"
		throw "Remote Desktop can't find the computer $server."
	}
	Start-Sleep -Seconds 1.5
	Set-Clipboard -Value $password
	Send-KeyPress "^v"
	Send-KeyPress "{ENTER}"

	Start-Sleep -Seconds 2
	# checking if the connection actually launched or user not authorized
	Send-KeyPress "^a"
	Send-KeyPress "^c"
	$text = [System.Windows.Forms.Clipboard]::GetText()
	if ($text.Contains("The connection was denied because the user account is not authorized for remote login.")) {
		Send-KeyPress "{ENTER}"
		Send-KeyPress "%{F4}"
		throw "The connection was denied because the user account is not authorized for remote login."
	}
	
	Start-Sleep -Seconds 4
	$remoteOpened = $false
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
	        	} 
		} 
	}

if (-not $remoteOpened) { 
	throw "No Remote Desktop $server window visible." 
}

Start-Sleep -Seconds 1
$screenWidth = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width
$screenHeight = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height

$powerShell = $false

# open exchange administration center (will open in browser)
# ensure opens if 'not private'
[Mouse]::SetCursorPos(100, $screenHeight - 5)
[Mouse]::mouse_event(6, 0, 0, 0, 0)
Send-KeyPress "Powershell"
Send-KeyPress "{ENTER}"
$cmd = 'Start-Process "msedge.exe" "--ignore-certificate-errors --guest --start-maximized https://localhost/owa/auth/logon.aspx?replaceCurrent=1&url=https%3a%2f%2flocalhost%2fecp%2f%3fExchClientVer%3d15"'
Set-Clipboard -Value $cmd
Send-KeyPress "^v"
Send-KeyPress "{ENTER}"
$powerShell = $true
Start-Sleep -Seconds 3

# login
$user = "DEV\admt4_admin1"
$pass = 'Pa$$word1234!@#$'
Set-Clipboard -Value $user
Send-KeyPress "^v"
Send-KeyPress "{TAB}"
Set-Clipboard -Value $pass
Send-KeyPress "^v"
Send-KeyPress "{ENTER}"

Start-Sleep -Seconds 1
Send-KeyPress "^a"
Send-KeyPress "^c"
Send-KeyPress "^(+{HOME})"
$text = [System.Windows.Forms.Clipboard]::GetText()

if ($text.Contains("not available")) {
	throw "Page did not load."
}

# click servers > databases
Send-KeyPress "{TAB 14}"
Send-KeyPress "{ENTER}"
Send-KeyPress "{TAB 3}"
Send-KeyPress "{ENTER}"

# from ACTIVE ON SERVER column, locate EX02, check status is mounted (fail test if not)
Send-KeyPress "{TAB 4}"
Send-KeyPress "^a"
Send-KeyPress "^c"
Send-KeyPress "^(+{HOME})"
$text = [System.Windows.Forms.Clipboard]::GetText()
Write-Output "$text"

if ($text.Contains("no items to show in this view")) {
	throw "No databases listed."
}
if (!$text.Contains("EX01")) {
	throw "EX01 not listed."
}
if (!$text.Contains("Mounted")) {
	throw "No databases mounted."
}


# log out of admin center, close all windows
# close edge
Send-KeyPress "%{TAB}"
$endEdge = 'Stop-Process -Name msedge -Force'
Set-Clipboard -Value $endEdge
Send-KeyPress "^v"
Send-KeyPress "{ENTER}"
Start-Sleep -Milliseconds 500

# close PowerShell
Set-Clipboard -Value "exit"
Send-KeyPress "^v"
Send-KeyPress "{ENTER}"
$powerShell = $false

# disconnect
Send-HeldKeyCombo $VK_LWIN "x"
Start-Sleep -Seconds .5
Send-KeyPress "{UP 2}"
Send-KeyPress "{RIGHT}"
Send-KeyPress "{ENTER}"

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

}
catch {
	Write-Error "$_"
	$processes = Get-Process -Name mstsc -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } 
	if ($processes) { 
		foreach ($process in $processes) { 
			$hWnd = $process.MainWindowHandle 
	        	$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd)) 
	        	if (-not $isMinimized) { 
				if ($powerShell) {
					Send-KeyPress "%{TAB}"
					$endEdge = 'Stop-Process -Name msedge -Force'
					Set-Clipboard -Value $endEdge
					Send-KeyPress "^v"
					Send-KeyPress "{ENTER}"
					Start-Sleep -Milliseconds 500
					Set-Clipboard -Value "exit"
					Send-KeyPress "^v"
					Send-KeyPress "{ENTER}"
				}
		        	$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero)) 
				Send-KeyPress "{ENTER}"
	        	} 
		}
	}
	Exit
}