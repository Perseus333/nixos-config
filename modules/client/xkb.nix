{ ... }:
{
  services.xserver.xkb = {
    layout = "es-cm";
    variant = "";
    extraLayouts.es-cm = {
      description = "Spanish (custom Colemak)";
      languages   = [ "spa" "cat" ];
      symbolsFile = ./xkb/es-cm;
    };
  };

  #console.useXkbConfig = true;   # optional, see the console caveat below
}
