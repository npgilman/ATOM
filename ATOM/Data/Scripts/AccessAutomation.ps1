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

function Send-KeyPress {
	param(
		[string]$keyPress,
		[int]$delay = 400
	)
	Start-Sleep -Milliseconds $delay
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)
	Start-Sleep -Milliseconds $delay
}

# Launch Access
$null = [System.Diagnostics.Process]::Start("msaccess")

$timeout = 20 
$elapsed = 0 
$visibleFound = $false 
while ($elapsed -lt $timeout -and -not $visibleFound) { 
	Start-Sleep -Milliseconds 500
	$processes = Get-Process -Name msaccess -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
	if ($processes) { 
		foreach ($process in $processes) { 
	        	$hWnd = $process.MainWindowHandle 
			$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd)) 
	        	if (-not $isMinimized) { 
	        		Write-Output "Found visible window: $($process.MainWindowTitle)" 
				# set app as active window 
				$active = $classType.GetMethod("SetForegroundWindow").Invoke(	$null, @($hWnd)) 
				$visibleFound = $true 
				break 
	        	} 
		} 
	} 
	$elapsed++ 
} 
  
if (-not $visibleFound) { 
	throw "No Access window visible." 
}
if ($active) {
	Write-Output "Access active."
}
else {
	throw "Access not active."
} 

# Save the document
$savePath = "C:\Users\$currUser\Downloads\access 2xh2.accdb"

# delete files if exist
if (Test-Path $savePath) {
    Write-Output "File already exists. Replacing..."
    Remove-Item -Path $savePath -Force
	if (Test-Path $savePath) {
		throw "Unable to remove $savePath"
	}
	else {
		Write-Output "Access file removal successful."
	}
}

# create & navigate to save
Start-Sleep -Seconds 1.5
Send-KeyPress "{ENTER}"
Send-KeyPress "{TAB}"
Send-KeyPress "{ENTER}"

$saveDialog = $false
$elapsed = 0
$timeout = 20
[System.Windows.Forms.Clipboard]::Clear()
while(!$saveDialog -and $elapsed -lt $timeout) {
	Start-Sleep -Milliseconds 500
	$elapsed++
	Send-KeyPress "^a"
	Send-KeyPress "^c"
	$text = [System.Windows.Forms.Clipboard]::GetText()
	if ($text.Contains(".accdb") -or $text -eq "c" -or $text -eq "a") {
		Write-Output "$text & save dialog"
		$saveDialog = $true
	}
}
if (!$saveDialog) {
	throw "Save dialog did not open in 10 seconds."
}

# save
Set-Clipboard -Value $savePath
Send-KeyPress "^v"
Send-KeyPress "{ENTER}"
Send-KeyPress "{DOWN}"
Send-KeyPress "{ENTER}"

$timeout = 20
$elapsed = 0

while (!(Test-Path $savePath) -and ($elapsed -lt $timeout)) {
    Start-Sleep -Milliseconds 500
    $elapsed++
}

if (Test-Path $savePath) {
	Write-Output "Access file saved successfully."   
}
else {
	throw "Access file NOT found."
}

# Type text into the document
Send-KeyPress "PM{TAB}Testing{TAB}<$month>{TAB}"
Send-KeyPress "^s"
Send-KeyPress "{ENTER}"
Start-Sleep -Seconds 1

# Close Access
Send-KeyPress "%{F4}"
}
catch {
	Write-Error "$_"

	$processes = Get-Process -Name msaccess -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } 
	if ($processes) { 
		foreach ($process in $processes) { 
			$hWnd = $process.MainWindowHandle 
	        	$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd)) 
	        	if (-not $isMinimized) { 
		        	$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero)) 
	        	} 
		} 
	}
	Exit
}