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

let remaining_work_ratio (t : task) : float =
  let clamp (d : int) : float =
    float_of_int
      ((max : 'a -> 'a -> 'a)
         (1 : int)
         ((min : 'a -> 'a -> 'a) (10 : int) (d : int) : int))
  in
  match t.subtasks with
  | [] -> 1.0
  | subs ->
    let total : float =
      List.fold_left
        (fun (acc : float) (s : subtask) : float ->
           (( +. ) : float -> float -> float) acc (clamp s.difficulty))
        0.0
        subs
    in
    let rem : float =
      List.fold_left
        (fun (acc : float) (s : subtask) ->
           if s.is_done then acc else acc +. clamp s.difficulty)
        0.0
        (subs : subtask list)
    in
    if (( <= ) : float -> float -> bool) total 0.0
    then 1.0
    else (
      let div_f (n : float) (m : float) : float =
        (( /. ) : float -> float -> float) n m
      in
      div_f rem total)
;;
