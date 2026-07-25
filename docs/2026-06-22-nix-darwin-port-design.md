# nix-darwin Port — Design Spec

**Date:** 2026-06-22
**Source machine:** Bluefin-dx (Universal Blue atomic Fedora 44, `x86_64`)
**Target:** macOS, managed declaratively via **nix-darwin + home-manager** (flake-based)
**Strategy:** Hybrid — CLI tools from **nixpkgs**, GUI apps as **Homebrew casks** via the nix-darwin homebrew module
**Scope:** Everything portable — CLI + GUI + language runtimes + dev toolchain

---

## 1. Goal

Reproduce the *intentional* software set of the source Bluefin machine on a fresh Mac with a single declarative config and a one-command rebuild. "Intentional" excludes the immutable OS image, Linux-only system/dev libraries, and GNOME default apps that have native macOS equivalents.

## 2. Key assumptions (override before implementation if wrong)

| # | Assumption | Override |
|---|---|---|
| A1 | Target Mac is **Apple Silicon** → `system = "aarch64-darwin"` | Set to `x86_64-darwin` for Intel |
| A2 | `nvm` and `pyenv` are **dropped** — `mise` is the single version manager | Re-add if a workflow pins them |
| A3 | `dysk`, `lan-mouse`, `ipmitool` are **dropped** as Linux/server-only | Keep `ipmitool` if you manage IPMI hosts from the Mac |
| A4 | Personal config — lives in its **own repo** at `~/dev/nix-darwin/`, **not** in any work repo | — |
| A5 | One host profile named `mac`; hostname set at build time | Rename per machine |
| A6 | `pi-coding-agent` (npm `@earendil-works/pi-coding-agent`) is **not packaged** → installed via a documented `npm i -g` post-step | — |

## 3. Source inventory (what was found)

The source is layered. Each layer maps differently to macOS:

| Layer | Contents | Disposition |
|---|---|---|
| OSTree base image (`bluefin-dx:stable`) | The OS: GNOME, system libs | **Drop** — it *is* the distro |
| rpm-ostree layered | `*-devel` libs (gtk/x11/wayland/alsa/dbus/pango…), `clang cmake ninja make gcc-c++ openssl-devel pkgconf chromium plocate` | **Drop libs**; **keep** build toolchain via nixpkgs; `chromium`→cask |
| rpm LocalPackages | `1password`, `zoom` | → casks |
| Homebrew (`brew leaves`, ~80) | CLI toolset (see §5) | → nixpkgs, except tap-only tools → brew |
| mise | `node = 22.11.0` | → keep mise (via nix) |
| npm globals | `pnpm vercel corepack` + `pi-coding-agent` | → home-manager / documented post-step |
| cargo/rustup | rustup toolchain + `recon`, `lan-mouse` | → `rustup` via nix; `recon` via cargo; `lan-mouse` drop |
| go | `gopls` | → nixpkgs `gopls` |
| Flatpak (~50 apps) | Mix of GNOME defaults + real user apps | Selective → casks (see §6) |

## 4. Architecture

A single flake with one `darwinConfiguration`, split into focused modules so each file has one job.

```
~/dev/nix-darwin/
├── flake.nix              # inputs: nixpkgs, nix-darwin, home-manager → darwinConfigurations.mac
├── flake.lock             # pinned inputs (generated)
├── hosts/
│   └── mac.nix            # hostname, system arch, nix settings, macOS system.defaults
├── modules/
│   ├── packages.nix       # nixpkgs CLI tools → environment.systemPackages
│   └── homebrew.nix       # homebrew.casks (GUI) + homebrew.brews (taps/mas) + homebrew.taps
├── home/
│   └── home.nix           # home-manager: programs.* (shell), home.packages, mise, dotfiles
├── docs/
│   └── 2026-06-22-nix-darwin-port-design.md   # this spec
└── README.md              # fresh-Mac bootstrap steps
```

**Inputs:** `nixpkgs` (unstable or 25.05-darwin), `nix-darwin` (follows nixpkgs), `home-manager` (follows nixpkgs), `nix-homebrew` optional for declarative brew bootstrap (decided in plan).

**Rebuild:** `darwin-rebuild switch --flake ~/dev/nix-darwin#mac`

**Units & boundaries:**
- `packages.nix` — *what CLI tools exist system-wide.* No config, just the list.
- `homebrew.nix` — *what GUI apps + tap-only CLIs exist.* The only place Homebrew is touched.
- `home/home.nix` — *how the user's shell/tools are configured* (declarative dotfiles), plus user-scoped packages.
- `hosts/mac.nix` — *machine identity + OS-level defaults.* Swappable per host.

## 5. CLI tools → nixpkgs (`environment.systemPackages`)

Ported from `brew leaves`. Grouped:

- **Editors/multiplexers/search:** `neovim tmux ripgrep fd eza bat zoxide television`
- **Shell UX:** `starship atuin direnv zsh-autosuggestions zsh-history-substring-search bash-preexec`
- **Git/VCS:** `git gh glab git-filter-repo`
- **Secrets/crypto:** `pass gnupg cosign`
- **Files/text/sys:** `bottom most tree trash-cli ugrep uutils-coreutils w3m chafa cmatrix glow tealdeer cabextract`
- **Data/docs/db:** `yq jq pandoc asciidoc graphviz libpq` (`libpq` → `psql` client)
- **Containers/k8s/cloud:** `podman podman-compose docker-compose k9s kubectx cloudflared flyctl stripe-cli`
- **Languages/dev:** `go gopls rustup deno luarocks python3`
- **Media:** `mpv mpd yt-dlp`
- **Misc tools:** `syncthing act aichat ramalama chezmoi`
- **Build toolchain:** `cmake ninja pkgconf gnumake` (clang/cc provided by Xcode CLT; nix `clang` optional)

> Fidelity note: this list is exactly the source `brew leaves`, minus the Linux-only/redundant entries in §7. No tools were invented (e.g. `fzf`/`lazygit` were *not* on the source machine, so they're not added).

**Verify-at-build** (nixpkgs attr name to confirm): `block-goose-cli`→`goose-cli`; `aichat`, `ramalama`, `television` exist but pin versions.

## 6. GUI apps → Homebrew casks (`homebrew.casks`)

**Kept** (real, cross-platform):
```
1password  1password-cli  google-chrome  firefox  thunderbird
slack  zoom  zed  logseq  wezterm  vlc  gimp  inkscape
libreoffice  podman-desktop  pgadmin4  db-browser-for-sqlite
raspberry-pi-imager  copyq  eloston-chromium   # ungoogled-chromium
```
- `homebrew.brews = [ "mas" ]` (Mac App Store CLI; no MAS apps inventoried, kept for convenience).
- **Fonts:** Nerd Fonts via `nerd-fonts.*` casks (replaces Flatpak `getnf`/Embellish). Pick the specific faces in the plan.

**Tap-only CLI tools** (no nixpkgs equivalent — declared as `homebrew.brews` with `homebrew.taps`):
```
herdr          # terminal agent multiplexer
slk            # Slack TUI            (tap: gammons/tap)
```

## 7. Explicitly dropped (with reason — nothing silently lost)

**Linux/server-only CLI:** `dysk` (Linux df), `lan-mouse` (Wayland KVM), `ipmitool` (server IPMI), `plocate`.
**Libraries (not user tools):** `gplugin` (libpurple plugin lib — pulled as a dependency, not used directly).
**Redundant version managers:** `nvm`, `pyenv` (→ `mise`).
**Linux dev libraries (all `*-devel` + X11/wayland/gtk/alsa/dbus/pango/cairo stacks):** macOS frameworks + cask-bundled libs replace them.
**Flatpak management (Linux-only):** Flatseal, Warehouse, Ignition, Bazaar, BoxBuddy.
**GNOME shell tooling:** Extension Manager, GDM Settings.
**GNOME default apps → macOS built-ins:** Calculator, Calendar, Contacts, Maps, Weather, Clocks, Logs, Characters, Connections, Disk Usage Analyzer, Fonts viewer, Camera/Snapshot, Text Editor, Podcasts, Document Viewer (Papers/Okular → Preview), Image Viewer (Loupe → Preview), Sushi.
**Replaced by macOS native:** Mission Center (→ Activity Monitor), Déjà Dup & Pika Backup (→ Time Machine), Fedora Media Writer (→ `balenaetcher` cask if needed).
**Linux A/V niche:** Flowblade, Kooha, QjackCtl, pwvucontrol, Nootka, Clapper (→ VLC).
**Misc dropped (note alternatives):** Bottles (→ Whisky cask if Wine needed), Eyedropper (→ Digital Color Meter), PDF Arranger (→ Preview), Sequeler (→ TablePlus/`sequel-ace` cask), Fractal (→ `element` cask), Obfuscate, Retro, Packet, WebCamControl, Font Downloader.

## 8. home-manager (shell + dotfiles)

Declarative `programs.*`:
- `zsh` (+ `enableAutosuggestions`, history-substring-search, sensible history), `starship`, `atuin`, `direnv` (+ `nix-direnv`), `zoxide`, `bat`, `eza`, `git`, `neovim`.
- `mise` activated; `~/.config/mise/config.toml` → `node = "22.11.0"` (matches source).
- **Node globals:** `pnpm`, `vercel`, `corepack` via home-manager activation or `mise`; `pi-coding-agent` documented as manual `npm i -g @earendil-works/pi-coding-agent` (not packaged).

## 9. macOS `system.defaults` (light touch)

`NSGlobalDomain`: fast `KeyRepeat`/`InitialKeyRepeat`, `ApplePressAndHoldEnabled = false`.
`dock`: `autohide = true`, `mru-spaces = false`, minimal.
`finder`: `AppleShowAllExtensions`, `ShowPathbar`, `FXPreferredViewStyle = "Nlsv"`.
`screencapture.location = "~/Screenshots"`. `trackpad`: tap-to-click. Touch ID for `sudo` (`security.pam`).

## 10. Bootstrap (target Mac, documented in README)

1. Install Xcode CLT: `xcode-select --install`
2. Install Nix (Determinate or official) with flakes enabled.
3. Install Homebrew (or let `nix-homebrew` manage it).
4. `git clone` this repo to `~/dev/nix-darwin`.
5. First build: `nix run nix-darwin -- switch --flake ~/dev/nix-darwin#mac`
6. Thereafter: `darwin-rebuild switch --flake ~/dev/nix-darwin#mac`
7. Post-step: `npm i -g @earendil-works/pi-coding-agent`; `cargo install recon`.

## 11. Out of scope / open items

- Exact Nerd Font faces to install (pick in plan).
- Whether to adopt `nix-homebrew` for fully-declarative brew bootstrap vs. assume Homebrew pre-installed.
- nixpkgs channel pin (unstable vs `nixpkgs-25.05-darwin`).
- Migrating existing dotfile *contents* (the source uses `chezmoi`) — this spec sets up the programs; importing current rc files is a follow-up.

## 12. Success criteria

- `darwin-rebuild switch --flake .#mac` completes clean on a fresh Apple Silicon Mac.
- All §5 CLI tools resolve on `$PATH`; all §6 casks install.
- `zsh` opens with starship + atuin + direnv + zoxide active; `mise` provides node 22.11.0.
- Every source-inventory item is either ported (§5/§6/§8) or listed in §7 with a reason.
