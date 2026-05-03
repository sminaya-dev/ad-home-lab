# Troubleshooting

This document covers issues encountered during the lab, their root causes, and how they were resolved.

---

## gMSA Installation: Access Denied

### Symptoms

After creating a Group Managed Service Account and running `Install-ADServiceAccount GMSA-labsrv` on APP-LAB, the command returned:

```
Install-ADServiceAccount: Access Denied
```

### Commands Run

```powershell
# On DC01
Add-KdsRootKey -EffectiveTime (Get-Date).AddHours(-10)
New-ADServiceAccount -Name GMSA-labsrv -DNSHostName GMSA-labsrv.LAB.local -PrincipalsAllowedToRetrieveManagedPassword "Domain Computers"

# On APP-LAB
Invoke-Command -ComputerName APP-LAB -ScriptBlock { Install-WindowsFeature RSAT-AD-PowerShell }
Install-ADServiceAccount GMSA-labsrv
```

### Root Cause

Running `Get-ADServiceAccount GMSA-labsrv -Properties PrincipalsAllowedToRetrieveManagedPassword` revealed:

```
CN=Domain Computers,OU=Groups,DC=LAB,DC=local
```

This is **not** the built-in Domain Computers group. It is a custom group located in the `OU=Groups` container that happened to share the same name. Because of this, APP-LAB did not have permission to retrieve the gMSA password.

The correct built-in Domain Computers group resides at:
```
CN=Domain Computers,CN=Users,DC=LAB,DC=local
```

### Fix

Explicitly grant APP-LAB permission to retrieve the gMSA password by targeting the machine account directly:

```powershell
# Grant APP-LAB explicit permission
Set-ADServiceAccount GMSA-labsrv -PrincipalsAllowedToRetrieveManagedPassword APP-LAB$

# Force replication so the change propagates immediately
repadmin /syncall /AdeP

# Retry installation on APP-LAB
Install-ADServiceAccount GMSA-labsrv
```

### Lesson

When referencing built-in AD groups like "Domain Computers" in PowerShell, always verify the Distinguished Name to ensure you're targeting the correct object. Custom groups with identical names in different OUs will silently resolve to the wrong target.

---

## DNS Delegation Warning During DC Promotion

### Symptom

During APP-LAB's DC promotion wizard, the following warning appears:

> "A delegation for this DNS server cannot be created because the authoritative parent zone cannot be found."

### Cause

This occurs because `LAB.local` has no parent DNS zone to delegate from. In a lab environment built on a NAT network, there is no external DNS hierarchy — `LAB.local` is a standalone internal domain with no registered parent.

### Resolution

No action required. This warning is expected and normal in isolated lab environments. It does not affect functionality within the domain.

---

## Windows Server 2022 Cryptography Warning

### Symptom

During DC promotion, a warning about NT4-compatible cryptography appears.

### Cause

Windows Server 2022 disables old NT4-compatible cryptographic algorithms by default.

### Resolution

No action required unless the environment includes very old systems (pre-Windows 2000) that require NT4 compatibility. In a modern lab, this warning can be safely ignored.

---

## Get-ADObject Returning Wrong Result for "Engineering"

### Symptom

Running `Get-ADObject -Identity "Engineering"` returned an error or unexpected result.

### Cause

`Get-ADObject -Identity` requires a Distinguished Name, not a display name. "Engineering" alone is ambiguous.

### Fix

Use the appropriate cmdlet for the known object type:

```powershell
# For an OU
Get-ADOrganizationalUnit -Filter "Name -eq 'Engineering'" -Server LAB.local

# For a group
Get-ADGroup -Identity "EngineeringShare" -Server LAB.local

# For unknown type, use full DN
Get-ADObject -Identity "OU=Engineering,DC=LAB,DC=local"
```

Use `Get-ADObject` only when the object type is unknown upfront, when searching across multiple object types, or when querying deleted objects with `-IncludeDeletedObjects`. For known types, `Get-ADGroup` and `Get-ADOrganizationalUnit` are clearer and safer.

---

## EngineeringShare Group Not Visible in Root Groups OU

### Symptom

After creating the EngineeringShare group, it did not appear in the root `Groups` container in ADUC.

### Cause

Groups in Active Directory are stored in whichever OU they are created in. EngineeringShare was created inside the `Engineering` OU, so it lives there — not in the root `Groups` container.

### Fix

Navigate into the Engineering OU in ADUC, or locate it via PowerShell:

```powershell
Get-ADGroup -Filter "Name -eq 'EngineeringShare'" -SearchBase "OU=Engineering,DC=LAB,DC=local" -Server LAB.local
```