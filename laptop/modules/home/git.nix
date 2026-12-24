{ config, pkgs, ... }:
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

  home.file.".ssh/allowed_signers".text = ''
    ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGTk6nllCMXhUijSy6nWhI/PMSA7n7cNAFz6Vw25b8jE perseus@kazuha-nixos
  '';
}
