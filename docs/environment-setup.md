# Environment Setup

This document covers the initial VirtualBox network configuration, static IP assignment, and domain join process for all machines in the lab.

---

## VirtualBox Network Configuration

All VMs are connected to a shared NAT Network named `ADNetwork`. This allows machines to communicate with each other while sharing the host's internet connection.

To create the network: **File → Tools → Network Manager → NAT Networks → New**

Leave the default settings (IPv4 prefix, DHCP enabled) and name it `ADNetwork`. Then attach each VM to it under **Machine Settings → Network → Attached to: NAT Network → Name: ADNetwork**.

---

## DC01 — Primary Domain Controller

### Static IP Configuration

Before promoting DC01 to a domain controller, its IP must be set to static. Run `ipconfig` to get the current values, then navigate to:

**View Network Connections → right-click adapter → Properties → Internet Protocol Version 4 (TCP/IPv4)**

![DC01 static IP configuration](screenshots/network-dc01-static-ip.png)

| Setting | Value |
|---|---|
| IP Address | 10.0.2.15 |
| Subnet Mask | 255.255.255.0 |
| Default Gateway | 10.0.2.1 |
| Preferred DNS | 127.0.0.1 (loopback) |

> Using the loopback address for DNS on a domain controller is standard practice — the DC answers its own DNS queries.

### Promoting DC01

In Server Manager, navigate to **Manage → Add Roles and Features**:

1. Select **Role-based or feature-based installation**
2. Select the server (DC01)
3. Under Server Roles, select **Active Directory Domain Services → Add Features**
4. Under Confirmation, check **Restart the destination server automatically if required**
5. Under Results, click **Promote this server to a domain controller**
6. Under Deployment Configuration, select **Add a new forest** and enter `LAB.local` as the root domain name
7. Set a DSRM password under Domain Controller Options
8. Accept defaults and complete the wizard

![AD DS installation success output](screenshots/ps-install-ad-ds-success.png)

![Server Manager DC promotion prompt](screenshots/server-manager-dc-promotion-prompt.png)

After the server restarts, DC01 is the primary domain controller for `LAB.local`.

---

## WS01 — Domain-Joined Workstation

### Static IP and Rename

Set WS01's IP to static, incrementing DC01's address by 1:

| Setting | Value |
|---|---|
| IP Address | 10.0.2.16 |
| Subnet Mask | 255.255.255.0 |
| Default Gateway | 10.0.2.1 |
| Preferred DNS | 10.0.2.15 (DC01) |

Rename the machine to `WS01` via **View your PC name → Rename this PC**.

### Joining the Domain

Navigate to **Settings → Accounts → Access work or school → Connect → Join this device to a local Active Directory domain**. Enter `LAB.local` and authenticate as `LAB\Administrator`.

After rebooting, verify the join by checking **Active Directory Users and Computers → Computers** on DC01 — WS01 should appear in the list.

---

## APP-LAB — Secondary Domain Controller

### Static IP Configuration

![APP-LAB static IP configuration](screenshots/network-applab-static-ip.png)

| Setting | Value |
|---|---|
| IP Address | 10.0.2.18 |
| Subnet Mask | 255.255.255.0 |
| Default Gateway | 10.0.2.1 |
| Preferred DNS | 10.0.2.15 (DC01) |

> DNS must point to DC01. External resolvers will break domain discovery.

### Joining the Domain

1. Rename the machine to `APPLAB` and reboot
2. Verify connectivity: `ping dc01.lab.local` should resolve to 10.0.2.15
3. Verify DNS: `nslookup` default server should return 10.0.2.15
4. Verify time sync: `w32tm /query /status` (time differences over a few minutes block domain joins)
5. Join `LAB.local` via System Properties or PowerShell:

```powershell
Add-Computer -DomainName "LAB.local" -Credential LAB\Administrator -RestartComputer
```

After rebooting, APPLAB appears in the Computers container in ADUC — it moves to Domain Controllers only after promotion.

### Promoting APP-LAB to a Domain Controller

In Server Manager, add the **Active Directory Domain Services** role, then click **Promote this server to a domain controller**:

1. Select **Add a domain controller to an existing domain**
2. Enter domain credentials
3. Keep DNS and Global Catalog enabled
4. Set a DSRM password
5. Under Additional Options, set **Replicate from: DC01.LAB.local**

![AD DS wizard replicating from DC01](screenshots/ad-ds-wizard-replicate-from-dc01.png)

6. Accept defaults for file paths, review warnings (see [Troubleshooting](troubleshooting.md) for expected warnings), and install

After promotion, APP-LAB appears in the Domain Controllers OU:

![Both DCs in Domain Controllers folder](screenshots/aduc-domain-controllers-both.png)

### Post-Promotion DNS Update

After promotion, update APP-LAB's DNS to point to itself as preferred and DC01 as alternate:

![APP-LAB post-promotion DNS settings](screenshots/network-applab-post-promotion-dns.png)

| Setting | Value |
|---|---|
| Preferred DNS | 10.0.2.18 (itself) |
| Alternate DNS | 10.0.2.15 (DC01) |