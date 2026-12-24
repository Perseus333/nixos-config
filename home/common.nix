{ osConfig, config, ... }:
{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Perseus333";
        email = "perseusmith73@gmail.com";
      };
      gpg.format = "ssh";
      init.defaultBranch = "main";
      gpg.ssh.allowedSignersFile = "${config.home.homeDirectory}/.ssh/allowed_signers";
    };
    signing = {
      key = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";
      signByDefault = true;
    };
  };

  # All my signing keys, so every host can verify every commit
  home.file.".ssh/allowed_signers".text = ''
    * ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILmCmYum3h6kuAsPtUva5LDCkp+fkhTzndJFoBx+Ebcx non@venti
    * ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGTk6nllCMXhUijSy6nWhI/PMSA7n7cNAFz6Vw25b8jE perseus@kazuha-nixos
  '';

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "venti-wg" = {
        hostname = "10.8.0.1";
        user = "non";
        identityFile = "~/.ssh/id_yubikey_3755";
        forwardAgent = true;
        port = osConfig.ports.ssh;
      };
      "xiao-wg" = {
        hostname = "10.8.0.5";
        user = "non";
        identityFile = "~/.ssh/id_yubikey_3755";
        forwardAgent = true;
        port = osConfig.ports.ssh;
      };
    };
  };
}
