{
  lib,
  buildPythonPackage,
  fetchPypi,
  cargo,
  rustc,
  rustPlatform,
  maturin,
  oniguruma,
  pkg-config,
}:

buildPythonPackage rec {
  pname = "pdf-inspector";
  version = "1.27.1";
  pyproject = true;

  src = fetchPypi {
    pname = "pdf_inspector";
    inherit version;
    hash = "sha256-oCnvN5GcNFewWFmgkChmjFVWIn7vjeydA9rsV7zotCQ=";
  };

  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit pname version src;
    hash = "sha256-XXXCEYUCw8UxJRwQ+I7zHY4ODWcXVMWBdmYEqwS02ds=";
  };

  build-system = [
    maturin
  ];

  nativeBuildInputs = [
    cargo
    pkg-config
    rustPlatform.cargoSetupHook
    rustPlatform.maturinBuildHook
    rustc
  ];

  buildInputs = [ oniguruma ];

  env.RUSTONIG_SYSTEM_LIBONIG = true;

  doCheck = false;

  pythonImportsCheck = [ "pdf_inspector" ];

  # Use nix-update directly instead of the default update-python-libraries
  # script, which does not work with this flake.
  passthru.useUpdateScript = false;

  meta = {
    description = "Fast PDF inspection, classification, and text extraction";
    homepage = "https://github.com/firecrawl/pdf-inspector";
    license = lib.licenses.mit;
  };
}
