# PowerShell Script to Audit All Explicit Mailbox Folder Permissions

# This script finds every folder in every user mailbox and lists who has 
# explicit permissions (i.e., permissions beyond the default Free/Busy sharing).

#todo: add logic to audit permissions for the Top of Information Store folder
#todo: add logic to validate the default and anonymous permissions are set to none.


$date = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
$AuditFilePath = ".\MailboxFolderPermissionsAudit_$date.csv"
$Mailboxes = Get-Mailbox -Filter {RecipientTypeDetails -eq "UserMailbox"} -ResultSize Unlimited
$PermissionsReport = @()

Write-Host "Starting audit of explicit mailbox folder permissions for $($Mailboxes.Count) mailboxes..."
Write-Host "This process may take significant time depending on the number of mailboxes and folders."

foreach ($Mailbox in $Mailboxes) {
    Write-Host "Processing Mailbox: $($Mailbox.PrimarySmtpAddress)"

    try {
        $Folders = Get-MailboxFolderStatistics -Identity $Mailbox.Identity -FolderScope All

        foreach ($Folder in $Folders) {
            if ($Folder.FolderPath -eq "/Top of Information Store") {
                continue
            }

            $FolderPath = $Folder.FolderPath -replace "^/", "" -replace "/", "\"
            $FullIdentity = "$($Mailbox.PrimarySmtpAddress):\$FolderPath"

            try {
                $Permissions = Get-MailboxFolderPermission -Identity $FullIdentity -ErrorAction Stop

                $ExplicitPermissions = $Permissions | Where-Object { 
                    $user = $_.User.ToString()
                    $user -notin @("Default", "Anonymous") -and 
                    $user -ne $Mailbox.DisplayName
                }

                if ($ExplicitPermissions) {
                    foreach ($Perm in $ExplicitPermissions) {
                        $PermissionsReport += [PSCustomObject]@{
                            Mailbox       = $Mailbox.PrimarySmtpAddress
                            FolderPath    = $Folder.FolderPath
                            FolderType    = $Folder.FolderType
                            UserWithAccess = $Perm.User.ToString()
                            AccessRights  = $Perm.AccessRights -join ";"
                        }
                    }
                }
            }
            catch {
                # Silently skip folders that can't be queried
            }
        }
    }
    catch {
        Write-Warning "Could not process mailbox $($Mailbox.PrimarySmtpAddress): $($_.Exception.Message)"
    }
}

$PermissionsReport | Export-Csv $AuditFilePath -NoTypeInformation

Write-Host "`n*** Audit Complete ***" -ForegroundColor Green
Write-Host "Report saved to: $AuditFilePath" -ForegroundColor Green
Write-Host "Total explicit permissions found: $($PermissionsReport.Count)" -ForegroundColor Green