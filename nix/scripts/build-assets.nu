#!/usr/bin/env nu

# Builds static production assets (Astro+Vue frontend + Elm client-docs) into an output directory.
def main [
  --target: string = "all"   # all | frontend | docs
  --out: string = "public"
] {
  let out_abs = ($out | path expand)
  mkdir $out_abs
  mkdir ($out_abs | path join "docs")

  if ($target == "all" or $target == "frontend") {
    if ("frontend/package.json" | path exists) {
      print "[nix/build-assets] Building frontend..."
      if not ("frontend/node_modules" | path exists) {
        ^npm --prefix frontend ci
      }
      ^npm --prefix frontend run build
      if ("frontend/dist" | path exists) {
        ^rsync -a --delete --exclude=docs frontend/dist/ $"($out_abs)/"
      }
    } else {
      print "[nix/build-assets] frontend/package.json not found; skipping."
    }
  }

  if ($target == "all" or $target == "docs") {
    if ("client-docs/elm.json" | path exists) {
      print "[nix/build-assets] Building Elm client-docs (optimized)..."
      let docs_out = ($out_abs | path join "docs")
      do {
        cd client-docs
        ^elm make src/Main.elm --optimize --output ($docs_out | path join "elm.js")
      }
      if ("client-docs/index.html" | path exists) {
        cp client-docs/index.html ($docs_out | path join "index.html")
      }
      if ("docs/client" | path exists) {
        ^rsync -a docs/client/ ($docs_out | path join "content")
      }
    } else {
      print "[nix/build-assets] client-docs/elm.json not found; skipping."
    }
  }

  print $"[nix/build-assets] Done -> ($out_abs)"
}
