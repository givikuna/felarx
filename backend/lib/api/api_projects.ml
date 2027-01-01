let ( let* ) = Lwt.bind

type create_project_req =
  { parent_id : string option [@default None]
  ; name : string
  ; description_md : string [@default ""]
  }
[@@deriving yojson]

type add_dep_req =
  { blocked_task_id : string
  ; blocker_task_id : string
  }
[@@deriving yojson]

type md_preview_req = { markdown : string } [@@deriving yojson]
