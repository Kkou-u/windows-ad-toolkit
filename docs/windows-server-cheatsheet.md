# Windows Server cheat sheet

## Services and events

```powershell
Get-Service | Where-Object { $_.StartType -eq 'Automatic' -and $_.Status -ne 'Running' }
Restart-Service -Name Spooler
Get-WinEvent -FilterHashtable @{ LogName = 'System'; Level = 1, 2; StartTime = (Get-Date).AddDays(-1) }
Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 4625 } -MaxEvents 20   # failed logons
```

## Active Directory health

```powershell
dcdiag /q                          # shows only problems
repadmin /replsummary              # replication state
netdom query fsmo                  # which DC holds which role
Search-ADAccount -LockedOut
Unlock-ADAccount -Identity <user>
```

## DNS, DHCP and network

```powershell
Resolve-DnsName server01.corp.example
Get-DhcpServerv4Scope | Get-DhcpServerv4ScopeStatistics
Test-NetConnection server01 -Port 3389
ipconfig /flushdns
```

## Group Policy

```powershell
gpupdate /force
gpresult /h report.html            # which policies applied, and why
Get-GPO -All | Sort-Object ModificationTime -Descending
```
