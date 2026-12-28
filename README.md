# Homelab Network Monitor & Wireshark CLI Tutor (n8n + tshark)

An automated homelab traffic-monitoring and learning project built with **Linux Mint**, **Wireshark (`tshark`)**, **local n8n**, **Gemini API**, and **Bash**.

## What It Does
- Accepts plain-English monitoring goals via an **n8n Chat Trigger** (e.g., *"Log DNS queries for 5 minutes"*).
- Uses structured AI planning (**Gemini JSON output**) to generate safe, modular `tshark` Bash scripts with **plain-English explanations of every flag and filter**.
- Executes bounded captures over **SSH** (`tshark` ring buffers for `.pcapng` or unbuffered `-T fields` logs) so captures can be inspected in desktop Wireshark without risking runaway disk usage.

## Built-In Guardrails
1. **Visibility & Right-Tool Check:** Flags blind spots like kernel/firewall drops (`ufw`/`nftables`) and encrypted HTTPS URLs (pivoting to DNS + TLS SNI).
2. **Compatible Mode Enforcement:** Keeps `tshark` ring-buffer mode (`-f` BPF only) strictly separate from display-filter text-log mode (`-Y` + `-T fields` + `-l`).
3. **Explicit Interface & Safe Detach:** Dynamically resolves the active default-route interface (never hardcodes `eth0`), enforces disk/duration limits, and avoids running captures as `root`.

## Project Structure
- `scripts/` — Modular `tshark` Bash templates and helper scripts
- `workflows/` — Sanitized n8n workflow JSON exports
- `docs/` — Architecture notes and Wireshark CLI / BPF learning guides

