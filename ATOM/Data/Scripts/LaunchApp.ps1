param(
	[string]$appName,
	[int]$timeout = 10,
	[int]$delay = 400
)
# utilizes search function to launch any app downloaded on computer
# user cannot interact with system while running script since it requires key presses
# the app cannot have other instances visible
# can have user add timeout as general time they want to wait for step to complete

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

function Wait-ForApp {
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
  
	throw "$appName did not open within $timeout seconds."
}

if (!$appName) {
	throw "appName required."
}

# only one Outlook instance can be open at once
if ($appName.ToUpper() -eq "OUTLOOK") {
	Write-Output "App is Outlook."
	Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force
}

	
Send-KeyPress "^{ESC}"
Send-KeyPress "$appName"
Send-KeyPress "{ENTER}"

# checking user-specified app opens and is visible
Wait-ForApp
}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	Exit
}