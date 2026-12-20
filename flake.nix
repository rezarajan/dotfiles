{
  description = "cascadura's dotfiles: home-manager profiles and NixOS hosts";

  # One flake for the whole repo:
  #
  #   home-manager switch --flake ~/git/dotfiles#cascadura      this CachyOS host
  #   home-manager switch --flake ~/git/dotfiles#dev            dev profile on any Linux
  #   nixos-rebuild switch --flake ~/git/dotfiles#workstation   NixOS (also: dev, personal)
  #   nix run ~/git/dotfiles#dev-vm                             the dev host in a VM
  #
  # home-manager/ holds the user environment (profiles/ + desktop/ + dotfiles/),
  # nixos/ the system side. See readme.md.

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # CachyOS kernels (workstation/personal). `release` is the branch the
    # author's Hydra has built into cache.lantian.pub; its nixpkgs is NOT
    # overridden, so patches and kernel version stay matched (see its README).
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
    taskbook-sh.url = "github:taskbook-sh/taskbook";
  };

  outputs =
    inputs@{
      nixpkgs,
      home-manager,
      taskbook-sh,
      ...
    }:
    let
      system = "x86_64-linux";
      lib = nixpkgs.lib;

      # Shared by the standalone home-manager configs and the NixOS hosts, so
      # both see the same package set.
      overlays = [
        # NOTE: nixpkgs' cargoSetupHook (cargoUseSystemLibs) makes every
        # buildRustPackage link SYSTEM libraries instead of the copies bundled
        # in -sys crates (nixpkgs PR #537108). A package that doesn't declare
        # those libraries yet fails in the crate's build script, e.g.
        #   zstd-sys: "The system library `libzstd` ... was not found"
        # (tracking: NixOS/nixpkgs#570943). Prefer `nix flake update nixpkgs`
        # once unstable carries the fix; until then add the libraries one crate
        # at a time here, e.g.
        #
        #   (final: prev: {
        #     codex = prev.codex.overrideAttrs (old: {
        #       buildInputs = old.buildInputs ++ [ final.zstd final.sqlite ];
        #     });
        #   })
        #
        # Last resort: `dontCargoUseSystemLibs = true;` in the same overrideAttrs.
        taskbook-sh.overlays.default
      ];

      pkgs = import nixpkgs {
        inherit system overlays;
        config.allowUnfree = true;
      };

      # A standalone (non-NixOS) home-manager configuration.
      mkHome =
        modules:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [ ./home-manager ] ++ modules;
        };

      mkHost =
        name:
        lib.nixosSystem {
          specialArgs = { inherit inputs overlays; };
          modules = [
            ./nixos/modules
            ./nixos/hosts/${name}
            { networking.hostName = lib.mkDefault name; }
          ];
        };
    in
    {
      homeConfigurations = {
        # This CachyOS machine: everything it had before the split. GUI apps
        # and the desktop session come from the distro; nix supplies the dev
        # toolchain, the CLI tools and every config/theme.
        cascadura = mkHome [ ./home-manager/hosts/cascadura.nix ];

        # The portable development environment alone: CLI toolchain, shell,
        # editor. For any non-NixOS Linux box (a server, a container, WSL).
        dev = mkHome [ { dotfiles.profiles.dev.enable = true; } ];
      };

      nixosConfigurations = lib.genAttrs [ "dev" "personal" "workstation" ] mkHost;

      # Boot a host in a throwaway QEMU VM on its real btrfs/snapper disk
      # layout (disko's vmWithDisko): `nix run .#dev-vm`, `.#vm-workstation`, ...
      apps.${system} =
        let
          vmApp = c: {
            type = "app";
            program = "${c.config.system.build.vmWithDisko}/bin/disko-vm";
          };
        in
        lib.mapAttrs' (n: c: lib.nameValuePair "vm-${n}" (vmApp c)) inputs.self.nixosConfigurations
        // {
          dev-vm = vmApp inputs.self.nixosConfigurations.dev;
        };

      # `nix flake check`: build the home configs, EVALUATE the hosts (building
      # a whole NixOS system, kernel included, is not a check).
      checks.${system} =
        lib.mapAttrs' (
          n: c: lib.nameValuePair "home-${n}" c.activationPackage
        ) inputs.self.homeConfigurations
        // lib.mapAttrs' (
          n: c:
          lib.nameValuePair "nixos-${n}" (
            pkgs.writeText "nixos-${n}" (
              builtins.unsafeDiscardOutputDependency c.config.system.build.toplevel.drvPath
            )
          )
        ) inputs.self.nixosConfigurations;

      formatter.${system} = pkgs.nixfmt;
    };
}
