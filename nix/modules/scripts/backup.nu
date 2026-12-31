#!/usr/bin/env nu

def main [
  --db-url: string
  --backup-dir: string = "/var/lib/felarx/backups"
  --keep: int = 2
] {
  mkdir $backup_dir
  let stamp = (date now | format date "%Y%m%d-%H%M%S")
  let target = ($backup_dir | path join $"felarx-($stamp).dump")

  ^pg_dump --format=custom --no-owner --no-privileges --file $target $db_url

  let dumps = (
    ls $backup_dir
    | where name ends-with ".dump"
    | sort-by name --reverse
  )

  if (($dumps | length) > $keep) {
    $dumps | skip $keep | each { |row| rm $row.name }
  }
}
