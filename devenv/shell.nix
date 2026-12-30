{ pkgs, ... }:
{
  packages = [
    pkgs.delta
  ];

  enterShell = ''
    git config --local core.pager delta
    git config --local interactive.diffFilter "delta --color-only"
    git config --local delta.navigate true
    git config --local delta.line-numbers true

    mkdir -p "$FELARX_PUBLIC_DIR" "$FELARX_BACKUP_DIR"

    echo "Felarx dev shell ready."
    echo "Commands: dev-up | dev-build | dev-check | dev-db-migrate | dev-db-backup | dev-db-restore | vscode-setup | prod-build"
  '';
}
