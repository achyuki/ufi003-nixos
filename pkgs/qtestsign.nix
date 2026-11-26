{
  python3,
  writeShellScriptBin,
  src,
}:

let
  python = python3.withPackages (ps: [ ps.cryptography ]);
in
writeShellScriptBin "qtestsign" ''
  export PYTHONPATH=${src}''${PYTHONPATH:+:$PYTHONPATH}
  exec ${python}/bin/python3 ${src}/qtestsign.py "$@"
''
