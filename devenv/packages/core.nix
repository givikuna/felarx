{ pkgs, ... }:
{
  packages = with pkgs; [
    git
    gnumake
    jq
    nil
    nixfmt-rfc-style
    postgresql_16
    shellcheck
    rsync
  ];
}
