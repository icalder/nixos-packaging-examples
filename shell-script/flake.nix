{
  description = "Special Hello in bash";

  # Nixpkgs / NixOS version to use.
  inputs.nixpkgs.url = "nixpkgs/nixos-25.05";

  outputs = { self, nixpkgs }:
    let
      lastModifiedDate = self.lastModifiedDate or self.lastModified or "19700101";
      # Generate a user-friendly version number.
      version = builtins.substring 0 8 lastModifiedDate;

      # System types to support.
      supportedSystems = [ "x86_64-linux" "x86_64-darwin" "aarch64-linux" "aarch64-darwin" ];

      # Helper function to generate an attrset '{ x86_64-linux = f "x86_64-linux"; ... }'.
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

      # Nixpkgs instantiated for supported system types.
      # See here for using overlays https://github.com/NixOS/templates/blob/master/bash-hello/flake.nix
      nixpkgsFor = forAllSystems (system: import nixpkgs { inherit system; overlays = []; });

    in

    {
      packages = forAllSystems (system:
        let
          pkgs = nixpkgsFor.${system};
          specialhelloPkg = pkgs.callPackage ./package.nix { inherit version; };
        in
          { specialhello = specialhelloPkg ; }
      );
    };
      
  }

  # nix build .#specialhello