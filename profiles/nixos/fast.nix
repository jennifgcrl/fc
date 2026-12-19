{
  pkgs,
  nixpkgs-fast,
  ...
}:
let
  fast = import nixpkgs-fast {
    inherit (pkgs.stdenv.hostPlatform) system;
    config.allowUnfree = true;
  };
in
{
  boot.kernelPackages = pkgs.linuxPackagesFor fast.linux;
  hardware.cpu.amd.microcodePackage = fast.microcode-amd;
  hardware.cpu.intel.microcodePackage = fast.microcode-intel;
  services.tailscale.package = fast.tailscale;
  nixpkgs.overlays = [
    (_: _: { inherit (fast) linux-firmware; })
  ];
}
