param(
	[string]$appName,
	[string]$filePath,
	[int]$timeout = 10,
	[int]$delay = 400
)
# this is for when you are first saving the document, e.g. it doesn't already exist at a file path and you need to define the path
# also for saving files as types aside from default (PDF, RTF, etc., does not support all types currently)
# overwrites existing doc at given file path if exists
# Word, PPT, Excel, Notepad
# Excel: you cannot save an empty excel workbook as a PDF and SHOULD press enter/tab after any text is entered

try {
Add-Type -AssemblyName Microsoft.Office.Interop.PowerPoint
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
	public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
	[DllImport("user32.dll")]  
	public static extern bool SetForegroundWindow(IntPtr hWnd); // focuses given window
} 
"@ 
Add-Type -TypeDefinition $classDefinition 
$types = [System.AppDomain]::CurrentDomain.GetAssemblies() | ForEach-Object { $_.GetTypes() }  
$classType = $types | Where-Object { $_.Name -eq $className } 
$classInstance = [Activator]::CreateInstance($classType)
$WM_CLOSE = [UInt32]0x0010
$app = $null
$saved = "false"

function Send-KeyPress {
	param(
		[string]$keyPress
	)
	Start-Sleep -Milliseconds $delay
	[System.Windows.Forms.SendKeys]::SendWait($keyPress)
	Start-Sleep -Milliseconds $delay
}

function Get-SaveAsType {
    param (
        [string]$str
    )

    switch ($appName) {
        "Word" {
            switch ($str.ToUpper()) {
                ".DOCX" { return [Microsoft.Office.Interop.Word.WdSaveFormat]::wdFormatDocumentDefault }
                ".PDF" { return [Microsoft.Office.Interop.Word.WdSaveFormat]::wdFormatPDF }
                ".RTF" { return [Microsoft.Office.Interop.Word.WdSaveFormat]::wdFormatRTF }
                ".TXT" { return [Microsoft.Office.Interop.Word.WdSaveFormat]::wdFormatText }
                ".HTML" { return [Microsoft.Office.Interop.Word.WdSaveFormat]::wdFormatHTML }
                default { throw "Unsupported file type for Word" }
            }
        }
        "Excel" {
            switch ($str.ToUpper()) {
                ".XLSX" { return 51 }
                ".PDF" { return 17 }
                default { Write-Error "Unsupported file type for Excel"; return $null }
            }
        }
        "PowerPoint" {
            switch ($str.ToUpper()) {
                ".PPTX" { return [Microsoft.Office.Interop.PowerPoint.PpSaveAsFileType]::ppSaveAsOpenXMLPresentation }
                ".PDF" { return [Microsoft.Office.Interop.PowerPoint.PpSaveAsFileType]::ppSaveAsPDF }
                default { throw "Unsupported file type for PowerPoint" }
            }
        }
        default {
            throw "Unsupported app: $appName"
        }
    }
}

function Focus-App {
	# visible processes w window titles
	$processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }

	# match app name to find process
	foreach ($proc in $processes) {
		Write-Output "Found $appName processes."
		# check if minimized
		$hWnd = $proc.MainWindowHandle
		$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
	       	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized) {
			Write-Output "Focusing $appName."
			$null = $classType.GetMethod("SetForegroundWindow").Invoke($classInstance, @($hWnd))
	        }
	}
}


function AttachToApp {
	$app = [System.Runtime.InteropServices.Marshal]::GetActiveObject("$appName.Application")

	# make sure app that it attaches to is the visible instance
	if ($appName.ToLower() -eq "powerpoint" -or $appName.ToLower() -eq "excel") {
	    Write-Host "Attached to the visible $appName."
	}
	else {
		if ($app.Visible -eq $true -or $app.Visible -eq 1) {
		    Write-Host "Attached to visible $appName."
		} else {
		    # Loop through all running instances (if available)
		    $processes = Get-Process | Where-Object { $_.ProcessName -match $appName }
		    foreach ($proc in $processes) {
		            $instance = [System.Runtime.InteropServices.Marshal]::GetActiveObject("$appName.Application")
		            if ($instance.Visible -eq $true -or $instance.Visible -eq 1) {
	        	        $app = $instance
	                	Write-Host "Attached to visible $appName."
		                break
		            }
		    }
		}

		if ($app.Visible -ne $true -and $app.Visible -ne 1) {
		    throw "No visible instance found."
		}

	}

	#$app.DisplayAlerts = 0  # Disable pop-ups
	return $app
}

function AttachToDoc {
	if ($appName -eq 'Word') {
		$document = $app.ActiveDocument
	} elseif ($appName -eq 'PowerPoint') {
		$document = $app.ActivePresentation
	} elseif ($appName -eq 'Excel') {
		$document = $app.ActiveWorkbook
	}
	else {
		throw "Incompatible type."
	}
	return $document
}

if (!$filePath) {
	throw "File path is required."
}
if (!$appName) {
	throw "App name is required."
}

$str = [System.IO.Path]::GetExtension($filePath)  # file extension
$fileName = [System.IO.Path]::GetFileNameWithoutExtension($filePath)

if ($appName.ToLower() -eq "notepad") {
	# delete file if exists
	if (Test-Path $filePath) {
	    Write-Output "File already exists. Replacing..."
	    Remove-Item -Path $filePath -Force
		if (Test-Path $filePath) {
			throw "Unable to remove $filePath"
		}
		else {
			Write-Output "$filePath removal successful."
		}
	}
	Focus-App
	Start-Sleep -Milliseconds $delay
	Send-KeyPress "^s"
	Start-Sleep -Milliseconds ($delay * 2)
	Set-Clipboard -Value $filePath
	Send-KeyPress "^a^v"
	Send-KeyPress "{ENTER}"

	$elapsed = 0
	while (!(Test-Path $filePath) -and ($elapsed -lt ($timeout * 2))) {
	    Start-Sleep -Milliseconds 500
	    $elapsed++
	}

	if (Test-Path $filePath) {
		Write-Output "$filePath saved successfully."   
	} else {
		throw "$filePath NOT found after $timeout seconds."
	}
}
else {
	$app = AttachToApp
	if ($app -eq $null) {
		throw "App is null."
	}
	$document = AttachToDoc
	if ($document -eq $null) {
		if ($appName.ToLower() -eq "excel") {
			Focus-App
			Send-KeyPress "{ENTER}"
			$app = AttachToApp
			if ($app -eq $null) {
				throw "App is null."
			}
			$document = AttachToDoc
			if ($app -eq $null) {
				throw "Document is null."
			}
		}
		else {
			throw "Document is null."
		}
	}

	$type = Get-SaveAsType -str $str
	if ($str.ToUpper() -eq ".PDF" -and $appName.ToLower() -eq "powerpoint") {
		if ($document.Slides.Count -lt 1) {
			throw "Cannot save PowerPoint as PDF if there are no slides."
		}
		
	}
	if ($str.ToUpper() -eq ".PDF" -and $appName.ToLower() -eq "excel") {
		$document.ExportAsFixedFormat(0, $filePath)
	}
	else {
		$document.SaveAs($filePath, $type)
	}
	if (Test-Path $filePath) {
		Write-Output "$filePath saved successfully."   
	} else {
		throw "$str file NOT found."
	}
}

}
catch {
	Write-Output "Error found!"
	Write-Error "$_"

	if ($document) {
		$document.Close()
		[System.Runtime.InteropServices.Marshal]::ReleaseComObject($document) | Out-Null
	}
	

	# visible processes w window titles
	$processes = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" }
	# match app name to find process
	foreach ($proc in $processes) {
		# check if minimized
		$hWnd = $proc.MainWindowHandle
		$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))
	       	if ($proc.MainWindowTitle -match [regex]::Escape($appName) -and !$isMinimized) {
	                # close window
			$null = $classType.GetMethod("SetForegroundWindow").Invoke($classInstance, @($hWnd))
			$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero))
			if ($closed) {
				Start-Sleep -Milliseconds ($delay * 1.25)
				$process = Get-Process | Where-Object { $_.MainWindowHandle -eq $hWnd }
				if ($process -ne $null) {
					Send-KeyPress "{RIGHT}{ENTER}"
				}
				Write-Output "Closed $appName."
			}
	        }
	}

	if ($app) {
		[System.Runtime.InteropServices.Marshal]::ReleaseComObject($app) | Out-Null
	}
	[GC]::Collect()
	[GC]::WaitForPendingFinalizers()
	Exit
}