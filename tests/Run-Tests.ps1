# The AD cmdlets are replaced with fakes, so the tests run without a domain.
$ErrorActionPreference = 'Stop'
$global:calls = [System.Collections.Generic.List[string]]::new()
function global:Get-ADUser {
    param($Filter, $Identity, $Properties)
    if ($Identity) {
        return [pscustomobject]@{ MemberOf = @('GG-IT', 'GG-VPN'); DistinguishedName = "CN=$Identity" }
    }
    if ($Filter -like '*Enabled*') {
        [pscustomobject]@{ SamAccountName = 'old'; LastLogonDate = [datetime]'2026-06-01' }
        [pscustomobject]@{ SamAccountName = 'new'; LastLogonDate = [datetime]'2026-12-20' }
    }
}
foreach ($name in 'New-ADUser', 'Add-ADGroupMember', 'Disable-ADAccount', 'Remove-ADGroupMember', 'Set-ADUser', 'Move-ADObject') {
    Set-Item "function:global:$name" ([scriptblock]::Create("`$global:calls.Add('$name')"))
}

Import-Module "$PSScriptRoot/../AdToolkit/AdToolkit.psm1" -Force
$csv = "$PSScriptRoot/../sample_data/new-starters.csv"

function Assert-Equal($Expected, $Actual, $Message) {
    if ("$Expected" -cne "$Actual") { throw "$Message. Expected '$Expected', got '$Actual'." }
    Write-Output "PASS  $Message"
}

Assert-Equal 'ayse.yilmaz' (ConvertTo-AccountName 'Ayşe' 'Yılmaz') 'Turkish names become ASCII'
Assert-Equal 16 (New-RandomPassword).Length 'password length'

New-StaffAccount -Path $csv -Domain corp.example -OU 'OU=Staff' -WhatIf
Assert-Equal 0 $calls.Count '-WhatIf changes nothing'

$made = @(New-StaffAccount -Path $csv -Domain corp.example -OU 'OU=Staff')
Assert-Equal 'ayse.yilmaz mehmet.ozturk' $made.UserName 'accounts are created'
Assert-Equal 3 @($calls -eq 'Add-ADGroupMember').Count 'groups are assigned'

$calls.Clear()
$left = Disable-LeaverAccount -UserName 'a.demir' -DisabledOU 'OU=Disabled' -Confirm:$false
Assert-Equal 'GG-IT GG-VPN' $left.RemovedGroups 'removed groups are returned'
Assert-Equal 1 @($calls -eq 'Disable-ADAccount').Count 'account is disabled'

$inactive = @(Get-InactiveUser -Days 90 -AsOf ([datetime]'2026-12-26'))
Assert-Equal 'old' $inactive.SamAccountName 'only inactive users are listed'
