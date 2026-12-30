{ pkgs, ... }:
{
  packages = with pkgs; [
    git
    gnumake
    jq
    nixfmt-rfc-style
    postgresql_16
    shellcheck
  ];
}
