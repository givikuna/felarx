{ ... }:
{
  git-hooks.hooks.prettier = {
    enable = true;
    files = "^frontend/.*\\.(ts|vue|css|json)$";
  };
}
