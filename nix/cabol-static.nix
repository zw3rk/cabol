# Standalone static/portable release build of the five locked forward
# compiler executables (cabol, pascard, karda, cardalog, adabasic).
#
# Hermetic by design: this derivation never touches the private `pluc`
# flake input, so release runners without `pluc-private` SSH access can
# build it with:
#   nix build --override-input pluc path:./nix/no-pluc .#cabol-static
#
# Platform strategy:
# - Linux (x86_64-linux, aarch64-linux): fully static musl executables
#   via `pkgs.pkgsStatic` (no dynamic loader, no libc, no /nix/store).
# - macOS (aarch64-darwin, x86_64-darwin): portable Mach-O executables
#   with libgmp.a linked statically (every other non-system C dependency
#   likewise static), so `otool -L` shows only Apple /usr/lib system libs.
#
# The five binaries are installed RAW into $out/bin (no `wrapProgram`:
# wrapProgram would leave a /nix/store interpreter reference, defeating
# the portable-release purpose). Release-profile builds ignore every
# CABOL_DEBUG_* knob (see src/common/debug_env.mli), so the installed
# compilers are pure functions of their inputs.
{ lib, pkgs }:
let
  inherit (pkgs.stdenv) isLinux isDarwin;

  # Linux goes through the static package set; macOS has no static libc,
  # so it builds with the default toolchain plus a shared-library-free gmp.
  # Override build-time `opaline` on Linux to the native pre-built binary
  # (under pkgsStatic musl cross, opaline's ocamlbuild invokes bare `as`
  # and fails).
  staticPkgs =
    if isLinux then
      pkgs.pkgsStatic.extend (_final: prev: {
        opaline = pkgs.opaline;
        ocamlPackages = prev.ocamlPackages.overrideScope (_ofinal: oprev: {
          alcotest = oprev.alcotest.overrideAttrs (_: { doCheck = false; });
        });
      })
    else
      pkgs;
  inherit (staticPkgs) stdenv ocamlPackages;

  # On macOS, ocamlopt would otherwise link zarith against libgmp.dylib
  # and record a /nix/store dylib reference. Using pkgs.pkgsStatic.gmp
  # provides a pre-built static-only libgmp.a (cached on cache.nixos.org)
  # with no .dylib, forcing a static link with zero GMP rebuild time.
  # (On Linux the pkgsStatic gmp is already fully static.)
  zarithForLink =
    if isDarwin then ocamlPackages.zarith.override { gmp = pkgs.pkgsStatic.gmp; }
    else ocamlPackages.zarith;
  # On Linux pkgsStatic, digestif's checkInputs pull alcotest -> fmt ->
  # astring -> opaline, and opaline fails to build under musl cross
  # ("sh: as: not found"). Skip digestif's check phase in the static set.
  digestifForLink =
    if isLinux then
      ocamlPackages.digestif.overrideAttrs (_: {
        doCheck = false;
        checkInputs = [ ];
        nativeCheckInputs = [ ];
      })
    else
      ocamlPackages.digestif;
in
ocamlPackages.buildDunePackage {
  pname = "cabol-static";
  version = "0.1.0";
  duneVersion = "3";
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [ ../src ../dune-project ../cabol.opam ];
  };
  # menhir is a build-time parser generator; use the native pre-built binary.
  nativeBuildInputs = [ pkgs.ocamlPackages.menhir ];
  buildInputs = [
    digestifForLink
    zarithForLink
    ocamlPackages.yojson
    ocamlPackages.ppx_deriving
    ocamlPackages.ppx_sexp_conv
    ocamlPackages.sexplib
    ocamlPackages.ppx_yojson_conv
    ocamlPackages.ppx_yojson_conv_lib
  ];
  # Same five locked executables, same release profile as nix/cabol.nix.
  buildPhase = ''
    runHook preBuild
    dune build -j "''${NIX_BUILD_CORES:-1}" --profile release \
      src/cabol.exe \
      src/pascard/pascard_main.exe \
      src/karda/karda_main.exe \
      src/cardalog/cardalog_main.exe \
      src/adabasic/adabasic_main.exe
    runHook postBuild
  '';
  doCheck = false; # Controller gates exercise the assembled product.
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin"
    install -m755 _build/default/src/cabol.exe "$out/bin/cabol"
    install -m755 _build/default/src/pascard/pascard_main.exe "$out/bin/pascard"
    install -m755 _build/default/src/karda/karda_main.exe "$out/bin/karda"
    install -m755 _build/default/src/cardalog/cardalog_main.exe "$out/bin/cardalog"
    install -m755 _build/default/src/adabasic/adabasic_main.exe "$out/bin/adabasic"
    runHook postInstall
  '';
  # Mechanical portability gate: every installed binary must carry zero
  # /nix/store runtime references.
  postInstall =
    if isDarwin then ''
      for bin in "$out"/bin/*; do
        echo "=== otool -L $bin ==="
        otool -L "$bin"
        if otool -L "$bin" | tail -n +2 | grep -q "/nix/store"; then
          echo "error: $bin references /nix/store (not a portable release binary)" >&2
          exit 1
        fi
        nonSystem="$(otool -L "$bin" | tail -n +2 | awk '{print $1}' | grep -v '^/usr/lib/' || true)"
        if [ -n "$nonSystem" ]; then
          echo "error: $bin links non-system libraries:" >&2
          echo "$nonSystem" >&2
          exit 1
        fi
      done
      echo "portable macOS release binaries: no /nix/store references"
    '' else ''
      for bin in "$out"/bin/*; do
        echo "=== dynamic section of $bin ==="
        readelf -d "$bin" || true
        if readelf -d "$bin" 2>/dev/null | grep -q "NEEDED"; then
          echo "error: $bin has dynamic dependencies (not a static release binary)" >&2
          exit 1
        fi
      done
      echo "static Linux release binaries: no dynamic dependencies"
    '';
  meta = {
    description = "CABOL compilers (cabol, pascard, karda, cardalog, adabasic) as standalone static/portable release binaries";
    license = lib.licenses.mit;
    mainProgram = "cabol";
    platforms = lib.platforms.unix;
  };
}
