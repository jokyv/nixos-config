# Installation Guide

## Scope

This repository currently declares one install output:

- `jokyv-install` installs host `nixos` for user `jokyv`.

`dora` has no install or runtime output until its target hardware is available.

See [Host, User, and Output Naming](reference.md#host-user-and-output-naming) for naming rules, current-machine examples, and the preserved `nixos`/`jokyv-install` exception.

## Apple Silicon iMac: Home Manager

The iMac uses **standalone Home Manager**, not the NixOS installer below. It does not change the macOS login shell, system settings, or other accounts.

### Before leaving Linux

1. Push or transfer the `nixos-config` and `agent-dotfiles` commits you need. Check for local-only branches, dirty
   worktrees, and untracked project files; cloning won't recover them.
2. Make an encrypted backup of local-only projects, `~/agent-plans`, `~/dot`, `~/scripts`, and any Herdr sessions or agent
   history you want to keep. Keep the SOPS age key in an encrypted backup outside Git. Set up Git and agent credentials
   on the Mac rather than copying Linux's Git credential store.
3. Verify the Obsidian vault and its latest changes are backed up, even if the vault also has a Git remote.

### First boot and Home Manager

1. In macOS Setup Assistant, use `jokyv` as the account name (the short name, not the display name). If the Mac is
   already set up, verify the existing account before continuing. In a native Terminal session, `uname -m` must print
   `arm64`, `whoami` must print `jokyv`, and `echo "$HOME"` must print `/Users/jokyv`. If the account or home differs,
   adjust the profile for the actual account before activation. Don't build under Rosetta.
2. Set up [FileVault](https://support.apple.com/guide/mac-help/protect-data-on-your-mac-with-filevault-mh11785/mac) and
   save any recovery key somewhere safe off the Mac. Install [Nix for macOS](https://nix.dev/install-nix.html), open a
   new Terminal window, then clone and build the pinned Home Manager generation without activating it:

   ```sh
   git clone https://github.com/jokyv/nixos-config.git ~/nixos-config
   cd ~/nixos-config
   generation=$(nix --extra-experimental-features 'nix-command flakes' build \
     --no-link --print-out-paths '.#homeConfigurations."jokyv@mac-hm".activationPackage')
   ```

3. Back up or reconcile existing managed dotfiles (including Bash and Git settings). Only after a successful build,
   apply the generation from the same shell:

   ```sh
   "$generation/activate"
   ```

4. To enter the managed Bash in Terminal without changing the account's login shell:

   ```sh
   bash_package=$(nix --extra-experimental-features 'nix-command flakes' eval --raw \
     '.#homeConfigurations."jokyv@mac-hm".config.programs.bash.package.outPath')
   "$bash_package/bin/bash" -l
   ```

5. Install [Bun](https://bun.com/docs/installation), [Node.js](https://nodejs.org/en/download),
   [Pi](https://www.npmjs.com/package/@earendil-works/pi-coding-agent), and
   [OMP](https://github.com/can1357/oh-my-pi) separately using their installation instructions. The profile adds
   `~/.bun/bin` to the Bash path.

### Restore and verify

1. Run `gh auth login` if needed, then `gh auth status`. If you use SSH remotes, register a Mac SSH key and run
   `git ls-remote git@github.com:jokyv/agent-dotfiles.git HEAD` to verify access.
2. Clone [agent-dotfiles](https://github.com/jokyv/agent-dotfiles) into `~/agent-dotfiles`. For Pi, merge
   `pi/settings.json` into `~/.pi/agent/settings.json`; add `~/agent-dotfiles/pi/extensions` to `extensions` and
   `~/agent-dotfiles/skills` to `skills`.

   For OMP, copy or merge `omp/config.yml` into the local config (default: `~/.omp/agent/config.yml`). Replace
   `skills.customDirectories` in the local copy with paths under the Mac checkout. For the default account and
   checkout:

   ```yaml
   skills:
     customDirectories:
       - /Users/jokyv/agent-dotfiles/skills/engineering
       - /Users/jokyv/agent-dotfiles/skills/experimental
       - /Users/jokyv/agent-dotfiles/skills/personal
       - /Users/jokyv/agent-dotfiles/skills/productivity
       - /Users/jokyv/agent-dotfiles/skills/wiki
   ```

3. In managed Bash, check `echo "$BASH_VERSION"` reports modern Bash and `Ctrl-R` opens Lig history. Run `uv --version`
   and `command -v bun node pi omp`. Start `herdr` and open a pane to check that it launches the managed Bash. Sign in to
   Pi and OMP, and confirm a shared skill such as `/skill:git-commit` appears in their command menus. Linux evaluation
   does not replace this native smoke test.
   If you use Gmail tooling, reauthorize `gog` and run `gog auth doctor --check`.
4. Restore projects, personal scripts, and private plans from backup. Neither `~/scripts` nor `~/dot` is required for
   shell startup. Install Obsidian, open the restored vault, and verify your latest notes. The Linux systemd notes sync
   isn't part of this profile; confirm a manual sync or your chosen Mac replacement works before retiring Linux.
5. Set up an [encrypted Time Machine backup](https://support.apple.com/en-us/104984) without reusing the only copy of the
   Linux backup. Restore a sample file from the Linux backup on the Mac to confirm it's readable.

After the first activation, pull the repo and run `just mac-dev` from the checkout to apply updates. To build before
activating, use steps 2–3 under [First boot and Home Manager](#first-boot-and-home-manager). See
[configuration structure](configuration-structure.md) for Linux and Mac profile differences.

### Retire Linux

Keep the Linux machine intact until the native checks pass, your projects and notes are accessible, and the backup
restore test succeeds. Do not wipe the old disk before those checks pass.

## Installer interface

Each install output composes three modules:

```text
Disko layout
host policy
host-specific installer hardware
```

`install/default.nix` is seam for this composition.

| Module                                    | Owns                                        | Must not own                    |
| ----------------------------------------- | ------------------------------------------- | ------------------------------- |
| `disks/universal-config.nix`              | Partitioning, formatting, mount layout      | Host UUIDs                      |
| `hosts/<host>/default.nix`                | Host policy, users, services, desktop       | Disko device selection          |
| `hosts/<host>/installer-hardware.nix`     | Boot-critical kernel modules                | Filesystem UUIDs or mounts      |
| `hosts/<host>/hardware-configuration.nix` | Installed-machine UUIDs and hardware        | Shared or installer disk layout |
| `install/<host>.nix`                      | Disk target and filesystem install settings | Runtime host policy             |

Installer hardware exists so Disko installation can boot target storage without importing an old `hardware-configuration.nix`. Generated hardware configuration contains current filesystem UUIDs; importing it during a fresh format can override new Disko mounts.

## Files

```text
nixos-config/
├── install/
│   ├── default.nix              # Disko + host + installer hardware
│   └── jokyv.nix                # Jokyv disk settings
├── disks/
│   └── universal-config.nix      # Shared Disko layout
├── hosts/
│   ├── jokyv/
│   │   ├── default.nix
│   │   ├── installer-hardware.nix
│   │   └── hardware-configuration.nix
│   └── dora/
│       ├── default.nix
│       └── desktop.nix
└── flake.nix
```

Create Dora’s install settings, installer hardware, and hardware configuration on Dora after its target disk is identified.

## Jokyv installation

Use this flow only when reinstalling current Jokyv machine.

### 1. Boot Live USB and clone repository

Boot NixOS Live USB in UEFI mode.

```bash
git clone https://github.com/jokyv/nixos-config.git /tmp/nixos-config
cd /tmp/nixos-config
```

`/tmp` is suitable for Live USB use. It disappears after reboot.

### 2. Identify target disk

```bash
lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,TYPE
ls -l /dev/disk/by-id/
```

Identify intended internal disk by model, size, and serial. Do not select Live USB.

Confirm selected stable ID resolves to expected kernel device:

```bash
readlink -f /dev/disk/by-id/<target-disk>
```

### 3. Configure explicit target

Edit Jokyv install settings in cloned repository:

```bash
$EDITOR install/jokyv.nix
```

Set `disk.device` to selected `/dev/disk/by-id/...` path:

```nix
disk.device = "/dev/disk/by-id/<target-disk>";
```

Do not use `/dev/nvme0n1` on a different machine. Confirm selected path names intended physical disk. Disko format is destructive.

Choose `disk.filesystem = "btrfs";` (default) or `disk.filesystem = "ext4";`. Both support `disk.useLuks = true;` for
root encryption. Swap encryption is independent. Ext4 uses `ext4.filesystemLabel` and `ext4.mountOptions`.

### 4. Partition, format, and mount

```bash
sudo nix run --experimental-features "nix-command flakes" github:nix-community/disko -- \
  --mode disko --flake /tmp/nixos-config#jokyv-install
```

### 5. Verify target mounts

Do this before `nixos-install`:

```bash
findmnt -R /mnt
lsblk -f
```

Verify the root filesystem at `/mnt` and the EFI partition at `/mnt/boot`. With LUKS, the root should be on
`/dev/mapper/<disk.luks.name>`. Ext4 uses one root filesystem, so `home`, `nix`, and `var` are ordinary directories.

The default Btrfs layout mounts these subvolumes under `/mnt`:

```text
@      /
@home  /home
@nix   /nix
@var   /var
```

### 6. Install

```bash
sudo nixos-install --no-root-password \
  --flake /tmp/nixos-config#jokyv-install
```

`--no-root-password` is safe only after primary-user password setup. Jokyv root and user accounts have no login password configured. Before reboot:

```bash
sudo nixos-enter --root /mnt -c 'passwd jokyv'
```

### 7. Reboot and verify

Remove Live USB. Boot new systemd-boot entry.

```bash
findmnt /tmp ~/.cache/fontconfig ~/.cache/mesa_shader_cache
lsblk -f
systemctl --failed
```

Clone the repository into the primary user's home after first login. Before the first runtime rebuild, regenerate and
review `hosts/jokyv/hardware-configuration.nix` with `sudo nixos-generate-config --show-hardware-config`. Check the
new filesystem UUIDs, root type and any LUKS mapping. The checked-in hardware file describes the previous Btrfs layout.

Future runtime rebuilds use:

```bash
sudo nixos-rebuild switch --flake ~/nixos-config#nixos
```

Dora remains unprovisioned until its physical target disk is available. Then follow **New host setup**.

## New host setup

For third or unrelated machine, create install-only configuration before running Disko:

1. `hosts/<host>/default.nix` for hostname, user, host policy.
2. `hosts/<host>/installer-hardware.nix` for target boot drivers only.
3. `install/<host>.nix` for explicit `/dev/disk/by-id/...` target and Disko settings.
4. Install `nixosConfigurations."<host>-install"` in `flake.nix`, passing host policy, installer hardware, and install settings to `install/default.nix`.

Run Disko and `nixos-install` with this install output. It does not require a pre-existing `hardware-configuration.nix`.

After first boot:

1. Clone repository into `~/nixos-config`.
2. Generate and verify machine hardware configuration:

   ```bash
   sudo nixos-generate-config --show-hardware-config
   ```

3. Store result at `hosts/<host>/hardware-configuration.nix`. Never copy another host’s UUIDs.
4. Add runtime `nixosConfigurations.<host>` in `flake.nix`, importing host policy and this machine’s hardware configuration.
5. Run `sudo nixos-rebuild switch --flake ~/nixos-config#<host>`.

## Disk settings

### `install/jokyv.nix`

Current machine settings: Btrfs, 32 GiB randomly encrypted swap, 512 MiB EFI partition, unencrypted root.

`dora` has no active install settings. Create `install/dora.nix` only on Dora after selecting its stable `/dev/disk/by-id/...` target.

## Troubleshooting

- No target disk: run `lsblk -f` and inspect `/dev/disk/by-id/`.
- Wrong target selected: stop before Disko; change `disk.device`.
- Mounts missing after Disko: inspect `findmnt -R /mnt`; do not run `nixos-install`.
- Boot fails: check `/boot`, `lsblk -f`, and host-specific `hardware-configuration.nix`.
