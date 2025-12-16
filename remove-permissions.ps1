# PowerShell Script to Remove All Explicit Mailbox Folder Permissions
#todo: add logic to remove permissions for the Top of Information Store folder
#todo: add logic to reset the default and anonymous permissions to none.

# 1. DEFINE VARIABLES
$Mailboxes = Get-Mailbox -Filter {RecipientTypeDetails -eq "UserMailbox"} -ResultSize Unlimited

Write-Host "Starting removal of explicit mailbox folder permissions for $($Mailboxes.Count) mailboxes."
Write-Host "WARNING: This will remove ALL custom permissions. Proceed with caution."

# Loop through each user mailbox
foreach ($Mailbox in $Mailboxes) {
    Write-Host "Processing Mailbox: $($Mailbox.PrimarySmtpAddress)"

    try {
        $FolderStats = Get-MailboxFolderStatistics -Identity $Mailbox.Identity -FolderScope All

        foreach ($Folder in $FolderStats) {
            if ($Folder.FolderPath -eq "/Top of Information Store") {
                continue
                #work out logic to audit and remove permissions for this folder
            }

            $FolderPath = $Folder.FolderPath -replace "^/", "" -replace "/", "\"
            $FolderIdentity = "$($Mailbox.PrimarySmtpAddress):\$FolderPath"

            try {
                $Permissions = Get-MailboxFolderPermission -Identity $FolderIdentity -ErrorAction Stop

                $ExplicitUsersToRemove = $Permissions | Where-Object {
                    $user = $_.User.ToString()
                    $user -notin @("Default", "Anonymous") -and 
                    $user -ne $Mailbox.DisplayName
                }

                if ($ExplicitUsersToRemove) {
                    Write-Host "  Found explicit permission(s) on: $($Folder.FolderPath)" -ForegroundColor DarkYellow
                    
                    foreach ($Perm in $ExplicitUsersToRemove) {
                        Remove-MailboxFolderPermission -Identity $FolderIdentity -User $Perm.User.ToString() -Confirm:$false
                        Write-Host "    - Removed: $($Perm.User.ToString())" -ForegroundColor Red
                    }
                }
            }
            catch {
                # Skip folders that can't be queried. Improve error handling in future.
            }
        }
    }
    catch {
        Write-Warning "Could not process mailbox $($Mailbox.PrimarySmtpAddress): $($_.Exception.Message)"
    }
}

Write-Host "`n*** Removal Process Complete ***" -ForegroundColor Green