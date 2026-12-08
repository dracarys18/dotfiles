{
  lib,
  ...
}:

{
  services.ollama = {
    enable = true;
    host = "10.88.0.1";
    loadModels = [ "hf.co/gpustack/bge-m3-GGUF:Q8_0" ];
    syncModels = true;
  };

  systemd.services.ollama = {
    unitConfig.StartLimitIntervalSec = 0;
    serviceConfig = {
      Restart = "on-failure";
      RestartSec = "2s";
    };
  };

  systemd.services.ollama-model-loader = {
    wantedBy = lib.mkForce [ ];
    after = [ "podman-adguardhome.service" ];
    restartIfChanged = false;
    stopIfChanged = false;
  };

  systemd.timers.ollama-model-loader = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "5min";
      Unit = "ollama-model-loader.service";
    };
  };
}
