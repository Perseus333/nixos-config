{ config, pkgs, ... }:

let
  inherit (config.home) username;
  pi = pkgs.pi-coding-agent;
  bwrap = "${pkgs.bubblewrap}/bin/bwrap";
in
{
  home.packages = [
    (pkgs.writeShellScriptBin "pi" ''
      set -euo pipefail

      home="$HOME"
      cwd="$PWD"

      if [ "$cwd" = "$home" ] || [ "$cwd" = "/" ] || [ "$cwd" = "/home" ]; then
        echo "pi-sandbox: refusing to expose $cwd; run from a project directory" >&2
        exit 1
      fi

      agent_dir="''${PI_CODING_AGENT_DIR:-$home/.pi/agent}"
      case "$agent_dir" in
        /*) ;;
        *) agent_dir="$cwd/$agent_dir" ;;
      esac
      mkdir -p "$agent_dir"

      session_slug="$(printf '%s' "$cwd" | sed 's|^/*||; s|[/\\:]|-|g')"
      session_dir="$agent_dir/sessions/--$session_slug--"
      memory_slug="$(printf '%s' "$cwd" | sed 's|^/*||; s|[^a-zA-Z0-9._-]\+|-|g; s|^-*||; s|-*$||' | cut -c1-80)"
      memory_slug="''${memory_slug:-root}"
      memory_hash="$(printf '%s' "$cwd" | sha256sum | cut -c1-8)"
      memory_file="$agent_dir/memories/$memory_slug-$memory_hash.md"
      mkdir -p "$session_dir" "$agent_dir/memories"
      touch "$memory_file" "$agent_dir/models-store.json"

      path="/etc/profiles/per-user/${username}/bin:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin"
      if [ -n "''${PATH:-}" ]; then
        path="$path:$PATH"
      fi

      env_args=()
      add_env() {
        local name="$1"
        if [ -n "''${!name:-}" ]; then
          env_args+=(--setenv "$name" "''${!name}")
        fi
      }

      for name in TERM COLORTERM LANG LC_ALL LC_CTYPE TZ TZDIR TERMINFO TERMINFO_DIRS \
        LOCALE_ARCHIVE LOCALE_ARCHIVE_2_27 EDITOR VISUAL PAGER \
        XDG_CONFIG_DIRS XDG_DATA_DIRS NIX_SSL_CERT_FILE NIX_PROFILES; do
        add_env "$name"
      done
      if [ -n "''${PI_CODING_AGENT_DIR:-}" ]; then
        env_args+=(--setenv PI_CODING_AGENT_DIR "$agent_dir")
      fi

      agent_args=(--tmpfs "$agent_dir")
      shopt -s dotglob nullglob
      for entry in "$agent_dir"/*; do
        case "$(basename "$entry")" in
          sessions|memories|crashes.json|models-store.json) continue ;;
        esac
        agent_args+=(--ro-bind "$entry" "$entry")
      done
      shopt -u dotglob nullglob
      agent_args+=(
        --bind "$agent_dir/models-store.json" "$agent_dir/models-store.json"
        --ro-bind /dev/null "$agent_dir/crashes.json"
        --bind "$session_dir" "$agent_dir/sessions/--$session_slug--"
        --bind "$memory_file" "$agent_dir/memories/$memory_slug-$memory_hash.md"
      )

      exec ${bwrap} \
        --unshare-all \
        --share-net \
        --die-with-parent \
        --new-session \
        --clearenv \
        --ro-bind /nix /nix \
        --ro-bind /etc /etc \
        --ro-bind /bin /bin \
        --ro-bind /usr /usr \
        --ro-bind /run/current-system /run/current-system \
        --proc /proc \
        --dev /dev \
        --tmpfs /tmp \
        --tmpfs "$home" \
        "''${agent_args[@]}" \
        --bind "$cwd" "$cwd" \
        --chdir "$cwd" \
        --setenv HOME "$home" \
        --setenv USER "${username}" \
        --setenv LOGNAME "${username}" \
        --setenv SHELL "''${SHELL:-/run/current-system/sw/bin/bash}" \
        --setenv PATH "$path" \
        "''${env_args[@]}" \
        -- ${pi}/bin/pi "$@"
    '')
  ];
}
