{ pkgs, ... }:

{
  programs.yazi = {
    enable = true;
    enableFishIntegration = true;
    extraPackages = [ pkgs.mpv ];
    settings = {
      opener.play = [
        {
          run = "mpv %s";
          desc = "Play with mpv";
          orphan = true;
          for = "unix";
        }
      ];
      opener.pdf = [
        {
          run = "mupdf-gl -I %s";
          desc = "Open PDF with mupdf";
          orphan = true;
          for = "unix";
        }
      ];
      open.prepend_rules = [
        {
          mime = "application/pdf";
          use = "pdf";
        }
      ];
    };
  };
}
