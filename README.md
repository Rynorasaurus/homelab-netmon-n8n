# Homelab Network Monitor & Wireshark CLI Tutor (n8n + tshark)

An automated homelab traffic-monitoring and Wireshark CLI learning workflow built with **Linux Mint / Debian**, **Wireshark (`tshark`)**, **Dockerized n8n**, **Google Gemini**, and **Bash**.

## Architecture (5-Node MVP)
1. **Chat Trigger (`When chat message received`):** Accepts plain-English monitoring goals (e.g., *"Log DNS queries for 20 seconds"* or *"Capture HTTPS and DNS traffic into a rolling pcapng file"*).
2. **AI Planner (`Basic LLM Chain` + `Gemini 2.5 Flash` + `Structured Output Parser`):** Translates intent into strict JSON—never raw Bash—applying visibility checks for firewall drops and encrypted HTTPS URLs.
3. **Guardrails & Script Builder (`Code` node):** Enforces mode compatibility (`pcapng_ring` vs `text_fields`), clamps durations/disk limits, strips unsafe characters, and assembles a modular Bash script + flag glossary.
4. **Host Execution (`SSH` node):** Connects from the n8n Docker container to the Linux Mint host (`172.18.0.1`), validates syntax (`bash -n`), launches detached, and verifies process liveness (`kill -0 $PID`).
5. **Tutor Reply (`Code` node):** Verifies SSH exit code `0`, reports the PID and output file path (`.pcapng` for Wireshark GUI or `.tsv` logs), and explains every `tshark` flag in plain English.

## Built-In Safety Rules
- **Rule 1 (Visibility & Right-Tool Check):** Warns when `tshark` cannot see kernel/firewall drops (`ufw`/`nftables`) or encrypted HTTPS URLs (pivoting to DNS + TLS SNI and safe `ip -s link` / `nstat` counters).
- **Rule 2 (Compatible Modes & Validation):** Separates `.pcapng` ring buffers (`-f` BPF only) from live `-T fields` text logs (`-Y` + `-l`), running `bash -n` and `kill -0` checks on every launch.
- **Rule 3 (Dynamic Interface & Non-Root Capture):** Auto-detects the default-route interface (`ip route get 1.1.1.1`), runs under the `wireshark` group (`dumpcap`), and enforces disk-space + duration limits.

## Quick Setup (Importing This Workflow)
1. On Debian/Ubuntu/Mint: install `tshark` and `openssh-server`, run `sudo dpkg-reconfigure wireshark-common` (select **Yes**), and add your user to the `wireshark` group (`sudo usermod -aG wireshark $USER`).
2. Import `workflows/homelab-netmon-n8n.json` into n8n.
3. Add your **Google Gemini API** credential and **SSH Private Key** credential (pointing to your Docker gateway or remote Debian server).
4. Open n8n Chat and describe what you want to monitor!

## Project Structure
- `workflows/homelab-netmon-n8n.json` — Sanitized n8n workflow export
- `scripts/demo-dns-logger.sh` — Verified standalone modular `tshark` template
- `docs/lessons-learned.md` — Real-world Docker, SSH, and `tshark` engineering notes

## Roadmap (V2 Ideas)
- Add `"status"` / `"stop"` / `"list"` chat management branches via PID tracking
- Swap Gemini chat model node for local **Ollama**
- Point SSH credential at a dedicated Debian router/mirror port for whole-network visibility
