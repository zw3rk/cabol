{ inputs, system }:

import inputs.nixpkgs {
  inherit system;
  # allowUnfree: prettyprinter-configurable 1.36.0.0 (plutus-core 1.71 dep in
  # this plan) carries license NONE in the haskell.nix plan, so nixpkgs
  # refuses to evaluate it otherwise.
  config = inputs.haskell-nix.config // { allowUnfree = true; };
  overlays = [
    inputs.iohk-nix.overlays.crypto
    inputs.iohk-nix.overlays.cardano-lib
    inputs.haskell-nix.overlay
    inputs.iohk-nix.overlays.haskell-nix-crypto
    inputs.iohk-nix.overlays.haskell-nix-extra
  ];
}
