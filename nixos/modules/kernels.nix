# Kernel sources, each exposed as its own upstream namespace. An environment
# picks one with the plain NixOS option:
#
#   boot.kernelPackages = kernels.<source>.<anything that source provides>;
#
# kernels.cachyos.<kernel> resolves to the best build of that kernel for THIS
# machine's CPU (from its facter report, ./hardware.nix): the zen4 build on
# AMD Zen 4/5, else the highest x86-64 level the CPU supports (v4, v3, v2),
# else the generic build; only builds the flake actually offers are tried.
# So one environment gets the right kernel on every machine. Unset, an
# environment runs nixpkgs' default kernel.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  cpu = lib.head (config.hardware.facter.report.hardware.cpu or [ { } ]);
  has = lib.all (f: lib.elem f (cpu.features or [ ]));
  # the x86-64 psABI microarchitecture levels
  v2 = has [
    "cx16"
    "lahf_lm"
    "popcnt"
    "sse4_1"
    "sse4_2"
    "ssse3"
  ];
  v3 =
    v2
    && has [
      "avx"
      "avx2"
      "bmi1"
      "bmi2"
      "f16c"
      "fma"
      "abm"
      "movbe"
      "xsave"
    ];
  v4 =
    v3
    && has [
      "avx512f"
      "avx512bw"
      "avx512cd"
      "avx512dq"
      "avx512vl"
    ];
  zen4 = v4 && (cpu.vendor_name or "") == "AuthenticAMD" && (cpu.family or 0) >= 25;
  targets = # best first
    lib.optional zen4 "zen4"
    ++ lib.optional v4 "x86_64-v4"
    ++ lib.optional v3 "x86_64-v3"
    ++ lib.optional v2 "x86_64-v2";

  best =
    set: name:
    let
      target = lib.findFirst (t: set ? "${name}-${t}") null targets;
    in
    if target == null then set.${name} else set."${name}-${target}";
in
{
  # CachyOS kernels (github:xddxdd/nix-cachyos-kernel). `pinned` builds against
  # that flake's own nixpkgs, which is what its binary cache holds.
  nixpkgs.overlays = [ inputs.nix-cachyos-kernel.overlays.pinned ];
  # its binary cache, declared once in flake.nix's nixConfig
  nix.settings = {
    inherit ((import ../../flake.nix).nixConfig) extra-substituters extra-trusted-public-keys;
  };

  _module.args.kernels = {
    cachyos = lib.mapAttrs (name: _: best pkgs.cachyosKernels name) pkgs.cachyosKernels;
    nixos = pkgs.linuxKernel.packages;
  };
}
