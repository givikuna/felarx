open Domain

type transition_event =
  | Assignees_changed of string list
  | Start_work
  | Submit_completion_request
  | Assign_reviewer of string
  | Approve_completion
  | Reject_completion

type dep_edge =
  { blocked : string
  ; blocker : string
  }
[@@deriving show, eq, yojson]

type dag_node =
  { task_id : string
  ; layer : int
  }
[@@deriving show, eq, yojson]

let clamp_int (lo : int) (hi : int) (x : int) : int = max lo (min hi x)
let clamp_unit (x : float) : float = max 0.0 (min 1.0 x)

let remaining_work_ratio (t : task) : float =
  let weight (s : subtask) : float = float_of_int (clamp_int 1 10 s.difficulty) in
  match t.subtasks with
  | [] -> 1.0
  | subs ->
    let total : float =
      List.fold_left (fun (acc : float) (s : subtask) : float -> acc +. weight s) 0.0 subs
    in
    let rem : float =
      List.fold_left
        (fun (acc : float) (s : subtask) : float ->
           if s.is_done then acc else acc +. weight s)
        0.0
        subs
    in
    if total <= 0.0 then 1.0 else rem /. total
;;

let evaluate_deadline ~(now : float) (t : task) : deadline_health =
  match t.state, t.deadline_at with
  | Completed, _ | _, None -> On_track
  | _, Some deadline when now >= deadline -> Overdue
  | _, Some deadline ->
    let span : float = deadline -. t.starts_at in
    if span <= 0.0
    then Overdue
    else (
      let elapsed : float = clamp_unit ((now -. t.starts_at) /. span) in
      let rem : float = remaining_work_ratio t in
      let diff_norm : float = float_of_int (clamp_int 1 10 t.difficulty - 1) /. 9.0 in
      let diff_factor : float = 0.85 +. (diff_norm *. 0.30) in
      let score : float = elapsed *. (0.5 +. (0.5 *. rem)) *. diff_factor in
      if score >= 0.90 then At_risk else if score >= 0.70 then Approaching else On_track)
;;

let transition ~(can_approve : bool) (t : task) (ev : transition_event)
  : (task, string) result
  =
  match t.state, ev with
  | Completed, Assignees_changed ids -> Ok { t with assignee_ids = ids }
  | _, Assignees_changed [] ->
    Ok { t with assignee_ids = []; reviewer_id = None; state = Unassigned }
  | Unassigned, Assignees_changed ids ->
    Ok { t with assignee_ids = ids; state = Assigned }
  | _, Assignees_changed ids -> Ok { t with assignee_ids = ids }
  | Assigned, Start_work ->
    if t.assignee_ids = []
    then Error "Cannot start an unassigned task"
    else Ok { t with state = In_progress }
  | (Assigned | In_progress), Submit_completion_request ->
    let next_state : task_state =
      match t.reviewer_id with
      | None -> Waiting_review
      | Some _ -> Under_review
    in
    Ok { t with state = next_state }
  | (Waiting_review | Under_review), Assign_reviewer rev ->
    Ok { t with reviewer_id = Some rev; state = Under_review }
  | (Waiting_review | Under_review), Approve_completion ->
    if can_approve
    then Ok { t with state = Completed }
    else Error "Actor lacks task:approve_complete permission"
  | (Waiting_review | Under_review), Reject_completion ->
    let fallback : task_state = if t.assignee_ids = [] then Unassigned else In_progress in
    Ok { t with reviewer_id = None; state = fallback }
  | _ -> Error "Invalid task state transition"
;;

let creates_cycle (edges : dep_edge list) (candidate : dep_edge) : bool =
  if String.equal candidate.blocked candidate.blocker
  then true
  else (
    let adj : (string, string list) Hashtbl.t = Hashtbl.create 32 in
    let add_edge (e : dep_edge) : unit =
      let prev : string list =
        Option.value (Hashtbl.find_opt adj e.blocked) ~default:[]
      in
      Hashtbl.replace adj e.blocked (e.blocker :: prev)
    in
    List.iter add_edge (candidate :: edges);
    let visited : (string, unit) Hashtbl.t = Hashtbl.create 32 in
    let rec dfs (node : string) : bool =
      if String.equal node candidate.blocked
      then true
      else if Hashtbl.mem visited node
      then false
      else (
        Hashtbl.add visited node ();
        let nexts : string list = Option.value (Hashtbl.find_opt adj node) ~default:[] in
        List.exists dfs nexts)
    in
    dfs candidate.blocker)
;;

let dag_layers (task_ids : string list) (edges : dep_edge list) : dag_node list =
  let blockers_of : (string, string list) Hashtbl.t = Hashtbl.create 32 in
  List.iter
    (fun (e : dep_edge) : unit ->
       let prev : string list =
         Option.value (Hashtbl.find_opt blockers_of e.blocked) ~default:[]
       in
       Hashtbl.replace blockers_of e.blocked (e.blocker :: prev))
    edges;
  let memo : (string, int) Hashtbl.t = Hashtbl.create 32 in
  let rec depth (seen : string list) (id : string) : int =
    match Hashtbl.find_opt memo id with
    | Some d -> d
    | None ->
      if List.mem id seen
      then 0
      else (
        let deps : string list =
          Option.value (Hashtbl.find_opt blockers_of id) ~default:[]
        in
        let d : int =
          List.fold_left
            (fun (acc : int) (b : string) : int -> max acc (1 + depth (id :: seen) b))
            0
            deps
        in
        Hashtbl.replace memo id d;
        d)
  in
  List.map
    (fun (id : string) : dag_node -> { task_id = id; layer = depth [] id })
    task_ids
;;
