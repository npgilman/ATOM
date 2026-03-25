param(
	[string]$appName,
	[int]$timeout = 10,
	[int]$delay = 400
)
# make the given app full screen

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
	public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow); // change window size
} 
"@ 
Add-Type -TypeDefinition $classDefinition 
$types = [System.AppDomain]::CurrentDomain.GetAssemblies() | ForEach-Object { $_.GetTypes() }  
$classType = $types | Where-Object { $_.Name -eq $className } 
$classInstance = [Activator]::CreateInstance($classType) 

if (!$appName) {
	throw "App name required."
}

	$SW_MAXIMIZE = 3;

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

$fullscreen = $classType.GetMethod("ShowWindow").Invoke($classInstance, @($hWnd, $SW_MAXIMIZE))

if (!$fullscreen) {
	throw "Unable to make $appName fullscreen."
}

}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	Exit
}