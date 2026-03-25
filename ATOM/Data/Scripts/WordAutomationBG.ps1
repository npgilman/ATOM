try {
$currUser = (whoami) -split '\\' | Select-Object -Last 1
$month = (Get-Date).ToString("MMM")

# Create a new Word Application COM object
$word = New-Object -ComObject Word.Application
$word.Visible = $true

# Add a new document
$document = $word.Documents.Add()

# Type "PM Testing <month>" into the body of the document
$selection = $word.Selection
$selection.TypeText("PM Testing <$month>")
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($selection) | Out-Null

# Define the file paths
$basePath = "C:\Users\$currUser\Downloads\"
$docxPath = $basePath + "Word 2xh2.docx"
$pdfPath = $basePath + "Word 2xh2.pdf"
$rtfPath = $basePath + "Word 2xh2.rtf"

# Save as Word Document (*.docx)
$document.SaveAs($docxPath, 16)

if (Test-Path $docxPath) {
    Write-Output "Word file saved successfully."   
} else {
    throw "Word file NOT found."
}

# Save as PDF (*.pdf)
$document.SaveAs($pdfPath, 17)

if (Test-Path $pdfPath) {
    Write-Output "PDF file saved successfully."   
} else {
    throw "PDF file NOT found."
}

# Save as Rich Text Format (*.rtf)
$document.SaveAs($rtfPath, 6)

if (Test-Path $rtfPath) {
    Write-Output "RTF file saved successfully."   
} else {
    throw "RTF file NOT found."
}

# close doc
$document.Close()
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($document) | Out-Null
# quit if no other docs open
if ($word.Documents.Count -eq 0) {
	$word.Quit()
}

# release COM objects
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($word) | Out-Null
[GC]::Collect()
[GC]::WaitForPendingFinalizers()
}
catch {
	Write-Error "$_"
	if ($document) {
		$document.Close()
	}
	if ($word.Documents.Count -eq 0) {
		$word.Quit()
	}
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($document) | Out-Null
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($word) | Out-Null
	[GC]::Collect()
	[GC]::WaitForPendingFinalizers()
	Exit
}