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
		public static extern bool SetForegroundWindow(IntPtr hWnd);  
		[DllImport("user32.dll")] 
		public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
} 
"@
Add-Type -TypeDefinition $classDefinition 
$types = [System.AppDomain]::CurrentDomain.GetAssemblies() | ForEach-Object { $_.GetTypes() }  
$classType = $types | Where-Object { $_.Name -eq $className } 
$classInstance = [Activator]::CreateInstance($classType) 

$currUser = (whoami) -split '\\' | Select-Object -Last 1
$currDateTime = $(Get-Date)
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

function Check-Inbox {
	param (
		[boolean]$emailThere
	)
	# bool tells me if i want the email to be there (true) or not (false)
	$timeout = 20
	$elapsed = 0
	$foundEmail = $null
	while (-not $foundEmail -and $elapsed -lt $timeout) {
		Start-Sleep -Milliseconds 500
		$elapsed++
		$inbox = $namespace.GetDefaultFolder(6)
		$emails = $inbox.Items

		# no emails in inbox, return if checking if deleted
		if (($emails.Count -eq 0) -and (-not $emailThere)) {
			return $null
		}
		foreach ($email in $emails) {
			# email is in inbox
			if (($email.Subject -like "*$subject*") -and ($email.Body -like "*$currDateTime*")) {
	        		Write-Host "Email found: $subject at $currDateTime."
				$foundEmail = $email
				# return if checking email received
				if ($emailThere -or ($elapsed -eq $timeout)) {
		        		return $foundEmail
				} # if checking email deleted
				else {
					# restart while loop
					$foundEmail = $null
					break
				}
			}
		}
		# email not found in foreach, return if checking email deleted
		if (($foundEmail -eq $null) -and (-not $emailThere)) {
			return $null
		}
	}
	return $foundEmail
}

# close outlook if open then open outlook and make it visible
Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force

$outlook = New-Object -ComObject Outlook.Application
$namespace = $outlook.GetNamespace("MAPI")
$namespace.Logon("user1", $null, $true, $true)

# get curr account
$currUser = ($outlook.Session.Accounts | Select-Object -First 1).SmtpAddress

Write-Output "Before starting email."
# Prepare an email with other user and self as the recipients				
$mail = $outlook.CreateItem(0)

$subject = "Valid Attachment Test"
Write-Output "Before adding to email."
$mail.To = "user2@dev.rtx.ippd; user1@dev.rtx.ippd; $currUser"
$mail.Subject = "$subject"

# Attach a file				
[void]$mail.Attachments.Add("\\fs01.dev.rtx.ippd\Share\Word 2xh2.pdf")
$mail.Body = "Sent at $currDateTime"
Write-Output "Before sending $($mail.Subject)."

# Send the email
$mail.Send()

Start-Sleep -Seconds 1
Write-Output "After sending email."

# wait until outbox is empty
$outbox = $namespace.GetDefaultFolder(4)
$outboxItems = $outbox.Items
$timeout = 20
$elapsed = 0
while (($outboxItems.Count -gt 0) -and ($elapsed -lt $timeout)) {
	Start-Sleep -Milliseconds 500
	$elapsed++
}

if ($outboxItems.Count -gt 0) {
	throw "Items in outbox did not send in under $timeout seconds."
}

# verify it was received
$foundEmail = Check-Inbox 1
Start-Sleep -Seconds 1

if (-not $foundEmail) {
	throw "Email not received in 10 seconds: $subject."
}
else {
	Write-Output "Deleting $subject."
	$foundEmail.Delete()
	Start-Sleep -Seconds 2
}

# ensure email was deleted
$foundEmail = Check-Inbox 0
if ($foundEmail) {
	throw "Email not deleted in 10 seconds: $subject."
}
else {
	Write-Output "$subject deleted."
}

# clean up COM
$namespace.Logoff()
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($mail) | Out-Null
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($namespace) | Out-Null
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($outlook) | Out-Null
[GC]::Collect()
[GC]::WaitForPendingFinalizers()

Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force

}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	$namespace.Logoff()
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($mail) | Out-Null
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($namespace) | Out-Null
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($outlook) | Out-Null
	[GC]::Collect()
	[GC]::WaitForPendingFinalizers()
	Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force
	Exit
}