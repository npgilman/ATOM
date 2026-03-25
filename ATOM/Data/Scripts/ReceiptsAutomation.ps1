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
		[boolean]$readReceipt = 0,
		[boolean]$deliverReceipt = 0
	)
	if ($readReceipt) {
		$subject = "Read: $subject"
	}
	if ($deliverReceipt) {
		$subject = "Delivered: $subject"
	}
	# bool tells me if i want the email to be there (true) or not (false)
	$timeout = 30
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
			if (($email.Subject -eq "$subject") -and ($email.Body -like "*$currDateTime*")) {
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

# 2 - access registry editor to adjust receipt preferences
$RegPath = "HKCU:\Software\Microsoft\Office\16.0\Outlook\Preferences"

$oldRead = (Get-ItemProperty -Path $RegPath -Name "ReadReceipt").ReadReceipt
$oldDeliver = (Get-ItemProperty -Path $RegPath -Name "DeliveryReceipt").DeliveryReceipt

Set-ItemProperty -Path $RegPath -Name "ReadReceipt" -Value 1
Set-ItemProperty -Path $RegPath -Name "DeliveryReceipt" -Value 1

# 3 - send email
$outlook = New-Object -ComObject Outlook.Application
$namespace = $outlook.GetNamespace("MAPI")
$namespace.Logon("user1", $null, $true, $true)

# get curr account
$currUser = ($outlook.Session.Accounts | Select-Object -First 1).SmtpAddress

Write-Output "Before starting email."
# Prepare an email with other user and self as the recipients				
$mail = $outlook.CreateItem(0)

$subject = "Receipts at $currDateTime"
Write-Output "Before adding to email."
$mail.To = "user2@dev.rtx.ippd; user1@dev.rtx.ippd; $currUser"
$mail.Subject = "$subject"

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
	throw "Email not received in 15 seconds: $subject."
}

# if asks user if ok with sending receipt when opening email
$job1 = Start-Job -ScriptBlock {
	Add-Type -AssemblyName System.Windows.Forms
	function Approve-Read {
		Add-Type -TypeDefinition @"
        	using System;
	        using System.Runtime.InteropServices;
        	public class WinAPI {
	            [DllImport("user32.dll")]
        	    public static extern bool SetForegroundWindow(IntPtr hWnd);
	        }
"@
		while ($true) {
			Start-Sleep -Seconds 1
			$window = Get-Process -Name "OUTLOOK" 
			if ($window) {
				$active = [WinAPI]::SetForegroundWindow($window.MainWindowHandle)
				if ($active) {
					[System.Windows.Forms.SendKeys]::SendWait("{ENTER}")
				}
				else {
					throw "Unable to approve read receipt."
				}
			}
		}
	}
	Approve-Read
}

# 4 - read email
$foundEmail.UnRead = 0
$foundEmail.Save()

Stop-Job -Job $job1
Remove-Job -Job $job1 -Force

# 5 - verify read & delivered receipts

# delivered
$deliver = Check-Inbox 1 0 1
Start-Sleep -Seconds 1

if (-not $deliver) {
	throw "Delivery receipt not received in 15 seconds."
}
else {
	$deliver.Delete()
}

# read
$read = $null
$elapsed = 0
while (-not $read -and $elapsed -lt 4) {
	$read = Check-Inbox 1 1 0
	$elapsed++
}
Start-Sleep -Seconds 1

if (-not $read) {
	throw "Read receipt not received in 60 seconds."
}
else {
	$read.Delete()
}

# delete emails
Write-Output "Deleting $subject."
$foundEmail.Delete()
Start-Sleep -Seconds 2

# resetting to not receive receipts
Set-ItemProperty -Path $RegPath -Name "ReadReceipt" -Value $oldRead
Set-ItemProperty -Path $RegPath -Name "DeliveryReceipt" -Value $oldDeliver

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
	# clean up COM
	$namespace.Logoff()
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($mail) | Out-Null
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($namespace) | Out-Null
	[System.Runtime.InteropServices.Marshal]::ReleaseComObject($outlook) | Out-Null
	[GC]::Collect()
	[GC]::WaitForPendingFinalizers()
	Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force
	if ($job1.State -eq "Running") {
		Stop-Job -Job $job1
		Remove-Job -Job $job1 -Force
	}
	Exit
}