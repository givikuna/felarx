{ ... }: {
  git-hooks.hooks = {
    elm-format = {
      enable = true;
      name = "elm-format";
      entry = "elm-format --yes";
      files = "\\.elm$";
    };
  };
}
