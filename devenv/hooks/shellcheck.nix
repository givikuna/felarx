{ ... }:
{
  git-hooks.hooks.shellcheck = {
    enable = true;
    files = "^scripts/vscode/.*\\.sh$";
  };
}
