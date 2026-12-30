{ pkgs, ... }:
{
  languages.javascript = {
    enable = true;
    package = pkgs.nodejs_22;
    npm.enable = true;
  };

  packages = with pkgs; [
    nodePackages.typescript
    nodePackages.typescript-language-server
    prettier
  ];
}
