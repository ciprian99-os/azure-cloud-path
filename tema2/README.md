# Task 2: Azure lab infrastructure with PowerShell scripts

Two PowerShell scripts that replace the manual Azure CLI commands from day 4:

- `lab1.ps1` creates a small networking lab in Azure.
- `cleanup.ps1` deletes it.

Everything is created and removed from the command line, so the lab can be rebuilt from scratch in a single run.

## Prerequisites

- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) installed
- Logged in with `az login`, with an active subscription
- PowerShell on Windows

If PowerShell refuses to run the scripts (`running scripts is disabled on this system`), allow local scripts once for your user:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

## What `lab1.ps1` creates

| Resource | Name | Details |
|---|---|---|
| Resource group | `rg-<Prefix>` | in the chosen location |
| Virtual network | `vnet-<Prefix>` | `10.0.0.0/16` |
| Subnet (web) | `snet-web` | `10.0.1.0/24` |
| Subnet (db) | `snet-db` | `10.0.2.0/24` |
| Network security group | `nsg-<Prefix>` | attached to `snet-web` |
| NSG rule | `Allow-HTTP` | priority 100, Inbound, Allow, TCP, port 80, source `Internet` |

No virtual machine and no public IP are created. The goal is the network layer only.

## Usage

Run the scripts from the `tema2` folder:

```powershell
.\lab1.ps1                      # default lab: prefix "lab1"
.\lab1.ps1 -Prefix lab2         # a second, separate lab
.\lab1.ps1 -Prefix test -Location westeurope

.\cleanup.ps1                   # deletes rg-lab1
.\cleanup.ps1 -Prefix lab2      # deletes rg-lab2
```

### Parameters of `lab1.ps1`

All parameters have defaults, so the script runs without arguments.

| Parameter | Default | Description |
|---|---|---|
| `-Prefix` | `lab1` | Used to build the resource names (`rg-`, `vnet-`, `nsg-`) |
| `-Location` | `northeurope` | Azure region |
| `-VnetAddressPrefix` | `10.0.0.0/16` | Address space of the virtual network |
| `-SubnetWebAddressPrefix` | `10.0.1.0/24` | Address range of the web subnet |
| `-SubnetDbAddressPrefix` | `10.0.2.0/24` | Address range of the db subnet |
| `-SubnetWebName` | `snet-web` | Name of the web subnet |
| `-SubnetDbName` | `snet-db` | Name of the db subnet |
| `-VnetName` | `vnet-<Prefix>` | Name of the virtual network |
| `-NSGName` | `nsg-<Prefix>` | Name of the network security group |
| `-NSGRuleAllowHTTP` | `Allow-HTTP` | Name of the NSG rule |
| `-Priority` | `100` | Rule priority (lower number is evaluated first) |
| `-Port` | `80` | Destination port |
| `-Direction` | `Inbound` | Rule direction |
| `-Access` | `Allow` | Allow or Deny |
| `-Protocol` | `Tcp` | Protocol |
| `-SourceAddressPrefix` | `Internet` | Traffic source (Azure service tag) |

If you change `-VnetAddressPrefix`, change the two subnet ranges as well: the subnets must fit inside the VNet and must not overlap.

### Parameter of `cleanup.ps1`

| Parameter | Default | Description |
|---|---|---|
| `-Prefix` | `lab1` | Deletes the resource group `rg-<Prefix>` |

## How `lab1.ps1` behaves

1. If the resource group already exists, it prints a message and stops with `exit 1`. Nothing is created and nothing is duplicated.
2. Otherwise it creates the resource group, then the VNet with both subnets, the NSG and the rule, and attaches the NSG to `snet-web`.
3. Before each step it prints a short message. After each `az` command it checks `$LASTEXITCODE`: if the command failed, it prints an error and stops with `exit 1`.
4. The JSON that `az` prints is discarded with `Out-Null`, so the output only shows the script's own messages (errors from `az` are still visible).
5. At the end it prints three tables (resources, subnets, NSG rules) and the ID of the NSG attached to `snet-web`, as a final check.

Example (shortened):

```
Creating resource group rg-lab1 in location northeurope
Resource group rg-lab1 created successfully.

Creating virtual network vnet-lab1 in resource group rg-lab1
Virtual network vnet-lab1 created successfully.
...
NSG rule Allow-HTTP created successfully.

Attaching NSG nsg-lab1 to subnet snet-web
NSG attached successfully.
=== Resources created successfully in resource group rg-lab1 ===
```

## How `cleanup.ps1` behaves

1. If `rg-<Prefix>` exists, it asks for confirmation (`y/n`).
   - `y`: deletes the resource group and everything in it, then prints the result.
   - anything else: prints `Exiting script.` and exits with code 0, without deleting anything.
2. If the resource group does not exist, it prints a message and finishes. This is not an error: there is nothing left to delete.
3. If the deletion fails, it prints an error and exits with code 1.

## Tests

| # | Test | Expected result | Result |
|---|---|---|---|
| 1 | `.\lab1.ps1` | everything is created, NSG is attached to `snet-web` | OK |
| 2 | `.\lab1.ps1` again | stops with "already exists", no errors, no duplicates | OK |
| 3 | `.\lab1.ps1 -Prefix lab2` | a second, separate lab is created | OK |
| 4 | `.\cleanup.ps1 -Prefix lab2`, answer `n` | "Exiting script.", the resource group is kept | OK |
| 5 | `.\cleanup.ps1 -Prefix lab2`, answer `y` | the resource group is deleted | OK |
| 6 | `.\cleanup.ps1 -Prefix lab1`, answer `y` | the resource group is deleted | OK |
| 7 | `.\cleanup.ps1 -Prefix inexistent` | "does not exist" message, no error | OK |

After the tests, `az group list -o table` shows only `NetworkWatcherRG`, which Azure creates automatically for Network Watcher. It is not part of these scripts and should be left alone.

## What I learned

- `az group exists` returns the **text** `"true"` or `"false"`, and in PowerShell any non-empty text is truthy. The comparison must be explicit: `(az group exists --name $RG) -eq "true"`.
- A PowerShell script can only have **one** `param(...)` block, with parameters separated by commas.
- `$LASTEXITCODE` is the equivalent of `$?` in Bash, and `exit 1` (not a bare `exit`) signals failure.
- `show` fails when a resource does not exist, so `az ... show` followed by a check of `$LASTEXITCODE` works as an "exists" test.
- Two `if` blocks run independently; mutually exclusive branches need `if ... else`.
- Child resources (subnets, NSG rules) do not appear in `az resource list`; they need their own `list` commands.

## Notes

- The checks for an existing VNet, NSG and rule are redundant while the script stops when the resource group exists (the group is always new). They would matter if the script were changed to continue on an existing resource group.
- The resources created here (VNet, subnets, NSG) are network resources without a VM or public IP. Always check current prices on the official Azure pricing page, and delete the lab when finished.
- Never commit subscription IDs, tenant IDs or keys to the repository.