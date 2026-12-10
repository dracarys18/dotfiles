{
  vim = {
    globals = {
      mapleader = " ";
      maplocalleader = " ";
      python_highlight_all = 1;
    };

    lineNumberMode = "number";
    searchCase = "smart";
    undoFile.enable = true;
    preventJunkFiles = false;
    vendoredKeymaps.enable = false;
    lazy.enable = false;

    opts = {
      tm = 700;
      guifont = "Hasklug Nerd Font Mono,Hack Nerd Font,NotoEmoji Nerd Font:h11";

      autoread = true;
      foldmethod = "indent";
      showmode = false;
      showtabline = 0;
      autoindent = true;
      tabstop = 4;
      softtabstop = 4;
      shiftwidth = 4;
      expandtab = true;
      hidden = true;
      wrap = false;
      clipboard = "unnamedplus";
      completeopt = "menuone,noselect,popup";

      termguicolors = true;
      signcolumn = "yes";
      list = true;
    };
  };
}
