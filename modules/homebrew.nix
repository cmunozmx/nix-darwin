{ username, ... }:
{
  # ── Third-party tap trust (Homebrew 6+) ────────────────────────────
  # Homebrew 6 refuses to load formulae from non-official taps unless the
  # tap is trusted. Trust lives in ~/.homebrew/trust.json, which brew
  # insists is a REAL, user-owned, writable file — so it can't be a nix
  # store symlink (home-manager's home.file makes brew reject it as an
  # "insecure trust store"). And `brew bundle` runs BEFORE home-manager
  # during activation, so it must be asserted earlier still.
  #
  # preActivation runs first, as root; drop to ${username} (who owns the
  # brew prefix) to write the trust file. Idempotent, so it's cheap to
  # re-run every switch. Keep the tap list in sync with `taps` below.
  system.activationScripts.preActivation.text = ''
    if [ -x /opt/homebrew/bin/brew ]; then
      echo "Trusting third-party Homebrew taps..." >&2
      sudo --user=${username} --set-home /opt/homebrew/bin/brew trust \
        gammons/tap oven-sh/bun felixkratz/formulae || true
    fi
  '';

  # GUI apps (Flatpak + rpm LocalPackages on the source) → Homebrew casks.
  # Plus the two CLI tools that have no nixpkgs equivalent.
  #
  # Assumes Homebrew is already installed (see README). To bootstrap brew
  # itself declaratively, add the `nix-homebrew` flake input instead.
  homebrew = {
    enable = true;

    onActivation = {
      autoUpdate = true;
      upgrade = true;
      # "zap" makes this list fully authoritative: uninstalls (and zaps
      # leftover files for) any brew/cask/tap not declared here.
      cleanup = "zap";
    };

    taps = [
      "gammons/tap" # provides `slk`
      "oven-sh/bun" # provides `bun`
      "felixkratz/formulae" # provides `sketchybar`
    ];

    brews = [
      "mas" # Mac App Store CLI (no MAS apps inventoried, but handy)
      "herdr" # terminal agent multiplexer — not in nixpkgs
      "slk" # Slack TUI (gammons/tap) — not in nixpkgs
      "oven-sh/bun/bun" # Bun JS runtime — upstream tap tracks releases faster than nixpkgs
      "apfel" #local ai
      "jq"
      {
        # macOS status bar (felixkratz/formulae) — not in nixpkgs.
        # Run as a brew service so it starts on login and restarts when the
        # formula changes. Config lives at ~/.config/sketchybar (symlinked
        # from home/sketchybar via home-manager).
        name = "sketchybar";
        start_service = true;
        restart_service = "changed";
      }
    ];

    casks = [
      # Security / password
      "1password"
      "1password-cli"

      # Browsers
      "firefox"

      # Editors / dev
      "zed"
      "wezterm"
      "podman-desktop"
      "utm" # VMs (NixOS dev VM, see hosts/devvm)
      "pgadmin4"
      "db-browser-for-sqlite"

      # Communication
      "slack"

      # Notes / docs / office
      "logseq"

      # Media / graphics
      "vlc"
      "gimp"
      "inkscape"

      # Utilities
      "maccy" # clipboard manager
      "mos" # smooth mouse-wheel scrolling (host-side, latency-immune for remote use)

      # Remote access
      "rustdesk" # open-source self-hosted remote desktop (host side)

      # Fonts (formerly homebrew/cask-fonts, now in homebrew/cask)
      "font-hack-nerd-font"
      "font-sf-pro" # SF Symbols glyphs used by sketchybar icons
      "caffeine" # keep the machine woken
    ];

    masApps = {
      # Installed via `mas` (requires being signed in to the App Store).
      Xcode = 497799835;
    };
  };
}
