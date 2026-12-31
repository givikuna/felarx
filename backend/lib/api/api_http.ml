let ( let* ) = Lwt.bind

let json_err (status : Dream.status) (msg : string) : Dream.response Lwt.t =
  Dream.json ~status (Yojson.Safe.to_string (`Assoc [ "error", `String msg ]))
;;

let parse_json (of_yojson : Yojson.Safe.t -> ('a, string) result) (req : Dream.request)
  : ('a, string) result Lwt.t
  =
  let* body = Dream.body req in
  try Lwt.return (of_yojson (Yojson.Safe.from_string body)) with
  | Yojson.Json_error (msg : string) -> Lwt.return (Error msg)
;;
