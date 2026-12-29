# Imperative Networking

This is a guide for the steps outside of the NixOS config that need to be carried out in order for the networking of this setup to work.

## VPS Firewalls

The following ports should be enabled in the VPS firewall:

|Port|Type|Use|
|---|---|---|
|1558|UDP|Wireguard|

During initial setup only, you may also open port 22/TCP for bootstrap SSH. Remember to close it afterwards; the NixOS firewall only exposes SSH on `wg0`.

## Setting up DNS-01 Challenge

To avoid having any open ports, certificates are issued through the Porkbun DNS API.

1. Get the Porkbun API keys from the registrar account.

2. Store the required environment variables in `secrets/services/porkbun-dns-tokens.env` (dotenv format) and encrypt it with SOPS:

   ```sh
   sops secrets/services/porkbun-dns-tokens.env
   ```

3. `modules/networking/cert-manager.nix` loads that secret for the `acme` user and configures `security.acme.certs."perseuslynx.dev"` with `dnsProvider = "porkbun"` for `perseuslynx.dev` and `*.perseuslynx.dev`.

### Setting up DNS records

In Porkbun, or whatever your registrar may be, set up the following records:

|Type|Host|Value|Use|
|---|---|---|---|
|A|`*.perseuslynx.dev`|XIAO_IP|Subdomains|
|ALIAS|`perseuslynx.dev`|perseus333.github.io|Base domain (this may change if self-hosting the website)|

The DNS-01 challenge is handled through the Porkbun API, so no `acme-dns` service or `_acme-challenge` records are needed. WireGuard clients resolve the service subdomains through Unbound to `10.8.0.1`.

## Renewing certificates

On `venti`, ACME renewal runs automatically. To trigger and inspect it manually:

```sh
sudo systemctl start acme-order-renew-perseuslynx.dev.service
journalctl -u acme-order-renew-perseuslynx.dev.service -f
```
