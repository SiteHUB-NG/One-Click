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
# === Build: Jan 2026 === # === Updated: Dec 2026 == # === Version#: 1.3.1 === #
# ====== One-Click ====== #
# ==== OCB Module ====
mkdir -p /etc/one-click/ocb/benchmarks || return 1
ocb_setup() {
  collect_sysinfo || return 1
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
  local size
  size=$(awk '/^MemTotal:/ {printf "%dM", int($2/1024)}' /proc/meminfo)
  [[ "$size" =~ ^[1-9][0-9]*M$ ]] || return 1
  read_ram=$(sysbench memory --memory-block-size=1M --memory-total-size="$size" --memory-oper=read --time=0 run) || return 1
  write_ram=$(sysbench memory --memory-block-size=1M --memory-total-size="$size" --memory-oper=write --time=0 run) || return 1
  throughput=($(awk -F'[)(]' '/MiB/{print $2}' <<< "$read_ram"))
  total=$(awk '/transferred/{print $1}' <<< "$read_ram")
  ops=$(awk '/operations:/{sub(/^.*\([[:space:]]*/,"");print $1;exit}' <<< "$read_ram")
  write_throughput=($(awk -F'[)(]' '/MiB/{print $2}' <<< "$write_ram"))
  write_total=$(awk '/transferred/{print $1}' <<< "$write_ram")
  write_ops=$(awk '/operations:/{sub(/^.*\([[:space:]]*/,"");print $1;exit}' <<< "$write_ram")
  if [[ -z "${throughput[0]:-}" || -z "${write_throughput[0]:-}" ||
        ! "$ops" =~ ^[0-9]+([.][0-9]+)?$ || ! "$write_ops" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
    error "Sysbench returned incomplete memory statistics."
    return 1
  fi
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
if [[ "$ram" == *BB ]]; then
  ram="${ram%B}"
fi
if [[ "$swap" == *BB ]]; then
  swap="${swap%B}"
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
  if ping -4 -c1 -W 3 google.com &> /dev/null; then
    iperf_table "IPv4"
  else
    printf "${red}%s${reset}\n" \
      "┌──────────────────────────────────────────────────────────────────────────────────────────────────┐" \
      "│ No IPv4 connectivity detected. Skipping IPv4 iperf tests.                                        │" \
      "└──────────────────────────────────────────────────────────────────────────────────────────────────┘"
  fi
  if ping -6 -c1 -W 3 google.com &>/dev/null; then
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
  jq -n --arg s "$single_rate" --arg m "$events_sec" '{single:($s|tonumber),multi:($m|tonumber)}' > "$work/measurement.json" || return 1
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
ocb_config() {
  local config=/etc/one-click/ocb/api.json json='{}'
  if [[ -e "$config" || -L "$config" ]]; then
    [[ -f "$config" && ! -L "$config" && "$(stat -c %u "$config")" == 0 && -z "$(find "$config" -perm /022 -print)" ]] ||
      { error "The benchmark API configuration must be root-owned and writable only by root."; return 1; }
    json=$(jq -cse 'if length==1 then .[0] | select(type=="object") |
       select(all(.[];type=="string" and length>0 and (test("[[:cntrl:]]")|not))) |
       select(keys-["score_url","publication_base","signing_key"]==[])
       else empty end' "$config") || { error "Invalid One-Click benchmark API configuration."; return 1; }
  fi
  local legacy="http://api.oneclick.i.ng:3000/v1/geekbench/score"
  score_url="${OCB_SCORE_URL:-$(jq -r --arg url "$legacy" '.score_url // $url' <<< "$json")}"
  api="${OCB_API_BASE_URL:-$(jq -r '.publication_base // "https://api.oneclick.i.ng:4000/v1"' <<< "$json")}"
  api="${api%/}"
  signing_key=$(jq -r '.signing_key // "/etc/one-click/ocb/ocb.pem"' <<< "$json")
  [[ "$signing_key" == /* ]] && ocb_https_endpoint "$api" &&
    { [[ "$score_url" == "$legacy" ]] || ocb_https_endpoint "$score_url"; } ||
    { error "Invalid API endpoint or signing key path. Custom endpoints require HTTPS."; return 1; }
}
ocb_https_endpoint() {
  local re='^https://([a-zA-Z0-9]([a-zA-Z0-9.-]*[a-zA-Z0-9])?|\[[a-fA-F0-9:.]+\])(:([0-9]{1,5}))?(/[A-Za-z0-9._~/%+-]*)?$'
  [[ "$1" =~ $re ]] || return 1
  local host="${BASH_REMATCH[1]}" port="${BASH_REMATCH[4]:-443}"
  [[ "$host" != *..* && "$host" != *.-* && "$host" != *-.* ]] && (( 10#$port > 0 && 10#$port <= 65535 ))
}
ocb_post() {
  local endpoint="$1" payload="$2" dest="$3" code
  shift 3
  if ! code=$(curl -q --globoff --silent --show-error --connect-timeout 8 --max-time 30 --max-filesize 65536 \
      --proto '=http,https' --output "$dest" --write-out '%{http_code}' \
      -H 'Content-Type: application/json' "$@" --data-binary "@$payload" "$endpoint"); then
    error "Benchmark API connection failed for $endpoint"
    return 1
  fi
  if [[ ! "$code" =~ ^2[0-9][0-9]$ ]]; then
    error "Benchmark API returned HTTP $code for $endpoint"
    return 1
  fi
  [[ -s "$dest" ]] || { error "Benchmark API returned an empty response."; return 1; }
}
ocb_score_lookup() {
  local id="$1" version="$2" scores
  [[ "$id" =~ ^[1-9][0-9]{0,18}$ && "$version" =~ ^[567]$ ]] || return 1
  if [[ "$score_url" == http://* ]]; then
    warn "The legacy score service uses HTTP. The result cannot be authenticated. Configure score_url for HTTPS."
  fi
  jq -n --arg id "$id" --argjson v "$version" '{id:$id,version:$v}' > "$work/lookup" || return 1
  ocb_post "$score_url" "$work/lookup" "$work/score.json" || return 1
  scores=$(jq -ces --arg id "$id" --arg v "$version" '
    def score:
      if type=="string" and test("^[1-9][0-9]{0,8}$") then tonumber else . end
      | select(type=="number" and .>=1 and .<=999999999 and floor==.);
    select(length==1) | .[0] | select(type=="object" and (.error==null) and .success!=false) |
    select((has("id")|not) or (.id|tostring)==$id) |
    select((has("version")|not) or (.version|tostring)==$v) |
    .benchmark | {single:(.single|score),multi:(.multi|score)}' "$work/score.json") ||
    { error "The score service did not return two valid scores for Geekbench $version result $id."; return 1; }
  printf '%s\n' "$scores"
}
ocb_request() {
  local path="$1" body="$2" field="$3" value attempt
  local -a headers=()
  if [[ "$path" == publish ]]; then
    printf 'x-ocb-token: %s\n' "$ocb_key" > "$work/token.header" || return 1
    headers=(-H "@$work/token.header")
  fi
  for attempt in 1 2; do
    if ocb_post "$api/$path" "$body" "$work/response" "${headers[@]}"; then
      value=$(jq -ers --arg key "$field" 'select(length==1) | .[0] |
        select(type=="object" and .error==null and .success!=false) |
        .[$key] | strings | select(length>0 and (test("[[:cntrl:]]")|not))' "$work/response") ||
        { error "Missing or invalid $field in $path response."; return 1; }
      if [[ "$field" == url && ! "$value" =~ ^https?://[^/@[:space:]]+(/[^[:space:]]*)?$ ]]; then
        error "Invalid benchmark report URL."
        return 1
      fi
      printf '%s' "$value"
      return 0
    fi
    [[ "$path" == request-challenge && "$attempt" == 1 ]] || return 1
    sleep 1
  done
}
ocb_check_api() (
  set -eo pipefail
  umask 077
  local work score_url api signing_key ocb_key scores rc=0
  [[ $# == 2 && "$1" =~ ^[567]$ && "$2" =~ ^[1-9][0-9]{0,18}$ ]] ||
    { error "Usage: one-click bench --check-api <5|6|7> <public CPU result ID>"; return 1; }
  work=$(mktemp -d /etc/one-click/ocb/benchmarks/.check.XXXXXXXX) || return 1
  trap 'rm -rf -- "$work"' EXIT
  ocb_config || return 1
  printf 'Score lookup at %s\n' "$score_url"
  if scores=$(ocb_score_lookup "$2" "$1"); then
    jq -r '"PASS  Single-core \(.single)  Multi-core \(.multi)"' <<< "$scores"
  else
    printf 'FAIL  Score lookup\n' >&2
    rc=1
  fi
  printf 'Publication authentication at %s\n' "$api"
  if ocb_authenticate; then
    printf 'PASS  Challenge signed and token received\n'
  else
    printf 'FAIL  Publication authentication\n' >&2
    rc=1
  fi
  printf 'No benchmark was run or published.\n'
  return "$rc"
)
ocb_authenticate() {
  local challenge challenged
  [[ -r "$signing_key" && -f "$signing_key" ]] || { error "Publication signing key unavailable."; return 1; }
  challenge=$(ocb_request request-challenge /dev/null challenge) || return 1
  printf '%s' "$challenge" > "$work/challenge" || return 1
  challenged=$(openssl pkeyutl -sign -inkey "$signing_key" -rawin -in "$work/challenge" | base64 -w0) || return 1
  jq -n --arg c "$challenge" --arg s "$challenged" '{challenge:$c,signature:$s}' > "$work/request" || return 1
  ocb_key=$(ocb_request request-token "$work/request" token) || return 1
}
ocb_publish() {
  local ocb_key
  ocb_authenticate || return 1
  base64 -w0 "$bench_result" > "$work/raw" || return 1
  jq -n --arg id "${gb_id:-${bench_result##*/}}" --arg metric "$metric" --rawfile raw "$work/raw" \
    --argjson single "$single" --argjson multi "$multi" \
    '{id:$id,version:"1",tool:"One-Click Bench",provider:"One-Click Bench",benchmark:{single:$single,multi:$multi,metric:$metric},raw_output:$raw}' > "$work/request" || return 1
  ocb_request publish "$work/request" url
}
ocb_commit() {
  mkdir -p "$bench_dir/history" &&
    cp "$work/latest" "$work/snapshot" &&
    mv -f "$work/snapshot" "$bench_dir/history/$job_id.json" &&
    mv -f "$work/latest" "$bench_dir/latest.json" &&
    printf '%s\n' "$1" > "$work/state" &&
    mv -f "$work/state" "$bench_dir/job.state" &&
    touch "$bench_dir/COMPLETE"
}
ocb_finish_job() {
  local status="$1"
  jq -n --arg status "$status" --arg published "$publication" --arg url "$url" --arg gb "$gb_url" \
    --arg single "$single" --arg multi "$multi" --arg metric "$metric" --arg elapsed "$((SECONDS-start_seconds))" \
    --arg id "$job_id" --arg version "${sysbench_version:-$version}" --arg gb_id "$gb_id" --arg hash "$report_hash" \
    --arg report "${bench_result##*/}" --arg host "$(hostname)" --arg stamp "$(date -u +%FT%TZ)" \
    '{status:$status,publication:$published,metric:$metric,"Single Core Score":$single,"Multi Core Score":$multi,
      job_id:$id,version:$version,gb_id:$gb_id,report:$report,sha256:$hash,
      "GeekBench Results":$gb,"One-Click Results":$url,"Total Time Taken":$elapsed,hostname:$host,timestamp:$stamp}' > "$work/latest" &&
    ocb_commit "$status"
}
ocb_close() {
  local rc=$1
  trap - EXIT INT TERM HUP
  if (( ! saved )); then
    ocb_finish_job FAILED || error "Could not record failed benchmark."
    (( rc != 0 )) || rc=1
  fi
  if [[ "$swap_active" == yes ]] && ! swapoff "$work/swap"; then
    error "Temporary swap is still active at $work/swap. The file was retained."
    find "$work" -mindepth 1 -maxdepth 1 ! -name swap -exec rm -rf -- {} + || :
    exit 1
  fi
  rm -rf -- "$work"
  exit "$rc"
}
ocb_retry_publish() (
  set -eo pipefail
  umask 077
  local bench_dir=/etc/one-click/ocb/benchmarks work job_id latest report bench_result report_hash
  local api score_url signing_key metric single multi gb_id url
  exec 8>"$bench_dir/job.lock" || return 1
  flock -n 8 || { error "A benchmark is already running."; return 1; }
  latest="$bench_dir/latest.json"
  [[ -f "$bench_dir/COMPLETE" && -s "$latest" ]] && jq -e '
    .status=="COMPLETE" and .publication=="FAILED" and .["One-Click Results"]==""
    and (.job_id|test("^[a-f0-9]{32}$")) and (.sha256|test("^[a-f0-9]{64}$"))
    and (.report|test("^bench(-only)?_[0-9T_:-]+[.](gb[567]|sysbench)$"))
    and (.metric=="events_per_second" or .metric=="geekbench_score")
    and (.["Single Core Score"]|tonumber>0) and (.["Multi Core Score"]|tonumber>0)' "$latest" >/dev/null ||
    { error "No completed result awaiting publication."; return 1; }
  job_id=$(jq -r .job_id "$latest")
  report=$(jq -r .report "$latest")
  bench_result="$bench_dir/$report"
  report_hash=$(jq -r .sha256 "$latest")
  [[ "$report" != */* && ! -L "$bench_result" && -s "$bench_result" && "$(sha256sum "$bench_result" | cut -d' ' -f1)" == "$report_hash" ]] ||
    { error "Saved report missing or changed. Publication cancelled."; return 1; }
  metric=$(jq -r .metric "$latest")
  single=$(jq -r '."Single Core Score"' "$latest")
  multi=$(jq -r '."Multi Core Score"' "$latest")
  gb_id=$(jq -r .gb_id "$latest")
  work=$(mktemp -d "$bench_dir/.run.XXXXXXXX") || return 1
  trap 'rm -rf -- "$work"' EXIT
  ocb_config || return 1
  url=$(ocb_publish) || { error "Publication failed. Your saved report is unchanged."; return 2; }
  jq --arg url "$url" '.publication="PUBLISHED" | .["One-Click Results"]=$url' "$latest" > "$work/latest" || return 1
  ocb_commit COMPLETE || return 1
  printf 'Published %s\n' "$url"
)
ocb_job() (
  set -eo pipefail
  umask 077
  local mode="$1" version="${2:-7}" bench_dir=/etc/one-click/ocb/benchmarks
  local work start_seconds=$SECONDS publication=NOT_ATTEMPTED metric="" url="" gb_url="" gb_id="" single="" multi=""
  local api score_url signing_key job_id="${OCB_DISPATCH_ID:-}" saved=0 swap_active=no
  local start end bench_result="" report_hash="" suffix measurement prefix=bench
  [[ "$version" =~ ^[567]$ ]] || { error "Choose Geekbench 5, 6 or 7."; return 1; }
  if [[ -z "$job_id" ]]; then job_id=$(tr -d '-' </proc/sys/kernel/random/uuid); fi
  [[ "$job_id" =~ ^[a-f0-9]{32}$ ]] || return 1
  exec 8>"$bench_dir/job.lock" || return 1
  flock -n 8 || { error "A benchmark is already running."; return 1; }
  work=$(mktemp -d "$bench_dir/.run.XXXXXXXX") || return 1
  trap 'ocb_close "$?"' EXIT
  trap 'exit 1' INT TERM HUP
  printf 'RUNNING\n' > "$work/state" && mv -f "$work/state" "$bench_dir/job.state" || return 1
  rm -f "$bench_dir/COMPLETE" "$bench_dir/latest.json" || return 1
  ocb_config || return 1
  if [[ -n "${OCB_DISPATCH_ID:-}" ]]; then
    printf '%s\n' "$job_id" > "$work/ack" && mv "$work/ack" "$bench_dir/.ack-$job_id" || return 1
  fi
  ocb_setup || return 1
  avail_mem=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
  avail_disk=$(df -BG --output=avail / | awk 'NR==2 {print int($1)}')
  gb_check
  if (( no_gb )); then
    local sysbench_version
    sysbench_version=$(sysbench --version 2>/dev/null | awk 'NR==1{print $2}') || sysbench_version=unknown
    metric=events_per_second
    suffix=sysbench
  else
    metric=geekbench_score
    suffix="gb$version"
    mkdir -p "/etc/one-click/ocb/geekbench_$version" || return 1
    if (( avail_mem < 3500 )); then
      if fallocate -l 2G "$work/swap" && chmod 600 "$work/swap" &&
          mkswap "$work/swap" >/dev/null && swapon "$work/swap"; then
        swap_active=yes
      else
        rm -f "$work/swap"
        warn "Temporary swap unavailable. Continuing with existing memory."
      fi
    fi
  fi
  if [[ "$mode" == cpu && "$no_gb" == 0 ]]; then prefix=bench-only; fi
  bench_result="$bench_dir/${prefix}_$(date +'%F-%T-%N').$suffix"
  if [[ "$mode" == cpu ]]; then
    geek "$version" | tee "$bench_result" || return 1
  else
    run_ocb "$version" | tee "$bench_result" || return 1
  fi
  sed -Ei 's/\x1B\[[0-9;]*[mK]//g;s/\x0F|\r//g;/Preparing Geekbench|Initializing Fio|Running (read|write) test/d;s/(hostname[^│]*│ ).*/\1ONE-CLICK REDACTED/I' "$bench_result" || return 1
  measurement=$(jq -ces 'select(length==1) | .[0] |
    select(all(.single,.multi; type=="number" and .>0 and .<1e12))' "$work/measurement.json") ||
    { error "Benchmark did not produce a valid result."; return 1; }
  single=$(jq -r .single <<< "$measurement")
  multi=$(jq -r .multi <<< "$measurement")
  if [[ "$metric" == geekbench_score ]]; then
    gb_id=$(jq -er '.gb_id' <<< "$measurement") || return 1
    gb_url=$(jq -er '.gb_url' <<< "$measurement") || return 1
    [[ "$gb_id" =~ ^[1-9][0-9]{0,18}$ && "${gb_url%/}" == "https://browser.geekbench.com/v$version/cpu/$gb_id" ]] || return 1
    printf '%s|%s|%s|%s|GB%s\n' "$(date '+%F %T')" "$single" "$multi" "$gb_url" "$version" >> /etc/one-click/ocb/ocb_results.txt || return 1
  fi
  report_hash=$(sha256sum "$bench_result" | cut -d' ' -f1) || return 1
  if url=$(ocb_publish); then publication=PUBLISHED
  else
    url=""
    publication=FAILED
    warn "Report saved locally. Publication failed. Retry with one-click bench --retry-publish."
  fi
  end=$(date +%s)
  total_time "$start" "$end" "$url" "$url"
  ocb_finish_job COMPLETE || return 1
  saved=1
  [[ "$publication" == PUBLISHED ]] || return 2
  return 0
)
run_ocb_pipe() {
  ocb_job full "${1:-7}";
}
cpu_sys() {
  ocb_job cpu "${1:-7}";
}
