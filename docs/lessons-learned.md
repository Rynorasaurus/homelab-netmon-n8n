# Engineering Notes & Pitfalls Solved

1. **Docker Bridge vs. `localhost`:** Because n8n runs inside Docker (`n8nio/n8n`), `localhost` points to the container rather than the Linux Mint host. Bridging via an SSH node to the Docker gateway (`172.18.0.1`) with a tight UFW rule (`allow from 172.18.0.0/16 to any port 22`) keeps the container unprivileged and makes future expansion to a remote Debian server a 1-field change.
2. **Non-Root Packet Capture:** Enabled `wireshark-common` non-superuser capture (`dumpcap` owned by `root:wireshark`) instead of running `tshark` or SSH automation as `root`.
3. **`tshark` Ring Buffers (`-b`) vs. Display Filters (`-Y`):** Ring-buffer mode delegates directly to `dumpcap`, which only accepts kernel BPF filters (`-f`). The `Code` guardrail node strictly separates `pcapng_ring` mode (`-f` + `-w` + `-b`) from `text_fields` mode (`-f`/`-Y` + `-T fields` + `-l`).
4. **Live Text Buffering (`-l`) & Clean SSH Detach:** Omitting `-l` leaves live text logs at 0 bytes in memory; detaching with `nohup ... </dev/null >run.log 2>&1 &` plus a 2-second `kill -0 $PID` check prevents SSH hangs and catches filter errors immediately.
5. **n8n SSH Exit Code Handling:** n8n's SSH node passes non-zero exit codes downstream without throwing by default, so Node 5 explicitly checks `ssh.code !== 0` before reporting success.
