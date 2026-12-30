{ pkgs, ... }:
{
  git-hooks.hooks = {
    narancia = {
      enable = true;
      name = "narancia";
      entry = "sh -c 'narancia -f && git add narancia.txt'";
      pass_filenames = false;
      raw.always_run = true;
    };

    nixfmt = {
      enable = true;
      package = pkgs.nixfmt-rfc-style;
    };

    ocamlformat = {
      enable = true;
      name = "ocamlformat";
      entry = "ocamlformat --inplace";
      files = "\\.(ml|mli)$";
    };

    elm-format = {
      enable = true;
      name = "elm-format";
      entry = "elm-format --yes";
      files = "\\.elm$";
    };

    prettier = {
      enable = true;
      files = "^frontend/.*\\.(ts|vue|astro|css|json)$";
    };

    check-merge-conflicts.enable = true;
    end-of-file-fixer.enable = true;
    trim-trailing-whitespace.enable = true;
  };
}
