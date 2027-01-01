{
  config,
  inputs,
  secrets,
  ...
}:

{
  imports = [
    inputs.vulnix-report.nixosModules.default
  ];

  sops.secrets."vulnix-discord-webhook".sopsFile = "${secrets}/services/vulnix.yaml";

  services.vulnix-report = {
    enable = true;
    webhookSecretFile = config.sops.secrets."vulnix-discord-webhook".path;
    flake = "github:Perseus333/nixos-config";
    minSeverity = "HIGH";
  };
}
