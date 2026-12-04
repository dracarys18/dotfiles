{ inputs, pkgs, ... }:

{
  services.tailscale = {
    enable = true;
    overrideLocalDns = true;
    package =
      inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.tailscale.overrideAttrs
        (_: {
          version = "1.106.3";
          patches = [ ];
          src = pkgs.fetchFromGitHub {
            owner = "tailscale";
            repo = "tailscale";
            tag = "v1.106.3";
            hash = "sha256-xdNOzdp+ZI4y2zL4nYnvccFxq/cchQ+S3AG3Qwyf2/w=";
          };
          vendorHash = "sha256-OtxkMh/cpH2wN0+yThIRCVgtTwzK7rCqDl0LDgrVEYg=";
        });
  };
}
