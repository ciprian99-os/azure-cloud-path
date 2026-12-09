# Linux Health Check Script

A simple Bash script that monitors basic Linux system services, network connectivity, DNS resolution, disk usage, and running processes.

## Features

The script checks:

- **Nginx** – verifies if the nginx service is running.
- **Cron** – verifies if the cron service is running.
- **Port 80** – checks if port 80 is listening.
- **Internet connectivity** – tests connectivity using ping to `8.8.8.8`.
- **DNS resolution** – verifies DNS functionality using `nslookup google.com`.
- **Disk usage** – displays filesystem usage for the root partition (`/`).
- **Running processes** – counts the number of running processes.

Each check returns `OK` or `FAIL`.

Results are appended to `healthcheck.log`, together with the date and time of execution.

## Requirements

- Linux operating system
- Bash
- systemd
- `iproute2` (`ss`)
- `iputils-ping`
- `dnsutils` (`nslookup`)
- `cron`

## Installation

Clone the repository:

```bash
git clone <repository-url>
cd <repository-folder>
```

Make the script executable:

```bash
chmod +x healthcheck.sh
```

## Usage

Run the script manually:

```bash
./healthcheck.sh
```

The results will be saved in:

```bash
~/healthcheck.log
```

To view the log:

```bash
cat ~/healthcheck.log
```

## Automated Execution (Cron)

To execute the script automatically every 5 minutes:

```bash
crontab -e
```

Add the following entry (replace the path with the actual script location):

```bash
*/5 * * * * /path/to/healthcheck.sh
```

To remove the scheduled job:

```bash
crontab -r
```

## Exit Codes

- `0` – All checks passed.
- `1` – At least one check failed.

## Example Output

```text
=== 2026-12-09 14:30 ===
nginx: OK
cron: OK
port 80: OK
internet: OK
DNS: FAIL
Disc: /dev/sdd 1007G 1.6G 955G 1% /
Procese: 39
```

## Project Structure

```text
.
├── healthcheck.sh
├── healthcheck.log
└── README.md
```