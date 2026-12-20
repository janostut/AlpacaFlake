# Isolated Python environment for Alpaca Markets under NixOS

A Nix flake providing a Python dev shell that mixes packages from nixpkgs with
packages missing from nixpkgs (e.g. `alpaca-py`), built directly from PyPI.

## Usage

```bash
nix develop
```

This drops you into a shell where `python3` has all packages from the
`withPackages` list in `flake.nix` importable:

```bash
nix develop --command python3 -c "import alpaca; print(alpaca.__name__)"
```

## How it works

- `flake.nix` overrides the nixpkgs Python package set with everything found
  in `./pypi-packages/`.
- Every regular `<name>.nix` file in `pypi-packages/` automatically becomes a
  Python package attribute `ps.<name>` — no registration step needed.
- Each file is built via `callPackage`, so it can depend on anything from the
  Python package set: nixpkgs packages and sibling files in `pypi-packages/`
  are addressed the same way, just by naming them in the argument list.

## Adding a package that is in nixpkgs

Check whether nixpkgs already has it:

```bash
nix eval nixpkgs#python3Packages.<name>.version
# or search:
nix search nixpkgs python3Packages.<name>
```

If it exists, just add `ps.<name>` to the `withPackages` list in `flake.nix`.
Done — no file in `pypi-packages/` needed.

## Adding a package that is NOT in nixpkgs

### 1. Create `pypi-packages/<name>.nix`

Follow the pattern of `pypi-packages/alpaca-py.nix`:

```nix
{ buildPythonPackage
, fetchPypi
, setuptools        # or poetry-core, hatchling, flit-core — see the package's
                    # pyproject.toml [build-system] section
, requests          # runtime dependencies, by nixpkgs attribute name
}:

buildPythonPackage rec {
  pname = "some-package";
  version = "1.2.3";
  pyproject = true;

  src = fetchPypi {
    inherit pname version;   # if the PyPI name contains "-", the sdist often
                             # uses "_": set pname = "some_package"; explicitly
    hash = "";               # leave empty for now, see step 3
  };

  build-system = [ setuptools ];

  dependencies = [ requests ];

  # If the package pins upper bounds that lag behind nixpkgs versions:
  pythonRelaxDeps = true;

  doCheck = false;
  pythonImportsCheck = [ "some_package" ];  # the importable module name
}
```

To find the build backend and dependencies, check the package's
`pyproject.toml` (on PyPI or the project's repo), or download and inspect it:

```bash
curl -sL https://pypi.org/pypi/some-package/json | python3 -c \
  "import json,sys; d=json.load(sys.stdin); print(d['info']['requires_dist'])"
```

### 2. Add it to the shell

In `flake.nix`, add `ps.some-package` to the `withPackages` list.

### 3. Fill in the hash

Leave `hash = "";` and let Nix tell you the correct value:

```bash
nix develop
```

The build fails with a hash mismatch like:

```
error: hash mismatch in fixed-output derivation:
         specified: sha256-AAAA...
            got:    sha256-ewm6RCywxvlXwsV6MMYDVFbi5nDmPjg9Q5xjn/2/mLo=
```

Copy the `got:` value into `hash = "..."` and run `nix develop` again.

### 4. Verify

```bash
nix develop --command python3 -c "import some_package"
```

### Missing transitive dependencies

If the build fails because a dependency is *also* missing from nixpkgs, repeat
step 1 for that dependency: create another `pypi-packages/<dep>.nix` and name
it in the first file's argument list. The `callPackage` wiring resolves
sibling files automatically — there is nothing else to register.

## Generating derivations with pip2nix

Hand-writing files is fine for one or two packages, but when a package pulls
in a deep tree of missing dependencies, use
[pip2nix](https://github.com/nix-community/pip2nix) to generate the
expressions:

```bash
# Clone pip2nix and enter its shell (it is not in nixpkgs):
git clone https://github.com/nix-community/pip2nix
cd pip2nix
nix-shell release.nix -A pip2nix.python312

# Generate expressions for a package and everything it resolves to:
pip2nix generate some-package==1.2.3

# Or from a requirements file:
pip2nix generate -r requirements.txt
```

This writes `python-packages.nix` in the current directory: one derivation
per resolved package, with source URLs and hashes already filled in.

**Adapt the output rather than using it verbatim:**

- Copy only the entries for packages **not** in nixpkgs into individual
  `pypi-packages/<name>.nix` files. Dependencies that nixpkgs already has
  (requests, pandas, ...) should just be named in the argument list so
  `callPackage` supplies the nixpkgs version.
- pip2nix emits older-style expressions (`fetchurl` with explicit URLs,
  `propagatedBuildInputs`, `format = ...`). They work, but converting them to
  the modern `fetchPypi` + `pyproject = true` + `dependencies` style keeps
  this folder consistent.
- pip resolves against exact version pins; nixpkgs versions will differ, so
  expect to need `pythonRelaxDeps = true`.
- pip2nix resolves with whatever Python version it runs under — pick the
  shell variant matching the flake's Python (nixos-unstable's default
  `python3`), or the resolved dependency set may not match.

## Updating a package

1. Bump `version` in its `pypi-packages/<name>.nix`.
2. Empty the hash (`hash = "";`) and re-run `nix develop` to get the new one.

## Updating nixpkgs

```bash
nix flake update
nix develop   # rebuilds against the new package set
```
# Alpaca
