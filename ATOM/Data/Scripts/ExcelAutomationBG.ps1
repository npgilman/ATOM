try {
$currUser = (whoami) -split '\\' | Select-Object -Last 1
$month = (Get-Date).ToString("MMM")

# Create a new Word Application COM object
$excel = New-Object -ComObject Excel.Application
$excel.Visible = $true

$excel.DisplayAlerts = 0  # Disable pop-ups 

# Add a new document
$document = $excel.Workbooks.Add()

# Type "PM Testing <mmm>" into the body of the document
$selection = $document.Sheets.Item(1)
$selection.Cells.Item(1, 1).Value = "PM Testing <$month>"
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($selection) | Out-Null

# Define the file paths
$basePath = "C:\Users\$currUser\Downloads\"
$xlsxPath = $basePath + "Excel 2xh2.xlsx"
$pdfPath = $basePath + "Excel 2xh2.pdf"

# Save as default
$document.SaveAs($xlsxPath, 51)

if (Test-Path $xlsxPath) {
	Write-Output "Excel file saved successfully."   
}
else {
	throw "Excel file NOT found."
}

# Save as PDF (*.pdf)
$document.ExportAsFixedFormat(0, $pdfPath)

if (Test-Path $pdfPath) {
	Write-Output "PDF file saved successfully."   
}
else {
	throw "PDF file NOT found."
}

# close doc
$document.Close()
# quit if no other docs open
if ($excel.Worksheets.Count -eq 0) {
	$excel.Quit()
}

# release COM objects
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($document) | Out-Null
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($excel) | Out-Null
[GC]::Collect()
[GC]::WaitForPendingFinalizers()
}
catch {
	Write-Error "$_"
	if ($document) {
		$document.Close()
	}
	if ($excel.Workbooks.Count -eq 0) {
		$excel.Quit()
	}
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($document) | Out-Null
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($excel) | Out-Null
	[GC]::Collect()
	[GC]::WaitForPendingFinalizers()
	Exit
}