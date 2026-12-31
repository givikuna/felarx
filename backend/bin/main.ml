let env_or (key : string) (default : string) : string =
  match (Sys.getenv_opt : string -> string option) (key : string) with
  | Some v when String.length v > 0 -> v
  | _ -> default
;;

let () =
  let host = env_or "FELARX_HOST" "127.0.0.1" in
  let port = int_of_string (env_or "FELARX_PORT" "8080") in
  let public_dir = env_or "FELARX_PUBLIC_DIR" "./public" in
  let db_url =
    env_or "FELARX_DATABASE_URL" "postgresql://felarx:felarx@127.0.0.1:5432/felarx_dev"
  in
  Dream.run ~interface:host ~port
  @@ (Dream.logger : Dream.middleware)
  @@ Dream.sql_pool db_url
  @@ Dream.router
       ([ Dream.get
            ("/api/health" : string)
            (fun _ -> Dream.json {|{"status":"ok","app":"felarx"}|})
        ; Dream.get
            ("/docs" : string)
            (fun (req : Dream.request) ->
               (Dream.from_filesystem
                  (Filename.concat (public_dir : string) ("docs" : string)))
                 ("index.html" : string)
                 (req : Dream.request))
        ; Dream.get "/docs/**" (Dream.static (Filename.concat public_dir "docs"))
        ; Dream.get "/**" (Dream.static public_dir)
        ]
        : Dream.route list)
;;
