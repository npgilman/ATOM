try {
# can only do as tier 3/4
Add-Type -AssemblyName System.Windows.Forms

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
	[DllImport("user32.dll", CharSet = CharSet.Auto)]
	public static extern int GetWindowText(IntPtr hWnd, StringBuilder text, int count);
}
"@
Add-Type -TypeDefinition $classDefinition
$types = [System.AppDomain]::CurrentDomain.GetAssemblies() | ForEach-Object { $_.GetTypes() } 
$classType = $types | Where-Object { $_.Name -eq $className }
$classInstance = [Activator]::CreateInstance($classType)
$WM_CLOSE = [UInt32]0x0010

$mouseType = ([System.Management.Automation.PSTypeName]'Mouse').Type 
if (-not $mouseType) { 
	Add-Type -TypeDefinition @" 
	using System; 
	using System.Runtime.InteropServices; 
	public class Mouse { 
		[DllImport("user32.dll", CharSet = CharSet.Auto, ExactSpelling = true)] 
	 	public static extern void SetCursorPos(int x, int y); 
 		[DllImport("user32.dll", CharSet = CharSet.Auto, ExactSpelling = true)] 
	 	public static extern void mouse_event(int dwFlags, int dx, int dy, int cButtons, int dwExtraInfo);
 		public const int leftDown = 0x02; 
	 	public const int leftUp = 0x04; 
 		public const int rightDown = 0x08; 
	 	public const int rightUp = 0x10; 
 		public const int wheel = 0x0800; 
 		public const int moveMouse = 0x01; 
	} 
"@
}

# ensure string is correctly formatted for using SendWait
function Escape-SendKeys {
    param([string]$text)
    return ($text -replace '([\+\^\%\~\(\)\{\}\[\]])', '{$1}')
}

function Send-KeyPress {
	param(
		[string]$keyPress,
		[int]$delay = 400
	)
	Start-Sleep -Milliseconds $delay
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)
	Start-Sleep -Milliseconds $delay
}

# Verify the value msLAPS-EncryptedPassword has data filled in and there is no plain text password
$compName = "VWK02"

# Get the AD computer object with the msLAPS-EncryptedPassword attribute
$computer = Get-ADComputer $compName -Properties 'msLAPS-EncryptedPassword'

# check if attribute exists & has value
if ($computer.'msLAPS-EncryptedPassword') {
	Write-Output "msLAPS-EncryptedPassword is present."

	# check if plaintext or encrypted (should always be a byte array)
	$value = $computer.'msLAPS-EncryptedPassword'

	if ($value -is [byte[]]) {
        	Write-Output "The password is encrypted (stored as byte array)."
	} else {
        	throw "The password is NOT encrypted (unexpected data type)."
	}
}
else {
	throw "msLAPS-EncryptedPassword is missing or empty."
}

# Open Powershell as an administrator.
# Run Import-Module LAPS.
				
Import-Module LAPS

# Run Get-LapsADPassword VWK02 -AsPlainText.		
$lapsPass = Get-LapsADPassword $compName -AsPlainText

# Record the password displayed.
$password = $lapsPass.Password
$escapePass = Escape-SendKeys $password
Write-Output "password is $password"

# Login to vSphere and open VWK02.
# vm-6006 is VWK02's VM ID
Start-Process VMRC.exe vmrc://vc01.dev.rtx.ippd/?moid=vm-6006

$hWnd = $null
$timeout = 20
$elapsed = 0
$visibleVMRC = $false
while ($elapsed -lt $timeout -and !$visibleVMRC) {
	$vmrcProcess = Get-Process -Name vmrc -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
	if ($vmrcProcess) {
		foreach ($process in $vmrcProcess) {
		        $hWnd = $process.MainWindowHandle
	        	$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))

	        	if (-not $isMinimized) {
		        	Write-Output "Found visible VMRC window: $($process.MainWindowTitle)"
				# Set VMRC as the active window
				$active = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($hWnd))
				$visibleVMRC = $true
				break
		        }
		}
	}
	Start-Sleep -Milliseconds 500
	$elapsed++
}

if (!$visibleVMRC) {throw "Visible VMRC not found."}

if ($active) {Write-Output "VMRC active."}
else {
	throw "VMRC not active."
}

Write-Output "VMRC detected, signing in..."
$vmrcUser = 'admin1@vsphere.local'
$usualPass = 'Pa$$word1234!@#$'
Set-Clipboard -Value $vmrcUser
Send-KeyPress "^v"
Send-KeyPress "{TAB}"
Set-Clipboard -Value $usualPass
Send-KeyPress "^v"
Send-KeyPress "{ENTER}"
# choose connect anyway if pop up is there
Send-KeyPress "c"

Write-Output "Waiting for VM to load..."

$timeout = 30
$elapsed = 0
$title = [System.Text.StringBuilder]::new(256)
$null = $classType.GetMethod("GetWindowText").Invoke($classInstance, @($hWnd, $title, 256))
while ($title.ToString() -notlike "*$compName*" -and $elapsed -lt $timeout) {
	$null = $classType.GetMethod("GetWindowText").Invoke($classInstance, @($hWnd, $title, 256))
	Start-Sleep -Milliseconds 500
	$elapsed++
}

if ($elapsed -ge $timeout) {
	throw "VM did not load within 15 seconds."
}
else {
	Write-Output "VM loaded."
}


# make full screen
Send-KeyPress "^%{ENTER}"
# click in the middle to clear black screen
[Mouse]::SetCursorPos([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height)
[Mouse]::mouse_event(0x06, 0, 0, 0, 0);

# Login with the following credentials: Username: .\ufadmin Password: <the password recorded above>
Send-KeyPress "{ENTER}"
Send-KeyPress "{ENTER}"
$username = '.\ufadmin'
Send-KeyPress "$username"
Send-KeyPress "{TAB}"
Send-KeyPress "$escapePass"
Send-KeyPress "{ENTER}"
Send-KeyPress "^%"

# need to visually see that login was successful as of now

Start-Sleep -Seconds 6

# log out
Send-KeyPress "%v"
Send-KeyPress "c"
[Mouse]::SetCursorPos([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height)
[Mouse]::mouse_event(0x06, 0, 0, 0, 0);
Send-KeyPress "{DOWN 2}{ENTER}"	

Start-Sleep -Seconds 6.5

# login with system account
Send-KeyPress "{ENTER}"
Send-KeyPress "{ENTER}"
$username = 'user1'
Send-KeyPress "$username"
Send-KeyPress "{TAB}"
Send-KeyPress "$usualPass"
Send-KeyPress "{ENTER}"
Send-KeyPress "^%"

Start-Sleep -Seconds 6

# log out
Send-KeyPress "%v"
Send-KeyPress "c"
[Mouse]::SetCursorPos([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height)
[Mouse]::mouse_event(0x06, 0, 0, 0, 0);
Send-KeyPress "{DOWN 2}{ENTER}"
Send-KeyPress "^%"

# exit
Send-KeyPress "%v"
Send-KeyPress "x"
	
}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	$vmrcProcess = Get-Process -Name vmrc -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
	if ($vmrcProcess) {
		foreach ($process in $vmrcProcess) {
		        $hWnd = $process.MainWindowHandle
	        	$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))

	        	if (-not $isMinimized) {
				Stop-Process -Id $process.Id -Force
	        	}
		}
	}
	Exit
}
