{
  description = "A flake with a custom program in the shell";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShellNoCC {
        packages = [
          # Rich is a Python library for rich text and beautiful formatting in the terminal.
          (pkgs.python3.withPackages (ps: [ ps.rich ]))
          (pkgs.writeScriptBin "servers" ''
            #!/usr/bin/env python
            ${builtins.readFile ./servers.py}
          '')
        ];
      };
    };
}
