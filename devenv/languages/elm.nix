{ pkgs, ... }:
{
  packages = with pkgs.elmPackages; [
    elm
    elm-format
    elm-language-server
    elm-review
  ];
}
