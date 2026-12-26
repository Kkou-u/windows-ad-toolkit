# Active Directory design basics

A short checklist for a small or medium domain.

## Structure

```mermaid
flowchart TD
    D[corp.example] --> S[OU Staff]
    D --> C[OU Computers]
    D --> V[OU Servers]
    D --> G[OU Groups]
    D --> X[OU Disabled]
```

Group Policy is linked to OUs, so design OUs around how machines and people are
managed, not around the company chart.

## Permissions

Accounts go into global groups, global groups into domain local groups, and
permissions are given to the domain local groups.

## Baseline

- Separate admin accounts from daily accounts.
- Keep Domain Admins nearly empty.
- Use LAPS for local administrator passwords.
- At least two domain controllers, with tested system state backups.
- Disable leavers on the last day; delete only after the retention period.
