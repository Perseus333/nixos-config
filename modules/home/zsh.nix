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

      bindkey -e
      bindkey '^[[1;5D' backward-word
      bindkey '^[[1;5C' forward-word
    '';
  };
}
