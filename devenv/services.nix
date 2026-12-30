{ pkgs, ... }:
{
  services.postgres = {
    enable = true;
    package = pkgs.postgresql_16;
    listen_addresses = "127.0.0.1";
    port = 5432;
    initialDatabases = [
      { name = "felarx_dev"; }
      { name = "felarx_test"; }
    ];
    initialScript = ''
      CREATE ROLE felarx WITH LOGIN SUPERUSER PASSWORD 'felarx';
    '';
  };
}
