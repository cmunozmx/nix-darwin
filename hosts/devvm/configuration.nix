{ pkgs, username, hostname, ... }:
{
  imports = [ ./hardware-configuration.nix ];

  # ── Boot ───────────────────────────────────────────────────────────
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # ── Identity / network ─────────────────────────────────────────────
  networking.hostName = hostname;
  time.timeZone = "America/Mexico_City";
  i18n.defaultLocale = "en_US.UTF-8";

  # ── SSH: key-only, reachable only from the Mac host ────────────────
  # UTM "Shared Network" (Apple Virtualization NAT) uses 192.168.64.0/24;
  # the port is NOT opened globally, only for that subnet.
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };
  networking.firewall = {
    enable = true;
    extraCommands = ''
      iptables -A nixos-fw -p tcp --dport 22 -s 192.168.64.0/24 -j nixos-fw-accept
    '';
  };

  # Optional host folder share: UTM → Sharing → add a directory.
  # (Apple Virtualization exposes it via virtiofs with tag "share".)
  fileSystems."/mnt/share" = {
    device = "share";
    fsType = "virtiofs";
    options = [ "nofail" ];
  };

  # ── User ───────────────────────────────────────────────────────────
  programs.zsh.enable = true;
  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIL3DJLlrf/q25tMx5lZq1RxEhRnPXaLFf4lbPNxaHssJ deanvlue@raredays"
    ];
  };
  security.sudo.wheelNeedsPassword = false;

  # ── Nix ────────────────────────────────────────────────────────────
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "root" "@wheel" ];
  };
  nixpkgs.config.allowUnfree = true;

  # Packages from modules/packages.nix that home.nix aliases expect
  # (ug, chafa, ...) are mac-only; add the essentials here.
  environment.systemPackages = with pkgs; [
    git
    gh
    ripgrep
    fd
    ugrep
    chafa
    tmux
    tree
    curl
    wget
    file
    htop
  ];

  system.stateVersion = "25.05";
}
