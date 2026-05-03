# OU Structure & Users

This document covers the Organizational Unit hierarchy, domain user creation, and group membership configuration in the `LAB.local` domain.

---

## Organizational Unit Hierarchy

OUs provide the administrative structure for the domain. They are the smallest unit to which Group Policy Objects can be applied and administrative delegation can be assigned.

The following OU structure was created under `LAB.local`:

```
LAB.local
├── Builtin
├── Computers
├── Domain Controllers
│   ├── DC01
│   └── APP-LAB
├── Engineering
│   └── EngineeringShare (Security Group)
├── FL-Sales
├── Groups
├── IT
│   └── Administrators (sub-OU)
├── Management
├── Managed Service Accounts
└── Users
```

![Full OU structure in ADUC](screenshots/aduc-ou-structure.png)

> **OUs vs. Groups:** OUs are containers used for administration and GPO application. Groups are objects used for assigning permissions to resources. A user can belong to multiple groups but only one OU. OUs can contain groups, but groups cannot contain OUs.

To create an OU: right-click `LAB.local` in ADUC → **New → Organizational Unit**.

---

## Domain Users

### Creating Users

In Server Manager, navigate to **Tools → Active Directory Users and Computers**.

Under the Users container, right-click → **New → User** and fill in the name and logon details:

![New user dialog creating rhendricks](screenshots/aduc-new-user-dialog.png)

For lab purposes, uncheck **User must change password at next logon** and check **Password never expires** to simplify testing.

To speed up creating multiple users, right-click an existing user and select **Copy**.

### Lab Users Created

| Name | Username | OU |
|---|---|---|
| Richard Hendricks | rhendricks | Engineering |
| Nelson Bighetti | nbighetti | Engineering |
| Jared Dunn | jdunn | Management |
| Erlich Bachman | ebachman | Management |

![Users list in ADUC](screenshots/aduc-users-list.png)

> Avoid logging in as the domain Administrator account unless changes specifically require it. Create named admin accounts for day-to-day administration.

---

## Security Groups

Security groups are used to assign permissions to shared resources. Unlike OUs, a user can belong to multiple groups simultaneously.

### EngineeringShare Group

A Global Security group named `EngineeringShare` was created inside the Engineering OU to control access to the Engineering SMB share.

![New group dialog for EngineeringShare](screenshots/aduc-new-group-dialog.png)

Members were added from both the Engineering and Management OUs — demonstrating that group membership crosses OU boundaries:

![EngineeringShare group members](screenshots/aduc-group-members.png)

> **Distribution vs. Security groups:** Distribution groups are for email distribution lists. Security groups are for assigning permissions to resources like shared folders.

### Locating Groups

Groups are stored in whichever OU they were created in — not necessarily the root Groups container. To find `EngineeringShare` via PowerShell:

```powershell
Get-ADGroup -Identity "EngineeringShare" -Server LAB.local
```

Or by full Distinguished Name:
```powershell
Get-ADGroup -Identity "CN=EngineeringShare,OU=Engineering,DC=LAB,DC=local"
```

![Get-ADGroup output showing EngineeringShare DN and SID](screenshots/ps-get-adgroup-engineeringshare.png)