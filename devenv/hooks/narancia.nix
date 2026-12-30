{ ... }: {
  git-hooks.hooks.narancia = {
    enable = true;
    name = "narancia";
    entry = "sh -c 'narancia -f && git add narancia.txt'";
    pass_filenames = false;
    raw.always_run = true;
  };
}
