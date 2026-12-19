{ inputs, ... }:

{
  programs.fish.shellAliases = {
    tf = "terraform";
    pdf = "mupdf-gl -I";
    sshat = "ssh aether";
    file = "y";
    yabai-restart = ''launchctl kickstart -k gui/(id -u)/org.nixos.yabai'';
    skhd-restart = ''launchctl kickstart -k gui/(id -u)/org.nixos.skhd'';
  };

  home.sessionPath = [
    "/opt/homebrew/bin"
    "/opt/homebrew/sbin"
  ];

  programs.man.generateCaches = false;

  home.sessionVariables.ANTHROPIC_SMALL_FAST_MODEL = "claude-sonnet-4-6";

  xdg.configFile."fish/conf.d/kubectl_aliases.fish".source =
    "${inputs.kubectl-aliases}/.kubectl_aliases.fish";
}
