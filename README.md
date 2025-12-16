

# Exchange Online Internal Mailbox Permissions Audit

A PowerShell-based solution for auditing and managing internal mailbox folder permissions in Microsoft Exchange Online environments.

## Overview

### Background

Microsoft Exchange Online supports mailbox folder permissions (for example, Calendar, Inbox, Contacts) between internal users by design. There is no tenant-wide policy or configuration setting that fully disables internal mailbox folder sharing at the platform level.

**Important Note:** Exchange Sharing Policies often cause confusion in this area. Per Microsoft documentation, sharing policies apply only to sharing with users outside the organization, such as:

* Federated organizations
* Anonymous (internet) users
* External email domains

Sharing policies do not control or restrict internal mailbox folder permissions and cannot be used to block internal sharing.

### Platform Limitation

Exchange Online does not provide a supported mechanism to disable internal mailbox folder sharing globally. Internal sharing is governed by:

* Mailbox folder permissions (`Add-MailboxFolderPermission`)
* Delegate access
* Outlook and Outlook on the Web user interfaces
* Administrative role-based access control (RBAC)

### Defensible Enforcement Model

Because internal sharing cannot be disabled at the platform level, organizations must enforce controls through **Defense in Depth**. This addresses the three ways users share data: via the Web (OWA), Command Line (API/PowerShell), and Desktop Clients (Outlook for Win/Mac).

1. **Audit**: Baseline the environment using the script in this repository.
2. **Restrict (RBAC)**: Remove the technical ability to execute sharing commands via PowerShell/API.
3. **Disable (UI)**: Hide "Sharing" and "Permissions" buttons in desktop applications via Intune/GPO.
4. **Monitor**: Continuously audit to detect "leakage" where users find workarounds (e.g., unmanaged devices).

---

## Remediation & Prevention Strategies

### 1. Restricting User RBAC (Server-Side)

You can remove a user's permission to execute the cmdlets that modify folder ACLs. This is effective for Outlook on the Web (OWA) and third-party apps using the Exchange API.  ***Important to note that in my testing I was not able to get this to work in a sandbox environment.***

```powershell
# 1. Create a restricted role based on default user options
New-ManagementRole -Name "NoFolderSharing" -Parent "MyBaseOptions"

# 2. Remove permission management capabilities
Remove-ManagementRoleEntry "NoFolderSharing\Add-MailboxFolderPermission"
Remove-ManagementRoleEntry "NoFolderSharing\Set-MailboxFolderPermission"
Remove-ManagementRoleEntry "NoFolderSharing\Remove-MailboxFolderPermission"

# 3. Create and assign a new Policy
New-RoleAssignmentPolicy -Name "Restricted User Policy" -Roles "NoFolderSharing", "MyContactInformation", "MyRetentionPolicies"
Set-Mailbox -Identity "user@domain.com" -RoleAssignmentPolicy "Restricted User Policy"

```

> [!WARNING]
> **Why this is not ideal:** > * **Desktop Resilience:** Outlook Desktop often uses internal MAPI calls that bypass these RBAC checks; the "Permissions" tab may still function.
> * **User Experience:** If `MyBaseOptions` is stripped too aggressively, users may lose the ability to manage basic settings like Inbox Rules.
> 
> 

### 2. Client-Side UI Restrictions (Windows & macOS)

To prevent sharing in the desktop application, you must disable the UI elements via configuration profiles.

#### **For Windows (Intune/GPO)**

Use Administrative Templates (ADMX) for Microsoft Office:

* **Calendar Sharing:** Set `Disable calendar sharing` to **Enabled**.
* **Folder Permissions:** Use the "Disable commands" policy to block the "Permissions" ribbon and context menu entries.

#### **For macOS (Intune/JAMF)**

Deploy a **Preference Payload** (plist) to the Outlook bundle `com.microsoft.Outlook`.

* Set `DisableCalendarSharing` to `true`.
* Set `DisableDelegateAccess` to `true`.

---

## Features

* **Comprehensive Audit**: Scans all user mailboxes and their folders for explicit permissions.
* **Detailed Reporting**: Generates CSV reports with complete permission details.
* **Progress Tracking**: Real-time progress updates during audit execution.
* **Error Handling**: Gracefully handles inaccessible folders and permission errors.
* **Timestamp-based Output**: Creates uniquely named reports for each audit run.

## Requirements

* PowerShell 5.1 or later
* Exchange Online PowerShell Module
* Exchange Administrator role or equivalent permissions
* Valid Exchange Online connection

## Installation

1. Install the Exchange Online PowerShell Module:

```powershell
Install-Module -Name ExchangeOnlineManagement -Force -AllowClobber

```

2. Clone this repository:

```bash
git clone https://github.com/cb-117/exchange-permissions-audit.git
cd exchange-permissions-audit

```

## Usage

1. Connect to Exchange Online:

```powershell
Connect-ExchangeOnline -UserPrincipalName admin@yourdomain.com

```

2. Run the audit script:

```powershell
.\audit-permissions.ps1

```

## Output

The script generates a CSV file containing:

| Column | Description |
| --- | --- |
| Mailbox | Primary SMTP address of the mailbox owner |
| FolderPath | Path to the folder within the mailbox |
| FolderType | Type of folder (Calendar, Inbox, Contacts, etc.) |
| UserWithAccess | User or group granted explicit permissions |
| AccessRights | Permission level granted |
| SharingPermissionFlags | Additional sharing flags (if any) |

## Performance Considerations

* For large organizations (1000+ mailboxes), consider running during off-peak hours to avoid EWS/PowerShell throttling.
* The script provides progress updates for each mailbox processed.

## Security Best Practices

1. **Run with Least Privilege**: Use an account with only necessary Exchange permissions.
2. **Secure Output Files**: CSV reports contain sensitive information about mailbox permissions.
3. **Regular Audits**: Schedule periodic audits to detect unauthorized permission changes.

## Authoritative Microsoft References

* **Sharing policies apply only to external users** [https://learn.microsoft.com/en-us/exchange/sharing/sharing-policies/sharing-policies](https://learn.microsoft.com/en-us/exchange/sharing/sharing-policies/sharing-policies)
* **Mailbox folder permissions managed per-folder** [https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/add-mailboxfolderpermission](https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/add-mailboxfolderpermission)
* **Exchange Online permissions and RBAC model** [https://learn.microsoft.com/en-us/exchange/permissions-exo/permissions-exo](https://learn.microsoft.com/en-us/exchange/permissions-exo/permissions-exo)

---

Would you like me to generate the specific **macOS .plist** code for your Intune/JAMF configuration profile to block those Outlook menus?