#!/usr/bin/env bash
# ============================================================================ #
# **************************  Migrator / OS Reinstallation multipurpose Tool.  #
# *Written By Chike Egbuna * DD + Rsync Migrations/Backup modes are available. #
# ************************** Incremental, full + dry backup options available  #
# Server System status available for basic server performance insight + stats. #
# Please note this tool will install numerous required dependencies automatic. #
# Network repair script *************************** OS install feature use tool#
# available fo DD where * ONE-CLICK MULTI TOOLBOX * reinstall by ~bin456789 to #
# grub + initramfs need *************************** reinstall OS' over network #
# reinitalization after a migration.| *https://github.com/bin456789/reinstall* #
# ============================================================================ #
# === Build: Jan 2026 === # === Updated: Dec 2026 == # === Version#: 1.0.0 === #
# ====== One-Click ====== #
# ==== OCB Module ====
mkdir -p /etc/one-click/ocb/benchmarks || return 1
ocb_setup() {
  collect_sysinfo
  if ! command -v iperf3 &> /dev/null; then
    if command -v apt &> /dev/null; then
      sudo apt -y update &> /dev/null
      echo 'iperf3 iperf3/start_daemon boolean false' | sudo debconf-set-selections
      DEBIAN_FRONTEND=noninteractive apt-get install -y iperf3 fio &> /dev/null
    else
      dnf -y install iperf3 fio &> /dev/null
    fi
  fi
  install_dep "fio" "type fio" "fio" "$pkg_mgr" true
  install_dep "iperf3" "type iperf3" "iperf3" "$pkg_mgr" true
  install_dep "sysbench" "type sysbench" "sysbench" "$pkg_mgr" true
  install_dep "openssl" "type openssl" "openssl" "$pkg_mgr" true
  mkdir -p /etc/one-click/ocb/benchmarks
# ==== Check System Resources ====
  no_gb=0
  bench_dir=/etc/one-click/ocb/benchmarks
  bench_ext="bench_$(date +'%F-%T').sysbench"
  start=$(date +%s)
  disk=($(ls -1 /sys/block/))
  cpu_model=$(awk -F: '$1 ~ /^Model name/{gsub("  ","");print $2}' <(lscpu))
  size="$ram"
  read_ram=$(sysbench memory --memory-block-size=1M --memory-total-size="$size" --memory-oper=read run)
  write_ram=$(sysbench memory --memory-block-size=1M --memory-total-size="$size" --memory-oper=write run)
  throughput=($(awk -F'[)(]' '/MiB/{print $2}' <<< "$read_ram"))
  total=$(awk '/transferred/{print $1}' <<< "$read_ram")
  ops=$(awk '/operations:/{print $3}' <<< "$read_ram")
  write_throughput=($(awk -F'[)(]' '/MiB/{print $2}' <<< "$write_ram"))
  write_total=$(awk '/transferred/{print $1}' <<< "$write_ram")
  write_ops=$(awk '/operations:/{print $3}' <<< "$write_ram")
  if [[ -n "$sys_ip" ]]; then
    isp_response=$(curl -s --max-time 5 http://ip-api.com/line?fields=isp,country,as,location,countryCode,query || true)
    isp=$(awk 'NR==3' <<< "$isp_response")
    isp3=$(awk 'NR==4 {print $1}' <<< "$isp_response")
    isp5=$(awk 'NR==1' <<< "$isp_response")
    isp6=$(awk 'NR==2' <<< "$isp_response")
  else
    isp=$(jq -r '.network.autonomous_system.organization' <<< "$api_response")
    isp2=$(jq -r '.network.autonomous_system.organization' <<< "$api_response")
    isp3="AS$(jq -r '.network.autonomous_system.asn' <<< $api_response)"
    isp4=$(jq -r '.network.cidr' <<< $api_response)
    isp5=$(jq -r '.location.country' <<< $api_response)
    isp6=$(jq -r '.network.autonomous_system.country' <<< $api_response)
  fi
}
init() {
if [[ "${#ram}" -eq 4 ]]; then
  ram="$(awk '/Mem/{print $2}' <(free -h))B"
elif [[ "${#ram}" -eq 5 ]]; then
  ram="$(awk '/Mem/{print $2}' <(free -h))B"
elif [[ "${#ram}" -eq 6 ]]; then
  ram="$(awk '/Mem/{print $2}' <(free -h))B"
elif [[ "${#ram}" -eq 7 ]]; then
  ram="$(awk '/Mem/{print $2}' <(free -h))B"
fi
if [[ "${#swap}" -eq 4 ]]; then
  swap="$(awk '/Swap/{print $2}' <(free -h))B"
elif [[ "${#swap}" -eq 5 ]]; then
  swap="$(awk '/Swap/{print $2}' <(free -h))B"
elif [[ "${#swap}" -eq 6 ]]; then
  swap="$(awk '/Swap/{print $2}' <(free -h))B"
elif [[ "${#swap}" -eq 7 ]]; then
  swap="$(awk '/Swap/{print $2}' <(free -h))B"
fi
if [[ "${#uptime}" -eq 19 ]]; then
  uptime="${uptime}"
fi
if command -v systemd-detect-virt &>/dev/null; then
  virt=$(systemd-detect-virt || true)
  [[ "$virt" == "none" ]] && virt="Baremetal"
elif command -v virt-what &>/dev/null; then
  virt=$(virt-what)
  [[ -z "$virt" ]] && virt="Baremetal"
else
    virt="Unknown"
fi
if is_online; then
  ipv4="${green}✔ IPv4: Online${blue}"
else
  ipv4="${red}✖ IPv4: Offline${blue}"
fi
if is_v6_online; then
  ipv6="${green}✔ IPv6: Online${blue}"
else
  ipv6="${red}✖ IPv6: Offline${blue}"
fi
if [[ "$ipv4" == "✔ IPv4: Online" ]]; then
  primary=IPv4
else
  primary=IPv6
fi
if grep -q aes /proc/cpuinfo; then
    aes="${green}✔ Yes${blue}"
else
    aes="${red}✖ No${blue}"
fi
if grep -E -q '(vmx|svm)' /proc/cpuinfo; then
    x_v="${green}✔ Yes${blue}"
else
    x_v="${red}✖ No${blue}"
fi
}
print_row() {
  local key_width val_width key val cleaned visible pad
  key_width="$1"
  val_width="$2"
  key="$3"
  val="$4"
  cleaned=$(sed -r 's/\x1B\[[0-9;]*[mK]//g' <<< "$val")
  visible=$(printf "%s" "$cleaned" | wc -m)
  pad=$((val_width - visible))
  (( pad < 0 )) && pad=0
  printf "${blue}│ %-*s │ %s%*s │${reset}\n" \
    "$key_width" "$key" \
    "$val" "$pad" ""
}
print_table() {
  local key_width val_width total_width inner_width border core_plural
  key_width=15
  val_width=78
  i=0
  n=0
  if [[ "${cpu_cores:-}" -gt 1 ]]; then
    core_plural="cores"
  else
    core_plural="core"
  fi
  total_width=$((key_width + val_width + 7))
  inner_width=$((total_width - 2))
  border=$(printf '─%.0s' $(seq 1 "$inner_width"))
  printf "${blue}┌%s┐${reset}\n" "$border"
  printf "${blue}│ %-*s │${reset}\n" "$((total_width-4))" "Basic System Information"
  printf "${blue}├%s┤${reset}\n" "$border"
  print_row "$key_width" "$val_width" "Uptime" "$uptime"
  print_row "$key_width" "$val_width" "Processor" "$cpu_model"
  print_row "$key_width" "$val_width" "Cores" "$cpu_cores $core_plural"
  print_row "$key_width" "$val_width" "AES-NI" "$aes"
  print_row "$key_width" "$val_width" "VM-x/AMD-V" "$x_v"
  print_row "$key_width" "$val_width" "RAM" "$ram"
  print_row "$key_width" "$val_width" "Swap" "$swap"
  lsblk -dno NAME,SIZE,TYPE | awk '$3=="disk"{print $1,$2}' | while read -r d s; do
    print_row "$key_width" "$val_width" "Disk$((++i))" "${yellow}${d}${blue} - $s"
    if [[ -r /sys/block/$d/device/modalias ]]; then
      name=$(< /sys/block/$d/device/modalias)
    elif [[ -r /sys/block/$d/device/model ]]; then
      name=$(< /sys/block/$d/device/model)
    elif [[ -r /sys/block/$d/device/vendor ]]; then
      vendor=$(< /sys/block/$d/device/vendor)
      name="$vendor VirtIO Disk"
    else
      name="Unknown Disk"
    fi
    print_row "$key_width" "$val_width" "Disk Name$((++n))" "$(tput setaf 214)$name${blue}"
  done
  print_row "$key_width" "$val_width" "Distro" "$distro"
  print_row "$key_width" "$val_width" "Kernel" "$kernel"
  print_row "$key_width" "$val_width" "VM Type" "$virt"
  print_row "$key_width" "$val_width" "Connectivity" "$ipv4 / $ipv6"
  print_row "$key_width" "$val_width" "ISP" "${isp:-${ip_upstream}}"
  print_row "$key_width" "$val_width" "ASN" "${isp3:-${ip_asn}}"
  print_row "$key_width" "$val_width" "Location" "${isp6:-${location}}"
  print_row "$key_width" "$val_width" "Country" "${isp5:-${country}}"
  printf "${blue}└%s┘${reset}\n" "$border"
}
ram_bench() {
  # ==== RAM BENCH ====
  printf "${blue}%s${reset}\n" \
    "┌──────────────────────────────────────────────────────────────────────────────────────────────────┐"
  printf "${blue}│%-20s %-15s %-15s %-45s│${reset}\n" \
    "Test" "Total MiB" "MiB/sec" "Ops/sec"
  printf "${yellow}%s${reset}\n" \
    "├──────────────────────────────────────────────────────────────────────────────────────────────────┤" \
    "│ RAM Bandwidth Benchmark                                                                          │" \
    "├──────────────────────────────────────────────────────────────────────────────────────────────────┤"

  printf "${blue}│%-20s %-15s %-15s %-45s│${reset}\n" \
    "Read" "$total" "${throughput[0]}" "$ops" \
    "Write" "$write_total" "${write_throughput[0]}" "$write_ops"
  printf "${blue}%s${reset}\n" \
    "└──────────────────────────────────────────────────────────────────────────────────────────────────┘"
}
gb_check() {
  if (( avail_mem < 1500 )); then
    printf "$(tput setaf 100)%s${reset}\n" \
      "┌──────────────────────────────────────────────────────────────────────────────────────────────────┐" \
      "│ RAM is not enough to run Geekbench.                                                              │" \
      "│ Geekbench will not be run. Will use sysbench instead.                                            │" \
      "└──────────────────────────────────────────────────────────────────────────────────────────────────┘"
    no_gb=1
  fi
  if (( avail_disk < 7 )); then
    printf "$(tput setaf 100)%s${reset}\n" \
      "┌──────────────────────────────────────────────────────────────────────────────────────────────────┐" \
      "│ Storage is too small for Geekbench.                                                              │" \
      "│ Geekbench will not be run. Will use sysbench instead.                                            │" \
      "└──────────────────────────────────────────────────────────────────────────────────────────────────┘"
    no_gb=1
  fi
}
iperf_run() {
  if ping -4 -c1 google.com &> /dev/null; then
    iperf_table "IPv4"
  else
    printf "${red}%s${reset}\n" \
      "┌──────────────────────────────────────────────────────────────────────────────────────────────────┐" \
      "│ No IPv4 connectivity detected. Skipping IPv4 iperf tests.                                        │" \
      "└──────────────────────────────────────────────────────────────────────────────────────────────────┘"
  fi
  if ping -6 -c1 google.com &>/dev/null; then
    iperf_table "IPv6"
  else
    printf "${red}%s${reset}\n" \
      "┌──────────────────────────────────────────────────────────────────────────────────────────────────┐" \
      "│ No IPv6 connectivity detected. Skipping IPv6 iperf tests.                                        │" \
      "└──────────────────────────────────────────────────────────────────────────────────────────────────┘"
  fi
}
run_sysbench() {
  threads=$(nproc)
  time_sec=65
  cpu_max_prime=30000
  local single_output single_rate
  single_output=$(sysbench cpu --threads=1 --time=$time_sec --cpu-max-prime=$cpu_max_prime run) || return 1
  single_rate=$(awk '/events per second:/ {print $NF}' <<< "$single_output")
  cpu_output=$(sysbench cpu --threads=$threads --time=$time_sec --cpu-max-prime=$cpu_max_prime run) || return 1
  # ==== PARSE RESULTS ====
  total_time=$(awk -F: '/total time:/ {gsub(/ /,"",$2); print $2}' <<< "$cpu_output")
  events_sec=$(awk -F: '/events per second:/ {gsub(/ /,"",$2); print $2}' <<< "$cpu_output")
  min_time=$(awk -F: '/min:/ {gsub(/ /,"",$2); print $2}' <<< "$cpu_output")
  avg_time=$(awk -F: '/avg:/ {gsub(/ /,"",$2); print $2}' <<< "$cpu_output")
  max_time=$(awk -F: '/max:/ {gsub(/ /,"",$2); print $2}' <<< "$cpu_output")
  timestamp=$(date '+%F %T')
  # ==== Config ====
  [[ "$single_rate" =~ ^[0-9]+([.][0-9]+)?$ && "$events_sec" =~ ^[0-9]+([.][0-9]+)?$ ]] || return 1
  printf 'single=%s\nmulti=%s\n' "$single_rate" "$events_sec" > /etc/one-click/ocb/meta.conf || return 1
  # ==== PRINT TABLE ====
  printf "${blue}%s${reset}\n" \
    "┌──────────────────────────────────────────────────────────────────────────────────────────────────┐"
  printf "${blue}│%-20s %-15s %-15s %-45s│${reset}\n" \
    "Test" "Total Sec" "Events/sec" "Min/Avg/Max ms"
  printf "${yellow}%s${reset}\n" \
    "├──────────────────────────────────────────────────────────────────────────────────────────────────┤" \
    "│ CPU Benchmark (sysbench)                                                                         │" \
    "├──────────────────────────────────────────────────────────────────────────────────────────────────┤ "
  printf "${blue}│%-20s %-15s %-15s %-45s│${reset}\n" \
    "CPU Multi-Core" "$total_time" "$events_sec" "$min_time / $avg_time / $max_time"
  printf "${blue}%s${reset}\n" \
  "└──────────────────────────────────────────────────────────────────────────────────────────────────┘"
}
# ==== Run Script ====
run_ocb() {
  avail_mem=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
  avail_disk=$(awk 'NR != 1 {print $4}' <(sed 's/G//g' <(df -BG /)))
  local version gb_path gb_url
  version="${1}"
  gb_path="/etc/one-click/ocb/geekbench_${version}"
  header_notice "$ocb_header" "$ocb_banner" "3" "62"
  init
  expand_country "${country:-}"
  print_table
  fio_cpu_benchmark || return 1
  fio_disk_benchmark || return 1
  ram_bench || return 1
  iperf_run || return 1
  if (( no_gb == 1 )); then
    run_sysbench
  else
    geekbench_table "${version}" "$gb_path"
  fi
}
geek() {
  local gb_path="/etc/one-click/ocb/geekbench_${1:-7}"
  version="${1:-7}"
  header_notice "$ocb_header" "$ocb_banner" "3" "62"
  if (( no_gb == 1 )); then
    init
    expand_country "${country:-}"
    print_table
    run_sysbench
  else
    init
    expand_country "${country:-}"
    print_table
    geekbench_table "${version}" "$gb_path"
  fi
}
ocb_request() {
  local path="$1" body="$2" field="$3" response value attempt family=-4
  local -a headers=(-H 'Content-Type: application/json')
  if [[ "$path" == publish ]]; then headers+=(-H "x-ocb-token: $ocb_key"); fi
  for ((attempt=1; attempt<=10; attempt++)); do
    if response=$(curl "$family" -fsS --connect-timeout 3 --max-time 5 "${headers[@]}" --data-binary "@$body" "$api/$path") &&
       value=$(jq -er --arg key "$field" '.[$key] | strings | select(length>0 and (test("[[:cntrl:]]")|not))' <<< "$response"); then
      if [[ "$field" != url || "$value" =~ ^https?://[^/[:space:]]+(/[^[:space:]]*)?$ ]]; then
        printf '%s' "$value"
        return 0
      fi
    fi
    if [[ "$family" == -4 ]]; then family=-6; else family=-4; fi
    if (( attempt < 10 )); then sleep 1; fi
  done
  return 1
}
ocb_publish() {
  local api="${OCB_API_BASE_URL:-https://api.oneclick.i.ng:4000/v1}" challenge challenged ocb_key
  [[ "$api" == https://* ]] || return 1
  challenge=$(ocb_request request-challenge /dev/null challenge) || return 1
  printf '%s' "$challenge" > "$work/challenge" || return 1
  challenged=$(openssl pkeyutl -sign -inkey /etc/one-click/ocb/ocb.pem -rawin -in "$work/challenge" | base64 -w0) || return 1
  jq -n --arg c "$challenge" --arg s "$challenged" '{challenge:$c,signature:$s}' > "$work/request" || return 1
  ocb_key=$(ocb_request request-token "$work/request" token) || return 1
  base64 -w0 "$bench_result" > "$work/raw" || return 1
  jq -n --arg id "${gb_id:-${bench_result##*/}}" --arg metric "$metric" --rawfile raw "$work/raw" \
    --argjson single "$single" --argjson multi "$multi"     '{id:$id,version:"1",tool:"One-Click Bench",provider:"One-Click Bench",benchmark:{single:$single,multi:$multi,metric:$metric},raw_output:$raw}' > "$work/request" || return 1
  ocb_request publish "$work/request" url
}
ocb_finish_job() {
  local status="$1"
  jq -n --arg status "$status" --arg published "$publication" --arg url "$url" --arg gb "$gb_url" \
    --arg single "$single" --arg multi "$multi" --arg metric "$metric" --arg elapsed "$((SECONDS-start_seconds))" \
    --arg host "$(hostname)" --arg stamp "$(date -u +%FT%TZ)"     '{status:$status,publication:$published,metric:$metric,"Single Core Score":$single,"Multi Core Score":$multi,
      "GeekBench Results":$gb,"One-Click Results":$url,"Total Time Taken":$elapsed,hostname:$host,timestamp:$stamp}' > "$work/latest" &&
    mv -f "$work/latest" "$bench_dir/latest.json" &&
    printf '%s\n' "$status" > "$work/state" && mv -f "$work/state" "$bench_dir/job.state" &&
    touch "$bench_dir/COMPLETE"
}
ocb_job() {
  set -eo pipefail
  local mode="$1" version="${2:-7}" bench_dir=/etc/one-click/ocb/benchmarks
  local work start_seconds=$SECONDS publication=NOT_ATTEMPTED metric="" url="" gb_url="" gb_id="" single="" multi=""
  local start end bench_result suffix
  exec 8>"$bench_dir/job.lock" || return 1
  flock -n 8 || { error "A benchmark is already running."; return 1; }
  work=$(mktemp -d "$bench_dir/.run.XXXXXXXX") || return 1
  trap 'rc=$?; trap - EXIT; if ((rc)); then ocb_finish_job FAILED || :; fi; rm -rf "$work"; exit "$rc"' EXIT
  trap 'exit 1' INT TERM HUP
  rm -f "$bench_dir/COMPLETE" "$bench_dir/latest.json" /etc/one-click/ocb/meta.conf
  echo RUNNING > "$bench_dir/job.state"
  ocb_setup
  avail_mem=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
  avail_disk=$(df -BG --output=avail / | awk 'NR==2 {print int($1)}')
  gb_check
  if (( no_gb )); then
    metric=events_per_second
    suffix=sysbench
  else
    [[ "$version" =~ ^[567]$ ]] || return 1
    metric=geekbench_score
    suffix="gb$version"
    mkdir -p "/etc/one-click/ocb/geekbench_$version"
  fi
  local prefix=bench
  if [[ "$mode" == cpu && "$no_gb" == 0 ]]; then prefix=bench-only; fi
  bench_result="$bench_dir/${prefix}_$(date +'%F-%T').$suffix"
  if [[ "$mode" == cpu ]]; then
    geek "$version" | tee "$bench_result" || return 1
  else
    run_ocb "$version" | tee "$bench_result" || return 1
  fi
  sed -Ei 's/\x1B\[[0-9;]*[mK]//g;s/\x0F|\r//g;/Preparing Geekbench|Initializing Fio|Running (read|write) test/d;s/(hostname[^│]*│ ).*/\1ONE-CLICK REDACTED/I' "$bench_result"
  . /etc/one-click/ocb/meta.conf
  [[ "$single" =~ ^[0-9]+([.][0-9]+)?$ && "$multi" =~ ^[0-9]+([.][0-9]+)?$ ]] &&
    awk -v s="$single" -v m="$multi" 'BEGIN {exit !(s>0 && m>0)}' || return 1
  if url=$(ocb_publish); then publication=PUBLISHED; else publication=FAILED; warn "Benchmark completed; publication failed."; fi
  end=$(date +%s)
  total_time "$start" "$end" "$url" "$url"
  ocb_finish_job COMPLETE || return 1
  rm -f /etc/one-click/ocb/meta.conf
}
run_ocb_pipe() {
  ocb_job full "${1:-7}";
}
cpu_sys() {
  ocb_job cpu "${1:-7}";
}
