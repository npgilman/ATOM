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
		[DllImport("user32.dll")] 
		public static extern bool GetWindowText(IntPtr hWnd, System.Text.StringBuilder text, int count); 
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
		[boolean]$emailThere,
		[int]$timeout = 15
	)
	# bool tells me if i want the email to be there (true) or not (false)
	$elapsed = 0
	$foundEmail = $null
	while (-not $foundEmail -and $elapsed -lt $timeout) {
		Start-Sleep -Seconds 1
		$elapsed++
		Write-Host $elapsed
		$inbox = $namespace.GetDefaultFolder(6)
		$emails = $inbox.Items

		# no emails in inbox, return if checking if deleted
		if (($emails.Count -eq 0) -and (-not $emailThere)) {
			return $null
		}
		foreach ($email in $emails) {
			# email is in inbox
			if (($email.Subject -eq "$subject")) {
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
$defFolder = $namespace.GetDefaultFolder(6)
$explorer = $defFolder.GetExplorer()
$explorer.Display()

# set as foreground window, can only have 1 Outlook
$process = Get-Process -Name outlook -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
if ($process) { 
       	$hWnd = $process.MainWindowHandle 
	Write-Output "Found Outlook window: $($process.MainWindowTitle)" 
	# set app as active window 
	$active = $classType.GetMethod("SetForegroundWindow").Invoke($classInstance, @($hWnd))
}
else {
	Write-Output "No Outlook found."
}
if (!$active) {
	throw "Could not focus Outlook."
}
else {
	Write-Output "Outlook active."
}

# get curr account
$namespace = $outlook.GetNamespace("MAPI")
$currUser = ($outlook.Session.Accounts | Select-Object -First 1).SmtpAddress
Write-Output "Default Sending Email: $currUser."

Write-Output "Turning on automatic replies"
$autoReply = $false
# turn on automatic replies and add messasges for inside/outside org
$internalMessage = "Internal auto-reply message: Out of office."
$externalMessage = "External auto-reply message: Out of office."
Send-KeyPress "%f"
Send-KeyPress "i"
Send-KeyPress "o"
Send-KeyPress "s"
Send-KeyPress "{TAB 12}"
Set-Clipboard -Value $internalMessage
Send-KeyPress "^v"
Send-KeyPress "{TAB}{RIGHT}"
Send-KeyPress "{TAB}"
Send-KeyPress "s"
Send-KeyPress "{TAB 14}"
Set-Clipboard -Value $externalMessage
Send-KeyPress "^v"
Send-KeyPress "{TAB}{ENTER}"
$autoReply = $true

Write-Output "Before starting email."
# prepare an email with other user and self as the recipients				
$mail = $outlook.CreateItem(0)

$subject = "Auto Replies at $currDateTime"
Write-Output "Before adding to email."
$mail.To = "user2@dev.rtx.ippd; user1@dev.rtx.ippd; $currUser"
$mail.Subject = "$subject"

# attach body				
$mail.Body = "Sent at $currDateTime"
Write-Output "Before sending $($mail.Subject)."

# Send the email
$mail.Send()

Start-Sleep -Seconds 1
Write-Output "After sending email."

# wait until outbox is empty
$outbox = $namespace.GetDefaultFolder(4)
$outboxItems = $outbox.Items
$timeout = 10
$elapsed = 0
while (($outboxItems.Count -gt 0) -and ($elapsed -lt $timeout)) {
	Write-Output "There are $($outboxItems.Count) email(s) in the Outbox."
	Start-Sleep -Seconds 1
	$elapsed++
}

if ($outboxItems.Count -gt 0) {
	throw "Items in outbox did not send in under $timeout seconds."
}

# verify it was received
$foundEmail = Check-Inbox 1
Start-Sleep -Seconds 1

if (-not $foundEmail) {
	throw "Email not received in 15 seconds: $subject."
}

# delete emails
Write-Output "Deleting $subject."
$foundEmail.Delete()
Start-Sleep -Seconds 1

# verify automatic reply email received
$subject = "Automatic reply: " + $subject
Write-Output "$subject"
$foundEmail = Check-Inbox 1
Start-Sleep -Seconds 1

if (-not $foundEmail) {
	throw "Email not received in 15 seconds: $subject."
}

# delete emails
Write-Output "Deleting $subject."
$foundEmail.Delete()

# set as foreground window, can only have 1 Outlook
$process = Get-Process -Name outlook -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
if ($process) { 
       	$hWnd = $process.MainWindowHandle 
	Write-Output "Found Outlook window: $($process.MainWindowTitle)" 
	# set app as active window 
	$active = $classType.GetMethod("SetForegroundWindow").Invoke($classInstance, @($hWnd))
}
else {
	Write-Output "No Outlook found."
}
if (!$active) {
	throw "Could not focus Outlook."
}
else {
	Write-Output "Outlook active."
}

# resetting to no auto replies
Write-Output "Turning off automatic replies"
Send-KeyPress "%f"
Send-KeyPress "i"
Send-KeyPress "b"
$autoReply = $false

Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force

}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	if ($autoReply) {
		Write-Output "Turning off automatic replies"
		Send-KeyPress "%f"
		Send-KeyPress "i"
		Send-KeyPress "b"
	}
	Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force
	Exit
}