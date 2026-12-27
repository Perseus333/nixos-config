{ ... }:
{
  networking.networkmanager.enable = true;
  time.timeZone = "Europe/London";
  services.logind.settings.Login.HandlePowerKey = "suspend";
}
