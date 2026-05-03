# ad-home-lab

*Full-scale simulation of enterprise Active Directory infrastructure and PowerShell automation*

![Windows Server 2022](https://img.shields.io/badge/Windows_Server-2022-blue?logo=windows) ![Active Directory](https://img.shields.io/badge/Active_Directory-AD_DS-blue) ![PowerShell](https://img.shields.io/badge/PowerShell-Automation-blue?logo=powershell) ![AD CS](https://img.shields.io/badge/AD_CS-PKI-blue)

---

## About

This lab simulates a corporate Windows Server environment built from scratch using VirtualBox. Rather than following a single guided walkthrough, it combines two course labs (TCM Security and CBT Nuggets) into one cohesive multi-server domain, extending each with original configuration, troubleshooting, and automation work.

The environment includes two domain controllers with validated AD replication, a structured Organizational Unit hierarchy, Group Policy enforcement, SMB share permissions, a Group Managed Service Account, and a PowerShell automation suite for user lifecycle management.

---

## Environment Topology

| Machine | Role | IP | OS |
|---|---|---|---|
| DC01 | Primary Domain Controller | 10.0.2.15 | Windows Server 2022 |
| APP-LAB | Secondary Domain Controller | 10.0.2.18 | Windows Server 2022 |
| WS01 | Domain-Joined Workstation | 10.0.2.16 | Windows 11 Enterprise |

**Domain:** `LAB.local`
**Virtualization:** VirtualBox NAT Network (`ADNetwork`)

---

## Key Components

### Infrastructure & DNS
- Forward and reverse DNS lookup zones configured on DC01
- PTR records validated with `nslookup` from the workstation
- APP-LAB joined to the domain and promoted to a second DC
- AD replication validated with `repadmin /replsummary` and `repadmin /showrepl`
- SYSVOL replication confirmed with `dcdiag /test:sysvolcheck /test:netlogons`

### Identity Architecture
- Custom OU structure: Engineering, Management, IT (with Administrators sub-OU), Groups
- Domain users created and organized into department OUs
- Security groups configured with SMB share permissions (EngineeringShare)
- Group Managed Service Account (gMSA) deployed and troubleshot

### Group Policy
- Desktop wallpaper enforcement GPO scoped to Engineering OU
- Wallpaper change prevention GPO (LockDesktop) scoped to Engineering OU
- Account lockout policy: 3 invalid attempts, 30-minute lockout duration
- GPO enforcement and link validation in Group Policy Management console

### PowerShell Automation
- `Create-ADUser.ps1` — initial user provisioning script with random password generation
- `New-ADUserWithGroup.ps1` — production-ready rewrite with `CmdletBinding`, `WhatIf` support, OU/group resolution, duplicate detection, timestamped logging, and `Begin/Process/End` blocks

---

## Documentation

| Document | Description |
|---|---|
| [Environment Setup](docs/environment-setup.md) | VirtualBox network config, static IPs, domain join |
| [DNS Configuration](docs/dns-configuration.md) | Forward/reverse zones, PTR records, replication validation |
| [OU Structure & Users](docs/ou-structure-and-users.md) | OU hierarchy, user creation, group membership |
| [Shares & Permissions](docs/shares-and-permissions.md) | SMB share setup, NTFS permissions, access validation |
| [Group Policy](docs/group-policy.md) | GPO creation, wallpaper enforcement, account lockout |
| [PowerShell Automation](docs/powershell-automation.md) | User provisioning scripts, evolution from basic to production-ready |
| [Troubleshooting](docs/troubleshooting.md) | gMSA access denied fix, DNS delegation warnings, common issues |

---

## Scripts

| Script | Description |
|---|---|
| [`New-ADUser.ps1`](scripts/New-ADUser.ps1) | Production-ready AD user provisioning with optional security group assignment |

---

## License

[MIT](LICENSE)