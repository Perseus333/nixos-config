{ config, lib, pkgs, inputs, ... }:

let
  aintServer = pkgs.runCommand "aint-server.py" { } ''
    substitute ${inputs.aint}/server.py $out \
      --replace-fail ${lib.escapeShellArg "addr = ('', PORT)"} ${lib.escapeShellArg "addr = ('127.0.0.1', PORT)"}
  '';
in
{
  services.aint = {
    enable = true;
    port = config.ports.aint;
  };
  systemd.services.aint.serviceConfig.ExecStart = lib.mkForce "${pkgs.python3}/bin/python3 ${aintServer}";
}
