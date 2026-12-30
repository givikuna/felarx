{ pkgs, ... }: {
  git-hooks.hooks.nixfmt = {
    enable = true;
    package = with pkgs; nixfmt-rfc-style;
  };
}
