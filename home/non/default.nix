{ ... }:
{
  imports = [ ../common.nix ];

  home.stateVersion = "25.11";

  programs.bash = {
    enable = true;
  };

  programs.vim.enable = true;
  home.sessionVariables.EDITOR = "vim";
}
