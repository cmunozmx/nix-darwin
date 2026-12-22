{ pkgs, ... }:
{
  # C/C++ development toolchain for the NixOS dev VM.
  # Per-project deps belong in a flake devShell + direnv (`use flake`).
  environment.systemPackages = with pkgs; [
    # Compilers / debuggers
    gcc
    clang
    clang-tools # clangd, clang-format, clang-tidy
    lldb
    gdb

    # Build systems
    cmake
    ninja
    meson
    gnumake
    pkg-config
    autoconf
    automake
    libtool
    bear # compile_commands.json for make projects
    ccache

    # Analysis
    valgrind
    cppcheck

    # Docs
    man-pages
    man-pages-posix
  ];

  documentation.dev.enable = true;
}
