# PowerShell Automation

This document covers the evolution of the AD user provisioning script from a basic prototype to a production-ready tool.

---

## Overview

A core goal of this lab was to automate the AD user lifecycle using PowerShell. The automation work went through three distinct iterations, each addressing a real limitation discovered in the previous version.

---

## Iteration 1: Basic User Creation

The first script was written during the TCM lab section on PowerShell automation. It accepts user details as parameters, generates a random 12-character password using ASCII character ranges, and calls `New-ADUser`:

```powershell
param (
    [Parameter(Mandatory = $true)][string]$FirstName,
    [Parameter(Mandatory = $true)][string]$LastName,
    [Parameter(Mandatory = $true)][string]$UserName,
    [Parameter(Mandatory = $true)][string]$OU,
    [Parameter(Mandatory = $true)][string]$Domain
)

$Password = -join ((0x30..0x39) + (0x41..0x5A) + (0x61..0x7A) | Get-Random -Count 12 | ForEach-Object { [char]$_ })
$SecurePassword = $Password | ConvertTo-SecureString -AsPlainText -Force

New-ADUser `
    -SAMAccountName $UserName `
    -UserPrincipalName "$UserName@$Domain" `
    -Name "$FirstName $LastName" `
    -AccountPassword $SecurePassword `
    -Enabled $true `
    -Path "OU=$OU,DC=LAB,DC=local" `
    -PasswordNeverExpires $false `
    -ChangePasswordAtLogon $true
```

Verifying a created user's password properties:

![Get-ADUser properties output](screenshots/ps-get-aduser-properties.png)

---

## Iteration 2: Adding Group Assignment

The lab challenged extending the script to add the user to a group after creation. The initial instinct was to use `-PrimaryGroup` in the `New-ADUser` call — this turned out to be incorrect.

`PrimaryGroup` is a legacy NT/Unix compatibility field. In real AD administration it should not be used for managing group membership. The correct approach is `Add-ADGroupMember` after the user is created:

```powershell
if ($Group) {
    try {
        Add-ADGroupMember -Identity $Group -Members $UserName
        Write-Host "User added to group $Group"
    }
    catch {
        Write-Host "Failed to add $UserName to group $Group"
        Write-Host $_
    }
}
```

This version works but has no input validation, no duplicate checking, and no structured error handling.

---

## Iteration 3: New-ADUser.ps1 (Production-Ready)

The final version ([`scripts/New-ADUser.ps1`](../scripts/New-ADUser.ps1)) restructures the script with pre-flight validation, improved password generation, color-coded logging, and cleaner output.

### Pre-Flight Validation

Before attempting to create the user, the script validates three things — the ActiveDirectory module is available, the target OU exists, and no user with that `SamAccountName` already exists:

```powershell
if (-not (Get-Module -ListAvailable -Name ActiveDirectory)) {
    Throw "The ActiveDirectory module is missing. Please install RSAT."
}

if (Get-ADUser -Filter "SamAccountName -eq '$UserName'" -ErrorAction SilentlyContinue) {
    Throw "User '$UserName' already exists in the directory."
}

if (-not (Get-ADOrganizationalUnit -Identity $OU -ErrorAction SilentlyContinue)) {
    Throw "The target OU was not found: $OU"
}
```

This prevents silent failures and collisions before any changes are made to the directory.

### Improved Password Generation

The original hex range method doesn't guarantee password complexity requirements — it's possible to randomly generate a password with no uppercase letters or no digits. The new version explicitly samples from each character class separately:

```powershell
$Upper = 65..90  | Get-Random -Count 2 | ForEach-Object { [char]$_ }
$Lower = 97..122 | Get-Random -Count 6 | ForEach-Object { [char]$_ }
$Nums  = 48..57  | Get-Random -Count 4 | ForEach-Object { [char]$_ }
$PassString = -join ($Upper + $Lower + $Nums | Get-Random -Count 12)
```

This guarantees at least 2 uppercase, 6 lowercase, and 4 digits in every generated password — regardless of random distribution.

### Color-Coded Logging

A `Write-ADLog` helper function provides timestamped, color-coded output for different severity levels:

```powershell
function Write-ADLog {
    param([string]$Message, [ValidateSet("INFO","SUCCESS","WARN","ERROR")] $Level = "INFO")
    $ColorMap = @{ "INFO" = "Cyan"; "SUCCESS" = "Green"; "WARN" = "Yellow"; "ERROR" = "Red" }
    $TimeStamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    Write-Host "[$TimeStamp] [$Level] $Message" -ForegroundColor $ColorMap[$Level]
}
```

### Splatting for Readability

Rather than chaining parameters with backtick line continuations, user parameters are collected in a hashtable and passed to `New-ADUser` via splatting:

```powershell
$UserParams = @{
    SamAccountName    = $UserName
    UserPrincipalName = "$UserName@$Domain"
    Name              = "$FirstName $LastName"
    AccountPassword   = $SecurePass
    Enabled           = $true
    Path              = $OU
    ChangePasswordAtLogon = $true
    PasswordNeverExpires  = $false
}
New-ADUser @UserParams -ErrorAction Stop
```

This makes the parameter list easier to read and extend without dealing with backtick formatting issues.

### Usage Examples

```powershell
# Create a user in the Engineering OU
.\New-ADUser.ps1 -FirstName John -LastName Doe -UserName jdoe `
    -OU "OU=Engineering,DC=LAB,DC=local" -Domain "LAB.local"

# Create a user and add them to a security group
.\New-ADUser.ps1 -FirstName Jane -LastName Roe -UserName jroe `
    -OU "OU=Engineering,DC=LAB,DC=local" -Domain "LAB.local" `
    -SecurityGroup "EngineeringShare"
```