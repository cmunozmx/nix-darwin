{ pkgs, username, hostname, ... }:
{
  # ── Identity ───────────────────────────────────────────────────────
  networking.hostName = hostname;
  networking.computerName = hostname;

  system.primaryUser = username;

  # The user that home-manager configures.
  users.users.${username} = {
    name = username;
    home = "/Users/${username}";
  };

  # ── Nix ────────────────────────────────────────────────────────────
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  # If Nix was installed with the Determinate Systems installer, Nix manages
  # itself and nix-darwin must NOT — uncomment:
  nix.enable = false;

  nixpkgs.config.allowUnfree = true;

  # Register zsh so nix-darwin wires up PATH for login shells.
  programs.zsh.enable = true;

  # ── Fonts — reproducible Nerd Fonts via nixpkgs ────────────────────
  # (replaces the source machine's Flatpak getnf/Embellish font installer)
  fonts.packages = (with pkgs.nerd-fonts; [
    fira-code
    jetbrains-mono
    symbols-only
  ]) ++ [ pkgs.vt323 ];

  # ── macOS defaults — light touch ───────────────────────────────────
  system.defaults = {
    NSGlobalDomain = {
      KeyRepeat = 2;             # fast key repeat
      InitialKeyRepeat = 15;
      ApplePressAndHoldEnabled = false;
      AppleShowAllExtensions = true;
    };
    dock = {
      autohide = true;
      mru-spaces = false;
      show-recents = false;
    };
    finder = {
      AppleShowAllExtensions = true;
      ShowPathbar = true;
      FXPreferredViewStyle = "Nlsv"; # list view
      QuitMenuItem = true;           # enable Quit Finder via opt+shift+q
    };
    screencapture.location = "~/Screenshots";
    trackpad.Clicking = true;        # tap to click
  };

  # Touch ID for sudo (nix-darwin ≥ recent). Older releases used
  # `security.pam.enableSudoTouchIdAuth = true;`
  security.pam.services.sudo_local.touchIdAuth = true;
  # Make Touch ID work for sudo *inside* tmux/screen sessions too.
  security.pam.services.sudo_local.reattach = true;

  # ── Xcode: point developer tools at full Xcode (not CLT) ───────────
  # Equivalent to `sudo xcode-select -s ...`. Activation runs as root.
  system.activationScripts.postActivation.text = ''
    xcode_dev=/Applications/Xcode.app/Contents/Developer
    if [ -d "$xcode_dev" ] && [ "$(/usr/bin/xcode-select -p 2>/dev/null)" != "$xcode_dev" ]; then
      echo "Selecting Xcode developer directory..." >&2
      /usr/bin/xcode-select -s "$xcode_dev"
    fi
    if [ -d "$xcode_dev" ]; then
      # Accept license + install extra components (idempotent, quiet).
      /usr/bin/xcodebuild -license accept >/dev/null 2>&1 || true
      /usr/bin/xcodebuild -checkFirstLaunchStatus >/dev/null 2>&1 \
        || /usr/bin/xcodebuild -runFirstLaunch || true
    fi
  '';

  # nix-darwin state version — bump only when release notes say so.
  system.stateVersion = 6;
}
