{
  programs.git = {
    enable = true;
    settings.user = {
      name = "dracarys18";
      email = "me@karthihegde.dev";
    };
    ignores = [ "**/.claude/settings.local.json" ];
  };
}
