{
  config,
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

  user = config.ivy.user.name;
  # Expects repo at ~/nixos
  docsDir = "/home/${user}/nixos/docs";

in
{
  system.build.ivy-docs = optionsDoc.optionsCommonMark;

  # Regenerates the docs on every rebuild, if the repo is checked out
  system.activationScripts.gen-ivy-docs.text = ''
    if [ -d ${docsDir} ]; then
      TARGET="${docsDir}/ivy-options.md"
      TMP_FILE=$(mktemp)

      ${pkgs.gnused}/bin/sed -E \
        -e 's|\[/nix/store/[^/]+/([^]]+)\]\([^)]+\)|\1|g' \
        -e 's/^[[:space:]]+$//' \
        ${optionsDoc.optionsCommonMark} | ${pkgs.coreutils}/bin/cat -s > "$TMP_FILE"

      mv "$TMP_FILE" "$TARGET"
      chmod 644 "$TARGET"
      chown ${user}:users "$TARGET"
    fi
  '';
}
