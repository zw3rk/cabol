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
  # Build only the public compiler executable. Other project tools have separate
  # workflows and do not belong to the Midnight product closure.
  buildPhase = ''
    runHook preBuild
    dune build -j 1 src/cabol.exe
    runHook postBuild
  '';
  doCheck = false; # Controller gates exercise the assembled installed product.
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin"
    install -m755 _build/default/src/cabol.exe "$out/bin/cabol"
    wrapProgram "$out/bin/cabol" \
      --prefix PATH : ${lib.makeBinPath [ python3 bash ]} \
      --set-default CABOL_MIDNIGHT_RUNTIME_RUNNER ${midnightRuntime}/bin/cabol-midnight-runtime \
      --set-default CABOL_MIDNIGHT_INSTALLED_TOOLS ${midnightTools}/share/cabol/midnight/tools.json \
      --set-default CABOL_MIDNIGHT_DEFAULT_PROFILE ${midnightTools}/share/cabol/midnight/profiles/preprod.json
    runHook postInstall
  '';
  meta = {
    description = "CABOL compiler with the pinned Midnight product runtime";
    license = lib.licenses.mit;
    mainProgram = "cabol";
    platforms = lib.platforms.unix;
  };
}
