{ pkgs, ... }:
{
  packages = with pkgs; [
    vue-language-server
  ];
}
