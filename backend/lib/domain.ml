type priority =
  | Critical
  | High
  | Medium
  | Low
  | Good_to_have
[@@deriving show, eq, yojson]

type task_state =
  | Unassigned
  | Assigned
  | In_progress
  | Waiting_review
  | Under_review
  | Completed
[@@deriving show, eq, yojson]

type deadline_health =
  | On_track
  | Approaching
  | At_risk
  | Overdue
[@@deriving show, eq, yojson]

type scope_kind =
  | Global
  | Project
  | Subproject
  | Team
[@@deriving show, eq, yojson]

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
[@@deriving show, eq, yojson]

type task =
  { id : string
  ; project_id : string
  ; title : string
  ; description_md : string
  ; priority : priority
  ; difficulty : int
  ; state : task_state
  ; assignee_ids : string list
  ; reviewer_id : string option
  ; starts_at : float
  ; deadline_at : float option
  ; subtasks : subtask list
  }
[@@deriving show, eq, yojson]

type actor =
  | Root
  | Member of
      { id : string
      ; username : string
      ; is_super_admin : bool
      }
[@@deriving show, eq, yojson]

type role_grant =
  { role_id : string
  ; scope_type : scope_kind
  ; scope_id : string option
  ; permissions : permission list
  }
[@@deriving show, eq, yojson]

type entity_ref =
  { id : string
  ; entity_type : string
  ; title : string
  }
[@@deriving show, eq, yojson]

let permission_of_string (s : string) : permission option =
  match s with
  | "project:create" -> Some Project_create
  | "project:edit" -> Some Project_edit
  | "subproject:create" -> Some Subproject_create
  | "role:manage" -> Some Role_manage
  | "team:manage" -> Some Team_manage
  | "team:merge" -> Some Team_merge
  | "task:create" -> Some Task_create
  | "task:request_add" -> Some Task_request_add
  | "task:approve_add" -> Some Task_approve_add
  | "task:assign" -> Some Task_assign
  | "task:edit" -> Some Task_edit
  | "task:request_complete" -> Some Task_request_complete
  | "task:approve_complete" -> Some Task_approve_complete
  | "template:manage" -> Some Template_manage
  | "audit:view" -> Some Audit_view
  | "admin:panel" -> Some Admin_panel
  | _ -> None
;;
