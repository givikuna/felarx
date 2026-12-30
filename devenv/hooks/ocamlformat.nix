{ ... }:
{
  git-hooks.hooks = {
    ocamlformat = {
      enable = true;
      name = "ocamlformat";
      entry = "dune fmt";
      files = "\\.(ml|mli)$";
      pass_filenames = false;
    };
  };
}
