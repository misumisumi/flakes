{
  lib,
  fetchFromGitHub,
  nix-update,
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

  inherit (pythonPkgs) buildPythonApplication;

  # Upstream pins pdf-inspector==0.2.6, so keep using that version here even
  # though the overlay provides a newer one.
  pdf-inspector = pythonPkgs.pdf-inspector.overridePythonAttrs (old: rec {
    version = "0.2.6";
    src = pythonPkgs.fetchPypi {
      pname = "pdf_inspector";
      inherit version;
      hash = "sha256-W7OH85v3qTsCtJGItnC5eY+MzH5Y9o7uWIOlEqoFzrI=";
    };
    cargoDeps = rustPlatform.fetchCargoVendor {
      inherit (old) pname;
      inherit version src;
      hash = "sha256-/PTqpmL2JdnK/Ejo3IAK/DqTSVrA9zTmFnmRPoc4tLc=";
    };
  });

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
  version = "0.17.5";
  src = fetchFromGitHub {
    owner = "54yyyu";
    repo = "zotero-mcp";
    tag = "v${version}";
    hash = "sha256-+BDv2/gdrbmVIW9vgsImnd6PCMHbSQJH9v+usUSTqj0=";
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

  pythonImportsCheck = [ "zotero_mcp" ];

  passthru = {
    inherit pyzotero;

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
