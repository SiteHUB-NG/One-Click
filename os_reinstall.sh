#!/usr/bin/env bash
# ============================================================================ #
# **************************  Migrator / OS Reinstallation multipurpose Tool.  #
# *Written By Chike Egbuna * DD + Rsync Migrations/Backup modes are available. #
# ************************** Incremental, full + dry backup options available  #
# Server System status available for basic server performance insight + stats. #
# Please note this tool will install numerous required dependencies automatic. #
# Network repair script *************************** OS install feature use tool#
# available fo DD where * ONE-CLICK REINSTALL MOD * reinstall by ~bin456789 to #
# grub + initramfs need *************************** reinstall OS' over network #
# reinitalization after a migration.| *https://github.com/bin456789/reinstall* #
# ========================== #================================================ #
# === Build: Jan 2026 === # === Updated: Dec 2026 == # === Version#: 1.3.1 === #
# ====== One-Click ====== #
# ==== reinstall OS selection ====
trap 'on_error $?' ERR
on_error() {
  local code=$1
  if [[ "$code" -ne 99 ]]; then
    echo "[ERROR] Something went wrong (code $code), cleaning up..."
    cleanup
    exit "$code"
  fi
}
get_os() {
  header_notice "$os_title" "$os_reinstall" "3" "1"
  # ==== Download reinstall script that will be used. ====
  local url
  for url in "$reinstall" "$reinstall_secondary"; do
    if curl -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 10 --max-time 90 -o "$installer_path" "$url" &&
       grep -Eq '^#!.*(bash|/sh|env sh)$' "$installer_path" && bash -n "$installer_path"; then
      return 0
    fi
    warn "Could not load a usable installer from $url"
  done
  error "Failed to download the reinstall script."
  return 1
}
os_menu() {
  # ==== List all images presented by reinstall ====
  printf '%s\n' \
    "$(tput setaf 127)[$(tput setaf 67)[$(tput sgr 0) REINSTALL $(tput setaf 67)]$(tput setaf 127)]$(tput sgr 0)" \
    "Reinstall your OS easily with One-Click Reinstall Wrapper" \
    "This is a robust, interactive OS Reinstallation Tool" \
    "Designed to automate the deployment of various Linux distributions and Windows versions on a target server." \
    "This module functions as a wrapper for the underlying reinstall.sh script, providing a user-friendly \"One-Click\" experience for server imaging."
    info " " "${ul}Available Images${ul_reset}"
  local help name versions
  help=$(bash "$installer_path" --help) || [[ $? == 1 ]] || return 1
  images=()
  while read -r name versions; do
    case "$name" in
      anolis|opencloudos|rocky|oracle|almalinux|centos|fnos|nixos|fedora|debian|alpine|opensuse|openeuler|ubuntu|windows|redhat|netboot.xyz|kali|arch|gentoo|aosc) ;;
      *) continue ;;
    esac
    [[ ${os_versions[$name]+present} ]] && continue
    images+=("$name")
    case "$name" in
      windows) os_versions[$name]="2012 2016 2019 2022 2025" ;;
      redhat) os_versions[$name]="" ;;
      *) os_versions[$name]=${versions//|/ } ;;
    esac
  done < <(awk '/^Usage:/ {sub(/^.*reinstall[.]sh[[:space:]]+/, ""); active=1} /Options:/ {exit} active {print tolower($1), $2}' <<< "$help")
  (( ${#images[@]} )) || { error "Installer returned no supported images."; return 1; }
  local n=0
  for name in "${images[@]}"; do printf '%d. %s\n' "$((++n))" "$name"; done
  printf '%d. Exit\n' "$((n+1))"
  # ==== Build OS Selection Logic ====
  os_select() {
    local os_choice
    while true; do
      read -rp "${cyan}[USER]${reset} Please select a number for the flavour you would like to install: " os_choice || return 1
      # ==== Must be a number ====
      if [[ ! "$os_choice" =~ ^[0-9]+$ ]]; then
        error "Invalid input. Please enter a number."
        sleep 2
        continue
      fi
      if (( 10#$os_choice < 1 || 10#$os_choice > $((${#images[@]} + 1)) )); then
        warn "Selection out of range. Please choose between 1 and ${#images[@]}."
        sleep 2
        continue
      fi
      # ==== Initial OS Mapping ====
      if [[ "$((10#$os_choice))" -eq "$((${#images[@]} + 1))" ]]; then
        ( sleep 0.5 && tmux kill-session -t "one-click" ) & exit 0 
      fi
      os="${images[10#$os_choice-1]}"
      [[ -n "$os" ]] || continue
      break
    done
  return 0
  }
  os_select
}
# ==== End OS Selection ==== #
# ==== One-Click OS Reinstall ====
map_image() {
  # ==== Define OS versions For Image Mapping ====
  ver=""
  if [[ "$os" == redhat ]]; then
    read -rp "Red Hat QCOW2 image URL (b to go back): " img || return 1
    if [[ "$img" == b ]]; then back_button=1; return 0; fi
    [[ "$img" =~ ^https?://[^[:space:]]+$ ]] || { error "Invalid image URL."; back_button=1; }
    return 0
  fi
  [[ -n "${os_versions[$os]}" ]] || return 0
  read -rp "Version of $os [${os_versions[$os]}] (b to go back): " ver || return 1
  if [[ "$ver" == b ]]; then back_button=1; return 0; fi
  local option found=0
  for option in ${os_versions[$os]}; do [[ "$ver" != "$option" ]] || found=1; done
  if (( !found )); then error "Invalid version."; back_button=1; return 0; fi
  if [[ "$os" == windows ]]; then
    iso_name="Windows Server $ver SERVERSTANDARD"
    if [[ "$ver" == 2012 ]]; then iso_name="Windows Server 2012 R2 SERVERSTANDARD"; fi
  fi
  return 0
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
# ==== Set Password ====
set_pass() {
  info "Please enter [password|pass] or [key|ssh|ssh_key]: "
  read -rp "${cyan}[USER]${reset} Would you like to use a password or SSH key: " req
  req="${req,,}"
  case "$req" in
    password|pass)
      req=n
      read -s -rp "Enter your SSH password for ${user}@${destination_server}: " pass
      echo
      read -s -rp "Please re-enter your password: " pass2
      echo
      # ==== Ensure password was entered accurately ====
      while [[ ! "$pass" == "$pass2" ]]; do
      warn "${red}Passwords do not match${reset}" "${green}Please try again${reset}"
      set_pass
      done
      ;;
    key|ssh|ssh_key)
      req=y
      ssh_key
      ;;
    *)
      error "Invalid selection. Please try again"
  esac  
}
set_password() {
  while true; do
    if [[ "$os" != "windows" ]]; then
      info "Please enter [password|pass] or [key|ssh|ssh_key]: " 
      read -rp "${cyan}[USER]${reset} Would you like to use a password or SSH key: " req
    else
      req="pass"
    fi
    req="${req,,}"   
    case "$req" in
      password|pass)
        req_key=n
        read -s -rp "Please enter your password: " password || return 1
        echo
        password_strength "$password" || continue
        read -s -rp "Please re-enter your password: " password2 || return 1
        echo
        if [[ "$password" == "$password2" ]]; then
          break 
        else
          warn "${red}Passwords do not match${reset}" "${green}Please try again${reset}"
          continue 
        fi
        ;;
      key|ssh|ssh_key)
        req_key=y
        ssh_key
        [[ "$req" == y ]] || continue
        if [[ ! -f "$key" || ! -r "$key" ]] || ! ssh-keygen -lf "$key" >/dev/null 2>&1 || ! grep -Eq '^(ssh-|ecdsa-|sk-)' "$key"; then
          error "Select a readable SSH public key file."
          continue
        fi
        break 
        ;;
      *)
        error "Invalid selection: '$req'. Please type 'password','pass','ssh' or 'key'."
        sleep 1
        ;;
    esac
  done
  # ==== Windows ====
  if [[ "$os" == "windows" ]]; then
    while true; do
      read -rp "${cyan}[USER]${reset} Please enter the RDP port [3389]: " rdp || return 1
      rdp="${rdp:-3389}"
      if [[ "$rdp" =~ ^[0-9]{1,5}$ ]] && (( 10#$rdp >= 1 && 10#$rdp <= 65535 )); then
        rdp=$((10#$rdp))
        break
      fi
      error "Enter a port between 1 and 65535."
    done
    printf "${yellow}[${green}ONE-CLICK${yellow}]${reset} %s\n" \
    "Select Windows installation language:" \
    "1) English (United States)" \
    "2) English (United Kingdom)" \
    "3) Chinese (Simplified)" \
    "4) Chinese (Traditional)" \
    "5) French" \
    "6) German" \
    "7) Spanish" \
    "8) Japanese" \
    "9) Korean"
    while true; do
      read -rp "${cyan}[USER]${reset} Please select your preferred language[1-9]: " language
      case "$language" in
        1) WIN_LANG="en-US" ; break ;;
        2) WIN_LANG="en-GB" ; break ;;
        3) WIN_LANG="zh-CN" ; break ;;
        4) WIN_LANG="zh-TW" ; break ;;
        5) WIN_LANG="fr-FR" ; break ;;
        6) WIN_LANG="de-DE" ; break ;;
        7) WIN_LANG="es-ES" ; break ;;
        8) WIN_LANG="ja-JP" ; break ;;
        9) WIN_LANG="ko-KR" ; break ;;
        *) error "Invalid choice. Please select 1-9." ;;
      esac 
    done
  fi
}
confirm_install() {
  warn "${grey}This will totally wipe all data from this device!" \
  "This is irreversable. Please make sure you have a back up if the data on this device is important" \
  " ${reset}"
  read -rp "${cyan}[USER]${reset} Please confirm you are happy to proceed? " install_reinstall || return 1
  install_reinstall="${install_reinstall:-}"
  install_reinstall="${install_reinstall,,}"
  if [[ ! "${install_reinstall}" =~ ^(y|yes)$ ]]; then
    error "You have chosen not to proceed."
    return 1
  fi
  warn "This may take some time to complete"
}
# ==== Run reinstall to change OS pn server ====
install_image() {
  local -a args=()
  case "$os" in
    windows) args=(windows --image-name "$iso_name" --lang "$WIN_LANG" --rdp-port "$rdp") ;;
    redhat) args=(redhat --img "$img") ;;
    *) args=("${os}${ver:+ $ver}") ;;
  esac
  if [[ "$req_key" == y ]]; then args+=(--ssh-key "$key"); else args+=(--password "$password"); fi
  confirm_install || return 1
  bash "$installer_path" "${args[@]}" \
      | sed -E '/(Password: .)....(.).*/s//\1xxxx\2x/' \
      | sed -E "N;s,\nUsername:,\n                         _ _      _    \n  ___  _ __   ___    ___\| \(_\) ___\| \| __\\n / _ \\\| '_ \\\ / _ \\\  / __\| \| \|/ __\| \|/ /\n\| \(_\) \| \| \| \|  __/ \| \(__\| \| \| \(__\|   < \n \\\___/\|_\| \|_\|\\\___\|  \\\___\|_\|_\|\\\___\|_\|\\\_\\\&," || return 1
  if [[ "$os" == windows ]]; then
    echo
    cat << 'EOF'
Since Microsoft only publicly provides ISO images of the Evaluation (trial) version, this version is limited to 180 days by default.
After expiration, automatic restarts every hour may occur, affecting the user experience.

To convert to production using the open source Microsoft Activation Scripts (MAS), follow these steps:

1. Open PowerShell as administrator and run:
   $(tput setaf 5)irm https://get.activated.win | iex${reset}

2. In the menu, select:
   $(tput setaf 7)[7] Change Windows Edition(Change version)${reset}
   Then choose ServerStandard to convert to Production Standard Edition.
   Wait for the conversion to complete. The system will automatically restart.

3. After restarting, open PowerShell again (as administrator) and run:
   $(tput setaf 5)irm https://get.activated.win | iex${reset}

4. Select:
   $(tput setaf 7)[3] Activation - Windows${reset}
   Wait for activation to complete.

After activation, the trial limitations are removed, but you should still obtain a valid license for extended use.
EOF
  fi
}
# ==== Complete the OS reinstallation ====
finish(){
  read -rp "${cyan}[USER]${reset} The installation of $os has now completed and the system needs to be rebooted. Should the system be rebooted now? [y/n]: " finalize
  finalize="${finalize,,}"
  if [[ "$finalize" == "y" || "$finalize" == "yes" ]]; then
    warn "The system will go down in 10 seconds..."
    sleep 10
    reboot
  else
    die "Reboot Aborted"
  fi
}
os_reinstall_run() (
  local installer_dir installer_path
  local -A os_versions=()
  installer_dir=$(mktemp -d) || return 1
  installer_path="$installer_dir/reinstall.sh"
  trap 'rm -rf -- "$installer_dir"' EXIT
  get_os || return 1
  while true; do
    os_versions=()
    os_menu || return 1
    #os_select
    trap - ERR
    back_button=0
    map_image || return 1
    trap 'on_error $?' ERR
    if [[ "$back_button" -eq 1 ]]; then
      info "Going back to OS menu..."
      sleep 2
      clear
      continue
    fi
    break
  done
  set_password
  install_image || return 1
  finish
  exit 0
)
# ==== End One-Click OS Reinstall ==== #
