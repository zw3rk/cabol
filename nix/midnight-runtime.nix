# Native dependencies are keyed only by the package manifest and lock. Runtime
# source changes reuse this immutable closure; no checkout paths are installed.
{ lib, stdenvNoCC, buildNpmPackage, fetchNpmDeps, nodejs_24, python3, makeWrapper }:
let
  dependencySource = lib.fileset.toSource {
    root = ../runtime/midnight;
    fileset = lib.fileset.unions [
      ../runtime/midnight/package.json
      ../runtime/midnight/package-lock.json
    ];
  };
  dependencies = buildNpmPackage {
    pname = "cabol-midnight-runtime-dependencies";
    version = "1.0.0";
    src = dependencySource;
    nodejs = nodejs_24;
    npmDeps = fetchNpmDeps {
      name = "cabol-midnight-runtime-1.0.0-npm-deps";
      src = dependencySource;
      hash = "sha256-EYLNLcg/gdWLt/pO5FVClogTQ3qaW1SMxwIwiBc5qJ8=";
    };
    nativeBuildInputs = [ python3 ];
    # Rebuild the required addons explicitly, offline, for the pinned Node.
    npmFlags = [ "--ignore-scripts" ];
    dontNpmBuild = true;
    postConfigure = ''
      npm_config_build_from_source=true npm rebuild --offline fs-ext classic-level
      # Only the source-built addon is used. Foreign prebuilds confuse Darwin's
      # ELF reference audit and do not belong to this platform's native closure.
      rm -rf node_modules/classic-level/prebuilds
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -R node_modules package.json package-lock.json "$out/"
      runHook postInstall
    '';
    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck
      cd "$TMPDIR"
      ${nodejs_24}/bin/node --input-type=module -e '
        import {createRequire} from "node:module";
        const require = createRequire(process.argv[1]);
        require("fs-ext");
        const {ClassicLevel} = require("classic-level");
        const db = new ClassicLevel("native-check");
        await db.put("key", "public");
        if (await db.get("key") !== "public") throw Error("Native store check failed");
        await db.close();
      ' "$out/package.json"
      runHook postInstallCheck
    '';
  };
in stdenvNoCC.mkDerivation {
  pname = "cabol-midnight-runtime";
  version = "1.0.0";
  src = ../runtime/midnight;
  nativeBuildInputs = [ makeWrapper ];
  dontConfigure = true;
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/cabol/midnight" "$out/bin"
    cp ./*.mjs package.json package-lock.json "$out/share/cabol/midnight/"
    ln -s ${dependencies}/node_modules "$out/share/cabol/midnight/node_modules"
    ln -s ${nodejs_24}/bin/node "$out/share/cabol/midnight/node"
    makeWrapper ${nodejs_24}/bin/node "$out/bin/cabol-midnight-runtime" \
      --unset NODE_PATH --unset NODE_OPTIONS \
      --add-flags "$out/share/cabol/midnight/runner.mjs"
    runHook postInstall
  '';
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    cd "$TMPDIR"
    "$out/bin/cabol-midnight-runtime" --new-operation-id > operation-id
    test "$(wc -l < operation-id)" -eq 1
    runHook postInstallCheck
  '';
  passthru = { inherit dependencies; nodejs = nodejs_24; };
  meta = { description = "CABOL installed Midnight runtime bridge"; license = lib.licenses.asl20; mainProgram = "cabol-midnight-runtime"; };
}
