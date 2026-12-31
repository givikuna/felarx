#!/usr/bin/env nu

def main [
  --db-url: string
  --backup-dir: string = "/var/lib/felarx/backups"
  --file: string = ""
] {
  let chosen = if ($file | is-empty) {
    let latest = (
      ls $backup_dir
      | where name ends-with ".dump"
      | sort-by name --reverse
      | first
    )
    $latest.name
  } else {
    $file
  }

  ^pg_restore --clean --if-exists --no-owner --no-privileges -d $db_url $chosen
}
