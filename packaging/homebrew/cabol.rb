# Homebrew formula template for the CABOL 0.8.0 portable static release.
#
# The url/sha256 pairs below are PLACEHOLDERS: at release time, replace each
# sha256 with the matching line from dist/SHA256SUMS.txt produced by
# `make package-release` (scripts/package_release.sh) and point each url at
# the published cabol-0.8.0-<os>-<arch>.tar.gz asset. The tarballs are the
# portable static builds from .#cabol-static (eight binaries under bin/ plus
# README.md, RELEASE-NOTES.md, and LICENSE).
class Cabol < Formula
  desc "Cardano smart-contract compilers (CABOL, PasCard, AdaBasic, CardaLog, Karda, CardaQL, uplC)"
  homepage "https://github.com/zw3rk/cabol"
  version "0.8.0"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/zw3rk/cabol/releases/download/v0.8.0/cabol-0.8.0-darwin-arm64.tar.gz"
      sha256 "0000000000000000000000000000000000000000000000000000000000000000"
    end
    on_intel do
      url "https://github.com/zw3rk/cabol/releases/download/v0.8.0/cabol-0.8.0-darwin-x86_64.tar.gz"
      sha256 "0000000000000000000000000000000000000000000000000000000000000000"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/zw3rk/cabol/releases/download/v0.8.0/cabol-0.8.0-linux-aarch64.tar.gz"
      sha256 "0000000000000000000000000000000000000000000000000000000000000000"
    end
    on_intel do
      url "https://github.com/zw3rk/cabol/releases/download/v0.8.0/cabol-0.8.0-linux-x86_64.tar.gz"
      sha256 "0000000000000000000000000000000000000000000000000000000000000000"
    end
  end

  def install
    bin.install %w[cabol pascard adabasic cardalog karda cardaql uplcc cabol-dap]
    doc.install "README.md"
    doc.install "RELEASE-NOTES.md"
    doc.install "LICENSE"
  end

  test do
    assert_match "cabol", shell_output("#{bin}/cabol --version")
    assert_match "pascard", shell_output("#{bin}/pascard --version")
    assert_match "adabasic", shell_output("#{bin}/adabasic --version")
    assert_match "cardalog", shell_output("#{bin}/cardalog --version")
    assert_match "karda", shell_output("#{bin}/karda --version")
    assert_match "cardaql", shell_output("#{bin}/cardaql --version")
    assert_match "uplcc", shell_output("#{bin}/uplcc --version")
    # cabol-dap is a stdio DAP server: --version exits 0 silently, so its
    # --help banner is the observable version surface.
    assert_match "cabol-dap", shell_output("#{bin}/cabol-dap --help")
  end
end
