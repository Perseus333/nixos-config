{ config, pkgs, ... }:
{
  programs.zsh.enable = true;

  users.users.${config.ivy.user.name} = {
    uid = 1000;
    shell = pkgs.zsh;
    extraGroups = [
      "seat"
      "networkmanager"
    ];
  };
}
