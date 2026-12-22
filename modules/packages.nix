{ pkgs, ... }:
{
  # System-wide CLI tools, ported from the source machine's `brew leaves`.
  # Tools that home-manager configures (git, neovim, bat, eza, zoxide,
  # starship, atuin, direnv) live in home/home.nix instead — not here.
  environment.systemPackages = with pkgs; [
    # Virtualization (UTM bundles its own; this is for CLI qemu-img/qemu-system)
    qemu

    # Search / nav / terminal
    ripgrep
    fd
    television
    tmux

    # Git / VCS
    gh
    glab
    git-filter-repo

    # Secrets / crypto
    pass
    gnupg
    cosign

    # Files / text / sys
    bottom               # `btm`
    most
    tree
    trash-cli
    ugrep
    uutils-coreutils
    w3m
    chafa
    cmatrix
    glow
    tealdeer             # `tldr`
    cabextract

    # Data / docs / db
    yq-go                # Mike Farah's Go `yq` (matches the brew formula)
    jq
    pandoc
    asciidoc
    graphviz
    libpq                # `psql` client

    # Containers / k8s / cloud
    podman
    podman-compose
    qemu                 # `podman machine` VM backend (fallback)
    vfkit                # Apple Virtualization.framework backend for `podman machine`
    gvproxy              # user-mode networking for `podman machine`
    docker-compose
    k9s
    kubectx
    cloudflared
    flyctl
    stripe-cli

    # Languages / dev
    go
    gopls
    rustup
    deno
    luarocks
    python3

    # Media
    mpv
    mpd
    yt-dlp
    ffmpeg

    # Misc
    syncthing
    act
    aichat
    ramalama             # verify attr at build; fall back to a brew if absent
    chezmoi

    # Build toolchain (clang/cc provided by Xcode Command Line Tools)
    cmake
    ninja
    pkg-config
    gnumake
  ];
}
