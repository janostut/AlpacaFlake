{ buildPythonPackage
, fetchPypi
, hatchling
, numba
, numpy
, pandas
, tqdm
}:

buildPythonPackage rec {
  pname = "pandas-ta";
  version = "0.4.71b0";
  pyproject = true;

  src = fetchPypi {
    pname = "pandas_ta";
    inherit version;
    hash = "sha256-eC74qHTS4L34D0RRNmF72ghPH8XRTTscUlsoKhUt43o=";
  };

  build-system = [ hatchling ];

  dependencies = [
    numba
    numpy
    pandas
    tqdm
  ];

  # Pins numba to an exact version; use whatever nixpkgs ships.
  pythonRelaxDeps = true;

  doCheck = false;
  pythonImportsCheck = [ "pandas_ta" ];
}
