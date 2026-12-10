{
  config,
  pkgs,
  ...
}:

let
  autocam = pkgs.stdenvNoCC.mkDerivation {
    name = "obs-autocam";
    src = ../../obs/autocam.swift;
    dontUnpack = true;
    buildPhase = ''
      unset SDKROOT DEVELOPER_DIR MACOSX_DEPLOYMENT_TARGET
      HOME=$TMPDIR /usr/bin/swiftc -O -swift-version 6 $src -o obs-autocam
    '';
    installPhase = "mkdir -p $out/bin && cp obs-autocam $out/bin/";
  };
in
{
  launchd.agents.obs-autocam = {
    enable = true;
    config = {
      ProgramArguments = [ "${autocam}/bin/obs-autocam" ];
      RunAtLoad = true;
      KeepAlive = true;
      ProcessType = "Interactive";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/obs-autocam.log";
    };
  };

  launchd.agents.obs-settings = {
    enable = true;
    config = {
      ProgramArguments = [
        "${pkgs.rsync}/bin/rsync"
        "--archive"
        "--ignore-existing"
        "${../../config/obs}/"
        "${config.home.homeDirectory}/Library/Application Support/obs-studio/"
      ];
      RunAtLoad = true;
    };
  };
}
