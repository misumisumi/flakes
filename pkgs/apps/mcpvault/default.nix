{
  lib,
  fetchurl,
  buildNpmPackage,
  nix-update-script,
}:
let
  pname = "mcpvault";
  version = "0.18.5";
in
buildNpmPackage {
  inherit pname version;
  src = fetchurl {
    url = "https://registry.npmjs.org/@bitbonsai/mcpvault/-/mcpvault-${version}.tgz";
    sha256 = "sha256-apKF9L/effJ7vzvVfHMmO3UYh8rrnjOEZDJ9VVhPjvg=";
  };

  dontNpmBuild = true;
  postPatch = ''
    cp ${./package-lock.json} ./package-lock.json
  '';
  npmDepsHash = "sha256-dgBwfhde78DrvpYTsl4Prh8FqSSgaZUbdEj9mF7xAdw=";

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--generate-lockfile"
    ];
  };

  meta = {
    description = "A lightweight Model Context Protocol (MCP) server for safe Obsidian vault access";
    homepage = "https://github.com/bitbonsai/mcp-obsidian";
    mainProgram = "mcp-obsidian";
    lisense = lib.licenses.mit;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];
  };
}
