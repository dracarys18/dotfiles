{
  programs.git = {
    settings = {
      user.signingkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFHGo84IGTNa1zi4ckKllR3w9/ihV52b3BWEJpitcqME";
      gpg.format = "ssh";
      gpg.ssh.program = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
      commit.gpgsign = true;
    };
  };
}
