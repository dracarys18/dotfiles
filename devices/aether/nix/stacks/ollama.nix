{ ... }:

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
}
