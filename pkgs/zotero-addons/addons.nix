# version/sha256 are updated by nix-update (see passthru.updateScript in default.nix).
# NOTE: zotero-agent additionally defines buildCommand/nativeBuildInputs manually
# below; keep them when updating versions.
{
  fetchurl,
  lib,
  stdenv,
  coreutils,
  curl,
  procps,
  unzip,
  zip,
}:
{
  zotero-agent =
    let
      version = "0.18.0";
    in
    {
      pname = "zotero-agent";
      inherit version;
      src = fetchurl {
        url = "https://github.com/54yyyu/zotero-mcp/releases/download/v${version}/zotero-agent.xpi";
        sha256 = "sha256-Dp06qvcU48lDaFVSkidY6JpaxWLKASW5rGlIxW1j7jU=";
      };
      addonId = "chat@zotero-mcp";
      license = "agpl3Plus";
      homepage = "https://github.com/54yyyu/zotero-mcp";
      description = "An AI chat panel in Zotero that runs your own agent (Claude Code, Codex, pi): chat with your PDFs, cite pages, annotate and organise your library through zotero-cli.";
      # panel.js hardcodes FHS paths (/usr/bin/curl, /usr/bin/pgrep, /bin/kill).
      # None of them exist on NixOS, so its doctor check always reports
      # "local API isn't answering" even when the API responds.
      # Rewrite them to store paths at build time on Linux.
      nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [
        unzip
        zip
      ];
      buildCommand =
        if stdenv.hostPlatform.isLinux then
          ''
            dst="$out/share/zotero/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
            mkdir -p "$dst" work
            unzip -q "$src" -d work
            sed -i \
              -e 's|/usr/bin/curl|${lib.getExe curl}|g' \
              -e 's|/usr/bin/pgrep|${lib.getExe' procps "pgrep"}|g' \
              -e 's|/bin/kill|${lib.getExe' coreutils "kill"}|g' \
              work/panel.js
            (cd work && zip -q -r "$dst/chat@zotero-mcp.xpi" .)
          ''
        else
          ''
            dst="$out/share/zotero/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
            mkdir -p "$dst"
            install -v -m644 "$src" "$dst/chat@zotero-mcp.xpi"
          '';
    };
  zotero-better-bibtex =
    let
      version = "9.0.81";
    in
    {
      pname = "zotero-better-bibtex";
      inherit version;
      src = fetchurl {
        url = "https://github.com/retorquere/zotero-better-bibtex/releases/download/v${version}/zotero-better-bibtex-${version}.xpi";
        sha256 = "sha256-9IgWwAU2JAiprA6jUQ+wlkq6XekjMPmIflKV8zvGUmw=";
      };
      addonId = "better-bibtex@iris-advies.com";
      license = "mit";
      homepage = "https://github.com/retorquere/zotero-better-bibtex";
      description = "Make Zotero effective for us LaTeX holdouts";
    };
  zotero-pdf-translate =
    let
      version = "2.4.8";
    in
    {
      pname = "zotero-pdf-translate";
      inherit version;
      src = fetchurl {
        url = "https://github.com/windingwind/zotero-pdf-translate/releases/download/v${version}/translate-for-zotero.xpi";
        sha256 = "sha256-gUXplyxQf2uu6TuT0sLo5/4kOIxY8s6+CjfinbXeJuY=";
      };
      addonId = "zoteropdftranslate@euclpts.com";
      license = "agpl3Only";
      homepage = "https://github.com/winidngwind/zotero-pdf-translate";
      description = "Translate PDF, EPub, webpage, metadata, annotations, notes to the target language. Support 20+ translate services.";
    };
  zotero-reading-list =
    let
      version = "1.7.3";
    in
    {
      pname = "zotero-reading-list";
      inherit version;
      src = fetchurl {
        url = "https://github.com/Dominic-DallOsto/zotero-reading-list/releases/download/v${version}/zotero-reading-list.xpi";
        sha256 = "sha256-EHlk0FKEV/pTgIXe8eH037U36Sv+fmkVYCPUvQvPBOM=";
      };
      addonId = "reading-list@hotmail.com";
      license = "gpl3";
      homepage = "https://github.com/Dominic-DallOsto/zotero-reading-list";
      description = "Keep track of whether you've read items in Zotero";
    };
  zotero-scipdf =
    let
      version = "8.1.1";
    in
    {
      pname = "zotero-scipdf";
      inherit version;
      src = fetchurl {
        url = "https://github.com/syt2/zotero-scipdf/releases/download/V${version}/sci-pdf.xpi";
        sha256 = "sha256-fOCH/mzTIsqs53xfd1/5mVKlMU4xBOumbKPglH96nXA=";
      };
      addonId = "scipdf@ytshen.com";
      license = "agpl3Plus";
      homepage = "https://github.com/syt2/zotero-scipdf";
      description = "Download PDF from Sci-Hub automatically (For Zotero7)";
      updateOptions = [
        "--version-regex"
        "V(.*)"
      ];
    };
  zotero-zotmoov =
    let
      version = "1.2.34";
    in
    {
      pname = "zotero-zotmoov";
      inherit version;
      src = fetchurl {
        url = "https://github.com/wileyyugioh/zotmoov/releases/download/${version}/zotmoov-${version}-fx.xpi";
        sha256 = "sha256-PK1oxs9DcGY3YHQ9mbEWpFxv0cF3MvUMfQM1t/IMeFQ=";
      };
      addonId = "zotmoov@wileyy.com";
      license = "gpl3Only";
      homepage = "https://github.com/wileyyugioh/zotmoov";
      description = "Mooves attachments and links them";
    };
}
