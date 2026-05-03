# Shares & Permissions

This document covers SMB share creation, NTFS permission configuration, access validation from the workstation, and network drive mapping.

---

## Creating the EngineeringShare SMB Share

In Server Manager, navigate to **File and Storage Services → Shares → TASKS → New Share**.

In the New Share Wizard:
1. Select the **SMB Share – Quick** profile
2. Name the share `EngineeringShare`
3. Under Permissions, click **Customize Permissions**

---

## Configuring NTFS Permissions

### Disabling Inheritance

Click **Disable Inheritance → Convert inherited permissions into explicit permissions on this object**. This gives full control over the permission entries rather than inheriting from the parent folder.

### Removing Default User Access

Remove `Users (LAB\Users)` from the Permission entries — this entry grants read access to all domain users by default, which is too permissive for a department share.

![Advanced security settings showing permission entries](screenshots/share-advanced-permissions.png)

### Adding EngineeringShare Group

Click **Add → Select a principal** and enter `EngineeringShare` in the object name field. Under Basic permissions, add **Write** in addition to the defaults.

This means only members of the EngineeringShare security group can access the folder — not the entire domain.

---

## Validating Access from WS01

### Authorized Access

From WS01, logged in as a member of the EngineeringShare group, navigate to `\\DC01\EngineeringShare` in File Explorer. The share should autocomplete and show the folder contents:

![Mapped drive showing Engineering Only document](screenshots/share-mapped-drive.png)

### Unauthorized Access

Logging in as a user who is not a member of EngineeringShare produces the expected access denied error:

![Access denied error for unauthorized user](screenshots/share-access-denied-error.png)

This confirms the permission configuration is working correctly.

---

## Mapping the Share as a Network Drive

To avoid typing the UNC path each time, map the share as a persistent network drive. Right-click **This PC → Map network drive**:

![Map network drive dialog](screenshots/share-map-network-drive-dialog.png)

| Setting | Value |
|---|---|
| Drive | Z: |
| Folder | \\DC01\EngineeringShare |
| Reconnect at sign-in | Checked |

The share then appears as a lettered drive under This PC for that user session and all future logins.

---

## SYSVOL Script Share

For sharing scripts between domain controllers without creating a custom share, scripts can be placed in:

```
C:\Windows\SYSVOL\domain\scripts
```

This path replicates automatically between DCs via DFSR and is accessible domain-wide as:

```
\\LAB.local\SYSVOL\LAB.local\scripts
```