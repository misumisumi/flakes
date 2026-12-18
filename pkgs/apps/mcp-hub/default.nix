{
  lib,
  fetchFromGitHub,
  buildNpmPackage,
}:
let
  pname = "mcp-hub";
  version = "5.1.0";
in
buildNpmPackage {
  inherit pname version;
  src = fetchFromGitHub {
    owner = "ravitemer";
    repo = "${pname}";
    rev = "v${version}";
    sha256 = "sha256-YfGvWx/SGmfJMTYB28Edk2Wm+hQtOMRDo3vpL9H9f18=";
  };

  npmDepsHash = "sha256-8LTgnKKgEQWUhYjOp8lUxY973z/oPTar2BpURxE+1vA=";

  meta = with lib; {
    description = "A centralized manager for Model Context Protocol (MCP) servers with dynamic server management and monitoring";
    homepage = "https://github.com/ravitemer/mcp-hub";
    license = licenses.mit;
    mainProgram = "mcp-hub";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];
  };
}
