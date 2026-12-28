{
  lib,
  pkgs,
  options,
  ...
}:

let
  # Filter out just the options from the "ivy" namespace
  ivyOptions = lib.filterAttrs (n: _: n == "ivy") options;

  optionsDoc = pkgs.nixosOptionsDoc {
    options = ivyOptions;
  };
in
{
  system.build.ivy-docs = optionsDoc.optionsCommonMark;
}
