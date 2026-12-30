{ pkgs, lib, ... }:
let
  cDeps = with pkgs; [
    libev
    openssl.dev
    gmp.dev
    postgresql_16.dev
    zlib.dev
    libffi.dev
  ];
in
{
  languages.ocaml = {
    enable = true;
    lsp.enable = true;
  };

  packages =
    cDeps
    ++ (with pkgs; [
      pkg-config
      autoconf
      m4
      patch
      unzip
      curl
      rsync
    ]);

  env = {
    PKG_CONFIG_PATH = lib.makeSearchPath "lib/pkgconfig" cDeps;
    C_INCLUDE_PATH = lib.makeSearchPath "include" cDeps;
    LIBRARY_PATH = lib.makeSearchPath "lib" (
      with pkgs;
      [
        libev
        openssl.out
        gmp.out
        postgresql_16.lib
        zlib.out
        libffi.out
      ]
    );
  };
}
