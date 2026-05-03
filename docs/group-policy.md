# Group Policy

This document covers Group Policy Object creation, desktop wallpaper enforcement, desktop lock-down, and account lockout policy configuration.

---

## Overview

Group Policy Objects (GPOs) apply configuration settings to users and computers within an OU. They are managed from **Server Manager → Tools → Group Policy Management**.

To create a GPO: right-click the target OU in the GPO window → **Create a GPO in this domain, and Link it here**.

---

## Desktop Wallpaper Enforcement

This GPO sets a mandatory desktop wallpaper for all users in the Engineering OU.

### Step 1: Copy Wallpaper to NETLOGON Share

The wallpaper file must be accessible to all users affected by the GPO. Copy it to the NETLOGON share via **File and Storage Services → Shares → right-click NETLOGON → Open Share**.

Copy the wallpaper's full UNC path using **Shift + Right-click → Copy as path**.

### Step 2: Create and Configure the GPO

In Group Policy Management, right-click the **Engineering** OU → **Create a GPO in this domain, and Link it here**:

![GPO management console with creation menu](screenshots/gpo-management-console.png)

Navigate to the wallpaper setting:

**User Configuration → Policies → Administrative Templates → Desktop → Desktop → Desktop Wallpaper**

![Desktop Wallpaper GPO settings dialog](screenshots/gpo-wallpaper-settings.png)

Set the GPO to **Enabled** and paste the wallpaper's UNC path under **Wallpaper Name**. Remove any quotes that are automatically inserted — the path must not include them.

### Step 3: Validate on WS01

After the next login for a user in the Engineering OU, the wallpaper should be applied and the Personalization settings page should show the managed restriction message:

![Personalization settings showing managed by organization](screenshots/gpo-wallpaper-enforced-ws01.png)

---

## Desktop Lock-Down GPO (LockDesktop)

This GPO prevents Engineering users from changing their wallpaper, responding to a simulated help desk request: *"Some engineers are changing the wallpaper you set. Can you lock it down without affecting other departments?"*

Create a new GPO called `LockDesktop` linked to the Engineering OU, then navigate to:

**User Configuration → Policies → Administrative Templates → Control Panel → Personalization → Prevent changing desktop background**

Set to **Enabled → Apply → OK**.

Because this GPO is scoped only to the Engineering OU, it does not affect Management, IT, or any other department.

---

## Account Lockout Policy

This GPO prevents unlimited login attempts by locking accounts after repeated failures.

### Creating the Policy

In Group Policy Management, navigate to `LAB.local` and create a new policy named `AccountLockoutPolicy`. Edit it and navigate to:

**Computer Configuration → Policies → Windows Settings → Security Settings → Account Policies → Account Lockout Policy**

Set **Account lockout threshold** to **3 invalid logon attempts**. Windows will suggest complementary values:

![Account lockout threshold set to 3](screenshots/gpo-account-lockout-threshold.png)

| Policy | Value |
|---|---|
| Account lockout duration | 30 minutes |
| Account lockout threshold | 3 invalid logon attempts |
| Reset account lockout counter after | 30 minutes |

### Enforcing the Policy

After saving, right-click the policy in Group Policy Management and select **Enforced** to ensure it cannot be overridden by child OU policies:

![AccountLockoutPolicy enforced and link enabled](screenshots/gpo-account-lockout-enforced.png)

### Validating the Lockout

After 3 failed login attempts on WS01, the account is locked:

![Richard Hendricks locked out screen](screenshots/aduc-user-locked-out-screen.png)

### Unlocking a User via ADUC

Navigate to **AD Users and Computers → LAB.local → Engineering**, find the user, right-click → **Reset Password**. Check **Unlock the user's account**:

![Reset password dialog with unlock option](screenshots/aduc-reset-password-dialog.png)

Alternatively, use the **Find objects in Active Directory Domain Services** tool to search the Entire Directory by name.

### Unlocking via PowerShell

```powershell
# Reset password and force change at next logon
Set-ADAccountPassword -Identity rhendricks -Reset
Set-ADUser -Identity rhendricks -ChangePasswordAtLogon $true

# Verify the change
Get-ADUser rhendricks -Properties * | Select-Object name, PasswordExpired, PasswordNeverExpires
```

![PowerShell password reset session output](screenshots/ps-password-reset-session.png)