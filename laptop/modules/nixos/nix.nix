{ ... }:
{
  imports = [ ./services/boot-gc.nix ];

  services.boot-gc = {
    enable = true;
    keep = 3;
    delay = "1h";
  };
}
