#!/usr/bin/env bash
# ============================================================================ #
# **************************  Migrator / OS Reinstallation multipurpose Tool.  #
# *Written By Chike Egbuna * DD + Rsync Migrations/Backup modes are available. #
# ************************** Incremental, full + dry backup options available  #
# Server System status available for basic server performance insight + stats. #
# Please note this tool will install numerous required dependencies automatic. #
# Network repair script *************************** OS install feature use tool#
# available fo DD where * ONE-CLICK CRONS  MODULE * reinstall by ~bin456789 to #
# grub + initramfs need *************************** reinstall OS' over network #
# reinitalization after a migration.| *https://github.com/bin456789/reinstall* #
# ========================== #================================================ #
# === Build: Jan 2026 === # === Updated: Dec 2026 == # === Version#: 1.3.1 === #
# ====== One-Click ====== #
# ==== Cron logic ====
if command -v apt &> /dev/null; then
  cron_cmd=cron
  cron_rep=cron
else
  cron_cmd=crond
  cron_rep=cronie
fi
install_dep "$cron_rep" "command -v $cron_cmd" "$cron_rep" "$pkg_mgr" true
trap 'cron_menu' SIGUSR1
draw_table_row() {
  local index="$1"
  local schedule="$2"
  local command="$3"
  n_run="$4"
  local display_cmd="${command:0:67}"
  [[ ${#command} -gt 66 ]] && display_cmd+="..."
  printf "${blue}│ ${reset}%-3s ${blue}│ ${reset}%-18s ${blue}│ ${reset}%-70s ${blue}│${reset}%-20s ${blue}│${reset}\n" "$index" "$schedule" "$display_cmd" "$n_run"
}
cron_clock() {
  python3 - "$@" <<'PYTHON'
from datetime import datetime, timedelta, timezone
from zoneinfo import ZoneInfo
import re
import sys

def field(text, low, high):
    values = set()
    for item in text.split(","):
        match = re.fullmatch(r"(\*|[0-9]+(?:-[0-9]+)?)(?:/([0-9]+))?", item)
        if not match:
            raise ValueError()
        span, step = match.groups()
        if span == "*":
            first, last = low, high
        else:
            first, _, end = span.partition("-")
            first = int(first)
            last = int(end) if end else (high if step else first)
        step = int(step or 1)
        if not low <= first <= last <= high or not 1 <= step <= high-low+1:
            raise ValueError()
        values.update(range(first, last+1, step))
    return values

try:
    mode, expression, *args = sys.argv[1:]
    if mode == "field":
        field(expression, *map(int, args))
        sys.exit(0)
    parts = expression.split()
    if len(parts) != 5:
        raise ValueError()
    minutes, hours, dom, months, dow = [field(v, *bounds) for v, bounds in
        zip(parts, [(0,59),(0,23),(1,31),(1,12),(0,7)])]
    zone = ZoneInfo(args[0]) if args and args[0] else None
    now = datetime.now(timezone.utc)
    local = now.astimezone(zone)
    def matches(day):
        weekday = day.isoweekday() % 7
        w = weekday in dow or (weekday == 0 and 7 in dow)
        d = day.day in dom
        either = not parts[2].startswith("*") and not parts[4].startswith("*")
        return day.month in months and ((d or w) if either else (d and w))
    if mode == "match":
        sys.exit(0 if matches(local) and local.hour in hours and local.minute in minutes else 1)
    for offset in range(366*8):
        day = local.date() + timedelta(days=offset)
        if not matches(day):
            continue
        candidates = []
        for hour in hours:
            for minute in minutes:
                wall = datetime(day.year,day.month,day.day,hour,minute)
                for fold in (0,1):
                    instant = wall.replace(tzinfo=zone,fold=fold).timestamp()
                    if instant > now.timestamp() and datetime.fromtimestamp(instant,zone).replace(tzinfo=None) == wall:
                        candidates.append(instant)
        if candidates:
            print(datetime.fromtimestamp(min(candidates),timezone.utc).astimezone(zone).strftime("%b %d, %H:%M %Z"))
            break
    else:
        raise ValueError()
except (KeyError, ValueError, OverflowError):
    sys.exit(2)
PYTHON
}
get_next_run() { cron_clock next "$1" "${2:-}"; }
cron_read_user() {
  local output
  if output=$(LC_ALL=C crontab -l 2>&1); then printf '%s' "$output"; return 0; fi
  [[ "$output" == "no crontab for $(id -un)" ]] || { error "Cannot read crontab: $output" >&2; return 1; }
  return 0
}
list_cron_jobs() {
  local filter="${1:-}" mode="${2:-all}" tab line cmd schedule next i=0 row=0 file
  if [[ "$mode" == user && $# -ge 3 ]]; then tab="$3"; else tab=$(cron_read_user) || return 1; fi
  cron_map=()
  local -a fields files=(user)
  if [[ "$mode" == all ]]; then files+=(/etc/cron.d/*); fi
  printf "${blue}%s\n${reset}" \
    "┌─────┬────────────────────┬────────────────────────────────────────────────────────────────────────┬─────────────────────┐" \
    "│ ID  │ SCHEDULE           │ COMMAND / PATH                                                         │ NEXT ESTIMATED RUN  │" \
    "├─────┼────────────────────┼────────────────────────────────────────────────────────────────────────┼─────────────────────┤"
  for file in "${files[@]}"; do
    if [[ "$file" != user ]]; then [[ -f "$file" ]] || continue; tab=$(cat "$file") || return 1; fi
    while IFS= read -r line; do
      row=$((row+1))
      [[ "$line" =~ ^[[:space:]]*([0-9*@]) && "$line" == *"$filter"* ]] || continue
      read -r -a fields <<< "$line"
      if [[ "${fields[0]}" == @* ]]; then schedule=${fields[0]}; else schedule="${fields[*]:0:5}"; fi
      cmd=${line#*"$schedule"}
      local zone=""
      local pattern="/cron-clock[[:space:]]match[[:space:]]'([^']+)'[[:space:]]'([^']+)'"
      if [[ "$line" =~ $pattern ]]; then
        schedule=${BASH_REMATCH[1]}; zone=${BASH_REMATCH[2]}
        cmd=${line#*"&& TZ='$zone' "}
        if [[ "$cmd" == *' # '* ]]; then
          cmd="[${cmd##*' # '}] ${cmd%' # '*}"
        fi
      fi
      if [[ "$schedule" == @reboot ]]; then next="On Next Boot"; else next=$(get_next_run "$schedule" "$zone") || next="Unsupported"; fi
      i=$((i+1))
      cron_map[$i]=$row
      draw_table_row "$i" "$schedule" "[$file] $cmd" "$next"
    done <<< "$tab"
  done
  echo -e "${blue}└─────┴────────────────────┴────────────────────────────────────────────────────────────────────────┴─────────────────────┘${reset}"
}
validate_cron_field() {
  local low=0
  case "$3" in DOM|Month) low=1 ;; esac
  cron_clock field "$1" "$low" "$2" || { error "Invalid $3 field: $1"; return 1; }
}
decrypt_cron() {
  local next
  next=$(get_next_run "$1" "$2") || next="Unavailable"
  success "Cron job installed. Next scheduled run: $next"
}
select_timezone() {
  local check=${1:-0}
  local search_dir="/usr/share/zoneinfo"
  if [[ "$check" -eq 1 ]]; then
    read -rp "${cyan}[USER]${reset} Enter an alias for this job (e.g., backup-db): " id || return 1
  fi
  while true; do
    read -rp "${cyan}[USER]${reset} Enter Timezone (e.g., 'UTC', 'Lagos', 'London', 'Warsaw' or 'list'): " tz_input || return 1
    if [[ "$tz_input" == "list" ]]; then
      find "$search_dir" -type f | sed "s|$search_dir/||g" | grep -vE 'Etc/|posix/|right/' | column
      continue
    fi
    local -a matches=()
    mapfile -t matches < <(find "$search_dir" -type f -printf '%P\n' | grep -ivE '^(posix|right)/' | grep -iF -- "$tz_input")
    if [[ ${#matches[@]} -eq 1 ]]; then
      user_tz="${matches[0]}"
      break
    elif [[ ${#matches[@]} -gt 1 ]]; then
      echo -e "${yellow}Multiple matches found. Please be more specific:${reset}"
      printf "%s\n" "${matches[@]}" | head -n 10
    else
      warn "No timezone found for '$tz_input'. Try 'UTC' or 'list'."
    fi
  done
  success "Timezone set to: $user_tz"
}
detect_cron_clashes() {
  local schedule="${1:-$final_cron_schedule}" m h dom mon dow weekday clash_choice
  while true; do
    read -r m h dom mon dow <<< "$schedule"
    final_cron_schedule="$schedule"
    [[ "$dom" != \** && "$dow" != \** ]] || return 0
    weekday=$(convert_cron_to_dow "$dow")
    info "Cron runs on day $dom of the month OR on $weekday." \
      "Next run: $(get_next_run "$schedule" "${user_tz:-}")"
    printf '%s\n' \
      "[1]. Keep both conditions (OR)" \
      "[2]. Run ONLY on day $dom" \
      "[3]. Run ONLY on $weekday" \
      "[4]. Re-enter schedule"
    read -rp "${cyan}[USER]${reset} Select (1-4): " clash_choice || return 1
    case "$clash_choice" in
      1) return 0 ;;
      2) final_cron_schedule="$m $h $dom $mon *" ;;
      3) final_cron_schedule="$m $h * $mon $dow" ;;
      4) input_cron_schedule || return 1; schedule="$final_cron_schedule"; continue ;;
      *) warn "Invalid selection"; continue ;;
    esac
    success "Schedule adjusted to: $final_cron_schedule"
    return 0
  done
}
convert_cron_to_dow() {
  local days=(Sunday Monday Tuesday Wednesday Thursday Friday Saturday Sunday)
  if [[ "$1" =~ ^[0-7]$ ]]; then
    printf '%s\n' "${days[$1]}"
  else
    printf '%s\n' "$1"
  fi
}
convert_human_to_cron() {
  local input=${1,,} field=${2:-} word number i
  local -a days=(sunday monday tuesday wednesday thursday friday saturday) months=(january february march april may june july august september october november december)
  while [[ "$input" =~ [[:alpha:]]+ ]]; do
    word=${BASH_REMATCH[0]}
    (( ${#word} >= 3 )) || return 1
    number=""
    if [[ -z "$field" || "$field" == Day ]]; then
      for i in "${!days[@]}"; do
        if [[ "${days[i]}" == "$word"* ]]; then number=$i; break; fi
      done
      if [[ "$number" == 0 && "${input%%"$word"*}" == *- ]]; then number=7; fi
    fi
    if [[ -z "$field" || "$field" == Month ]]; then
      for i in "${!months[@]}"; do
        if [[ "${months[i]}" == "$word"* ]]; then number=$((i+1)); break; fi
      done
    fi
    [[ -n "$number" ]] || return 1
    input=${input/"$word"/$number}
  done
  printf '%s\n' "$input"
}
input_cron_schedule() {
  local field name max default range user_input
  local -a fields cron_parts
  info "${yellow}Cron Syntax Guide:${reset}" \
    "  ${cyan}*${reset}      : Every unit (every minute/hour)" \
    "  ${cyan}*/10${reset}   : Every 10th unit (e.g., every 10 mins)" \
    "  ${cyan}1-5${reset}    : Range (e.g., Monday through Friday)" \
    "  ${cyan}0,30${reset}   : Specific units (e.g., on the hour and half-hour)"
  printf '%s\n' "$(tput setaf 167)[TIPS]:${reset}Pro Tip: You can use partial or full names as well as numbers for Day, Month and Day Of Month (DOM) can be used."
  fields=(
    "minute|59|0|0-59"
    "Hour|23|*|0-23"
    "DOM|31|*|1-31"
    "Month|12|*|1-12"
    "Day|7|*|0-7"
  )
  cron_parts=()
  for field in "${fields[@]}"; do
    IFS='|' read -r name max default range <<< "$field"
    if [[ "$default" == "0" ]]; then
      default="*"
    fi
    while true; do
      read -rp "$(tput setaf 205)[CRON]${reset} $name ($range|$default): " user_input || return 1
      user_input=${user_input:-$default}
      user_input=$(convert_human_to_cron "$user_input" "$name") || { error "Invalid name in $name field."; continue; }
      if validate_cron_field "$user_input" "$max" "$name"; then
        cron_parts+=("$user_input")
        break
      fi
    done
  done
  final_cron_schedule="${cron_parts[*]}"
}
add_cron_job() (
  exec 8>"/etc/one-click/cron.lock" || return 1
  flock -x 8 || return 1
  local schedule tz cmd comment logfile current_cron existing_cron cron_cmd
  schedule="$1"
  tz="$2"
  cmd="$3"
  comment="$4"
  logfile="$5"
  local clock=/etc/one-click/cron-clock temp line answer replaced=0
  [[ -f "/usr/share/zoneinfo/$tz" && "$tz" =~ ^[A-Za-z0-9_+/-]+$ && "$tz" != *..* ]] || return 1
  get_next_run "$schedule" "$tz" >/dev/null || { error "Invalid schedule."; return 1; }
  current_cron=$(cron_read_user) || return 1
  local -a entries=()
  while IFS= read -r line; do
    if [[ "$line" == *" # $comment" ]]; then replaced=1; else entries+=("$line"); fi
  done <<< "$current_cron"
  if (( replaced )); then
    read -rp "Replace the existing job for $comment? [y/N] " answer || return 1
    [[ "${answer,,}" =~ ^(y|yes)$ ]] || return 0
  fi
  temp=$(mktemp "${clock}.XXXXXXXX") || return 1
  { printf '%s\n' '#!/bin/bash'; declare -f cron_clock; printf '%s\n' 'cron_clock "$@"'; } > "$temp" &&
    chmod 755 "$temp" && mv -Tf "$temp" "$clock" || { rm -f "$temp"; return 1; }
  cron_cmd="* * * * * $clock match '$schedule' '$tz' && TZ='$tz' $cmd"
  [[ -z "$logfile" ]] || cron_cmd+=" >> \"$logfile\" 2>&1"
  [[ -n "$current_cron" ]] || entries=()
  entries+=("$cron_cmd # $comment")
  local latest
  latest=$(cron_read_user) || return 1
  [[ "$latest" == "$current_cron" ]] || { error "Crontab changed during selection."; return 1; }
  printf '%s\n' "${entries[@]}" | crontab - || return 1
  decrypt_cron "$schedule" "$tz"
  sleep 2
)
install_cron() {
  local set_flag="$1" base_comment="$2" set_menu="$3" profile="${4:-}" backup_dest="${5:-l}"
  local cmd="/usr/local/bin/one-click $set_flag" comment="${profile}:${base_comment}"
  local user_tz final_cron_schedule
  if [[ "$set_menu" == y ]]; then
    [[ "$profile" =~ ^[A-Za-z0-9_-][A-Za-z0-9._-]*$ && "$backup_dest" =~ ^[lrc]+$ ]] || {
      error "Invalid profile name or backup destination."
      return 1
    }
    cmd+=" --profile=${profile} --backup-dest=${backup_dest}"
  fi
  cmd+=" --non-interactive"
  select_timezone 0 || return 1
  input_cron_schedule || return 1
  detect_cron_clashes "$final_cron_schedule" || return 1
  add_cron_job "$final_cron_schedule" "$user_tz" "$cmd" "$comment" /var/log/oneclick-cron.log
}
install_wp_cron() {
  local set_flag="$1" base_comment="$2" domain="$3" profile="${4:-}"
  local user_tz final_cron_schedule
  [[ "$domain" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*$ && "$set_flag" =~ ^-(wp|static)back$ ]] || {
    error "Invalid site or backup type."
    return 1
  }
  local cmd="bash /var/cache/one-click/wordpress.sh $set_flag $domain"
  local comment="${profile}:${base_comment}:${domain}"
  select_timezone 0 || return 1
  input_cron_schedule || return 1
  detect_cron_clashes "$final_cron_schedule" || return 1
  add_cron_job "$final_cron_schedule" "$user_tz" "$cmd" "$comment" /var/log/oneclick-cron.log
}
install_my_cron() {
  base_comment="$1"
  logfile="/var/log/oneclick-cron.log"
  select_timezone 1 || return 1
  int=0
  while true; do
    read -rp "${cyan}[USER]${reset} Enter full command or script path: " user_cmd || return 1
    [[ -n "$user_cmd" ]] && break
    warn "Command cannot be empty"
  done
  if [[ -f "$user_cmd" && ! -x "$user_cmd" ]]; then
    warn "Warning: This file exists but is not executable. Remember to chmod +x it."
    read -rp "${cyan}[USER]:${reset}Would you like to make it executable now (y|n): " ex_cmd
    ex_cmd="${ex_cmd,,}"
    [[ "$ex_cmd" == "y" || "$ex_cmd" == "yes" ]] && chmod +x "$user_cmd"
  fi
  input_cron_schedule || return 1
  local comment="${id}:${base_comment}"
  detect_cron_clashes "$final_cron_schedule" || return 1
  add_cron_job "$final_cron_schedule" "$user_tz" "$user_cmd" "$comment" "$logfile"
}
delete_cron_job() (
  exec 8>"/etc/one-click/cron.lock" || return 1
  flock -x 8 || return 1
  local filter="${1:-}"
  local cron new_cron choice
  cron=$(cron_read_user) || return 1
  list_cron_jobs "$filter" user "$cron" || return 1
  [[ -n ${cron_map[1]:-} ]] || { info "No matching user cron jobs."; return 0; }
  read -rp "Enter user job numbers to delete (Enter cancels): " choice || return 1
  [[ -n "$choice" ]] || return 0
  local idx line row=0
  local -A removed=()
  for idx in $choice; do
    [[ "$idx" =~ ^[1-9][0-9]*$ && -n "${cron_map[$idx]:-}" ]] || { error "Invalid selection: $idx"; return 1; }
    removed[${cron_map[$idx]}]=1
  done
  local latest
  latest=$(cron_read_user) || return 1
  [[ "$latest" == "$cron" ]] || { error "Crontab changed during selection."; return 1; }
  { while IFS= read -r line; do
      row=$((row+1))
      if [[ ! ${removed[$row]:-} ]]; then printf '%s\n' "$line"; fi
    done <<< "$cron"
  } | crontab - || return 1
  success "Selected user jobs removed."

)
cron_menu() {
  header_notice "$cron_title"
  while true; do
    clear
    echo "${red}[${yellow}CRON MANAGEMENT${red}]${reset}"
    printf "${yellow}[${green}ONE-CLICK${yellow}]${reset} %s\n" \
      "[1]. Add a cron job (custom command)" \
      "[2]. View cron jobs" \
      "[3]. Delete cron job(s)" \
      "[0]. Exit"
    read -rp "${cyan}[USER]${reset} Select an option: " choice
    case "$choice" in
      1)
        install_my_cron "One-Click Cron Configurator"
        read -rp "Press Enter to return to menu..."
        ;;
      2)
        list_cron_jobs
        read -rp "Press Enter to return to menu..."
        ;;
      3)
        delete_cron_job
        read -rp "Press Enter to return to menu..."
        ;;
      0)  exit 0    ;;
      "") continue  ;;
      *)
        warn "Invalid option"
        sleep 1
        ;;
    esac
  done
}
# ==== End Cron Logic ==== #
