(** Private collision-free binder planning for the shared purpose gate. *)

module C = Cabol_cps.Cps_ast

(** Every name bound or referenced anywhere in [t]. *)
let term_names (t : C.term) : (string, unit) Hashtbl.t =
  let seen = Hashtbl.create 64 in
  let add name = if not (Hashtbl.mem seen name) then Hashtbl.add seen name () in
  let rec walk = function
    | C.TLocated (_, term) -> walk term
    | C.TValue _ | C.TError _ -> ()
    | C.TVar x -> add x
    | C.TLet (x, a, b) -> add x; walk a; walk b
    | C.TLetCont (k, xs, a, b) ->
        add k; List.iter add xs; walk a; walk b
    | C.TApp (f, xs) -> walk f; List.iter walk xs
    | C.TContApp (k, xs) -> add k; List.iter walk xs
    | C.TPrimApp (_, xs, k) -> add k; List.iter walk xs
    | C.TIf (c, a, b) -> walk c; walk a; walk b
    | C.TSelect (term, _) -> walk term
    | C.TConstr (_, fields) -> List.iter walk fields
    | C.TCase (s, branches) -> walk s; List.iter walk branches
    | C.THalt term -> walk term
  in
  walk t;
  seen

(** [count] distinct short names that appear nowhere in [taken]. *)
let fresh_names ?(prefix = "z") taken count =
  let rec pick index acc remaining =
    if remaining = 0 then List.rev acc
    else
      let candidate = Printf.sprintf "%s%d" prefix index in
      if Hashtbl.mem taken candidate then pick (index + 1) acc remaining
      else begin
        Hashtbl.add taken candidate ();
        pick (index + 1) (candidate :: acc) (remaining - 1)
      end
  in
  pick 0 [] count

(** Tag-gate binder pool: the tag walk draws exactly 38 names (14 fixed
    binders, 16 null-proven step binders, the shared final emptiness
    pair, and 6 lane-48r3 kind/head guards: the context kind test, the
    null-proven ScriptInfo head, and the ScriptInfo kind test). With
    [~payload:true] the ScriptInfo-arity subset ([si_n1_k] / [si_n1] /
    [si_t1_k] / [si_t1] / [si_n2_k] / [si_n2] / [si_t2_k] / [si_t2] /
    [two_k] / [two]) is drawn but unused — the arity is proven by
    [take_fields] over the payload pool instead — which is harmless. *)
let for_body ~body = fresh_names (term_names body) 38
