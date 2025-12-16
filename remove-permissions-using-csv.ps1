# PowerShell Script to Remove Mailbox Folder Permissions Based on CSV Audit
#todo: add logic to remove permissions for the Top of Information Store folder
#todo: add logic to reset the default and anonymous permissions to none.

# 1. DEFINE VARIABLES
$CsvPath = ".\MailboxFolderPermissionsAudit.csv"

# Import the CSV
if (-not (Test-Path $CsvPath)) {
    Write-Host "ERROR: CSV file not found at $CsvPath" -ForegroundColor Red
    exit
}

$PermissionsToRemove = Import-Csv $CsvPath
Write-Host "Loaded $($PermissionsToRemove.Count) permissions to remove from CSV."
Write-Host "WARNING: This will remove all permissions listed in the CSV. Proceed with caution.`n"

$SuccessCount = 0
$FailCount = 0

foreach ($Row in $PermissionsToRemove) {
    # Build the folder identity path
    $FolderPath = $Row.FolderPath -replace "^/", "" -replace "/", "\"
    $FolderIdentity = "$($Row.Mailbox):\$FolderPath"
    
    Write-Host "Removing: $($Row.UserWithAccess) from $($Row.Mailbox) - $($Row.FolderPath)" -ForegroundColor Yellow
    
    try {
        Remove-MailboxFolderPermission -Identity $FolderIdentity -User $Row.UserWithAccess -Confirm:$false -ErrorAction Stop
        Write-Host "  SUCCESS" -ForegroundColor Green
        $SuccessCount++
    }
    catch {
        Write-Host "  FAILED: $($_.Exception.Message)" -ForegroundColor Red
        $FailCount++
    }
}

Write-Host "`n*** Removal Process Complete ***" -ForegroundColor Green
Write-Host "Successful removals: $SuccessCount" -ForegroundColor Green
Write-Host "Failed removals: $FailCount" -ForegroundColor Red