{
  lib,
  fetchurl,
  nix-update-script,
  stdenv,
  # Forwarded to addons.nix for addons that define their own
  # buildCommand/nativeBuildInputs (currently zotero-agent).
  coreutils,
  curl,
  procps,
  unzip,
  zip,
}@args:
let
  inherit (lib) mapAttrs;

  buildZoteroXpiAddon = lib.makeOverridable (
    {
      stdenv ? args.stdenv,
      pname,
      version,
      src,
      addonId,
      homepage,
      description,
      license,
      updateOptions ? [ ],
      nativeBuildInputs ? [ ],
      buildCommand ? ''
        dst="$out/share/zotero/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
        mkdir -p "$dst"
        install -v -m644 "$src" "$dst/${addonId}.xpi"
      '',
      ...
    }:
    stdenv.mkDerivation {
      inherit
        pname
        version
        src
        nativeBuildInputs
        buildCommand
        ;

      preferLocalBuild = true;
      allowSubstitutes = true;

      passthru = { inherit addonId; };
      passthru.updateScript = nix-update-script {
        extraArgs = [
          "--flake"
          "--use-github-releases"
          "--override-filename"
          "pkgs/zotero-addons/addons.nix"
        ]
        ++ updateOptions;
      };
      meta = {
        inherit version homepage description;
        license = lib.licenses.${license};
      };
    }
  );
  addonSources = import ./addons.nix {
    inherit
      fetchurl
      lib
      stdenv
      coreutils
      curl
      procps
      unzip
      zip
      ;
  };
in
rec {
  override = mapAttrs (
    name: source:
    buildZoteroXpiAddon (
      {
        inherit stdenv;
        inherit (source)
          pname
          version
          src
          addonId
          homepage
          description
          license
          ;
        updateOptions = source.updateOptions or [ ];
      }
      # Per-addon build customizations defined in addons.nix.
      // lib.optionalAttrs (source ? nativeBuildInputs) {
        inherit (source) nativeBuildInputs;
      }
      // lib.optionalAttrs (source ? buildCommand) {
        inherit (source) buildCommand;
      }
    )
  ) addonSources;
  packages = nixpkgs: mapAttrs (n: v: nixpkgs.zotero-addons.${n}) override;
}
