#!/usr/bin/env bash
set -Eeuo pipefail

# STRATA + Qwen3.8-Flash-Next IQ3_S on Ubuntu / Ryzen AI Max+ (64 GB UMA)
DATA_DIR="${STRATA_DATA_DIR:-$HOME/Strata-data}"
STATE_DIR="${STRATA_STATE_DIR:-$HOME/.local/share/strata}"
MODEL_CONTEXT="${STRATA_CONTEXT:-32k}"
# Use the official Hugging Face endpoint unless explicitly overridden.
export HF_ENDPOINT="${HF_ENDPOINT:-https://huggingface.co}"

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
note() { printf '\n== %s ==\n' "$*"; }

[[ "$(id -u)" -ne 0 ]] || die "Run as your normal SSH user, not root."
[[ -r /etc/os-release ]] || die "Cannot identify operating system."
. /etc/os-release
[[ "${ID:-}" == ubuntu ]] || die "This runbook targets Ubuntu; detected ${PRETTY_NAME:-unknown}."
if ! command -v dmidecode >/dev/null 2>&1; then
  sudo apt-get update
  sudo apt-get install -y dmidecode
fi
physical_mem_gib="$(sudo dmidecode --type 17 | awk '
  /^[[:space:]]*Size: [0-9]+/ {
    value = $2; unit = $3
    if (unit == "GB") total += value
    else if (unit == "MB") total += value / 1024
  }
  END { printf "%d", total }
')"
(( physical_mem_gib >= 60 && physical_mem_gib <= 68 )) || die "Expected a 64 GB physical-memory host (SMBIOS reports ${physical_mem_gib} GB)."
printf 'SMBIOS physical memory: %s GB; Linux MemTotal: ' "$physical_mem_gib"
awk '/^MemTotal:/ {printf "%.1f GiB\n", $2 / 1024 / 1024}' /proc/meminfo

note "Checking Strix Halo GPU"
if ! command -v lspci >/dev/null 2>&1; then
  sudo apt-get update
  sudo apt-get install -y pciutils
fi
gpu_line="$(lspci -nn | grep -iE 'VGA|Display' | grep -i '1002:1586' | head -n 1 || true)"
[[ -n "$gpu_line" ]] || die "AMD PCI ID 1002:1586 (Ryzen AI Max Strix Halo / gfx1151) was not found. Stop and confirm hardware."
printf '%s\n' "$gpu_line"

note "Checking storage"
mkdir -p "$DATA_DIR" "$STATE_DIR"
available_kib="$(df -Pk "$DATA_DIR" | awk 'NR==2 {print $4}')"
available_gib=$((available_kib / 1024 / 1024))
(( available_gib >= 150 )) || die "Need at least 150 GiB free on the model filesystem; found ${available_gib} GiB at $DATA_DIR."
df -h "$DATA_DIR"

note "Installing STRATA Terminal"
sudo apt-get update
sudo apt-get install -y ca-certificates curl
installer="$(mktemp)"
trap 'rm -f "$installer"' EXIT
curl -fsSL --connect-timeout 15 --max-time 120 https://github.com/Niko1221/Strata/releases/latest/download/install.sh -o "$installer"
sh "$installer"
export PATH="$HOME/.local/bin:$PATH"
command -v strata >/dev/null 2>&1 || die "STRATA installed, but 'strata' is not on PATH. Open a new SSH session and rerun."
strata --version

note "Reviewing the model plan"
plan_file="$STATE_DIR/iq3s-plan.json"
strata launch --family qwen --model IQ3_S --context "$MODEL_CONTEXT" \
  --vision off --parallel 1 --data-dir "$DATA_DIR" --plan --output json | tee "$plan_file"
printf '\nPlan saved to: %s\n' "$plan_file"
printf 'Confirm it resolves to Qwen3.8-Flash-Next IQ3_S and the Linux Strix Halo HIP engine.\n'
if [[ "${STRATA_AUTO_CONFIRM:-0}" != 1 ]]; then
  read -r -p 'Type DEPLOY to download and start the model, or anything else to stop: ' answer
  [[ "$answer" == DEPLOY ]] || { printf 'Stopped before model download.\n'; exit 0; }
else
  printf 'STRATA_AUTO_CONFIRM=1; proceeding without an interactive prompt.\n'
fi

note "Downloading and starting local-only model server"
strata launch --family qwen --model IQ3_S --context "$MODEL_CONTEXT" \
  --vision off --parallel 1 --data-dir "$DATA_DIR" --access local --port 8080 \
  --save-preset "Qwen38-Flash-Next-IQ3_S-64GB" --yes --no-tui

note "Checking service health"
strata launch --status
strata doctor --live
curl --retry 20 --retry-connrefused --retry-delay 3 --retry-max-time 90 -fsS http://127.0.0.1:8080/health
printf '\nModels endpoint:\n'
curl --retry 5 --retry-connrefused --retry-delay 2 --retry-max-time 30 -fsS http://127.0.0.1:8080/v1/models
printf '\n\nDeployment finished. API is bound to localhost only (127.0.0.1:8080).\n'
