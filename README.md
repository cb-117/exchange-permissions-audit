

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

### Recommended Enforcement Approach

Since internal sharing cannot be disabled at the platform level, organizations should implement a **continuous monitoring and auto-remediation** strategy rather than attempting to prevent sharing through technical restrictions.

#### Primary Controls (Recommended)

1. **Audit**: Baseline your environment using the audit script to identify all existing internal sharing permissions
2. **Monitor**: Implement continuous auditing to detect new sharing events in real-time or near real-time
3. **Auto-Remediate**: Automatically remove unauthorized permissions based on policy rules
4. **Exception Process**: *(Future Enhancement)* Implement an approval workflow for legitimate sharing needs

This approach acknowledges that users can share through multiple vectors (Outlook desktop, OWA, PowerShell) and focuses on rapid detection and automated response.

---

## Alternative Approaches (Limited Effectiveness)

While the following methods are sometimes suggested, they have significant limitations and should not be relied upon as primary controls:

### 1. RBAC Restrictions (Not Recommended)

Attempting to remove users' permissions to execute sharing cmdlets has limited effectiveness:  

> [!CAUTION]
> **This approach has significant limitations:**
> - Testing shows this does not work reliably in sandbox environments
> - Desktop Outlook often bypasses RBAC restrictions through MAPI calls
> - Users may lose access to legitimate features like managing inbox rules
> - Does not prevent sharing through the Outlook desktop client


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

**Why RBAC restrictions are ineffective:**
- Outlook Desktop uses internal MAPI calls that bypass Exchange RBAC checks
- The "Permissions" tab in Outlook will likely continue to function
- Overly restrictive policies can break legitimate functionality
- Does not provide comprehensive protection across all access methods 

### 2. Client-Side UI Restrictions (Not Recommended)

Disabling UI elements through GPO or Intune has limited effectiveness:

> [!WARNING]
> **Limitations of UI restrictions:**
> - Only affects managed devices with policies applied
> - Users can bypass restrictions on personal or unmanaged devices
> - Does not prevent sharing through OWA or PowerShell
> - Technical users can work around UI restrictions
> - Provides false sense of security

For reference, these restrictions can be attempted through:
- **Windows**: GPO/Intune policies to disable sharing buttons
- **macOS**: Configuration profiles to hide UI elements

However, these should not be considered reliable security controls.

---

## Recommended Implementation Strategy

### Phase 1: Initial Baseline & Manual Remediation
1. **Run the audit script** to identify all current internal sharing permissions
2. **Review the CSV output** to categorize permissions
3. **Use the remediation script** to bulk remove unauthorized permissions:
   ```powershell
   .\remove-permissions-using-csv.ps1 -CSVPath "MailboxFolderPermissionsAudit_YYYY-MM-DD.csv"
   ```

### Phase 2: Automated Monitoring & Response
1. **Schedule automated audits** (hourly/daily based on your requirements)
2. **Implement auto-remediation logic**:
   - Automatically remove any new internal sharing permissions
   - Log all remediation actions for audit trail
   - Send notifications when permissions are removed

### Phase 3: Exception Management (Future Enhancement)
1. **Develop exception workflow**:
   - Pre-approved list of allowed sharing relationships
   - Approval process for new sharing requests
   - Time-limited exceptions with automatic expiry
2. **Integration points**:
   - ServiceNow/ITSM for approval workflows
   - SIEM for monitoring and alerting
   - IAM systems for identity validation

### Current Scripts Available

1. **audit-permissions.ps1**: Discovers all internal sharing permissions
2. **remove-permissions-using-csv.ps1**: Bulk removes permissions based on audit output
   - Note: Future enhancements planned for Top of Information Store folders and default/anonymous permission resets

---

## Auto-Remediation Approach

### Why Auto-Remediation?
Since Exchange Online cannot prevent internal sharing at the platform level, the most effective control is to **immediately remove unauthorized permissions** after they are created. This minimizes the exposure window and ensures consistent policy enforcement.

### Implementation Considerations
1. **Zero-Trust Model**: By default, remove ALL internal sharing permissions
2. **Exception Handling**: Future releases will support an allow-list of approved sharing relationships
3. **Audit Trail**: All remediation actions should be logged for compliance
4. **User Notification**: Consider notifying users when their sharing attempts are reverted

### Example Automation Flow
```
1. User shares Calendar with colleague (cannot be prevented)
2. Scheduled audit detects new permission (within 1 hour)
3. Auto-remediation removes the permission
4. Action logged and user notified
5. User can request exception through formal process
```

---

## Script Features

* **Comprehensive Audit**: Scans all user mailboxes and their folders for explicit permissions
* **Detailed Reporting**: Generates CSV reports with complete permission details
* **Progress Tracking**: Real-time progress updates during audit execution
* **Error Handling**: Gracefully handles inaccessible folders and permission errors
* **Timestamp-based Output**: Creates uniquely named reports for each audit run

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

The audit script generates a CSV file containing:

| Column | Description |
| --- | --- |
| Mailbox | Primary SMTP address of the mailbox owner |
| FolderPath | Path to the folder within the mailbox |
| FolderType | Type of folder (Calendar, Inbox, Contacts, etc.) |
| UserWithAccess | User or group granted explicit permissions |
| AccessRights | Permission level granted |
| SharingPermissionFlags | Additional sharing flags (if any) |

## Performance Considerations

* For large organizations (1000+ mailboxes), consider running during off-peak hours to avoid EWS/PowerShell throttling
* The script provides progress updates for each mailbox processed

## Security Best Practices

1. **Run with Least Privilege**: Use an account with only necessary Exchange permissions
2. **Secure Output Files**: CSV reports contain sensitive information about mailbox permissions
3. **Regular Audits**: Schedule periodic audits to detect unauthorized permission changes
4. **Immediate Remediation**: Remove unauthorized permissions as soon as they are discovered

## Microsoft References

* **Sharing policies apply only to external users**: [https://learn.microsoft.com/en-us/exchange/sharing/sharing-policies/sharing-policies](https://learn.microsoft.com/en-us/exchange/sharing/sharing-policies/sharing-policies)
* **Mailbox folder permissions managed per-folder**: [https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/add-mailboxfolderpermission](https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/add-mailboxfolderpermission)
* **Exchange Online permissions and RBAC model**: [https://learn.microsoft.com/en-us/exchange/permissions-exo/permissions-exo](https://learn.microsoft.com/en-us/exchange/permissions-exo/permissions-exo)

