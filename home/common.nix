{ osConfig, config, lib, ... }:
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
    * ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPL8XZ7KIhJ7SacYc0efJ+FQyCklHRBFLFhKDR7BPpU2 perseus@kazuha
    * sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIO0nWPCSX+E6Ze1tyHUZABf4gkfTjcxs5fXuqy6EfoYkAAAABHNzaDo= perseus@mycenae
    * sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIPdXXZV1q964neYidTdL/fdyPuIhYzn353qe/G2BP4GvAAAABHNzaDo= perseus@mycenae
    * ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA199id0LXhjvs8cQ/ZEQbWyBqBSv3jz0zFQRdZ+Zpqn perseus@kazuha-signing
  '';

  home.activation.yubikeyKeyPermissions = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -d "${config.home.homeDirectory}/.ssh" ]; then
      chmod 700 "${config.home.homeDirectory}/.ssh"
      for key in id_yubikey_3755 id_yubikey_4022; do
        if [ -e "${config.home.homeDirectory}/.ssh/$key" ]; then
          chmod 600 "${config.home.homeDirectory}/.ssh/$key"
        fi
        if [ -e "${config.home.homeDirectory}/.ssh/$key.pub" ]; then
          chmod 644 "${config.home.homeDirectory}/.ssh/$key.pub"
        fi
      done
    fi
  '';

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "github.com" = {
        hostname = "github.com";
        user = "git";
        identityFile = [
          "~/.ssh/id_yubikey_3755"
          "~/.ssh/id_yubikey_4022"
        ];
        identitiesOnly = true;
      };
      "venti-wg" = {
        hostname = "10.8.0.1";
        user = "non";
        identityFile = [
          "~/.ssh/id_yubikey_3755"
          "~/.ssh/id_yubikey_4022"
        ];
        port = osConfig.ivy.ports.ssh;
      };
      "xiao-wg" = {
        hostname = "10.8.0.5";
        user = "non";
        identityFile = [
          "~/.ssh/id_yubikey_3755"
          "~/.ssh/id_yubikey_4022"
        ];
        port = osConfig.ivy.ports.ssh;
      };
    };
  };
}
