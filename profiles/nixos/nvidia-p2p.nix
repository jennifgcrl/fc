{ lib, config, ... }:
let
  # NVIDIA open kernel modules with PCIe BAR1 P2P enabled on pre-Hopper GPUs
  # (e.g. RTX 4090). The patch is a port of the tinygrad 565.57.01-p2p mod; it
  # is version-specific, so the driver is pinned here rather than following
  # nvidiaPackages.latest.
  #
  # Source of truth: the single commit on branch <version>-p2p in
  # ~/code/open-gpu-kernel-modules; ./patches/*.patch is generated from it.
  # To update, run an AI agent in that repo with: "Port the P2P commit from the
  # newest *-p2p branch onto upstream tag <new version> as branch
  # <new version>-p2p, then regenerate the patch (git diff <tag>..HEAD) into
  # ~/code/fc/profiles/nixos/patches/ and bump version + hashes in
  # nvidia-p2p.nix; verify with nvidia-smi topo -p2p r after reboot."
  version = "620.73.04";
  latest = config.boot.kernelPackages.nvidiaPackages.latest.version;
in
{
  warnings = lib.optional (lib.versionOlder version latest) ''
    nvidia-p2p: driver is pinned to ${version} but nixpkgs has ${latest}.
    Port the P2P patch (see profiles/nixos/nvidia-p2p.nix) to pick it up.
  '';

  hardware.nvidia.open = lib.mkForce true;
  hardware.nvidia.package = lib.mkForce (
    config.boot.kernelPackages.nvidiaPackages.mkDriver {
      inherit version;
      # Hashes are the ones nixpkgs uses for its stock package of this version.
      sha256_64bit = "sha256-tfLi1dqENbMlOTBAFbib9+si/grsjNaQW3puip+bjxs=";
      sha256_aarch64 = "sha256-45QZFS3Hs9hN4tKRrfmripADVpZQqksB7pAEZaS+XkA=";
      openSha256 = "sha256-+GPU2bXC/QWZTt0eH3dTvI0bMAta1GCdU2WFI4E4LWE=";
      settingsSha256 = "sha256-Wrv0F7Eo9X/0Xv5DclI9aIe3FcRtbu9okQJuWBjL8es=";
      persistencedSha256 = "sha256-QOndl1q7veD5aB6AfEe0/K2QHR8+ftLsei/aQrUCN3Q=";
      patchesOpen = [ ./patches/nvidia-open-${version}-bar1-p2p.patch ];
    }
  );
}
