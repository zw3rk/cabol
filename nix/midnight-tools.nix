# ZKIR is distributed in the upstream Compact archive. Only the ZKIR binary is
# installed; CABOL uses its own OCaml serializer and never runs compactc.
# Archive hashes: GitHub release asset SHA-256 metadata, compactc-v0.31.1.
{ lib, stdenv, fetchurl, unzip, coreutils, jq }:
let
  releases = {
    aarch64-darwin = { platform = "aarch64-darwin"; sha256 = "57af9b0449aa96b2905ea3d7a175b6b42ab38d725612a9cb2d73eb4ef253cce2"; };
    x86_64-darwin = { platform = "x86_64-darwin"; sha256 = "eebae2d04b1ec05fe07d06398e36d78e60cf4927ddbc0dae7d5f5ebb9ac6721c"; };
    aarch64-linux = { platform = "aarch64-unknown-linux-musl"; sha256 = "7c7e38581808779d2671687c3378017bcf2fb3111a192fd1253f3472012df549"; };
    x86_64-linux = { platform = "x86_64-unknown-linux-musl"; sha256 = "e291b4bab4d4e857707008f8b1c25c2b8e0c843f6c737d0ee6c0d9ac69a6bbfb"; };
  };
  release = releases.${stdenv.hostPlatform.system} or (throw "Unsupported Midnight ZKIR platform");
  # The protocol also contains deliberately invalid Uint64-number examples,
  # which Nix cannot parse. Select the profile with jq during the build.
  profileTemplate = ../test/midnight_product/fixtures/protocol-v1.json;
in stdenv.mkDerivation {
  pname = "cabol-midnight-tools";
  version = "2.1.0-compact-0.31.1";
  src = fetchurl {
    url = "https://github.com/midnightntwrk/compact/releases/download/compactc-v0.31.1/compactc_v0.31.1_${release.platform}.zip";
    inherit (release) sha256;
  };
  nativeBuildInputs = [ unzip coreutils jq ];
  # Preserve the upstream signed executable byte-for-byte. Linux is static musl.
  dontFixup = true;
  dontConfigure = true;
  dontBuild = true;
  unpackPhase = ''
    runHook preUnpack
    unzip "$src" zkir
    runHook postUnpack
  '';
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/share/cabol/midnight/profiles"
    install -m755 zkir "$out/bin/zkir"
    zkir_digest=$(sha256sum "$out/bin/zkir" | cut -d' ' -f1)
    jq -n --arg path "$out/bin/zkir" --arg sha256 "$zkir_digest" \
      '{format:"cabol-midnight-installed-tools",version:1,path:$path,sha256:$sha256,zkirVersion:"2.1.0",serializerRevision:"b3551952593f44e82308ca4802bfb849453ea199"}' \
      > "$out/share/cabol/midnight/tools.json"
    jq --arg path "$out/bin/zkir" --arg sha256 "$zkir_digest" \
      '.profile | .zkir.path=$path | .zkir.sha256=$sha256' ${profileTemplate} \
      > "$out/share/cabol/midnight/profiles/preprod.json"
    runHook postInstall
  '';
  doInstallCheck = stdenv.buildPlatform.canExecute stdenv.hostPlatform;
  installCheckPhase = ''
    runHook preInstallCheck
    test "$("$out/bin/zkir" --version)" = "midnight-zkir 2.1.0"
    test ! -e "$out/bin/compactc"
    runHook postInstallCheck
  '';
  meta = {
    description = "Pinned ZKIR key-generation tool for the CABOL direct backend";
    homepage = "https://github.com/midnightntwrk/compact";
    license = lib.licenses.asl20;
    platforms = builtins.attrNames releases;
  };
}
