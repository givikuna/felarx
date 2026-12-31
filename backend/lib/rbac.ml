open Domain

let scope_matches ~(target_scope : scope_kind) ~(ancestors : string list) (g : role_grant)
  : bool
  =
  match g.scope_type, target_scope, g.scope_id with
  | Global, _, None -> true
  | (Project | Subproject), (Project | Subproject), Some sid -> List.mem sid ancestors
  | Team, Team, Some sid -> List.mem sid ancestors
  | (_ : scope_kind * scope_kind * string option) -> false
;;

let can
      ~(actor : actor)
      ~(target_scope : scope_kind)
      ~(ancestor_ids : string list)
      ~(grants : role_grant list)
      (perm : permission)
  : bool
  =
  match actor with
  | Root -> true
  | Member { is_super_admin = true; _ } -> true
  | Member { is_super_admin = false; _ } ->
    List.exists
      (fun (g : role_grant) : bool ->
         scope_matches ~target_scope ~ancestors:ancestor_ids g
         && List.exists (equal_permission perm) g.permissions)
      grants
;;
