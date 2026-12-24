# UTM / Apple Virtualization (aarch64) guest. Filesystems are referenced by
# LABEL so this file matches the partitioning steps in README.md without
# regenerating it. If you partition differently, replace with the output of
# `nixos-generate-config --show-hardware-config`.
{ lib, modulesPath, ... }:
{
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

  boot.initrd.availableKernelModules = [ "virtio_pci" "virtio_blk" "virtio_net" "xhci_pci" "usbhid" ];
  # virtio_gpu early so UTM (Apple Virtualization) gets a framebuffer;
  # without it UTM shows "Display output is not active".
  boot.initrd.kernelModules = [ "virtio_gpu" ];
  # hvc0 = UTM Apple-Virtualization serial (virtio console): add a Serial
  # device in UTM to get a terminal window with a login prompt.
  boot.kernelParams = [ "console=tty0" "console=hvc0" ];
  boot.kernelModules = [ ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/boot";
    fsType = "vfat";
    options = [ "fmask=0077" "dmask=0077" ];
  };

  swapDevices = [ ];

  networking.useDHCP = lib.mkDefault true;
  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";
}
