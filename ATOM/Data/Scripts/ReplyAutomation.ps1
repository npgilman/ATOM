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
	while (-not $foundEmail -and $elapsed -lt ($timeout * 2)) {
		Start-Sleep -Milliseconds 500
		$elapsed++
		$inbox = $namespace.GetDefaultFolder(6)
		$emails = $inbox.Items

		# no emails in inbox, return if checking if deleted
		if (($emails.Count -eq 0) -and (-not $emailThere)) {
			Write-Host "No emails in inbox."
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
			Write-Host "Email not found."
			return $null
		}
	}
	return $foundEmail
}

function Check-Inbox-Base {
	param(
		[int]$timeout1
	)
	# only checks if email is there
	$elapsed = 0
	$foundEmail = $null
	while (-not $foundEmail -and $elapsed -lt ($timeout1 * 2)) {
		Start-Sleep -Milliseconds 500
		$elapsed++
		$inbox = $namespace.GetDefaultFolder(6)
		$emails = $inbox.Items
		foreach ($email in $emails) {
			# email is in inbox
			if ($email.Subject -eq "$subject0") {
	        		Write-Host "Email found: $subject0."
				$foundEmail = $email
	        		return $foundEmail
			}
		}
	}
	return $null
}

# close outlook if open then open outlook and make it visible
Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force

$outlook = New-Object -ComObject Outlook.Application
$namespace = $outlook.GetNamespace("MAPI")
$namespace.Logon("user1", $null, $true, $true)

# get curr account
$currUser = ($outlook.Session.Accounts | Select-Object -First 1).SmtpAddress
$subject0 = "Reply to Me"

# find email to reply to
$email = Check-Inbox-Base 3
# email to reply to not already in inbox
if (-not $email) {
	# create & send email
	$mail = $outlook.CreateItem(0)

	$mail.To = "user2@dev.rtx.ippd; $currUser; user1@dev.rtx.ippd"
	$mail.Subject = "$subject0"

	$mail.Body = "base email for replying to in test"
	Write-Output "Sending email to reply to."
	$mail.Send()
	Write-Output "Email sent."
	$email = Check-Inbox-Base 20
}
if (-not $email) {
	throw "Email to reply to not found."
}

Write-Output "Before starting email."
# reply to email including all recipients				
$reply = $email.ReplyAll()

$subject = "RE: $subject0"
$reply.Subject = "$subject"
$null = $reply.Recipients.Add($currUser)
$reply.Body = "Sent at $currDateTime"
Write-Output "Before sending $subject."

# Send the email
$reply.Send()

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
	throw "Email not received in 20 seconds: $subject."
}
else {
	Write-Output "Deleting $subject."
	$foundEmail.Delete()
	Start-Sleep -Seconds 2
}

# ensure email was deleted
$foundEmail = Check-Inbox 0
if ($foundEmail) {
	throw "Email not deleted in 20 seconds: $subject."
}
else {
	Write-Output "$subject deleted."
}

# clean up COM
$namespace.Logoff()
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($reply) | Out-Null
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($namespace) | Out-Null
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($outlook) | Out-Null
[GC]::Collect()
[GC]::WaitForPendingFinalizers()

Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force
}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	# clean up COM
	$namespace.Logoff()
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($reply) | Out-Null
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($namespace) | Out-Null
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($outlook) | Out-Null
	[GC]::Collect()
	[GC]::WaitForPendingFinalizers()
	Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force
	Exit
}