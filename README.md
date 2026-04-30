# OriginSniper 🎯

**OriginSniper** is a lightweight Bash script designed to discover the real origin servers behind CDNs or WAFs (like Cloudflare, Akamai, etc.). It works by grabbing a baseline response from the target domain and comparing it against a list of potential origin IPs using `httpx` and `gowitness`.

## Features
- **Baseline Comparison:** Automatically fetches the baseline Status Code, Content-Length, Title, and Server from the original domain.
- **Visual Verification:** Takes screenshots of the discovered IPs using `gowitness` for manual review.
- **Smart Matching:** Highlights responses in the terminal as `EXACT` (perfect match), `CLOSE` (similar content length), or `NO` (mismatch).
- **Cookie Support:** Allows passing session cookies to test authenticated endpoints.
- **Robust Table Output:** Generates a beautifully aligned, color-coded terminal table regardless of weird characters or long titles.

## Prerequisites

Before running the script, ensure you have the following tools installed and available in your system's `$PATH`:

1. [**httpx**](https://github.com/projectdiscovery/httpx) (by ProjectDiscovery)
2. [**gowitness**](https://github.com/sensepost/gowitness) (by SensePost)
3. [**jq**](https://stedolan.github.io/jq/) (Command-line JSON processor)

## Usage
```bash
./originsniper.sh -d <domain> -i <ip_list.txt> [OPTIONS]
```

### Required Flags:
- `-d <domain>` : The target domain (e.g., `example.com`).
- `-i <file>`   : Text file containing a list of potential origin IPs to scan.

### Optional Flags:
- `-p <path>`   : Specific path to probe (e.g., `/api/v1/users`). Default is `/`.
- `-c <cookie>` : Cookie string to pass with the requests (e.g., `session=123xyz`).
- `-o <file>`   : Path to save the raw JSON output from httpx. Default is `results.json`.
- `-s <dir>`    : Directory to save gowitness screenshots. Default is `./shots`.

## Examples

**Basic Scan:**
```bash
./originsniper.sh -d example.com -i potential_ips.txt
```

**Advanced Scan (Specific path + Authentication Cookie):**
```bash
./originsniper.sh -d example.com -i potential_ips.txt -p "/admin/dashboard" -c "session_id=supersecret"
```

## How it Works

1. **Baseline Setup:** The script first queries the target domain (`-d`) to get the "correct" response (Title, Status, Length, Server).
2. **Probing:** It then runs `httpx` against all IPs in your list, injecting the original domain in the `Host` header.
3. **Screenshotting:** `gowitness` processes the successful hits and captures visual evidence.
4. **Analysis:** A clean terminal table is generated, comparing the baseline against the probed IPs to help you quickly identify the true origin server.

## Disclaimer
This tool is for educational purposes and authorized penetration testing only. Do not use it against targets you do not have explicit permission to test.
