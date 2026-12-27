{ ... }:
{
  imports = [
    ./bluetooth.nix
    ./boot.nix
    ./desktop.nix
    ./fonts.nix
    ./services.nix
    ./system.nix
    ./users.nix
    ./xkb.nix
  ];

  ivy.roles.client.enable = true;
  ivy.user.name = "perseus";
}
