{ config, lib, pkgs, ... }:

{
  environment.sessionVariables.SOPS_AGE_KEY_FILE = config.sops.age.keyFile;

  security.sudo.extraConfig = ''
    Defaults timestamp_timeout=0
    Defaults env_keep+="SOPS_AGE_KEY_FILE"
  '';
}
