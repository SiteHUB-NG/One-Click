#!/usr/bin/env bash
# ============================================================================ #
# **************************  Migrator / OS Reinstallation multipurpose Tool.  #
# *Written By Chike Egbuna * DD + Rsync Migrations/Backup modes are available. #
# ************************** Incremental, full + dry backup options available  #
# Server System status available for basic server performance insight + stats. #
# Please note this tool will install numerous required dependencies automatic. #
# Network repair script *************************** OS install feature use tool#
# available fo DD where * ONE-CLICK SYSINFO MODULE* reinstall by ~bin456789 to #
# grub + initramfs need *************************** reinstall OS' over network #
# reinitalization after a migration.| *https://github.com/bin456789/reinstall* #
# ============================================================================ #
# === Build: Jan 2026 === # === Updated: Dec 2026 == # == Version#: 1.3.1 ==== #
# ====== One-Click ====== #
# ==== System information widget ====
build_vars
install_dep "traceroute" "command -v traceroute" "traceroute" "$pkg_mgr"
hide_mode=true
cpu_model=$(sed -E 's/^([^@]*).*/\1/' <<< $cpu_model)
ip_asn=$(sed -E 's/^([^ \t]*).*/\1/' <<< "$ip_asn")
ip_upstream=$(sed -E 's/^[^ ]* (.*)/\1/' <<< "$ip_upstream")
if [[ $sys_ip =~ ^10\..* ]] ||
   [[ $sys_ip =~ ^192\.168\..* ]] ||
   [[ $sys_ip =~ ^172\.(1[6-9]|2[0-9]|3[0-1])\..* ]] ||
   [[ $sys_ip =~ ^169\.254\..* ]] ||
   [[ $sys_ip =~ ^127\..* ]]; then
    is_nat=true
    upstream_gw=$(sed -En '/^[ \t]+2[ \t]+/s/[^.]*[ \t]([0-9.]+).*/\1/p' <(traceroute -n 8.8.8.8))
else
    is_nat=false
fi
sysinfo_wg_endpoints() {
  wg show "$1" endpoints 2>/dev/null | awk 'NF == 2 && $2 != "(none)" {print $2}' || true
}
if [[ -f /etc/wireguard/wg0.conf ]]; then
  if ip link show wg0 &>/dev/null; then
    x_site_ip="$(sed -En '{/inet /s,^[^/]* ([0-9.]+)/.*,\1,p}' <(ip a s wg0))"
    x_site_gw="$(sysinfo_wg_endpoints wg0)"
  else
    x_site_ip="OFFLINE (Interface Down)"
    x_site_gw="N/A"
  fi
fi
if [[ -f /etc/wireguard/one-click.conf ]]; then
  if ip link show one-click &>/dev/null; then
    fleet_ip="$(sed -En '{/inet/s,^[^/]* ([0-9.]+)/.*,\1,p}' <(ip a s one-click))"
    fleet_gw="$(sysinfo_wg_endpoints one-click)"
  else
    fleet_ip="OFFLINE (Interface Down)"
    fleet_gw="N/A"
  fi
fi
who_ipv6="$whois_ipv6"
sys_ipd="$sys_ip"
ipv6_gwd="$ipv6_gw"
sys_gwd="$sys_gw"
x_site_gwd="${x_site_gw:-}"
x_site_ipd="${x_site_ip:-}"
fleet_ipd="${fleet_ip:-}"
fleet_gwd="${fleet_gw:-}"
gw_count=0
if [[ -n "$fleet_gw" && "$fleet_gw" != "N/A" ]]; then
  gw_count=$(awk 'NF {n++} END {print n+0}' <<< "$fleet_gw")
fi
upstream_gwd="${upstream_gw:-}"
st=$(date +%s)
virt=$(systemd-detect-virt || true)
if ! vnstat -i "$nic" &> /dev/null; then
  install_dep "vnstat" "command -v vnstat" "vnstat" "$pkg_mgr" true
fi
sys_info() {
  strip_ansi() {
    sed -E 's/\x1B\[[0-9;]*[mK]//g'
  }
  if timeout 3 bash -c '</dev/tcp/smtp.gmail.com/25' 2>/dev/null; then
    check_25="Connected"
  elif [[ $? == 124 ]]; then
    check_25="Timed out"
  else
    check_25="Connection failed"
  fi
  check_ip_status() {
    local address="$1" report
    if ! python3 -c 'import ipaddress,sys
try:
    ip = ipaddress.IPv4Address(sys.argv[1])
except ValueError:
    sys.exit(1)
sys.exit(0 if ip.is_global and not ip.is_multicast else 1)' "$address" 2>/dev/null; then
      echo "Unknown"
      return
    fi
    report=$(curl -fsS --connect-timeout 2 --max-time 4 "https://ip-api.com/json/$address?fields=status,proxy,hosting" 2>/dev/null) || { echo "Unknown"; return; }
    jq -er 'if .status != "success" or (.proxy|type) != "boolean" or (.hosting|type) != "boolean" then error("missing status")
      elif .proxy then "Proxy/VPN reported"
      elif .hosting then "Hosting reported"
      else "No proxy or hosting reported" end' <<< "$report" 2>/dev/null || echo "Unknown"
  }
  ip_status=$(check_ip_status "$sys_ip")
  center_block() {
    strip_ansi | awk -v w="$term_width" '
    {
      len = length($0)
      pad = int((w - len) / 2)
      if (pad < 0) pad = 0
      printf "%*s%s\n", pad, "", $0
    }'
  }
  whois_ipv6="$(echo "$whois_ipv6" | tail -1)"
  whois_ip="$(echo "$whois_ip" | tail -1)"
  mask_address() {
    sed -E ':a;s/^([^.]*\.([.*]+)?)[0-9]/\1*/;s/^([^:]*:([:*]+)?)[0-9a-f]/\1*/I;ta' <<< "$1"
  }
  hidden() {
    if [[ "$hide_mode" == true ]]; then
      sys_ip=$(mask_address "$sys_ip")
      whois_ipv6=$(mask_address "$whois_ipv6")
      ipv6_gw=$(mask_address "$ipv6_gw")
      sys_gw=$(mask_address "$sys_gw")
      x_site_ip=$(mask_address "${x_site_ip:-}")
      x_site_gw=$(mask_address "${x_site_gw:-}")
      fleet_ip=$(mask_address "${fleet_ip:-}")
      fleet_gw=$(mask_address "${fleet_gw:-}")
      upstream_gw=$(mask_address "${upstream_gw:-}")
    else
      sys_ip="$sys_ipd"
      whois_ipv6="$who_ipv6"
      ipv6_gw="$ipv6_gwd"
      sys_gw="$sys_gwd"
      x_site_ip="${x_site_ipd:-}"
      x_site_gw="${x_site_gwd:-}"
      fleet_ip="${fleet_ipd:-}"
      fleet_gw="${fleet_gwd:-}"
      upstream_gw="${upstream_gwd:-}"
    fi
  }
  hidden
  print_row() {
    printf "${blue}│$(tput setaf 195) %-20s ${blue}│${reset} %-36s ${blue}│\n" "${1:-}" "$2"
  }
  # ==== Info Header ====
  print_section() {
    printf "${blue}├──────────────────────┴──────────────────────────────────────┤\n"
    printf "│ %-63s \n" "${1:-}"
    printf "├──────────────────────┬──────────────────────────────────────┤${reset}\n"
  }
  legend() {
    local current_time=$(date +%s)
    local elapsed=$(( current_time - st ))
    key_col=$(tput setaf 217)
    desc_col=$(tput setaf 195)
    local timer=$(printf '%02d:%02d:%02d' $((elapsed/3600)) $((elapsed%3600/60)) $((elapsed%60)))
    if [[ -f /etc/one-click/ocb/ocb_results.txt ]]; then
      single=$(awk -F"|" '{print $2}' /etc/one-click/ocb/ocb_results.txt | tail -1)
      multi=$(awk -F"|" '{print $3}' /etc/one-click/ocb/ocb_results.txt | tail -1)
    fi
    printf '%s\n' \
      "                         ${blue}┌──────────────────────────┐" \
      "                 │${blue} ======= ${orange}GEEKBENCH${blue} ====== ${blue}│" \
      "${blue}┌───┬────────┐           ${blue}├───────────────────┬──────┤" \
      "│ ${key_col}p ${blue}│${desc_col} Pause${blue}  │           │${key_col}Single Core Score: ${blue}│${desc_col}${single:-N/A}${blue}   │" \
      "│ ${key_col}r ${blue}│${desc_col} Resume${blue} │           │${key_col}Multi Core Score: ${blue} │${desc_col}${multi:-N/A}${blue}  │" \
      "│ ${key_col}h ${blue}│${desc_col} Hide${blue}   │           └───────────────────┴──────┘" \
      "│ ${key_col}u ${blue}│${desc_col} Unhide${blue} │"
    if ! which haveged &> /dev/null; then
      printf '%s\n' "│ ${key_col}e ${blue}│${desc_col} Entropy${blue}│"
    fi
    printf '%s\n' \
      "│ ${key_col}q ${blue}│${desc_col} Quit${blue}   │" \
      "├───┴────────┼──────────┐" \
      "│${key_col}System Time ${blue}│${desc_col} $(date +'%T')${blue} │" \
      "│${key_col}Time Elapsed${blue}│${desc_col} ${timer}${blue} │" \
      "├────────────┴──────────┼───────────────────────────────────────────────────────────────────┐${reset}" \
      "│${key_col}Bandwidth Used Today${blue}   │${desc_col}$(awk  '/today/{print "RX: " $2$3 " | TX: " $5$6 " | Total: " $8$9 " | Rate: " $11$12}' <(vnstat -i "$nic" 2> /dev/null)) ${blue}    " \
      "│${key_col}Bandwidth Used Monthly${blue} │${desc_col}$(awk  -v date="$(date +'%Y-%m')" '$1==date{print "RX: " $2$3 " | TX: " $5$6 " | Total: " $8$9 " | Rate: " $11$12}' <(vnstat -i "$nic" -m 2> /dev/null)) ${blue}    " \
      "└───────────────────────┴───────────────────────────────────────────────────────────────────┘${reset}"
      if [[ "$hide_mode" == true ]]; then
        printf "\nHidden: ON %s" "$spinner2"
        printf '\n%s' "Press $(tput setaf 217)u$(tput sgr 0) to unhide: "
      else
        printf "\nHidden: OFF %s" "$spinner2"
        printf '\n%s\n' "Press $(tput setaf 217)h$(tput sgr 0) to hide: "
      fi
  }
  # ==== Info Table ====
  print_table() {
    clear
    # ==== Build System Info ====
    print_section "==================== ${yellow}NETWORK INFO${blue} ==========================│" \
      | sed '1{s/├/┌/;s/┤/┐/;s/┴/─/}'
    print_row "IP Address" "$sys_ip"
    print_row "IP Gateway" "$sys_gw"
    print_row "IP Status" "$ip_status"
    if grep -Eqi 'inet6.*global' <(ip a s "$nic") &> /dev/null; then
      print_row "IPv6 Address" "$whois_ipv6"
      print_row "IPv6 Gateway" "$ipv6_gw"
    fi
    if [[ -f /etc/wireguard/wg0.conf ]]; then
      print_row "Cross-Site IP" "$x_site_ip"
      print_row "Cross-Site Endpoint" "$x_site_gw"
    fi
    if [[ -f /etc/wireguard/one-click.conf ]]; then
      print_row "One-Click Mesh IP" "$fleet_ip"
      if [[ "$gw_count" -gt 1 ]]; then
        for gw in ${fleet_gw[*]}; do
          print_row "One-Click GW Port" "$gw"
        done
      else
        print_row "One-Click Mesh GW" "$fleet_gw"
      fi
    fi
    if [[ "${is_nat:-}" == "true" ]]; then
      print_row "NAT Upstream IP" "$upstream_gw"
    fi
    expand_country "${ip_country:-}"
    print_row "IP Country" "${country:-Unknown}"
    print_row "Provider" "$ip_upstream"
    print_row "ASN Number" "$ip_asn"
    for n in "${ns[@]}"; do
      if [[ "$hide_mode" == true ]]; then n=$(mask_address "$n"); fi
      print_row "Nameserver$((++i))" "$n"
    done
    print_row "Hostname" "$HOSTNAME"
    print_row "SMTP out (Gmail:25)" "${check_25}"
    print_section "======================= ${yellow}OS INFO${blue} ============================│"
    print_row "OS" "$PRETTY_NAME"
    print_row "Kernel" "$kern"
    print_row "Shell" "$SHELL"
    print_row "Uptime" "$(sed -E 's/up //;:a;s/([0-9]+) ([[:alpha:]]+),*/\1\2/;ta' <(uptime -p))"
    print_row "Up Since" "$(uptime -s)"
    print_row "Load" "$(cut -d' ' -f1-3 /proc/loadavg)"
    print_row "Virtualization" "${virt^^}"
    print_row "CPU" "$cpu_model"
    print_row "Cores" "$cpu"
    if command -v mpstat &> /dev/null; then
      steal=$(mpstat -P ALL | awk '{for (i=1;i<NF;i++) if ($i=="%steal") steal=i;}NR==4{print $steal}')
      print_row "Steal" "$steal"
    fi
    print_section "======================= ${yellow}MEMORY${blue} =============================│"
    print_row "RAM Usage" "$(awk '/^MemTotal:/ { t=$2 } /^MemAvailable:/ { a=$2 } END { printf "%.2f / %.2f GB", (t-a)/1024/1024, t/1024/1024 }' /proc/meminfo)"
    print_row "Swap Usage" "$(awk '$1=="Swap:" {print $3" / "$2"B"}' <(free -h))"
    print_row "Dirty Wait" "$(awk '/^Dirty:/{print $2 $3}' <(cat /proc/meminfo))"
    print_section "===================== ${yellow}DISK HEALTH${blue} ==========================│"
    print_row "Disk Used" "$(awk '$NF == "/" {print $3" / "$2}' <(df -h))"
    print_row "Disk IO" "$(awk '{for (i=1;i<=NF;i++) if ($i=="%iowait") iowait=(i-1);}NR==4{ print $iowait}' <(iostat -x 1 1))"
    printf "${blue}└──────────────────────┴──────────────────────────────────────┘${reset}\n"
  }
  spinner_frames=('-' '\' '|' '/')
  pw='\'
  spinner_framess=('/' '|' '\' '-')
  i=0
  spinner2=${spinner_framess[0]}
  refresh=true
  while true; do
    entropy=$(cat /proc/sys/kernel/random/entropy_avail)
    ent_val="$entropy"
    if [[ "$refresh" = true ]]; then
      clear
      paste <(print_table) <(legend)
      [[ "$hide_mode" == true ]] && status_text="ON (HIDDEN)"
      i=$(( (i + 1) % 4 ))
      spinner="${spinner_frames[i]}"
      spinner2="${spinner_framess[i]}"
      printf "\rRefresh: ON %s" "$spinner"
    fi
    [[ -t 0 ]] || break
    if read -s -t 0.5 -n 1 key; then
      case "$key" in
        e)
          install_dep "havged" "grep haveged <(systemctl list-unit-files)" "haveged" "$pkg_mgr"
          systemctl enable haveged --now
          ;;
        h)
          hide_mode=true
          hidden
          if [[ "$refresh" == false ]]; then
            print_table
          fi
          ;;
        p)
          refresh=false
          printf "\r%-80s\r" ""
          echo "Refresh PAUSED. Press $(tput setaf 217)r$(tput sgr 0) to resume."
          ;;
        r)
          refresh=true
          if [[ "$hide_mode" == true ]]; then
            printf '\n%s' "Press $(tput setaf 217)u$(tput sgr 0) to unhide: "
          else
            printf '\n%s' "Press $(tput setaf 217)h$(tput sgr 0) to hide: "
          fi
          ;;
        q)
          clear
          break
          ;;
        u)
          hide_mode=false
          hidden
          if [[ "$refresh" == false ]]; then
            print_table
          fi
          ;;
      esac
    elif (( $? == 1 )); then
      break
    fi
    if [[ "$refresh" = true ]]; then
      sleep 1
    else
      sleep 0.2
    fi
  done
}
# ==== End Of System Info ==== #
