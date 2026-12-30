{ pkgs, inputs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
in
{
  imports = [
    ./devenv/languages.nix
    ./devenv/packages.nix
    ./devenv/services.nix
    ./devenv/processes.nix
    ./devenv/hooks.nix
    ./devenv/scripts.nix
    ./devenv/shell.nix
  ];

  env = {
    FELARX_ENV = "development";
    FELARX_HOST = "127.0.0.1";
    FELARX_PORT = "8080";
    FELARX_PUBLIC_DIR = "./public";
    FELARX_BACKUP_DIR = "./.felarx-backups";
    FELARX_DATABASE_URL = "postgresql://felarx:felarx@127.0.0.1:5432/felarx_dev";
    # Local dev default only; production reads from a rootSecretKeyFile
    FELARX_ROOT_SECRET_KEY = "dev-root-key-change-me";
  };

  packages = [
    pkgs.git
    pkgs.gnumake
    pkgs.pkg-config
    pkgs.libev
    pkgs.openssl
    pkgs.postgresql_16
    pkgs.nixfmt-rfc-style
    inputs.narancia.packages.${system}.narancia
  ];
}
