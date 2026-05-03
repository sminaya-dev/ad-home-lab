<#
.SYNOPSIS
    Automated Active Directory User Provisioning Tool.

.DESCRIPTION
    A production-ready onboarding script developed in a home lab environment.
    It validates directory paths, enforces password complexity policies, handles 
    security group memberships, and includes audit logging.

.PARAMETER FirstName
    The first name of the user.

.PARAMETER LastName
    The last name of the user.

.PARAMETER UserName
    The SAMAccountName for the new user (e.g., 'jdoe').

.PARAMETER OU
    The Distinguished Name (DN) of the target OU.

.PARAMETER Domain
    The UPN suffix for the user (e.g., 'LAB.local').

.PARAMETER SecurityGroup
    (Optional) The name of a security group to add the user to immediately.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)] 
    [ValidateNotNullOrEmpty()]
    [string]$FirstName,

    [Parameter(Mandatory = $true)] 
    [ValidateNotNullOrEmpty()]
    [string]$LastName,

    [Parameter(Mandatory = $true)] 
    [ValidateNotNullOrEmpty()]
    [string]$UserName,

    [Parameter(Mandatory = $true)] 
    [ValidateNotNullOrEmpty()]
    [string]$OU,

    [Parameter(Mandatory = $true)] 
    [ValidateNotNullOrEmpty()]
    [string]$Domain,

    [Parameter(Mandatory = $false)] 
    [string]$SecurityGroup
)

# --- Helper Function for Professional Logging ---
function Write-ADLog {
    param(
        [string]$Message, 
        [ValidateSet("INFO", "SUCCESS", "WARN", "ERROR")] $Level = "INFO"
    )
    
    $ColorMap = @{ 
        "INFO"    = "Cyan"
        "SUCCESS" = "Green"
        "WARN"    = "Yellow"
        "ERROR"   = "Red" 
    }
    
    $TimeStamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    Write-Host "[$TimeStamp] [$Level] $Message" -ForegroundColor $ColorMap[$Level]
}

try {
    # 1. Pre-Flight Checks (Validation)
    # Check for RSAT Module
    if (-not (Get-Module -ListAvailable -Name ActiveDirectory)) {
        Throw "The ActiveDirectory module is missing. Please install RSAT."
    }

    # Check if User already exists to prevent collisions
    if (Get-ADUser -Filter "SamAccountName -eq '$UserName'" -ErrorAction SilentlyContinue) {
        Throw "User '$UserName' already exists in the directory."
    }

    # Check if the OU actually exists
    if (-not (Get-ADOrganizationalUnit -Identity $OU -ErrorAction SilentlyContinue)) {
        Throw "The target OU was not found: $OU"
    }

    # 2. Password Generation (Enforcing Complexity)
    # Replaces the Hex method to guarantee Upper+Lower+Digit requirements
    $Upper = 65..90 | Get-Random -Count 2 | ForEach-Object { [char]$_ }
    $Lower = 97..122 | Get-Random -Count 6 | ForEach-Object { [char]$_ }
    $Nums = 48..57 | Get-Random -Count 4 | ForEach-Object { [char]$_ }
    $PassString = -join ($Upper + $Lower + $Nums | Get-Random -Count 12)
    $SecurePass = $PassString | ConvertTo-SecureString -AsPlainText -Force

    # 3. Create User (Using Splatting for readability)
    $UserParams = @{
        SamAccountName        = $UserName
        UserPrincipalName     = "$UserName@$Domain"
        Name                  = "$FirstName $LastName"
        GivenName             = $FirstName
        Surname               = $LastName
        AccountPassword       = $SecurePass
        Enabled               = $true
        Path                  = $OU
        ChangePasswordAtLogon = $true
        PasswordNeverExpires  = $false
    }

    Write-ADLog -Message "Creating user account: $UserName..." -Level "INFO"
    New-ADUser @UserParams -ErrorAction Stop
    Write-ADLog -Message "User created successfully." -Level "SUCCESS"

    # 4. Group Assignment (Optional)
    if ($SecurityGroup) {
        # Verify Group Exists first
        if (Get-ADGroup -Identity $SecurityGroup -ErrorAction SilentlyContinue) {
            Add-ADGroupMember -Identity $SecurityGroup -Members $UserName -ErrorAction Stop
            Write-ADLog -Message "User added to group: $SecurityGroup" -Level "SUCCESS"
        }
        else {
            Write-ADLog -Message "Group '$SecurityGroup' not found. User created but not added to group." -Level "WARN"
        }
    }

    # 5. Output Credentials
    Write-Host "`n------------------------------"
    Write-Host " ACCOUNT PROVISIONED" 
    Write-Host " Username: $UserName"
    Write-Host " Password: $PassString"
    Write-Host "------------------------------`n" -ForegroundColor Green

}
catch {
    Write-ADLog -Message "Script Failed: $_" -Level "ERROR"
}