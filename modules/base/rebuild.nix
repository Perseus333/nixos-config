# rebuild-nixos script - expects repository at ~/nixos
{ pkgs, ... }:

let
  rebuild = pkgs.writeShellApplication {
    name = "rebuild-nixos";
    text = ''
      action="''${1:-switch}"
      host="''${2:-$HOSTNAME}"
      extra_args=()

      if [[ "$host" != "$HOSTNAME" && "$action" != "build" ]]; then
        read -rp "You are targeting '$host' but you are on '$HOSTNAME'. Are you sure? [y/N] " confirm
        [[ $confirm == [yY] ]] || exit 1
      fi

      if [[ "$action" == "build" ]]; then
        extra_args+=(--no-link)
      fi

      sudo env NIX_REMOTE=daemon nixos-rebuild "$action" --flake "$HOME/nixos#$host" "''${extra_args[@]}"
    '';
  };

  alias =
    action:
    pkgs.writeShellScriptBin "${action}-nixos" ''
      exec ${rebuild}/bin/rebuild-nixos ${action} "$@"
    '';
in
{
  environment.systemPackages = [
    rebuild
  ]
  ++ map alias [
    "test"
    "switch"
    "build"
    "boot"
  ];
}
