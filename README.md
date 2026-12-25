# nix-darwin config (ported from Bluefin-dx)

Declarative macOS setup via **nix-darwin + home-manager**, in a hybrid layout:
CLI tools come from **nixpkgs**, GUI apps come from **Homebrew casks**.

Design rationale and the full source-inventory → target mapping (including
everything that was intentionally dropped and why) live in
[`docs/2026-06-22-nix-darwin-port-design.md`](docs/2026-06-22-nix-darwin-port-design.md).

## Layout

```
flake.nix            # inputs + the `mac` darwinConfiguration (edit vars at top)
hosts/mac.nix        # hostname, nix settings, fonts, macOS defaults, Touch ID
modules/packages.nix # nixpkgs CLI tools  → environment.systemPackages
modules/homebrew.nix # GUI casks + tap-only CLIs (herdr, slk) + mas
home/home.nix        # zsh/starship/atuin/direnv/zoxide/git/neovim/mise + dotfiles
```

## Before you build — edit `flake.nix`

```nix
system   = "aarch64-darwin"; # Intel → "x86_64-darwin"
username = "deanvlue";       # set to your Mac `whoami`
hostname = "mac";
```

If you set a username other than the directory's, also confirm
`users.users.<name>.home` resolves to `/Users/<name>`.

## Bootstrap a fresh Mac

```sh
# 1. Xcode Command Line Tools (provides clang/cc/git)
xcode-select --install

# 2. Install Nix (Determinate Systems installer recommended; enables flakes)
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
#    → if you use this installer, uncomment `nix.enable = false;` in hosts/mac.nix

# 3. Install Homebrew (the casks/brews are declared, but brew itself isn't bootstrapped here)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 4. Clone this repo
git clone <this-repo> ~/dev/nix-darwin

# 5. First build
nix run nix-darwin -- switch --flake ~/dev/nix-darwin#mac
```

## Day-to-day

```sh
darwin-rebuild switch --flake ~/dev/nix-darwin#mac
```

## Post-install (things nix doesn't package)

```sh
corepack enable
npm i -g pnpm vercel @earendil-works/pi-coding-agent
rustup default stable && cargo install recon
```

## Notes / gotchas

- **`ramalama`** — verify it resolves in nixpkgs at build time; if not, move it
  from `modules/packages.nix` to a `brews` entry in `modules/homebrew.nix`.
- **`cleanup = "none"`** in `modules/homebrew.nix` keeps brew non-destructive.
  Switch to `"zap"` once you want the cask/brew list to be fully authoritative.
- **Determinate Nix** vs official installer: only one manages the daemon. With
  Determinate, set `nix.enable = false;` (see `hosts/mac.nix`).
- **Dotfile contents**: this config sets up the *programs*; importing your
  existing rc files (the source used `chezmoi`) is a separate follow-up.
```

## NixOS C/C++ dev VM (UTM, Apple Virtualization)

Config: `hosts/devvm/`, toolchain in `modules/nixos/cdev.nix`, user env is the
same `home/home.nix` (via the home-manager NixOS module). SSH only, no desktop,
port 22 accepted only from the UTM shared-network subnet (192.168.64.0/24).

1. Download the **NixOS minimal ISO, aarch64**: https://nixos.org/download
2. UTM → Create → **Virtualize** → Linux → check **Use Apple Virtualization**,
   boot ISO image = the ISO. 4–6 CPUs, 8 GB RAM, 64 GB disk. Network: Shared.
   (Optional) Sharing → add a folder → mounted at `/mnt/share` in the guest.
3. Boot, then in the installer console:
   ```sh
   sudo -i
   parted /dev/vda -- mklabel gpt
   parted /dev/vda -- mkpart ESP fat32 1MiB 1GiB
   parted /dev/vda -- set 1 esp on
   parted /dev/vda -- mkpart root ext4 1GiB 100%
   mkfs.fat -F 32 -n boot /dev/vda1
   mkfs.ext4 -L nixos /dev/vda2
   mount /dev/disk/by-label/nixos /mnt
   mkdir -p /mnt/boot && mount -o umask=077 /dev/disk/by-label/boot /mnt/boot
   nix-shell -p git --run 'git clone https://github.com/<you>/nix-darwin /mnt/etc/nixos'
   # sanity-check hardware: nixos-generate-config --show-hardware-config
   nixos-install --flake /mnt/etc/nixos#devvm --no-root-passwd
   poweroff
   ```
4. In UTM, eject the ISO (CD/DVD → Clear) and start the VM.
5. From the Mac: `ip` is shown in the VM console (`ip -4 a`), then
   `ssh deanvlue@192.168.64.X`. Add a `Host devvm` entry to `~/.ssh/config`.
6. Updates, inside the VM:
   - system (sudo): `sudo nixos-rebuild switch --flake ~/dev/nix-darwin#devvm`
   - user env (no sudo): `home-manager switch --flake ~/dev/nix-darwin#deploy@devvm`
