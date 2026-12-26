# Standalone static/portable release build of the locked forward
# compiler executables (cabol, pascard, karda, cardalog, adabasic,
# cardaql, uplcc, spada, forthano, lamada, linada, adatalk, objuplc) plus the
# cabol-dap debug adapter.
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
# The binaries are installed RAW into $out/bin (no `wrapProgram`:
# wrapProgram would leave a /nix/store interpreter reference, defeating
# the portable-release purpose). Release-profile builds ignore every
# CABOL_DEBUG_* knob (see src/common/debug_env.mli), so the installed
# compilers are pure functions of their inputs.
{ lib, pkgs }:
let
  inherit (pkgs.stdenv) isLinux isDarwin;

  # Platform strategy:
  # - Linux (x86_64-linux, aarch64-linux): use pkgs.pkgsMusl (which keeps
  #   OCaml Dynlink working for ppx_deriving) plus pkgs.pkgsStatic.gmp
  #   (libgmp.a) and link with `-ccopt -static` to emit 100% static musl
  #   ELF binaries (zero NEEDED entries in `readelf -d`).
  # - macOS (aarch64-darwin, x86_64-darwin): use default pkgs plus
  #   pkgs.pkgsStatic.gmp (libgmp.a) so `otool -L` shows only Apple's
  #   /usr/lib/libSystem.B.dylib.
  targetPkgs = if isLinux then pkgs.pkgsMusl else pkgs;
  # Override zarith across the whole OCaml scope so bls12-381 (via ff) and
  # cabol-static link one consistent static-GMP zarith instead of colliding.
  ocamlPackages = targetPkgs.ocamlPackages.overrideScope (self: super: {
    zarith = super.zarith.override { gmp = pkgs.pkgsStatic.gmp; };
  });
  zarithForLink = ocamlPackages.zarith;

  # Bitcoin Core libsecp256k1 0.6.0, static-only (target stdenv): backs
  # the reference evaluator's ECDSA + BIP-340 Schnorr builtins via the
  # thin stubs in src/backend. Static-only keeps the portable-release
  # gate (zero /nix/store references) intact on Darwin and musl.
  secp256k1Static = targetPkgs.secp256k1.overrideAttrs (_: {
    configureFlags = [ "--enable-benchmark=no" "--disable-shared" "--enable-static" ];
  });
in
ocamlPackages.buildDunePackage {
  pname = "cabol-static";
  version = "0.9.3";
  duneVersion = "3";
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [ ../src ../dune-project ../cabol.opam ];
  };
  # menhir is a build-time parser generator; use the native pre-built binary.
  nativeBuildInputs = [ pkgs.ocamlPackages.menhir ];
  buildInputs = [
    ocamlPackages.digestif
    zarithForLink
    ocamlPackages.bls12-381
    ocamlPackages.hacl-star
    secp256k1Static
    ocamlPackages.yojson
    ocamlPackages.ppx_deriving
    ocamlPackages.ppx_sexp_conv
    ocamlPackages.sexplib
    ocamlPackages.ppx_yojson_conv
    ocamlPackages.ppx_yojson_conv_lib
  ];
  # Same locked executables, same release profile as nix/cabol.nix.
  # On Linux/musl, OCAMLPARAM passes `-ccopt -static` to ocamlopt link
  # invocations so every emitted ELF binary is 100% statically linked.
  buildPhase = ''
    runHook preBuild
    ${lib.optionalString isLinux ''export OCAMLPARAM="_,ccopt=-static"''}
    export CABOL_SECP256K1_INCLUDE="${secp256k1Static}/include"
    export CABOL_SECP256K1_LIB="${secp256k1Static}/lib"
    dune build -j "''${NIX_BUILD_CORES:-1}" --profile release \
      src/cabol.exe \
      src/pascard/pascard_main.exe \
      src/karda/karda_main.exe \
      src/cardalog/cardalog_main.exe \
      src/adabasic/adabasic_main.exe \
      src/cardaql/cardaql_main.exe \
      src/uplc_c/uplcc_main.exe \
      src/spada/spada_main.exe \
      src/forthano/forthano_main.exe \
      src/lamada/lamada_main.exe \
      src/linada/linada_main.exe \
      src/obj_uplc/obj_uplc_main.exe \
      src/adatalk/adatalk_main.exe \
      src/dap/cabol_dap_main.exe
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
    install -m755 _build/default/src/cardaql/cardaql_main.exe "$out/bin/cardaql"
    install -m755 _build/default/src/uplc_c/uplcc_main.exe "$out/bin/uplcc"
    install -m755 _build/default/src/spada/spada_main.exe "$out/bin/spada"
    install -m755 _build/default/src/forthano/forthano_main.exe "$out/bin/forthano"
    install -m755 _build/default/src/lamada/lamada_main.exe "$out/bin/lamada"
    install -m755 _build/default/src/linada/linada_main.exe "$out/bin/linada"
    install -m755 _build/default/src/obj_uplc/obj_uplc_main.exe "$out/bin/objuplc"
    install -m755 _build/default/src/adatalk/adatalk_main.exe "$out/bin/adatalk"
    install -m755 _build/default/src/dap/cabol_dap_main.exe "$out/bin/cabol-dap"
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
    description = "CABOL-family compilers (cabol, pascard, karda, cardalog, adabasic, cardaql, uplcc, spada, forthano, lamada, linada, adatalk, objuplc) as standalone static/portable release binaries";
    license = lib.licenses.asl20;
    mainProgram = "cabol";
    platforms = lib.platforms.unix;
  };
}
