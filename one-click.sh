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
# ======================= # ======================== # ======================= #
# === Build: Jan 2026 === # === Updated: Dec 2026 == # == Version#: 1.0.0 ==== #
# ====== One-Click ====== # ==== Initialization ==== # == Module Entry ======= #
# ==== CONFIGURABLE CONFIGURATIONS ====
# Enable the fleet VPS functionality of One-Click
ENABLE_VPS=false # true or flase
ONECLICK_VPS_STORAGE_DIR="${ONECLICK_VPS_STORAGE_DIR:-}"
# Minimum buffer space for Windows deployments. Default is 20G
REQ_BUFFER=20
# ==== NoVNC ephemeral Timeout Websocket
VNC_WEB_TIMEOUT=600 # 10 minutes by default
# Firewall monitoring and mitigation
AUTO_MITIGATION=0 # Flag: 0 = passive, 1 = auto mitigation
# IPv4 over IPv6-Only functionality. Controller must be dual stacked
# Default set to false. If enabled, IPv6-Only peer members get IPv4 functionality
IPv6_ONLY_2_v4=false
# Log viewer web UI session timeout in minutes. Default is 20 minutes
LOG_VIEWER_SESSION=20
# ============================================
set -euo pipefail
version="1.3.1"
if [[ "${1:-}" == --version ]]; then printf '%s\n' "$version"; exit 0; fi
export PATH="${PATH:-/usr/bin:/bin}:/usr/local/bin:/usr/local/sbin:/usr/sbin:/sbin"
export TERM="${TERM:-dumb}"
if [[ $TERM == dumb || ! -t 1 ]]; then
  tput() {
    case "${1:-}" in cols) echo 80 ;; lines) echo 24 ;; *) return 0 ;; esac
  }
fi
shopt -u globstar nullglob
source /etc/os-release
ids=()
if [[ -n "${ID_LIKE:-}" ]]; then
  read -ra ids <<< "$ID_LIKE"
else
  ids=("$ID")
fi
pub1="-----BEGIN PRIVATE KEY-----"
base="/etc/one-click"
deps_ok="${base}/.deps_ok"
path="$(realpath "$0")"
fleet_root="/etc/one-click/fleet"
# ==== Help Menu ====
if [[ "$#" -eq 0 || "${1:-}" == "-h" || "${1:-}" == "--help" || "${1:-}" == "help" ]]; then
  printf '%s\n' \
    "$(tput bold)Usage:$(tput sgr0) $(tput setaf 11)one-click$(tput sgr0) $(tput setaf 4)<command> [options]$(tput sgr0)" "" \
    "$(tput bold)Global Commands$(tput sgr0)" \
    "────────────────────────────────────────────────────────────────────────────" \
    "  backup                  Backup or restore system data using rsync + rclone." \
    "  bench <version>         Run automated system benchmarks (CPU, disk, network)." \
    "  bench --check-api V ID  Check lookup and authentication without publishing." \
    "  bench --retry-publish   Retry the latest failed upload." \
    "  bench-sys               Run only Geekbench or Sysbench."  \
    "  cron                    Create or modify scheduled cron jobs." \
    "  engine | rule-engine    Natural-language firewall interface for iptables." \
    "  help                    Display this help menu." \
    "  logs | log-browser      Browse and inspect system log files interactively." \
    "  menu                    Central menu with direct access to most tools." \
    "  recovery                Backup and restore boot partitions (BIOS, UEFI, GRUB)." \
    "  fleet                   Run remote commands to your fleet of registered servers" \
    "  reinstall               Perform a full operating system reinstallation." \
    "  net-repair              Diagnose and repair network configuration issues." \
    "  net                     View network stats" \
    "  system | sys-info       Display detailed system information." \
    "  uninstall               Remove one-click and all associated files." \
    "  clone-site              Clone any website/app to any of your fleet peers" \
    "  restore-site            Package and restore from a fleet peer remote site/app to localhost" \
    "  mv                      Move directory and contents to fleet member." \
    "  --web-admin             Create a backup of selected static site." \
    "  --web-create            Install a blank static html or php website." \
    "  --wp                    Basic wordpress and cron management." \
    "  --wp-admin              Manage all aspects of wordpress such as staging, backups and SSL" \
    "  --wp-create             Install Wordpress with either nginx or apache." \
    "  --nodejs-admin          Start, stop and manage app." \
    "  --nodejs-create         Install a NodeJS app with either nginx or apache." \
    "  --nextcloud-create      Create a new instance of an isolated Nextcloud" \
    "  --nextcloud-admin       Manage Nextcloud instances" \
    "  --wireguard             Enable external devices access to your secure internal mesh." \
    "  --ssh <peer_name>       Connect directly to a peer via ssh." \
    "  --dns                   Manage DNS with BIND, Cloudflare etc" \
    "  --db-admin              Manage Databases and create temp front UI." \
    "  --proxy                 Routes public web traffic or custom TCP streams safely through the NAT fleet hypervisor" \
    "  --ssl                   Install SSL for wordpress or any other virtual host." \
    "  --php                   Manage system-wide or per site php settings." \
    "  --vps                   Deploy, edit and delete NAT and public KVM VPS deployments." \
	"  --console               Start a serial console session to any VPS from controller." \
	"  --vnc                   Start an ephemeral NoVNC to a VPS." \
	"  --permission-repair     Repair web hosting permissions across sites, php, databases and backups" \
    "  --version               Check version" \
    "$(tput bold)Firewall Rule Engine$(tput sgr0)" \
    "$(tput dim)(usage: one-click engine <subcommand>)$(tput sgr0)" \
    "────────────────────────────────────────────────────────────────────────────" \
    "  engine | rule-engine    Natural-language firewall interface for iptables." \
    "                          RuleEngine performs atomic firewall transactions" \
    "                          with an automatic rollback if confirmation is not" \
    "                          received within 10 seconds." "" \
    "$(tput smul)$(tput bold)General Operations$(tput sgr0)$(tput rmul)" \
    "  --dry-run               Preview the firewall rules that would be generated" \
    "                          without applying them to the system." \
    "  open [table|all]        Display firewall rules in a readable table format." \
    "                          Optionally specify a table or use 'all'." \
    "  flush <table>           Remove all rules from a specific firewall table." \
    "                          Example: one-click engine flush mangle" \
    "  flush all               Remove rules from every firewall table." \
    "  backup | save           Create a backup of the current firewall configuration." \
    "  restore                 Restore firewall rules from a previously saved backup." \
    "  raw <iptables cmd>      Execute raw iptables commands directly." \
    "                          Useful for advanced or unsupported rules." "" \
    "  chain create <chain>    Create a custom firewall chain." \
    "$(tput smul)$(tput bold)Traffic Rules$(tput sgr0)$(tput rmul)" \
    "  allow <arg>             Accept incoming traffic." \
    "                          Example: allow 443" \
    "                                   allow apache" \
    "  deny | drop <arg>       Silently discard packets matching the rule." \
    "                          Example: drop smtp" \
    "  reject | decline <arg>  Reject packets with a response notification." \
    "                          Example: reject 22" \
    "  delete | remove <arg>   Remove rules, firewall backups, or aliases." \
    "                          Example: remove line 3 nat" \
    "                                   delete firewall" \
    "  mask | hide             Enable NAT masquerading." \
    "                          Example: hide from 1.1.1.1" \
    "  from <source>           Specify the source IP, CIDR range, or alias." \
    "                          Example: allow ssh from office" \
    "  to <destination>        Specify the destination IP or interface." \
    "                          Example: allow 443 to 10.0.0.5" "" \
    "  <rule> chain <chain>    Pass rule via a custom chain" \
    "$(tput smul)$(tput bold)Protocol Control$(tput sgr0)$(tput rmul)" \
    "  enable icmp | echo      Enable ICMP echo requests (ping)." \
    "  disable icmp | echo     Disable ICMP echo requests." \
    "  tcp                     Apply rule to TCP traffic (default protocol)." \
    "  udp                     Apply rule to UDP traffic." \
    "                          Example: allow udp port 100" "" \
    "$(tput smul)$(tput bold)Port Handling$(tput sgr0)$(tput rmul)" \
    "  multiport <ports...>    Apply rule to multiple ports simultaneously." \
    "                          Example: bounce https multiport 50 556 4000" "" \
    "  range <start-end>       Apply rule across a port range." \
    "                          Example: range 1000-2000" "" \
    "$(tput smul)$(tput bold)IP Aliases$(tput sgr0)$(tput rmul)." \
    "  alias-create            Create named IP groups for easier rule management." \
    "                          Example: alias-create office 1.2.3.4 5.6.7.8" \
    "  alias-append            Add additional IPs to an existing alias." \
    "  alias-prune             Remove specific IPs from an alias." "" \
    "$(tput smul)$(tput bold)Sensitive Ports$(tput sgr0)$(tput rmul)." \
    "  sensitive <ports...>    Mark ports as sensitive to trigger confirmation" \
    "                          before firewall changes." \
    "  sensitive-list          Display all ports currently marked sensitive." \
    "  sensitive-remove        Remove ports from the sensitive list." "" \
    "$(tput smul)$(tput bold)Security Auditing$(tput sgr0)$(tput rmul)" \
    "  audit                   Inspect active firewall rules, drops and activity." \
    "  audit ssh               Display detected SSH brute-force attempts," \
    "                          including usernames tried, IP address and count." "" \
    "  audit block <ID>        Temporarily block an attacker identified in audit." \
    "      dur=N               Optional duration (minutes) for the block." "" \
    "  audit block <ID> perm   Permanently ban the IP address." \
    "  audit unblock <ID>      Remove a previously applied block." \
    "  audit history           View historical actions taken against attackers." \
    "  audit banlist           Show combined ban list from RuleEngine and Fail2Ban." \
	"  audit lookup <0-9+>     IP Reputation Lookup - Requires API key configured" "" \
    "  audit jail <args>       Used to create additional custom jails in faileban with custom." \
    "                          ports and timers." \
    "                          Example: one-click engine 'audit jail [name] port [port] retry [count]'" "" \
    "$(tput smul)$(tput bold)AbuseIPDB Integration$(tput sgr0)$(tput rmul)" \
    "  audit key <APIKEY>      Configure AbuseIPDB API key for IP reputation checks." \
    "  audit lookup <IP>       Query AbuseIPDB to check reputation of an IP." "" \
    "$(tput smul)$(tput bold)Intrusion Detection$(tput sgr0)$(tput rmul)" \
    "  audit scan              Run a lightweight file integrity and malware scan." \
    "  audit scan --rebase     Rebuild baseline after reviewing changes." \
    "  audit scan --deep       Perform a deeper filesystem inspection." "" \
	"  audit scan --verify     Verify baseline integrity" \
    "  audit scan --remediate  Authorize IDS to autoheal." "" \
    "  audit scan --deep       Perform a deeper filesystem inspection." \
	"  audit scan --stats      Display IDS Scanner statistics." \
	"  audit scan --json       Machine-readable statistics." \
	"  audit scan --status     Status dashboard." \
	"  audit scan --cron       Enable hourly scan-only automation." \
	"  audit scan --disable-cron  Disable scheduled scans." \
	"  audit scan --cleanup    Explicit evidence-retention cleanup." \
	"  audit scan --events-limit <value>   Show recent security events limit." \
	"  audit scan --disable    Disable scan automation, retaining saved data." \
	"  audit scan --help       Scan Audit help menu." "" \
    "$(tput bold)Examples$(tput sgr0)" \
    "────────────────────────────────────────────────────────────────────────────" \
    "  one-click net-repair" \
    "      Diagnose and repair networking." "" \
    "  one-click backup" \
    "      Launch backup and restore interface." "" \
    "  one-click engine allow 443" \
    "      Allow HTTPS traffic." "" \
    "  one-click engine 'allow udp port 100 and reject tcp 300'" \
    "      Chain multiple firewall rules in a single command." "" \
    "  one-click engine 'allow ssh from office and deny ssh from blacklist'" \
    "      Combine alias groups with rule chaining." "" \
    "  one-click engine 'audit scan --init'" \
    "────────────────────────────────────────────────────────────────────────────" \
    "  fleet                   Fleet is a lightweight, centralized server orchestration and automation" \
    "                          engine built directly into One-Click." \
    "                          Fleet uses Ansible as its foundational execution engine" ""\
    "$(tput smul)$(tput bold)Core Commands$(tput sgr0)$(tput rmul)" \
    "  init                    Initialize fleet configuration, directory trees, and SSH keys." \
    "  add <ip> <host> [port]  Register a new remote server to the fleet tracking configuration." \
    "  remove | rm <host>      Deletes a server profile from the fleet tracking environment." \
    "$(tput smul)$(tput bold)Orchestration Commands$(tput sgr0)$(tput rmul)" \
    "  verify                  Test SSH connectivity on all tracked targets via an Ansible ping check." \
    "  update-keys             Rotate SSH Keys on controller and fleet" \
    "  update                  Run 'one-click update' simultaneously across the active fleet." \
    "  audit                   Gather real-time hardware architecture profiles and save locally as JSON." \
    "  bench <version>         Execute async hardware benchmarks across hosts and fetch result payloads." \
	"  bench --exclude <servr> Add the -e or --exclude flag to exclude a peer from fleet bench." \
	"  bench --summary <vm?>   View historic benchmarks taken on a single host or entire fleet." \
	"  status                  View the status of the most recent benchmarks run across all peers." \
	"  list                    List all fleet members and their IPs." \
	"  migrate-master          Migrate the controller to another server in the fleet." \
	"  --sync                  Synchronise all nodes in the fleet ensuring controller is authoratative." \
    "  rule-engine | engine    Fleet firewall management via rule-engine" \
    "$(tput smul)$(tput bold)Operational Commands$(tput sgr0)$(tput rmul)" \
    "  dir <host> <directory>  List remote fleet members directories" \
    "  put <host> <src> <dest> Upload a local file or directory up to a target remote host." \
    "  get <host> <src> <dest> Download a target file away from a remote host down to your machine." \
    "  raw <host> '<command>'  Execute direct shell commands instantly inside a remote login shell." \
    "  one-click clone-site <site> <peer>      Clone static, wordpress, nextcloud and apps easily with fleet under the hood" \
    "  one-click restore-site <site> <peer>    Restore static, wordpress, nextcloud and apps easily" \
    "────────────────────────────────────────────────────────────────────────────" \
    "  --vps                   Using the fleet engine, create KVM VPS on fleet members or the controller" \
    "                          and add as additional fleet member for immediate easy mangement " \
    "                          To ssh into NAT fleet members, use 'one-click --ssh <peer-name>'" \
    "$(tput smul)$(tput bold)Core Commands$(tput sgr0)$(tput rmul)" \
    "  create                  Create a new KVM instance on the selected peer member" \
    "  delete                  Delete a KVM instance on a selected peer hypervisor" \
    "  edit                    Edit a VPS' configuration" \
	"  console                 Access serial console for VMs from controller." \
    "  reinstall               Reinstall the OS of a target fleet peer." \
    "  snapshot                Create, delete and restore snapshots" \
    "  backup                  Create, delete and restore backups" \
	"  clone                   Create a clone of the VMs state." \
    "  patch                   Patch a target node or entire fleet." \
    "  migrate                 Migrate Fleet VPS instance to another Fleet hypervisor." \
	"  import                  Migrate an external VPS into Fleet." \
	"  export                  Migrate a Fleet VPS out to an external VPS." \
    "  start                   Start a VPS instance" \
    "  stop                    Stop a VPS instance " \
    "  restart                 Gracefully restart a running VPS instance" \
    "  pause                   Pause a running VPS instance" \
    "  resume                  Resume a paused VPS instance" \
	"  info                    View stats of VM such as storage, RAM and resources utilized." \
    "  view                    View available snapshots" \
	"  list|menu               List All VPS, mapped IPs and their hypervisor peer" \
    "$(tput smul)$(tput bold)Core Command Options$(tput sgr0)$(tput rmul)" \
    "    -n|--name             Instance name" \
    "    -t|--target           Fleet member hypervisor to deploy to" \
    "    -m|--mode             Instance mode, nat or public" \
    "    -i|--image            ISO image to use. Will dynamically locate shorthand names" \
    "    -d|--disk             Size of storage to create" \
    "    -c|--cpu              Amount of vCPU cores to add to the instance" \
    "    -r|--ram              Amount of RAM to add to the instance" \
    "    -p|--ip               Add this flag when adding a public IP" \
    "    -w|--password         Set the password for the oneclick admin user" \
    "    -l|--language         Set the language for Windows installations." \
    "$(tput smul)$(tput bold)Example$(tput sgr0)$(tput rmul)" \
    "    one-click --vps create --target hypervisor1 --name db1 --image ubuntu24 --cpu 1 --ram 1G --disk 6G --mode nat --password <password>" \
    "    one-click --vps snapshot create --target <vm_name> --name <snapshot name>" \
    "    one-click --vps migrate --target <target hypervisor> --name <vm_name>" \
	"    one-click --vps clone --source <vm> --name <copy> [--target <host>] --password <new-password>" \
	"    one-click --vps import" \
	"    one-click --vps export -n <vm_name>" \
    "    one-click --vps reinstall -n <name> -i <image> --password <password> -l <optional language>" \
	"    one-click --vps info <vps_name>" \
	"    one-click --vps patch <vm_name|all>" \
	"    one-click --vps info <vm name>" \
    "────────────────────────────────────────────────────────────────────────────" \
    "  --proxy                 The proxy engine configures HAProxy instances running at the hypervisor layer to safely bridge" \
    "                          public internet requests into your isolated, non-routable WireGuard NAT private fleet." \
    "$(tput smul)$(tput bold)Core Commands$(tput sgr0)$(tput rmul)" \
	"    -l|--list              Show a list of all active proxied routes." \
    "    -t|--target            The name of the source NAT virtual machine." \
    "    -w|--website           The Fully Qualified Domain Name (FQDN) assigned to handle traffic." \
    "    -c|--proto             Traffic schema protocol constraint." \
    "    -s|--source            The actual application port listening inside the destination VM." \
    "    -p|--port              The public port opened up on the hypervisor edge to receive traffic." \
	"    --show <id>	        Inspect existing route" \
    "    --remove <id>	        Remove selected route" \
    "    --edit <id>        	Edit VM, backend port or website" \
    "    --enable/disable <id>	Control individual routes" \
    "    --health	            Check HAProxy and backend TCP connectivity" \
    "    --reconcile	        Detect stale NAT IP mappings and optionally repair" \
    "    --stats	            Read live HAProxy counters when available" \
    "    --logs <id>	        Retrieve attributable HAProxy logs" \
    "    --allow-ip	            Add or remove client IP restrictions" \
	"    --catalog              List the entire catalog for proxied peers and their IDs." \
	"$(tput smul)$(tput bold)Finding Your Proxy ID$(tput sgr0)$(tput rmul)" \
    "    Run: one-click --proxy --catalog" \
    "    The first column lists all proxy IDs across your hypervisors." \
    "    Format: <hypervisor>/<tcp|http|https>/<port|domain>" \
    "$(tput smul)$(tput bold)Example$(tput sgr0)$(tput rmul)" \
    "  Port:  one-click --proxy --target <vm name> --source 22 --port 8822" \
    "  Web: one-click --proxy --target analytics-vm --website dashboard.internal.net --proto http" \
	"  one-click --proxy --list" \
	 "────────────────────────────────────────────────────────────────────────────" \
    "  --vnc|--console             Provides secure, direct out-of-band access to target VMs across your hypervisor fleet." \
    "                              Dynamically bridges interactive text and graphical sessions directly to libvirt/virsh," \
    "                              ensuring full host-level management even if remote SSH or network stacks fail." \
    "$(tput smul)$(tput bold)Core Commands$(tput sgr0)$(tput rmul)" \
    "    --console <vm_name> [host]  Attach a text serial tty console directly via libvirt ('virsh console')." \
    "    --vnc <vm_name> [duration]  Spawn a temporary, token-authenticated WebVNC graphical session (via QEMU/virsh)." \
    "$(tput smul)$(tput bold)Example$(tput sgr0)$(tput rmul)" \
    "  one-click --vnc db1 1200    Expose a 20-minute, IP-restricted WebVNC URL for GUI recovery (default is 10 minutes)." \
    "  one-click --console db1     Connect directly to the virsh serial console across the hypervisor fleet." \
    "────────────────────────────────────────────────────────────────────────────" \
    "  --wireguard               The WireGuard user engine carves an isolated /24 network slice from your internal" \
    "                            mesh backplane, dynamically provisioning secure cryptographic access profiles that allow" \
    "                            external client devices (e.g., Windows) to securely route directly into your private fleet." \
    "$(tput smul)$(tput bold)Core Commands$(tput sgr0)$(tput rmul)" \
    "    add-user                Add new device profiles to the secure mesh." \
    "    delete-user             Delete stale profiles from accessing the mesh" \
    "    view                    View active profiles" ""
exit 0
fi
case "$1" in
  --ssh|--console|--vnc|--permission-repair|site-export|--vps)
    if [[ -z "${2:-}" || $2 == -* ]]; then echo "Missing argument for $1" >&2; exit 2; fi ;;
  --fix-perms) [[ -n "${2:-}" ]] || exit 2; set -- --permission-repair "${@:2}" ;;
esac
if [[ $EUID != 0 && ! $1 =~ ^(-s|--sys-info|sys-info|system-info|system)$ ]]; then
  echo "Run One-Click as root." >&2
  exit 1
fi
# ==== Confirm Package Manager ====
if command -v dnf >/dev/null 2>&1; then
  pkg_mgr="dnf"
elif command -v yum >/dev/null 2>&1; then
  pkg_mgr="yum"
elif command -v zypper >/dev/null 2>&1; then
  pkg_mgr="zypper"
elif command -v apt-get >/dev/null 2>&1; then
  pkg_mgr="apt"
fi
rsync_backup_dir="${base}/backup-tool"
profiles="${rsync_backup_dir}/profiles/"
sysbench_geek="MC4CAQAwBQYDK2VwBCIEIJAIHdsXBmcKLIJKy9fLQwzrXdUa0tE7xl+mDB+Yt7Oe"
log_dir="/var/log/one-click"
log_file="${log_dir}/one-click.log"
log_error_file="${log_dir}/one-click-error.log"
recovery_base="${base}/boot-recovery-tool"
recovery_config="${recovery_base}/structure.conf"
secret_key="${base}/.backup_secret.key"
nic=$(ip route show default | awk '{print $5}')
if [[ -z "$nic" ]]; then
  nic=$(awk '{print $5}' <(ip -6 r s default))
fi
nic=$(echo "$nic" | tr -d '\r' | head -n 1 | xargs)
nic=${nic:-lo}
if ip link show br0 &> /dev/null; then
  if ! grep 'DOWN' <(ip link show br0) &> /dev/null; then
    nic=br0
  fi
fi
sys_ip=$(awk '$1 == "inet" {split($2,arr,"/"); print arr[1]}' <(ip a s "$nic"))
updated="June 2026"
priv1="-----END PRIVATE KEY-----"
service_name="resumable-rsync-$(date +%s)"
service_file="/etc/systemd/system/${service_name}.service"
man_dir="/usr/local/share/man/man1/"
tab_complete="/etc/bash_completion.d/one-click"
tab_complete2="/usr/share/bash-completion/completions/one-click"
one_click_1="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/one-click.1"
cache_dir="/var/cache/one-click"
pub2="/etc/one-click/ocb/ocb.pem"
# ==== Alt Mirror ====
#one_click_1="https://as214354.network/one-click.1"
manpage="${man_dir}one-click.1"
kern="$(uname -r)"
blue="$(tput setaf 4)"
cyan="$(tput setaf 6)"
red="$(tput setaf 1)"
yellow=$(tput setaf 11)
grey="$(tput setaf 8)"
green="$(tput setaf 2)"
warning="$(tput setaf 3)"
orange="$(tput setaf 208)"
magenta=$(tput setaf 5)
lime="$(tput setaf 193)"
bold="$(tput bold)"
reset="$(tput sgr 0)"
ul="$(tput smul)"
ul_reset="$(tput rmul)"
spinner_frames=( '\' '-' '/' '|' )
r1=( '|' '/' '-' '\' )
r2=( '-' '/' '|' '\' )
r3=( '|' '\' '-' '/' )
if [[ -f "$path" ]]; then
 sed -Ei "13 {s/(Updated: )[^=]* /\1${updated} /;s/(Version#: )[^=]* /\1${version} /}" "$path"
fi
# ==== Install Dependancies ====
install_dep() {
  local dep_name check_cmd pkg_name pkg_manager fatal
  dep_name="${1:-}"
  check_cmd="$2"
  pkg_name="${3:-$dep_name}"
  pkg_manager="$4"
  fatal="${5:-false}"
  # ==== Check if dependency is already installed ====
  if eval "$check_cmd" &>/dev/null; then
  #  printf "%-40s ${blue}[OK]${reset}\n" "${blue}[DEPENDANCY CHECK]: ${reset}Checking ${dep_name}"
    return
  fi
  printf "%-40s" "${yellow}[INSTALLING DEP]: ${reset}Installing ${dep_name}"
  for ((i=0;i<7;i++)); do
    printf "."
    sleep 0.3
  done
  # ==== Attempt installation ====
  if command -v apt &> /dev/null; then
    if $pkg_manager -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" -o DPkg::Lock::Timeout=60 install "$pkg_name" < /dev/null &> /dev/null; then
      printf "\r%-40s ${green}[DONE]${reset}\n" "${green}[COMPLETE]: ${reset}Installing ${dep_name}"
    else
      printf "\r%-40s ${red}[FAILED]${reset}\n" "${red}[INCOMPLETE]: ${reset}Installing ${dep_name}"
      [[ "$fatal" == true ]] && return 1
    fi
  else
    if $pkg_manager -y --setopt=install_weak_deps=False install "$pkg_name" < /dev/null &> /dev/null; then
      printf "\r%-40s ${green}[DONE]${reset}\n" "${green}[COMPLETE]: ${reset}Installing ${dep_name}"
    else
      printf "\r%-40s ${red}[FAILED]${reset}\n" "${red}[INCOMPLETE]: ${reset}Installing ${dep_name}"
      [[ "$fatal" == true ]] && return 1
    fi
  fi
}
install_dependancies() {
  for id in "${ids[@]}"; do
    case "$id" in
      debian)
        export DEBIAN_FRONTEND=noninteractive
        pkg_mgr="apt"
        local -a required=(rsync tmux sshpass parted rclone gdisk curl python3-psutil sysstat pv
          whois tree fzf jq tar gzip wget xz-utils auditd cron bash-completion man-db sudo bsdextrautils)
        apt-get -y install "${required[@]}" || { apt-get update && apt-get -y install "${required[@]}"; }
        ;;
      rhel|centos|fedora)
        pkg_mgr="dnf"
        install_dep "epel-release" "rpm -q epel-release" "epel-release" "$pkg_mgr" true
        install_dep "rclone" "type rclone" "rclone" "$pkg_mgr" true
        install_dep "sgdisk" "command -v sgdisk" "gdisk" "$pkg_mgr" true
        install_dep "rsync" "type rsync" "rsync" "$pkg_mgr" true
        install_dep "tmux" "type tmux" "tmux" "$pkg_mgr" true
        install_dep "sshpass" "type sshpass" "sshpass" "$pkg_mgr" true
        install_dep "parted" "type parted" "parted" "$pkg_mgr" true
        install_dep "curl" "type curl" "curl" "$pkg_mgr"
        install_dep "psutil" "python3 -c 'import psutil'" "python3-psutil" "$pkg_mgr"
        install_dep "pv" "type pv" "pv" "$pkg_mgr"
        install_dep "iostat" "type iostat" "sysstat" "$pkg_mgr"
        install_dep "whois" "type whois" "whois" "$pkg_mgr"
        install_dep "tree" "type tree" "tree" "$pkg_mgr"
        install_dep "fzf" "type fzf" "fzf" "$pkg_mgr"
        install_dep "jq" "type jq" "jq" "$pkg_mgr"
		install_dep "tar" "type tar" "tar" "$pkg_mgr"
		install_dep "gzip" "type gzip" "gzip" "$pkg_mgr"
		install_dep "wget" "type wget" "wget" "$pkg_mgr"
		install_dep "xz" "type xz" "xz" "$pkg_mgr"
		install_dep "auditd" "command -v auditctl" "auditd" "$pkg_mgr"
        ;;
      *)
        printf '%s\n' "Unknown OS: $id"
        ;;
    esac
  done
}
# ==== Loader Body ====
bundle_files=(functions.sh wordpress.sh cron.sh scanner.py oc-backup.sh net-recovery.sh sys-info.sh
              boot-recovery.sh os_reinstall.sh ocb.sh rule_engine.sh one-click.1)
bundle_url=https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main
module_valid() {
  [[ -f "$2" && -s "$2" && ! -L "$2" ]]
}
fetch_module() {
  local name=$1 dest=$2 local_dir=$3 action=${4:-setup}
  if [[ -n "$local_dir" && -f "$local_dir/$name" ]]; then
    cp -- "$local_dir/$name" "$dest" || return 1
  elif [[ "$action" != update ]] && module_valid "$name" "$cache_dir/$name"; then
    cp -- "$cache_dir/$name" "$dest" || return 1
  else
    curl -fsSL --connect-timeout 8 --max-time 90 "$bundle_url/$name" -o "$dest" || return 1
  fi
  module_valid "$name" "$dest" || { echo "Missing or empty module: $name" >&2; return 1; }
  if [[ $name == *.sh ]]; then bash -n "$dest" || return 1; fi
  if [[ $name == scanner.py ]] && command -v python3 >/dev/null; then
    python3 -I -c 'import sys; compile(open(sys.argv[1], "rb").read(), "scanner.py", "exec")' "$dest" || return 1
  fi
}
install_bundle() (
  set -e
  umask 022
  mkdir -p "$cache_dir" "$man_dir" /usr/local/bin "$base"
  umask 077
  exec 9>"$base/.install.lock"
  flock -w 90 9
  stage=$(mktemp -d "$base/.release.XXXXXXXX")
  local_dir="" pending="" committed=0
  changed=()
  rollback_bundle() {
    local rc=$? i target
    trap - EXIT
    set +e
    [[ -z $pending ]] || rm -f -- "$pending"
    if (( ! committed )); then
      for ((i=${#changed[@]}-1; i>=0; i--)); do
        target=${changed[i]}
        if [[ -f "$stage/old$i" ]]; then
          cp -p -- "$stage/old$i" "$target" || { echo "Recovery files retained in $stage" >&2; exit 1; }
        else
          rm -f -- "$target"
        fi
      done
      echo "One-Click installation failed. No new release activated." >&2
    fi
    rm -rf -- "$stage"
    exit "$rc"
  }
  trap rollback_bundle EXIT
  trap 'exit 1' INT TERM HUP
  if [[ $1 == update ]]; then
    curl -fsSL --connect-timeout 8 --max-time 90 "$bundle_url/one-click.sh" -o "$stage/one-click"
  else
    cp "$path" "$stage/one-click"
    if [[ $path != /usr/local/bin/one-click && -f ${path%/*}/functions.sh ]]; then local_dir=${path%/*}; fi
  fi
  bash -n "$stage/one-click"
  next_version=$(sed -nE 's/^version="([0-9.]+)"$/\1/p' "$stage/one-click")
  [[ -n $next_version ]] || { echo "Invalid launcher version" >&2; exit 1; }
  if [[ $1 == update && $(printf '%s\n' "$version" "$next_version" | sort -V | head -n1) != "$version" ]]; then
    echo "Refusing a downgrade to $next_version" >&2
    exit 1
  fi
  for name in "${bundle_files[@]}"; do
    fetch_module "$name" "$stage/$name" "$local_dir" "$1"
  done
  if [[ -f /usr/local/bin/one-click ]]; then
    for setting in ENABLE_VPS REQ_BUFFER VNC_WEB_TIMEOUT AUTO_MITIGATION IPv6_ONLY_2_v4 LOG_VIEWER_SESSION; do
      value=$(sed -nE "s/^${setting}=(true|false|[0-9]+)([[:space:]]+.*)?$/\1/p" /usr/local/bin/one-click)
      if [[ $value =~ ^(true|false|[0-9]+)$ ]]; then
        sed -i -E "s/^${setting}=[^[:space:]]+/${setting}=$value/" "$stage/one-click"
      fi
    done
  fi
  sed -e "s/@VERSION@/$next_version/g;s/@DATE@/$(date +%Y-%m-%d)/g" "$stage/one-click.1" >"$stage/manual"
  for name in "${bundle_files[@]}" manual one-click; do
    mode=0755
    case $name in
      manual) target=$manpage; mode=0644 ;;
      one-click) target=/usr/local/bin/one-click ;;
      one-click.1) target="$cache_dir/$name"; mode=0644 ;;
      *) target="$cache_dir/$name" ;;
    esac
    [[ ! -L "$target" && ( ! -e "$target" || -f "$target" ) ]] || exit 1
    if [[ -f $target ]]; then cp -p -- "$target" "$stage/old${#changed[@]}"; fi
    pending=$(mktemp "$target.new.XXXXXXXX")
    install -m "$mode" "$stage/$name" "$pending"
    changed+=("$target")
    mv -fT -- "$pending" "$target"
    pending=""
  done
  committed=1
  echo "Installed One-Click $next_version."
)
load_body() {
  local name=${1##*/} cache_file=$4 temp
  if ! module_valid "$name" "$cache_file"; then
    mkdir -p "$cache_dir"
    temp=$(mktemp "$cache_dir/.module.XXXXXXXX")
    if ! fetch_module "$name" "$temp" "" || ! chmod 755 "$temp" || ! mv -fT "$temp" "$cache_file"; then
      rm -f "$temp"
      echo "Cannot load $name." >&2
      exit 1
    fi
  fi
  if [[ "$name" == *.sh ]]; then
    set --
    source "$cache_file"
  fi
}
case "$1" in
  update-y|--update|update)
    if [[ $1 != update-y ]]; then
      read -rp "Update One-Click from the release repository? [y/N] " answer
      [[ ${answer,,} =~ ^(y|yes)$ ]] || exit 0
    fi
    install_bundle update
    exec /usr/local/bin/one-click setup
    ;;
  setup)
    if [[ $path != /usr/local/bin/one-click ]]; then
      install_bundle setup
      exec /usr/local/bin/one-click setup
    fi
    mkdir -p "$base"
    for name in "${bundle_files[@]}"; do
      if ! module_valid "$name" "$cache_dir/$name" || [[ ! -s $manpage ]]; then
        install_bundle setup
        break
      fi
    done
    ;;
esac
capture_service_inventory() {
  local dest=$1 tmp attempt
  tmp=$(mktemp "$dest.XXXXXXXX") || return 1
  for attempt in 1 2 3; do
    if systemctl list-unit-files > "$tmp" && [[ -s $tmp ]]; then
      mv -f -- "$tmp" "$dest" && return 0
      break
    fi
    sleep 2
  done
  rm -f -- "$tmp"
  echo "Failed to record services" >&2
  return 1
}
if [[ "$1" == setup && ! -f "$base/state/.complete" && ! -s "$base/state/packages.state" ]]; then
  preinstall_state=$(mktemp -d "$base/.state.XXXXXXXX")
  if [[ "$pkg_mgr" == "apt" ]]; then
    dpkg-query -W > "$preinstall_state/packages.state"
  else
    rpm -qa > "$preinstall_state/packages.state"
  fi
  if [[ -d /etc/nginx ]]; then
    find /etc/nginx -type f -print0 \
      | sort -z \
      | xargs -0 sha256sum \
    > "$preinstall_state/nginx.state"
  elif [[ -d /etc/apache2 ]]; then
    find /etc/apache2 -type f -print0 \
      | sort -z \
      | xargs -0 sha256sum \
    > "$preinstall_state/apache2.state"
  elif [[ -d /etc/httpd ]]; then
    find /etc/httpd -type f -print0 \
      | sort -z \
      | xargs -0 sha256sum \
    > "$preinstall_state/httpd.state"
  fi
  capture_service_inventory "$preinstall_state/services.state" || { rm -rf -- "$preinstall_state"; exit 1; }
  ls -1 /etc/systemd/system > "$preinstall_state/systemd_paths.state"
  getent passwd > "$preinstall_state/users.state"
  getent group > "$preinstall_state/groups.state"
  command -v crontab >/dev/null && crontab -l > "$preinstall_state/cron.state" || true
  if command -v iptables &> /dev/null; then
    iptables-save > "$preinstall_state/iptables.state"
  fi
  if command -v nft &> /dev/null; then
    nft list ruleset > "$preinstall_state/nft.state"
  fi

  mkdir -p "$base/state"
  cp -a "$preinstall_state/." "$base/state/"
  rm -rf -- "$preinstall_state"
  touch "$base/state/.complete"
elif [[ $1 == setup && ! -s $base/state/services.state ]]; then
  echo "Recovering missing service inventory from current services." >&2
  capture_service_inventory "$base/state/services.state" || exit 1
  date -u +%FT%TZ > "$base/state/services.recovered"
fi
mkdir -p "$log_dir"
if [[ $pkg_mgr == apt && ( ! -f $deps_ok || ( $1 == setup && ! -e $base/.core-deps-2 ) ) ]]; then
  install_dependancies
  mkdir -p "$base"
  touch "$deps_ok" "$base/.core-deps-2"
fi
# ==== Load Without Calling ====
# ==== Functions ====
func_url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/functions.sh"
backup_func_url=""
# ==== Alt Mirror ====
#backup_func_url="https://as214354.network/functions.sh"
func_cache_file="${cache_dir:-}/functions.sh"
load_body "$func_url" "$backup_func_url" "$cache_dir" "$func_cache_file"
if [[ $(declare -f _ocb_start_worker 2>/dev/null || :) == *'expected_hash='* ]]; then
  _ocb_start_worker() (
    set -o pipefail
    local gb_version=$1 id=$2 file ack log pid rc deadline
    local dir=/etc/one-click/ocb/benchmarks launcher=/usr/local/bin/one-click cache=/var/cache/one-click
    [[ "$id" =~ ^[a-f0-9]{32}$ && "$gb_version" =~ ^[567]$ ]] || return 2
    if [[ ! -e "$launcher" && ! -L "$launcher" ]]; then
      printf 'OCB_NOT_INSTALLED %s\n' "$id"
      return 78
    fi
    _ocb_owned_path "$launcher" && [[ -x "$launcher" && -f "$launcher" ]] &&
      _ocb_owned_path "$cache" ||
      { echo "Check the One-Click launcher and cache permissions." >&2; return 1; }
    for file in functions.sh wordpress.sh scanner.py cron.sh ocb.sh; do
      [[ -f "$cache/$file" && -s "$cache/$file" ]] && _ocb_owned_path "$cache/$file" ||
        { echo "Invalid $file. Repair the installed release before running a benchmark." >&2; return 1; }
    done
    umask 077
    for file in /etc/one-click /etc/one-click/ocb "$dir" /var/log/one-click; do
      [[ -d "$file" ]] || mkdir -- "$file" || return 1
      _ocb_owned_path "$file" || { echo "Unsafe benchmark directory $file." >&2; return 1; }
    done
    for file in "$dir/dispatch.lock" "$dir/job.lock"; do
      [[ ! -L "$file" && ( ! -e "$file" || -f "$file" ) ]] || return 1
      if [[ -e "$file" ]]; then _ocb_owned_path "$file" || return 1; fi
    done
    exec 7>>"$dir/dispatch.lock" || return 1
    flock -n 7 || return 75
    flock -n "$dir/job.lock" true || return 75
    ack="$dir/.ack-$id"
    [[ ! -e "$ack" && ! -L "$ack" ]] || return 1
    log=$(mktemp "/var/log/one-click/bench-$id.XXXXXXXX") || return 1
    nohup env TERM=xterm-256color DEBIAN_FRONTEND=noninteractive OCB_DISPATCH_ID="$id" \
      "$launcher" fl "$gb_version" 7>&- </dev/null >>"$log" 2>&1 &
    pid=$!
    deadline=$((SECONDS + 120))
    while (( SECONDS < deadline )); do
      if [[ -f "$ack" && ! -L "$ack" && "$(<"$ack")" == "$id" ]]; then
        rm -f -- "$ack" || return 1
        if [[ -f "$dir/job.state" && "$(<"$dir/job.state")" =~ ^(RUNNING|COMPLETE)$ ]]; then
          printf 'OCB_ACCEPTED %s\n' "$id"
          return 0
        fi
        echo "Benchmark failed at startup. See $log." >&2
        return 1
      fi
      if ! kill -0 "$pid" 2>/dev/null; then
        rc=0
        wait "$pid" || rc=$?
        echo "Worker exited before acknowledgement (status $rc). See $log." >&2
        if (( rc == 75 )); then return 75; fi
        return 1
      fi
      sleep 1
    done
    kill -TERM "$pid" 2>/dev/null || true
    echo "Benchmark startup timed out. See $log." >&2
    return 1
  )
fi
# ==== Guard ====
scanner_url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/wordpress.sh"
backup_scanner_url=""
# ==== Alt Mirror ====
#backup_scanner_url="https://as214354.network/wordpress.sh"
scanner_cache_file="${cache_dir:-}/wordpress.sh"
load_body "$scanner_url" "$backup_scanner_url" "$cache_dir" "$scanner_cache_file"
# ==== IDS Scanner ====
scanner_url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/scanner.py"
backup_scanner_url=""
# ==== Alt Mirror ====
#backup_scanner_url="https://as214354.network/scanner.py"
scanner_cache_file="${cache_dir:-}/scanner.py"
load_body "$scanner_url" "$backup_scanner_url" "$cache_dir" "$scanner_cache_file"
# ==== Cron Logic ====
cron_url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/cron.sh"
backup_cron_url=""
# ==== Alt Mirror ====
#backup_cron_url="https://as214354.network/cron.sh"
cron_cache_file="${cache_dir}/cron.sh"
load_body "$cron_url" "$backup_cron_url" "$cache_dir" "$cron_cache_file"
# ==== OCB ====
if [[ ! -f "$pub2" ]]; then
  mkdir -p /etc/one-click/ocb
  ( umask 077; set -C; printf '%s\n' "$pub1" "$sysbench_geek" "$priv1" > "$pub2" ) || [[ -s "$pub2" ]]
fi
check_for_updates() {
  local version_check current_version
  current_version="$version"
  version_check="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/one-click.sh"
  remote_version=$(sed -En '/\<version="([0-9.]+)"/s//\1/p' <(curl -sL --connect-timeout 2 --max-time 4 "$version_check") | head -1)
  if [[ -z "$remote_version" ]]; then
    error "Could not detect master version"
    return
  fi
  if [[ "$(printf '%s\n%s' "$current_version" "$remote_version" | sort -V | head -n1)" = "$current_version" ]] && [[ "$current_version" != "$remote_version" ]]; then
    printf "${yellow}%s${reset}\n" \
      "                  ╔══════════════════════════════════════════════════════════════════╗" \
      "                  ║ [UPDATE] A newer version ($remote_version) is available!                   ║" \
      "                  ║ Run 'one-click update' to get the latest features.               ║" \
      "                  ╚══════════════════════════════════════════════════════════════════╝" " "
  fi
}
if [[ -t 0 && -t 1 && $1 != setup ]]; then check_for_updates; fi
if [[ ! -f "/etc/one-click/backup/guard/system_baseline.json" ]]; then
  printf "${yellow}%s${reset}\n" \
    "                  ╔══════════════════════════════════════════════════════════════════╗" \
    "                  ║ ${red}[${yellow}SECURITY${red}]${blue} Your IDS Scanner has not been initialized.            ${yellow}║" \
    "                  ║ ${blue}Run $(tput setaf 63)one-click engine 'audit scan --init'${blue} to enable.${yellow}              ║" \
    "                  ╚══════════════════════════════════════════════════════════════════╝"
fi
if [[ ! -f "$deps_ok" ]]; then
  install_dependancies
  mkdir -p "$base"
  touch "$deps_ok"
fi
# ==== End Of Dependancies ==== #
# ==== Load Source Body ====
warn() {
  printf "${yellow}[WARN]:$reset %s\n" "$@" >&2;
  _log_write "${yellow}[WARN]$reset $*" >&2;
}
# ==== None Essential Modules ====
# ==== Network Repair ====
load_net_repair() {
  local url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/net-recovery.sh"
  local backup_url=""
  # ==== Alt Mirror ====
  #local bacup_url="https://as214354.network/net-recovery.sh"
  local cache_file="${cache_dir}/net-recovery.sh"
  collect_sysinfo local-only
  load_body "$url" "$backup_url" "$cache_dir" "$cache_file"
}
# ==== System Information ====
load_system() {
  local url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/sys-info.sh"
  local backup_url=""
  # ==== Alt Mirror ====
  #local bacup_url="https://as214354.network/sys-info.sh"
  local cache_file="${cache_dir}/sys-info.sh"
  collect_sysinfo
  load_body "$url" "$backup_url" "$cache_dir" "$cache_file"
}
load_wordpress() {
  local url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/wordpress.sh"
  local backup_url=""
  # ==== Alt Mirror ====
  #local bacup_url="https://as214354.network/wordpress.sh"
  local cache_file="${cache_dir}/wordpress.sh"
  collect_sysinfo local-only
  load_body "$url" "$backup_url" "$cache_dir" "$cache_file"
}
# ==== Boot Recovery ====
load_recovery() {
  local url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/boot-recovery.sh"
  local backup_url=""
  # ==== Alt Mirror ====
  #local bacup_url="https://as214354.network/boot-recovery.sh"
  local cache_file="${cache_dir}/boot-recovery.sh"
  collect_sysinfo local-only
  load_body "$url" "$backup_url" "$cache_dir" "$cache_file"
}
# ==== OS Reinstall ====
load_reinstall() {
  local url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/os_reinstall.sh"
  local backup_url=""
  # ==== Alt Mirror ====
  #local bacup_url="https://as214354.network/os_reinstall.sh"
  local cache_file="${cache_dir}/os_reinstall.sh"
  collect_sysinfo
  load_body "$url" "$backup_url" "$cache_dir" "$cache_file"
}
# ==== One-Click Backup ====
load_backup() {
  local url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/oc-backup.sh"
  local backup_url=""
  # ==== Alt Mirror ====
  #local bacup_url="https://as214354.network/oc-backup.sh"
  local cache_file="${cache_dir}/oc-backup.sh"
  collect_sysinfo local-only
  load_body "$url" "$backup_url" "$cache_dir" "$cache_file"
}
# ==== One-Click Bench ====
load_ocb() {
  local url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/ocb.sh"
  local backup_url=""
  # ==== Alt Mirror ====
  #local bacup_url="https://as214354.network/ocb.sh"
  local cache_file="${cache_dir}/ocb.sh"
  collect_sysinfo
  load_body "$url" "$backup_url" "$cache_dir" "$cache_file"
}
# ==== One-Click Rule Engine ====
load_rule_engine() {
  local url="https://raw.githubusercontent.com/SiteHUB-NG/One-Click/main/rule_engine.sh"
  local backup_url=""
  # ==== Alt Mirror ====
  #local bacup_url="https://as214354.network/rule_engine.sh"
  local cache_file="${cache_dir}/rule_engine.sh"
  collect_sysinfo local-only
  load_body "$url" "$backup_url" "$cache_dir" "$cache_file"
}
#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#-#
# ==== System Info Dashboard - Skip TMUX and root checks ====
if [[ "${1:-}" == "-s" || "${1:-}" == "--sys-info" || "${1:-}" == "sys-info" || "${1:-}" == "system-info" || "${1:-}" == "system" ]]; then
  load_system
  sys_info
  exit 0
fi
load_pv_drain() {
  [[ ! -t 0 ]] || { echo "Pipe a stream to --pv-drain." >&2; return 2; }
  pv >/dev/null
}
profile_arg=""
for arg in "$@"; do
  case "$arg" in
    -x|-y|-z) flag="$arg"                    ;;
    --non-interactive) non_interactive=1     ;;
    --backup-dest=*) backup_dest="${arg#*=}" ;;
    --profile=*) profile_arg="${arg#*=}"     ;;
  esac
done
# ==== Firewall Rule Engine - Skip TMUX ====
if [[ "${1:-}" == "rule-engine" || "${1:-}" == "engine" || "${1:-}" == "firewall" ]]; then
  if [[ -z "${2:-}" ]]; then
    printf '%s\n' \
    "${red}╔════════════════════════════════════════════════════════╗${reset}" \
    "${red}║${reset} ${cyan}Usage:${reset} one-click engine 'allow all from 1.2.3.4'       ${red}║${reset}" \
    "${red}║${reset}        one-click engine 'enable icmp and allow nginx'  ${red}║${reset}" \
    "${red}╚════════════════════════════════════════════════════════╝${reset}"
    exit 1
  fi
  load_rule_engine
  rule_engine "${@:2}"
  exit $?
fi
# ==== MAIN MENU ====
one_click_menu() {
  local rule int out dns_time retrans rx_error rx_dropped tx_error tx_dropped next_hop gw dev config_net choice
  skip_check=0
  out=$(ip -s link show "$nic" 2>/dev/null)
  isp=$(curl -s http://ip-api.com/line?fields=isp,org,as,query)
  dns_time=$(awk '/Query time/{print $4}' <(dig google.com 2>/dev/null) || echo "0")
  if command -v netstat &> /dev/null; then
    retrans=$(awk '/segments retransmitted/{print $1}' <(netstat -s))
  elif command -v nstat &> /dev/null; then
    retrans=$(awk 'NR==2 {print $2}' <(nstat -az TcpRetransSegs 2>/dev/null))
  fi
  gw=$(awk '/default/{print $3}' <(ip r))
  dev=$(awk '/default/{print $5}' <(ip r))
  gw6=$(awk '/default/{print $3}' <(ip -6 r 2>/dev/null))
  dev6=$(awk '/default/{print $5}' <(ip -6 r 2>/dev/null))
  next_6_hop=$(awk -v gw="$gw6" '$0 ~ gw {print $1 " [" $3 "]"}' <(ip neighbor show dev "$dev6" 2>/dev/null) | head -n 1)
  next_hop=$(awk -v gw="$gw" '$0 ~ gw {print $1 " [" $3 "]"}' <(ip neighbor show dev "$dev" 2>/dev/null))
  rx_error=$(awk '/RX:/{getline; print $3}' <<< "$out")
  rx_dropped=$(awk '/RX/{getline; print $4}' <<< "$out")
  tx_dropped=$(awk '/TX/{getline; print $4}' <<< "$out")
  tx_error=$(awk '/TX:/{getline; print $3}' <<< "$out")
  int=$(ip route get 8.8.8.8 2>/dev/null | awk '{print $5; exit}')
  while true; do
    printf "${blue}┌────┬───────────────────────────────────┬──────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-43s │ %-46s │${reset}\n" "${magenta}#${blue}" "${yellow}SYSTEM CONTROL PLATFORM MAIN MENU${blue}" "${yellow}ROUTING DOMAIN${blue}"
    printf "${blue}├────┼───────────────────────────────────┼──────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-43s │ %-46s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}System Utilities${blue}"      "${blue}System tools, OCB, Cron, Logs${blue}" \
      "${magenta}2${blue}"  "${blue}Security${blue}"              "${blue}Rule Engine, IDS, Audit${blue}" \
      "${magenta}3${blue}"  "${blue}Web & Applications${blue}"    "${blue}DB Manager, WordPress, SSL, DNS${blue}" \
      "${magenta}4${blue}"  "${blue}Fleet Infrastructure${blue}"  "${blue}Hypervisors, Proxies, HA, Snapshots${blue}" \
      "${magenta}5${blue}"  "${blue}Network Manager${blue}"       "${blue}Sys-stat, network recovery${blue}"
    printf "${blue}├────┼───────────────────────────────────┼──────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-43s │ %-46s │${reset}\n" \
      "${magenta}97${blue}" "${blue}How To Use${blue}"            "${blue}man one-click${blue}" \
      "${magenta}98${blue}" "${blue}Update One-Click${blue}"      "${blue}one-click update${blue}" \
      "${magenta}99${blue}" "${blue}Uninstall One-Click${blue}"   "${blue}one-click uninstall${blue}" \
      "${red}0${blue}"      "${blue}Exit Menu${blue}"             "${red}exit${blue}"
    printf "${blue}└────┴───────────────────────────────────┴──────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Enter option ${magenta}number${reset}: " choice
    case "$choice" in
      1) show_core_menu        ;;
      2) show_security_menu    ;;
      3) show_web_menu         ;;
      4) show_fleet_menu       ;;
      5) show_network_menu     ;;
      97) man one-click        ;;
      98) one-click update     ;;
      99) one-click uninstall  ;;
      0) break                 ;;
      *) echo "Invalid option" ;;
    esac
    echo
  done
}
show_network_menu() {
  while true; do
    printf "${blue}┌────┬───────────────────────────────┬──────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" "${magenta}#${blue}" "${yellow}NETWORK UTILITIES${blue}" "${yellow}COMMAND${blue}"
    printf "${blue}├────┼───────────────────────────────┼──────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}Network Status${blue}"          "${blue}N/A${blue}" \
      "${magenta}2${blue}"  "${blue}Network Recovery${blue}"        "${blue}one-click net-repair${blue}" \
      "${magenta}3${blue}"  "${blue}DNS Management${blue}"          "${blue}one-click --dns${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"           "${blue}return${blue}"
    printf "${blue}└────┴───────────────────────────────┴──────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select core utility: " sub_ch
    case "$sub_ch" in
      1) load_net_repair && health_check menu ;;
      2) one-click net-repair                 ;;
      3) one-click --dns                      ;;
      0) break                                ;;
      *) echo "Invalid option"                ;;
    esac
  done
}
show_core_menu() {
  while true; do
    printf "${blue}┌────┬───────────────────────────────┬──────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" "${magenta}#${blue}" "${yellow}CORE UTILITIES${blue}" "${yellow}COMMAND${blue}"
    printf "${blue}├────┼───────────────────────────────┼──────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}System Information${blue}"          "${blue}one-click system${blue}" \
      "${magenta}2${blue}"  "${blue}OCB - Benchmark Node${blue}"        "${blue}one-click bench${blue}" \
      "${magenta}3${blue}"  "${blue}Log Browser${blue}"                 "${blue}one-click logs${blue}" \
      "${magenta}4${blue}"  "${blue}Cron Manager${blue}"                "${blue}one-click cron${blue}" \
      "${magenta}5${blue}"  "${blue}Backups Manager${blue}"             "${blue}one-click backup${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"           "${blue}return${blue}"
    printf "${blue}└────┴───────────────────────────────┴──────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select core utility: " sub_ch
    case "$sub_ch" in
      1) one-click system      ;;
      2) one-click bench       ;;
      3) one-click logs        ;;
      4) one-click cron        ;;
      5) one-click backup      ;;
      0) break                 ;;
      *) echo "Invalid option" ;;
    esac
  done
}
show_security_menu() {
  local rule drop_ip
  while true; do
    printf "${blue}┌────┬───────────────────────────────┬──────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" "${magenta}#${blue}" "${yellow}SECURITY & FIREWALL${blue}" "${yellow}COMMAND${blue}"
    printf "${blue}├────┼───────────────────────────────┼──────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}Rule Engine Dry Run${blue}"          "${blue}one-click engine --dry-run${blue}" \
      "${magenta}2${blue}"  "${blue}Commit Firewall Rule${blue}"         "${blue}one-click engine${blue}" \
      "${magenta}3${blue}"  "${blue}View Server Security Audit${blue}"   "${blue}one-click engine audit${blue}" \
      "${magenta}4${blue}"  "${blue}Run Security (IDS) Scan${blue}"      "${blue}one-click engine 'audit scan'${blue}" \
      "${magenta}5${blue}"  "${blue}View Firewall Ban List${blue}"       "${blue}one-click engine 'audit banlist'${blue}" \
      "${magenta}6${blue}"  "${blue}View DROP History${blue}"            "${blue}one-click engine 'audit history'${blue}" \
      "${magenta}7${blue}"  "${blue}Drop Offending IP${blue}"           "${blue}one-click engine 'audit drop <ID>'${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"           "${blue}return${blue}"
    printf "${blue}└────┴───────────────────────────────┴──────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select security utility: " sub_ch
    case "$sub_ch" in
      1)
        read -rp "${cyan}[USER]:${reset} Enter rule target description (e.g., drop ssh): " rule
        one-click engine --dry-run "${rule,,}" -y;;
      2)
        read -rp "${cyan}[USER]:${reset} Enter a firewall rule description (e.g., allow nginx from 1.2.3.4): " rule
        one-click engine "${rule,,}"      ;;
      3) one-click engine audit           ;;
      4) one-click engine 'audit scan'    ;;
      5) one-click engine 'audit banlist' ;;
      6) one-click engine 'audit history' ;;
      7)
        one-click engine 'audit ssh'
        read -rp "${cyan}[USER]:${reset} Enter ID of target IP to drop: " drop_ip
        if [[ "$drop_ip" =~ ^[0-9]+$ ]]; then
          one-click engine "audit drop $drop_ip"
        else
          echo "Invalid ID format."
        fi                     ;;
      0) break                 ;;
      *) echo "Invalid option" ;;
    esac
  done
}
show_web_menu() {
  while true; do
    printf "${blue}┌────┬───────────────────────────────┬──────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" "${magenta}#${blue}" "${yellow}WEB, DB & APPLICATIONS ${blue}" "${yellow}PURPOSE${blue}"
    printf "${blue}├────┼───────────────────────────────┼──────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}WordPress${blue}"             "${blue}Manage Wordpress Sites${blue}" \
      "${magenta}2${blue}"  "${blue}Static Sites${blue}"          "${blue}Manage Static Sites${blue}" \
      "${magenta}3${blue}"  "${blue}NextCloud${blue}"             "${blue}Manage NextCloud Installs${blue}" \
      "${magenta}4${blue}"  "${blue}NodeJS${blue}"                "${blue}Manage NodeJS Installations${blue}" \
      "${magenta}5${blue}"  "${blue}DB Manager${blue}"            "${blue}Manage DB and UI${blue}" \
      "${magenta}6${blue}"  "${blue}PHP Manager${blue}"           "${blue}Manage PHP Pools and Isolation${blue}" \
      "${magenta}7${blue}"  "${blue}Issue SSL Certificate${blue}" "${blue}Issue Let'sEncrypt SSL${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"     "${blue}return${blue}"
    printf "${blue}└────┴───────────────────────────────┴──────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select application utility: " sub_ch
    case "$sub_ch" in
      1) show_wordpress_menu   ;;
      2) show_static_menu      ;;
      3) show_nextcloud_menu   ;;
      4) show_nodejs_menu      ;;
      5) one-click --db-admin  ;;
      6) one-click --php       ;;
      7) one-click --ssl       ;;
      0) break                 ;;
      *) echo "Invalid option" ;;
    esac
  done
}
show_wordpress_menu() {
  while true; do
    printf "${blue}┌────┬───────────────────────────────┬──────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" "${magenta}#${blue}" "${yellow}WEB & APPLICATION SPACE${blue}" "${yellow}COMMAND${blue}"
    printf "${blue}├────┼───────────────────────────────┼──────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}WordPress Installer${blue}"          "${blue}one-click --wp-create${blue}" \
      "${magenta}2${blue}"  "${blue}WordPress Admin Panel${blue}"        "${blue}one-click --wp-admin${blue}" \
      "${magenta}3${blue}"  "${blue}WordPress Core Manager${blue}"       "${blue}one-click --wp${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"           "${blue}return${blue}"
    printf "${blue}└────┴───────────────────────────────┴──────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select application utility: " sub_ch
    case "$sub_ch" in
      1) one-click --wp-create  ;;
      2) one-click --wp-admin   ;;
      3) one-click --wp         ;;
      0) break                  ;;
      *) echo "Invalid option"  ;;
    esac
  done
}
show_static_menu() {
  while true; do
    printf "${blue}┌────┬───────────────────────────────┬──────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" "${magenta}#${blue}" "${yellow}WEB & APPLICATION SPACE${blue}" "${yellow}COMMAND${blue}"
    printf "${blue}├────┼───────────────────────────────┼──────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}Static Web Installer${blue}"         "${blue}one-click --web-create${blue}" \
      "${magenta}2${blue}"  "${blue}Static Web Admin${blue}"             "${blue}one-click --web-admin${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"           "${blue}return${blue}"
    printf "${blue}└────┴───────────────────────────────┴──────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select application utility: " sub_ch
    case "$sub_ch" in
      1) one-click --web-create ;;
      2) one-click --web-admin  ;;
      0) break                  ;;
      *) echo "Invalid option"  ;;
    esac
  done
}
show_nextcloud_menu() {
  while true; do
    printf "${blue}┌────┬───────────────────────────────┬──────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" "${magenta}#${blue}" "${yellow}WEB & APPLICATION SPACE${blue}" "${yellow}COMMAND${blue}"
    printf "${blue}├────┼───────────────────────────────┼──────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}NextCloud Installer${blue}"         "${blue}one-click --nextcloud-create${blue}" \
      "${magenta}2${blue}"  "${blue}Nextcloud Admin${blue}"             "${blue}one-click --nextcloud-admin${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"           "${blue}return${blue}"
    printf "${blue}└────┴───────────────────────────────┴──────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select application utility: " sub_ch
    case "$sub_ch" in
      1) one-click --nextcloud-create ;;
      2) one-click --nextcloud-admin  ;;
      0) break                        ;;
      *) echo "Invalid option"        ;;
    esac
  done
}
show_nodejs_menu() {
  while true; do
    printf "${blue}┌────┬───────────────────────────────┬──────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" "${magenta}#${blue}" "${yellow}WEB & APPLICATION SPACE${blue}" "${yellow}COMMAND${blue}"
    printf "${blue}├────┼───────────────────────────────┼──────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-39s │ %-46s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}NodeJS Installer${blue}"         "${blue}one-click --nodejs-create${blue}" \
      "${magenta}2${blue}"  "${blue}NodeJS Admin${blue}"             "${blue}one-click --nodejs-admin${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"        "${blue}return${blue}"
    printf "${blue}└────┴───────────────────────────────┴──────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select application utility: " sub_ch
    case "$sub_ch" in
      1) one-click --nodejs-create ;;
      2) one-click --nodejs-admin  ;;
      0) break                     ;;
      *) echo "Invalid option"     ;;
    esac
  done
}
show_fleet_menu() {
  local target name proto src p_port action
  while true; do
    printf "${blue}┌────┬────────────────────────────────┬───────────────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-40s │ %-55s │${reset}\n" "${magenta}#${blue}" "${yellow}FLEET REPLICATED CLUSTER PLANE${blue}" "${yellow}ORCHESTRATION HOOKS${blue}"
    printf "${blue}├────┼────────────────────────────────┼───────────────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-40s │ %-55s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}List Fleet Members${blue}"          "${blue}one-click fleet list${blue}" \
      "${magenta}2${blue}"  "${blue}Basic Fleet Management${blue}"      "${blue}one-click --vps patch <all|node>${blue}" \
      "${magenta}3${blue}"  "${blue}VPS Cluster Management${blue}"      "${blue}one-click --vps stop -n <target>${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"           "${blue}return${blue}"
    printf "${blue}└────┴────────────────────────────────┴───────────────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select cluster control utility: " sub_ch
    case "$sub_ch" in
      1) one-click fleet list  ;;
      2) fleet_manager_menu    ;;
      3) vps_manager_menu      ;;
      0) break                 ;;
      *) echo "Invalid option" ;;
    esac
  done
}
fleet_manager_menu() {
  local target name proto src p_port action peer_to_exclude exclude_peer gb_version
  while true; do
    printf "${blue}┌────┬────────────────────────────────────────┬───────────────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-48s │ %-55s │${reset}\n" "${magenta}#${blue}" "${yellow}FLEET REPLICATED CLUSTER PLANE${blue}" "${yellow}ORCHESTRATION HOOKS${blue}"
    printf "${blue}├────┼────────────────────────────────────────┼───────────────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-48s │ %-55s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}Run Fleet Wide Benchmark${blue}"           "${blue}one-click fleet bench <ver>${blue}" \
      "${magenta}2${blue}"  "${blue}View summary of all benchmarks run${blue}" "${blue}one-click fleet bench --summary${blue}" \
      "${magenta}3${blue}"  "${blue}Track benchmark status${blue}"             "${blue}one-click fleet status${blue}" \
	  "${magenta}4${blue}"  "${blue}Verify Fleet members connectivity${blue}"  "${blue}one-click fleet verify${blue}" \
	  "${magenta}5${blue}"  "${blue}View system stats of peer members${blue}"  "${blue}one-click fleet audit${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"           "${blue}return${blue}"
    printf "${blue}└────┴────────────────────────────────────────┴───────────────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select cluster control utility: " sub_ch
    case "$sub_ch" in
      1)
	    peer_to_exclude=""
        read -rp "${cyan}[USER]${reset} Would you like to exclude a peer from the benchmark (y|n): " exclude_peer
		if [[ "${exclude_peer,,}" =~ ^(y|yes)$ ]]; then
		  read -rp "${cyan}[USER]${reset} Please enter the virtual machine name(s) to exclude seperated by a comma: " peer_to_exclude
		fi
		read -rp "${cyan}[USER]${reset} What version of Geekbench do you want to run (5|6|7): " gb_version
		fleet_bench "$gb_version" "${peer_to_exclude:-}"
		;;
      2) geekbench_results     ;;
      3) fleet_status          ;;
	  4) fleet_verify          ;;
	  5) fleet_audit           ;;
      0) break                 ;;
      *) echo "Invalid option" ;;
    esac
  done
}
vps_manager_menu() {
  local target name proto src p_port choice vm_vnc_name vm_console_name clone_source clone_name clone_target clone_password
  while true; do
    printf "${blue}┌────┬────────────────────────────────┬───────────────────────────────────────────────┐${reset}\n"
    printf "${blue}│ %-12s │ %-40s │ %-55s │${reset}\n" "${magenta}#${blue}" "${yellow}FLEET REPLICATED CLUSTER PLANE${blue}" "${yellow}ORCHESTRATION HOOKS${blue}"
    printf "${blue}├────┼────────────────────────────────┼───────────────────────────────────────────────┤${reset}\n"
    printf "${blue}│ %-12s │ %-40s │ %-55s │${reset}\n" \
      "${magenta}1${blue}"  "${blue}Start VM Instance${blue}"              "${blue}one-click --vps start --name <vm>${blue}" \
      "${magenta}2${blue}"  "${blue}Stop VM Instance${blue}"               "${blue}one-click --vps stop --name <vm>${blue}" \
      "${magenta}3${blue}"  "${blue}Cluster Node Patch${blue}"             "${blue}one-click --vps patch <all|vm_name> -f${blue}" \
      "${magenta}4${blue}"  "${blue}NAT DNS Forwarder${blue}"              "${blue}one-click --proxy --target <vm> ...${blue}" \
      "${magenta}5${blue}"  "${blue}Snapshot Manager${blue}"               "${blue}one-click --vps snapshot ...${blue}" \
      "${magenta}6${blue}"  "${blue}View Available Snapshots${blue}"       "${blue}one-click --vps view${blue}" \
      "${magenta}7${blue}"  "${blue}Create Browser VNC Session${blue}"     "${blue}one-click --vnc <vm_name>${blue}" \
      "${magenta}8${blue}"  "${blue}Access Virsh Console Session${blue}"   "${blue}one-click --console <vm_name>${blue}" \
      "${magenta}9${blue}"  "${blue}Import External VPS Into Fleet${blue}" "${blue}one-click --vps import${blue}" \
      "${magenta}10${blue}" "${blue}Export Fleet VPS To External VPS${blue}" "${blue}one-click --vps export --name <vm>${blue}" \
      "${magenta}11${blue}" "${blue}Restart VM Instance${blue}" "${blue}one-click --vps restart --name <vm>${blue}" \
      "${magenta}12${blue}" "${blue}Pause VM Instance${blue}" "${blue}one-click --vps pause --name <vm>${blue}" \
      "${magenta}13${blue}" "${blue}Resume VM Instance${blue}" "${blue}one-click --vps resume --name <vm>${blue}" \
      "${magenta}14${blue}" "${blue}Clone shut-down NAT VPS${blue}" "${blue}one-click --vps clone --source <vm> --name <copy>${blue}" \
      "${magenta}0${blue}"  "${blue}Back to Main Menu${blue}"              "${blue}return${blue}"
    printf "${blue}└────┴────────────────────────────────┴───────────────────────────────────────────────┘${reset}\n"
    read -rp "${cyan}[USER]:${reset} Select cluster control utility: " sub_ch
    case "$sub_ch" in
      1)
        read -rp "${cyan}[USER]:${reset} Enter VM name to boot: " target
        [[ -n "$target" ]] && one-click --vps start --name "$target"
        ;;
      2)
        read -rp "${cyan}[USER]:${reset} Enter VM name to halt: " target
        [[ -n "$target" ]] && one-click --vps stop --name "$target"
        ;;
      11)
        read -rp "${cyan}[USER]:${reset} Enter VM name to restart: " target
        [[ -n "$target" ]] && one-click --vps restart --name "$target"
        ;;
      12)
        read -rp "${cyan}[USER]:${reset} Enter VM name to pause: " target
        [[ -n "$target" ]] && one-click --vps pause --name "$target"
        ;;
      13)
        read -rp "${cyan}[USER]:${reset} Enter VM name to resume: " target
        [[ -n "$target" ]] && one-click --vps resume --name "$target"
        ;;
      14)
        read -rp "${cyan}[USER]:${reset} Shut-down source VM: " clone_source
        read -rp "${cyan}[USER]:${reset} New clone VM name: " clone_name
        read -rp "${cyan}[USER]:${reset} Destination hypervisor (blank = source host): " clone_target
        read -rsp "${cyan}[USER]:${reset} New administrator password: " clone_password
        printf '\n'
        if [[ -n "$clone_source" && -n "$clone_name" && -n "$clone_password" ]]; then
          one-click --vps clone --source "$clone_source" --name "$clone_name" --target "${clone_target:-$(jq -r --arg n "$clone_source" '.[] | select(.name == $n) | .host' /etc/one-click/virtualization/inventory.json)}" --password "$clone_password"
        fi
        clone_password=""
        ;;
      3)
        read -rp "${cyan}[USER]:${reset} Target scope (type 'all' or specific host): " target
        read -rp "${cyan}[USER]:${reset} Force complete dist-upgrade upgrade? (y/N): " choice
        if [[ "${choice,,}" == "y" ]]; then
          one-click --vps patch "$target" "-f"
        else
          one-click --vps patch "$target"
        fi
        ;;
      4)
        read -rp "${cyan}[USER]:${reset} Is this a website configuration? (y/N): " choice
        read -rp "${cyan}[USER]:${reset} Enter Target VM Name: " target
        if [[ "${choice,,}" == "y" ]]; then
          read -rp "${cyan}[USER]:${reset} Enter FQDN Website Domain (e.g., example.com): " name
          read -rp "${cyan}[USER]:${reset} Protocol (http/https): " proto
          one-click --proxy --target "$target" --website "$name" --proto "${proto:-http}"
        else
          read -rp "${cyan}[USER]:${reset} Enter application port inside VM (e.g., 22): " src
          read -rp "${cyan}[USER]:${reset} Enter exposed public port on Hypervisor: " p_port
          one-click --proxy --target "$target" --source "$src" --port "$p_port"
        fi
        ;;
      5)
        while true; do
          printf "${blue}┌────┬──────────────────────────────────────────────────────────────────────────────┐${reset}\n"
          printf "${blue}│ %-12s │ %-76s │${reset}\n" "${magenta}#${blue}" "${yellow}FLEET VPS RECOVERY & SNAPSHOT MANAGEMENT${blue}"
          printf "${blue}├────┼──────────────────────────────────────────────────────────────────────────────┤${reset}\n"
          printf "${blue}│ %-12s │ %-76s │${reset}\n" \
            "${magenta}1${blue}"  "${blue}View Snapshots${blue}" \
            "${magenta}2${blue}"  "${blue}Create Snapshot${blue}" \
            "${magenta}3${blue}"  "${blue}Restore VM State From Snapshot${blue}" \
            "${magenta}4${blue}"  "${blue}Purge and Delete Snapshot from Cluster Node${blue}" \
            "${magenta}5${blue}"  "${blue}Return to Fleet Infrastructure Menu${blue}"
          printf "${blue}└────┴──────────────────────────────────────────────────────────────────────────────┘${reset}\n"
          read -rp "${cyan}[USER]:${reset} Select snapshot action number: " snap_ch

          case "$snap_ch" in
            1)
              one-click --vps view
              ;;
            2)
              one-click --vps view
              read -rp "${cyan}[USER]:${reset} Enter Target VM Name: " target
              read -rp "${cyan}[USER]:${reset} Enter Snapshot Name: " name
              [[ -n "$target" && -n "$name" ]] &&
                one-click --vps snapshot create --target "$target" --name "$name"
              ;;
            3)
              one-click --vps view
              read -rp "${cyan}[USER]:${reset} Enter Target VM Name to Revert: " target
              read -rp "${cyan}[USER]:${reset} Enter Snapshot Target Identifier to Apply: " name
              [[ -n "$target" && -n "$name" ]] &&
                one-click --vps snapshot restore --target "$target" --name "$name"
              ;;
            4)
              one-click --vps view
              read -rp "${cyan}[USER]:${reset} Enter Target VM Name: " target
              read -rp "${cyan}[USER]:${reset} Enter Snapshot Name to Permanently Delete: " name
              [[ -n "$target" && -n "$name" ]] &&
                one-click --vps snapshot delete --target "$target" --name "$name"
              ;;
            5) break ;;
            *) echo "Invalid action selection." ;;
          esac
          echo
        done
        ;;
      6)
        one-click --vps view
        ;;
      7)
        read -rp "${cyan}[USER]:${reset} Enter VM name: " vm_vnc_name
        [[ -n "$vm_vnc_name" ]] && one-click --vnc "$vm_vnc_name"
        ;;
      8)
        read -rp "${cyan}[USER]:${reset} Enter VM name: " vm_console_name
        [[ -n "$vm_console_name" ]] && one-click --console "$vm_console_name"
        ;;
      9)
        one-click --vps import
        ;;
      10)
        read -rp "${cyan}[USER]:${reset} Enter Fleet VPS name to export: " target
        [[ -n "$target" ]] && one-click --vps export --name "$target"
        ;;
      0) break ;;
      *) echo "Invalid option" ;;
    esac
  done
}
validate_subnet() {
  local subnet_input="$1"
  local min_prefix="${2:-8}"
  local max_prefix="${3:-30}"
  local regex="^([0-9]{1,3}\.){3}[0-9]{1,3}\/([0-9]{1,2})$"
  if [[ ! "$subnet_input" =~ $regex ]]; then
    error "Invalid CIDR format. Expected format: X.X.X.X/YY (e.g. 192.168.250.0/24)" >&2
    return 1
  fi
  local ip="${subnet_input%/*}"
  local prefix="${subnet_input#*/}"
  if (( prefix < min_prefix || prefix > max_prefix )); then
    echo -e "\e[31m[ERROR]\e[0m Prefix length /${prefix} is out of bounds. Allowed range: /${min_prefix} to /${max_prefix}" >&2
    return 1
  fi
  IFS='.' read -r o1 o2 o3 o4 <<< "$ip"
  for octet in "$o1" "$o2" "$o3" "$o4"; do
    if (( octet < 0 || octet > 255 )); then
      echo -e "\e[31m[ERROR]\e[0m Invalid IP address octet '${octet}'. Must be 0-255." >&2
      return 1
    fi
  done
  if command -v python3 &>/dev/null; then
    local is_valid
    is_valid=$(python3 -c "
import ipaddress
try:
    net = ipaddress.IPv4Network('$subnet_input', strict=True)
    print('VALID')
except ValueError:
    print('INVALID')
")
    if [[ "$is_valid" != "VALID" ]]; then
      error "'$subnet_input' is not a canonical network address. Did you mean '$(python3 -c "import ipaddress; print(ipaddress.IPv4Network('$subnet_input', strict=False).network_address)")/$prefix'?" >&2
      return 1
    fi
  fi
  success "Subnet '$subnet_input' is valid."
  return 0
}
if [[ $1 == "menu" ]]; then
  clear
  one_click_menu
  exit 0
fi
# ==== Fix Permissions ====
if [[ "$1" == "--permission-repair" ]]; then
  fix_domain="${2:-}"
  [[ "$fix_domain" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*$ && $fix_domain != *..* ]] || { error "Invalid site name."; exit 2; }
  fix_type=""
  for type_fix in wordpress sites nextcloud apps/nodejs; do
    if [[ -f "/etc/one-click/$type_fix/$fix_domain/meta.conf" ]]; then
      [[ -z "$fix_type" ]] || { error "Multiple sites match $fix_domain."; exit 1; }
      fix_type="$type_fix"
    fi
  done
  [[ -n "$fix_type" ]] || { error "No installed site found for $fix_domain."; exit 1; }
  root="/etc/one-click/$fix_type/$fix_domain"
  [[ $(realpath -e "$root/meta.conf") == "$root/meta.conf" ]] || { error "Invalid metadata location."; exit 1; }
  load_wordpress
  read_site_metadata "$root/meta.conf" || exit 1
  expected_user="${SITE_USER:-}"
  expected_group="${SITE_GROUP:-}"
  [[ -n $expected_user && -n $expected_group && $(id -u -- "$expected_user") -gt 0 ]] && getent group "$expected_group" >/dev/null || {
    error "Missing or invalid account for $fix_domain."; exit 1;
  }
  if [[ $fix_type == apps/nodejs ]]; then
    app_fix_permissions "$fix_domain" || exit 1
    site_dir="$root/app"
  else
    site_dir="${SITE_DIR:-$root/www}"
    [[ $site_dir == "$root/"* && $(realpath -e "$site_dir") == "$site_dir" && -d $site_dir ]] || { error "Invalid site directory."; exit 1; }
    for dir in "/run/one-click/$fix_domain" "/var/lib/one-click/$fix_domain" "/var/log/one-click/$fix_domain"; do
      [[ $(realpath -m "$dir") == "$dir" ]] || { error "Invalid runtime directory."; exit 1; }
    done
    install -d -m 0770 -o "$expected_user" -g "$expected_group" "/run/one-click/$fix_domain"
    install -d -m 0700 -o "$expected_user" -g "$expected_group" "/var/lib/one-click/$fix_domain"/{sessions,tmp}
    chmod 0700 "/var/lib/one-click/$fix_domain"
    chown "$expected_user:$expected_group" "/var/lib/one-click/$fix_domain"
    mkdir -p "/var/log/one-click/$fix_domain"
    find "$site_dir" -xdev \( -type f -o -type d \) -exec chown -h "$expected_user:$expected_group" {} +
    if [[ -f $root/private/adminer.php && -d $site_dir/db && ! -L $site_dir/db && -f $site_dir/db/index.php && ! -L $site_dir/db/index.php ]]; then
      chown root:root "$site_dir/db" "$site_dir/db/index.php"
      chmod 0755 "$site_dir/db"
      chmod 0644 "$site_dir/db/index.php"
    fi
  fi
  find "$site_dir" -xdev \( -type f -o -type d \) -perm -0002 -exec chmod o-w {} +
  registry_file="/etc/one-click/db-manager/sites/$fix_domain.json"
  secret_file="/etc/one-click/db-manager/secrets/db/$fix_domain.pass"
  if [[ -f $registry_file && ! -L $registry_file ]]; then
    chown root:root "$registry_file"
    chmod 0644 "$registry_file"
  fi
  if [[ -f $secret_file && ! -L $secret_file ]]; then
    chown "$expected_user":root "$secret_file"
    chmod 0400 "$secret_file"
  fi
  success "Permissions repair completed for $fix_domain."
  exit 0
fi
# ==== Fleet SSH ====
if [[ "$1" == "--ssh" ]]; then
  build_vars
  fleet_ssh "$2" "${3:-}"
  exit 0
fi
# ==== Fleet Console ====
if [[ "$1" == "--console" ]]; then
  found=0
  shopt -s nullglob
  state_files=("/etc/one-click/fleet/state"/*.conf)
  shopt -u nullglob
  for file in "${state_files[@]}"; do
  filename="${file##*/}"
  peer_name="${filename%.conf}"
  if [[ "$2" == "$peer_name" ]]; then
    success "$2 found in inventory"
    found=1
  fi
  done
  if [[ "$found" -eq 0 ]]; then
    error "$2 not found in inventory"
    warn "Please use a valid fleet peer"
    exit 1
  fi
  build_vars
  fleet_console "$2" "${3:-}"
  exit 0
fi
# ==== Fleet VNC ====
if [[ "$1" == "--vnc" ]]; then
  found=0
  shopt -s nullglob
  state_files=("/etc/one-click/fleet/state"/*.conf)
  shopt -u nullglob
  for file in "${state_files[@]}"; do
  filename="${file##*/}"
  peer_name="${filename%.conf}"
  if [[ "$2" == "$peer_name" ]]; then
    success "$2 found in inventory"
    found=1
  fi
  done
  if [[ "$found" -eq 0 ]]; then
    error "$2 not found in inventory"
    warn "Please use a valid fleet peer"
    exit 1
  fi
  build_vars
  fleet_vps_web_console "$2" "${3:-}" "${4:-600}"
  exit 0
fi
# ==== Fleet Bench ====
if [[ "$1" == "flbench" ]]; then
  build_vars
  load_ocb
  flbench_launch "${2:-}"
  exit 0
fi
if [[ "$1" == "fl" ]]; then
  build_vars
  load_ocb
  cpu_sys "${2:-}"
  exit $?
fi
# ==== DB Admin ====
if [[ "$1" == "--db-admin" ]]; then
  build_vars
  load_wordpress
  db_entry
  exit 0
fi
# ==== Fleet Proxy ====
if [[ "$1" == "--proxy" ]]; then
  if [[ "${2:-}" == "--list" || "${2:-}" == "-l" ]]; then
    fleet_proxy_list
	exit 0
  fi
  if [[ -z "${2:-}" || $2 == help || $2 == --help || $2 == -h ]]; then
    _fleet_proxy_manage_usage
	exit 0
  fi
  case "${2:-}" in
    --catalog|--show|--remove|--edit|--enable|--disable|--health|--reconcile|--stats|--logs|--allow-ip)
      if ! declare -F fleet_proxy_manage >/dev/null 2>&1; then
        printf '${red}[PROXY] Management add-on is not loaded; existing provisioning was not invoked.${reset}\n' >&2
        exit 1
      fi
      fleet_proxy_manage "$2" "${@:3}"
      exit $?
      ;;
  esac
  shift
  target_vm=""
  website=""
  proto=""
  src_port=""
  dest_port=""
  while [[ $# -gt 0 ]]; do
    [[ -n "${2:-}" && $2 != -* ]] || { error "Missing proxy option value for $1"; exit 2; }
    case "$1" in
      -t|--target)  target_vm="$2" ;;
      -w|--website) website="$2" ;;
      -c|--proto)   proto="$2" ;;
      -s|--source)  src_port="$2" ;;
      -p|--port)    dest_port="$2" ;;
      *) error "Unknown proxy option $1"; exit 2 ;;
    esac
    shift 2
  done
  fleet_proxy_provision "$target_vm" "${website:-}" "${proto-}" "${src_port:-}" "${dest_port:-}"
  exit $?
fi
# ==== Fleet Hypervisor ====
if [[ "$1" == "--vps" ]]; then
  if [[ "${ENABLE_VPS,,}" == "false" ]]; then
    warn "VPS creation is not enabled"
	read -rp "${cyan}[USER]${reset} Enable KVM VPS Virtualization now? " enable_virt
	if [[ "$enable_virt" =~ ^(y|Y|Yes|yes|YES)$ ]]; then
	  warn "Enabling Virtualization!"
	  sed -Ei 's/(ENABLE_VPS=)false/\1true/' /usr/local/bin/one-click
      ENABLE_VPS=true
	  success "Virtualization enabled."
	else
	  warn "Auto enable cancelled!" "Enable manually in /usr/local/bin/one-click"
	  exit 1
	fi
  fi
  if [[ "${2:-}" == "console" ]]; then
    if [[ -z "${3:-}" ]]; then
      error "Usage: one-click --vps console <vps_name> [host]"
      exit 1
    fi
    build_vars
    fleet_console "$3" "${4:-}"
    exit $?
  fi
  action="${2:-}"
  if [[ "$action" == "patch" ]]; then
    if [[ -z "${3:-}" || $# -gt 4 || ( $# -eq 4 && "$4" != -f ) ]]; then
      error "Usage: one-click --vps patch <all | host_name> [-f]"
      exit 1
    fi
    if [[ "$3" != "all" ]]; then
      found=0
      shopt -s nullglob
      state_files=("/etc/one-click/fleet/state"/*.conf)
      shopt -u nullglob
      for file in "${state_files[@]}"; do
        filename="${file##*/}"
        peer_name="${filename%.conf}"
        if [[ "$3" == "$peer_name" ]]; then
          success "$3 found in inventory"
          found=1
        fi
      done
      if [[ "$found" -eq 0 ]]; then
        error "$3 not found in inventory"
        warn "Please use a valid fleet peer"
        exit 1
      fi
	  target=$3
    else
      warn "Executing commands on all fleet members"
	  target=all
    fi
    fleet_vps_patch "$target" "${4:-}"
    exit 0
  fi
  if [[ "$action" == "info" ]]; then
    if [[ "${3:-}" == -n || "${3:-}" == --name ]]; then set -- "$1" "$2" "${4:-}"; fi
    if [[ -z "${3:-}" ]]; then
      error "Usage: one-click --vps info <vps_name>"
      exit 1
    fi
    fleet_vps_info "$3"
	exit 0
  fi
  if [[ "$action" == "clone" ]]; then
    shift 2
    clone_source=""
	clone_name=""
	clone_target=""
	clone_password=""
    while [[ $# -gt 0 ]]; do
      case "$1" in
        --source|-s|--name|-n|--target|-t|--password|-w)
          if [[ $# -lt 2 || -z "${2:-}" || "$2" == -* ]]; then
            error "Missing value for VPS clone option: $1"; exit 1
          fi
          case "$1" in
            --source|-s) clone_source="$2" ;;
            --name|-n) clone_name="$2" ;;
            --target|-t) clone_target="$2" ;;
            --password|-w) clone_password="$2" ;;
          esac
          shift 2 ;;
        *) error "Unknown VPS clone option: $1"; exit 1 ;;
      esac
    done
    if [[ -z "$clone_source" || -z "$clone_name" || -z "$clone_password" ]]; then
      error "Usage: one-click --vps clone --source <vm> --name <new-vm> [--target <host>] --password <new-password>"
      exit 1
    fi
    if ! declare -F fleet_vps_clone >/dev/null; then
      error "VPS clone backend is not installed. Add fleet_vps_clone.sh to the loaded VPS module."
      exit 1
    fi
    fleet_vps_clone "$clone_source" "$clone_name" "$clone_target" "$clone_password"
    exit $?
  fi
  if [[ "$action" == "menu" || "$action" == "list" ]]; then
    fleet_vps_list
	exit 0
  fi
  shift 2
  vps_name=""
  target_host=""
  network_mode="nat"
  base_image_name=""
  disk_size=""
  vps_ram=""
  vps_cpu=""
  if [[ $action == create ]]; then vps_ram=2048; vps_cpu=2; fi
  public_ip=""
  raw_password=""
  language=""
  virt_mac=""
  import_state=""
  snap_action=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -n|--name|-t|--target|-m|--mode|-i|--image|-d|--disk|-w|--password|-r|--ram|-c|--cpu|-p|--ip|-l|--language|-v|--virt|--import-state|--action)
        [[ -n "${2:-}" && $2 != -* ]] || { error "Missing value for $1"; exit 2; } ;;
    esac
    case "${1:-}" in
      -n|--name)     vps_name="$2"        ; shift 2 ;;
      -t|--target)   target_host="$2"     ; shift 2 ;;
      -m|--mode)     network_mode="$2"    ; shift 2 ;;
      -i|--image)    base_image_name="$2" ; shift 2 ;;
      -d|--disk)     disk_size="$2"       ; shift 2 ;;
      -w|--password) raw_password="$2"    ; shift 2 ;;
      -r|--ram)      vps_ram="$2"         ; shift 2 ;;
      -c|--cpu)      vps_cpu="$2"         ; shift 2 ;;
      -p|--ip)       public_ip="$2"       ; shift 2 ;;
      -l|--language) language="$2"        ; shift 2 ;;
      -v|--virt)     virt_mac="$2"        ; shift 2 ;;
      --import-state) import_state="$2"    ; shift 2 ;;
      --action)
        if [[ "$action" != "snapshot" && "$action" != "backup" ]]; then
          error "--action is only supported for VPS snapshot and backup operations."
          exit 1
        fi
        if [[ -n "$snap_action" && "$snap_action" != "$2" ]]; then
          error "Conflicting VPS actions: $snap_action and $2"
          exit 1
        fi
        snap_action="$2"
        shift 2 ;;
      create|delete|restore)
        if [[ -n "$snap_action" && "$snap_action" != "$1" ]]; then
          error "Conflicting VPS actions: $snap_action and $1"
          exit 1
        fi
        snap_action="$1"
        shift 1 ;;
      -f|--full) force_flag=1; shift ;;
      *) error "Unknown CLI argument parameter passed: $1"; exit 1 ;;
    esac
  done
  case "$action" in
    reinstall)
      inventory="/etc/one-click/fleet/inventory.yml"
      if [[ "${target_host}" == "all" ]]; then
        die "Cannot target all peers for an OS reinstallation"
      fi
      if [[ -z "$vps_name" || -z "$base_image_name" || -z "$raw_password" ]]; then
        error "Missing required parameters for creation loop."
        echo "Usage: one-click --vps reinstall -n <name> -i <image> --password <password> -l <optional language>"
        exit 1
      fi
      is_windows=0
      if [[ "$base_image_name" =~ (win\b|windows) && "${disk_size/G}" -lt 12 ]]; then
        is_windows=1
      fi
      if [[ -z "$target_host" ]]; then
        target_host=$(sed -En '/'"$vps_name"'/{n;s/[^:]*: "([^"]*).*/\1/p}' /etc/one-click/virtualization/inventory.json)
      fi
      host_details=$(awk -v target="$vps_name" '
        $0 ~ "^[[:space:]]*" target ":" { found=1; next }
        found && /^[[:space:]]*ansible_host:/ { host=$2 }
        found && /^[[:space:]]*ansible_port:/ { port=$2 }
        found && /^[[:space:]]*[A-Za-z0-9_-]+:/ && !/ansible_/ { found=0 }
        END { if (host) print host, (port ? port : "22") }
      ' "$inventory" | tr -d '"\027')
      reinstall_ip=$(echo "$host_details" | awk '{print $1}')
      if [[ "$reinstall_ip" =~ : ]]; then
        reinstall_ip="[${reinstall_ip}]"
      fi
      reinstall_port=$(echo "$host_details" | awk '{print $2}')
      found=0
      shopt -s nullglob
      state_files=("/etc/one-click/fleet/state"/*.conf)
      shopt -u nullglob
	  ###===WIN_BUILD===###
	  if [[ "$vps_name" =~ _win_path ]]; then
	    vps_name=${vps_name//_win_path}
	    warn "Windows deployement detected for $vps_name"
	    found=1
	  fi
      for file in "${state_files[@]}"; do
        filename="${file##*/}"
        peer_name="${filename%.conf}"
        if [[ "$vps_name" == "$peer_name" ]]; then
          success "$vps_name found in inventory"
          found=1
        fi
      done
      if [[ "$found" -eq 0 ]]; then
        error "$vps_name not found in inventory"
        warn "Please use a valid fleet peer"
        exit 1
      fi
	  ###===END_WIN_BUILD===###
      fleet_vps_reinstall "$vps_name" "$base_image_name" "$raw_password" "${language:-"en-GB"}" "$reinstall_ip" "$is_windows" "${reinstall_port:-22}"
      exit 0
      ;;
    backup)
      if [[ "${target_host}" != "all" ]]; then
        found=0
        shopt -s nullglob
        state_files=("/etc/one-click/fleet/state"/*.conf)
        shopt -u nullglob
        for file in "${state_files[@]}"; do
          filename="${file##*/}"
          peer_name="${filename%.conf}"
          if [[ "$target_host" == "$peer_name" ]]; then
            success "$target_host found in inventory"
            found=1
          fi
        done
        if [[ "$found" -eq 0 ]]; then
          error "$target_host not found in inventory"
          warn "Please use a valid fleet peer"
          exit 1
        fi
      else
        warn "Executing commands on all fleet members"
      fi
      fleet_vps_backup "$snap_action" "$target_host" "$vps_name"
      exit $?
      ;;
    snapshot)
      case "$snap_action" in
        create|restore|delete) ;;
        edit)
          error "Snapshot edit is not implemented. Supported: create, restore, delete."
          exit 1 ;;
        *)
          error "Usage: one-click --vps snapshot --action <create|restore|delete> --target <vps_name> --name <snapshot_name>"
          exit 1 ;;
      esac
      if [[ -z "$target_host" || "$target_host" == "all" || -z "$vps_name" ]]; then
        error "Snapshot operations require one VPS (--target) and a snapshot (--name)."
        exit 1
      fi
      if [[ ! "$target_host" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ||
            ! "$vps_name" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]]; then
        error "Unsafe VPS or snapshot name. Use letters, digits, '.', '_' or '-'."
        exit 1
      fi
      fleet_vps_snapshot "$snap_action" "$target_host" "$vps_name"
      exit $?
      ;;
    view)
      fleet_snapshot_viewer
      exit 0
      ;;
    migrate)
      if [[ "${target_host}" != "all" ]]; then
        found=0
        shopt -s nullglob
        state_files=("/etc/one-click/fleet/state"/*.conf)
        shopt -u nullglob
        for file in "${state_files[@]}"; do
          filename="${file##*/}"
          peer_name="${filename%.conf}"
          if [[ "$target_host" == "$peer_name" ]]; then
            success "$target_host found in inventory"
            found=1
          fi
        done
        if [[ "$found" -eq 0 ]]; then
          error "$target_host not found in inventory"
          warn "Please use a valid fleet peer"
          exit 1
        fi
      else
        warn "Executing commands on all fleet members"
      fi
      fleet_vps_migrate "$target_host" "$vps_name"
      exit 0
      ;;
    import)
      build_vars
      fleet_vps_external_migration "import"
      exit $?
      ;;
    export)
      build_vars
      fleet_vps_external_migration "export" "$vps_name"
      exit $?
      ;;
    create)
	  build_vars
	  collect_sysinfo
	  inventory_file="/etc/one-click/fleet/inventory.yml"
      if [[ -z "$vps_name" || -z "$target_host" || -z "$base_image_name" || -z "$disk_size" ]]; then
        error "Missing required parameters for creation loop."
        echo "Usage: one-click --vps create -n <name> -t <target> -i <image> -d <disk_size> [-m nat|public] [-r ram_mb] [-c cpus] --password <password>"
        exit 1
      fi
      if [[ $target_host == localhost ]]; then target_host=$(hostname -s); fi
      [[ "$network_mode" == nat || "$network_mode" == public ]] || die "Use nat or public networking."
      [[ $vps_name =~ ^[A-Za-z0-9][A-Za-z0-9_-]{0,62}$ && $target_host =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || die "Invalid guest or host name."
      [[ $vps_cpu =~ ^[1-9][0-9]{0,3}$ && $vps_ram =~ ^[1-9][0-9]{0,7}[MmGg]?$ && $disk_size =~ ^[1-9][0-9]{0,6}[Gg]$ ]] || die "Invalid CPU, RAM or disk size."
      disk_size="${disk_size^^}"
      [[ -z $virt_mac || $virt_mac =~ ^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$ ]] || die "Invalid MAC address."
	  if [[ "$base_image_name" =~ (win\b|windows) && "$vps_cpu" -lt 2 ]]; then
	    die "Windows installations require a minimum of 2 Cores"
	  fi
	  if [[ "$base_image_name" =~ (win\b|windows) && "$(normalize_memory "$vps_ram")" -lt 2047 ]]; then
	    die "Windows installations require a minimum of 2GB RAM"
	  fi
	  if [[ "$base_image_name" =~ (win\b|windows) && "${disk_size/G}" -lt 12 ]]; then
	    die "Windows installations require a minimum of 12GB Disk space"
	  fi
      if [[ "$network_mode" == "public" && -z "$public_ip" ]]; then
        error "Public network bridge mode requested, but no valid manual external --ip argument was specified."
        exit 1
      fi
      target_url=""
      resolved_filename=""
      case "${base_image_name,,}" in
	    http://*|https://*)
          target_url="$base_image_name"
          clean_basename=$(basename "${base_image_name%%\?*}")
          if [[ -z "$clean_basename" ]]; then
            resolved_filename="custom_input_source.img"
          else
            resolved_filename="$clean_basename"
          fi
          ;;
        nixos*|nix-os*)
          ver=$(echo "${base_image_name,,}" | grep -oE '[0-9]+(\.[0-9]+)?' || echo "24.11")
          target_url="https://channels.nixos.org/nixos-${ver}/latest-nixos-openstack-x86_64-linux.qcow2"
          resolved_filename="nixos-${ver}.img"
          ;;
        alpine*|alpine-linux*)
          ver=$(echo "${base_image_name,,}" | grep -oE '[0-9]+(\.[0-9]+)?')
          if [[ -z "$ver" ]]; then
            target_url="https://dl-cdn.alpinelinux.org/alpine/latest-stable/releases/x86_64/alpine-virt-latest-x86_64.iso"
            resolved_filename="alpine-latest.img"
          else
            target_url="https://dl-cdn.alpinelinux.org/alpine/v${ver}/releases/x86_64/alpine-virt-${ver}-x86_64.iso"
            resolved_filename="alpine-${ver}.img"
          fi
          ;;
        centos8|centos-8|centos-stream-8|centosstream8)
          target_url="https://cloud.centos.org/centos/8-stream/x86_64/images/CentOS-Stream-GenericCloud-8-latest.x86_64.qcow2"
          resolved_filename="centos8.img"
          ;;
        centos9|centos-9|centos-stream-9|centosstream9)
          target_url="https://cloud.centos.org/centos/9-stream/x86_64/images/CentOS-Stream-GenericCloud-9-latest.x86_64.qcow2"
          resolved_filename="centos9.img"
          ;;
        centos10|centos-10|centos-stream-10|centosstream10)
          target_url="https://cloud.centos.org/centos/10-stream/x86_64/images/CentOS-Stream-GenericCloud-10-latest.x86_64.qcow2"
          resolved_filename="centos10.img"
          ;;
	    ubuntu26|ubuntu-26)
          target_url="https://cloud-images.ubuntu.com/releases/26.04/release/ubuntu-26.04-server-cloudimg-amd64.img"
          resolved_filename="ubuntu26.img"
          ;;
        ubuntu24|ubuntu-24)
          target_url="https://cloud-images.ubuntu.com/releases/24.04/release/ubuntu-24.04-server-cloudimg-amd64.img"
          resolved_filename="ubuntu24.img"
          ;;
        ubuntu22|ubuntu-22)
          target_url="https://cloud-images.ubuntu.com/releases/22.04/release/ubuntu-22.04-server-cloudimg-amd64.img"
          resolved_filename="ubuntu22.img"
          ;;
        debian10|debian-10)
          target_url="https://cloud.debian.org/images/cloud/buster/latest/debian-10-genericcloud-amd64.qcow2"
          resolved_filename="debian10.img"
          ;;
        debian11|debian-11)
          target_url="https://cloud.debian.org/images/cloud/bullseye/latest/debian-11-genericcloud-amd64.qcow2"
          resolved_filename="debian11.img"
          ;;
        debian12|debian-12)
          target_url="https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-genericcloud-amd64.qcow2"
          resolved_filename="debian12.img"
          ;;
        debian13|debian-13)
          target_url="https://cloud.debian.org/images/cloud/trixie/latest/debian-13-genericcloud-amd64.qcow2"
          resolved_filename="debian13.img"
          ;;
        rocky8|rocky-8|rockylinux8)
          target_url="https://dl.rockylinux.org/pub/rocky/8/images/x86_64/Rocky-8-GenericCloud.latest.x86_64.qcow2"
          resolved_filename="rocky8.img"
          ;;
        rocky9|rocky-9|rockylinux9)
          target_url="https://dl.rockylinux.org/pub/rocky/9/images/x86_64/Rocky-9-GenericCloud.latest.x86_64.qcow2"
          resolved_filename="rocky9.img"
          ;;
        rocky10|rocky-10|rockylinux10)
          target_url="https://dl.rockylinux.org/pub/rocky/10/images/x86_64/Rocky-10-GenericCloud.latest.x86_64.qcow2"
          resolved_filename="rocky10.img"
          ;;
        alma8|alma-8|almalinux8)
          target_url="https://repo.almalinux.org/almalinux/8/cloud/x86_64/images/AlmaLinux-8-GenericCloud-latest.x86_64.qcow2"
          resolved_filename="alma8.img"
          ;;
        alma9|alma-9|almalinux9)
          target_url="https://repo.almalinux.org/almalinux/9/cloud/x86_64/images/AlmaLinux-9-GenericCloud-latest.x86_64.qcow2"
          resolved_filename="alma9.img"
          ;;
        alma10|alma-10|almalinux10)
          target_url="https://repo.almalinux.org/almalinux/10/cloud/x86_64/images/AlmaLinux-10-GenericCloud-latest.x86_64.qcow2"
          resolved_filename="alma10.img"
          ;;
        fedora*)
          if [[ "${base_image_name,,}" =~ ([0-9]+) ]]; then
            v_num="${BASH_REMATCH[1]}"
          else
            v_num=$(curl -fsSL https://getfedora.org/releases.json 2>/dev/null | grep -oE '"version": "[0-9]+"' | head -n 1 | grep -oE '[0-9]+' || echo "41")
          fi
          target_url="https://download.fedoraproject.org/pub/fedora/linux/releases/${v_num}/Cloud/x86_64/images/Fedora-Cloud-Base-Generic.x86_64.qcow2"
          resolved_filename="fedora${v_num}.img"
          ;;
		win2025*|windows2025*|win25*|windows25*)
          target_url="https://software-static.download.prss.microsoft.com/db_stuff/26100.1.240331-1435.ge_release_SERVER_EVAL_x64FRE_en-us.iso"
          resolved_filename="win2025.qcow2"
          ;;
        win2022*|windows2022*|win22*|windows22*)
          target_url="https://software-download.microsoft.com/download/sg/20348.169.210806-2348.fe_release_svc_refresh_SERVER_EVAL_x64FRE_en-us.iso"
          resolved_filename="win2022.qcow2"
          ;;
        win2019*|windows2019*|win19*|windows19*)
          target_url="https://software-static.download.prss.microsoft.com/pr/17763.737.190906-1024.rs5_release_svc_refresh_SERVER_EVAL_x64FRE_en-us.iso"
          resolved_filename="win2019.qcow2"
          ;;
        win2016*|windows2016*|win16*|windows16*)
          target_url="https://software-static.download.prss.microsoft.com/pr/14393.0.160715-1616.RS1_RELEASE_SERVER_EVAL_X64FRE_EN-US.ISO"
          resolved_filename="win2016.qcow2"
          ;;
        win11*|windows11*)
          target_url="https://software-static.download.prss.microsoft.com/db_stuff/26100.1.240331-1435.ge_release_CLIENT_ENTERPRISEEVAL_x64FRE_en-us.iso"
          resolved_filename="win11.qcow2"
          ;;
        win10*|windows10*)
          target_url="https://software-static.download.prss.microsoft.com/pr/19045.2006.220908-0225.22h2_release_svc_refresh_CLIENT_ENTERPRISEEVAL_x64FRE_en-us.iso"
          resolved_filename="win10.qcow2"
          ;;
        *)
          resolved_filename="$base_image_name"
          ;;
      esac
      [[ $resolved_filename =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] || die "Invalid image filename."
      master_image_source="/etc/one-click/virtualization/images/${resolved_filename}"
      # ==== TMUX Call ====
      session="one-click-$vps_name"
      flag="seen"
      path="$(realpath "$0")"
      if [[ -t 0 && -t 1 && -z "${!flag:-}" ]]; then
        if tmux has-session -t "$session" 2>/dev/null; then
          echo "One-Click is already running."
          echo "${cyan}Attach with: tmux attach -t ${session}${reset}"
          exit 1
        fi
        if [[ -f "$path" ]]; then
          chmod +x "${path:?Path not set}"
        fi
        printf '%s' "Launching a TMUX session for Provisioning"
        for i in {1..5}; do printf '.'; sleep 0.2; done
        echo
        if [[ -n "$import_state" ]]; then
          [[ -f "$import_state" ]] && jq empty "$import_state" >/dev/null 2>&1 || {
            error "Migration import state is missing or invalid: $import_state"
            exit 1
          }
          [[ "$(jq -r '.vps_name // empty' "$import_state")" == "$vps_name" ]] || {
            error "Migration state VPS name does not match create target '$vps_name'."
            exit 1
          }
        fi
        worker=(env seen=1 bash "$path" --vps create --name "$vps_name" --target "$target_host" --mode "$network_mode" -i "$base_image_name" -d "$disk_size" -r "$vps_ram" -c "$vps_cpu")
        [[ -z $raw_password ]] || worker+=(--password "$raw_password")
        [[ -z $import_state ]] || worker+=(--import-state "$import_state")
        [[ -z $public_ip ]] || worker+=(-p "$public_ip")
        [[ -z $virt_mac ]] || worker+=(-v "$virt_mac")
        printf -v tmux_cmd '%q ' "${worker[@]}"
        printf '%s\n' \
          "                                                ${cyan}━━━━━━━━━━━━━━━━━━━━━━━━━━" \
          "${bold}${blue}One-Click is opening inside TMUX. Attach with: ${red}▶ ${yellow}tmux attach -t $session${red} ◀" \
          "                                                ${cyan}━━━━━━━━━━━━━━━━━━━━━━━━━━${reset}"
        echo "Provisioning running in background. Attach with: tmux attach -t $session"
        sleep 2
        if [[ -n "$import_state" ]]; then
          tmux new-session -s "$session" "$tmux_cmd" || true
          handoff_status="$(jq -r '.build.status // empty' "$import_state" 2>/dev/null || true)"
          if [[ "$handoff_status" != "complete" ]]; then
            handoff_error="$(jq -r '.build.error // empty' "$import_state" 2>/dev/null || true)"
            error "Migration create did not complete: ${handoff_error:-status ${handoff_status:-missing}}"
            exit 1
          fi
          exit 0
        fi
        tmux new-session -s "$session" "$tmux_cmd"
        exit 0
      fi
      migration_create_guard=0
      if [[ -n "$import_state" ]]; then
        [[ -f "$import_state" ]] && jq empty "$import_state" >/dev/null 2>&1 || {
          error "Migration import state is missing or invalid: $import_state"
          exit 1
        }
        migration_create_guard=1
        migration_create_exit_guard() {
          local rc=$?
          if [[ "$migration_create_guard" -eq 1 ]]; then
            set +e
            jq \
              --arg msg "Migration create ended before successful handoff (exit $rc)" \
              --arg failed "$(date -u +"%Y-%m-%dT%H:%M:%SZ")" \
              '.build.status="failed" |
               .build.failed_at=$failed |
               .build.error=$msg' \
              "$import_state" > "${import_state}.tmp" 2>/dev/null &&
              mv -f "${import_state}.tmp" "$import_state"
            chmod 600 "$import_state" 2>/dev/null || true
          fi
        }
        trap migration_create_exit_guard EXIT
        jq \
          --arg started "$(date -u +"%Y-%m-%dT%H:%M:%SZ")" \
          '.build.status="provisioning" |
           .build.started_at=$started |
           .build.error=null' \
          "$import_state" > "${import_state}.tmp" || exit 1
        mv -f "${import_state}.tmp" "$import_state" || exit 1
        chmod 600 "$import_state"
      fi
	  if ansible-inventory -i "$inventory_file" --list | jq -e --arg name "$vps_name" '._meta.hostvars[$name] != null' &>/dev/null; then
        error "VPS name '$vps_name' already exists in inventory! Aborting build." >&2
        if [[ -n "$import_state" ]]; then
          exit 1
        fi
        sleep 2
        ( sleep 0.5 && tmux kill-session -t "$session" 2>/dev/null || true ) &
        exit 1
      else
        success "VPS name '$vps_name' is available. Proceeding with build."
      fi
	  if [[ ! -f "$master_image_source" ]]; then
	    if [[ "${base_image_name,,}" =~ win|windows ]]; then
		  fleet_vps_image_fetch "$target_url" "$resolved_filename" 1 "$target_host" "$raw_password" || exit 1
		  base_image_name="$resolved_filename"
        elif [[ -n "$target_url" ]]; then
          info "Shorthand image profile alias detected. Auto-fetching target base cloud image."
          fleet_vps_image_fetch "$target_url" "$resolved_filename" 0 "$target_host" || exit 1
          base_image_name="$resolved_filename"
        else
          warn "Image asset '$base_image_name' not cached and no cloud download URL exists."
          info "Routing deployment to automated netboot.xyz pipeline."
		  if [[ ! "$base_image_name" =~ _ ]]; then
            base_image_name="netboot_${resolved_filename}"
		  fi
        fi
      else
        base_image_name="$resolved_filename"
      fi
	  if [[ -n "$public_ip" ]]; then
        read -rp "${cyan}[USER]${reset} Please provide the subnet mask prefix/CIDR for ${public_ip} (default: 24): " cidr
        cidr="${cidr#/}"
        cidr="${cidr:-24}"
        public_ip="${public_ip}/${cidr}"
		validate_subnet "$public_ip"
        read -rp "${cyan}[USER]${reset} Does ${ip_upstream:-upstream} require a virtual MAC (y|N)? " v_mac
        v_mac="${v_mac,,}"
        if [[ "${v_mac:-}" =~ ^(yes|y)$ ]]; then
          read -rp "$(tput setaf 67)[VMAC]${reset} Enter the Virtual MAC provided by ${ip_upstream:-upstream}: " virt_mac
        fi
      fi
	  cat << 'EOF'
  ___                    ____ _ _      _
 / _ \ _ __   ___       / ___| (_) ___| | __
| | | | '_ \ / _ \_____| |   | | |/ __| |/ /
| |_| | | | |  __/_____| |___| | | (__|   <
 \___/|_| |_|\___|      \____|_|_|\___|_|\_\

__     ___      _        _____             _
\ \   / (_)_ __| |_     | ____|_ __   __ _(_)_ __   ___
 \ \ / /| | '__| __|    |  _| | '_ \ / _` | | '_ \ / _ \
  \ V / | | |  | ||     | |___| | | | (_| | | | | |  __/
   \_/  |_|_|   \__|    |_____|_| |_|\__, |_|_| |_|\___|
                                     |___/
EOF
      if [[ -n "$import_state" ]]; then
        if ( fleet_vps_provision "$vps_name" "$target_host" "$network_mode" "$base_image_name" "$disk_size" "$raw_password" "$vps_ram" "$vps_cpu" "$public_ip" "$virt_mac" ); then
          :
        else
          provision_rc=$?
          error "VPS provisioning failed (status $provision_rc)."
          exit "$provision_rc"
        fi
        vps_ledger="/etc/one-click/virtualization/inventory.json"
        [[ -s "$vps_ledger" ]] && jq empty "$vps_ledger" >/dev/null 2>&1 || {
          error "Provisioning returned but the VPS inventory is missing or invalid."
          exit 1
        }
        matching_count="$(jq --arg name "$vps_name" --arg host "$target_host"           '[.[] | select(.name == $name and .host == $host)] | length' "$vps_ledger")"
        [[ "$matching_count" == "1" ]] || {
          error "Expected one VPS record for '$vps_name' on '$target_host'; found ${matching_count:-0}."
          exit 1
        }
        fleet_ip="$(jq -r --arg name "$vps_name" --arg host "$target_host"           '.[] | select(.name == $name and .host == $host) | .cluster_private_ip // empty' "$vps_ledger")"
        fleet_port=22
        [[ "$fleet_ip" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]] || {
          error "Provisioned VPS has no valid cluster_private_ip: ${fleet_ip:-missing}."
          exit 1
        }
        jq \
          --arg host "$fleet_ip" \
          --argjson port "$fleet_port" \
          --arg target "$target_host" \
          --arg completed "$(date -u +"%Y-%m-%dT%H:%M:%SZ")" \
          '.build.status="complete" |
           .build.completed_at=$completed |
           .build.error=null |
           .destination.kind="fleet" |
           .destination.management_host=$host |
           .destination.management_port=$port |
           .destination.target_host=$target' \
          "$import_state" > "${import_state}.tmp" || exit 1
        mv -f "${import_state}.tmp" "$import_state" || exit 1
        chmod 600 "$import_state"
        sync
        migration_create_guard=0
        trap - EXIT
        success "Replacement VPS ready at ${fleet_ip}:${fleet_port}."
        info "Returning control to the migration importer."
        ( sleep 0.5 && tmux kill-session -t "$session" 2>/dev/null || true ) &
        exit 0
      fi
      if ! fleet_vps_provision "$vps_name" "$target_host" "$network_mode" "$base_image_name" "$disk_size" "$raw_password" "$vps_ram" "$vps_cpu" "$public_ip" "$virt_mac"; then
        error "VPS provisioning failed."
        exit 1
      fi
      exit 0
      ;;
    delete)
      if [[ -z "$vps_name" ]]; then
        error "Missing required arguments for de-provisioning loop."
        echo "Usage: one-click vps delete -n <vps_name> -t <target_host>"
        exit 1
      fi
      fleet_vps_destroy "$vps_name" "${target_host:-}"
      exit 0
      ;;
    edit)
      if [[ -z "$vps_name" || -z "$target_host" ]]; then
        error "Missing instance targets for modifications."
        echo "Usage: one-click --vps edit -n <vps_name> -t <target_host> [-r new_ram] [-c new_cpus] [-d expand_disk]"
        exit 1
      fi
      mod_flags=()
      [[ -z $vps_ram ]] || mod_flags+=(-r "$vps_ram")
      [[ -z $vps_cpu ]] || mod_flags+=(-c "$vps_cpu")
      [[ -z $disk_size ]] || mod_flags+=(-d "$disk_size")
      (( ${#mod_flags[@]} )) || die "Specify a change to RAM, CPU or disk."
      fleet_vps_modify "$vps_name" "$target_host" "${mod_flags[@]}"
      exit $?
      ;;
    start)
      if [[ -z "$vps_name" ]]; then
        error "Missing instance name for modifications."
        echo "Usage: one-click --vps start -n <vps_name>"
        exit 1
      fi
      fleet_vps_power_control "start" "$vps_name"
      exit 0
      ;;
    stop)
      if [[ -z "$vps_name" ]]; then
        error "Missing instance name for modifications."
        echo "Usage: one-click --vps stop -n <vps_name>"
        exit 1
      fi
      fleet_vps_power_control "stop" "$vps_name"
      exit 0
      ;;
    restart|pause|resume)
      if [[ -z "$vps_name" ]]; then
        error "Missing instance name for power control."
        echo "Usage: one-click --vps $action -n <vps_name>"
        exit 1
      fi
      if fleet_vps_power_control "$action" "$vps_name"; then
        exit 0
      else
        exit 1
      fi
      ;;
    patch)
      inventory_file="/etc/one-click/fleet/inventory.yml"
      . "/etc/one-click/fleet/controller.env"
      if [[ "${sys_ip:-}" != "${CONTROLLER_IP:-}" ]]; then
        error "Security Violation: Patch operations can only be executed directly from the Controller."
        exit 1
      fi
      if [[ -z "$target_host" ]]; then
        error "Usage: one-click --vps patch <all | host_name> [-f]"
        exit 1
      fi
      ansible_target=""
      if [[ "$target_host" == "all" ]]; then
        ansible_target="all"
        info "Preparing fleet-wide maintenance patch across all active clusters."
      else
        ansible_target="$target_host"
        info "Patch will be carried out for [$ansible_target]."
      fi
      patch_cmd=""
      if [[ "$force_flag" == "-f" ]]; then
        warn "FULL PATCH: This will patch the entire system."
        patch_cmd="
          if command -v apt-get &>/dev/null; then
            export DEBIAN_FRONTEND=noninteractive
            apt-get update && apt-get dist-upgrade -y -o Dpkg::Options::='--force-confold'
          elif command -v dnf &>/dev/null; then
            dnf upgrade -y
          elif command -v yum &>/dev/null; then
            yum update -y
          fi
        "
      else
        warn "SECURITY PATCH: Only security components will be patched."
        patch_cmd="
          if command -v apt-get &>/dev/null; then
            export DEBIAN_FRONTEND=noninteractive
            apt-get update && apt-get install -y unattended-upgrades && unattended-upgrade -v
          elif command -v dnf &>/dev/null; then
            dnf upgrade --security -y
          elif command -v yum &>/dev/null; then
            yum update --security -y
          fi
        "
      fi
      info "Transmitting payload to targeted infrastructure cluster."
      if ANSIBLE_HOST_KEY_CHECKING=False ansible "$ansible_target" \
        -i "$inventory_file" \
        -u oneclick --become \
        -m shell -a "$patch_cmd" </dev/null &> /dev/null; then
        success "Maintenance pipeline complete. Target scope [$target_scope] updated successfully."
      else
        error "Patch execution pipeline completed with unhandled host runtime exceptions."
        exit 1
      fi
      exit 0
      ;;
    *)
      error "Invalid VPS subsystem operational action: $action"
      echo "Available choices: create | start | stop | restart | pause | resume | patch | clone | delete | edit | view | snapshot | reinstall | backup | migrate | import | export"
      exit 1
      ;;
  esac
fi
# ==== External User WireGuard ====
if [[ "${1:-}" == "--wireguard" ]]; then
  case "${2:-}" in
    add-user) fleet_wg_add_user       ;;
    add-profile) fleet_wg_add_user    ;;
    add-device) fleet_wg_add_user     ;;
    del-user) fleet_wg_remove_user    ;;
    remove-user) fleet_wg_remove_user ;;
    rm-user) fleet_wg_remove_user     ;;
    delete-user) fleet_wg_remove_user ;;
    view) fleet_wg_list_users         ;;
    *) error "Invalid option";exit 1  ;;
  esac
  exit 0
fi
# ==== Site Migrations ====
if [[ "${1:-}" == fleet && "${2:-}" =~ ^(mv|clone-site|restore-site|site-export)$ ]]; then shift; fi
if [[ "${1:-}" == "clone-site" ]]; then
  if [[ -z "${2:-}" || -z "${3:-}" ]]; then
    printf '%s\n' \
    "${red}╔════════════════════════════════════════════════════════╗${reset}" \
    "${red}║${reset} ${cyan}Usage:${reset} one-click clone-site website peer               ${red}║${reset}" \
    "${red}║${reset}        one-click clone-site one-click.com web1         ${red}║${reset}" \
    "${red}╚════════════════════════════════════════════════════════╝${reset}"
    exit 1
  fi
  build_vars
  rm -f /tmp/fleet_clone-site_token
  if [[ "$3" != "all" ]]; then
    found=0
    shopt -s nullglob
    state_files=("/etc/one-click/fleet/state"/*.conf)
    shopt -u nullglob
    for file in "${state_files[@]}"; do
      filename="${file##*/}"
      peer_name="${filename%.conf}"
      if [[ "$3" == "$peer_name" ]]; then
        success "$3 found in inventory"
        found=1
      fi
    done
    if [[ "$found" -eq 0 ]]; then
      error "$3 not found in inventory"
      warn "Please use a valid fleet peer"
      exit 1
    fi
  else
    warn "Executing commands on all fleet members"
  fi
  clone_site "$2" "$3"
  exit 0
fi
# ==== Packaging Engine ====
if [[ "$1" == "site-export" ]]; then
  build_vars
  site_export "$2"
  exit 0
fi
# ==== Site Restores ====
if [[ "$1" == "restore-site" ]]; then
  if [[ -z "${2:-}" || -z "${3:-}" ]]; then
    printf '%s\n' \
    "${red}╔════════════════════════════════════════════════════════╗${reset}" \
    "${red}║${reset} ${cyan}Usage:${reset} one-click restore-site website peer             ${red}║${reset}" \
    "${red}║${reset}        one-click restore-site testing-one.com web1     ${red}║${reset}" \
    "${red}╚════════════════════════════════════════════════════════╝${reset}"
    exit 1
  fi
  build_vars
  rm -f /tmp/fleet_restore-site_token
  if [[ "$3" != "all" ]]; then
    found=0
    shopt -s nullglob
    state_files=("/etc/one-click/fleet/state"/*.conf)
    shopt -u nullglob
    for file in "${state_files[@]}"; do
      filename="${file##*/}"
      peer_name="${filename%.conf}"
      if [[ "$3" == "$peer_name" ]]; then
        success "$3 found in inventory"
        found=1
      fi
    done
    if [[ "$found" -eq 0 ]]; then
      error "$3 not found in inventory"
      warn "Please use a valid fleet peer"
      exit 1
    fi
  else
    warn "Executing commands on all fleet members"
  fi
  site_import "$2" "$3"
  exit 0
fi
# ==== Migrate Directory ====
if [[ "$1" == "mv" ]]; then
  if [[ -z "${2:-}" || -z "${3:-}" || -z "${4:-}" ]]; then
    printf '%s\n' \
    "${red}╔════════════════════════════════════════════════════════╗${reset}" \
    "${red}║${reset} ${cyan}Usage:${reset} one-click fleet mv dir peer dest_dir            ${red}║${reset}" \
    "${red}║${reset}        one-click fleet mv /backups web1 /remote_backup ${red}║${reset}" \
    "${red}╚════════════════════════════════════════════════════════╝${reset}"
    exit 1
  fi
  build_vars
  rm -f /tmp/fleet_mv_token
  if [[ "$3" != "all" ]]; then
    found=0
    shopt -s nullglob
    state_files=("/etc/one-click/fleet/state"/*.conf)
    shopt -u nullglob
    for file in "${state_files[@]}"; do
      filename="${file##*/}"
      peer_name="${filename%.conf}"
      if [[ "$3" == "$peer_name" ]]; then
        success "$3 found in inventory"
        found=1
      fi
    done
    if [[ "$found" -eq 0 ]]; then
      error "$3 not found in inventory"
      warn "Please use a valid fleet peer"
      exit 1
    fi
  else
    warn "Executing commands on all fleet members"
  fi
  migrate_dir "$2" "$3" "${4:-}"
  exit 0
fi
# ==== Fleet ====
if [[ "$1" == "fleet" ]]; then
  if [[ -z "${2:-}" ]]; then
    printf '%s\n' \
      "${red}╔════════════════════════════════════════════════════════╗${reset}" \
      "${red}║${reset} ${cyan}Usage:${reset} one-click fleet <arg>                           ${red}║${reset}" \
      "${red}║${reset}        one-click fleet clone-site testing.com host1    ${red}║${reset}" \
      "${red}╚════════════════════════════════════════════════════════╝${reset}"
    exit 1
  fi
  build_vars
  if [[ "$2" == "--sync" ]]; then
    if [[ ! -d "$base"/fleet ]]; then
      error "Please initialize fleet first with ${magenta}one-click fleet --init${reset}"
      exit 1
    fi
    sync_fleet_controller_authority
    exit 0
  fi
  if [[ "$2" == "migrate-master" ]]; then
    if [[ ! -d "$base"/fleet ]]; then
      error "Please initialize fleet first with ${magenta}one-click fleet --init${reset}"
      exit 1
    fi
	if [[ -z "${3:-}" ]]; then
      error "Usage: one-click fleet migrate-master <target_hostname_or_ip>"
      exit 1
    fi
    if [[ "$3" != "all" ]]; then
      found=0
      shopt -s nullglob
      state_files=("/etc/one-click/fleet/state"/*.conf)
      shopt -u nullglob
      for file in "${state_files[@]}"; do
        filename="${file##*/}"
        peer_name="${filename%.conf}"
        if [[ "$3" == "$peer_name" ]]; then
          success "$3 found in inventory"
          found=1
        fi
      done
      if [[ "$found" -eq 0 ]]; then
        error "$3 not found in inventory"
        warn "Please use a valid fleet peer"
        exit 1
      fi
    else
      warn "Executing commands on all fleet members"
    fi
    fleet_migrate_controller "$3"
	exit 0
  fi
  if [[ "$2" == "--init" || "$2" == init ]]; then
    if [[ -f "$fleet_root/.initialized" ]]; then
      error "Init has already been run!"
      exit 1
    fi
    fleet_init
    exit 0
  fi
  if [[ "$2" == "engine" || "$2" == "rule-engine" ]]; then
    if [[ -z "${3:-}" || -z "${4:-}" ]]; then
      error "Usage: one-click fleet engine [all|<hostname>] \"<rule string>\""
      echo -e "Example: one-click fleet engine all \"allow nginx from work1\""
      exit 1
    fi
    if [[ ! -d "$base"/fleet ]]; then
      error "Please initialize fleet first with ${magenta}one-click fleet --init${reset}"
      exit 1
    fi
    if [[ "$3" != "all" ]]; then
      found=0
      shopt -s nullglob
      state_files=("/etc/one-click/fleet/state"/*.conf)
      shopt -u nullglob
      for file in "${state_files[@]}"; do
        filename="${file##*/}"
        peer_name="${filename%.conf}"
        if [[ "$3" == "$peer_name" ]]; then
          success "$3 found in inventory"
          found=1
        fi
      done
      if [[ "$found" -eq 0 ]]; then
        error "$3 not found in inventory"
        warn "Please use a valid fleet peer"
        exit 1
      fi
    else
      warn "Executing commands on all fleet members"
    fi
    [[ $# == 4 ]] || die 'Quote the complete Fleet rule as one argument.'
    fleet_rule_engine "$3" "$4"
    exit 0
  fi
  if [[ "$2" == "update-keys" ]]; then
    if [[ ! -d "$base"/fleet ]]; then
      error "Please initialize fleet first with ${magenta}one-click fleet --init${reset}"
      exit 1
    fi
    fleet_update_keys
    exit 0
  fi
  if [[ "$2" == "add" ]]; then
    if [[ -z "${3:-}" || -z "${4:-}" ]]; then
      printf '%s\n' \
      "${red}╔════════════════════════════════════════════════════════╗${reset}" \
      "${red}║${reset} ${cyan}Usage:${reset} one-click fleet add 1.2.3.4 web1                ${red}║${reset}" \
      "${red}║${reset}        one-click fleet add 1.2.3.4                     ${red}║${reset}" \
      "${red}╚════════════════════════════════════════════════════════╝${reset}"
      exit 1
    fi
    if [[ ! -f /etc/one-click/write_inventory.sh ]]; then
      error "Fleet not initialized" \
	      "Run ${yellow}one-click fleet --init${reset} first"
	    exit 1
    fi
    while read -r ip; do
      if [[ "$3" == "$ip" ]]; then
        warn "IP $ip is already a fleet member"
        exit 1
      fi
    done < <(find /etc/one-click/fleet/state/ -type f -name '*.conf' -exec sed -n 's/IP=//p' {} \;)
	shopt -s nullglob
    state_files=("/etc/one-click/fleet/state"/*.conf)
    shopt -u nullglob
    for file in "${state_files[@]}"; do
      filename="${file##*/}"
      peer_name="${filename%.conf}"
      if [[ "$4" == "$peer_name" ]]; then
        warn "$4 is already a peer member"
        found=1
      fi
    done
    if [[ ! -d "$base"/fleet ]]; then
      error "Please initialize fleet first with ${magenta}one-click fleet --init${reset}"
      exit 1
    fi
    if ! is_any_ip "$3"; then
      error "'$3' is neither a valid IPv4 nor IPv6 address."
      exit 1
    fi
    fleet_add "$3" "$4" "${5:-22}" "hypervisor" "" "yes"
    exit 0
  fi
  if [[ "$2" == "remove" || "$2" == "rm" || "$2" == "del" || "$2" == "delete" ]]; then
    if [[ -z "${3:-}" ]]; then
      printf '%s\n' \
      "${red}╔════════════════════════════════════════════════════════╗${reset}" \
      "${red}║${reset} ${cyan}Usage:${reset} one-click fleet remove web1                     ${red}║--dns${reset}" \
      "${red}║${reset}        one-click fleet remove peer                     ${red}║${reset}" \
      "${red}╚════════════════════════════════════════════════════════╝${reset}"--dns
      exit 1
    fi
    if [[ ! -f /etc/one-click/write_inventory.sh ]]; then
      error "Fleet not initialized" \
	      "Run ${yellow}one-click fleet --init${reset} first"
	    exit 1
    fi
    if [[ "$3" != "all" ]]; then
      found=0
      shopt -s nullglob
      state_files=("/etc/one-click/fleet/state"/*.conf)
      shopt -u nullglob
      for file in "${state_files[@]}"; do
        filename="${file##*/}"
        peer_name="${filename%.conf}"
        if [[ "$3" == "$peer_name" ]]; then
          success "$3 found in inventory"
          found=1
        fi
      done
      if [[ "$found" -eq 0 ]]; then
        error "$3 not found in inventory"
        warn "Please use a valid fleet peer"
        exit 1
      fi
    else
      warn "Executing commands on all fleet members"
    fi
    fleet_remove "$3"
    exit 0
  fi
  if [[ "$2" == "list" ]]; then
    if [[ ! -f /etc/one-click/write_inventory.sh ]]; then
      error "Fleet not initialized" \
	    "Run ${yellow}one-click fleet --init${reset}"
    fi
    fleet_list
    exit 0
  fi
  if [[ "$2" == "verify" ]]; then
    fleet_verify
    exit 0
  fi
  if [[ "$2" == "update" ]]; then
    if [[ ! -f /etc/one-click/write_inventory.sh ]]; then
      error "Fleet not initialized" \
	    "Run ${yellow}one-click fleet --init${reset} first"
	    exit 1
    fi
    fleet_update
    exit 0
  fi
  if [[ "$2" == "audit" ]]; then
    if [[ ! -f /etc/one-click/write_inventory.sh ]]; then
      error "Fleet not initialized" \
	    "Run ${yellow}one-click fleet --init${reset} first"
	    exit 1
    fi
    fleet_audit
    exit 0
  fi
  if [[ "$2" == "bench" ]]; then
    if [[ ! -f /etc/one-click/write_inventory.sh ]]; then
      error "Fleet not initialized" \
	    "Run ${yellow}one-click fleet --init${reset} first"
	    exit 1
    fi
	shift 2
    version="7"
    exclude_str=""
    while [[ $# -gt 0 ]]; do
    case "$1" in
      -e|--exclude)
        exclude="$2"
        shift 2
        ;;
	  -s|--summary)
	    host="${2:-}"
		geekbench_results "${host:-}"
		exit 0
		;;
      *)
        version="$1"
        shift
        ;;
    esac
  done
  fleet_bench "$version" "${exclude:-}"
    exit 0
  fi
  if [[ "$2" == "status" ]]; then
    if [[ ! -f /etc/one-click/write_inventory.sh ]]; then
      error "Fleet not initialized" \
	    "Run ${yellow}one-click fleet --init${reset} first"
	    exit 1
    fi
    fleet_status
    exit 0
  fi
  if [[ "$2" == "get" ]]; then
    if [[ -z "${3:-}" || -z "${4:-}" || -z "${5:-}" ]]; then
      printf '%s\n' \
      "${red}╔════════════════════════════════════════════════════════╗${reset}" \
      "${red}║${reset} ${cyan}Usage:${reset} one-click fleet get web1 ?  ?                  ${red}║${reset}" \
      "${red}║${reset}        one-click fleet get peer /remote/file /file     ${red}║${reset}" \
      "${red}╚════════════════════════════════════════════════════════╝${reset}"
      exit 1
    fi
    if [[ "$3" != "all" ]]; then
      found=0
      shopt -s nullglob
      state_files=("/etc/one-click/fleet/state"/*.conf)
      shopt -u nullglob
      for file in "${state_files[@]}"; do
        filename="${file##*/}"
        peer_name="${filename%.conf}"
        if [[ "$3" == "$peer_name" ]]; then
          success "$3 found in inventory"
          found=1
        fi
      done
      if [[ "$found" -eq 0 ]]; then
        error "$3 not found in inventory"
        warn "Please use a valid fleet peer"
        exit 1
      fi
    else
      warn "Executing commands on all fleet members"
    fi
    fleet_get "$3" "$4" "$5"
    exit 0
  fi
  if [[ "$2" == "put" ]]; then
    if [[ -z "${3:-}" ||-z "${4:-}" || -z "${5:-}" ]]; then
      printf '%s\n' \
      "${red}╔════════════════════════════════════════════════════════╗${reset}" \
      "${red}║${reset} ${cyan}Usage:${reset} one-click fleet put web1 ? ?                    ${red}║${reset}" \
      "${red}║${reset}        one-click fleet put peer /file /remote/file     ${red}║${reset}" \
      "${red}╚════════════════════════════════════════════════════════╝${reset}"
      exit 1
    fi
    if [[ "$3" != "all" ]]; then
      found=0
      shopt -s nullglob
      state_files=("/etc/one-click/fleet/state"/*.conf)
      shopt -u nullglob
      for file in "${state_files[@]}"; do
        filename="${file##*/}"
        peer_name="${filename%.conf}"
        if [[ "$3" == "$peer_name" ]]; then
          success "$3 found in inventory"
          found=1
        fi
      done
      if [[ "$found" -eq 0 ]]; then
        error "$3 not found in inventory"
        warn "Please use a valid fleet peer"
        exit 1
      fi
    else
      warn "Executing commands on all fleet members"
    fi
    fleet_put "$3" "$4" "$5"
    exit 0
  fi
  if [[ "$2" == "dir" ]]; then
    if [[ -z "${3:-}" || -z "${4:-}" ]]; then
      printf '%s\n' \
      "${red}╔════════════════════════════════════════════════════════╗${reset}" \
      "${red}║${reset} ${cyan}Usage:${reset} one-click fleet dir web1 /dir                   ${red}║${reset}" \
      "${red}║${reset}        one-click fleet dir peer /remote/dir            ${red}║${reset}" \
      "${red}╚════════════════════════════════════════════════════════╝${reset}"
      exit 1
    fi
    rm -f /tmp/fleet_dir_token
    found=0
    shopt -s nullglob
    state_files=("/etc/one-click/fleet/state"/*.conf)
    shopt -u nullglob
    for file in "${state_files[@]}"; do
      filename="${file##*/}"
      peer_name="${filename%.conf}"
      if [[ "$3" == "$peer_name" ]]; then
        success "$3 found in inventory"
        found=1
      fi
    done
    if [[ "$found" -eq 0 ]]; then
      error "$3 not found in inventory"
      warn "Please use a valid fleet peer"
      exit 1
    fi
    fleet_dir "$3" "$4"
    exit 0
  fi
  if [[ "$2" == "raw" ]]; then
    if [[ -z "${3:-}" || -z "${4:-}" ]]; then
      printf '%s\n' \
      "${red}╔════════════════════════════════════════════════════════╗${reset}" \
      "${red}║${reset} ${cyan}Usage:${reset} one-click fleet raw web1 'ls /dir'              ${red}║${reset}" \
      "${red}║${reset}        one-click fleet raw peer 'iptables -S'          ${red}║${reset}" \
      "${red}╚════════════════════════════════════════════════════════╝${reset}"
      exit 1
    fi
    if [[ "$3" != "all" ]]; then
      found=0
      shopt -s nullglob
      state_files=("/etc/one-click/fleet/state"/*.conf)
      shopt -u nullglob
      for file in "${state_files[@]}"; do
        filename="${file##*/}"
        peer_name="${filename%.conf}"
        if [[ "$3" == "$peer_name" ]]; then
          success "$3 found in inventory"
          found=1
        fi
      done
      if [[ "$found" -eq 0 ]]; then
        error "$3 not found in inventory"
        warn "Please use a valid fleet peer"
        exit 1
      fi
    else
      warn "Executing commands on all fleet members"
    fi
    rm -f /tmp/fleet_raw_token
    fleet_raw "$3" "${*:4}"
    exit $?
  fi
  if [[ -n "$2" ]]; then
     printf '%s\n' \
      "${red}╔═══════════════════════ [ ERROR ] ══════════════════════╗${reset}" \
      "${red}║${reset} Unsupported Option: ${yellow}--invalid-flag "$2"${reset}                 ${red}║${reset}" \
      "${red}║${reset} Command aborted. Check syntax parameters.              ${red}║${reset}" \
      "${red}╠════════════════════════════════════════════════════════╣${reset}" \
      "${red}║${reset} ${cyan}Usage:${reset} one-click fleet list                            ${red}║${reset}" \
      "${red}║${reset}        one-click fleet update-keys                     ${red}║${reset}" \
      "${red}╚════════════════════════════════════════════════════════╝${reset}"
     exit 1
  fi
  exit
fi
if [[ "$1" == "--dns" ]]; then
  load_wordpress
  build_vars
  dns_menu
  exit 0
fi
# ==== [INFORMATIONAL]: AUTOMATION CALLS. FIRES FROM HERE ==== ###############################
if [[ "${flag:-}" == "-z" ]] && (( ${non_interactive:-0} )); then
  [[ "$profile_arg" =~ ^[A-Za-z0-9_-][A-Za-z0-9_.-]*$ ]] || die "A valid backup profile is required."
  export non_interactive=1 profile_name="$profile_arg" backup_dest="${backup_dest:-}"
  export config="${profiles%/}/$profile_name.conf"
  [[ -f $config && ! -L $config ]] || die "Backup profile not found."
  load_backup                                                                               ##
  backup                                                                                    ##
  exit 0                                                                                    ##
elif [[ "${flag:-}" == "-x" ]] && (( ${non_interactive:-} )); then                          ##
  export non_interactive=1                                                                  ##
  load_net_repair                                                                           ##
  backup_all_configs                                                                        ##
  exit 0                                                                                    ##
elif [[ "${flag:-}" == "-y" ]] && (( ${non_interactive:-} )); then                          ##
  export non_interactive=1                                                                  ##
  load_recovery                                                                             ##
  recovery_backup                                                                           ##
  exit 0                                                                                    ##
fi                                                                                          ##
# ==== [INFORMATIONAL]: AUTOMATION CALLS. FIRES FROM HERE ==== ###############################
# ==== Module Tab Complete ====
if [[ -d "/usr/share/bash-completion/bash_completion.d" ]]; then
  if [[ ! -f "$tab_complete" ]]; then
    cat <<'EOF'> "$tab_complete"
_one_click() {
  local cur prev
  COMPREPLY=()
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[COMP_CWORD-1]}"
  declare -A cmds

  cmds["backup"]=""
  cmds["bench"]=""
  cmds["bench-sys"]=""
  cmds["cron"]=""
  cmds["engine"]="open flush backup restore raw: allow drop reject delete mask enable disable remember append multiport range sensitive: sensitive-list sensitive-remove: from to audit"
  cmds["net-repair"]=""
  cmds["net"]=""
  cmds["net-info"]=""
  cmds["reinstall"]=""
  cmds["recovery"]=""
  cmds["rule-engine"]="open flush backup restore raw: allow drop reject delete mask enable disable remember append multiport range sensitive: sensitive-list sensitive-remove: from to audit"
  cmds["system"]=""
  cmds["sys-info"]=""
  cmds["system-info"]=""
  cmds["logs"]=""
  cmds["fleet"]=""
  cmds["log-browser"]=""
  cmds["help"]=""
  cmds["menu"]=""
  cmds["uninstall"]=""
  cmds["clone-site"]=""
  cmds["restore-site"]=""
  cmds["--version"]=""
  cmds["--wp-create"]=""
  cmds["--ssl"]=""
  cmds["--wp-admin"]=""
  cmds["--wp"]=""
  cmds["--web-create"]=""
  cmds["--web-admin"]=""
  cmds["--web-backup"]=""
  cmds["--php"]=""
  cmds["--db-admin"]=""
  cmds["--nodejs-create"]=""
  cmds["--nodejs-admin"]=""
  cmds["--dns"]=""
  cmds["--vps"]="'create' 'edit' 'delete' 'reinstall' 'snapshot' 'backup' 'view' 'migrate' 'import' 'export' 'patch' 'info' 'list' 'menu' 'start' 'stop' 'restart' 'pause' 'resume' 'clone' 'console'"
  cmds["--wireguard"]="'add-user' 'add-device' 'add-profile' 'delete-user' 'del-user' 'remove-user' 'rm-user' 'view'"
  cmds["--nextcloud-create"]=""
  cmds["--nextcloud-admin"]=""
  cmds["--proxy"]=""
  cmds["--ssh"]=""
  cmds["--console"]=""
  cmds["--vnc"]=""
  cmds["mv"]=""

  cmds["rule-engine:'open filter' 'open mangle' 'open raw' 'open alias'"]=
  cmds["rule-engine:'flush filter' 'flush mangle' 'flush nat' 'flush all'"]=
  cmds["rule-engine:backup"]=
  cmds["rule-engine:restore"]=
  cmds["rule-engine:'raw:"]=
  cmds["rule-engine:'allow ssh' 'allow range' 'allow http' 'allow https' 'allow cockpit' 'allow smtp'"]=
  cmds["rule-engine:'drop ssh' 'drop http' 'drop https' 'drop cockpit' 'drop smtp'"]=
  cmds["rule-engine:'reject ssh' 'reject http' 'reject https' 'reject cockpit' 'reject smtp'"]=
  cmds["rule-engine:'delete line' 'delete number' 'delete alias' 'delete firewall'"]=
  cmds["rule-engine:mask"]=
  cmds["rule-engine:'enable icmp'"]=
  cmds["rule-engine:'disable icmp"]=
  cmds["rule-engine:alias-create"]=
  cmds["rule-engine:alias-append"]=
  cmds["rule-engine:alias-prune"]=
  cmds["rule-engine:'multiport"]=
  cmds["rule-engine:'range"]=
  cmds["rule-engine:'sensitive:"]=
  cmds["rule-engine:sensitive-list"]=
  cmds["rule-engine:'sensitive-remove:"]=
  cmds["rule-engine:'from"]=
  cmds["rule-engine:'to"]=
  cmds["rule-engine:'audit' 'audit ssh' 'audit block' 'audit unblock' 'audit history' 'audit key' 'audit lookup' 'audit banlist' 'audit jail' 'audit scan' 'audit scan --deep' 'audit scan --remediate'"]=
  cmds["rule-engine:--dry-run"]=""
  cmds["fleet:'init'"]=
  cmds["fleet:'add'"]=
  cmds["fleet:'remove'"]=
  cmds["fleet:'list'"]=
  cmds["fleet:'verify'"]=
  cmds["fleet:'update'"]=
  cmds["fleet:'audit'"]=
  cmds["fleet:'bench' '--exclude' '--summary'"]=
  cmds["fleet:'put'"]=
  cmds["fleet:'get'"]=
  cmds["fleet:'raw'"]=
  cmds["fleet:'status'"]=
  cmds["fleet:'dir'"]=
  cmds["fleet:'update-keys'"]=
  cmds["fleet: 'migrate-master'"]=

  cmds["engine:'open filter' 'open mangle' 'open raw' 'open alias'"]=
  cmds["engine:'flush filter' 'flush mangle' 'flush nat' 'flush all'"]=
  cmds["engine:backup"]=
  cmds["engine:restore"]=
  cmds["engine:'raw:"]=
  cmds["engine:'allow ssh' 'allow range' 'allow http' 'allow https' 'allow cockpit' 'allow smtp'"]=
  cmds["engine:'drop ssh' 'drop http' 'drop https' 'drop cockpit' 'drop smtp'"]=
  cmds["engine:'reject ssh' 'reject http' 'reject https' 'reject cockpit' 'reject smtp'"]=
  cmds["engine:'delete line' 'delete number' 'delete alias' 'delete firewall'"]=
  cmds["engine:mask"]=
  cmds["engine:'enable icmp'"]=
  cmds["engine:'disable icmp"]=
  cmds["engine:alias-create"]=
  cmds["engine:alias-append"]=
  cmds["engine:alias-prune"]=
  cmds["engine:'multiport"]=
  cmds["engine:'range"]=
  cmds["engine:'sensitive:"]=
  cmds["engine:sensitive-list"]=
  cmds["engine:'sensitive-remove:"]=
  cmds["engine:'from"]=
  cmds["engine:'to"]=
  cmds["engine:'audit' 'audit ssh' 'audit block' 'audit unblock' 'audit history' 'audit key' 'audit lookup' 'audit banlist' 'audit jail' 'audit scan' 'audit scan --deep' 'audit scan --remediate'"]=
  cmds["engine:--dry-run"]=""

  if [[ "$prev" == "--ssh" || "$prev" == "--console" ]]; then
    hosts=$(
      ansible all \
        -i /etc/one-click/fleet/inventory.yml \
        --list-hosts 2>/dev/null |
        tail -n +2
    )
    COMPREPLY=( $(compgen -W "$hosts" -- "$cur") )
    return 0
  fi

  _complete_tree() {
    local path="$1"
    local cur="$2"
    local possible=""
    local prefix
    for k in "${!cmds[@]}"; do
      prefix="${k%%:*}"
      if [[ "$k" == "$path"* || "$path" == "" ]]; then
        local sub="${k#*:}"
        if [[ "$sub" == "$k" ]]; then
          possible+="$prefix "
        else
          if [[ "$prefix" == "${path##*:}" ]]; then
             possible+="$sub "
          fi
        fi
      fi
    done
    COMPREPLY=( $(compgen -W "$possible" -- "$cur") )
  }
  local path=""
  for ((i=1; i<COMP_CWORD; i++)); do
    path+="${COMP_WORDS[i]}:"
  done
  path="${path%:}"
  _complete_tree "$path" "$cur"
}
complete -F _one_click one-click
EOF
  fi
elif [[ -d "/usr/share/bash-completion/completions/" ]]; then
  if [[ ! -f "$tab_complete2" ]]; then
    cat <<'EOF'> "$tab_complete2"
_one_click() {
  local cur prev
  COMPREPLY=()
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[COMP_CWORD-1]}"
  declare -A cmds

  cmds["backup"]=""
  cmds["bench"]=""
  cmds["bench-sys"]=""
  cmds["cron"]=""
  cmds["engine"]="open flush backup restore raw: allow drop reject delete mask enable disable remember append multiport range sensitive: sensitive-list sensitive-remove: from to audit"
  cmds["net-repair"]=""
  cmds["net"]=""
  cmds["net-info"]=""
  cmds["reinstall"]=""
  cmds["recovery"]=""
  cmds["rule-engine"]="open flush backup restore raw: allow drop reject delete mask enable disable remember append multiport range sensitive: sensitive-list sensitive-remove: from to audit"
  cmds["system"]=""
  cmds["sys-info"]=""
  cmds["system-info"]=""
  cmds["logs"]=""
  cmds["log-browser"]=""
  cmds["help"]=""
  cmds["fleet"]=""
  cmds["menu"]=""
  cmds["uninstall"]=""
  cmds["clone-site"]=""
  cmds["restore-site"]=""
  cmds["--version"]=""
  cmds["--wp-create"]=""
  cmds["--ssl"]=""
  cmds["--wp-admin"]=""
  cmds["--wp"]=""
  cmds["--web-create"]=""
  cmds["--web-backup"]=""
  cmds["--web-admin"]=""
  cmds["--php"]=""
  cmds["--db-admin"]=""
  cmds["--nodejs-create"]=""
  cmds["--nodejs-admin"]=""
  cmds["--dns"]=""
  cmds["--vps"]="'create' 'edit' 'delete' 'reinstall' 'snapshot' 'backup' 'view' 'migrate' 'import' 'export' 'patch' 'info' 'list' 'menu' 'start' 'stop' 'restart' 'pause' 'resume' 'clone' 'console'"
  cmds["--nextcloud-create"]=""
  cmds["--nextcloud-admin"]=""
  cmds["--wireguard"]="'add-user' 'add-device' 'add-profile' 'delete-user' 'del-user' 'remove-user' 'rm-user' 'view'"
  cmds["--proxy"]=""
  cmds["--ssh"]=""
  cmds["--console"]=""
  cmds["--vnc"]=""
  cmds["mv"]=""

  cmds["rule-engine:'open filter' 'open mangle' 'open raw' 'open alias'"]=
  cmds["engine:'show alias'"]=
  cmds["rule-engine:'flush filter' 'flush mangle' 'flush nat' 'flush all'"]=
  cmds["rule-engine:backup"]=
  cmds["rule-engine:restore"]=
  cmds["rule-engine:'raw:"]=
  cmds["rule-engine:'allow ssh' 'allow range' 'allow http' 'allow https' 'allow cockpit' 'allow smtp'"]=
  cmds["rule-engine:'drop ssh' 'drop http' 'drop https' 'drop cockpit' 'drop smtp'"]=
  cmds["rule-engine:'reject ssh' 'reject http' 'reject https' 'reject cockpit' 'reject smtp'"]=
  cmds["rule-engine:'delete line' 'delete number' 'delete alias' 'delete firewall'"]=
  cmds["rule-engine:mask"]=
  cmds["rule-engine:'enable icmp'"]=
  cmds["rule-engine:'disable icmp"]=
  cmds["rule-engine:alias-create"]=
  cmds["rule-engine:alias-append"]=
  cmds["rule-engine:alias-prune"]=
  cmds["rule-engine:'multiport"]=
  cmds["rule-engine:'range"]=
  cmds["rule-engine:'sensitive:"]=
  cmds["rule-engine:sensitive-list"]=
  cmds["rule-engine:'sensitive-remove:"]=
  cmds["rule-engine:'from"]=
  cmds["rule-engine:'to"]=
  cmds["rule-engine:'audit' 'audit ssh' 'audit block' 'audit unblock' 'audit history' 'audit key' 'audit lookup' 'audit banlist' 'audit jail' 'audit scan' 'audit scan --deep' 'audit scan --remediate'"]=
  cmds["rule-engine:--dry-run"]=""
  cmds["fleet:'init'"]=
  cmds["fleet:'add'"]=
  cmds["fleet:'remove'"]=
  cmds["fleet:'list'"]=
  cmds["fleet:'verify'"]=
  cmds["fleet:'update'"]=
  cmds["fleet:'audit'"]=
  cmds["fleet:'bench' '--exclude' '--summary'"]=
  cmds["fleet:'put'"]=
  cmds["fleet:'get'"]=
  cmds["fleet:'raw'"]=
  cmds["fleet:'status'"]=
  cmds["fleet:'dir'"]=
  cmds["fleet:'update-keys'"]=
  cmds["fleet: 'engine'"]=
  cmds["fleet: 'migrate-master'"]=
  cmds["fleet: '--sync'"]=

  cmds["engine:'open filter' 'open mangle' 'open raw'"]=
  cmds["engine:'show alias'"]=
  cmds["engine:'flush filter' 'flush mangle' 'flush nat' 'flush all'"]=
  cmds["engine:backup"]=
  cmds["engine:restore"]=
  cmds["engine:'raw:"]=
  cmds["engine:'allow ssh' 'allow range' 'allow http' 'allow https' 'allow cockpit' 'allow smtp'"]=
  cmds["engine:'drop ssh' 'drop http' 'drop https' 'drop cockpit' 'drop smtp'"]=
  cmds["engine:'reject ssh' 'reject http' 'reject https' 'reject cockpit' 'reject smtp'"]=
  cmds["engine:'delete line' 'delete number' 'delete alias' 'delete firewall'"]=
  cmds["engine:mask"]=
  cmds["engine:'enable icmp'"]=
  cmds["engine:'disable icmp"]=
  cmds["engine:alias-create"]=
  cmds["engine:alias-append"]=
  cmds["engine:alias-prune"]=
  cmds["engine:'multiport"]=
  cmds["engine:'range"]=
  cmds["engine:'sensitive:"]=
  cmds["engine:sensitive-list"]=
  cmds["engine:'sensitive-remove:"]=
  cmds["engine:'from"]=
  cmds["engine:'to"]=
  cmds["engine:audit"]=
  cmds["engine:'audit' 'audit ssh' 'audit block' 'audit unblock' 'audit history' 'audit key' 'audit lookup' 'audit banlist' 'audit jail' 'audit scan' 'audit scan --deep' 'audit scan --remediate'"]=
  cmds["engine:--dry-run"]=""
  if [[ "$prev" == "--ssh" || "$prev" == "--console" ]]; then
    hosts=$(
      ansible all \
        -i /etc/one-click/fleet/inventory.yml \
        --list-hosts 2>/dev/null |
        tail -n +2
    )
    COMPREPLY=( $(compgen -W "$hosts" -- "$cur") )
    return 0
  fi
    _complete_tree() {
      local path="$1"
      local cur="$2"
      local possible=""
      local prefix
      for k in "${!cmds[@]}"; do
        prefix="${k%%:*}"
        if [[ "$k" == "$path"* || "$path" == "" ]]; then
          local sub="${k#*:}"
          if [[ "$sub" == "$k" ]]; then
            possible+="$prefix "
          else
            if [[ "$prefix" == "${path##*:}" ]]; then
              possible+="$sub "
            fi
          fi
        fi
      done
      COMPREPLY=( $(compgen -W "$possible" -- "$cur") )
    }
    local path=""
    for ((i=1; i<COMP_CWORD; i++)); do
      path+="${COMP_WORDS[i]}:"
    done
    path="${path%:}"
    _complete_tree "$path" "$cur"
}
complete -F _one_click one-click
EOF
  fi
fi
if [[ "$1" == "cron" || "$1" =~ log.* || "$1" =~ net(-(repair|info))? || "$1" =~ --[a-z]+(-admin)?$ ]]; then
  seen=1
fi
map_one_click() {
  for i in "$@"; do
    case "$i" in
      backup)             echo "--backup"      ;;
      bench)              echo "--bench"       ;;
      bench-sys)          echo "-bench-cpu"    ;;
      engine)             echo "$i"            ;;
      net-repair|repair)         echo "--repair"      ;;
      net)                echo "--net"         ;;
      net-info)           echo "--net"         ;;
      reinstall)          echo "--reinstall"   ;;
      recovery|boot-recovery)           echo "--recovery"    ;;
      rule-engine)        echo "$i"            ;;
      cron)               echo "--cron"        ;;
      logs)               echo "--log"         ;;
      log-browser)        echo "--log"         ;;
      uninstall)          echo "--uninstall"   ;;
      update)             echo "--update"      ;;
      --wp-admin)         echo "-wm"           ;;
      --wp-create)        echo "-wp"           ;;
      --web-create)       echo "-st"           ;;
      --web-admin|--web-backup)        echo "-st-backup"    ;;
      --php)              echo "-php"          ;;
      --nodejs-create)    echo "-nodejs"       ;;
      --nodejs-admin)     echo "-njs-admin"    ;;
      --dns)              echo "-dns"          ;;
      --nextcloud-create) echo "-nextcloud"    ;;
      --nextcloud-admin)  echo "-next-admin"   ;;
      --ssl)              echo "-ssl"          ;;
      --wp|--wp-backup)               echo "-backup"       ;;
      *)                  echo "$i"            ;;
    esac
  done
}
if [[ ! -s $manpage ]]; then
  mkdir -p "$man_dir"
  fetch_module one-click.1 "$manpage" ""
  sed -i "s/@VERSION@/$version/g;s/@DATE@/$(date +%Y-%m-%d)/g" "$manpage"
fi
# ==== Install ====
if ! command -v 'one-click' >/dev/null 2>&1; then
  if [[ ! -f /usr/local/bin/one-click ]]; then
    install_self
    exec '/usr/local/bin/one-click' "$@"
  fi
fi
set -- "$(map_one_click "$1")" "${@:2}"
if [[ -d "/usr/share/bash-completion/bash_completion.d" ]]; then
  source "$tab_complete"
elif [[ -d "/usr/share/bash-completion/completions/" ]]; then
  source "$tab_complete2"
else
  die "Dependancy not handled"
fi
# ==== Install dependancies ====
mkdir -p "${log_dir:-}" "${base:-}"
touch "$secret_key" "$manpage" "${log_error_file:-}" "${log_file:-}"
chmod 640 "${log_file:-}" "${log_error_file:-}"
build_vars
init_secret_key
# ==== Fall immediately into the TMUX session to run the script ====
session="one-click"
arg="$*"
flag="seen"
if [[ $1 != setup && -t 0 && -t 1 && -z "${!flag:-}" ]]; then
  # ==== If session already exists, don't relaunch ====
  if tmux has-session -t "$session" 2>/dev/null; then
    echo "One-Click is already running."
    echo "${cyan}Attach with: tmux attach -t ${session}${reset}"
    exit 1
  fi
  if [[ -f "$path" ]]; then
   chmod +x "${path:?Path not set}"
  fi
  printf '%s' "Launching a TMUX session for One-Click"
  for i in {1..13}; do printf '.'; sleep 0.3; done
  echo
  printf -v menu_cmd '%q ' env seen=1 bash "$path" "$@"
  exec tmux new-session -s "$session" "$menu_cmd"
fi
#################################*******************#################################
#################################* RUN MAIN SCRIPT *#################################
#################################*******************#################################
if [[ $# -gt 0 ]]; then
  case "${1:-}" in
    -b|--backup)
      load_backup
      rsync_rclone
      shift
      ;;
    -c|--bench)
      load_ocb
      if [[ "${2:-}" == --check-api ]]; then
        ocb_check_api "${@:3}"
      elif [[ "${2:-}" == --retry-publish ]]; then
        ocb_retry_publish
      else
        run_ocb_pipe "${2:-}"
      fi
      ;;
    -bench-cpu)
      load_ocb
      cpu_sys "${2:-}"
      ;;
    -d|--pv-drain)
      load_pv_drain
      ;;
    -e|--engine)
      load_rule_engine
      rule_engine
      ;;
    -i|--reinstall)
      load_reinstall
      os_reinstall_run
      shift
      ;;
    -n|--net)
      load_net_repair
      health_check
      shift
      ;;
    -r|--repair)
      load_net_repair
      fix_network
      shift
      ;;
    -p|--recovery)
      load_recovery
      recovery_menu
      shift
      ;;
    --log)  log_browser_menu ;;
    --cron) cron_menu        ;;
    -u|--uninstall)
      if command -v one-click >/dev/null 2>&1; then
        warn "This will completely remove One-Click and all related files."
        read -rp "${cyan}Are you sure? ${yellow}[y|n]:${reset} " uninstall_confirm
        case "${uninstall_confirm,,}" in y|yes) ;; *) die "Uninstall aborted." ;; esac
        work_dir=$(mktemp -d)
        trap 'rm -rf -- "$work_dir"' EXIT
        state_dir="$base/state"
        [[ -d "$state_dir" ]] || die "Installation state is missing: $state_dir"
        declare -A protected=() managed_vhosts=()
        for state in "$state_dir"/*.state; do
          [[ -f "$state" ]] || continue
          while IFS= read -r line; do
            case "$state" in
              */nginx.state|*/apache2.state|*/httpd.state)
                [[ "$line" != *"  -" ]] || continue
                [[ "$line" =~ ^[[:xdigit:]]{64}[[:space:]][[:space:]](/.*)$ ]] ||
                  die "Cannot safely interpret a web configuration path in $state"
                protected["${BASH_REMATCH[1]}"]=1
                ;;
              */systemd_paths.state)
                [[ -z "$line" ]] || protected["/etc/systemd/system/$line"]=1
                ;;
              *)
                read -ra fields <<< "$line"
                for field in "${fields[@]}"; do
                  [[ "$field" != /* ]] || protected["$field"]=1
                done
                ;;
            esac
          done < "$state"
        done
        site_dirs=()
        for source_dir in "$base/wordpress" "$base/sites" "$base/apps/nodejs" "$base/nextcloud"; do
          [[ -d "$source_dir" ]] || continue
          site_dirs+=("$source_dir")
          find "$source_dir" -mindepth 2 -maxdepth 2 -type f -name meta.conf -print0 > "$work_dir/metadata"
          while IFS= read -r -d '' meta; do
            while IFS= read -r line; do
              [[ "$line" == VHOST=/* ]] && managed_vhosts["${line#VHOST=}"]=1
            done < "$meta"
          done < "$work_dir/metadata"
        done
        web_config=""
        if (( ${#site_dirs[@]} )); then
          for conf in /etc/nginx/nginx.conf /etc/apache2/apache2.conf /etc/httpd/conf/httpd.conf; do
            case "$conf" in
              /etc/httpd/*) web_dir=/etc/httpd ;;
              *) web_dir=${conf%/*} ;;
            esac
            if [[ -d "$web_dir" ]]; then web_config="$conf"; break; fi
          done
        fi
        wg_files=()
        if [[ -f /etc/wireguard/one-click.conf || -f /etc/wireguard/one-click.conf_uninstalled ]]; then
          for file in /etc/wireguard/{one-click.conf,oc_private.key,oc_public.key}; do
            [[ -f "$file" ]] || continue
            [[ ! -e "${file}_uninstalled" && ! -L "${file}_uninstalled" ]] ||
              die "WireGuard backup already exists: ${file}_uninstalled"
            wg_files+=("$file")
          done
        fi
        protected[/var/www]=1
        for file in /etc/wireguard/{one-click.conf,oc_private.key,oc_public.key}; do
          protected["$file"]=1
          protected["${file}_uninstalled"]=1
        done
        if [[ -n "$web_config" ]]; then
          protected["$web_config"]=1
          protected["$web_config.one-click.bak"]=1
        fi
        declare -A protected_parent=()
        for file in "${!protected[@]}"; do
          while [[ "${file%/*}" == /* ]]; do
            file=${file%/*}
            protected_parent["$file"]=1
          done
        done
        ledger="$base/virtualization/inventory.json"
        if [[ -e "$ledger" ]] && ! jq -e 'type == "array" and length == 0' "$ledger" >/dev/null; then
          die "VPS records exist or inventory is unreadable. Preserve the guests before uninstalling."
        fi
        for vps_data in "$base/virtualization/storage" "$base/virtualization/backups"; do
          [[ -d "$vps_data" ]] || continue
          vps_entry=$(find "$vps_data" -mindepth 1 -print -quit) || die "Cannot check $vps_data for guest data."
          [[ -z $vps_entry ]] || die "Preserve the guest data in $vps_data before uninstalling."
        done
        owned=("$base" "$manpage" "$cache_dir" /usr/local/bin/one-click "$log_dir" "$tab_complete" "$tab_complete2")
        for file in /etc/cron.d/db-manager /etc/cron.d/one-click-{wp-backups*,static-backups*,remote-backup-*,uptime-monitor*,sitemap_robots,letsencrypt} /etc/cron.d/one-click_{wp,static}-web-monitor_*; do
          [[ -f $file && ! -L $file ]] || continue
          grep -Eq '/(etc|var/cache|usr/local/bin)/one-click(/|[[:space:]]|$)' "$file" && owned+=("$file")
        done
        : >"$work_dir/candidates"
        for root in /etc/nginx/sites-enabled /etc/nginx/conf.d /etc/apache2/sites-enabled /etc/httpd/conf.d; do
          [[ -d $root ]] || continue
          find "$root" -maxdepth 1 \( -type f -o -type l \) -print0 >>"$work_dir/candidates"
        done
        while IFS= read -r -d '' file; do
          resolved=$(realpath -m -- "$file")
          [[ ! ${protected["$file"]+yes} && ! ${protected["$resolved"]+yes} &&
             ! ${protected_parent["$file"]+yes} ]] || continue
          case "$file" in
            /etc/nginx/sites-enabled/*|/etc/nginx/conf.d/*|/etc/apache2/sites-enabled/*|/etc/httpd/conf.d/*)
              [[ ${managed_vhosts["$file"]+yes} || ${managed_vhosts["$resolved"]+yes} ]] || continue
              ;;
          esac
          owned+=("$file")
        done < "$work_dir/candidates"
        printf '%s\0' "${owned[@]}" | sort -zu > "$work_dir/removals"
        printf '%s\n' "Uninstall preview"
        for source_dir in "${site_dirs[@]}"; do printf '  Preserve %q/ in /var/www/\n' "$source_dir"; done
        if [[ -n "$web_config" ]]; then
          printf '  Restore %q from %q if available\n' "$web_config" "$web_config.one-click.bak"
        fi
        for file in "${wg_files[@]}"; do printf '  Move %q to %q\n' "$file" "${file}_uninstalled"; done
        printf '%s\n' "  Disable IDS scanner automation"
        while IFS= read -r -d '' target; do printf '  Remove %q\n' "$target"; done < "$work_dir/removals"
        read -rp "${cyan}[USER]${reset} Proceed with deletion? (y|n): " confirm
        case "${confirm,,}" in y|yes) ;; *) echo "Aborted."; exit 0 ;; esac
        for source_dir in "${site_dirs[@]}"; do
          rsync -a --ignore-existing -- "$source_dir/" /var/www/ ||
            die "Could not preserve $source_dir in /var/www. Source retained."
        done
        for source_dir in "${site_dirs[@]}"; do
          differences=$(rsync -rlDcn --itemize-changes -- "$source_dir/" /var/www/) ||
            die "Could not verify $source_dir in /var/www. Source retained."
          [[ -z "$differences" ]] || die "Contents differ in /var/www for $source_dir. Source retained."
        done
        if [[ -n "$web_config" ]]; then
          if [[ -f "$web_config.one-click.bak" ]]; then
            mv -f -- "$web_config.one-click.bak" "$web_config"
          else
            warn "Default config backup missing. Please check $web_config manually."
          fi
        fi
        for file in "${wg_files[@]}"; do mv -- "$file" "${file}_uninstalled"; done
        python3 /var/cache/one-click/scanner.py --uninstall --yes
        while IFS= read -r -d '' target; do
          rm -rf --one-file-system -- "$target"
        done < "$work_dir/removals"
        printf '%s\n' "One-Click has been uninstalled."
        exit 0
      fi
      ;;
    -backup)
      load_wordpress
      wp_backup_interactive
      exit 0
      ;;
    -restore)
      load_wordpress
      wp_restore_interactive
      exit 0
      ;;
    -wp)
      load_wordpress
      run_script
      exit 0
      ;;
    -st)
      load_wordpress
      create_static_site
      exit 0
      ;;
    -wm)
      load_wordpress
      wp_menu
      exit 0
      ;;
    -st-backup)
      load_wordpress
      static_backup_interactive
      exit 0
      ;;
    -st-restore)
      load_wordpress
      static_restore_interactive
      exit 0
      ;;
    -nodejs)
      load_wordpress
      app_create_nodejs
      exit 0
      ;;
    -njs-admin)
      load_wordpress
      clear
      apps_menu nodejs
      exit 0
      ;;
    -nextcloud)
      load_wordpress
      install_nextcloud
      ;;
    -next-admin)
      load_wordpress
      used_app=nextcloud
      nextcloud_menu
      ;;
    -ssl)
      load_wordpress
      install_letsencrypt
      exit 0
      ;;
    -dns)
      load_wordpress
      clear
      dns_menu
      exit 0
      ;;
    -php)
      load_wordpress
      clear
      php_menu
      exit 0
      ;;
    # ==== [INFORMATIONAL]: AUTOMATION CALLS. DOES NOT FIRE FROM HERE ##
    -x) load_net_repair && backup_all_configs ;; ### ### ###  ### #   # ### # #          ##
    -y) load_recovery && recovery_backup ;; # # # # ###  #   #   # #   ##           ##
    -z)
      load_backup
      profile_name="${profile_arg:-$(current_profile)}"
      [[ "$profile_name" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$ ]] || die "A valid backup profile is required."
      config="$profiles_dir/$profile_name.conf"
      [[ -s "$config" && ! -L "$config" ]] || die "Configure the selected backup profile with one-click backup."
      backup
      ;;
    *)
      if [[ "$1" == "setup" ]]; then
        exit_code=0
        printf '%s\n' \
"  ___                 ____ _ _      _
 / _ \ _ __   ___    / ___| (_) ___| | __
| | | | '_ \ / _ \  | |   | | |/ __| |/ /
| |_| | | | |  __/  | |___| | | (__|   <
 \___/|_| |_|\___|   \____|_|_|\___|_|\\_\\

 ___           _        _ _          _
|_ _|_ __  ___| |_ __ _| | | ___  __| |
 | || '_ \\/ __| __/ _\` | | |/ _ \\/ _\` |
 | || | | \\__ \\ || (_| | | |  __/ (_| |
|___|_| |_|___/\\__\\__,_|_|_|\\___|\\__,_|"
        ledger="$base/virtualization/inventory.json"
        if [[ -f $ledger && ! -L $ledger ]]; then
          chmod 600 "$ledger"
          if jq -e 'type == "array" and any(.[]; has("password"))' "$ledger" >/dev/null; then
            tmp_ledger=$(mktemp "$ledger.XXXXXXXX")
            jq 'map(del(.password))' "$ledger" > "$tmp_ledger" && mv -f "$tmp_ledger" "$ledger" ||
              { rm -f "$tmp_ledger"; die "Could not remove old password fields from the VPS inventory."; }
          fi
        fi
        if [[ -f "$fleet_root/.initialized" && -f "$fleet_root/controller.env" ]]; then
          chmod 700 "$fleet_root/state"
          find "$fleet_root/state" -type f -name '*.conf' -exec chmod 600 {} +
          fleet_write_inventory
          bash -n "$base/write_inventory.sh"
          bash "$base/write_inventory.sh"
          fleet_write_playbooks
        fi
        migrate_site_cron_jobs || warn "Some legacy site schedules require review. See the warnings above."
        guard_unit=/etc/systemd/system/one-click-guard.service
        if [[ -f $guard_unit && ! -L $guard_unit ]] &&
           grep -Fxq 'ExecStart=/bin/bash /var/cache/one-click/wordpress.sh --monitor' "$guard_unit" &&
           systemctl is-active --quiet one-click-guard.service; then
          if grep -Fxq 'After=network.target nls.target' "$guard_unit" && ! grep -q '^Environment=TERM=' "$guard_unit"; then
            web_guard_init || die "Could not update the running web guard."
          else
            systemctl try-restart one-click-guard.service || die "Could not refresh the running web guard."
          fi
        fi
        success "Setup Completed Successfully"
        exit 0
      elif [[ "${1:-}" == "peer" ]]; then
        success "Import of backup successful to $sys_ip"
        sleep 5
        ( sleep 0.5 && tmux kill-session -t "one-click" ) & exit 0
      else
        error "Unknown option: $1"
        exit 2
      fi
      printf '%s\n' \
        "$(tput smul)Usage:$(tput rmul) $(tput setaf 11)one-click$(tput sgr 0) $(tput setaf 4)[ARG]$(tput sgr 0)" \
        " " "$(tput smul)Options:$(tput rmul)                $(tput smul)Description$(tput rmul)" \
        "  reinstall               OS reinstallation" \
        "  backup                  Backup with rsync + rclone" \
        "  bench                   Benchmarking tool automates the execution of tests" \
        "  bench --check-api V ID  Check lookup and authentication without publishing." \
        "  bench --retry-publish   Retry a failed upload of the latest saved result." \
      "  bench-sys               Run only geekbench/sysbench benchmark." \
        "  (engine|rule-engine)    Converts natural language into iptables commands" \
        "  menu                    Central menu with direct access to most tools." \
        "  recovery                Boot partition backup + recovery tool (BIOS, UEFI, GRUB)" \
        "  fleet                   Run remote commands to your fleet of registered servers" \
        "  net-repair              Repair network (Includes snapshots and backup of network files)" \
        "  net                     View network stats" \
        "  (system|sys-info)       System Information" \
        "  (log-browser|logs)      System Log File Browswer" \
        "  cron                    Configure a cron job" \
        "  help                    Show this help message" \
        "  uninstall               Remove one-click and all associated files and configurations." \
        "  clone-site              Clone any website/app to any of your fleet peers" \
        "  restore-site            Package and restore from a fleet peer remote site/app to localhost" \
        "  mv                      Move directory and contents to fleet member." \
        "  --web-admin             Create a backup of selected static site." \
        "  --web-create            Install a blank static html or php website." \
        "  --wp                    Basic wordpress and cron management." \
        "  --wp-admin              Manage all aspects of wordpress such as staging, backups and SSL" \
        "  --wp-create             Install Wordpress with either nginx or apache." \
        "  --nodejs-admin          Start, stop and manage app." \
        "  --nodejs-create         Install a NodeJS app with either nginx or apache." \
        "  --nextcloud-create      Create a new instance of an isolated Nextcloud" \
        "  --nextcloud-admin       Manage Nextcloud instances" \
        "  --wireguard             Enable external devices access to your secure internal mesh." \
        "  --db-admin              Manage Databases and create temp front end if needed." \
        "  --proxy                 Routes public web traffic or custom TCP streams safely through the NAT fleet hypervisor" \
        "  --ssh <peer_name>       Connect directly to a peer via ssh." \
        "  --dns                   Manage DNS with Cloudflare" \
        "  --ssl                   Install SSL for wordpress or any other virtual host." \
        "  --php                   Manage system-wide or per site php settings." \
        "  --vps                   Deploy, edit and delete NAT and public KVM VPS deployments." \
        "  --console               Start a serial console session to any VPS from controller." \
        "  --vnc                   Start an ephemeral NoVNC to a VPS." \
        "  --permission-repair     Repair web hosting permissions across sites, php, databases and backups" \
        "  --version               Check version" \
        " " "$(tput smul)Examples:$(tput rmul)" \
        "  $(tput setaf 3)one-click $(tput setaf 4)net-repair$(tput sgr 0)    Run network repair" \
        "  $(tput setaf 3)one-click $(tput setaf 4)backup$(tput sgr 0)        Backup + Restore Tool" " " "Version: $version"
        sleep 30
        ( sleep 0.5 && tmux kill-session -t "one-click" ) & exit 0
      ;;
  esac
fi
