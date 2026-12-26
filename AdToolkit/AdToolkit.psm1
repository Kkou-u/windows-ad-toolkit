# Everyday Active Directory tasks. Needs the ActiveDirectory module (RSAT).
# Every command that changes something supports -WhatIf.

function New-StaffAccount {
    <#
    .SYNOPSIS
    Creates accounts from a CSV file (GivenName, Surname, Department, Groups).
    .EXAMPLE
    New-StaffAccount -Path new-starters.csv -Domain corp.example -OU 'OU=Staff,DC=corp,DC=example' -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Domain,
        [Parameter(Mandatory)][string]$OU
    )
    foreach ($person in Import-Csv -Path $Path -Encoding utf8) {
        $sam = ConvertTo-AccountName $person.GivenName $person.Surname
        if (Get-ADUser -Filter "SamAccountName -eq '$sam'") {
            Write-Warning "$sam already exists, skipped."
            continue
        }
        if (-not $PSCmdlet.ShouldProcess($sam, 'Create account')) { continue }

        $password = New-RandomPassword
        New-ADUser -Name "$($person.GivenName) $($person.Surname)" -SamAccountName $sam `
            -GivenName $person.GivenName -Surname $person.Surname `
            -UserPrincipalName "$sam@$Domain" -Department $person.Department -Path $OU `
            -AccountPassword (ConvertTo-SecureString $password -AsPlainText -Force) `
            -ChangePasswordAtLogon $true -Enabled $true
        foreach ($group in ($person.Groups -split ';' | Where-Object { $_ })) {
            Add-ADGroupMember -Identity $group -Members $sam
        }
        # Returned once so it can be handed over safely; it is never written to disk.
        [pscustomobject]@{ UserName = $sam; TemporaryPassword = $password }
    }
}

function ConvertTo-AccountName {
    param([string]$GivenName, [string]$Surname)
    # Turkish letters to ASCII, then anything that is not a letter or digit removed.
    $name = "$GivenName.$Surname".Replace([string][char]0x131, 'i').Replace([string][char]0x130, 'I')
    $plain = $name.Normalize([Text.NormalizationForm]::FormD) -replace '\p{Mn}', ''
    $sam = ($plain.ToLowerInvariant() -replace '[^a-z0-9.]', '')
    $sam.Substring(0, [math]::Min(20, $sam.Length))
}

function New-RandomPassword {
    param([ValidateRange(12, 64)][int]$Length = 16)
    $sets = 'ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnpqrstuvwxyz', '23456789', '!@#$%*?-_'
    $all = -join $sets
    $pick = { param($s) $s[[Security.Cryptography.RandomNumberGenerator]::GetInt32($s.Length)] }
    $chars = @($sets | ForEach-Object { & $pick $_ })
    $chars += 1..($Length - $sets.Count) | ForEach-Object { & $pick $all }
    -join ($chars | Sort-Object { [Security.Cryptography.RandomNumberGenerator]::GetInt32(1000000) })
}

function Disable-LeaverAccount {
    <#
    .SYNOPSIS
    Offboards a user: disable, remove group memberships, move to a disabled OU.
    .DESCRIPTION
    Returns the removed groups so the change can be reversed. Nothing is deleted.
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)][string]$UserName,
        [Parameter(Mandatory)][string]$DisabledOU
    )
    $user = Get-ADUser -Identity $UserName -Properties MemberOf -ErrorAction Stop
    if (-not $PSCmdlet.ShouldProcess($UserName, 'Offboard account')) { return }

    Disable-ADAccount -Identity $user
    foreach ($group in $user.MemberOf) {
        Remove-ADGroupMember -Identity $group -Members $user -Confirm:$false
    }
    Set-ADUser -Identity $user -Description "Disabled $(Get-Date -Format yyyy-MM-dd)"
    Move-ADObject -Identity $user.DistinguishedName -TargetPath $DisabledOU
    [pscustomobject]@{ UserName = $UserName; RemovedGroups = @($user.MemberOf) }
}

function Get-InactiveUser {
    <#
    .SYNOPSIS
    Lists enabled users with no logon for a number of days. Read only.
    #>
    [CmdletBinding()]
    param([int]$Days = 90, [datetime]$AsOf = (Get-Date))

    $limit = $AsOf.AddDays(-$Days)
    Get-ADUser -Filter 'Enabled -eq $true' -Properties LastLogonDate, WhenCreated |
        Where-Object {
            if ($_.LastLogonDate) { $_.LastLogonDate -lt $limit } else { $_.WhenCreated -lt $limit }
        } |
        Select-Object SamAccountName, LastLogonDate
}

Export-ModuleMember -Function New-StaffAccount, Disable-LeaverAccount, Get-InactiveUser,
    ConvertTo-AccountName, New-RandomPassword
