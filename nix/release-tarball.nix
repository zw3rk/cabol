# Release tarball over the standalone binaries from `.#cabol-static`.
# Layout: bin/{cabol,pascard,adabasic,cardalog,karda,cardaql,uplcc,spada,forthano,lamada,linada,adatalk,objuplc,cabol-dap}, README.md,
# RELEASE-NOTES.md, plus LICENSE when the checkout carries one.
# CI renames the artifact to cabol-<TAG>-<TARGET>.tar.gz and publishes
# SHA256SUMS alongside it.
{ lib, pkgs, cabolStatic }:
let
  inherit (pkgs.stdenv) hostPlatform;
  licenseFile =
    if builtins.pathExists ../LICENSE then [ ../LICENSE ] else [ ];
in
pkgs.runCommand "cabol-release-tarball-0.9.2" { } ''
  mkdir -p staging/bin
  cp ${cabolStatic}/bin/cabol staging/bin/
  cp ${cabolStatic}/bin/pascard staging/bin/
  cp ${cabolStatic}/bin/karda staging/bin/
  cp ${cabolStatic}/bin/cardalog staging/bin/
  cp ${cabolStatic}/bin/adabasic staging/bin/
  cp ${cabolStatic}/bin/cardaql staging/bin/
  cp ${cabolStatic}/bin/uplcc staging/bin/
  cp ${cabolStatic}/bin/spada staging/bin/
  cp ${cabolStatic}/bin/forthano staging/bin/
  cp ${cabolStatic}/bin/lamada staging/bin/
  cp ${cabolStatic}/bin/linada staging/bin/
  cp ${cabolStatic}/bin/objuplc staging/bin/
  cp ${cabolStatic}/bin/adatalk staging/bin/
  cp ${cabolStatic}/bin/cabol-dap staging/bin/
  chmod +x staging/bin/*
  cp ${../README.md} staging/README.md
  cp ${../RELEASE-NOTES.md} staging/RELEASE-NOTES.md
  ${lib.optionalString (licenseFile != [ ]) "cp ${builtins.head licenseFile} staging/LICENSE"}
  mkdir -p "$out"
  tar --sort=name --mtime='2026-01-01' -czf \
    "$out/cabol-static-${hostPlatform.system}.tar.gz" \
    -C staging bin README.md RELEASE-NOTES.md ${lib.optionalString (licenseFile != [ ]) "LICENSE"}
  ls -la "$out"
''
