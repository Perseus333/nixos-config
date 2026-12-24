{ pkgs, config, lib, ... }:

let
  promptDir = "$" + "{_prompt_dir}";
in
{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    initContent = ''
      # ---- Shell prompt ----
      function _set_prompt_dir {
        if [[ "$PWD" == "$HOME" ]]; then
          _prompt_dir=""
        else
          _prompt_dir="''${PWD/#$HOME/~}"$'\n'
        fi
      }
      autoload -Uz add-zsh-hook
      add-zsh-hook precmd _set_prompt_dir

      setopt prompt_subst
      PROMPT='${promptDir}δ '

      # ---- NixOS rebuild helpers ----
      rebuild-nixos() {
        local action="''${1:-switch}"
        local host="''${2:-$(hostname)}"
        local extra_args=""

        if [[ "$host" != "$(hostname)" && "$action" != "build" ]]; then
          read "confirm?You are targeting '$host' but you are on '$(hostname)'. Are you sure? [y/N] "
          [[ $confirm == [yY] ]] || return 1
        fi

        if [ "$action" = "build" ]; then
          extra_args="--no-link"
        fi

        sudo nixos-rebuild "$action" --flake "$HOME/nixos#$host" $extra_args
      }

      function test-nixos()   { rebuild-nixos test   "$1"; }
      function switch-nixos() { rebuild-nixos switch "$1"; }
      function build-nixos()  { rebuild-nixos build  "$1"; }
    '';
  };
}
