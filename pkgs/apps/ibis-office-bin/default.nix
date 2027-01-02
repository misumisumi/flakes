{
  lib,
  stdenv,
  fetchurl,
  callPackage,
}:
let
  pname = "ibis-office-bin";
  version = "0.8.14";

  # The asset and hash of every supported platform, kept together so
  # update.sh can refresh them all in one go.
  sources = {
    "x86_64-linux" = {
      asset = "ibisOffice-${version}-Linux-x86_64.flatpak";
      hash = "sha256-mMJBMXTH+e0jYZROcolmQzYkEq634G8bsiCHGia4SY4=";
    };
    "aarch64-linux" = {
      asset = "ibisOffice-${version}-Linux-aarch64.flatpak";
      hash = "sha256-wLg9gzxwhXgxRxMVLGpS+3xVAdpz9B5JuxXUtwXZ8dk=";
    };
    "aarch64-darwin" = {
      asset = "ibisOffice-${version}-macOS.zip";
      hash = "sha256-7Svc9/OcO5N6CPX8yIhC8P4K8l2UJEOin2GsRc5hTpA=";
    };
  };

  system = stdenv.hostPlatform.system;
  source = sources.${system} or (throw "${pname}: unsupported system ${system}");

  src = fetchurl {
    url = "https://github.com/ibisjp/ibis-office/releases/download/v${version}/${source.asset}";
    inherit (source) hash;
  };

  meta = {
    description = "The next-gen Office suite built with Rust & GPUI (prebuilt Flatpak/macOS app)";
    homepage = "https://ibisjp.github.io/ibis-office/";
    license = lib.licenses.agpl3Only;
    mainProgram = "ibisOffice";
    platforms = [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
in
if stdenv.hostPlatform.isDarwin then
  callPackage ./darwin.nix {
    inherit pname version src meta;
    updateScript = ./update.sh;
  }
else
  callPackage ./linux.nix {
    inherit pname version src meta;
    updateScript = ./update.sh;
  }
