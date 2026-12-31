{
  description = "cascadura's dotfiles: home-manager profiles and NixOS hosts";

  # One flake for the whole repo. Everything goes through one command:
  #
  #   nix run github:<owner>/<repo>        install, switch, or set up home (a menu)
  #
  # nixos/hosts/ are the environments, nixos/modules/ what they are made of,
  # home-manager/ the user side. See readme.md.

  # The CachyOS kernels' binary cache, known before any system exists (installs
  # build with --accept-flake-config); nixos/modules/kernels.nix reads it too.
  nixConfig = {
    extra-substituters = [ "https://cache.lantian.pub/lantian" ];
    extra-trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
  };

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
    # KDE Plasma settings (shortcuts, KWin, panels) declared in home-manager
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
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
          modules = [
            ./home-manager
            inputs.plasma-manager.homeModules.plasma-manager
          ]
          ++ modules;
        };

      dirs =
        path:
        lib.optionals (builtins.pathExists path) (
          lib.attrNames (lib.filterAttrs (_: t: t == "directory") (builtins.readDir path))
        );
      # environments: what a system is
      hosts = dirs ./nixos/hosts;
      # machines: what it runs on. nixos/machines/<hostname>/ exists only in a
      # machine's own clone (/etc/nixos), staged in git but never committed
      # (.gitignore): its hardware report and the environment it runs.
      machines = dirs ./nixos/machines;

      homeFiles = lib.mapAttrs' (
        file: _: lib.nameValuePair (lib.removeSuffix ".nix" file) (mkHome [ ./home-manager/hosts/${file} ])
      ) (lib.filterAttrs (file: _: lib.hasSuffix ".nix" file) (builtins.readDir ./home-manager/hosts));

      mkSystem =
        modules:
        lib.nixosSystem {
          specialArgs = { inherit inputs overlays; };
          modules = [ ./nixos/modules ] ++ modules;
        };
      machine =
        name:
        let
          dir = ./nixos/machines/${name};
        in
        mkSystem (
          [
            ./nixos/hosts/${lib.trim (builtins.readFile (dir + "/environment"))}
            {
              networking.hostName = name;
              hardware.facter.reportPath = dir + "/facter.json";
            }
          ]
          ++ lib.optional (builtins.pathExists (dir + "/default.nix")) dir
        );
    in
    {
      # Every file in home-manager/hosts/ is a configuration of the same name:
      # hosts/cascadura.laptop.nix is `--flake .#cascadura.laptop`.
      homeConfigurations = homeFiles // {
        # The portable development environment alone: CLI toolchain, shell,
        # editor. For any non-NixOS Linux box (a server, a container, WSL).
        dev = mkHome [ { dotfiles.profiles.dev.enable = true; } ];
      };

      # <hostname>: what plain `nixos-rebuild switch` builds on a machine.
      # <env>: an environment without a machine (nix flake check, install checks).
      nixosConfigurations =
        lib.genAttrs hosts (
          env:
          mkSystem [
            ./nixos/hosts/${env}
            { networking.hostName = lib.mkDefault env; }
          ]
        )
        // lib.genAttrs machines machine;

      # `dotfiles`: the menu that installs, switches and sets up home
      # (nixos/dotfiles.nix), by running the upstream tools.
      packages.${system}.default = pkgs.callPackage ./nixos/dotfiles.nix {
        flake = inputs.self;
        inherit hosts;
        homes = lib.attrNames inputs.self.homeConfigurations;
        inherit (inputs.self.homeConfigurations.dev.config.dotfiles) remote;
        home-manager = inputs.home-manager.packages.${system}.default;
      };

      apps.${system}.default = {
        type = "app";
        program = lib.getExe inputs.self.packages.${system}.default;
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
