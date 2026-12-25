(** SPADA nominal type checker: root/subtype/derived nominal types,
    3-way [A(args)] resolution, discriminated records mapped to exact
    [Cardano_ir.TVariant] wires, [Ghost] separation, ['Old]/['Result]
    rules, anti-aliasing on calls. *)
open Spada_ast
open Spada_prelude
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic

type var_info = {
  v_ty : string;
  v_mutable : bool;
  v_is_param : bool;
  v_mode : mode option;
}

type sub_info = {
  si_name : string;
  si_lower : string;
  si_kind : [ `Function | `Procedure ];
  si_params : (string * string * mode) list;
  si_return : string option;
  si_ghost : bool;
  si_aspects : aspect list;
  si_spec : subprogram option;
  si_body : subprogram option;
  si_spec_span : span;
}

type t = {
  ck_pkg : package;
  ck_types : (string, type_info) Hashtbl.t;
  ck_subs : (string, sub_info) Hashtbl.t;
  ck_consts : (string, string) Hashtbl.t;
  ck_const_vals : (string, Z.t) Hashtbl.t;
  (* (sub, param) -> default expression for parameters declared
     with [:= expr] (R2 P1-9). *)
  ck_param_defaults : (string, expr) Hashtbl.t;
  mutable ck_diags : D.t list;
}

let diag t code msg sp =
  t.ck_diags <-
    D.error ~code ~message:msg ~primary:sp ~origin:D.Typing ~language_id:"spada" () :: t.ck_diags

(* Wave P1: diagnostic with optional [~help] / [~related]. *)
let diag_ex ?help ?related t code msg sp =
  t.ck_diags <-
    D.error ~code ~message:msg ~primary:sp ?help ?related ~origin:D.Typing
      ~language_id:"spada" () :: t.ck_diags

let suggest = Cabol_backend.Diagnostic_suggest.format_unknown
let did_you_mean = Cabol_backend.Diagnostic_suggest.did_you_mean

(* Wave P1: user-cased type name for messages (e.g. [Pub_Key_Hash],
    never the lowercased internal [pub_key_hash]). *)
let display_ty t ln =
  match Hashtbl.find_opt t.ck_types ln with Some i -> i.ti_name | None -> ln

(* Wave P1: the closed aspect vocabulary. Unknown aspects (e.g. a
    misspelled [Pere]) are refused, never silently ignored. *)
let known_aspect_names =
  [ "Pre"; "Post"; "Ghost"; "Contract_Cases"; "Global"; "Depends";
    "Validator_Entry"; "Plutus_Tag"; "Plutus_Arity"; "Static_Predicate";
    "Static_Precondition"; "Dynamic_Predicate"; "Dynamic_Precondition";
    "Type_Invariant"; "Invariant" ]

let check_unknown_aspects t aspects =
  List.iter (fun (a : aspect) ->
    if not (List.exists (fun k -> lower k = a.asp_name_lower) known_aspect_names) then
      let msg, help = suggest ~kind:"aspect" ~name:a.asp_name known_aspect_names in
      let help = match help with Some h -> Some h
        | None -> Some (Printf.sprintf "%s is not a known aspect; known aspects: %s"
                          a.asp_name (String.concat ", " known_aspect_names)) in
      diag_ex t "SPADA-E-ASPECT" msg a.asp_span ?help) aspects

let find_type t ln = Hashtbl.find_opt t.ck_types ln
let type_exists t ln = Hashtbl.mem t.ck_types ln

let param_default t sub_ln param_ln =
  Hashtbl.find_opt t.ck_param_defaults (sub_ln ^ "$" ^ param_ln)

let valid_hex_chars s =
  let ishex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
    || c = '_'
  in
  String.for_all ishex s

let rec base_chain t ln =
  match find_type t ln with
  | None -> []
  | Some i ->
      (match i.ti_base_lower with
       | None -> [ ln ]
       | Some b -> ln :: base_chain t b)

let int_like t ln =
  let rec go seen ln =
    if List.mem ln seen then false
    else
      match find_type t ln with
      | None -> false
      | Some i ->
          let w = i.ti_wire in
          w = IR.TInt || w = IR.TPosixTime
          || (match i.ti_base_lower with Some b -> go (ln :: seen) b | None -> false)
  in
  go [] ln

let is_literal_int = function
  | { e_node = E_int _; _ } -> true
  | { e_node = E_unary ("-", inner); _ } -> (match inner.e_node with E_int _ -> true | _ -> false)
  | _ -> false

let is_hex_expr e =
  match e.e_node with
  | E_apply ({ e_node = E_name n; _ }, [ a ]) ->
      lower n = "hex" && (match a.arg_expr.e_node with E_str _ -> true | _ -> false)
  | _ -> false

let hex_bytes e =
  match e.e_node with
  | E_apply (_, [ a ]) ->
      (match a.arg_expr.e_node with
       | E_str s -> if String.length s mod 2 = 0 then Some (String.length s / 2) else None
       | _ -> None)
  | _ -> None

let eval_int t e =
  let rec go = function
    | { e_node = E_int z; _ } -> Some z
    | { e_node = E_unary ("-", x); _ } -> Option.map Z.neg (go x)
    | { e_node = E_unary ("+", x); _ } -> go x
    | { e_node = E_binary ("+", a, b); _ } ->
        (match go a, go b with Some x, Some y -> Some (Z.add x y) | _ -> None)
    | { e_node = E_binary ("-", a, b); _ } ->
        (match go a, go b with Some x, Some y -> Some (Z.sub x y) | _ -> None)
    | { e_node = E_binary ("*", a, b); _ } ->
        (match go a, go b with Some x, Some y -> Some (Z.mul x y) | _ -> None)
    | { e_node = E_name n; _ } ->
        Hashtbl.find_opt t.ck_const_vals (lower n)
    | { e_node = E_attr { at_base; at_attr; _ }; _ } ->
        (match at_base.e_node, lower at_attr with
         | E_name n, ("first" | "min") ->
             (match find_type t (lower n) with
              | Some i when i.ti_kind = Enum ->
                  (match i.ti_enum_lits with
                   | [] -> None
                   | (_, _, tg) :: _ -> Some (Z.of_int tg))
              | Some i when i.ti_kind = Array_ty -> i.ti_index_lo
              | Some i -> i.ti_lo
              | None -> None)
         | E_name n, ("last" | "max") ->
             (match find_type t (lower n) with
              | Some i when i.ti_kind = Enum ->
                  (match i.ti_enum_lits with
                   | [] -> None
                   | lits ->
                       let (_, _, tg) = List.nth lits (List.length lits - 1) in
                       Some (Z.of_int tg))
              | Some i when i.ti_kind = Array_ty -> i.ti_index_hi
              | Some i -> i.ti_hi
              | None -> None)
         | _ -> None)
    | _ -> None
  in
  go e

let aspect_list name_lower aspects =
  List.filter (fun a -> a.asp_name_lower = name_lower) aspects

let aspect_expr aspects name_lower =
  match aspect_list name_lower aspects with
  | a :: _ -> Some a.asp_value
  | [] -> None

let type_of_aspect_value = function A_expr e -> Some e | _ -> None

let aspect_int_value = function
  | A_expr ({ e_node = E_int z; _ } as e) -> ignore e; Some z
  | A_expr { e_node = E_unary ("-", { e_node = E_int z; _ }); _ } -> Some (Z.neg z)
  | _ -> None

let aspect_is_true = function
  | A_expr { e_node = E_name n; _ } -> lower n = "true"
  | A_none -> true
  | _ -> false

let purpose_of_name = function
  | "spending" -> Some Cabol_kernel.Script_context.Spending
  | "minting" -> Some Cabol_kernel.Script_context.Minting
  | "rewarding" -> Some Cabol_kernel.Script_context.Rewarding
  | "certifying" -> Some Cabol_kernel.Script_context.Certifying
  | "voting" -> Some Cabol_kernel.Script_context.Voting
  | "proposing" -> Some Cabol_kernel.Script_context.Proposing
  | _ -> None

type env = { vars : (string, var_info) Hashtbl.t }

let new_env () = { vars = Hashtbl.create 16 }

type ctx = {
  c_sub : sub_info option;
  c_in_contract : bool;
}

let unknown_ty = "unknown"

let rec compatible t ~expected ~source ~expr:_expr e =
  if expected = source || expected = unknown_ty || source = unknown_ty then true
  else if is_hex_expr e then
    if expected = "asset_name" then
      (match hex_bytes e with Some got -> got <= 32 | None -> false)
    else
      (match hash_len expected, hex_bytes e with
       | Some want, Some got -> want = got
       | None, _ -> expected = "byte_array"
       | _, None -> false)
  else if is_literal_int e then int_like t expected
  else if (match e.e_node with E_str _ -> true | _ -> false) then expected = "byte_array"
  else if source = "opaque_data" then
    (* Datum-rooted conversion: any decodable target kind is
       accepted in the checker; lowering decodes and bounds it. *)
    (match find_type t expected with
     | Some ei ->
         (match ei.ti_kind with
          | Record | Discriminated | Enum | Array_ty | Scalar -> true)
     | None -> false)
  else if (match e.e_node with E_aggregate _ -> true | _ -> false) then
    (* Constrained-array aggregate (R2 P1-12): [source] is
       [list_of_<elem>] from [type_expr]; the element type must match
       the array element type and the count must fit the index range. *)
    (match find_type t expected, e.e_node, source with
     | Some ei, E_aggregate args, src when ei.ti_kind = Array_ty ->
         let src_elem =
           if String.length src >= 8 && String.sub src 0 8 = "list_of_"
           then Some (String.sub src 8 (String.length src - 8)) else None
         in
         let elem_ok =
           match ei.ti_elem_lower, src_elem with
           | Some eln, Some seln -> eln = seln || exact_pair t eln seln
           | Some eln, None -> eln = "integer" && List.for_all (fun a -> is_literal_int a.arg_expr) args
           | None, _ -> false
         in
         let len_ok =
           match ei.ti_index_lo, ei.ti_index_hi with
           | Some lo, Some hi ->
               Z.equal (Z.of_int (List.length args)) (Z.add (Z.sub hi lo) Z.one)
           | _ -> true
         in
         elem_ok && len_ok
     | _ -> false)
  else (
    match find_type t expected, find_type t source with
    | Some ei, Some si ->
        if ei.ti_kind = Enum then
          (match e.e_node with
           | E_name n -> List.exists (fun (ln, _, _) -> ln = lower n) ei.ti_enum_lits
           | _ -> false)
        else if List.mem expected (base_chain t source) then si.ti_derived = false
        else false
    | _ -> false)

and compat_pair t a b ea eb =
  let bytes_like = function
    | "byte_array" | "pub_key_hash" | "script_hash" | "policy_id" | "asset_name" | "tx_id" -> true
    | _ -> false
  in
  (is_hex_expr ea && bytes_like b)
  || (is_hex_expr eb && bytes_like a)
  || (compatible t ~expected:a ~source:b ~expr:eb eb
      && compatible t ~expected:b ~source:a ~expr:ea ea)
  || (exact_pair t a b)

and exact_pair t a b =
  a = b || List.mem a (base_chain t b) || List.mem b (base_chain t a)

let check_range_literal t expected e sp =
  match eval_int t e, find_type t expected with
  | Some v, Some i ->
      (match i.ti_lo with Some lo when Z.compare v lo < 0 ->
         diag t "SPADA-E-RANGE" (Printf.sprintf "literal %s is below the range of %s" (Z.to_string v) i.ti_name) sp
       | _ -> ());
      (match i.ti_hi with Some hi when Z.compare v hi > 0 ->
         diag t "SPADA-E-RANGE" (Printf.sprintf "literal %s is above the range of %s" (Z.to_string v) i.ti_name) sp
       | _ -> ())
  | _ -> ()

(* ---------- type declaration building ---------- *)

let flatten_fields t fields =
  List.concat_map
    (fun f ->
      let ty_ln = lower f.f_ty.tn_name in
      if not (type_exists t ty_ln) then
        diag t "SPADA-E-UNKNOWN-TY"
          (Printf.sprintf "unknown type %s" f.f_ty.tn_name) f.f_ty.tn_span;
      List.map (fun n ->
        match f.f_default with
        | Some d -> field_d n ty_ln d
        | None -> field n ty_ln) f.f_names)
    fields

let wire_of t ln =
  match find_type t ln with Some i -> i.ti_wire | None -> IR.TOpaqueData

let build_type_decl t enum_use (td : decl) =
  match td with
  | Type_decl { t_name; t_def; t_aspects; t_span; t_disc = _ } ->
      check_unknown_aspects t t_aspects;
      let ln = lower t_name in
      if type_exists t ln then
        diag t "SPADA-E-DUP" (Printf.sprintf "duplicate type %s" t_name) t_span
      else (
        let tag_aspect = aspect_expr t_aspects "plutus_tag" in
        let constr_tag =
          match tag_aspect with
          | Some v -> (match aspect_int_value v with Some z -> Z.to_int z | None -> 0)
          | None -> 0
        in
        let open_arity =
          match aspect_expr t_aspects "plutus_arity" with
          | Some (A_expr { e_node = E_name n; _ }) -> lower n = "open"
          | _ -> false
        in
        let info =
          match t_def with
          | Range_def { lo; hi } ->
              let lov = eval_int t lo and hiv = eval_int t hi in
              (match lov, hiv with
               | Some l, Some h when Z.compare l h > 0 ->
                   diag t "SPADA-E-RANGE" "empty range in type declaration" t_span
               | _ -> ());
              { (mk_info ~name:t_name ~kind:Scalar ~wire:IR.TInt ~base:(Some "integer")
                  ~lo:lov ~hi:hiv) with ti_derived = false }
          | Enum_def lits ->
              let use_map =
                match Hashtbl.find_opt enum_use ln with Some m -> m | None -> []
              in
              let indexed = List.mapi (fun i n -> (lower n, n, i)) lits in
              let with_tags =
                List.map
                  (fun (ll, orig, idx) ->
                    let tag =
                      match List.find_opt (fun (u, _) -> u = ll) use_map with
                      | Some (_, z) -> Z.to_int z
                      | None -> idx
                    in
                    (ll, orig, tag))
                  indexed
              in
              let arms =
                List.map
                  (fun (_, orig, tag) ->
                    { IR.arm_tag = tag; IR.arm_name = orig; IR.arm_fields = [] })
                  with_tags
              in
              { (mk_info ~name:t_name ~kind:Enum
                  ~wire:(IR.TVariant { name = t_name; arms })
                  ~base:None ~lo:None ~hi:None) with
                ti_enum_lits = with_tags }
          | Record_def { fields; _ } ->
              let fs = flatten_fields t fields in
              (let seen = Hashtbl.create 8 in
               List.iter
                 (fun f ->
                   if Hashtbl.mem seen f.fi_lower then
                     diag t "SPADA-E-DUP"
                       (Printf.sprintf "duplicate field %s in %s" f.fi_name t_name) t_span
                   else Hashtbl.add seen f.fi_lower ())
                 fs);
              let wf = List.map (fun f -> (f.fi_name, wire_of t f.fi_ty_lower)) fs in
              { (mk_info ~name:t_name ~kind:Record
                  ~wire:(IR.TRecord { name = t_name; constr_tag;
                                      arity = (if open_arity then IR.Open_arity else IR.Exact_arity);
                                      fields = wf })
                  ~base:None ~lo:None ~hi:None) with
                ti_fields = fs }
          | Discriminated_def { disc_name; disc_ty; disc_span; common_fields; arms } ->
              if open_arity then
                diag t "SPADA-E-OPEN-VARIANT"
                  "Plutus_Arity => Open is refused on discriminated records (TVariant is exact-arity)"
                  t_span;
              let disc_ln = lower disc_ty.tn_name in
              let common = flatten_fields t common_fields in
              let disc_info = find_type t disc_ln in
              (match disc_info with
               | Some di when di.ti_kind = Enum -> ()
               | _ ->
                   diag t "SPADA-E-TYPE"
                     (Printf.sprintf "discriminant type %s is not an enumeration" disc_ty.tn_name)
                     disc_span);
              let enum_lits =
                (match disc_info with Some di -> di.ti_enum_lits | None -> [])
              in
              let built_arms =
                List.concat_map
                  (fun a ->
                    if a.va_is_others then (
                      diag t "SPADA-E-OTHERS-VARIANT"
                        "when others is refused inside a variant record" a.va_span;
                      [])
                    else
                      List.concat_map
                        (fun choice ->
                          let cl = lower choice in
                          match List.find_opt (fun (ll, _, _) -> ll = cl) enum_lits with
                          | None ->
                              diag t "SPADA-E-TYPE"
                                (Printf.sprintf "choice %s is not a literal of %s" choice disc_ty.tn_name)
                                a.va_span;
                              []
                          | Some (_, _, tg) ->
                              let specific = flatten_fields t a.va_fields in
                              [ { ai_name = choice; ai_lower = cl; ai_tag = tg;
                                  ai_fields = common @ specific } ])
                        a.va_choices)
                  arms
              in
              let wire_arms =
                List.map
                  (fun a ->
                    { IR.arm_tag = a.ai_tag; IR.arm_name = a.ai_name;
                      IR.arm_fields =
                        List.map (fun f -> (f.fi_name, wire_of t f.fi_ty_lower)) a.ai_fields })
                  built_arms
              in
              { (mk_info ~name:t_name ~kind:Discriminated
                  ~wire:(IR.TVariant { name = t_name; arms = wire_arms })
                  ~base:None ~lo:None ~hi:None) with
                ti_disc = Some (lower disc_name, disc_ln);
                ti_common = common; ti_arms = built_arms;
                ti_fields = common }
          | Derived_def { base; lo; hi } ->
              let bln = lower base.tn_name in
              (match find_type t bln with
               | None ->
                   diag t "SPADA-E-UNKNOWN-TY"
                     (Printf.sprintf "unknown base type %s" base.tn_name) base.tn_span
               | Some _ -> ());
              let bi = find_type t bln in
              { (mk_info ~name:t_name ~kind:Scalar
                  ~wire:(match bi with Some i -> i.ti_wire | None -> IR.TInt)
                  ~base:(Some bln)
                  ~lo:(match lo with Some e -> eval_int t e | None -> (match bi with Some i -> i.ti_lo | None -> None))
                  ~hi:(match hi with Some e -> eval_int t e | None -> (match bi with Some i -> i.ti_hi | None -> None))) with
                ti_derived = true }
          | Array_def { index_ty; index_lo; index_hi; elem_ty } ->
              let iln = lower index_ty.tn_name and eln = lower elem_ty.tn_name in
              let (idx_base_lo, idx_base_hi) =
                match find_type t iln with
                | Some ii -> (ii.ti_lo, ii.ti_hi)
                | None -> (None, None)
              in
              let ilo =
                match index_lo with
                | Some e -> eval_int t e
                | None -> idx_base_lo
              in
              let ihi =
                match index_hi with
                | Some e -> eval_int t e
                | None -> idx_base_hi
              in
              { (mk_info ~name:t_name ~kind:Array_ty
                  ~wire:(IR.TList (wire_of t eln))
                  ~base:(Some iln) ~lo:None ~hi:None) with
                ti_elem_lower = Some eln;
                ti_index_lo = ilo;
                ti_index_hi = ihi }
        in
        Hashtbl.replace t.ck_types ln info)
  | Subtype_decl { s_name; s_base; s_range; s_span; s_aspects } ->
      check_unknown_aspects t s_aspects;
      let ln = lower s_name in
      let bln = lower s_base.tn_name in
      if type_exists t ln then
        diag t "SPADA-E-DUP" (Printf.sprintf "duplicate subtype %s" s_name) s_span
      else (
        match find_type t bln with
        | None ->
            diag t "SPADA-E-UNKNOWN-TY"
              (Printf.sprintf "unknown base type %s" s_base.tn_name) s_base.tn_span
        | Some bi ->
            let lo, hi =
              match s_range with
              | Some (l, h) -> (eval_int t l, eval_int t h)
              | None -> (bi.ti_lo, bi.ti_hi)
            in
            Hashtbl.replace t.ck_types ln
              { bi with ti_name = s_name; ti_lower = ln; ti_base_lower = Some bln;
                        ti_lo = lo; ti_hi = hi; ti_derived = false })
  | _ -> ()

(* ---------- expression typing ---------- *)

let rec type_expr t env ctx e : string =
  let sp = e.e_span in
  match e.e_node with
  | E_int _ -> "integer"
  | E_str _ -> "byte_array"
  | E_hex _ -> "byte_array"
  | E_name n ->
      let ln = lower n in
      (match Hashtbl.find_opt env.vars ln with
       | Some v -> v.v_ty
       | None ->
           (match Hashtbl.find_opt t.ck_consts ln with
            | Some ty -> ty
            | None ->
                if ln = "true" || ln = "false" then "boolean"
                else if is_atom ln && not (List.exists (fun (a, _, _) -> a = ln) ledger_atoms)
                then (match atom_type_lower ln with Some ty -> ty | None -> unknown_ty)
                else if List.exists (fun (a, _, _) -> a = ln) ledger_atoms then
                  (match atom_type_lower ln with Some elem -> "list_of_" ^ elem | None -> unknown_ty)
                else (
                  let enum_matches =
                    Hashtbl.fold
                      (fun tl ti acc ->
                        if List.exists (fun (ll, _, _) -> ll = ln) ti.ti_enum_lits then tl :: acc
                        else acc)
                      t.ck_types []
                  in
                  (match enum_matches with
                   | [] ->
                       if Hashtbl.mem t.ck_subs ln then
                         (diag t "SPADA-E-TYPE"
                            (Printf.sprintf "subprogram %s used as a value" n) sp;
                          unknown_ty)
                       else if type_exists t ln then (
                         diag t "SPADA-E-TYPE"
                           (Printf.sprintf "type %s used as a value" n) sp;
                         unknown_ty)
                       else (
                         let known = Hashtbl.fold (fun k _ acc -> k :: acc) env.vars []
                           @ Hashtbl.fold (fun k _ acc -> k :: acc) t.ck_subs [] in
                         let msg, help = suggest ~kind:"name" ~name:n known in
                         diag_ex t "SPADA-E-NAME" msg sp ?help;
                         unknown_ty)
                   | tl :: _ -> tl))))
  | E_field (base, fname, fsp) ->
      let bty = type_expr t env ctx base in
      let fl = lower fname in
      (match find_type t bty with
       | Some i when i.ti_kind = Record ->
           (match List.find_opt (fun f -> f.fi_lower = fl) i.ti_fields with
            | Some f -> f.fi_ty_lower
            | None ->
                let msg, help = suggest ~kind:"field" ~name:fname
                  (List.map (fun f -> f.fi_name) i.ti_fields) in
                diag_ex t "SPADA-E-FIELD"
                  (Printf.sprintf "%s: %s" i.ti_name msg) fsp ?help;
                unknown_ty)
       | Some i when i.ti_kind = Discriminated ->
           (match i.ti_disc with
            | Some (dn, dty) when dn = fl -> dty
            | _ ->
                let all_fields =
                  List.concat (i.ti_common :: List.map (fun a -> a.ai_fields) i.ti_arms)
                in
                (match List.find_opt (fun f -> f.fi_lower = fl) all_fields with
                 | Some f -> f.fi_ty_lower
                 | None ->
                     diag t "SPADA-E-FIELD"
                       (Printf.sprintf "%s has no field %s" i.ti_name fname) fsp;
                     unknown_ty))
       | _ ->
           diag t "SPADA-E-FIELD"
             (Printf.sprintf "field access .%s on %s" fname bty) fsp;
           unknown_ty)
  | E_attr { at_base; at_attr; at_span } ->
      let la = lower at_attr in
      if la = "old" then (
        if not ctx.c_in_contract then
          diag t "SPADA-E-OLD" "'Old may only appear in contracts" at_span;
        (match at_base.e_node with
         | E_name n ->
             let ln = lower n in
             if ln = "result" then
               diag t "SPADA-E-OLD-RESULT"
                 "Result'Old is invalid; use Fn'Result in Post and Param'Old for parameters" at_span
             else
               (match ctx.c_sub with
                | Some si when List.exists (fun (pn, _, _) -> lower pn = ln) si.si_params -> ()
                | _ ->
                    diag t "SPADA-E-OLD"
                      "'Old needs a parameter (Param'Old or Param.Field'Old)" at_span)
         | E_field ({ e_node = E_name _; _ }, _, _) -> ()
         | _ ->
             diag t "SPADA-E-OLD"
               "'Old is restricted to Param'Old and Param.Field'Old" at_span);
        type_expr t env ctx at_base)
      else if la = "result" then (
        (match at_base.e_node with
         | E_name n ->
             (match ctx.c_sub with
              | Some si when si.si_lower = lower n && si.si_kind = `Function -> ()
              | _ ->
                  diag t "SPADA-E-RESULT"
                    (Printf.sprintf "%s'Result is only valid in %s's own contracts" n n) at_span)
         | _ ->
             diag t "SPADA-E-RESULT" "'Result needs a function name" at_span);
        (match ctx.c_sub with Some si -> Option.value si.si_return ~default:unknown_ty | None -> unknown_ty))
      else if la = "first" || la = "last" || la = "min" || la = "max" then (
        match at_base.e_node with
        | E_name n when type_exists t (lower n) ->
            let ln = lower n in
            (match find_type t ln with
             | Some i when i.ti_kind = Array_ty ->
                 Option.value i.ti_base_lower ~default:"integer"
             | _ -> ln)
        | E_name n ->
            (match Hashtbl.find_opt env.vars (lower n) with
             | Some v ->
                 (match find_type t v.v_ty with
                  | Some i when i.ti_kind = Array_ty ->
                      Option.value i.ti_base_lower ~default:"integer"
                  | _ -> v.v_ty)
             | None -> ignore (type_expr t env ctx at_base); unknown_ty)
        | _ -> type_expr t env ctx at_base)
      else if la = "valid" then (ignore (type_expr t env ctx at_base); "boolean")
      else if la = "length" then (ignore (type_expr t env ctx at_base); "integer")
      else (
        diag t "SPADA-E-ATTR" (Printf.sprintf "unknown attribute '%s'" at_attr) at_span;
        unknown_ty)
  | E_unary (op, x) ->
      let xty = type_expr t env ctx x in
      if op = "not" then (
        if xty <> "boolean" && xty <> unknown_ty then
          diag t "SPADA-E-TYPE" "not needs a Boolean operand" sp;
        "boolean")
      else if op = "abs" || op = "-" || op = "+" then (
        if xty <> unknown_ty && not (int_like t xty) then
          diag t "SPADA-E-TYPE" (op ^ " needs an integer operand") sp;
        xty)
      else unknown_ty
  | E_binary (op, l, r) ->
      let lt = type_expr t env ctx l and rt = type_expr t env ctx r in
      (match op with
       | "and" | "or" | "xor" | "and then" | "or else" ->
           if (lt <> "boolean" && lt <> unknown_ty) || (rt <> "boolean" && rt <> unknown_ty) then
             diag t "SPADA-E-TYPE" "logical operands must be Boolean" sp;
           "boolean"
       | "&" -> "byte_array"
       | "+" | "-" ->
           if is_literal_int l then rt
           else if is_literal_int r then lt
           else if lt = rt && int_like t lt then lt
           else (
             diag t "SPADA-E-TYPE-MIX"
               (Printf.sprintf "cannot %s %s and %s: nominal types require explicit conversion"
                  (if op = "+" then "add" else "subtract")
                  lt rt) sp;
             lt)
       | "*" | "/" | "mod" | "rem" | "**" ->
           if (lt = unknown_ty || int_like t lt || is_literal_int l)
              && (rt = unknown_ty || int_like t rt || is_literal_int r)
           then (if is_literal_int l && not (is_literal_int r) then rt else lt)
           else (
             diag t "SPADA-E-TYPE" "arithmetic needs integer operands" sp;
             lt)
       | "<" | "<=" | ">" | ">=" | "=" | "/=" ->
           (* Type-aware enum literals (R2 P1-7): a literal operand
              resolves against the other operand's enumeration. *)
           let enum_lit_ok =
             let check_side e other_ty =
               match e.e_node, find_type t other_ty with
               | E_name n, Some i when i.ti_kind = Enum
                                    && not (Hashtbl.mem env.vars (lower n))
                                    && not (Hashtbl.mem t.ck_consts (lower n)) ->
                   Some (List.exists (fun (ll, _, _) -> ll = lower n) i.ti_enum_lits)
               | _ -> None
             in
             match check_side l rt, check_side r lt with
             | Some ok, _ -> ok
             | None, Some ok -> ok
             | None, None -> compat_pair t lt rt l r
           in
           if not enum_lit_ok then
             diag t "SPADA-E-TYPE-MIX"
               (Printf.sprintf "cannot compare %s with %s" lt rt) sp;
           "boolean"
       | _ -> unknown_ty)
  | E_membership { m_expr; m_choices; _ } ->
      let ety = type_expr t env ctx m_expr in
      List.iter
        (function
          | M_range (lo, hi) ->
              ignore (type_expr t env ctx lo);
              ignore (type_expr t env ctx hi)
          | M_expr c ->
              let cty = type_expr t env ctx c in
              if not (compat_pair t ety cty m_expr c) then
                diag t "SPADA-E-TYPE-MIX" "membership choice type mismatch" c.e_span)
        m_choices;
      "boolean"
  | E_if_expr (branches, els) ->
      List.iter
        (fun (c, _) -> check_bool t env ctx c) branches;
      let tys = List.map (fun (_, v) -> type_expr t env ctx v) branches @ [ type_expr t env ctx els ] in
      unify_tys t tys sp
  | E_case_expr { ce_scrut; ce_arms } ->
      let sty = type_expr t env ctx ce_scrut in
      List.iter
        (fun (chs, v, _) ->
          check_choices t sty chs;
          ignore (type_expr t env ctx v))
        ce_arms;
      (match ce_arms with
       | (_, v, _) :: _ -> type_expr t env ctx v
       | [] -> unknown_ty)
  | E_quant q -> type_quant t env ctx q
  | E_apply (prefix, args) -> type_apply t env ctx prefix args sp false
  | E_qualified_agg { q_ty; q_args } -> type_qualified_agg t env ctx q_ty q_args sp
  | E_aggregate args ->
      (match args with
       | [] -> unknown_ty
       | a :: _ ->
           let ty = type_expr t env ctx a.arg_expr in
           List.iter
             (fun a2 ->
               let ty2 = type_expr t env ctx a2.arg_expr in
               if not (compat_pair t ty ty2 a.arg_expr a2.arg_expr) then
                 diag t "SPADA-E-TYPE" "aggregate elements have differing types" a2.arg_span)
             args;
           (* An unqualified aggregate is a list value, not its first
              element (R2 P1-12); [compatible] matches it against a
              constrained array type by element type and length. *)
           "list_of_" ^ ty)

and check_bool t env ctx e =
  let ty = type_expr t env ctx e in
  if ty <> "boolean" && ty <> unknown_ty then
    diag t "SPADA-E-TYPE" "expected Boolean" e.e_span

and unify_tys t tys sp =
  let nonlit =
    List.filteri (fun i _ -> i < List.length tys) tys
  in
  ignore nonlit;
  match tys with
  | [] -> unknown_ty
  | first :: _ ->
      (* result is the first non-integer-literal type, i.e. itself; literals are integer *)
      if List.for_all (fun ty -> ty = first || ty = unknown_ty || exact_pair t first ty || first = "integer") tys
      then first
      else (
        diag t "SPADA-E-TYPE" "branch types differ" sp;
        first)

and check_choices t sty choices =
  List.iter
    (function
      | M_range (lo, hi) ->
          (match find_type t sty with
           | Some _ -> ignore (eval_int t lo); ignore (eval_int t hi)
           | None -> ())
      | M_expr e ->
          (match e.e_node with
           | E_name n ->
               (match find_type t sty with
                | Some i when i.ti_kind = Enum ->
                    if not (List.exists (fun (ll, _, _) -> ll = lower n) i.ti_enum_lits) then
                      diag t "SPADA-E-TYPE"
                        (Printf.sprintf "%s is not a literal of %s" n i.ti_name) e.e_span
                | _ -> ())
           | _ -> ()))
    choices

and type_quant t env ctx q =
  let saved = Hashtbl.copy env.vars in
  let var_ty =
    match q.q_range, q.q_coll with
    | Some (lo, hi), _ ->
        let lt = type_expr t env ctx lo and ht = type_expr t env ctx hi in
        if lt = ht then lt else "integer"
    | None, Some coll -> elem_ty_of t env ctx coll
    | None, None -> unknown_ty
  in
  Hashtbl.replace env.vars (lower q.q_var)
    { v_ty = var_ty; v_mutable = false; v_is_param = false; v_mode = None };
  check_bool t env ctx q.q_body;
  Hashtbl.clear env.vars;
  Hashtbl.iter (fun k v -> Hashtbl.add env.vars k v) saved;
  "boolean"

and elem_ty_of t env ctx coll =
  match coll.e_node with
  | E_name n when List.exists (fun (a, _, _) -> a = lower n) ledger_atoms ->
      (match atom_type_lower (lower n) with Some e -> e | None -> unknown_ty)
  | _ ->
      let ty = type_expr t env ctx coll in
      (match find_type t ty with
       | Some i -> Option.value i.ti_elem_lower ~default:unknown_ty
       | None -> unknown_ty)

and type_apply t env ctx prefix args sp stmt_call =
  let elem_index prefix_ty =
    match find_type t prefix_ty with
    | Some i when i.ti_kind = Array_ty -> Option.value i.ti_elem_lower ~default:unknown_ty
    | _ -> prefix_ty
  in
  let check_idx_bounds prefix_ty args =
    match find_type t prefix_ty with
    | Some i when i.ti_kind = Array_ty ->
        List.iter
          (fun a ->
            match eval_int t a.arg_expr with
            | Some v ->
                (match i.ti_index_lo with
                 | Some lo when Z.compare v lo < 0 ->
                     diag t "SPADA-E-RANGE"
                       (Printf.sprintf
                          "index %s is below the array range of %s"
                          (Z.to_string v) i.ti_name)
                       a.arg_span
                 | _ -> ());
                (match i.ti_index_hi with
                 | Some hi when Z.compare v hi > 0 ->
                     diag t "SPADA-E-RANGE"
                       (Printf.sprintf
                          "index %s is above the array range of %s"
                          (Z.to_string v) i.ti_name)
                       a.arg_span
                 | _ -> ())
            | None -> ())
          args
    | _ -> ()
  in
  match prefix.e_node with
  | E_name n ->
      let ln = lower n in
      if ln = "hex" then (
        (match args with
         | [ a ] ->
             (match a.arg_expr.e_node with
              | E_str s ->
                  if String.length s mod 2 <> 0 then
                    diag t "SPADA-E-HEX" "Hex literal has an odd number of digits" a.arg_span
                  else if not (valid_hex_chars s) then
                    diag t "SPADA-E-HEX"
                      (Printf.sprintf "Hex literal %S contains non-hexadecimal characters" s)
                      a.arg_span
              | _ -> diag t "SPADA-E-HEX" "Hex needs a string literal" a.arg_span)
         | _ -> diag t "SPADA-E-ARITY" "Hex takes one string argument" sp);
        "byte_array")
      else if type_exists t ln then (
        (* (1) type conversion *)
        (match args with
         | [ a ] when a.arg_name = None ->
             let aty = type_expr t env ctx a.arg_expr in
             let ok =
               aty = ln || aty = unknown_ty
               || (int_like t aty && int_like t ln)
               || (match find_type t aty, find_type t ln with
                   | Some ai, Some ti ->
                       ai.ti_wire = ti.ti_wire
                       && (ai.ti_wire = IR.TBytes || ai.ti_wire = IR.THash28 || ai.ti_wire = IR.THash32 || ai.ti_wire = IR.TAssetName)
                   | _ -> false)
               || compatible t ~expected:ln ~source:aty ~expr:a.arg_expr a.arg_expr
             in
             if not ok then
               diag t "SPADA-E-CONVERT"
                 (Printf.sprintf "cannot convert %s to %s" aty ln) sp
         | _ -> diag t "SPADA-E-CONVERT" "type conversion takes one argument" sp);
        ln)
      else if Hashtbl.mem t.ck_subs ln || Option.is_some (find_builtin ln) then (
        (* (2) subprogram call *)
        let sig_params, ret, ghost, kind =
          match Hashtbl.find_opt t.ck_subs ln with
          | Some si ->
              (List.map (fun (pn, pty, m) -> (pn, lower pn, pty, m)) si.si_params,
               si.si_return, si.si_ghost, si.si_kind)
          | None ->
              let b = Option.get (find_builtin ln) in
              (List.map (fun (pn, pty) -> (pn, lower pn, pty, In)) b.b_params,
               Some b.b_return, false, `Function)
        in
        if ghost && not ctx.c_in_contract then
          diag t "SPADA-E-GHOST-CALL"
            (Printf.sprintf "Ghost subprogram %s called in executable code" n) sp;
        check_actuals ~sub_ln:(lower n) t env ctx sig_params args sp;
        (match kind with
         | `Function -> Option.value ret ~default:unknown_ty
         | `Procedure ->
             if not stmt_call then
               diag t "SPADA-E-TYPE"
                 (Printf.sprintf "procedure %s used as a function" n) sp;
             unknown_ty))
      else (
        (* (3) array / collection indexing *)
        let pty =
          match Hashtbl.find_opt env.vars ln with
          | Some v -> v.v_ty
          | None ->
              (match Hashtbl.find_opt t.ck_consts ln with
               | Some ty -> ty
               | None ->
                   if List.exists (fun (a, _, _) -> a = ln) ledger_atoms then
                     (match atom_type_lower ln with Some e -> "list_of_" ^ e | None -> unknown_ty)
                   else unknown_ty)
        in
        let idx_ok = List.for_all (fun a -> ignore (type_expr t env ctx a.arg_expr); true) args in
        ignore idx_ok;
        check_idx_bounds pty args;
        (match pty with
         | p when String.length p >= 8 && String.sub p 0 8 = "list_of_" ->
             String.sub p 8 (String.length p - 8)
         | "byte_array" -> "integer"
         | _ ->
             let e2 = elem_index pty in
             if e2 = pty then (
               diag t "SPADA-E-APPLY"
                 (Printf.sprintf "%s is not a type, subprogram, or indexable collection" n) sp;
               unknown_ty)
             else e2))
  | _ ->
      (* indexed access on a compound prefix, e.g. F(X)(I) *)
      let pty = type_expr t env ctx prefix in
      List.iter (fun a -> ignore (type_expr t env ctx a.arg_expr)) args;
      check_idx_bounds pty args;
      (match pty with
       | p when String.length p >= 8 && String.sub p 0 8 = "list_of_" ->
           String.sub p 8 (String.length p - 8)
       | "byte_array" -> "integer"
       | _ ->
           let e2 = elem_index pty in
           if e2 = pty then (
             diag t "SPADA-E-APPLY" "prefix is not indexable" sp;
             unknown_ty)
           else e2)

and check_actuals ~sub_ln t env ctx sig_params args sp =
  let filled = Hashtbl.create 8 in
  let pos_index = ref 0 in
  List.iter
    (fun a ->
      let target =
        match a.arg_name with
        | Some nm ->
            let lnm = lower nm in
            (match List.find_opt (fun (_, pl, _, _) -> pl = lnm) sig_params with
             | Some prm -> Some prm
             | None ->
                 diag t "SPADA-E-NAME"
                   (Printf.sprintf "no parameter named %s" nm) a.arg_span;
                 None)
        | None ->
            let prm =
              List.nth_opt sig_params !pos_index
            in
            incr pos_index;
            prm
      in
      match target with
      | None -> ignore (type_expr t env ctx a.arg_expr)
      | Some (_, pl, pty, mode) ->
          if Hashtbl.mem filled pl then
            diag t "SPADA-E-DUP" "parameter supplied twice" a.arg_span
          else Hashtbl.add filled pl ();
          let aty = type_expr t env ctx a.arg_expr in
          if mode <> In then (
            (match a.arg_expr.e_node with
             | E_apply _ ->
                 diag t "SPADA-E-ALIAS-INDEX"
                   "indexed elements are refused as out/in out actuals" a.arg_expr.e_span
             | E_name _ | E_field _ -> ()
             | _ ->
                 diag t "SPADA-E-TYPE" "out/in out actual must be a variable" a.arg_expr.e_span));
          if not (compatible t ~expected:pty ~source:aty ~expr:a.arg_expr a.arg_expr) then
            diag t "SPADA-E-TYPE"
              (Printf.sprintf "actual type %s does not match parameter type %s" (display_ty t aty) (display_ty t pty)) a.arg_span
          else check_range_literal t pty a.arg_expr a.arg_span)
    args;
  List.iter
    (fun (_, pl, _, _) ->
      if not (Hashtbl.mem filled pl)
         && param_default t sub_ln pl = None then
        diag t "SPADA-E-ARITY"
          (Printf.sprintf "missing actual for parameter %s" pl) sp)
    sig_params

and type_qualified_agg t env ctx q_ty q_args sp =
  let ln = lower q_ty.tn_name in
  match find_type t ln with
  | None ->
      diag t "SPADA-E-UNKNOWN-TY" (Printf.sprintf "unknown type %s" q_ty.tn_name) sp;
      unknown_ty
  | Some i when i.ti_kind = Record ->
      let supplied = Hashtbl.create 8 in
      List.iteri
        (fun idx a ->
          let f =
            match a.arg_name with
            | Some nm -> List.find_opt (fun f -> f.fi_lower = lower nm) i.ti_fields
            | None -> List.nth_opt i.ti_fields idx
          in
          match f with
          | None ->
              diag t "SPADA-E-FIELD" "aggregate component does not match any field" a.arg_span;
              ignore (type_expr t env ctx a.arg_expr)
          | Some f ->
              if Hashtbl.mem supplied f.fi_lower then
                diag t "SPADA-E-DUP" "field supplied twice in aggregate" a.arg_span
              else Hashtbl.add supplied f.fi_lower ();
              let aty = type_expr t env ctx a.arg_expr in
              if not (compatible t ~expected:f.fi_ty_lower ~source:aty ~expr:a.arg_expr a.arg_expr) then
                diag t "SPADA-E-TYPE"
                  (Printf.sprintf "field %s expects %s, got %s" f.fi_name f.fi_ty_lower aty) a.arg_span)
        q_args;
      List.iter
        (fun f ->
          if not (Hashtbl.mem supplied f.fi_lower) && f.fi_default = None then
            diag t "SPADA-E-FIELD"
              (Printf.sprintf "aggregate is missing field %s" f.fi_name) sp)
        i.ti_fields;
      ln
  | Some i when i.ti_kind = Discriminated ->
      let disc_ln, disc_ty_ln =
        match i.ti_disc with Some x -> x | None -> ("", "")
      in
      let disc_arg =
        List.find_opt
          (fun a -> (match a.arg_name with Some nm -> lower nm = disc_ln | None -> false))
          q_args
      in
      let arm =
        match disc_arg with
        | None ->
            diag t "SPADA-E-FIELD"
              (Printf.sprintf "discriminated aggregate needs %s => <literal>" disc_ln) sp;
            None
        | Some da ->
            (match da.arg_expr.e_node with
             | E_name lit ->
                 (match List.find_opt (fun a -> a.ai_lower = lower lit) i.ti_arms with
                  | Some a -> Some a
                  | None ->
                      diag t "SPADA-E-TYPE"
                        (Printf.sprintf "%s is not a discriminant of %s" lit i.ti_name) da.arg_span;
                      None)
             | _ ->
                 diag t "SPADA-E-FIELD" "discriminant value must be an enumeration literal" da.arg_span;
                 None)
      in
      (match arm with
       | None -> List.iter (fun a -> ignore (type_expr t env ctx a.arg_expr)) q_args
       | Some a ->
           let required = a.ai_fields in
           let supplied = Hashtbl.create 8 in
           List.iter
             (fun arg ->
               match arg.arg_name with
               | Some nm when lower nm = disc_ln -> ()
               | Some nm ->
                   (match List.find_opt (fun f -> f.fi_lower = lower nm) required with
                    | None ->
                        diag t "SPADA-E-FIELD"
                          (Printf.sprintf "field %s is not in the chosen arm" nm) arg.arg_span;
                        ignore (type_expr t env ctx arg.arg_expr)
                    | Some f ->
                        if Hashtbl.mem supplied f.fi_lower then
                          diag t "SPADA-E-DUP" "field supplied twice" arg.arg_span
                        else Hashtbl.add supplied f.fi_lower ();
                        let aty = type_expr t env ctx arg.arg_expr in
                        if not (compatible t ~expected:f.fi_ty_lower ~source:aty ~expr:arg.arg_expr arg.arg_expr) then
                          diag t "SPADA-E-TYPE"
                            (Printf.sprintf "field %s expects %s, got %s" f.fi_name f.fi_ty_lower aty) arg.arg_span)
               | None ->
                   diag t "SPADA-E-FIELD"
                     "discriminated aggregates use named components" arg.arg_span;
                   ignore (type_expr t env ctx arg.arg_expr))
             q_args;
           List.iter
             (fun f ->
               if not (Hashtbl.mem supplied f.fi_lower) then
                 diag t "SPADA-E-FIELD"
                   (Printf.sprintf "aggregate is missing field %s" f.fi_name) sp)
             required);
      ignore disc_ty_ln;
      ln
  | Some i when i.ti_kind = Array_ty ->
      let eln = Option.value i.ti_elem_lower ~default:unknown_ty in
      List.iter
        (fun a ->
          let aty = type_expr t env ctx a.arg_expr in
          if not (compatible t ~expected:eln ~source:aty ~expr:a.arg_expr a.arg_expr) then
            diag t "SPADA-E-TYPE"
              (Printf.sprintf "array aggregate element %s does not match %s"
                 (display_ty t aty) (display_ty t eln)) a.arg_span)
        q_args;
      (match i.ti_index_lo, i.ti_index_hi with
       | Some lo, Some hi when
           not (Z.equal (Z.of_int (List.length q_args)) (Z.add (Z.sub hi lo) Z.one)) ->
           diag t "SPADA-E-TYPE"
             (Printf.sprintf "array aggregate has %d components but %s needs %s"
                (List.length q_args) i.ti_name
                (Z.to_string (Z.add (Z.sub hi lo) Z.one))) sp
       | _ -> ());
      ln
  | Some _ ->
      (match q_args with
       | [ a ] -> ignore (type_expr t env ctx a.arg_expr)
       | _ -> diag t "SPADA-E-TYPE" "qualified aggregate for scalar takes one component" sp);
      ln

(* ---------- statement checking ---------- *)

let rec check_stmts t env ctx stmts =
  List.iter (check_stmt t env ctx) stmts

and check_stmt t env ctx s =
  match s.s_node with
  | S_null -> ()
  | S_return None ->
      (match ctx.c_sub with
       | Some si when si.si_kind = `Function ->
           diag t "SPADA-E-TYPE" "function return needs a value" s.s_span
       | _ -> ())
  | S_return (Some e) ->
      (match ctx.c_sub with
       | Some si ->
           (match si.si_return with
            | Some rty ->
                let ety = type_expr t env ctx e in
                if not (compatible t ~expected:rty ~source:ety ~expr:e e) then
                  diag t "SPADA-E-TYPE"
                    (Printf.sprintf "return type %s does not match %s" (display_ty t ety) (display_ty t rty)) e.e_span
                else check_range_literal t rty e e.e_span
            | None ->
                if si.si_kind = `Procedure then
                  diag t "SPADA-E-TYPE" "procedure return takes no value" e.e_span)
       | None -> ignore (type_expr t env ctx e))
  | S_if { branches; else_body } ->
      List.iter
        (fun (c, b) ->
          check_bool t env ctx c;
          check_stmts t env ctx b)
        branches;
      (match else_body with Some b -> check_stmts t env ctx b | None -> ())
  | S_case { scrut; arms } ->
      let sty = type_expr t env ctx scrut in
      let has_others =
        List.exists
          (fun a -> List.exists (function C_others _ -> true | _ -> false) a.ca_choices)
          arms
      in
      let covered = Hashtbl.create 8 in
      List.iter
        (fun a ->
          List.iter
            (function
              | C_others _ -> ()
              | C_lit (n, nsp) ->
                  Hashtbl.add covered (lower n) ();
                  (match find_type t sty with
                   | Some i when i.ti_kind = Enum ->
                       if not (List.exists (fun (ll, _, _) -> ll = lower n) i.ti_enum_lits) then
                         diag t "SPADA-E-TYPE"
                           (Printf.sprintf "%s is not a literal of %s" n i.ti_name) nsp
                   | _ -> ())
              | C_range _ -> ())
            a.ca_choices;
          check_stmts t env ctx a.ca_body)
        arms;
      (match find_type t sty with
       | Some i when i.ti_kind = Enum && not has_others ->
           List.iter
             (fun (ll, orig, _) ->
               if not (Hashtbl.mem covered ll) then
                 diag t "SPADA-E-EXHAUST"
                   (Printf.sprintf "case on %s is missing choice %s" i.ti_name orig) s.s_span)
             i.ti_enum_lits
       | _ -> ())
  | S_for_range { var; lo; hi; body; _ } ->
      let lt = type_expr t env ctx lo and ht = type_expr t env ctx hi in
      let var_ty = if lt = ht && lt <> unknown_ty then lt else "integer" in
      with_var env var
        { v_ty = var_ty; v_mutable = false; v_is_param = false; v_mode = None }
        (fun () -> check_stmts t env ctx body)
  | S_for_of { var; coll; body; _ } ->
      let ety = elem_ty_of t env ctx coll in
      with_var env var
        { v_ty = ety; v_mutable = false; v_is_param = false; v_mode = None }
        (fun () -> check_stmts t env ctx body)
  | S_pragma (name, args, nsp) ->
      let cctx = { ctx with c_in_contract = true } in
      if lower name = "loop_invariant" then
        List.iter (check_bool t env cctx) args
      else begin
        (* Wave P1: refuse unsupported pragmas (e.g. [Loop_Variant])
           instead of silently ignoring them. *)
        let suggestion = did_you_mean ~case_insensitive:true name [ "Loop_Invariant" ] in
        let msg, help =
          match suggestion with
          | Some s -> (Printf.sprintf "unsupported pragma %s; did you mean '%s'?" name s,
                       Some "the only supported pragma is Loop_Invariant")
          | None -> (Printf.sprintf "unsupported pragma %s" name,
                     Some "the only supported pragma is Loop_Invariant (pragma Loop_Invariant (expr);)")
        in
        diag_ex t "SPADA-E-PRAGMA" msg nsp ?help;
        List.iter (fun a -> ignore (type_expr t env cctx a)) args
      end
  | S_assign { target; value } -> check_assign t env ctx target value s.s_span
  | S_call e ->
      (match e.e_node with
       | E_apply _ -> ignore (type_apply t env ctx (match e.e_node with E_apply (p, _) -> p | _ -> e)
                                (match e.e_node with E_apply (_, a) -> a | _ -> []) e.e_span true)
       | _ ->
           diag t "SPADA-E-TYPE" "statement is not a call" e.e_span)

and with_var env name info f =
  let ln = lower name in
  let saved = Hashtbl.find_opt env.vars ln in
  Hashtbl.replace env.vars ln info;
  Fun.protect ~finally:(fun () ->
    match saved with
    | Some v -> Hashtbl.replace env.vars ln v
    | None -> Hashtbl.remove env.vars ln) f

and check_assign t env ctx target value sp =
  let vty = type_expr t env ctx value in
  match target.e_node with
  | E_apply _ ->
      diag t "SPADA-E-REFUSE"
        "indexed assignment A(I) := E is refused; assign a whole variable or record field" sp
  | E_name n ->
      let ln = lower n in
      (match Hashtbl.find_opt env.vars ln with
       | Some v ->
           if not v.v_mutable then
             diag t "SPADA-E-ASSIGN"
               (Printf.sprintf "cannot assign to %s (in parameter, constant, or loop variable)" n) sp;
           if not (compatible t ~expected:v.v_ty ~source:vty ~expr:value value) then
             diag t "SPADA-E-TYPE"
               (Printf.sprintf "assignment type %s does not match %s" (display_ty t vty) (display_ty t v.v_ty)) sp
           else check_range_literal t v.v_ty value sp
       | None ->
           if Hashtbl.mem t.ck_consts ln then
             diag t "SPADA-E-ASSIGN" (Printf.sprintf "cannot assign to constant %s" n) sp
           else
            let known = Hashtbl.fold (fun k _ acc -> k :: acc) env.vars [] in
            let msg, help = suggest ~kind:"assignment target" ~name:n known in
            diag_ex t "SPADA-E-NAME" msg sp ?help)
  | E_field ({ e_node = E_name bn; _ }, fname, fsp) ->
      let bln = lower bn in
      (match Hashtbl.find_opt env.vars bln with
       | None ->
           diag t "SPADA-E-NAME" (Printf.sprintf "unknown %s" bn) sp;
           ignore (type_expr t env ctx target)
       | Some bv ->
           if not bv.v_mutable then
             diag t "SPADA-E-ASSIGN"
               (Printf.sprintf "cannot assign through in parameter %s" bn) sp;
           (match find_type t bv.v_ty with
            | Some i when i.ti_kind = Record ->
                (match List.find_opt (fun f -> f.fi_lower = lower fname) i.ti_fields with
                 | Some f ->
                     if not (compatible t ~expected:f.fi_ty_lower ~source:vty ~expr:value value) then
                       diag t "SPADA-E-TYPE"
                         (Printf.sprintf "field %s expects %s, got %s" fname (display_ty t f.fi_ty_lower) (display_ty t vty)) sp
                     else check_range_literal t f.fi_ty_lower value sp
                 | None ->
                     diag t "SPADA-E-FIELD"
                       (Printf.sprintf "%s has no field %s" i.ti_name fname) fsp)
            | Some i when i.ti_kind = Discriminated ->
                diag t "SPADA-E-REFUSE"
                  (Printf.sprintf
                     "assignment to field %s of variant %s is refused (discriminant/arm rebuild is not a lvalue)"
                     fname i.ti_name) sp
            | _ ->
                diag t "SPADA-E-TYPE" "field assignment needs a record variable" sp))
  | _ ->
      diag t "SPADA-E-REFUSE" "unsupported assignment target" sp

(* ---------- program assembly ---------- *)

let register_consts t env decls =
  List.iter
    (fun d ->
      match d with
      | Const_decl { c_names; c_ty; c_init; c_span = _ } ->
          let ctx0 = { c_sub = None; c_in_contract = true } in
          let ety = type_expr t env ctx0 c_init in
          let ty =
            match c_ty with
            | Some tn -> lower tn.tn_name
            | None -> if ety = "byte_array" && is_hex_expr c_init then ety else ety
          in
          (match c_ty with
           | Some _ ->
               if not (compatible t ~expected:ty ~source:ety ~expr:c_init c_init)
               then diag t "SPADA-E-TYPE"
                 (Printf.sprintf "constant type mismatch: expected %s, found %s"
                    ty (display_ty t ety)) c_init.e_span
               else check_range_literal t ty c_init c_init.e_span
           | None -> ());
          (* Hex constants take the declared hash type when given;
             validate length eagerly. *)
          (match c_ty, hex_bytes c_init with
           | Some tn, Some got ->
               (match hash_len (lower tn.tn_name) with
                | Some want when want <> got ->
                    diag t "SPADA-E-HEX"
                      (Printf.sprintf "%s needs %d bytes, Hex literal has %d"
                         tn.tn_name want got) c_init.e_span
                | _ -> ())
           | _ -> ());
          List.iter (fun n -> Hashtbl.replace t.ck_consts (lower n) ty) c_names;
          (match eval_int t c_init with
           | Some v ->
               List.iter
                 (fun n -> Hashtbl.replace t.ck_const_vals (lower n) v)
                 c_names
           | None -> ())
      | Var_decl { v_names; v_ty; v_init; _ } ->
          let ctx0 = { c_sub = None; c_in_contract = true } in
          (match v_init with
           | Some e ->
               let ety = type_expr t env ctx0 e in
               if not (compatible t ~expected:(lower v_ty.tn_name) ~source:ety ~expr:e e) then
                 diag t "SPADA-E-TYPE"
                   (Printf.sprintf "initializer type mismatch: expected %s, found %s"
                      v_ty.tn_name (display_ty t ety)) e.e_span
               else check_range_literal t (lower v_ty.tn_name) e e.e_span
           | None -> ());
          List.iter
            (fun n ->
              Hashtbl.replace env.vars (lower n)
                { v_ty = lower v_ty.tn_name; v_mutable = true; v_is_param = false;
                  v_mode = None })
            v_names
      | _ -> ())
    decls

let flatten_params sp =
  List.concat_map
    (fun p -> List.map (fun n -> (n, p.p_ty.tn_name, p.p_mode)) p.p_names)
    sp.sp_params

let aspect_names_value = function
  | A_list es -> List.filter_map (fun e -> match e.e_node with E_name n -> Some n | _ -> None) es
  | A_expr e -> (match e.e_node with E_name n -> [ n ] | _ -> [])
  | _ -> []

let check_contracts t env si =
  (* Wave P1: refuse unknown aspects at the aspect clause span. *)
  check_unknown_aspects t si.si_aspects;
  let ctx = { c_sub = Some si; c_in_contract = true } in
  let body_env = new_env () in
  Hashtbl.iter (fun k v -> Hashtbl.add body_env.vars k v) env.vars;
  List.iter
    (fun (pn, pty, m) ->
      Hashtbl.replace body_env.vars (lower pn)
        { v_ty = lower pty; v_mutable = (m <> In); v_is_param = true; v_mode = Some m })
    si.si_params;
  let check_bool_aspect name =
    match aspect_expr si.si_aspects name with
    | Some (A_expr e) -> check_bool t body_env ctx e
    | Some _ -> diag t "SPADA-E-CONTRACT" (name ^ " needs a Boolean expression") si.si_spec_span
    | None -> ()
  in
  check_bool_aspect "pre";
  check_bool_aspect "post";
  (match aspect_expr si.si_aspects "contract_cases" with
   | Some (A_named entries) ->
       List.iter
         (fun (_, v, esp) ->
           match v with
           | A_expr e -> check_bool t body_env ctx e
           | _ -> diag t "SPADA-E-CONTRACT" "Contract_Cases entries need Boolean expressions" esp)
         entries
   | Some _ -> diag t "SPADA-E-CONTRACT" "Contract_Cases needs named cases" si.si_spec_span
   | None -> ());
  (match aspect_expr si.si_aspects "global" with
   | Some (A_named cats) ->
       List.iter
         (fun (cat, v, esp) ->
           let lc = lower cat in
           if not (List.mem lc [ "input"; "output"; "in_out"; "inout" ]) then
             diag t "SPADA-E-GLOBAL" (Printf.sprintf "unknown Global category %s" cat) esp;
           List.iter
             (fun n ->
               if not (is_atom (lower n)) && not (Hashtbl.mem t.ck_consts (lower n)) then
                 diag t "SPADA-E-GLOBAL"
                   (Printf.sprintf "%s in Global is not a ledger state atom" n) esp)
             (aspect_names_value v))
         cats
   | Some _ -> diag t "SPADA-E-GLOBAL" "Global needs named categories" si.si_spec_span
   | None -> ());
  (match aspect_expr si.si_aspects "depends" with
   | Some (A_named entries) ->
       List.iter
         (fun (k, v, esp) ->
           let lk = lower k in
           let param_names = List.map (fun (pn, _, _) -> lower pn) si.si_params in
           let key_ok =
             lk = "null" || lk = "result"
             || (String.length lk > 7 && String.sub lk (String.length lk - 7) 7 = "'result")
             || List.mem lk param_names
           in
           if not key_ok then
             diag t "SPADA-E-DEPENDS"
               (Printf.sprintf "unknown Depends key %s" k) esp;
           List.iter
             (fun n ->
               let ln = lower n in
               if not (List.mem ln param_names || is_atom ln || Hashtbl.mem t.ck_consts ln) then
                 diag t "SPADA-E-DEPENDS"
                   (Printf.sprintf "%s in Depends is neither a parameter nor a ledger atom" n) esp)
             (aspect_names_value v))
         entries
   | Some _ -> diag t "SPADA-E-DEPENDS" "Depends needs named entries" si.si_spec_span
   | None -> ());
  (match aspect_expr si.si_aspects "validator_entry" with
   | Some (A_named entries) ->
       List.iter
         (fun (k, v, esp) ->
           if lower k = "purpose" then
             match v with
             | A_expr { e_node = E_name n; _ } ->
                 (match purpose_of_name (lower n) with
                  | None ->
                      let msg, help = suggest ~kind:"validator purpose" ~name:n
                        [ "Spending"; "Minting"; "Certifying"; "Rewarding"; "Voting"; "Proposing" ] in
                      diag_ex t "SPADA-E-PURPOSE" msg esp ?help
                  | Some purp ->
                      (* Wave P1: frontend purpose gate — a datum
                         parameter only exists under Spending; refuse
                         here so no raw backend purpose error leaks. *)
                      if purp <> Cabol_kernel.Script_context.Spending
                         && List.length si.si_params >= 2 then
                        diag t "SPADA-E-PURPOSE"
                          (Printf.sprintf
                             "datum parameter requires script purpose Spending, found %s"
                             (Cabol_kernel.Script_context.purpose_to_string purp))
                          esp)
             | _ -> diag t "SPADA-E-PURPOSE" "Validator_Entry Purpose needs a name" esp)
         entries
   | Some _ -> diag t "SPADA-E-PURPOSE" "Validator_Entry needs (Purpose => ...)" si.si_spec_span
   | None -> ())

let check_package pkg =
  let t =
    { ck_pkg = pkg; ck_types = Hashtbl.create 32; ck_subs = Hashtbl.create 16;
      ck_consts = Hashtbl.create 16; ck_const_vals = Hashtbl.create 16;
      ck_param_defaults = Hashtbl.create 16;
      ck_diags = [] }
  in
  List.iter (fun i -> Hashtbl.replace t.ck_types i.ti_lower i) (all_type_infos ());
  let enum_use = Hashtbl.create 8 in
  let all_decls = pkg.pkg_spec @ pkg.pkg_body_decls in
  List.iter
    (fun d ->
      match d with
      | Enum_use_decl { eu_ty; eu_map; _ } ->
          Hashtbl.replace enum_use (lower eu_ty.tn_name)
            (List.map (fun (_, ll, v, _) -> (ll, v)) eu_map)
      | _ -> ())
    all_decls;
  (* Pre-register constant values (in declaration order) so range and
     array bounds naming a constant resolve during type building. *)
  List.iter
    (fun d ->
      match d with
      | Const_decl { c_names; c_init; _ } ->
          (match eval_int t c_init with
           | Some v ->
               List.iter
                 (fun n -> Hashtbl.replace t.ck_const_vals (lower n) v)
                 c_names
           | None -> ())
      | _ -> ())
    all_decls;
  List.iter (build_type_decl t enum_use) all_decls;
  (* subprograms *)
  let sub_decls =
    List.filter_map
      (fun d -> match d with Subprogram s -> Some s | _ -> None)
      (all_decls @ List.map (fun s -> Subprogram s) pkg.pkg_body_subs)
  in
  List.iter
    (fun sp ->
      let ln = lower sp.sp_name in
      List.iter
        (fun prm ->
          List.iter (fun n ->
            match prm.p_default with
            | Some d ->
                Hashtbl.replace t.ck_param_defaults
                  (ln ^ "$" ^ lower n) d
            | None -> ()) prm.p_names)
        sp.sp_params;
      let params =
        List.map (fun (n, ty, m) -> (n, lower ty, m)) (flatten_params sp)
      in
      let ghost =
        match aspect_expr sp.sp_aspects "ghost" with
        | Some v -> aspect_is_true v
        | None -> false
      in
      let ret = Option.map (fun tn -> lower tn.tn_name) sp.sp_return in
      let existing = Hashtbl.find_opt t.ck_subs ln in
      let info =
        { si_name = sp.sp_name; si_lower = ln; si_kind = sp.sp_kind;
          si_params = params; si_return = ret; si_ghost = ghost;
          si_aspects = sp.sp_aspects;
          si_spec = (match existing with Some e -> (match e.si_spec with Some _ -> e.si_spec | None -> Some sp) | None -> if sp.sp_body = None then Some sp else None);
          si_body = (match existing with Some e -> (match e.si_body with Some _ -> e.si_body | None -> if sp.sp_body <> None then Some sp else None) | None -> if sp.sp_body <> None then Some sp else None);
          si_spec_span = sp.sp_span }
      in
      (* merge aspects of spec and body *)
      let merged_aspects =
        match existing with
        | Some e -> e.si_aspects @ sp.sp_aspects
        | None -> sp.sp_aspects
      in
      let ghost =
        match aspect_expr merged_aspects "ghost" with
        | Some v -> aspect_is_true v
        | None -> false
      in
      Hashtbl.replace t.ck_subs ln
        { info with si_aspects = merged_aspects; si_ghost = ghost })
    sub_decls;
  (* exactly one validator entry *)
  let entries =
    Hashtbl.fold
      (fun _ si acc -> acc + List.length (aspect_list "validator_entry" si.si_aspects))
      t.ck_subs 0
  in
  if entries > 1 then
    diag t "SPADA-E-PURPOSE" "at most one Validator_Entry is allowed" pkg.pkg_span;
  if entries = 0 && pkg.pkg_has_body then
    diag t "SPADA-E-PURPOSE" "no Validator_Entry found" pkg.pkg_span;
  (* constants (spec level) before subprogram bodies *)
  let genv = new_env () in
  register_consts t genv all_decls;
  (* Field defaults (R2 P1-5): validate against the field type. *)
  let validate_field_default f =
    match f.fi_default with
    | None -> ()
    | Some d ->
        let ctx0 = { c_sub = None; c_in_contract = true } in
        let dty = type_expr t genv ctx0 d in
        if not (compatible t ~expected:f.fi_ty_lower ~source:dty ~expr:d d)
        then diag t "SPADA-E-TYPE"
          (Printf.sprintf "default for field %s does not match %s"
             f.fi_name (display_ty t f.fi_ty_lower)) d.e_span
        else check_range_literal t f.fi_ty_lower d d.e_span
  in
  Hashtbl.iter (fun _ (i : Spada_prelude.type_info) ->
    List.iter validate_field_default i.ti_fields;
    List.iter validate_field_default i.ti_common;
    List.iter (fun a -> List.iter validate_field_default a.ai_fields) i.ti_arms)
    t.ck_types;
  (* Parameter defaults (R2 P1-9): validate in the callee env. *)
  Hashtbl.iter
    (fun _ si ->
      List.iter
        (fun (pn, pty, _) ->
          match param_default t si.si_lower (lower pn) with
          | None -> ()
          | Some d ->
              let env = new_env () in
              Hashtbl.iter (fun k v -> Hashtbl.add env.vars k v) genv.vars;
              List.iter
                (fun (pn2, pty2, m2) ->
                  Hashtbl.replace env.vars (lower pn2)
                    { v_ty = pty2; v_mutable = (m2 <> In);
                      v_is_param = true; v_mode = Some m2 })
                si.si_params;
              let ctx0 = { c_sub = Some si; c_in_contract = true } in
              let dty = type_expr t env ctx0 d in
              if not (compatible t ~expected:pty ~source:dty ~expr:d d)
              then diag t "SPADA-E-TYPE"
                (Printf.sprintf "default for parameter %s does not match %s"
                   pn (display_ty t pty)) d.e_span
              else check_range_literal t pty d d.e_span)
        si.si_params)
    t.ck_subs;
  Hashtbl.iter
    (fun _ si ->
      (match si.si_return with
       | Some r when not (type_exists t r) ->
           diag t "SPADA-E-UNKNOWN-TY" (Printf.sprintf "unknown return type %s" (display_ty t r)) si.si_spec_span
       | _ -> ());
      List.iter
        (fun (pn, pty, _) ->
          if not (type_exists t pty) then
            diag t "SPADA-E-UNKNOWN-TY"
              (Printf.sprintf "unknown type %s for parameter %s" (display_ty t pty) pn) si.si_spec_span)
        si.si_params;
      check_contracts t genv si;
      (match si.si_body with
       | None ->
           if si.si_spec <> None && not si.si_ghost then
             diag t "SPADA-E-TYPE"
               (Printf.sprintf "subprogram %s has no body" si.si_name) si.si_spec_span
       | Some body ->
           let env = new_env () in
           Hashtbl.iter (fun k v -> Hashtbl.add env.vars k v) genv.vars;
           List.iter
             (fun (pn, pty, m) ->
               Hashtbl.replace env.vars (lower pn)
                 { v_ty = pty; v_mutable = (m <> In); v_is_param = true; v_mode = Some m })
             si.si_params;
           register_consts t env body.sp_decls;
           let ctx = { c_sub = Some si; c_in_contract = false } in
           (match body.sp_body with Some stmts -> check_stmts t env ctx stmts | None -> ())))
    t.ck_subs;
  (List.rev t.ck_diags, t)

let check_source ~path source =
  match (try Ok (Spada_parse.parse_source ~path source) with
         | Refuse (code, sp, msg) ->
             Error
               [ D.error ~code ~message:msg ~primary:sp ~origin:D.Parser
                   ~language_id:"spada" () ]) with
  | Error ds -> (ds, None)
  | Ok pkg ->
      let ds, t = check_package pkg in
      (ds, Some t)

let wire_ty t name =
  match find_type t (lower name) with Some i -> Some i.ti_wire | None -> None



