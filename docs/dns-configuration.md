# DNS Configuration

This document covers forward and reverse DNS zone setup, PTR record creation, and replication validation across both domain controllers.

---

## Forward Lookup Zone

The forward lookup zone `LAB.local` is created automatically when DC01 is promoted. It resolves hostnames to IP addresses within the domain.

Key A records:
| Hostname | IP |
|---|---|
| DC01 | 10.0.2.15 |
| APPLAB | 10.0.2.18 |
| WS01 | 10.0.2.16 (registered automatically on domain join) |

---

## Reverse Lookup Zone

A reverse lookup zone allows IP addresses to be resolved back to hostnames. This is recommended for lab environments to support tools like `nslookup` and `dcdiag`.

### Creating the Zone on DC01

In **DNS Manager → DC01 → Reverse Lookup Zones → New Zone**:

| Setting | Value |
|---|---|
| Zone type | Primary zone |
| Store zone in Active Directory | Enabled |
| Replication scope | All DNS servers in LAB.local |
| Zone naming method | Network ID |
| Network ID | 10.0.2 |
| Dynamic updates | Allow only secure dynamic updates |

### Creating a PTR Record for DC01

Inside the new reverse zone, create a PTR record:

| Setting | Value |
|---|---|
| Host IP | 10.0.2.15 |
| Hostname | dc01.lab.local |

> PTR record capitalization does not affect DNS functionality.

### Verifying Reverse Resolution

From APPLAB, run:
```
nslookup 10.0.2.15
```

Expected output:
```
Server: DC01.LAB.local
Name: DC01.LAB.local
```

---

## Replication Validation

After APP-LAB is promoted to a second DC, DNS zones should replicate automatically. The following checks confirm healthy replication.

### repadmin /replsummary

Run from either DC to get a summary of replication health across all partitions:

![repadmin replsummary output](screenshots/repadmin-replsummary.png)

Healthy output shows `fails/total: 0` and `error: 0` for both DC01 and APP-LAB as source and destination.

### repadmin /showrepl

Run to see detailed inbound replication status per naming context:

![repadmin showrepl output](screenshots/repadmin-showrepl.png)

APP-LAB should show successful last attempt timestamps for all three naming contexts: `DC=LAB,DC=local`, `CN=Configuration,DC=LAB,DC=local`, and `CN=Schema,CN=Configuration,DC=LAB,DC=local`.

### dcdiag /test:sysvolcheck /test:netlogons

SYSVOL must be shared for Group Policy to function. Run this to confirm:

![dcdiag sysvol and netlogons output](screenshots/dcdiag-sysvol-netlogons.png)

APP-LAB should pass both `SysVolCheck` and `NetLogons` tests.

### DNS Manager Replication Confirmation

In DNS Manager on APP-LAB, confirm that:
- The `LAB.local` forward zone has replicated
- The `10.0.2.x` reverse lookup zone has replicated
- NS records show both DC01 and APP-LAB
- PTR records for all machines are present

![DNS Manager reverse zone replicated on APP-LAB](screenshots/dns-manager-reverse-zone-replicated.png)

---

## Forcing Replication

If changes on one DC aren't appearing on the other, force synchronization with:

```
repadmin /syncall /AdeP
```

This was used during gMSA troubleshooting to propagate `PrincipalsAllowedToRetrieveManagedPassword` changes. See [Troubleshooting](troubleshooting.md) for details.