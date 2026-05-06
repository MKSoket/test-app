#!/usr/bin/env bash

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
LOG_DIR="${PROJECT_DIR}/logs"
LOG_FILE="${LOG_DIR}/server-info-$(date '+%Y%m%d').log"

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/server-info.sh [URL ...]
  ./scripts/server-info.sh --help

Description:
  Prints server diagnostics and optionally checks HTTP service availability.

Examples:
  ./scripts/server-info.sh
  ./scripts/server-info.sh http://localhost:5000/health http://localhost:8080/health
USAGE
}

has_command() {
  command -v "$1" >/dev/null 2>&1
}

log_setup() {
  mkdir -p "${LOG_DIR}"
  exec > >(tee -a "${LOG_FILE}") 2>&1
}

print_system_info() {
  local os_name="unknown"
  local uptime_value="unknown"

  if [[ -r /etc/os-release ]]; then
    os_name="$(awk -F= '/^PRETTY_NAME=/ {gsub(/"/, "", $2); print $2}' /etc/os-release)"
    os_name="${os_name:-unknown}"
  fi

  if has_command uptime; then
    uptime_value="$(uptime -p 2>/dev/null || uptime)"
  fi

  cat <<EOF
=== Server Diagnostics ===
Date:     $(date '+%Y-%m-%d %H:%M:%S')
Hostname: $(hostname)
OS:       ${os_name}
Kernel:   $(uname -r)
Uptime:   ${uptime_value}
Log file: ${LOG_FILE}
EOF
}

print_resources() {
  local cpu_cores="unknown"
  local load_average="unknown"
  local ram_line="unknown"
  local disk_line="unknown"

  if has_command nproc; then
    cpu_cores="$(nproc)"
  fi

  if [[ -r /proc/loadavg ]]; then
    load_average="$(awk '{print $1", "$2", "$3}' /proc/loadavg)"
  elif has_command uptime; then
    load_average="$(uptime | awk -F'load average:' '{gsub(/^ /, "", $2); print $2}')"
  fi

  if has_command free; then
    ram_line="$(free -h | awk '/^Mem:/ {print $3 " / " $2}')"
  fi

  if has_command df; then
    disk_line="$(df -h / | awk 'NR==2 {print $3 " / " $2 " (" $5 ")"}')"
  fi

  cat <<EOF

=== Resources ===
CPU:      ${cpu_cores} cores, load average: ${load_average}
RAM:      ${ram_line}
Disk /:   ${disk_line}
EOF
}

print_docker_info() {
  echo
  echo "=== Docker ==="

  if ! has_command docker; then
    echo "Docker is not installed or not available in PATH."
    return
  fi

  if ! docker info >/dev/null 2>&1; then
    echo "Docker is installed, but daemon is not available for current user."
    return
  fi

  docker ps --format 'table {{.ID}}\t{{.Image}}\t{{.Status}}'
}

format_ms() {
  awk -v seconds="$1" 'BEGIN {printf "%.0f", seconds * 1000}'
}

check_service() {
  local url="$1"
  local curl_output=""
  local curl_status=0
  local http_code="000"
  local response_time="0"
  local response_time_ms="0"
  local curl_error_file=""
  local curl_error=""

  curl_error_file="$(mktemp)"
  curl_output="$(curl -sS -o /dev/null -w '%{http_code} %{time_total}' --connect-timeout 3 --max-time 10 "${url}" 2>"${curl_error_file}")"
  curl_status=$?
  curl_error="$(tr '\n' ' ' < "${curl_error_file}")"
  rm -f "${curl_error_file}"

  if [[ ${curl_status} -ne 0 ]]; then
    echo "[FAIL] ${url} (${curl_error:-curl error})"
    return 1
  fi

  read -r http_code response_time <<< "${curl_output}"
  response_time_ms="$(format_ms "${response_time}")"

  if [[ ${http_code} =~ ^[23][0-9][0-9]$ ]]; then
    echo "[OK]   ${url} (${http_code}, ${response_time_ms}ms)"
    return 0
  fi

  echo "[FAIL] ${url} (${http_code}, ${response_time_ms}ms)"
  return 1
}

check_services() {
  local urls=("$@")
  local total="${#urls[@]}"
  local healthy=0
  local url=""

  if [[ ${total} -eq 0 ]]; then
    return 0
  fi

  echo
  echo "=== Service Health Checks ==="

  if ! has_command curl; then
    echo "curl is required for HTTP health checks, but it is not installed."
    echo "Result: 0/${total} services healthy"
    return 1
  fi

  for url in "${urls[@]}"; do
    if check_service "${url}"; then
      healthy=$((healthy + 1))
    fi
  done

  echo
  echo "Result: ${healthy}/${total} services healthy"

  if [[ ${healthy} -eq ${total} ]]; then
    return 0
  fi

  return 1
}

validate_args() {
  local arg=""

  for arg in "$@"; do
    case "${arg}" in
      --help|-h)
        usage
        exit 0
        ;;
      -*)
        echo "Unknown option: ${arg}" >&2
        usage >&2
        exit 2
        ;;
      *)
        ;;
    esac
  done
}

main() {
  validate_args "$@"
  log_setup
  print_system_info
  print_resources
  print_docker_info
  check_services "$@"
}

main "$@"
