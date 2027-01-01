{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  darwin,
}:
let
  version = "4.6.0";

  # Upstream ships this CLI as one standalone (NativeAOT) binary per
  # OS/CPU and no linux-aarch64 build. Keep the asset name and hash
  # next to each other so update.sh can refresh them all in one go.
  # The MCP server itself lives in the Unity Editor package
  # (jp.shiranui-isuzu.unity-mcp), which is installed per Unity
  # project via UPM/VPM, not as a Nix package.
  assets = {
    "x86_64-linux" = {
      name = "isuzu-unity-cli-linux-x64";
      hash = "sha256-TTqLDW/2gpdXM6OlU7rO+tABnUsET6JuO1GxfJQl9ng=";
    };
    "aarch64-darwin" = {
      name = "isuzu-unity-cli-osx-arm64";
      hash = "sha256-q6+j5TsQp1qGov0eFJvCJ7wHIVOhmu8BBc0H3zdi7gI=";
    };
    "x86_64-darwin" = {
      name = "isuzu-unity-cli-osx-x64";
      hash = "sha256-gCHCaJTDkGr8ho84mPL+lmRlKoKJgZ3qVbdyRZTv610=";
    };
  };

  system = stdenv.hostPlatform.system;
  source = assets.${system} or (throw "isuzu-unity-cli: unsupported system ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "isuzu-unity-cli";
  inherit version;

  src = fetchurl {
    url = "https://github.com/isuzu-shiranui/UnityMCP/releases/download/v${version}/${source.name}";
    inherit (source) hash;
  };

  dontUnpack = true;

  nativeBuildInputs =
    lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ]
    ++ lib.optionals stdenv.hostPlatform.isDarwin [ darwin.autoSignDarwinBinariesHook ];
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [ stdenv.cc.cc.lib ];

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/isuzu-unity-cli
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    $out/bin/isuzu-unity-cli --version
    runHook postInstallCheck
  '';

  passthru.updateScript = ./update.sh;

  meta = with lib; {
    description = "Drive the Unity Editor from an AI agent or the terminal (CLI for the Unity MCP package)";
    homepage = "https://github.com/isuzu-shiranui/UnityMCP";
    changelog = "https://github.com/isuzu-shiranui/UnityMCP/releases/tag/v${version}";
    license = licenses.mit;
    sourceProvenance = with sourceTypes; [ binaryNativeCode ];
    mainProgram = "isuzu-unity-cli";
    platforms = [
      "x86_64-linux"
      "aarch64-darwin"
      "x86_64-darwin"
    ];
  };
}
