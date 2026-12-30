# Admin By Request PowerShell module

[![GitHub Release](https://img.shields.io/github/v/release/colombeen/adminbyrequest)](https://github.com/colombeen/AdminByRequest/releases/latest)
[![PowershellGallery](https://img.shields.io/powershellgallery/v/adminbyrequest.svg)](https://www.powershellgallery.com/packages/adminbyrequest)
[![GalleryVersion](https://img.shields.io/powershellgallery/dt/adminbyrequest.svg)](https://www.powershellgallery.com/packages/adminbyrequest)
![GitHub commit activity (branch)](https://img.shields.io/github/commit-activity/t/colombeen/adminbyrequest/main)
![GitHub License](https://img.shields.io/github/license/colombeen/adminbyrequest)

![Admin by Request PowerShell module](/Images/AdminByRequestPowershellHeader.png)

## Introduction

This repository contains a full Windows PowerShell/Powershell Core module with functions that help you interact with the Admin by Request APIs.
API information can be found on https://docs.adminbyrequest.com/api/public-api.htm

The API has a quota of 100,000 calls per day. If you go over it, the API blocks your tenant until the next business day, so avoid polling more often than you need to.

## Requirements

| Requirement        | Version |
| ------------------ | ------- |
| Windows PowerShell | 5.1+    |
| PowerShell Core    | 6.0+    |

## Installation

The module is available on the [PowerShell gallery](https://www.powershellgallery.com/packages/AdminByRequest).

```powershell
PS C:\> # Install the module
PS C:\> Install-Module -Name 'AdminByRequest'
```

## How to use

PowerShell supports autloading of modules so normally you shouldn't need to import the module manually, I just include it to be thorough.

```powershell
PS C:\> # Import the module
PS C:\> Import-Module -Name 'AdminByRequest'
```

The first thing that is needed at this point is setting up the connection information. 2 out of the 3 parameters are required:

- APIKey
- Region

The region is the data center where your tenant is hosted. In the portal, go to **Settings > Tenant Settings > Data > API Keys** to find the API prefix for your tenant, then use the matching region:

| Region    | Data center          | API prefix |
| --------- | -------------------- | ---------- |
| `EU-NL`   | Europe (Netherlands) | `dc1api`   |
| `US-East` | US East              | `dc2api`   |
| `UK`      | UK                   | `dc3api`   |
| `EU-DE`   | Europe (Germany)     | `dc4api`   |
| `US-West` | US West              | `dc5api`   |
| `AS`      | Asia                 | `dc6api`   |

The older names `EU` (same as `EU-NL`) and `US` (same as `US-East`) still work, so existing scripts and saved configs don't need to change.

You are able add the **UserMail** param if you want the audit logs to reflect which user has approved/denied a request.

```powershell
PS C:\> # Setup the connection information
PS C:\> Set-ABRConnection -APIKey 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx' -Region 'EU-NL' -UserMail 'john.doe@company.tld'
```

At this point you should be able to use any of the available functions to interact with the API.

### Saved configs

`Set-ABRConnection` only sets the connection for the current session. If you don't want to enter the API key every time, or if you manage more than one tenant, you can save the connection information in a config file.

```powershell
PS C:\> # Save the connection information for 2 tenants and make the first one the default
PS C:\> Add-ABRConfig -Name 'Company' -APIKey 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx' -Region 'EU-NL' -UserMail 'john.doe@company.tld' -Default
PS C:\> Add-ABRConfig -Name 'Company 2' -APIKey 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx' -Region 'US-East'
```

The default config is loaded automatically when the module gets imported. The first config you save becomes the default, even without **-Default**.

Saving or changing a config doesn't change the connection in your current session. Use `Select-ABRConfig` to load it:

```powershell
PS C:\> # Use a specific config for the rest of the session
PS C:\> Select-ABRConfig -Name 'Company 2'

PS C:\> # Switch back to the default config
PS C:\> Select-ABRConfig
```

You can list, change and remove the saved configs:

```powershell
PS C:\> # List the saved configs without showing the API keys
PS C:\> Get-ABRConfig | Format-Table -Property Name, Region, UserMail, Default

Name      Region  UserMail             Default
----      ------  --------             -------
Company   EU-NL   john.doe@company.tld    True
Company 2 US-East                        False

PS C:\> # Replace the API key of a config
PS C:\> Set-ABRConfig -Name 'Company 2' -APIKey 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx'

PS C:\> # Rename a config and make it the default
PS C:\> Set-ABRConfig -Name 'Company 2' -NewName 'Company US' -Default

PS C:\> # Remove a config
PS C:\> Remove-ABRConfig -Name 'Company'
```

A few things to keep in mind when you use saved configs:

- `Get-ABRConfig` returns the API keys in plain text, so be careful when you share its output.
- `Set-ABRConfig` and `Remove-ABRConfig` ask for confirmation. Add **-Confirm:$false** to skip this in scripts.
- If you remove the default config, no other config takes its place. Use `Set-ABRConfig -Name 'Company US' -Default` to choose a new one.
- The configs are stored per user in `AdminByRequest\PowerShell\config.xml` in your local application data folder (`%LOCALAPPDATA%` on Windows).
- On Windows the API keys in this file are encrypted, and only the same user on the same computer can read them. **On Linux and macOS they are not encrypted**, so make sure nobody else can read the file.

### Auditlog

```powershell
PS C:\> # Get a list with audit logs
PS C:\> Get-ABRAuditlog | Format-Table

installs        uninstalls      elevatedApplications scanResults id
--------        ----------      -------------------- ----------- --
{}              {@{applicati... {@{name=Microsoft... {}          123456
{@{applicati... {}              {@{name=Microsoft... {}          123457
{}              {}              {@{name=Microsoft... {}          123458
...

PS C:\> # Get the audit logs that changed since the previous delta call, limited to approved requests
PS C:\> $Delta = Get-ABRAuditlog -Delta -Status Approved
PS C:\> Get-ABRAuditlog -Delta -DeltaTime $Delta.timeNow -Status Approved
```

### Events

```powershell
PS C:\> # Get a list with events
PS C:\> Get-ABREvent | Format-Table

      id eventCode eventLevel eventText                              eventTime
      -- --------- ---------- ---------                              ---------
12345678         6          1 Unaudited administrator logged on      2023-01-...
12345679        40          0 Admin By Request Workstation installed 2023-02-...
12345680         5          0 Audited administrator logged on        2023-03-...
...

PS C:\> # Get a list with all event codes and their text values
PS C:\> Get-ABREventCode | Format-Table

EventCode EventText
--------- ---------
1         User added to local admins group
2         User downgraded from administrator to user
...
```

### Inventory

```powershell
PS C:\> # Get a list with inventory computers
PS C:\> Get-ABRInventory | Format-Table

id        name      inventoryAvailable InventoryDate       abrClientVersion
--        ----      ------------------ -------------       ----------------
123456    Computer1               True 01/02/2023 00:00:00 8.0.1
123457    Computer2               True 02/03/2023 00:00:00 8.0.1
...

PS C:\> # Set the owner of a specific device (an existing owner is replaced)
PS C:\> Set-ABRInventoryOwner -Id 123456 -Sid 'S-1-5-21-1111111111-2222222222-3333333333-1001' -AccountName 'jdoe' -FullName 'John Doe'
True

PS C:\> # Clear the owner of a specific device
PS C:\> Clear-ABRInventoryOwner -ComputerName Computer1
True
```

### Requests

```powershell
PS C:\> # Get a list with requests
PS C:\> Get-ABRRequest | Format-Table

scanResults     id traceNo   type         status  application
-----------     -- -------   ----         ------  -----------
{}          123456 123456789 Run As Admin Pending @{file=wt.exe;...
{}          123457 123456790 Run As Admin Denied  @{file=wt.exe;...
...

PS C:\> # Approve a specific request
PS C:\> Approve-ABRRequest -Id 123456

PS C:\> # Check the status for the approved request
PS C:\> Get-ABRRequest -Id 123456 | Format-Table
scanResults     id traceNo   type         status  application
-----------     -- -------   ----         ------  -----------
{}          123456 123456789 Run As Admin Aproved @{file=wt.exe;...

PS C:\> # Deny a specific request
PS C:\> Deny-ABRRequest -Id 123457 -Reason 'Not allowed by our company policy'
```

### PIN codes

```powershell
PS C:\> # Request an uninstall PIN for a specific device by using the Inventory Id
PS C:\> Request-ABRPinCodeForUninstall -Id 123456
9876543210

PS C:\> # Request an elevation PIN for a specific device by using the ComputerName
PS C:\> Request-ABRPinCodeForElevation -ComputerName Computer1 -Pin1 000000
9876543210
```

### Who Am I

```powershell
PS C:\> # Get a list with information on the current tenant
PS C:\> Get-ABRWhoAmI

tenantName            : Company
apiUrl                : https://dc1api.adminbyrequest.com
workstationSeats      : 987
workstationUsage      : 123
workstationExpiryDate : 2025-01-01T00:00:00
serverSeats           : 654
serverUsage           : 456
serverExpiryDate      : 2025-01-01T00:00:00
```

### Filters

A few things to keep in mind when you filter audit logs, events or requests:

- **-Take** and **-Last** accept up to 10,000 entries. The API returns 50 entries by default.
- **-Last** can't be combined with **-Take** or **-StartId**.
- **-StartDate** includes the date itself for `Get-ABRAuditlog`, but excludes it for `Get-ABREvent`. To get the events from January 1st onwards, use December 31st as the start date.
- **-Days 0** only returns entries from today. **-Days** is ignored when you use **-StartDate**.

## Tests

The [Pester](https://pester.dev) tests in the `Tests` folder cover every function. They use a fake API and a temporary config file, so you don't need an API key and your saved config isn't changed. They need Pester 5 or later; Windows ships with an older version.

```powershell
PS C:\> # Install Pester once
PS C:\> Install-Module -Name 'Pester' -MinimumVersion 5.0 -Scope CurrentUser -Force -SkipPublisherCheck

PS C:\> # Run the tests from the root of the repository
PS C:\> Import-Module -Name 'Pester' -MinimumVersion 5.0
PS C:\> Invoke-Pester -Path ./Tests
```

## ToDo

- I've tried to add pipeline support to the best of my knowledge but I haven't tested everything yet...
