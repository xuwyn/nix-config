# Secrets Management

Secrets are managed by [sops-nix](https://github.com/Mic92/sops-nix) and
encrypted by `age` keys that can be stored in yubikeys

## sops-nix

This section covers basic commands for setting up `sops-nix` without a
yubikey/rs-key

### Generate Key

Create key directory

```sh
mkdir -p ~/.config/sops/age
```

Generate `age` private and public keys

```sh
age-keygen -o ~/.config/sops/age/keys.txt
```

Extract `age` public key and copy it to `.sops.yaml`

```sh
age-keygen -y ~/.config/sops/age/keys.txt
```

Or generate `age` public key from ssh key and copy it to `.sops.yaml`

```sh
cat ~/.ssh/id_ed25519.pub | ssh-to-age
```

### Add Secrets

Declare secret entries in **`sops.secrets`**

```nix
sops.secrets = {
  "private_ssh_key" = {};
  "public_ssh_key" = {};
  "syncthing_password" = {};
};
```

Create and/or edit secret file

```sh
sops secrets.yaml
```

Update keys for a secret file (ensure at least one of the keys can still decrypt
that file, if not, recreating `secrets.yaml` might be necessary)

```sh
sops updatekeys secrets.yaml

# use sudo if the keys are outside $HOME
sudo -E sops updatekeys secrets.yaml
```

## nix-secrets

Read the nix-secrets'
[CLI usage](https://nix-secrets.unnamed.systems/usage.html) for more info.

```sh
cd /path/to/flake

# create/update secret
nix-secrets --flake .#$HOST edit --storage ./secrets <SECRET>

# rekey secrets (after updating recipients)
sudo nix-secrets --flake .#$HOST rekey --storage ./secrets [SECRETS]
```

## RS-Key

This section documents the procedure to setup an RP2350 USB as an encryption key
for `sops-nix` (replacing `~/.config/sops/age/keys.txt` in the previous section)

### Enable CCID reader on NixOS

Follow the full
[guide](https://themaxmur.github.io/RS-Key/linux.html#nixos-declarative) to add
RS-Key identity to the CCID reader only if RS-Key is needed (default image
option). For all intents and purposes, [yubikey.nix](../../nixos/yubikey.nix)
already has everything necessary for yubikey to work on NixOS.

### Flash firmware

Clone the
[RS-Key](https://github.com/TheMaxMur/RS-Key/tree/fe475aff71a77141b03620d7f2d36c32b5105a82)
repo to build the firmware with `VIDPID=Yubikey5`, which allows the RP2350 board
to act like a knockoff yubikey for `ykman` and `age-plugin-yubikey`

```sh
git clone https://github.com/TheMaxMur/RS-Key.git
cd RS-Key
nix develop # or just use direnv

# 4MB board:
VIDPID=Yubikey5 bash scripts/build.sh

# 2MB board:
VIDPID=Yubikey5 FLASH_SIZE=2M KVMAIN=896K bash scripts/build.sh

# inspect the image
, picotool info -a target/trustzone/combined.uf2

# flash the firmware (hold BOOTSEL/BOOT button while plugging in, then run):
sudo , picotool load -v target/trustzone/combined.uf2 && sudo , picotool reboot
# If the above fails, just drag and drop it, works most of the time

# verify
, lsusb | grep -i 1050        # Yubico VID (1209 for RS-Key)
, pcsc_scan                   # should list a reader, not hang empty
```

### Set PIV management key

Change default management key to be compatible with `age-plugin-yubikey`

```sh
# current mgmt key (blank = default) and PIN (default 123456)
ykman piv access change-management-key -a AES192 --protect
```

**(Optional)** Factory reset PIN/PUK if the default get scrambled mid-setup,
then try the step above again

```sh
ykman piv reset   # PIN back to 123456, PUK 12345678
```

### Generate identity for RS-Key

Updating PIN/PUK in this step is completely optional. Besides, if the hardware
is breached, it's game over anyway, so don't sweat the no-prompt policy either
🙃

Also note that `--t tagpq` is default in `age-plugin-yubikey` >= `0.6.0` so no
need to pass it to the command below:

```sh
age-plugin-yubikey --generate --slot 1 --pin-policy never --touch-policy never --name nix-secrets --force
```

Then add its public key to `.sops.yaml` and run `sops updatekeys` for all the
affected secret files

### Add RS-Key to `sops.age.keyFile`

> [!NOTE]
> Not all hosts use yubikeys for `sops-nix` so only add those keys to their
> host-specific config under `sops.age` option

```nix
sops.age = {
  keyFile = "${config.hj.directory}/.config/sops/age/keys.txt";
  plugins = [pkgs.age-plugin-yubikey];
};
```

Before switching to the new config with the added yubikeys, connect them one by
one (if there are more than one) and run

> [!WARNING]
> Having more than one yubikey entry in `keys.txt` will break interaction-less
> remote deployment with sops-nix and error with nix-secrets, cause it will
> always prompt if one of the keys is not detected on the target machine

```sh
# delete previous keys.txt (run once)
shred -u ~/.config/sops/age/keys.txt

# rerun this for each rs-key (connect them one at a time)
age-plugin-yubikey --identity --slot 1 >> ~/.config/sops/age/keys.txt
```
