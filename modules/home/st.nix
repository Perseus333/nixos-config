{ pkgs, config, lib, ... }:

let
  mySt = pkgs.st.overrideAttrs (oldAttrs: rec {
    configFile = pkgs.writeText "config.def.h" (builtins.readFile ./st-config.h);

    patches = oldAttrs.patches ++ [
      (pkgs.fetchpatch {
        url = "https://st.suckless.org/patches/scrollback-reflow-standalone/st-scrollback-reflow-standalone-0.9.3.diff";
        sha256 = "0js3w1lvj8p4j6ahipipn2f8ky6p5agb9cq8x8ikx39xaxpfd0zp";
      })
    ];

    postPatch =
      (if oldAttrs ? postPatch then
        (if builtins.isList oldAttrs.postPatch
         then builtins.concatStringsSep "\n" oldAttrs.postPatch
         else oldAttrs.postPatch)
       else "")
      + ''
        cp ${configFile} config.def.h
      '';
  });
in
{
  home.packages = [ mySt ];
}
