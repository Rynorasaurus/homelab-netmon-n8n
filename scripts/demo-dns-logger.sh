#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Goal: Log outbound DNS queries (not replies) as a live tab-separated log
# Mode: text_fields (uses -Y display filter + -l line-buffered output)
# ==============================================================================

JOB_NAME="dns-queries"
CAPTURE_FILTER="udp port 53 or tcp port 53"
DISPLAY_FILTER="dns.flags.response == 0"
DURATION_SEC=15
KEEP_FILES=5
MIN_FREE_MB=2048

BASE_DIR="$HOME/network-captures"
DATA_DIR="$BASE_DIR/data"
LOG_DIR="$BASE_DIR/logs"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
OUT_FILE="$DATA_DIR/${JOB_NAME}_${TIMESTAMP}.tsv"
PID_FILE="$LOG_DIR/${JOB_NAME}.pid"
LOGROTATE_SNIPPET="$LOG_DIR/${JOB_NAME}.logrotate.example"

# Rule 3: Dynamically detect active default-route interface (never hardcode eth0)
IFACE="$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}')"

check_dependencies() {
  if ! command -v tshark >/dev/null 2>&1; then
    echo "ERROR: tshark is not installed." >&2
    exit 1
  fi

  if ! id -nG | grep -qw "wireshark"; then
    echo "ERROR: User '$USER' is not in the 'wireshark' group." >&2
    exit 1
  fi

  if [[ -z "${IFACE:-}" ]] || ! ip link show "$IFACE" >/dev/null 2>&1; then
    echo "ERROR: Could not detect a valid active network interface." >&2
    exit 1
  fi

  mkdir -p "$DATA_DIR" "$LOG_DIR"

  local free_mb
  free_mb="$(df -Pm "$DATA_DIR" | awk 'NR==2 {print $4}')"
  if (( free_mb < MIN_FREE_MB )); then
    echo "ERROR: Free disk space (${free_mb} MB) is below safety threshold (${MIN_FREE_MB} MB)." >&2
    exit 1
  fi
}

explain_flags() {
  cat << EXPLAIN
--- Wireshark CLI (tshark) Flag Breakdown ---
Interface detected : $IFACE
-i $IFACE          : Listen on your active network interface ($IFACE)
-f "$CAPTURE_FILTER"
                   : Kernel BPF capture filter — drops non-DNS traffic early
-Y "$DISPLAY_FILTER"
                   : Wireshark display filter — keeps DNS queries only (response=0)
-l                 : Flush output after every packet (prevents 0-byte live logs)
-a duration:$DURATION_SEC
                   : Auto-stop safety limit after $DURATION_SEC seconds
-T fields          : Output selected protocol fields as text instead of raw packets
-E header=y        : Print column headers on line 1
-E separator=/t    : Use tab characters between columns (.tsv format)
-e frame.time      : Column 1 — timestamp of packet
-e ip.src          : Column 2 — source IP address
-e dns.qry.name    : Column 3 — queried domain name
---------------------------------------------
EXPLAIN
}

write_logrotate_example() {
  cat << ROTATE > "$LOGROTATE_SNIPPET"
# Educational logrotate rule (not installed into /etc/logrotate.d/ to avoid sudo)
$DATA_DIR/${JOB_NAME}_*.tsv {
    daily                  # Check rotation once per day
    rotate $KEEP_FILES     # Keep the last $KEEP_FILES rotated logs
    compress               # Gzip older logs to save disk space
    missingok              # Do not error if no log exists yet
    notifempty             # Skip empty files
    copytruncate           # Copy then truncate open file safely
}
ROTATE
}

cleanup_old_logs() {
  # Simple non-root retention: keep newest $KEEP_FILES logs for this job
  local files
  mapfile -t files < <(ls -1t "$DATA_DIR/${JOB_NAME}_"*.tsv 2>/dev/null || true)
  if (( ${#files[@]} > KEEP_FILES )); then
    rm -f -- "${files[@]:$KEEP_FILES}"
  fi
  rm -f "$PID_FILE"
}

start_capture() {
  trap cleanup_old_logs EXIT INT TERM
  echo "$$" > "$PID_FILE"

  echo "Starting capture on '$IFACE' for ${DURATION_SEC}s..."
  echo "Output file: $OUT_FILE"

  tshark -i "$IFACE" \
    -f "$CAPTURE_FILTER" \
    -Y "$DISPLAY_FILTER" \
    -l \
    -a "duration:$DURATION_SEC" \
    -T fields \
    -E header=y \
    -E separator=/t \
    -e frame.time \
    -e ip.src \
    -e dns.qry.name > "$OUT_FILE"
}

check_dependencies
write_logrotate_example
explain_flags
start_capture
