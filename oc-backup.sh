#!/usr/bin/env bash
# ============================================================================ #
# **************************  Migrator / OS Reinstallation multipurpose Tool.  #
# *Written By Chike Egbuna * DD + Rsync Migrations/Backup modes are available. #
# ************************** Incremental, full + dry backup options available  #
# Server System status available for basic server performance insight + stats. #
# Please note this tool will install numerous required dependencies automatic. #
# Network repair script *************************** OS install feature use tool#
# available fo DD where * ONE-CLICK BACKUP MODULE * reinstall by ~bin456789 to #
# grub + initramfs need *************************** reinstall OS' over network #
# reinitalization after a migration.| *https://github.com/bin456789/reinstall* #
# ========================== #================================================ #
# === Build: Jan 2026 === # === Updated: Dec 2026 == # === Version#: 1.0.0 === #
# ====== One-Click ====== #
# ==== One-Click Backup ==== #
profiles_dir="/etc/one-click/backup-tool/profiles"
backup_dest="${backup_dest:-}"
profile_name="${profile_name:-default}"
config="${config:-$profiles_dir/${profile_name}.conf}"
rclone_config_dir="/etc/one-click/backup-tool/rclone"
rclone_config_file="$rclone_config_dir/rclone.conf"
mkdir -p "$profiles_dir"
show_profiles_table() {
  local profile_dir="/etc/one-click/backup-tool/profiles"
  [[ -d "$profile_dir" ]] || die "Profiles directory not found: $profile_dir"
  mapfile -t profiles < <(ls -1 "$profile_dir"/*.conf 2>/dev/null)
  [[ ${#profiles[@]} -gt 0 ]] || {
    warn "No profiles found. Please create one."
    configure_backup
  }
  echo
  echo -e "\e[1;34m┌────┬──────────────────────┬────────┬──────────────────┬────────┬──────────┐\e[0m"
  echo -e "\e[1;34m│ #  │ Profile              │ Size   │ Modified         │ Owner  │ Perms    │\e[0m"
  echo -e "\e[1;34m├────┼──────────────────────┼────────┼──────────────────┼────────┼──────────┤\e[0m"
  local i=1
  for p in "${profiles[@]}"; do
    stat --format="%s|%y|%U|%a" "$p" | {
      IFS="|" read -r size mtime owner perms
      printf "\e[1;34m│ %-2d │ %-20s │ %-6s │ %-16s │ %-6s │ %-8s │\e[0m\n" \
        "$i" \
        "$(basename "$p")" \
        "${size}B" \
        "${mtime:0:16}" \
        "$owner" \
        "$perms"
    }
    ((i++))
  done
  echo -e "\e[1;34m└────┴──────────────────────┴────────┴──────────────────┴────────┴──────────┘\e[0m"
  echo
}
# ==== List available profiles ====
select_snapshot_from_list() {
  local snapshots=("$@")
  [[ ${#snapshots[@]} -gt 0 ]] || error "No snapshots available"; run_menu
  echo
  info "Available backups:"
  local i=1
  for s in "${snapshots[@]}"; do
    printf "  [%d] %s\n" "$i" "$s"
    ((i++))
  done
  echo
  while true; do
    read -rp "${cyan}[USER]${reset} Select backup number (or q to cancel): " choice || return 1
    case "$choice" in
      q|Q) return 1 ;;
    esac
    if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#snapshots[@]} )); then
      selected_snapshot="${snapshots[$((choice-1))]}"
      return 0
    fi
    warn "Invalid selection"
  done
}
list_profiles() {
  [[ -d "$profiles_dir" ]] || error "Profiles directory not found: $profiles_dir"; return
  profiles=()
  for f in "$profiles_dir"/*.conf; do
    [[ -f "$f" ]] || continue
    profiles+=( "$(basename $f)" )
  done
}
select_profile() {
  show_profiles_table &> /dev/null
  list_profiles
  if [[ ${#profiles[@]} -eq 0 ]]; then
    warn "No profiles found" >&2
    backup_info
    configure_backup
  fi
  info "Available backup profiles:"
  local i=1
  for p in "${profiles[@]}"; do
    printf "  %d) %s\n" "$i" "$(basename ${p/.*})"
    ((i++))
  done
  while true; do
    read -rp "${cyan}[USER]${reset} Select profile number: " sel
    if [[ "$sel" =~ ^[0-9]+$ ]] && (( sel >= 1 && sel <= ${#profiles[@]} )); then
      selected_profile="${profiles[$((sel-1))]}"
      break
    else
      warn "Invalid selection"
    fi
  done
}
switch_profile() {
  local old
  old="$profile"
  select_profile || { warn "No profiles available"; return; }
  profile="$selected_profile"
  load_profile "$profile" || { warn "Failed to load profile"; return; }
  if [[ "$(basename ${profile/.*})" == "$(basename ${old/.*})" ]]; then
    warn "User "$old" is still the active user"
  else
    info "Profile switched to $profile."
    success "$(basename ${profile/.*}) is now in use. $old is no longer the active profile"
  fi
  return
}
load_profile() {
  local profile_name config_file
  profile_name="$1"
  config_file="${profile_name}"
  profile_name="$(basename ${profile_name/.*})"
  [[ -n "$profile_name" ]] || profile_name=$(current_profile)
  [[ -r "$config_file" ]] || { 
    warn "Profile is not configured or unreadable. Using $profile_name profile."
    profile_name="$(basename ${profile_name/.*})"
    config_file="$profiles_dir/${profile_name}.conf"
    [[ -f "$config_file" ]] || touch "$config_file"
  }
  source "$config_file"
  printf '%s\n' "$profile_name" > "$profiles_dir/.current_profile"
  config="$config_file"
}
current_profile() {
  # ==== Ensure profiles_dir exists ====
  [[ -n "$profiles_dir" ]] || profiles_dir="/etc/one-click/backup-tool/profiles"
  mkdir -p "$profiles_dir"
  if [[ -r "$profiles_dir/.current_profile" ]]; then
    cat "$profiles_dir/.current_profile"
  else
    default_conf="$profiles_dir/default.conf"
    [[ -f "$default_conf" ]] || touch "$default_conf"
    echo "default" > "$profiles_dir/.current_profile"
    echo "default"
  fi
}
# ==== Does the user want to use ssh-keys? ====
ssh_key() {
  read -rp "${cyan}[USER]${reset} Would you like to configure a SSH key? " key_request
  key_request=${key_request,,}
  if [[ "$key_request" == "yes" || "$key_request" == "y" ]]; then
    req=y
    read -rp "${cyan}[USER]${reset} Please enter your ssh key path: " key
  else
    req=n
    warn "ssh key will not be used."
  fi
}
###############################################################################################
backup_info() {
  header_notice "$backup_title" "$r_backup" "11" "4"
  info "This is the One-Click Incremental RSYNC Snapshot Backup Tool with an optional RCLONE Sync" 
  if [[ ! -s "${config:-}" ]]; then
  config=/etc/one-click/backup-tool/profiles/default.conf
    info " " "Cronjobs will be created by this tool to automate the process" \
      "The initial backup will always be a full backup and thus, will take the  longest time" \
      "You will be placed behind a TMUX session outside of automation  to keep the session alive in case of local network jitters." \
      "After each backup, the snapshot directory is uploaded to a remote destination using RCLONE e.g S3, OneDrive etc." \
      " " "Restores can be chosen from specific dates"
    echo
    warn "${ul}This is the initial backup configuration that will be written to $config${ul_reset}"
  fi
}
launch_header() {
  header_notice "$backup_title" "$r_backup" "11" "4"
}
rclone_check() {
  [[ -n "${r_remote:-}" ]] || { error "Rclone remote is not configured."; return 1; }
  rclone --config "$rclone_config_file" lsd "${r_remote%:}:" >/dev/null
}
rclone_list_snapshots() {
  rclone --config "$rclone_config_file" lsf --max-depth 1 "${r_remote%:}:$s_file" |
    awk '/\/$/{sub(/\/$/,""); print; next} /[.]tar[.]gz$/{print}' | sort
}
rclone_upload_snapshot() {
  local folder="$1" name="${1##*/}" remote="${r_remote%:}:$s_file"
  rclone_check || return 1
  if [[ "${compress_rclone,,}" =~ ^(y|yes)$ ]]; then
    tar -czf "$work/$name.tar.gz" -C "$dst_dir" "$name" || return 1
    rclone --config "$rclone_config_file" copyto "$work/$name.tar.gz" "$remote/$name.tar.gz"
  else
    rclone --config "$rclone_config_file" copy "$folder" "$remote/$name" --create-empty-src-dirs
  fi
}
rclone_config() {
  remote="$r_remote"
  src="/data"
  date=$(date +%F)
  dest="$r_remote/$date"
  log="/var/log/one-click/rclone.log"
  mkdir -p "$rclone_config_dir"
  cat > "$rclone_config_file" <<EOF
[${r_remote%:}]
type = $rclone_type
acl = ${rclone_acl:-}
region = ${rclone_region:-}
EOF
  if [[ "$rclone_type" == "s3" ]]; then
    if [[ -z "$rclone_access_key" || -z "$rclone_secret_key" ]]; then
        warn "S3 detected but keys are missing. Remote may not authenticate."
    fi
    cat >> "$rclone_config_file" <<EOF
provider = ${rclone_provider:-Other}
access_key_id = $rclone_access_key
secret_access_key = $rclone_secret_key
endpoint = ${rclone_endpoint:-}
EOF
  fi
  chmod 600 "$rclone_config_file"
  success "Rclone config generated for [${r_remote%:}]"
}
dump_databases() {
  local dumps="$1/.db_dumps"
  mkdir -p "$dumps" || return 1
  if command -v mysqldump >/dev/null; then
    mysqldump --single-transaction --routines --events --all-databases > "$work/mysql.sql" || return 1
    mv -Tf "$work/mysql.sql" "$dumps/mysql.sql" || return 1
  fi
  if command -v pg_dumpall >/dev/null; then
    sudo -u postgres pg_dumpall > "$work/postgres.sql" || return 1
    mv -Tf "$work/postgres.sql" "$dumps/postgres.sql" || return 1
  fi
}
restore_databases() {
  local dumps="$1/.db_dumps" answer
  [[ -s "$dumps/mysql.sql" || -s "$dumps/postgres.sql" ]] || return 0
  read -rp "Import the restored SQL dumps into the running local databases? [y/N] " answer || return 0
  [[ "${answer,,}" =~ ^(y|yes)$ ]] || return 0
  if [[ -s "$dumps/mysql.sql" ]]; then mysql < "$dumps/mysql.sql" || return 1; fi
  if [[ -s "$dumps/postgres.sql" ]]; then sudo -u postgres psql -X -v ON_ERROR_STOP=1 < "$dumps/postgres.sql" || return 1; fi
}
backup_ssh_args() {
  ssh_args=(ssh -n -p "$ssh_port" -o StrictHostKeyChecking=no)
  if [[ "${req,,}" =~ ^(y|yes)$ ]]; then
    ssh_args+=(-i "$key")
  else
    [[ -n "${pass:-}" ]] || return 1
    local password
    password=$(decrypt_password "$pass") || return 1
    ssh_args=(sshpass -p "$password" "${ssh_args[@]}")
  fi
}
backup_transfer() {
  local command
  printf -v command '%q ' "$@"
  create_service "$command" "$transfer_job" || return 1
  "$@" || return 1
  remove_service
}
add_profile() {
  echo
  info "Additional Profiles Wizard"
  read -rp "${cyan}[USER]${reset} Enter a name for the new profile: " new_profile
  [[ -n "$new_profile" ]] || { warn "Profile name cannot be empty"; return; }
  new_profile="${new_profile// /_}"
  local profile_file="$profiles_dir/${new_profile}.conf"
  if [[ -f "$profile_file" ]]; then
    warn "Profile '$new_profile' already exists."
    return 
  fi
  local old_config="$config"
  local old_profile="$profile_name"
  profile_name="$new_profile"
  config="$profile_file"
  configure_backup
  config="$old_config"
  profile_name="$old_profile"
  success "Profile '$new_profile' created successfully"
}
backup() (
  umask 077
  local name latest_snapshot work stage dry="${dry_run_flag:-}" dest="${backup_dest:-l}" previous link target
  local transfer_job="Remote Backup Restore" transport remote_dir quoted
  local -a ssh_args=() link_args=()
  [[ -s "$config" ]] || return 1
  . "$config" || return 1
  if (( ! ${non_interactive:-0} )); then
    read -rp "Dry run? [y/N] " dry || return 1
    read -rp "Destination: local (l), SSH (r), cloud (c), or a combination: " dest || return 1
  fi
  dest=${dest,,}
  [[ "$dest" =~ ^[lrc]+$ && -d "$source" && -n "$dst_dir" ]] || return 1
  source=$(realpath -e -- "$source") || return 1
  dst_dir=$(realpath -m -- "$dst_dir") || return 1
  name="$(basename "$config" .conf)_$(date +%F_%H-%M-%S_%N)${backup_label:+_$backup_label}"
  [[ "$name" != */* && "$name" != *$'\n'* && "$dst_dir" != "$source" ]] || return 1
  latest_snapshot="$dst_dir/$name"
  local -a exclusions=()
  if [[ "$dst_dir/" == "${source%/}/"* ]]; then exclusions+=("--exclude=/${dst_dir#"${source%/}/"}/"); fi
  if [[ "${dry,,}" =~ ^(y|yes|--dry-run)$ ]]; then
    info "Previewing $source to $latest_snapshot for destinations $dest"
    rsync -an "${exclusions[@]}" -- "$source/" "$latest_snapshot/"
    return $?
  fi
  mkdir -p "$dst_dir/.completed" || return 1
  exec 8<"$dst_dir" || return 1
  flock -x 8 || return 1
  work=$(mktemp -d "$dst_dir/.backup.XXXXXXXX") || return 1
  trap 'rm -rf -- "$work"' EXIT
  stage="$work/data"
  mkdir "$stage" || return 1
  for target in local rsync rclone; do
    link="$dst_dir/$target/latest"
    if [[ -L "$link" && -d "$link" ]]; then
      previous=$(realpath "$link") || return 1
      if [[ -f "$dst_dir/.completed/${previous##*/}" ]]; then link_args=("--link-dest=$previous"); break; fi
    fi
  done
  rsync -a "${exclusions[@]}" "${link_args[@]}" -- "$source/" "$stage/" || return 1
  [[ ! -L "$stage/.db_dumps" ]] || return 1
  dump_databases "$stage" || return 1
  mv -T -- "$stage" "$latest_snapshot" || return 1
  touch "$dst_dir/.completed/$name" || return 1
  for ((i=0;i<${#dest};i++)); do
    case "${dest:i:1}" in
      l) target=local ;;
      r)
        target=rsync
        backup_ssh_args || return 1
        remote_dir="$dst_dir/rsync/$name"
        printf -v quoted '%q' "$remote_dir"
        "${ssh_args[@]}" "$backup_user@$backup_ip" "mkdir -p -- $quoted" || return 1
        local archive
        archive=$(mktemp -d) || return 1
        tar -czf "$archive/$name.tar.gz" -C "$dst_dir" "$name" || return 1
        local -a remote_shell=(ssh -p "$ssh_port" -o StrictHostKeyChecking=no)
        if [[ "${req,,}" =~ ^(y|yes)$ ]]; then remote_shell+=(-i "$key"); fi
        transport=""
        local arg
        for arg in "${remote_shell[@]}"; do transport+=" '${arg//\'/\'\'}'"; done
        local -a transfer=(rsync -as --partial -e "$transport" "$archive/$name.tar.gz" "$backup_user@$backup_ip:$remote_dir/")
        if [[ "${ssh_args[0]}" == sshpass ]]; then transfer=(sshpass -p "${ssh_args[2]}" "${transfer[@]}"); fi
        backup_transfer "${transfer[@]}" || return 1
        rm -rf -- "$archive" || return 1 ;;
      c) target=rclone; rclone_upload_snapshot "$latest_snapshot" || return 1 ;;
    esac
    mkdir -p "$dst_dir/$target" || return 1
    link="$dst_dir/$target/latest"
    if [[ -d "$link" && ! -L "$link" ]]; then mv -T "$link" "$link.legacy.$name" || return 1; fi
    ln -s "$latest_snapshot" "$work/link" && mv -Tf "$work/link" "$link" || return 1
    success "Backup completed: $target/$name"
  done
)
configure_backup() {
  info "Please select the directory from the following tree that you would like to backup from:"
  read -rp "${cyan}[USER]${reset} Press Enter to continue: " 
  source_dir() {
    local tree_ignore='proc|sys|dev|run|tmp|snap|lost+found|lib|mail|spool|cache|lang|locale|zoneinfo|boot|bin|rc[0-9]*|.*'
    while true; do
      clear
      echo -e "${cyan}--- System Directory Structure ---${reset}"
      if [[ -t 1 ]]; then
        tree -d -L 2 -I "$tree_ignore" / | less -RFX
      fi
      echo
      read -rp "${cyan}[USER]${reset} Enter backup source directory (or 'q' to quit): " source
      if [[ "$source" == "q" ]]; then
        return 1
      fi
      break
    done
  }
  source_dir
  echo
  read -rp "${cyan}[USER]${reset} Use rclone backup? (y|n): " use_rclone
  use_rclone=${use_rclone,,}
  if [[ "$use_rclone" == "y" || "$use_rclone" == "yes" ]]; then
    read -rp "${cyan}[USER]${reset} rclone remote name (e.g. remote:): " r_remote
    read -rp "${cyan}[USER]${reset} Enter the remote path (e.g. /database/backup:): " s_file
    read -rp "${cyan}[USER]${reset} Should backups be compressed [y/n]: " compress_rclone
    read -rp "Enter rclone type (e.g., s3, drive, dropbox): " rclone_type
    if [[ "$rclone_type" == "s3" ]]; then
      read -rp "S3 Provider (AWS, Cloudflare, DigitalOcean): " rclone_provider
      read -rp "Access Key: " rclone_access_key
      read -rp "Secret Key: " rclone_secret_key
      read -rp "Endpoint: " rclone_endpoint
    fi
    rclone_config
  fi
  read -rp "${cyan}[USER]${reset} Would you like to configure a remote backup location via ssh (y|n): " ssh_backups
  ssh_backups="${ssh_backups,,}"
  if [[ "$ssh_backups" == "y" || "$ssh_backups" == "yes" ]]; then
    read -rp "${cyan}[USER]${reset} Please enter the IP of the destination server: " backup_ip
    until is_ipv4 "$backup_ip"; do
      error "The IP is ${red}INVALID${reset}! Please try again."
      read -rp "${cyan}[USER]${reset} Destination server IP: " backup_ip
    done
    read -rp "${cyan}[USER]${reset} Please enter the remote server username: " backup_user
    check_ssh() {
      read -s -rp "${cyan}[USER]${reset} Enter the remote server password (leave blank to use key): " pass
      echo
      if [[ "$pass" != "" ]]; then
        read -s -rp "${cyan}[USER]${reset} Please enter the password again: " pass2
      fi
      echo
    }
    check_ssh
    if [[ "${pass2:-}" != "" && "${pass:-}" != "${pass2:-}" ]]; then
      error "The passwords do not match!"
      info "Please try again."
      check_ssh
    fi
    info ""
    if [[ -n "$pass" ]]; then
      e_pass=$(encrypt_password "$pass")
    else
      ssh_key
    fi
    read -rp "${cyan}[USER]${reset} SSH port [22]: " ssh_port
    ssh_port=${ssh_port:-22}
    read -rp "${cyan}[USER]${reset} Directory on destination server to save backups to: " dst_dir
    dst_dir="${dst_dir%/}"
    read -rp "${cyan}[USER]${reset} Enter a descriptive name for this backup (optional): " backup_label
    backup_label="${backup_label// /_}"
  else
    dst_dir=Undefined
  fi
  warn "Confirming SSH Credentials"
  if [[ "$use_rclone" != "y" ]]; then
    if [[ "${req:-}" == "y" || "${req:-}" == "yes" ]]; then
      ssh -i "$key" -p "$ssh_port" -o StrictHostKeyChecking=no "$backup_user@$backup_ip" \
        "exit" \
        && success "${green}SSH Credentials Validated${reset}"
    else
      sshpass -p "$pass" ssh -p "$ssh_port" -o StrictHostKeyChecking=no "$backup_user@$backup_ip" \
        "exit" \
        && success "${green}SSH Credentials Validated${reset}" 
    fi
  fi
  if [[ "${profile_name:-}" == "" ]]; then
    profile_name=default
    p_name="$profile_name"
    config="/etc/one-click/backup-tool/profiles/${profile_name}.conf"
    mkdir -p "/etc/one-click/backup-tool/profiles/"
    touch "$config"
  fi
  info "Configuring backup profile: $profile_name"
  r_remote="${r_remote:-}"
  r_remote="${r_remote%:}:"
  local settings_tmp field
  settings_tmp=$(mktemp "${config}.XXXXXXXX") || return 1
  pass=${e_pass:-}
  dump_dir="$source/.db_dumps"
  for field in source backup_ip backup_user ssh_port dst_dir use_rclone r_remote s_file pass req key dump_dir compress_rclone backup_label; do
    printf '%s=%q\n' "$field" "${!field-}" >> "$settings_tmp" || return 1
  done
  mv -T "$settings_tmp" "$config" || return 1
  profile_name=$(basename "$config" .conf)
  chmod 600 "$config"
  success "${p_name:-Profile} successfully created"
  if [[ -n "${dst_dir:-}" ]]; then
    info "To automate the backup process, we will use cron for scheduled tasks." \
      "Please configure a cron job in the next few steps: "
    read -rp "${cyan}[USER]${reset} Press Enter to continue to configuring a cron job for ${p_name:-${profile_name/.*}}"
    install_cron "-z" "One-Click Backup Tool" "y" "$profile_name" "$backup_dest"
  else
    error "SSH Validation failed."
    return
  fi
  success "Backup profile '$profile_name' saved."
  if [[ "${first_run:-}" -eq 1 ]]; then
    rsync_rclone
    first_run=0
  fi
}
remote_table() {
  local -a items=("$@")
  local count=${#items[@]}
  local title
  if (( count == 1 )); then
    title=" REMOTE BACKUP "
  else
    title=" REMOTE BACKUPS "
  fi
  local BLUE="\033[34m"
  local WHITE="\033[97m"
  local DIM="\033[2m"
  local RESET="\033[0m"
  local max=0
  for i in "${items[@]}"; do
    (( ${#i} > max )) && max=${#i}
  done
  local width=$((max + 2))
  printf "${BLUE}┌"
  local pad=$(( (width - ${#title}) / 2 ))
  printf '─%.0s' $(seq 1 "$pad")
  printf "${WHITE}%s${BLUE}" "$title"
  printf '─%.0s' $(seq 1 "$((width - pad - ${#title}))")
  printf "┐${RESET}\n"
  for i in "${items[@]}"; do
    printf "${BLUE}│${RESET} %-*s ${BLUE}│${RESET}\n" "$max" "$i"
  done
  printf "${BLUE}└"
  printf '─%.0s' $(seq 1 "$width")
  printf "┘${RESET}\n"
}
# ==== RESTORE MENU ====
restore_menu() (
  select_snapshot_from_list() {
    local snapshots=("$@")
    [[ ${#snapshots[@]} -gt 0 ]] || {
      error "No backups available"
      return 1
    }
    echo
    info "Available backups:"
    local i=1
    for s in "${snapshots[@]}"; do
      printf "  [%d] %s\n" "$i" "$s"
      ((i++))
    done
    echo
    while true; do
      read -rp "${cyan}[USER]${reset} Select backup number (or q to cancel): " choice || return 1
      case "$choice" in
        q|Q)
          return 1
          ;;
      esac
      if [[ "$choice" =~ ^[0-9]+$ ]] && \
         (( choice >= 1 && choice <= ${#snapshots[@]} )); then
        selected_snapshot="${snapshots[$((choice-1))]}"
        return 0
      fi
      warn "Invalid selection"
    done
  }
  local restore_from restore_path selected_snapshot listing src_snap work answer transfer_job="Local Snapshot Restore"
  local -a snapshots=() ssh_args=() flags=(-a)
  read -rp "Restore from local (l), SSH (r), or cloud (c)? " restore_from || return 1
  read -rp "Restore to path (default: /tmp/restore-preview): " restore_path || return 1
  restore_path=$(realpath -m -- "${restore_path:-/tmp/restore-preview}") || return 1
  dst_dir=$(realpath -m -- "$dst_dir") || return 1
  [[ "$restore_path/" != "$dst_dir/"* && "$dst_dir/" != "${restore_path%/}/"* ]] || { error "Restore destination overlaps backup storage."; return 1; }
  work=$(mktemp -d) || return 1
  trap 'rm -rf -- "$work"' EXIT
  case "${restore_from,,}" in
    l) listing=$(find "$dst_dir" -maxdepth 1 -mindepth 1 -type d ! -name '.*' ! -name local ! -name rsync ! -name rclone -printf '%f\n' | sort) || return 1 ;;
    r)
      backup_ssh_args || return 1
      local remote_base
      printf -v remote_base '%q' "$dst_dir/rsync"
      listing=$("${ssh_args[@]}" "$backup_user@$backup_ip" "ls -1 -- $remote_base" | sed '/^latest/d' | sort) || return 1 ;;
    c) listing=$(rclone_list_snapshots) || return 1 ;;
    *) return 1 ;;
  esac
  [[ -n "$listing" ]] || { error "No backups available."; return 1; }
  mapfile -t snapshots <<< "$listing"
  select_snapshot_from_list "${snapshots[@]}" || return 1
  [[ -n "$selected_snapshot" && "$selected_snapshot" != */* && "$selected_snapshot" != .* ]] || return 1
  if [[ "${restore_from,,}" == l ]]; then
    src_snap="$dst_dir/$selected_snapshot"
    if [[ -f "$dst_dir/.completed/$selected_snapshot" ]]; then
      if [[ -d "$restore_path" && -n "$(find "$restore_path" -mindepth 1 -maxdepth 1 -printf x -quit)" ]]; then
        read -rp "Mirror $selected_snapshot to $restore_path and delete destination-only files? [y/N] " answer || return 1
        [[ "${answer,,}" =~ ^(y|yes)$ ]] || return 1
        flags+=(--delete)
      fi
    elif [[ -d "$restore_path" && -n "$(ls -A -- "$restore_path")" ]]; then
      error "Unverified legacy snapshot requires an empty restore destination."
      return 1
    fi
    mkdir -p -- "$restore_path" || return 1
    backup_transfer rsync "${flags[@]}" -- "$src_snap/" "$restore_path/" || return 1
  else
    mkdir "$work/tree" || return 1
    if [[ "${restore_from,,}" == r ]]; then
      local remote_file
      printf -v remote_file '%q' "$dst_dir/rsync/$selected_snapshot/$selected_snapshot.tar.gz"
      "${ssh_args[@]}" "$backup_user@$backup_ip" "cat -- $remote_file" > "$work/archive" || return 1
    elif [[ "$selected_snapshot" == *.tar.gz ]]; then
      rclone --config "$rclone_config_file" copyto "${r_remote%:}:$s_file/$selected_snapshot" "$work/archive" || return 1
    else
      rclone --config "$rclone_config_file" copy "${r_remote%:}:$s_file/$selected_snapshot" "$work/tree" --create-empty-src-dirs || return 1
    fi
    src_snap="$work/tree"
    if [[ -f "$work/archive" ]]; then
      tar -xzf "$work/archive" -C "$src_snap" || return 1
      local -a roots=()
      mapfile -d '' -t roots < <(find "$src_snap" -mindepth 1 -maxdepth 1 -print0)
      [[ ${#roots[@]} == 1 && -d "${roots[0]}" && ! -L "${roots[0]}" ]] || return 1
      src_snap=${roots[0]}
    fi
    mkdir -p -- "$restore_path" || return 1
    rsync -a -- "$src_snap/" "$restore_path/" || return 1
  fi
  restore_databases "$src_snap" || return 1
  success "Restored $selected_snapshot to $restore_path"
)

menu() {
  printf "%s\n" " " "${yellow}[${green}ONE-CLICK BACKUP TOOL${yellow}]${reset}                                  ${yellow}[${red}[$(tput setaf 4)PROFILE${reset}: $profile${red}]${yellow}]${reset}"
  info "Welcome to $(tput setaf 3)One-Click ${yellow}BACKUP${reset}!" \
    "Here. you can configure backup profiles, take and restore backups and choose your preferred backup location." \
    "One-Click offers a suite of productivity and disaster recovery tools."
  echo
  printf "${yellow}[${green}ONE-CLICK${yellow}]${reset} %s\n" \
    "[1].  View Profiles" \
    "[2].  Add Profile" \
    "[3].  Switch Profile" \
    "[4].  View Configuration" \
    "[5].  Edit Configuration" \
    "[6].  Take A Backup" \
    "[7].  Restore A Backup" \
    "[8].  View Local Backup" \
    "[9].  View Remote Backup" \
    "[10]. Configure cron job" \
    "[0].  Exit"
}
# ==== RUN MENU ====
run_menu() {
  remote_base="$dst_dir/rsync"
  d_pass=""
  if [[ -n "${pass:-}" && ! "${req:-}" =~ ^(y|yes)$ ]]; then d_pass=$(decrypt_password "$pass") || return 1; fi
  while true; do
    clear
    menu
    read -rp "${cyan}[USER]${reset} Please select an option [0-10]: " backup_run
    case "$backup_run" in
      1) show_profiles_table          ;;
      2) add_profile                  ;;
      3) switch_profile               ;;
      4) config_table "$config"       ;;
      5)
        if [[ -s "$config" ]]; then
          info "Backup configuration exists at $config"
          read -rp "${cyan}[USER]${reset} Reconfigure it? [y/n]: " reconfig_backup
          [[ "${reconfig_backup,,}" =~ ^(y|yes)$ ]] && configure_backup
        else
          configure_backup
        fi
        ;;
      6) backup                       ;;
      7) restore_menu                 ;;
      8)
        if [[ -z "$(ls -A "$dst_dir" 2>/dev/null)" ]]; then
          warn "No local backups found"
        else
          ls_table "$dst_dir" | sed -E '1,3 ! {/[0-9_]/ ! d}'
        fi
        ;;
      9)
        if [[ -z "$(ls -A "$remote_base" 2>/dev/null)" ]]; then
          warn "No backup files found"
        else
          if [[ "$req" == "y" || "$req" == "yes" ]]; then
            echo
            remote_table $(ssh -i "$key" -p "$ssh_port" -o StrictHostKeyChecking=no \
              "${backup_user}@${backup_ip}" \
              "ls -1 \"$remote_base\" | grep -E \"^(${profile}_)?[0-9]{4}-\" | sort")
          else
            echo
            remote_table $(sshpass -p "$d_pass" ssh -p "$ssh_port" -o StrictHostKeyChecking=no \
              "${backup_user}@${backup_ip}" \
              "ls -1 \"$remote_base\" | grep -E \"^(${profile}_)?[0-9]{4}-\" | sort")
          fi
        fi
        ;;
      10) 
        profile_name=$(basename "$config" .conf)
        install_cron "-z" "One-Click Backup Tool" "y" "$profile_name" "$backup_dest"
        ;;
      0) ( sleep 0.5 && tmux kill-session -t "one-click" ) & exit 0 ;;
      *) warn "Invalid selection"; sleep 1                          ;;
    esac
    read -rp "${cyan}[USER]${reset} Press Enter to return to menu..."
  done
}
# ==== SEL ENTRY ====
rsync_rclone() {
  local profile
  mkdir -p "$profiles_dir"
  profile=$(current_profile)
  success "${cyan}${profile}${reset} Profile Selected"
  load_profile "$profile" || exit 1
  if [[ ! -f "${config:-}" ]]; then
    backup_info
  fi
  if [[ -s "$config" ]]; then
    launch_header
    run_menu
  else
    first_run=1
    printf "${yellow}[BACKUP]: %s\n${reset}" \
      "$(tput setaf 219)=====================================" \
      "# THIS IS A NEW SETUP.              #" \
      "# $profile has not been initialized. #" \
      "$(tput setaf 219)=====================================${reset}" \
      "Configuring now."
    configure_backup
  fi
}
