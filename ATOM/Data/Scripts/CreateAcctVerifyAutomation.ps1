try {
	Import-Module ActiveDirectory
	$month = (Get-Date).ToString("MMM")
	# First name: <current month> 				
	$firstName = (Get-Date).ToString("MMMM")
	# Last name: PM Testing
	$lastName = "PM Testing"
	# User logon name: <mmm>_testing
	$logonName = $month + "_testing"
	# Enter and confirm the default password				
	$pass = 'Pa$$word1234!@#$'
	$password = ConvertTo-SecureString "$pass" -AsPlainText -Force
	$ou = "CN=Users,DC=dev,DC=rtx,DC=ippd"
Write-Output "Creating new user"

	try {
		$usr = Get-ADUser -Filter "SamAccountName -eq '$logonName'"
	}
	catch {}

	if ($usr) {
		$null = Remove-ADUser -Identity $usr.DistinguishedName -Confirm:$false
	}

# create new user
New-ADUser `
    -Name "$firstName $lastName" `
    -GivenName $firstName `
    -Surname $lastName `
    -SamAccountName $logonName `
    -UserPrincipalName "$logonName@dev.rtx.ippd" `
    -AccountPassword $password `
    -Path $ou `
    -Enabled $true `
    -ChangePasswordAtLogon $false

Write-Output "Adding new user to group"
# add to group
Add-ADGroupMember -Identity "dev_users" -Members $logonName

Write-Output "Checking if new user added"
# check if added to domain controllers
$newUser = Get-ADUser -Filter "SamAccountName -eq '$logonName'" -Server DC01
if ($newUser) {
	Write-Output "User created successfully for DC01."
}
else {
	throw "User not found in DC01"
}

$newUser = Get-ADUser -Filter "SamAccountName -eq '$logonName'" -Server DC02
if ($newUser) {
	Write-Output "User created successfully for DC02."
}
else {
	throw "User not found in DC02"
}

# delete previous month's user
$prevMonthAbbr = (Get-Date).AddMonths(-1).ToString("MMM")
$oldLogon = $prevMonthAbbr + "_testing"
$usr = $null
$oldFound = $false
	try {
		$usr = Get-ADUser -Filter "SamAccountName -eq '$oldLogon'"
	}
	catch {}

	if ($usr) {
		$null = Remove-ADUser -Identity $usr.DistinguishedName -Confirm:$false
		$oldFound = $true
	}
$usr = $null
	try {
		$usr = Get-ADUser -Filter "SamAccountName -eq '$oldLogon'"
	}
	catch {}

if ($usr) {
	Write-Output "Deleting last month's user unsuccessful."
}
else {
	if ($oldFound) {
		Write-Output "Deleting last month's user successful."
	}
}

}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	# $edgeProcess = Get-Process -Name msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
	if ($edgeProcess) {
		foreach ($process in $edgeProcess) {
		        $hWnd = $process.MainWindowHandle
	        	$isMinimized = $classType.GetMethod("IsIconic").Invoke($null, @($hWnd))

	        	if (-not $isMinimized) {
		        	$closed = $classType.GetMethod("PostMessage").Invoke($null, @($hWnd, $WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero))
	        	}
		}
	}
	Exit
}