(** OX-E10 — typing checks for nominal Integer subranges.

    Reversed bounds, duplicates, unknown nominal field types, and invalid
    field uses are [Diagnostic.Typing] with stable [PASC-E25xx] codes —
    never parser noise. Spans come from [Parse_type_meta] (private parse
    seam) and additive located Cardano predicates — not guessed by
    re-scanning source. *)

open Ast

module D = Cabol_backend.Diagnostic
module Meta = Parse_type_meta

let language_id = "pascard"

let reversed_bounds_code = "PASC-E2501"
let duplicate_type_code = "PASC-E2502"
let unknown_field_type_code = "PASC-E2503"
let invalid_use_type_code = "PASC-E2504"

let is_builtin_type_name = function
  | "Integer" | "Int" | "Boolean" | "Bool" | "PaymentKeyHash" | "PubKeyHash"
  | "Lovelace" | "PosixTime" | "ScriptContext" | "bytes" | "int" ->
      true
  | _ -> false

let type_name = function
  | Enum { name; _ } | Variant { name; _ } | Record { name; _ }
  | Subrange { name; _ } ->
      name

let primary_of_meta_loc (loc : Meta.loc) : D.loc =
  {
    D.filename = loc.filename;
    line_start = loc.line;
    line_end = loc.line;
    col_start = loc.col_start;
    col_end = loc.col_end;
  }

let fallback_loc ~filename : D.loc =
  {
    D.filename;
    line_start = 1;
    line_end = 1;
    col_start = 1;
    col_end = 1;
  }

(** Look up the declaration span for [name]; for duplicates, [nth] selects
    which occurrence (0-based). *)
let type_name_loc ~(meta : Meta.t) ~(filename : string) ~(name : string)
    ~(nth : int) : D.loc =
  let matches =
    List.filter_map
      (fun (n, loc) ->
        if String.equal (String.lowercase_ascii n) (String.lowercase_ascii name)
        then Some loc
        else None)
      meta.type_name_locs
  in
  match List.nth_opt matches nth with
  | Some loc -> primary_of_meta_loc loc
  | None -> fallback_loc ~filename

let field_type_loc ~(meta : Meta.t) ~(filename : string) ~(record : string)
    ~(field : string) : D.loc =
  match
    List.find_map
      (fun (r, f, _t, loc) ->
        if String.equal r record && String.equal f field then Some loc
        else None)
      meta.field_type_locs
  with
  | Some loc -> primary_of_meta_loc loc
  | None -> fallback_loc ~filename

let field_type_of_record (types : type_decl list) ~(record : string)
    ~(field : string) : string option =
  let rec find = function
    | [] -> None
    | Record { name; fields } :: _ when String.equal name record ->
        List.assoc_opt field fields
    | _ :: rest -> find rest
  in
  find types

let is_int_backed types typ =
  String.equal typ "PosixTime"
  || String.equal typ "Integer"
  || String.equal typ "Int"
  || List.exists
       (function
         | Subrange { name; _ } -> String.equal name typ
         | Enum _ | Variant _ | Record _ -> false)
       types

let is_bytes_backed typ = String.equal typ "PubKeyHash"

let rec fold_cardano_preds (s : stmt) (acc : cardano_predicate list) :
    cardano_predicate list =
  match s with
  | Require_cardano p -> p :: acc
  | Seq (a, b) -> fold_cardano_preds b (fold_cardano_preds a acc)
  | If (_, t, e) -> fold_cardano_preds e (fold_cardano_preds t acc)
  | Let (_, _, b) -> fold_cardano_preds b acc
  | Narrow { nw_body; _ } -> fold_cardano_preds nw_body acc
  | Case { arms; default; _ } ->
      let acc =
        List.fold_left (fun a (_e, body) -> fold_cardano_preds body a) acc arms
      in
      fold_cardano_preds default acc
  | _ -> acc

let validate ?(filename = "<input>") ?(meta = Parse_type_meta.empty)
    (p : program) : D.t list =
  let errors = ref [] in
  let add d = errors := d :: !errors in
  (* Pending issues recorded during parse (schema, etc.). *)
  List.iter
    (fun (pend : Meta.pending) ->
      add
        (D.error ~code:pend.code ~message:pend.message ~origin:D.Typing
           ~language_id ~primary:(primary_of_meta_loc pend.loc) ()))
    meta.pending;
  (* Duplicate type names — locate the second (and further) declarations. *)
  let seen = Hashtbl.create 8 in
  List.iter
    (fun td ->
      let name = type_name td in
      let key = String.lowercase_ascii name in
      match Hashtbl.find_opt seen key with
      | Some count ->
          Hashtbl.replace seen key (count + 1);
          add
            (D.error ~code:duplicate_type_code
               ~message:(Printf.sprintf "duplicate type declaration %S" name)
               ~origin:D.Typing ~language_id
               ~primary:
                 (type_name_loc ~meta ~filename ~name ~nth:count)
               ())
      | None -> Hashtbl.add seen key 1)
    p.types;
  (* Reversed subrange bounds. *)
  let subrange_names = Hashtbl.create 8 in
  List.iter
    (function
      | Subrange
          {
            name;
            lower;
            upper;
            filename = fn;
            line;
            col_start;
            col_end;
            _;
          } ->
          Hashtbl.replace subrange_names (String.lowercase_ascii name) ();
          if Z.compare lower upper > 0 then
            let file = if String.trim fn = "" then filename else fn in
            add
              (D.error ~code:reversed_bounds_code
                 ~message:
                   (Printf.sprintf
                      "subrange %s has reversed bounds %s..%s (require lower \
                       ≤ upper)"
                      name (Z.to_string lower) (Z.to_string upper))
                 ~origin:D.Typing ~language_id
                 ~primary:
                   {
                     D.filename = file;
                     line_start = line;
                     line_end = line;
                     col_start;
                     col_end;
                   }
                 ())
      | Enum _ | Variant _ | Record _ -> ())
    p.types;
  (* Unknown nominal field types (forward refs allowed once declared). *)
  let declared =
    let h = Hashtbl.create 8 in
    List.iter
      (fun td -> Hashtbl.replace h (String.lowercase_ascii (type_name td)) ())
      p.types;
    h
  in
  List.iter
    (function
      | Record { name = rname; fields } ->
          List.iter
            (fun (fname, tname) ->
              let key = String.lowercase_ascii tname in
              if
                (not (is_builtin_type_name tname))
                && not (Hashtbl.mem declared key)
              then
                add
                  (D.error ~code:unknown_field_type_code
                     ~message:
                       (Printf.sprintf
                          "record %s field %s has unknown type %s" rname fname
                          tname)
                     ~origin:D.Typing ~language_id
                     ~primary:
                       (field_type_loc ~meta ~filename ~record:rname
                          ~field:fname)
                     ()))
            fields
      | Enum _ | Variant _ | Subrange _ -> ())
    p.types;
  (* Invalid use: located Cardano datum predicates vs field element. *)
  List.iter
    (function
      | Cardano_signed_by_datum_record
          { field; record; filename = fn; line; col_start; col_end; _ }
      | Cardano_validity_datum_record
          { field; record; filename = fn; line; col_start; col_end; _ } as pred
        -> (
          match field_type_of_record p.types ~record ~field with
          | None -> ()
          | Some tname ->
              let want_bytes =
                match pred with
                | Cardano_signed_by_datum_record _ -> true
                | _ -> false
              in
              let ok =
                if want_bytes then is_bytes_backed tname
                else is_int_backed p.types tname
              in
              if not ok then
                let file = if String.trim fn = "" then filename else fn in
                let accepts =
                  if want_bytes then "Context.Tx.SignedBy"
                  else "Context.Validity.StartsAtOrAfter"
                in
                let want = if want_bytes then "PubKeyHash" else "PosixTime" in
                add
                  (D.error ~code:invalid_use_type_code
                     ~message:
                       (Printf.sprintf
                          "field %s.%s has type %s, but %s reads a %s field"
                          record field tname accepts want)
                     ~origin:D.Typing ~language_id
                     ~primary:
                       {
                         D.filename = file;
                         line_start = line;
                         line_end = line;
                         col_start;
                         col_end;
                       }
                     ()))
      | _ -> ())
    (fold_cardano_preds p.body []);
  List.rev !errors
