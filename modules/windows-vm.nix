# modules/windows-vm.nix
# KVM/libvirt host setup for an on-demand Windows 11 guest (ScanSnap S1500M, check printing).
# Import from the titan (or rover) entry in flake.nix.
#
# Note: virtualisation.libvirtd.qemu.ovmf was REMOVED in 25.11+. Firmware now ships with QEMU,
# but libvirt needs the descriptors linked into /etc/qemu/firmware (below) to auto-select UEFI.
{ config, pkgs, ... }:

{
  virtualisation.libvirtd = {
    enable = true;
    onBoot = "ignore";        # never auto-start guests; the VM is on-demand only
    onShutdown = "shutdown";  # clean ACPI shutdown of running guests when the host goes down
    qemu = {
      package = pkgs.qemu_kvm;
      runAsRoot = false;
      swtpm.enable = true;    # emulated TPM 2.0, required by Windows 11
    };
  };

  # Lets virt-manager / virt-viewer pass USB devices (the ScanSnap) through SPICE without root
  virtualisation.spiceUSBRedirection.enable = true;

  programs.virt-manager.enable = true;

  users.users.nmurray.extraGroups = [ "libvirtd" "kvm" ];

    # libvirt auto-selects UEFI firmware from descriptors in /etc/qemu/firmware
  environment.etc."qemu/firmware".source =
    "${config.virtualisation.libvirtd.qemu.package}/share/qemu/firmware";

  environment.systemPackages = with pkgs; [
    virt-viewer   # remote-viewer for a lighter SPICE window than virt-manager
    spice-gtk
    swtpm
  ];

  # Let the libvirt NAT bridge (virbr0) through the NixOS firewall for DHCP/DNS to the guest
  networking.firewall.trustedInterfaces = [ "virbr0" ];

  # The T480 (i5-8350U) supports nested virt. Only useful if you later want WSL/Hyper-V inside the guest.
  # boot.extraModprobeConfig = "options kvm_intel nested=1";
}
