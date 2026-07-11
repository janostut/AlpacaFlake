{ buildPythonPackage
, fetchPypi
, poetry-core
, poetry-dynamic-versioning
, msgpack
, pandas
, pydantic
, pytz
, requests
, sseclient-py
, websockets
}:

buildPythonPackage rec {
  pname = "alpaca-py";
  version = "0.43.5";
  pyproject = true;

  src = fetchPypi {
    pname = "alpaca_py";
    inherit version;
    hash = "sha256-ewm6RCywxvlXwsV6MMYDVFbi5nDmPjg9Q5xjn/2/mLo=";
  };

  build-system = [ poetry-core poetry-dynamic-versioning ];

  dependencies = [
    msgpack
    pandas
    pydantic
    pytz
    requests
    sseclient-py
    websockets
  ];

  # Poetry pins upper bounds that lag behind nixpkgs versions.
  pythonRelaxDeps = true;

  # Tests need live API credentials.
  doCheck = false;
  pythonImportsCheck = [ "alpaca" ];
}
