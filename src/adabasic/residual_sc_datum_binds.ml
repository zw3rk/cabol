(* Datum binds for the legacy residual-SC legs route.

   Moved out of Residual_sc_legs so that module stays inside the M31 size
   budget; behaviour is unchanged. This module collects which datum fields
   the legs read and projects them from one shared Spending datum walk. *)

module Fragment = Cabol_backend.Residual_sc_fragment

let ( let* ) = Result.bind

(** One datum field bound by the datum-bound route: which positional field,
    at which element kind, under which site, failing with which message. The
    binder name is the same pure function of scope, site, and index the legs
    resolve, so collecting the binds first changes no name. *)
type datum_bind = {
  db_binder : string;
  db_index : int;
  db_element : Fragment.datum_element;
  db_site : Fragment.site;
  db_reject : string;
  db_line : int;
}

(** The CPS binder a collected bind introduces. *)
let binder_of bind = bind.db_binder

(** Collect one optional field bind. The binders are threaded as options
    because a declared-but-unused field is not bound — only a field some leg
    reads is. *)
let make ~scope ~make_site ~index ~element ~site_name use reject_of =
  match use with
  | None -> None
  | Some (field, line) ->
      let db_site = make_site site_name line in
      Some
        { db_binder =
            Fragment.datum_field_binder ~scope ~site:db_site ~index;
          db_index = index; db_element = element; db_site;
          db_reject = reject_of field; db_line = line }

(* Bind one projected field around the inner fragment. *)
let rec bind_all ?(d2_checks = false) datum inner = function
  | [] -> Ok inner
  | bind :: rest ->
      let* rest_frag = bind_all ~d2_checks datum inner rest in
      Fragment.with_datum_field_in_decoded_d2 ~datum ~index:bind.db_index
        ~element:bind.db_element ~site:bind.db_site ~reject:bind.db_reject
        ~d2_checks
        ~body:(fun _ -> Ok rest_frag)

(** Project every collected bind from one shared Spending datum walk: the
    walk decodes ScriptContext to the datum a single time and each
    [with_datum_field_in_decoded] call walks tails and unwraps its element
    only. The envelope stays unchecked, exactly as the old per-field walks
    left it. Declaration order, outermost first — the same nesting the old
    per-field walks produced, so the observable failure order is unchanged.
    No bound field means no datum walk at all, exactly as before; otherwise
    one shared walk with one projection per bound field. *)
let wrap ~scope ~make_site ~arity ~inner ?(d2_checks = false) binds =
  match binds with
  | [] -> Ok inner
  | first :: _ ->
      Fragment.with_spending_datum_unchecked ~scope ~context_var:"ctx"
        ~arity
        ~site:(make_site "datum-bind" first.db_line)
        ~reject:first.db_reject
        ~body:(fun datum -> bind_all ~d2_checks datum inner binds)
