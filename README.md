# Windows Server and Active Directory Toolkit

[![tests](https://github.com/Kkou-u/windows-ad-toolkit/actions/workflows/tests.yml/badge.svg)](https://github.com/Kkou-u/windows-ad-toolkit/actions/workflows/tests.yml)
![PowerShell](https://img.shields.io/badge/PowerShell-7-5391FE)

PowerShell for the joiner and leaver routine, plus notes for running Windows
Server.

| Command | What it does |
| --- | --- |
| `New-StaffAccount` | Creates accounts from a CSV file and adds them to groups |
| `Disable-LeaverAccount` | Disables, removes groups and moves the account |
| `Get-InactiveUser` | Lists users who have not logged on recently |

- [Windows Server cheat sheet](docs/windows-server-cheatsheet.md)
- [Active Directory design basics](docs/ad-design-basics.md)

## Quick start

```powershell
Import-Module ./AdToolkit/AdToolkit.psm1
New-StaffAccount -Path ./sample_data/new-starters.csv -Domain corp.example -OU 'OU=Staff,DC=corp,DC=example' -WhatIf
```

## Safety

- Changing commands support `-WhatIf`; offboarding asks for confirmation.
- Temporary passwords are random, must be changed at first logon and are never
  written to disk.
- Leavers are disabled, not deleted, and their old groups are returned.

## Tests

```powershell
./tests/Run-Tests.ps1
```

The tests use fake AD cmdlets, so they check the logic of the scripts and not a
real domain. Try them in a lab before using them anywhere else.
