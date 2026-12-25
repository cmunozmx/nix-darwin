# Standalone home-manager config for the devvm user (no sudo):
#   home-manager switch --flake ~/dev/nix-darwin#deploy@devvm
# Shares the Mac's user env; put VM-only user settings below.
{ ... }:
{
  imports = [ ../../home/home.nix ];
}
