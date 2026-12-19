{ ... }:

{
  programs.mpv = {
    enable = true;
    config = {
      vo = "gpu-next";
      hwdec = "auto-safe";
      hwdec-codecs = "all";
      profile = "gpu-hq";
      deband = true;
      correct-downscaling = true;
      linear-downscaling = true;
      sigmoid-upscaling = true;
      dither-depth = "auto";

      keep-open = "yes";
      save-position-on-quit = true;
      resume-playback = true;
      autofit-larger = "90%x90%";

      osc = true;
      osd-level = 1;

      sub-auto = "fuzzy";
      sub-file-paths = "subs:subtitles:sub";
      slang = "en,eng";

      cache = "yes";
      cache-secs = 120;
      demuxer-max-bytes = "1GiB";
      demuxer-max-back-bytes = "512MiB";

      volume-max = 200;
      screenshot-format = "png";
      ytdl-format = "bv*+ba/b";
    };
  };
}
