{
  description = "Isolated Python environment with packages missing from nixpkgs (e.g. alpaca-py)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      lib = nixpkgs.lib;
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = f: lib.genAttrs systems (system: f (import nixpkgs { inherit system; config.allowUnfree = true; }));

      # Every regular <name>.nix file in ./pypi-packages becomes a python
      # package attribute <name>, built via callPackage so it can depend on
      # anything from the python package set (including sibling files here).
      extraPythonPackages = final: prev:
        lib.mapAttrs'
          (file: _: {
            name = lib.removeSuffix ".nix" file;
            value = final.callPackage (./pypi-packages + "/${file}") { };
          })
          (lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".nix" name)
            (builtins.readDir ./pypi-packages));
    in
    {
      devShells = forAllSystems (pkgs:
        let
          python = pkgs.python3.override {
            self = python;
            packageOverrides = extraPythonPackages;
          };

          pythonEnv = python.withPackages (ps: [
            ps.alpaca-py
            ps.pandas-ta
            ps.matplotlib
            ps.plotly # gives somewhat interactive plots in browser, nice for fast candleplots
            # Add further packages for the shell here — from nixpkgs
            # (e.g. ps.ipython, ps.matplotlib) or from ./pypi-packages;
            # both are addressed the same way.
          ]);
        in
        {
          default = pkgs.mkShell {
            packages = [ pythonEnv ];
          };
        });
    };
}
