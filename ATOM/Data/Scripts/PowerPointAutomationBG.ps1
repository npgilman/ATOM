try {
$currUser = (whoami) -split '\\' | Select-Object -Last 1
$month = (Get-Date).ToString("MMM")

# Create a new Word Application COM object
$ppt = New-Object -ComObject PowerPoint.Application
#$ppt.Visible = $true

# Add a new document
$document = $ppt.Presentations.Add()
$selection = $document.Slides.Add(1, 1)

# Type "PM Testing <mmm>" into the body of the document
$selection.Shapes.Title.TextFrame.TextRange.Text = "PM Testing <$month>"
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($selection) | Out-Null

# Define the file paths
$basePath = "C:\Users\$currUser\Downloads\"
$pptPath = $basePath + "PowerPoint 2xh2.pptx"
$pdfPath = $basePath + "PowerPoint 2xh2.pdf"

# Save as PPT
$document.SaveAs($pptPath, 11)

if (Test-Path $pptPath) {
    Write-Output "PPT file saved successfully."   
} else {
    throw "PPT file NOT found."
}

# Save as PDF (*.pdf)
$document.SaveAs($pdfPath, 32)

if (Test-Path $pdfPath) {
    Write-Output "PDF file saved successfully."   
} else {
    throw "PDF file NOT found."
}

# close doc
$document.Close()
# quit if no other docs open
if ($ppt.Presentations.Count -eq 0) {
	$ppt.Quit()
}

# release COM objects
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($document) | Out-Null
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($ppt) | Out-Null
[GC]::Collect()
[GC]::WaitForPendingFinalizers()
}
catch {
	Write-Error "$_"
	if ($document) {
		$document.Close()
	}
	if ($ppt.Presentations.Count -eq 0) {
		$ppt.Quit()
	}
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($document) | Out-Null
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($ppt) | Out-Null
	[GC]::Collect()
	[GC]::WaitForPendingFinalizers()
	Exit
}