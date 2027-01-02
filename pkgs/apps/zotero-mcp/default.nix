{
  lib,
  cargo,
  fetchFromGitHub,
  maturin,
  nix-update,
  oniguruma,
  pkg-config,
  rustc,
  writeShellScript,
  python3Packages,
  rustPlatform,
}:
let
  # pyzotero 1.18.0 requires httpx2>=2.18.0, but nixpkgs only provides
  # httpx2 2.13.1 (as of 2026-12). httpx2 2.18.0 also pins
  # httpcore2==2.18.0, so override both for every package built here.
  # Drop this once nixpkgs ships httpx2>=2.18.0.
  httpx2Src = fetchFromGitHub {
    owner = "pydantic";
    repo = "httpx2";
    tag = "v2.18.0";
    hash = "sha256-PSTs5E31dqJXGGgrNCo18XoWit0PtZeT5KOYt/LDA9Q=";
  };

  pythonPkgs = python3Packages.overrideScope (
    self: super: {
      httpcore2 = super.httpcore2.overridePythonAttrs (old: {
        version = "2.18.0";
        src = httpx2Src;
      });

      httpx2 = super.httpx2.overridePythonAttrs (old: {
        version = "2.18.0";
        src = httpx2Src;
        dependencies = builtins.map (
          d: if (d.pname or "") == "httpcore2" then self.httpcore2 else d
        ) (old.dependencies or [ ]);
      });
    }
  );

  inherit (pythonPkgs) buildPythonApplication buildPythonPackage;

  # Upstream (pyproject.toml) pins pdf-inspector==1.27.1. Defined here
  # (instead of the global python-modules overlay, which is removed) and
  # exposed via passthru below so it can be referenced as-is. Keep this in
  # sync with upstream's pin when bumping zotero-mcp.
  pdf-inspector = buildPythonPackage rec {
    pname = "pdf-inspector";
    version = "1.27.1";
    pyproject = true;

    src = pythonPkgs.fetchPypi {
      pname = "pdf_inspector";
      inherit version;
      hash = "sha256-oCnvN5GcNFewWFmgkChmjFVWIn7vjeydA9rsV7zotCQ=";
    };

    cargoDeps = rustPlatform.fetchCargoVendor {
      inherit pname version src;
      hash = "sha256-XXXCEYUCw8UxJRwQ+I7zHY4ODWcXVMWBdmYEqwS02ds=";
    };

    build-system = [ maturin ];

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

    meta = {
      description = "Fast PDF inspection, classification, and text extraction";
      homepage = "https://github.com/firecrawl/pdf-inspector";
      license = lib.licenses.mit;
    };
  };

  pyzotero = pythonPkgs.pyzotero.overridePythonAttrs (old: rec {
    version = "1.18.0";
    src = fetchFromGitHub {
      owner = "urschrei";
      repo = "pyzotero";
      tag = "v${version}";
      hash = "sha256-DIgMPXGLbd6N77gDz033eHJgU6da9cS+esC85bLT1Vc=";
    };
    dependencies = builtins.filter (d: (d.pname or "") != "bibtexparser") (old.dependencies or [ ]) ++ [
      pythonPkgs.bibtexparser_2
      pythonPkgs.pylatexenc
      pythonPkgs.httpx2
    ];
    postPatch = ''
      substituteInPlace pyproject.toml \
        --replace-fail "uv_build>=0.8.14,<0.12.0" "uv-build"
    '';
    doCheck = false;
  });
in
buildPythonApplication rec {
  pname = "zotero-mcp";
  version = "0.18.0";
  src = fetchFromGitHub {
    owner = "54yyyu";
    repo = "zotero-mcp";
    tag = "v${version}";
    hash = "sha256-rjy3okUFCVGzpnuLPywoNf2niDxGhC8usRGKbsIKTrg=";
  };
  pyproject = true;

  build-system = with pythonPkgs; [ hatchling ];

  dependencies = [
    pyzotero
    pdf-inspector
  ]
  ++ (with pythonPkgs; [
    bibtexparser_2
    fastmcp
    httpx
    markdown-it-py
    markdownify
    pydantic
    python-dotenv
    requests
    unidecode
  ]);

  # Upstream's project name is "zotero-mcp-server", which differs from
  # pname "zotero-mcp". pythonMetadataCheckPhase looks the distribution up
  # by pname and fails with "No package metadata was found for zotero-mcp".
  dontCheckPythonMetadata = true;

  pythonImportsCheck = [ "zotero_mcp" ];

  passthru = {
    # Pinned/overridden python packages used by zotero-mcp, exposed so they
    # can be referenced as-is from outside this file (there is no global
    # pythonPackages version of pdf-inspector).
    inherit pyzotero pdf-inspector;
    inherit (pythonPkgs) httpcore2 httpx2;

    updateScript = writeShellScript "update-zotero-mcp" ''
      set -euo pipefail
      ${lib.getExe nix-update} --flake --version stable "$UPDATE_NIX_ATTR_PATH"
      ${lib.getExe nix-update} --flake --version stable "$UPDATE_NIX_ATTR_PATH.pyzotero"
    '';
  };

  meta = with lib; {
    homepage = "https://github.com/54yyyu/zotero-mcp";
    description = "Zotero MCP server and CLI: chat with your Zotero research library in AI agents";
    license = with licenses; [
      mit
      agpl3Plus
    ];
    mainProgram = "zotero-mcp";
    platforms = platforms.all;
  };
}
