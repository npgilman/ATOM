try {

Add-Type -AssemblyName System.Data

# open SQL Server Management Studio (SSMS)
# connect to local SQL instance:
# Server Type: Database Engine, Server Name: FS01\SQLEXPRESS Auth: Windows Authentication, User name: ADMIN\admt4_<your tier 4 account>
# define connection string
$password = 'Pa$$word1234!@#$'
$connectionString = "Server=FS01\SQLEXPRESS;User Id=admadmin1;Password=$password;Integrated Security=True;Encrypt=True;TrustServerCertificate=True;Initial Catalog=master;"

# create & open connection, Navigate to Databases > System Databases, query master
$connection = New-Object System.Data.SqlClient.SqlConnection
$connection.ConnectionString = $connectionString			
$connection.Open()
Write-Output "Connected successfully to SQL Server."

# In the New Query window, input SELECT * FROM SYSPROCESSES and click the green arrow to execute 				
$command = $connection.CreateCommand()
$command.CommandText = "SELECT * FROM SYSPROCESSES"
$reader = $command.ExecuteReader()

$numLines = 0
while ($reader.Read()) {
	$numLines++
}

Write-Output "$numLines lines were returned."

# Navigate to File > Exit, don't save changes
$reader.Close()
$connection.Close()
Write-Output "Closed connection."

}
catch {
	Write-Output "Error found!"
	Write-Error "$_"
	if ($connection) {$connection.Close()}
	Exit
}