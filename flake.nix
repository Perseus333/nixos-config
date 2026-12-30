{
  description = "IVY NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko/";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    impermanence.url = "github:nix-community/impermanence";
    nix-minecraft.url = "github:Infinidoge/nix-minecraft";
    deploy-rs.url = "github:serokell/deploy-rs";
    aint.url = "github:Perseus333/aint";
    ivanti-secure-access = {
      url = "github:Perseus333/ivanti-secure-access";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    helium-browser = {
      url = "github:ominit/helium-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lad = {
      url = "github:Perseus333/lad";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      sops-nix,
      home-manager,
      nix-minecraft,
      deploy-rs,
      disko,
      impermanence,
      aint,
      helium-browser,
      lanzaboote,
      ...
    }@inputs:
    let
      system = "x86_64-linux";

      mkHost =
        {
          host,
          home,
          keyFile ? "/var/lib/sops-nix/key.txt",
          extraModules ? [ ],
        }:
        nixpkgs.lib.nixosSystem {
          specialArgs = {
            inherit inputs;
            secrets = "${self}/secrets";
          };
          modules = [
            host

            sops-nix.nixosModules.sops
            {
              sops.defaultSopsFormat = "yaml";
              sops.age.keyFile = keyFile;
              sops.age.generateKey = false;
            }

            {
              nixpkgs.overlays = [
                (final: prev: {
                  # To load latest models
                  pi-coding-agent = nixpkgs-unstable.legacyPackages.${system}.pi-coding-agent;
                  helium = helium-browser.packages.${system}.helium;
                })
              ];
            }

            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "bak";
            }
            ({ config, ... }: {
              home-manager.users.${config.ivy.user.name} = import home;
            })
          ]
          ++ extraModules;
        };

      ventiVm = nixpkgs.lib.nixosSystem {
        specialArgs = {
          inherit inputs;
          secrets = "${self}/secrets";
        };
        modules = [
          ./hosts/venti-vm
          (nixpkgs + "/nixos/modules/virtualisation/qemu-vm.nix")
          aint.nixosModules.default
        ];
      };

      ventiHardeningTest = nixpkgs.legacyPackages.${system}.testers.runNixOSTest {
        name = "venti-hardening";
        node.pkgsReadOnly = false;
        node.specialArgs = {
          inherit inputs;
          secrets = "${self}/secrets";
        };
        nodes.machine = {
          imports = [
            ./hosts/venti-vm
            aint.nixosModules.default
          ];
        };
        testScript = builtins.readFile ./hosts/venti-vm/test.py;
      };

      fleetNetTest = nixpkgs.legacyPackages.${system}.testers.runNixOSTest {
        name = "fleet-net";
        node.pkgsReadOnly = false;
        nodes = import ./hosts/fleet-net-test/nodes.nix;
        testScript = builtins.readFile ./hosts/fleet-net-test/test.py;
      };
    in
    {
      nixosConfigurations = {
        venti = mkHost {
          host = ./hosts/venti;
          home = ./home/non;
          keyFile = "/persist/var/lib/sops-nix/key.txt";
          extraModules = [
            nix-minecraft.nixosModules.minecraft-servers
            { nixpkgs.overlays = [ nix-minecraft.overlay ]; }
            disko.nixosModules.disko
            impermanence.nixosModules.impermanence
            aint.nixosModules.default
          ];
        };

        venti-vm = ventiVm;

        xiao = mkHost {
          host = ./hosts/xiao;
          home = ./home/non;
        };

        kazuha = mkHost {
          host = ./hosts/kazuha;
          home = ./home/perseus;
          extraModules = [
            disko.nixosModules.disko
            lanzaboote.nixosModules.lanzaboote
            inputs.lad.nixosModules.default
          ];
        };
      };

      deploy.nodes.xiao = {
        hostname = "xiao-wg";
        profiles.system = {
          user = "non";
          path = deploy-rs.lib.${system}.activate.nixos self.nixosConfigurations.xiao;
          sshUser = "non";
        };
      };

      checks = builtins.mapAttrs (system: deployLib: deployLib.deployChecks self.deploy) deploy-rs.lib;

      packages.${system} =
        let
          docs = nixpkgs.lib.nixosSystem {
            inherit system;
            specialArgs = { secrets = "${self}/secrets"; };
            modules = [
              sops-nix.nixosModules.sops
              ./modules/base/gen-docs.nix
              ./modules/base/hardening-profiles.nix
              ./modules/base/roles.nix
              ./modules/base/users.nix
              ./modules/base/zfs.nix
              ./modules/networking/firewall-zones.nix
              ./modules/networking/port-map.nix
              {
                networking.hostName = "docs";
                system.stateVersion = "26.05";
              }
            ];
          };
        in
        {
          ivy-docs = docs.config.system.build.ivy-docs;
          venti-vm = ventiVm.config.system.build.vm;
          venti-hardening-test = ventiHardeningTest;
          fleet-net-test = fleetNetTest;
        };
    };
}
