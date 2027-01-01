open Caqti_request.Infix
module T = Caqti_type

let ( let* ) = Lwt_result.bind

type project_row =
  { id : string
  ; parent_id : string option
  ; name : string
  ; description_md : string
  }
[@@deriving yojson]

type task_row =
  { id : string
  ; project_id : string
  ; title : string
  ; description_md : string
  ; priority : string
  ; difficulty : int
  ; state : string
  ; deadline_status : string
  }
[@@deriving yojson]

type subtask_row =
  { id : string
  ; task_id : string
  ; title : string
  ; difficulty : int
  ; is_done : bool
  }
[@@deriving yojson]
