# nix build .#packages.x86_64-linux.image
# docker load < result
# docker run -t --rm hello-rust
{
  description = "A very basic flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";
    flake-utils.url = "github:numtide/flake-utils";

    crane.url = "github:ipetkov/crane";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      crane,
    }@inputs:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs { inherit system; };

        craneLib = crane.mkLib pkgs;

        src = craneLib.cleanCargoSource ./.;

        cargoArtifacts = craneLib.buildDepsOnly {
          inherit src;
        };

        hello-rust = craneLib.buildPackage {
          inherit src cargoArtifacts;
          postInstall = ''
            strip $out/bin/hello-rust
          '';
        };

      in
      {
        packages = {
          default = hello-rust;
          # below is an example of adding another package
          # to the flake, which can be used in the devShell
          # and can be run with
          # nix run .#hello
          hello = pkgs.stdenv.mkDerivation {
            pname = "hello";
            version = "2.12.1";
            buildInputs = [ pkgs.perl ];
            src = pkgs.fetchzip {
              url = "ftp://ftp.nluug.nl/pub/gnu/hello/hello-2.1.1.tar.gz";
              sha256 = "sha256-kYHoABaxN/gGmNvpFCuaNTkeENG6I55mnCYgVDCdH/o=";
            };
          };
          image = pkgs.dockerTools.buildImage {
            name = "hello-rust";
            tag = "latest";
            copyToRoot = pkgs.buildEnv {
              name = "image-root";
              paths = [ hello-rust ];
            };
            config = {
              Cmd = [ "/bin/hello-rust" ];
            };
          };
        };

        apps = {
          default = flake-utils.lib.mkApp {
            drv = hello-rust;
          };
        };

        devShells = {
          default = pkgs.mkShell {
            inputsFrom = [ hello-rust ];
            packages = [
              self.packages."${system}".hello
              pkgs.cargo
              pkgs.rustc
              pkgs.clippy
              pkgs.rustfmt
              pkgs.rust-analyzer
            ];
          };
        };

      }
    );
}
