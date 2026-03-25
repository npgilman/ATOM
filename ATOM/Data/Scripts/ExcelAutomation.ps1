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

# Launch Microsoft Excel
$null = [System.Diagnostics.Process]::Start("excel")

$timeout = 20 
$elapsed = 0 
$visibleFound = $false 
while ($elapsed -lt $timeout -and -not $visibleFound) { 
	Start-Sleep -Milliseconds 500
	$processes = Get-Process -Name excel -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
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
	throw "No Excel window visible." 
}
if ($active) {
	Write-Output "Microsoft Excel active."
}
else {
	throw "Microsoft Excel not active."
} 

	# Add a new document
	Start-Sleep -Seconds 3
	Send-KeyPress "{ENTER}"

	# Type text into the document
	Send-KeyPress "PM Testing <$month>"

	# Save the document
	$savePath = "C:\Users\$currUser\Downloads\Excel 2xh2.xlsx"
	$pdfPath = "C:\Users\$currUser\Downloads\Excel 2xh2.pdf"

	# delete files if exist
	if (Test-Path $savePath) {
	    Write-Output "File already exists. Replacing..."
	    Remove-Item -Path $savePath -Force
		if (Test-Path $savePath) {
			throw "Unable to remove $savePath"
		}
		else {
			Write-Output "Excel file removal successful."
		}
	}
	if (Test-Path $pdfPath) {
	    Write-Output "File already exists. Replacing..."
	    Remove-Item -Path $pdfPath -Force
		if (Test-Path $pdfPath) {
			throw "Unable to remove $pdfPath"
		}
		else {
			Write-Output "PDF file removal successful."
		}
	}

	# save as excel
	Send-KeyPress "%f"
	Send-KeyPress "a"
	Send-KeyPress "o"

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
	if ($text.Contains(".xlsx") -or $text -eq "c" -or $text -eq "a") {
		Write-Output "$text & save dialog"
		$saveDialog = $true
	}
}
if (!$saveDialog) {
	throw "Save dialog did not open in 10 seconds."
}

	Set-Clipboard -Value $savePath
	Send-KeyPress "^v"
	Send-KeyPress "{ENTER}"

	$timeout = 20
	$elapsed = 0

	while (!(Test-Path $savePath) -and ($elapsed -lt $timeout)) {
	    Start-Sleep -Milliseconds 500
	    $elapsed++
	}

	if (Test-Path $savePath) {
		Write-Output "Excel file saved successfully."   
	} else {
		throw "Excel file NOT found."
	}

	# save as pdf
	Send-KeyPress "%f"
	Send-KeyPress "a"
	Send-KeyPress "o"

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
	if ($text.Contains(".xlsx") -or $text -eq "c" -or $text -eq "a") {
		Write-Output "$text & save dialog"
		$saveDialog = $true
	}
}
if (!$saveDialog) {
	throw "Save dialog did not open in 10 seconds."
}

	Set-Clipboard -Value $pdfPath
	Send-KeyPress "^v"
	Send-KeyPress "{TAB}"
	Send-KeyPress "{DOWN 26}"
	Send-KeyPress "{ENTER 2}"

	$timeout = 20
	$elapsed = 0

	while (!(Test-Path $pdfPath) -and ($elapsed -lt $timeout)) {
	    Start-Sleep -Milliseconds 500
	    $elapsed++
	}

	if (Test-Path $pdfPath) {
        	Write-Output "PDF file saved successfully."
	} else {
		throw "PDF file NOT found."
	}

	# check if pdf opened
	$PDFName = "Excel 2xh2.pdf"

	# browser/Edge
	$EdgeTab = Get-Process | Where-Object { $_.MainWindowTitle -like "*$PDFName*" }
	$elapsed = 0
	while (-not $EdgeTab -and $elapsed -lt 3) {
		$EdgeTab = Get-Process | Where-Object { $_.MainWindowTitle -like "*$PDFName*" }
		Start-Sleep -Seconds 1
		$elapsed++
	}
	if ($EdgeTab) {
    		$active0 = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($EdgeTab.MainWindowHandle))
	    	if (-not $active0) {
			throw "Unable to activate PDF window to close."
		}
		else {
			Start-Sleep -Milliseconds 500
	    		Send-KeyPress "^w"
			Start-Sleep -Seconds 2.5
			# refocus
			$processes = Get-Process -Name excel -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
			foreach ($process in $processes) { 
		        	$hWnd = $process.MainWindowHandle 
				$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd)) 
	        		if (-not $isMinimized) { 
	        			Write-Output "Found visible window: $($process.MainWindowTitle)" 
					# set app as active window 
					$active1 = $classType.GetMethod("SetForegroundWindow").Invoke($null, @($process.MainWindowHandle))
					break
				}
			}
			if (-not $active1) {
				throw "Microsoft Excel not active after PDF opened."
			}
			else {
				Write-Output "Microsoft Excel refocused after PDF opened."
			}
		}
	}

	# Close Excel
	Send-KeyPress "%{F4}"
}
catch {
	Write-Error "$_"
	$processes = Get-Process -Name excel -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } 
	if ($processes) { 
		foreach ($process in $processes) { 
			$hWnd = $process.MainWindowHandle 
	        	$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd)) 
	        	if (-not $isMinimized) { 
		        	$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero)) 
				Start-Sleep -Milliseconds 500
				$process = Get-Process | Where-Object { $_.MainWindowHandle -eq $hWnd }
				if ($process -ne $null) {
					Write-Output "Still open."
						Send-KeyPress "n"
				}
				Start-Sleep -Milliseconds 500
				$process = Get-Process | Where-Object { $_.MainWindowHandle -eq $hWnd }
				if ($process -ne $null) {
					Write-Output "Still open."
					Send-KeyPress "{ENTER 2}y"
					Start-Sleep -Milliseconds 500
					$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero))
				}
	        	} 
		} 
	}
	Exit
}