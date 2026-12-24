{ pkgs, ... }:

{
  users.users.perseus = {
    isNormalUser = true;
    extraGroups = [ "wheel" "seat" "networkmanager" ];
    password = "1234";
  };
}
