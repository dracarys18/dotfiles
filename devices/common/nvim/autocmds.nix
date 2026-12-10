{
  vim = {
    augroups = [
      {
        name = "AutoRead";
        clear = true;
      }
    ];

    autocmds = [
      {
        event = [
          "FocusGained"
          "TermClose"
          "TermLeave"
          "BufEnter"
          "CursorHold"
        ];
        group = "AutoRead";
        command = "checktime";
      }
      {
        event = [ "FileChangedShellPost" ];
        group = "AutoRead";
        command = "echomsg 'File reloaded from disk'";
      }
      {
        event = [
          "BufWinLeave"
          "BufLeave"
          "BufWritePost"
          "BufHidden"
          "QuitPre"
        ];
        pattern = [ "?*" ];
        nested = true;
        command = "silent! mkview!";
      }
      {
        event = [ "BufWinEnter" ];
        pattern = [ "?*" ];
        command = "silent! loadview";
      }
      {
        event = [
          "BufNewFile"
          "BufRead"
        ];
        pattern = [ "*.sol" ];
        command = "set ft=solidity";
      }
    ];
  };
}
