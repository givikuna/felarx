type priority =
  | Critical
  | High
  | Medium
  | Low
  | Good_to_have
[@@deriving show, yojson]

type task_state =
  | Unassigned
  | Assigned
  | In_progress
  | Waiting_review
  | Under_review
  | Completed
[@@deriving show, yojson]

type deadline_health =
  | On_track
  | Approaching
  | At_risk
  | Overdue
[@@deriving show, yojson]

type scope_kind =
  | Global
  | Project
  | Subproject
  | Team
[@@deriving show, yojson]

type permission =
  | Project_create
  | Project_edit
  | Subproject_create
  | Role_manage
  | Team_manage
  | Team_merge
  | Task_create
  | Task_request_add
  | Task_approve_add
  | Task_assign
  | Task_edit
  | Task_request_complete
  | Task_approve_complete
  | Template_manage
  | Audit_view
  | Admin_panel
[@@deriving show, eq, yojson]

type subtask =
  { id : string
  ; title : string
  ; difficulty : int
  ; is_done : bool
  }
[@@deriving show, yojson]

type task =
  { id : string
  ; project_id : string
  ; title : string
  ; description_md : string
  ; priority : priority
  ; difficulty : int
  ; state : task_state
  ; assignee_ids : string list
  ; reviewer_id : float
  ; starts_at : float
  ; deadline_at : float option
  ; subtasks : subtask list
  }
[@@deriving show, yojson]

type actor =
  | Root
  | Member of
      { id : string
      ; username : string
      ; is_super_admin : bool
      }
[@@deriving show, yojson]
