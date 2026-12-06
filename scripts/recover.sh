#!/usr/bin/env bash
#
# recover.sh
#
# Recovers an existing btrfs+LUKS+preservation NixOS from an external ISO
# without reformatting anything. Use this script for boot freezes or when
# the user environment is too broken to run nixos-rebuild.
#
# Usage: ./recover.sh

set -o errexit
set -o nounset
set -o pipefail

DEFAULT_FLAKE="github:xuwyn/nix-config"
DEFAULT_MAPPER_NAME="cryptroot"
PROFILES_DIR="/mnt/nix/var/nix/profiles"

# Mounting order matters: parent dirs before children
declare -A SUBVOLS=(
  [root]="/"
  [nix]="/nix"
  [persist]="/persist"
)

# yes/no with optional default
function yesno() {
  local prompt="$1" default="${2:-}" hint="[y/n]" yn
  case $default in
  y) hint="[Y/n]" ;;
  n) hint="[y/N]" ;;
  esac

  while true; do
    read -rp "$prompt $hint " yn
    yn="${yn:-$default}" # empty input -> default
    case $yn in
    [Yy]*)
      echo "y"
      return
      ;;
    [Nn]*)
      echo "n"
      return
      ;;
    *) echo "Please answer yes or no." >&2 ;;
    esac
  done
}

function require_root_priv() {
  if [[ $EUID -eq 0 ]]; then
    echo "Don't run this as root directly -- it calls sudo where needed." >&2
    exit 1
  fi
}

function check_nixos_install_tools() {
  if command -v nixos-install &>/dev/null; then
    return
  fi
  echo "nixos-install not found on this system!"

  if [[ "$0" == /proc/self/fd/* || "$0" == /dev/fd/* ]]; then
    echo "To run this script as a one-liner, please wrap it in a nix shell like this:"
    echo
    echo "  nix shell nixpkgs#nixos-install-tools --command bash <(curl -fsSL <script-url>)"
    echo
    exit 1
  fi

  echo "Start a nix shell with nixos-install-tools."
  exec nix shell nixpkgs#nixos-install-tools --command bash "$0"
}

function select_disk_partitions() {
  echo "Current block devices:"
  lsblk -f
  echo

  read -rp "Enter the /boot (ESP) partition (e.g. /dev/sda1): " BOOTDISK
  read -rp "Enter the LUKS-encrypted root partition (e.g. /dev/sda2): " LUKSDISK

  if [[ ! -b "$BOOTDISK" ]]; then
    echo "Error: $BOOTDISK is not a block device." >&2
    exit 1
  fi
  if [[ ! -b "$LUKSDISK" ]]; then
    echo "Error: $LUKSDISK is not a block device." >&2
    exit 1
  fi
}

function open_luks() {
  local mapper_name
  read -rp "Mapper name to use (default: $DEFAULT_MAPPER_NAME): " mapper_name
  mapper_name="${mapper_name:-$DEFAULT_MAPPER_NAME}"

  if [[ -e "/dev/mapper/$mapper_name" ]]; then
    echo "Mapper /dev/mapper/$mapper_name already open, reusing."
  else
    echo "Decrypting $LUKSDISK -> /dev/mapper/$mapper_name"
    sudo cryptsetup luksOpen "$LUKSDISK" "$mapper_name"
  fi

  MAPPER_DEV="/dev/mapper/$mapper_name"
}

function mount_subvols() {
  echo "Mounting btrfs subvolumes"

  # root first, since everything else nests under /mnt
  sudo mkdir -p /mnt
  sudo mount -o subvol=root "$MAPPER_DEV" /mnt

  for subvol in "${!SUBVOLS[@]}"; do
    [[ "$subvol" == "root" ]] && continue
    local mountpoint="/mnt${SUBVOLS[$subvol]}"
    sudo mkdir -p "$mountpoint"
    sudo mount -o "subvol=$subvol" "$MAPPER_DEV" "$mountpoint"
  done

  sudo mkdir -p /mnt/boot
  sudo mount "$BOOTDISK" /mnt/boot
}

function restore_secrets() {
  echo "Restoring host identity/secrets so nixos-install can find them"

  if [[ -d /mnt/persist/etc/ssh ]]; then
    sudo cp -r /mnt/persist/etc/ssh /mnt/etc/
  else
    echo "  (no /persist/etc/ssh found, skipping)" >&2
  fi

  if [[ -f /mnt/persist/etc/machine-id ]]; then
    sudo cp /mnt/persist/etc/machine-id /mnt/etc/
  else
    echo "  (no /persist/etc/machine-id found, skipping)" >&2
  fi
}

# Thanks iynaix! <3
# https://github.com/iynaix/dotfiles/blob/dcb6b5f3101d26575b0aa45cd7f4714ec8a6504e/recover.sh#L22
# select_from_list "Prompt text" item1 item2 item3 ...
# Prints the selected item to stdout. Menu and prompts go to stderr.
select_from_list() {
  local prompt="$1"
  shift
  local items=("$@")
  local selection

  if [ "${#items[@]}" -eq 0 ]; then
    echo "No items provided for selection" >&2
    return 1
  fi

  echo -e "\n$prompt\n" >&2
  for i in "${!items[@]}"; do
    printf "%d) %s\n" $((i + 1)) "${items[i]}" >&2
  done

  while true; do
    echo "" >&2
    read -rp "Enter a number (1-${#items[@]}): " selection
    if [[ "$selection" =~ ^[0-9]+$ ]] && ((selection >= 1 && selection <= ${#items[@]})); then
      printf '%s\n' "${items[selection - 1]}"
      return 0
    fi
    echo "Invalid selection. Please enter a number between 1 and ${#items[@]}." >&2
  done
}

function has_local_generations() {
  compgen -G "$PROFILES_DIR/system-*-link" >/dev/null
}

function run_local_generation() {
  local generations sel gen_num generation_dir

  # newest first
  mapfile -t generations < <(sudo env "PATH=$PATH" nix-env --list-generations --profile "$PROFILES_DIR/system" | tac)
  sel=$(select_from_list "Available generations:" "${generations[@]}") || exit 1
  gen_num=$(awk '{print $1}' <<<"$sel") # ignore leading space
  generation_dir=$(readlink "$PROFILES_DIR/system-${gen_num}-link")

  echo "Re-installing NixOS from generation $gen_num"
  sudo env "PATH=$PATH" nixos-install \
    --root /mnt \
    --no-root-password \
    --system "$generation_dir"
}

function run_rebuild() {
  local flake_ref host git_rev flake_uri

  read -rp "Enter flake path/URL (default: $DEFAULT_FLAKE): " flake_ref
  flake_ref="${flake_ref:-$DEFAULT_FLAKE}"

  read -rp "Enter hostname to install (e.g. mango): " host
  if [[ -z "$host" ]]; then
    echo "Error: hostname is required." >&2
    exit 1
  fi

  if [[ "$flake_ref" == /* || "$flake_ref" == .* ]]; then
    # path to flake on local host
    flake_uri="${flake_ref}#${host}"
  else
    # flake on remote repo
    read -rp "Enter git branch, tag, or commit to checkout (default: main): " git_rev
    git_rev="${git_rev:-main}"
    flake_uri="${flake_ref}/${git_rev}#${host}"
  fi

  echo "Rebuilding: $flake_uri"
  sudo env "PATH=$PATH" nixos-install \
    --root /mnt \
    --flake "$flake_uri" \
    --no-root-password
}

function main() {
  require_root_priv

  echo "Recovers a btrfs+LUKS+preservation NixOS from a live ISO without reformatting."
  echo "Keys used to decrypt secrets must still be intact in /persist for this to work."
  echo

  check_nixos_install_tools
  select_disk_partitions
  open_luks
  mount_subvols
  restore_secrets

  local restore_type="repo"
  if has_local_generations; then
    if [[ $(yesno "Local generations found. Restore from one?" y) == "y" ]]; then
      restore_type="gen"
    fi
  else
    echo "No local generations found, falling back to flake install."
  fi

  if [[ $restore_type == "gen" ]]; then
    run_local_generation
  else
    run_rebuild
  fi

  echo
  echo "Rebuild complete."
  local uefi_reboot
  uefi_reboot=$(yesno "Reboot now?")
  if [[ "$uefi_reboot" == "y" ]]; then
    sudo umount -R /mnt
    sudo cryptsetup close "${MAPPER_DEV##*/}"
    sudo systemctl reboot --firmware-setup
  fi
}

main "$@"
