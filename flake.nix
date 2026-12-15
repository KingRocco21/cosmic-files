{
  description = "A flake for Rust development";

  outputs = {self, ...} @ args: let
    inputs = (import ./.tack) {overrides = args.tackOverrides or {};};
  in
    inputs.flake-utils.lib.eachDefaultSystem (system: let
      pkgs = import inputs.nixpkgs {
        inherit system;
        overlays = [(import inputs.rust-overlay)];
      };
      craneLib = (inputs.crane.mkLib pkgs).overrideToolchain (pkgs: (pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml));
      # Common derivation arguments used for all builds
      commonArgs = {
        src = craneLib.cleanCargoSource ./.;
        strictDeps = true;
        nativeBuildInputs = with pkgs; [
          pkg-config
        ];
        buildInputs = with pkgs; [
          libxkbcommon
          glib
        ];
      };
      cargoArtifacts = craneLib.buildDepsOnly (commonArgs
        // {
          pname = "cosmic-files-deps";
        });
      cosmic-files-clippy = craneLib.cargoClippy (commonArgs
        // {
          inherit cargoArtifacts;
        });
      cosmic-files = craneLib.buildPackage (commonArgs
        // {
          inherit cargoArtifacts;
        });
    in {
      packages.default = cosmic-files;
      checks = {
        inherit cosmic-files cosmic-files-clippy;
      };
      devShells.default = craneLib.devShell {
        inputsFrom = [cosmic-files];
      };
    });
}
