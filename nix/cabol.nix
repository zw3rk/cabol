# The executable and its Midnight closure are usable outside a source checkout.
{ lib, ocamlPackages, makeWrapper, bash, python3, midnightTools, midnightRuntime }:
ocamlPackages.buildDunePackage {
  pname = "cabol";
  version = "0.1.0-midnight-product";
  duneVersion = "3";
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [ ../src ../dune-project ../cabol.opam ];
  };
  nativeBuildInputs = [ makeWrapper ocamlPackages.menhir ];
  buildInputs = with ocamlPackages; [
    digestif zarith yojson ppx_deriving ppx_sexp_conv sexplib
    ppx_yojson_conv ppx_yojson_conv_lib
  ];
  # The five public compilers share the same native Midnight runtime and tools.
  # Keep unrelated project tools outside this installed product closure.
  buildPhase = ''
    runHook preBuild
    dune build -j 1 src/cabol.exe \
      src/adabasic/adabasic_main.exe src/pascard/pascard_main.exe \
      src/karda/karda_main.exe src/cardalog/cardalog_main.exe
    runHook postBuild
  '';
  doCheck = false; # Controller gates exercise the assembled installed product.
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin"
    install -m755 _build/default/src/cabol.exe "$out/bin/cabol"
    for frontend in adabasic pascard karda cardalog; do
      install -m755 "_build/default/src/$frontend/''${frontend}_main.exe" "$out/bin/$frontend"
    done
    for frontend in cabol adabasic pascard karda cardalog; do
      wrapProgram "$out/bin/$frontend" \
        --prefix PATH : ${lib.makeBinPath [ python3 bash ]} \
        --set-default CABOL_MIDNIGHT_RUNTIME_RUNNER ${midnightRuntime}/bin/cabol-midnight-runtime \
        --set-default CABOL_MIDNIGHT_INSTALLED_TOOLS ${midnightTools}/share/cabol/midnight/tools.json \
        --set-default CABOL_MIDNIGHT_DEFAULT_PROFILE ${midnightTools}/share/cabol/midnight/profiles/preprod.json
    done
    runHook postInstall
  '';
  meta = {
    description = "CABOL compiler with the pinned Midnight product runtime";
    license = lib.licenses.mit;
    mainProgram = "cabol";
    platforms = lib.platforms.unix;
  };
}
