{ ... }: {
  languages.javascript = {
    enable = true;
    nodejs.enable = true;
    lsp.enable = true;
    npm = {
      enable = true;
      install.enable = true;
    };
  };
}
