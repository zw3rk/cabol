%{
(** PasCard Menhir grammar (PASC-0 progressive surface). *)

open Ast

type body_item =
  | Bind of string * expr
  | Stmt of stmt
  | Fun of fun_decl
  (** Block function declared in the body stream ([function]…[end-function]). *)

let rec assemble_body = function
  | [] -> failwith "PasCard parse: missing body"
  | Fun _ :: rest -> assemble_body rest (* skip — collected separately *)
  | [ Stmt s ] -> s
  | [ Bind (x, _) ] ->
      failwith
        (Printf.sprintf "PasCard parse: let %s = … needs a following body" x)
  | Bind (x, e) :: rest -> Let (x, e, assemble_body rest)
  | Stmt s :: rest -> Seq (s, assemble_body rest)

(** Split body stream into statement items and block [Fun] decls (doc order). *)
let partition_body_items (items : body_item list) :
    body_item list * fun_decl list =
  let rec go stmts funs = function
    | [] -> (List.rev stmts, List.rev funs)
    | Fun f :: rest -> go stmts (f :: funs) rest
    | item :: rest -> go (item :: stmts) funs rest
  in
  go [] [] items

let nest_case scrut arms otherwise =
  let rec nest = function
    | [] -> otherwise
    | (pat, body) :: rest -> If (Eq (scrut, pat), body, nest rest)
  in
  nest arms

type script_param = {
  sp_name : string;
      (** The name the source bound the ScriptContext parameter to. *)
  sp_typ : string;
      (** As written; must canonically be [ScriptContext]. *)
  sp_datum_record : string option;
      (** The [of <Record>] spending-datum record, when declared. *)
  sp_line : int;
}

type redeemer_decl =
  | R_legacy_tag of redeemer_tag
        (** [redeemer unit|true|false|<int>|opaque] — host fixture metadata,
            legal only outside the record surface. *)
  | R_ignore
        (** [redeemer _] — the explicit ignore marker. *)
  | R_bound of string * string
        (** [redeemer <name>: <element>] with the element word as written. *)

(** One [params] item: a bare context parameter ([ctx]), a typed datum
    binding ([Datum: VestingDatum]), or the script-argument record binding
    ([Context: ScriptContext of VestingDatum]). Both typed forms are
    surface-only — the compiled residual reads everything out of the one
    ScriptContext argument, so neither becomes a runtime parameter. *)
type param_spec =
  | Bare_param of string
  | Typed_datum of string * string
  | Script_param of script_param

type hdr =
  | HParams of param_spec list * int
      (** Params line items plus the line it was declared on — the typed
          datum binding is validated once all headers are known, and the
          diagnostic has to point back at the [params] line. *)
  | HPurpose of Cabol_kernel.Script_context.purpose
  | HPlutus of Ast.target_version * int
      (** [plutus v1|v2|v3] plus its line. *)
  | HRedeemer of redeemer_decl * int
  | HSchema of schema_decl
  | HType of type_decl
  | HBound of string * int
  (** PASC-4 static collection bound [bound name max_len]. *)
  (** Functions are body-stream only ([Fun] items) to avoid FUNCTION
      shift/reduce between headers and body. *)

(** The typed datum binding of the current program, once headers are known:
    parameter name, record type name, and the ordered [field:Type] layout.
    Set by [apply_headers]; consulted by datum-field [require] sites. *)
let current_datum : (string * string * (string * string) list) option ref =
  ref None

(** Decode element a datum field must carry for a require site to accept it.
    Mirrors [Cabol_backend.Residual_sc_fragment.datum_element]: bytes for
    PubKeyHash fields, int for PosixTime fields. *)
type datum_field_element = Datum_field_bytes | Datum_field_int

let datum_fail (line : int) (code : string) (msg : string) : 'a =
  failwith (Printf.sprintf "PasCard parse: %s: line %d: %s" code line msg)

(** Resolve [Datum.field] against the typed datum binding: the field must
    exist in the declared record and carry the element the require site
    needs. Returns the 0-based field index for the residual projection.
    [accepts] names the require form for the wrong-type diagnostic. *)
let datum_field_index ~(line : int) ~(datum : string) ~(field : string)
    ~(element : datum_field_element) ~(accepts : string) : int =
  let want =
    match element with
    | Datum_field_bytes -> "PubKeyHash"
    | Datum_field_int -> "PosixTime"
  in
  match !current_datum with
  | None ->
      datum_fail line "PASC-E2203"
        (Printf.sprintf
           "%s.%s needs a typed datum parameter: declare one with \
            'params %s: <Record>; …'"
           datum field datum)
  | Some (param, type_name, fields) ->
      if not (String.equal datum param) then
        datum_fail line "PASC-E2203"
          (Printf.sprintf "%S is not the datum parameter (declared as %S)"
             datum param)
      else
        let found =
          List.find_map
            (fun (index, (fname, ftyp)) ->
              if String.equal fname field then Some (index, ftyp) else None)
            (List.mapi (fun index pair -> (index, pair)) fields)
        in
        match found with
        | None ->
            datum_fail line "PASC-E2201"
              (Printf.sprintf
                 "record %s has no field %S (declared fields: %s)" type_name
                 field
                 (String.concat ", " (List.map fst fields)))
        | Some (index, ftyp) ->
            if String.equal ftyp want then index
            else
              datum_fail line "PASC-E2202"
                (Printf.sprintf
                   "field %s.%s has type %s, but %s reads a %s field"
                   type_name field ftyp accepts want)

let reject_duplicate_names ~(kind : string) (names : string list) : unit =
  let rec find seen = function
    | [] -> ()
    | name :: rest ->
        if List.exists (String.equal name) seen then
          failwith
            (Printf.sprintf
               "PasCard parse: PASC-E2102: duplicate %s %S" kind name)
        else find (name :: seen) rest
  in
  find [] names

(** WO 2026-08-20 — the script argument as a record. Plutus V3 passes the
    script one [ScriptContext] record; the record surface binds it by name
    ([params <Name>: ScriptContext of <Record>]), reaches the datum by
    projection ([<Name>.Datum.<field>]), and states the redeemer per program
    ([redeemer <name>: bytes|int] binds, [redeemer _] explicitly ignores).
    The [plutus v1|v2|v3] header declares the compilation target. The
    PASC-E23xx family is this surface's diagnostics. *)

(** The record surface of the program being parsed, once all headers are
    known. Require sites consult this to resolve projections and reject
    literals; [finish_program] consults the usage flags to report
    declared-but-never-used bindings. *)
type script_record_ctx = {
  sr_ctx_name : string;
  sr_ctx_line : int;
  sr_datum_fields : ((string * string) list * string) option;
      (** [Some (fields, record_name)] when [of <Record>] declared a record;
          [None] means the datum is not named, so [<Name>.Datum.<field>]
          reads are located errors. *)
  sr_redeemer_name : string option;
  sr_redeemer_element : redeemer_element option;
  sr_redeemer_line : int;
}

let current_script_record : script_record_ctx option ref = ref None
let script_ctx_used : bool ref = ref false
let script_redeemer_used : bool ref = ref false

let script_fail (line : int) (code : string) (msg : string) : 'a =
  failwith (Printf.sprintf "PasCard parse: %s: line %d: %s" code line msg)

let is_script_context_type (typ : string) : bool =
  String.equal (String.lowercase_ascii typ) "scriptcontext"

let canon = String.lowercase_ascii

(** Resolve [<Name>.Datum.<field>] against the record-surface datum record:
    same codes as the legacy datum resolver (unknown field E2201, wrong
    element E2202), located at the require line. *)
let script_datum_field_index ~(line : int) ~(field : string)
    ~(element : datum_field_element) ~(accepts : string)
    ~(fields : (string * string) list) ~(record : string) : int =
  let want =
    match element with
    | Datum_field_bytes -> "PubKeyHash"
    | Datum_field_int -> "PosixTime"
  in
  let found =
    List.find_map
      (fun (index, (fname, ftyp)) ->
        if String.equal fname field then Some (index, ftyp) else None)
      (List.mapi (fun index pair -> (index, pair)) fields)
  in
  match found with
  | None ->
      script_fail line "PASC-E2201"
        (Printf.sprintf "record %s has no field %S (declared fields: %s)"
           record field (String.concat ", " (List.map fst fields)))
  | Some (index, ftyp) ->
      if String.equal ftyp want then index
      else
        script_fail line "PASC-E2202"
          (Printf.sprintf
             "field %s.%s has type %s, but %s reads a %s field" record field
             ftyp accepts want)

(** Resolve [plutus v1|v2|v3] to the AST target, located at the header. *)
let plutus_version_of ~(line : int) ~(word : string) : Ast.target_version =
  match canon word with
  | "v1" -> Ast.Cardano_uplc_v1
  | "v2" -> Ast.Cardano_uplc_v2
  | "v3" -> Ast.Cardano_uplc_v3
  | other ->
      script_fail line "PASC-E2301"
        (Printf.sprintf "unknown Plutus version %S (expected v1, v2, or v3)"
           other)

(* -------------------------------------------------------------------------- *)
(* WO 2026-08-20 m8 — the narrowing surface: one argument, paths from it,     *)
(* and narrowing as the single operation that proves a constructor.          *)
(*                                                                            *)
(* [params <Name>: ScriptContext] with no purpose line, no redeemer line     *)
(* and no [of <Record>]: the three m7 declarations are gone and nothing      *)
(* replaces them. The purpose is stated by narrowing [<Name>.script]; the    *)
(* datum is reached by narrowing what Spending opens; the redeemer, when     *)
(* read at all, by narrowing [<Name>.redeemer]. The ledger shape these       *)
(* narrowings are checked against is [Cabol_common.Ledger_v3] — the same     *)
(* vocabulary the backend walks. PASC-E23xx codes E2314…E2318 are this       *)
(* surface's.                                                                 *)
(* -------------------------------------------------------------------------- *)

module Ledger = Cabol_common.Ledger_v3

(** The narrowing surface of the program being parsed, set by
    [apply_headers] once the params line is known and consulted by
    [finish_program] to run the resolver. *)
type narrow_surface = { nv_ctx : string; nv_line : int }

let current_narrow_surface : narrow_surface option ref = ref None
let narrow_script_count = ref 0
let narrow_redeemer_count = ref 0
let narrow_purpose : Cabol_kernel.Script_context.purpose option ref = ref None
let narrow_redeemer_binding : Ast.script_redeemer ref = ref Ast.Redeemer_ignored

let narrow_fail (line : int) (code : string) (msg : string) : 'a =
  failwith (Printf.sprintf "PasCard parse: %s: line %d: %s" code line msg)

(** PasCard's spelling of an element type mapped onto the ledger's name for
    it. This table is spelling, not shape: what the element {e is} comes
    from [Ledger_v3]. *)
let narrow_element_of_word (word : string) : Ledger.element option =
  match canon word with
  | "pubkeyhash" -> Some Ledger.PubKeyHash
  | "posixtime" -> Some Ledger.PosixTime
  | "bytes" | "bytestring" -> Some Ledger.Bytes
  | "integer" | "int" -> Some Ledger.Integer
  | _ -> None

let narrow_element_is_bytes = function
  | Ledger.PubKeyHash | Ledger.Bytes -> true
  | _ -> false

let narrow_element_spelling = function
  | `Bytes -> "PubKeyHash"
  | `Int -> "PosixTime"

(** What a name opened by a narrowing denotes. *)
type narrow_binding =
  | NB_context
      (** the script argument itself — a root for paths, never an operand *)
  | NB_maybe_datum
      (** the Spending datum, still inside its Maybe: narrow it, do not read
          it *)
  | NB_field of string * string * int * Ledger.element * int ref
      (** a field of the narrowed datum record: record name, field name,
          0-based index, element, and the narrowing's read counter *)
  | NB_redeemer of Ledger.element
      (** the redeemer, narrowed to an element *)
  | NB_unreadable of string
      (** in scope and real, but no require leg reads this shape (the
          Spending [ref], the Minting [policy], non-element record fields) *)

(** Resolve the m8 body: rewrite [Cardano_*_name] operands against the
    scope the enclosing narrowings opened, and check the narrowing tree.
    Runs in [finish_program], after the whole body has parsed, because a
    narrowing's names are known only when its enclosing [with] is
    complete. The three scoping rules live here: an unresolved name is an
    error (E2308), never a literal; shadowing is reported (E2315); the
    names a narrowing opens are bounded by its body. *)
let resolve_narrow_program ~(surface : narrow_surface) ~(types : type_decl list)
    (body : Ast.stmt) : Ast.stmt =
  let script_ctx = surface.nv_ctx in
  let script_projections =
    String.concat ", "
      (List.map
         (fun f -> script_ctx ^ "." ^ f.Ledger.name)
         Ledger.script_context.Ledger.fields)
  in
  let shadow_check ~(line : int) (env : (string * narrow_binding) list)
      (names : string list) : unit =
    List.iter
      (fun name ->
        if List.mem_assoc name env then
          narrow_fail line "PASC-E2315"
            (Printf.sprintf
               "%S is already in scope (opened by an enclosing narrowing); \
                shadowing is reported, not silently rebound — rename the \
                field or read the outer name outside the inner narrowing"
               name))
      names
  in
  let lookup ~(line : int) (env : (string * narrow_binding) list)
      (name : string) : narrow_binding =
    match List.assoc_opt name env with
    | Some binding -> binding
    | None ->
        narrow_fail line "PASC-E2308"
          (Printf.sprintf
             "unresolved name %S — an unresolved name is an error, never a \
              literal; names come from the enclosing narrowings \
              ('with … as … do')"
             name)
  in
  (* Resolve one require operand against the scope; [want] is the element
     shape the require site reads. *)
  let resolve_operand ~(line : int) (env : (string * narrow_binding) list)
      ~(want : [ `Bytes | `Int ]) ~(accepts : string) (name : string)
      : Ast.cardano_predicate =
    match lookup ~line env name with
    | NB_field (record, fname, index, element, reads) ->
        incr reads;
        if narrow_element_is_bytes element = (want = `Bytes) then
          (match want with
           | `Bytes -> Ast.Cardano_signed_by_datum (fname, index)
           | `Int -> Ast.Cardano_validity_datum (fname, index))
        else
          narrow_fail line "PASC-E2308"
            (Printf.sprintf "field %s.%s is a %s, but %s reads a %s field"
               record fname (Ledger.element_name element) accepts
               (narrow_element_spelling want))
    | NB_redeemer element ->
        if narrow_element_is_bytes element = (want = `Bytes) then
          (match want with
           | `Bytes -> Ast.Cardano_signed_by_redeemer
           | `Int -> Ast.Cardano_validity_redeemer)
        else
          narrow_fail line "PASC-E2308"
            (Printf.sprintf
               "%s reads a %s redeemer, but ctx.redeemer was narrowed as %s \
                ('with %s.redeemer as %s do')"
               accepts (narrow_element_spelling want)
               (Ledger.element_name element) script_ctx
               (Ledger.element_name element))
    | NB_maybe_datum ->
        narrow_fail line "PASC-E2308"
          (Printf.sprintf
             "%S is the optional datum itself — narrow it to a record before \
              reading fields: 'with datum as <Record> do'"
             name)
    | NB_unreadable ty ->
        narrow_fail line "PASC-E2308"
          (Printf.sprintf
             "no require leg reads a %s; readable operands are fields of the \
              narrowed datum and a narrowed redeemer"
             ty)
    | NB_context ->
        narrow_fail line "PASC-E2308"
          (Printf.sprintf
             "the script argument %S is a root for paths (%s), not an \
              operand itself"
             name script_projections)
  in
  (* Open one narrowing: validate subject and claim against the ledger
     vocabulary and the declared types, and return the names it opens plus
     an exit check to run once the body has resolved. *)
  let open_narrowing (env : (string * narrow_binding) list)
      (subject : Ast.narrow_subject) (claim : Ast.narrow_claim) :
      (string * narrow_binding) list * (unit -> unit) =
    match subject with
    | Ast.Narrow_path { root; selector; line } ->
        if not (String.equal root script_ctx) then
          narrow_fail line "PASC-E2314"
            (Printf.sprintf
               "%S is not the script argument (bound as %S by the params \
                line)"
               root script_ctx)
        else
          let field =
            Ledger.field_of Ledger.script_context (canon selector)
          in
          let variants =
            String.concat " | "
              (List.map
                 (fun v -> v.Ledger.variant_name)
                 Ledger.script_info)
          in
          (match (field, claim) with
           | Some { Ledger. ty = Sum "ScriptInfo"; _ }, Claim_variant variant
             -> (
               let variant_def = Ledger.variant variant in
               let purpose =
                 Cabol_kernel.Script_context.purpose_of_string
                   (String.lowercase_ascii variant)
               in
               (match (variant_def, purpose) with
                | Some v, Some p ->
                    incr narrow_script_count;
                    if !narrow_script_count > 1 then
                      narrow_fail line "PASC-E2317"
                        (Printf.sprintf
                           "%s.script is narrowed exactly once — the \
                            narrowing states the purpose, and a program has \
                            one; this is the second"
                           script_ctx);
                    narrow_purpose := Some p;
                    let opened =
                      List.map
                        (fun f ->
                          match f.Ledger.ty with
                          | Ledger.Maybe_of _ ->
                              (f.Ledger.name, NB_maybe_datum)
                          | _ ->
                              ( f.Ledger.name,
                                NB_unreadable
                                  (Ledger.string_of_ty f.Ledger.ty) ))
                        v.Ledger.variant_fields
                    in
                    shadow_check ~line env (List.map fst opened);
                    (opened, fun () -> ())
                | _ ->
                    narrow_fail line "PASC-E2314"
                      (Printf.sprintf "%S is not a ScriptInfo variant (%s)"
                         variant variants)))
           | Some { Ledger. ty = Sum "ScriptInfo"; _ }, Claim_name name ->
               narrow_fail line "PASC-E2314"
                 (Printf.sprintf
                    "%s.script narrows to a ScriptInfo variant (%s); %S is \
                     neither — a record name narrows the datum a Spending \
                     narrowing opens"
                    script_ctx variants name)
           | Some { Ledger. ty = Element Data; _ }, Claim_name word -> (
               match narrow_element_of_word word with
               | None ->
                   narrow_fail line "PASC-E2314"
                     (Printf.sprintf
                        "unknown element %S (PubKeyHash | PosixTime | Bytes | \
                         Integer)"
                        word)
               | Some element ->
                   incr narrow_redeemer_count;
                   if !narrow_redeemer_count > 1 then
                     narrow_fail line "PASC-E2317"
                       (Printf.sprintf
                          "%s.redeemer is narrowed at most once — the \
                           redeemer is one value"
                          script_ctx);
                   narrow_redeemer_binding :=
                     Ast.Redeemer_bound
                       { name = "redeemer";
                         element =
                           (if narrow_element_is_bytes element then
                              Ast.Redelem_bytes
                            else Ast.Redelem_int) };
                   shadow_check ~line env [ "redeemer" ];
                   ([ ("redeemer", NB_redeemer element) ], fun () -> ()))
           | Some { Ledger. ty = Element Data; _ }, Claim_variant variant ->
               narrow_fail line "PASC-E2314"
                 (Printf.sprintf
                    "%S is a ScriptInfo variant; %s.%s carries an element, \
                     not a sum — narrow it as one ('as PubKeyHash')"
                    variant script_ctx selector)
           | Some _, _ ->
               narrow_fail line "PASC-E2314"
                 (Printf.sprintf
                    "%s.%s is not a sum — it is reached by the require paths \
                      (%s.tx.SignedBy(…) / %s.tx.Validity.StartsAtOrAfter(…)), \
                      not narrowed"
                    script_ctx selector script_ctx script_ctx)
           | None, _ ->
               narrow_fail line "PASC-E2314"
                 (Printf.sprintf
                    "%S is not a projection of the script argument \
                     (projections: %s)"
                    selector script_projections))
    | Ast.Narrow_name { name; line } -> (
        match claim with
        | Claim_variant variant ->
            narrow_fail line "PASC-E2314"
              (Printf.sprintf
                 "%S is a ScriptInfo variant; %S is a name an enclosing \
                  narrowing opened — narrow it to a record ('as <Record>')"
                 variant name)
        | Claim_name record_name -> (
            let record_fields = function
              | Record { name; fields } when String.equal name record_name ->
                  Some fields
              | _ -> None
            in
            let declared = List.find_map record_fields types in
            match (declared, List.assoc_opt name env) with
            | Some fields, Some NB_maybe_datum ->
                let reads = ref 0 in
                let opened =
                  List.mapi
                    (fun index (fname, ftyp) ->
                      match narrow_element_of_word ftyp with
                      | Some element ->
                          (fname, NB_field (record_name, fname, index, element, reads))
                      | None -> (fname, NB_unreadable ftyp))
                    fields
                in
                shadow_check ~line env (List.map fst opened);
                ( opened,
                  fun () ->
                    if !reads = 0 then
                      narrow_fail line "PASC-E2316"
                        (Printf.sprintf
                           "the narrowing of %s as %s reads nothing — a datum \
                            narrowing that reads no field cannot reject a \
                            context whose ScriptInfo carries Nothing; read at \
                            least one field in the body"
                           name record_name) )
            | Some _, Some _ ->
                narrow_fail line "PASC-E2314"
                  (Printf.sprintf
                     "%S is not optional — narrowing applies to the spending \
                      datum opened by 'with %s.script as Spending do'"
                     name script_ctx)
            | Some _, None | None, Some _ | None, None ->
                if declared = None then
                  narrow_fail line "PASC-E2314"
                    (Printf.sprintf
                       "%S is not a declared record type (expected 'type %s \
                        record field:Type …')"
                       record_name record_name)
                else
                  narrow_fail line "PASC-E2314"
                    (Printf.sprintf
                       "with narrows a name an enclosing narrowing opened; %S \
                        is not in scope"
                       name)))
  in
  let rec go_expr (env : (string * narrow_binding) list) (e : Ast.expr) :
      Ast.expr =
    match e with
    | Ast.Cardano (Ast.Cardano_signed_by_name (name, line)) ->
        Ast.Cardano
          (resolve_operand ~line env ~want:`Bytes
             ~accepts:"ctx.tx.SignedBy" name)
    | Ast.Cardano (Ast.Cardano_validity_name (name, line)) ->
        Ast.Cardano
          (resolve_operand ~line env ~want:`Int
             ~accepts:"ctx.tx.Validity.StartsAtOrAfter" name)
    | Ast.Not inner -> Ast.Not (go_expr env inner)
    | Ast.Eq (a, b) -> Ast.Eq (go_expr env a, go_expr env b)
    | Ast.Ne (a, b) -> Ast.Ne (go_expr env a, go_expr env b)
    | Ast.Lt (a, b) -> Ast.Lt (go_expr env a, go_expr env b)
    | Ast.Le (a, b) -> Ast.Le (go_expr env a, go_expr env b)
    | Ast.Add (a, b) -> Ast.Add (go_expr env a, go_expr env b)
    | Ast.Call (f, args) -> Ast.Call (f, List.map (go_expr env) args)
    | Ast.Cardano _ as c -> c
    | ( Ast.Unit | Ast.Bool _ | Ast.Int _ | Ast.Var _ | Ast.Context_redeemer _
      | Ast.When_arm _ ) as other ->
        other
  in
  let rec go (env : (string * narrow_binding) list) (s : Ast.stmt) : Ast.stmt
      =
    match s with
    | Ast.Require_cardano (Ast.Cardano_signed_by_name (name, line)) ->
        Ast.Require_cardano
          (resolve_operand ~line env ~want:`Bytes
             ~accepts:"ctx.tx.SignedBy" name)
    | Ast.Require_cardano (Ast.Cardano_validity_name (name, line)) ->
        Ast.Require_cardano
          (resolve_operand ~line env ~want:`Int
             ~accepts:"ctx.tx.Validity.StartsAtOrAfter" name)
    | Ast.Narrow { nw_subject; nw_claim; nw_body } ->
        let opened, exit_check = open_narrowing env nw_subject nw_claim in
        let body' = go (opened @ env) nw_body in
        exit_check ();
        Ast.Narrow { nw_subject; nw_claim; nw_body = body' }
    (* Sequence the sub-walks explicitly: OCaml does not define the
       evaluation order of tuple arguments, and an unspecified order made
       the resolver visit the second child of a [Seq] first — so the
       "narrowed exactly once" diagnostic pointed at the first narrowing
       and the leftmost error did not win. *)
    | Ast.Seq (a, b) ->
        let a' = go env a in
        let b' = go env b in
        Ast.Seq (a', b')
    | Ast.If (c, t, e) ->
        let c' = go_expr env c in
        let t' = go env t in
        let e' = go env e in
        Ast.If (c', t', e')
    | Ast.Let (x, e, b) ->
        let e' = go_expr env e in
        let b' = go env b in
        Ast.Let (x, e', b')
    | Ast.Require (e, m) -> Ast.Require (go_expr env e, m)
    | Ast.Call_stmt (f, args) ->
        Ast.Call_stmt (f, List.map (go_expr env) args)
    | Ast.Case { scrut; arms; default } ->
        let arms' =
          List.map (fun (pat, b) -> (pat, go env b)) arms
        in
        let default' = go env default in
        Ast.Case
          { scrut = go_expr env scrut; arms = arms'; default = default' }
    | other -> other
  in
  go [ (script_ctx, NB_context) ] body

(** Header prep threaded to [finish_program]:
    bare params, purpose, declared target, legacy redeemer tag, the
    script-argument record binding, schema, types, bounds. *)
type header_prep =
  string list
  * Cabol_kernel.Script_context.purpose option
  * Ast.target_version option
  * redeemer_tag option
  * Ast.script_argument option
  * schema_decl option
  * type_decl list
  * (string * int) list

let apply_headers (hs : hdr list) : header_prep =
  (* No [params] line at all defaults to a single [ctx] parameter, matching
     the pre-typed-params behavior. *)
  let params = ref [ Bare_param "ctx" ] in
  let params_line = ref 0 in
  let purpose = ref None in
  let target = ref None in
  let redeemer_decl : (redeemer_decl * int) option ref = ref None in
  let schema = ref None in
  let types = ref [] in
  let bounds = ref [] in
  let params_seen = ref false in
  let purpose_seen = ref false in
  let plutus_seen = ref false in
  let redeemer_seen = ref false in
  let schema_seen = ref false in
  current_datum := None;
  current_script_record := None;
  current_narrow_surface := None;
  narrow_script_count := 0;
  narrow_redeemer_count := 0;
  narrow_purpose := None;
  narrow_redeemer_binding := Ast.Redeemer_ignored;
  script_ctx_used := false;
  script_redeemer_used := false;
  List.iter
    (function
      | HParams (specs, line) ->
          if !params_seen then failwith "PasCard parse: duplicate params line";
          params_seen := true;
          params_line := line;
          params := (if specs = [] then [ Bare_param "ctx" ] else specs)
      | HPurpose p ->
          if !purpose_seen then
            failwith "PasCard parse: duplicate purpose line";
          purpose_seen := true;
          purpose := Some p
      | HPlutus (v, _line) ->
          if !plutus_seen then
            failwith "PasCard parse: duplicate plutus line";
          plutus_seen := true;
          target := Some v
      | HRedeemer (r, _line) ->
          if !redeemer_seen then
            failwith "PasCard parse: duplicate redeemer line";
          redeemer_seen := true;
          redeemer_decl := Some (r, _line)
      | HSchema s ->
          if !schema_seen then
            failwith "PasCard parse: duplicate schema line";
          schema_seen := true;
          schema := Some s
      | HType t -> types := t :: !types
      | HBound (name, max_len) ->
          if List.exists (fun (n, _) -> String.equal n name) !bounds then
            failwith
              (Printf.sprintf "PasCard parse: duplicate bound %S" name);
          if max_len < 0 then
            failwith
              (Printf.sprintf "PasCard parse: bound %S max_len must be ≥ 0"
                 name);
          bounds := (name, max_len) :: !bounds)
    hs;
  let ordered_types = List.rev !types in
  (* Typed datum binding: at most one, and its type must be a declared
     record. Headers come in any order, so this can only be checked once
     the whole header list is in. *)
  (match
     List.filter_map
       (function
         | Typed_datum (name, typ) -> Some (name, typ)
         | Bare_param _ | Script_param _ -> None)
       !params
   with
  | [] -> ()
  | (_ : string * string) :: _ :: _ ->
      failwith
        (Printf.sprintf
           "PasCard parse: PASC-E2204: line %d: at most one typed datum \
            parameter is allowed per params line"
           !params_line)
  | (name, typ) :: _ -> (
      let is_wanted_record = function
        | Record { name = rname; _ } -> String.equal rname typ
        | Enum _ | Variant _ -> false
      in
      match List.find_opt is_wanted_record ordered_types with
      | Some (Record { name = rname; fields = rfields }) ->
          current_datum := Some (name, rname, rfields)
      | Some _ | None ->
          failwith
            (Printf.sprintf
               "PasCard parse: PASC-E2203: line %d: params %s: %S is not a \
                declared record type (expected 'type %s record field:Type …')"
               !params_line name typ typ)));
  (* Script-argument record surface. The params line is exactly one
     [Name: ScriptContext (of <Record>)?] binding; the redeemer line states
     bind-or-ignore; the datum may be named only under a spending purpose
     (it lives inside the Spending variant of ScriptInfo); a redeemer
     binding needs a declared purpose (the redeemer exists under every
     purpose, so none can be inferred); and the whole surface needs a
     declared [plutus] target — declaredness is the frontend's to enforce,
     because the backend cannot know whether a source said anything. *)
  let script_binding =
    match
      List.filter_map
        (function Script_param sp -> Some sp | _ -> None)
        !params
    with
    | [] -> (
        (* Bind-or-ignore redeemer lines exist only inside the record
           surface; elsewhere they would be markers with nothing to mark. *)
        match !redeemer_decl with
        | Some ((R_ignore | R_bound _), line) ->
            script_fail line "PASC-E2305"
              "binding or ignoring the redeemer belongs to the \
               script-argument record surface; declare 'params <Name>: \
               ScriptContext (of <Record>)?' first, or use the legacy \
               'redeemer unit|true|false|<int>|opaque' tags"
        | _ -> None)
    | sp :: extra ->
        if extra <> [] then
          script_fail !params_line "PASC-E2311"
            "the script-argument record surface binds exactly one \
             ScriptContext parameter per params line"
        else if List.length !params > 1 then
          (* the binding plus anything else — bare params or a typed datum *)
          script_fail sp.sp_line "PASC-E2311"
            (Printf.sprintf
               "the record surface params line is exactly '%s: %s%s'"
               sp.sp_name sp.sp_typ
               (match sp.sp_datum_record with
                | Some r -> " of " ^ r
                | None -> ""))
        else if not (is_script_context_type sp.sp_typ) then
          script_fail sp.sp_line "PASC-E2311"
            (Printf.sprintf
               "'of' names the ScriptContext datum record; %S is not the \
                script-argument type"
               sp.sp_typ)
        else
          let datum_fields =
            match sp.sp_datum_record with
            | None -> None
            | Some record_name -> (
                match
                  List.find_map
                    (function
                      | Record { name; fields }
                        when String.equal name record_name -> Some fields
                      | _ -> None)
                    ordered_types
                with
                | Some fields -> Some (fields, record_name)
                | None ->
                    script_fail sp.sp_line "PASC-E2310"
                      (Printf.sprintf
                         "params %s: %S is not a declared record type \
                          (expected 'type %s record field:Type …')"
                         sp.sp_name record_name record_name))
          in
          (match (!purpose, sp.sp_datum_record) with
           | Some p, Some _ when p <> Cabol_kernel.Script_context.Spending ->
               script_fail sp.sp_line "PASC-E2303"
                 (Printf.sprintf
                    "params %s names a spending datum ('of %s'), but the \
                     declared purpose is %s; only a spending script has a \
                     datum to read"
                    sp.sp_name
                    (Option.value sp.sp_datum_record ~default:"?")
                    (Cabol_kernel.Script_context.purpose_to_string p))
           | _ -> ());
          let redeemer_line =
            match !redeemer_decl with Some (_, line) -> line | None -> 0
          in
          (* m8: the narrowing surface is the params line with none of the
             three m7 declarations — no [of <Record>], no purpose line, no
             redeemer line. The purpose comes from narrowing ctx.script;
             the redeemer, when read at all, from narrowing ctx.redeemer;
             and there is nothing to leave unbound, so no ignore marker. *)
          let is_narrow =
            sp.sp_datum_record = None && !purpose = None
            && !redeemer_decl = None
          in
          let redeemer =
            match !redeemer_decl with
            | None ->
                if is_narrow then Ast.Redeemer_ignored
                else
                  script_fail !params_line "PASC-E2305"
                    (Printf.sprintf
                       "the record surface states the redeemer: bind it \
                        ('redeemer <name>: bytes|int') or explicitly ignore it \
                        ('redeemer _') — the params line binding %s says \
                        nothing about it"
                       sp.sp_name)
            | Some (R_ignore, line)
              when !purpose = None && sp.sp_datum_record = None ->
                (* the removed marker on an otherwise-narrowing source:
                   keeping it would preserve the arity fiction this surface
                   removes *)
                script_fail line "PASC-E2318"
                  (Printf.sprintf
                     "the ignore marker is gone: with one argument there is \
                      nothing to leave unbound — reach the redeemer by \
                      narrowing ('with %s.redeemer as PubKeyHash do') or drop \
                      the line"
                     sp.sp_name)
            | Some (R_legacy_tag _, line) ->
                script_fail line "PASC-E2305"
                  "legacy redeemer tags are host fixture metadata; the \
                   record surface binds ('redeemer <name>: bytes|int') or \
                   ignores ('redeemer _')"
            | Some (R_ignore, _) -> Ast.Redeemer_ignored
            | Some (R_bound (name, elem_word), line) -> (
                let element =
                  match canon elem_word with
                  | "bytes" -> Ast.Redelem_bytes
                  | "int" -> Ast.Redelem_int
                  | other ->
                      script_fail line "PASC-E2305"
                        (Printf.sprintf
                           "redeemer %s: unknown element %S (expected bytes \
                            or int)"
                           name other)
                in
                match !purpose with
                | None ->
                    script_fail line "PASC-E2304"
                      (Printf.sprintf
                         "binding the redeemer requires a declared purpose \
                          ('purpose spending | minting | …'): the redeemer \
                          exists under every purpose, so none can be \
                          inferred for %s"
                         name)
                | Some purpose' -> (
                    match purpose' with
                    | Cabol_kernel.Script_context.Rewarding
                    | Certifying | Voting | Proposing ->
                        script_fail line "PASC-E2312"
                          (Printf.sprintf
                             "purpose %s with a redeemer binding: the \
                              residual purpose gate covers spending and \
                              minting only"
                             (Cabol_kernel.Script_context.purpose_to_string
                                purpose'))
                    | Spending | Minting ->
                        Ast.Redeemer_bound { name; element }))
          in
          if !target = None then
            script_fail sp.sp_line "PASC-E2302"
              (Printf.sprintf
                 "the script-argument record surface requires a declared \
                  target: add a 'plutus v1|v2|v3' line before the params \
                  line binding %s"
                 sp.sp_name);
          if is_narrow then
            (* The narrowing surface keeps no per-line usage state of its
               own: the resolver runs over the whole body in
               [finish_program], where the scope of every opened name is
               known. *)
            current_narrow_surface :=
              Some { nv_ctx = sp.sp_name; nv_line = sp.sp_line }
          else
            current_script_record :=
              Some
                { sr_ctx_name = sp.sp_name;
                  sr_ctx_line = sp.sp_line;
                  sr_datum_fields = datum_fields;
                  sr_redeemer_name =
                    (match redeemer with
                     | Ast.Redeemer_bound { name; _ } -> Some name
                     | Ast.Redeemer_ignored -> None);
                  sr_redeemer_element =
                    (match redeemer with
                     | Ast.Redeemer_bound { element; _ } -> Some element
                     | Ast.Redeemer_ignored -> None);
                  sr_redeemer_line = redeemer_line;
                };
          Some { Ast.context_name = sp.sp_name; redeemer; narrowed = is_narrow }
  in
  let bare_params =
    List.filter_map
      (function
        | Bare_param id -> Some id
        | Typed_datum _ | Script_param _ -> None)
        !params
  in
  let bare_params =
    match (!current_narrow_surface, !current_script_record) with
    | Some ns, _ -> [ ns.nv_ctx ]
    | None, Some sr -> [ sr.sr_ctx_name ]
    | None, None -> bare_params
  in
  let legacy_redeemer_tag =
    match (!redeemer_decl, !current_script_record) with
    | Some (R_legacy_tag t, _), None -> Some t
    | _ -> None
  in
  ( bare_params,
    !purpose,
    !target,
    legacy_redeemer_tag,
    script_binding,
    !schema,
    ordered_types,
    List.rev !bounds )

(** Report declared-but-never-used record-surface bindings. Called from
    [finish_program], after the whole body has parsed: the usage flags were
    set while require sites resolved, and the header lines are where the
    reader looks. *)
let check_script_usage () : unit =
  match !current_script_record with
  | None -> ()
  | Some sr ->
      if not !script_ctx_used then
        script_fail sr.sr_ctx_line "PASC-E2306"
          (Printf.sprintf
             "context parameter %S is declared but never read: require \
              %s.Tx.SignedBy(…) / %s.Validity.StartsAtOrAfter(…) names it, \
              or drop the script-argument binding"
             sr.sr_ctx_name sr.sr_ctx_name sr.sr_ctx_name)
      else (
        match sr.sr_redeemer_name with
        | Some rname when not !script_redeemer_used ->
            script_fail sr.sr_redeemer_line "PASC-E2307"
              (Printf.sprintf
                 "redeemer %S is bound but never read; read it in a require, \
                  or declare the explicit ignore: redeemer _"
                 rname)
        | _ -> ())


let builtins =
  [
    "Int";
    "Bool";
    "Unit";
    "PubKeyHash";
    "PosixTime";
    "CurrencySymbol";
    "TokenAmount";
    "ByteString";
    "Lovelace";
    "TokenName";
  ]

let known_type types typ =
  List.exists (String.equal typ) builtins
  || List.exists
       (function
         | Enum { name; _ } | Variant { name; _ } | Record { name; _ } ->
             String.equal name typ)
       types

let validate_canonical_component ~(path : string) ~(expected : string)
    (actual : string) : unit =
  if not (String.equal (String.lowercase_ascii actual) expected) then
    failwith
      (Printf.sprintf
         "PasCard parse: canonical path %s expects component %S, got %S" path
         expected actual)

(** Shared path validation for [require ctx.tx.SignedBy(name)] and the
    expression form [ctx.tx.SignedBy(name)]. Same diagnostics; the caller
    wraps the predicate as [Require_cardano] or [Cardano]. *)
let ident_operand_cardano ~(line : int) ~(context : string) ~(owner : string)
    ~(method_name : string) ~(operand : string) : cardano_predicate =
  let canonical =
    (String.lowercase_ascii owner, String.lowercase_ascii method_name)
  in
  match (!current_narrow_surface, !current_script_record, canonical) with
  | Some ns, _, ("tx", "signedby") ->
      if not (String.equal context ns.nv_ctx) then
        script_fail line "PASC-E2308"
          (Printf.sprintf
             "%S is not the script argument (bound as %S by the params line)"
             context ns.nv_ctx)
      else Cardano_signed_by_name (operand, line)
  | Some ns, _, ("validity", "startsatorafter") ->
      script_fail line "PASC-E2308"
        (Printf.sprintf
           "write the path to the validity interval: \
            %s.tx.Validity.StartsAtOrAfter(%s) — Validity lives inside \
            %s.tx, and a leg must not hide the path to what it reads"
           ns.nv_ctx operand ns.nv_ctx)
  | Some ns, _, _ ->
      script_fail line "PASC-E2308"
        (Printf.sprintf
           "unknown require path %s.%s(%s) on the narrowing surface \
            (forms: %s.tx.SignedBy(<name>) | \
            %s.tx.Validity.StartsAtOrAfter(<name>), with names opened \
            by 'with … as … do')"
           owner method_name operand ns.nv_ctx ns.nv_ctx)
  | None, _, _ -> (
      match (!current_script_record, canonical) with
      | None, ("tx", "signedby") ->
          validate_canonical_component ~path:"Context.Tx.SignedBy"
            ~expected:"context" context;
          validate_canonical_component ~path:"Context.Tx.SignedBy"
            ~expected:"tx" owner;
          validate_canonical_component ~path:"Context.Tx.SignedBy"
            ~expected:"signedby" method_name;
          Cardano_signed_by operand
      | None, ("validity", "startsatorafter") ->
          script_fail line "PASC-E2308"
            "Context.Validity.StartsAtOrAfter takes an integer literal (the \
             script-argument record surface can also read a bound redeemer: \
             'redeemer <name>: int')"
      | None, _ ->
          validate_canonical_component ~path:"Context.Tx.SignedBy"
            ~expected:"context" context;
          validate_canonical_component ~path:"Context.Tx.SignedBy"
            ~expected:"tx" owner;
          validate_canonical_component ~path:"Context.Tx.SignedBy"
            ~expected:"signedby" method_name;
          Cardano_signed_by operand
      | Some sr, ("tx", "signedby") ->
          if not (String.equal context sr.sr_ctx_name) then
            script_fail line "PASC-E2308"
              (Printf.sprintf
                 "%S is not the context parameter (bound as %S by the params \
                  line)"
                 context sr.sr_ctx_name)
          else (
            script_ctx_used := true;
            match sr.sr_redeemer_name with
            | Some name when String.equal operand name -> (
                match sr.sr_redeemer_element with
                | Some Ast.Redelem_bytes ->
                    script_redeemer_used := true;
                    Cardano_signed_by_redeemer
                | _ ->
                    script_fail line "PASC-E2308"
                      (Printf.sprintf
                         "Context.Tx.SignedBy reads a bytes redeemer, but %s \
                          is bound as int ('redeemer %s: bytes')"
                         name name))
            | _ ->
                script_fail line "PASC-E2308"
                  (Printf.sprintf
                     "operand %S is not the redeemer binding%s; literal \
                      signers are not part of the record surface — read the \
                      datum (%s.Datum.<field>) or bind the redeemer \
                      ('redeemer <name>: bytes')"
                     operand
                     (match sr.sr_redeemer_name with
                      | Some name -> Printf.sprintf " %S" name
                      | None -> " (no redeemer is bound)")
                     sr.sr_ctx_name))
      | Some sr, ("validity", "startsatorafter") ->
          if not (String.equal context sr.sr_ctx_name) then
            script_fail line "PASC-E2308"
              (Printf.sprintf
                 "%S is not the context parameter (bound as %S by the params \
                  line)"
                 context sr.sr_ctx_name)
          else (
            script_ctx_used := true;
            match sr.sr_redeemer_name with
            | Some name when String.equal operand name -> (
                match sr.sr_redeemer_element with
                | Some Ast.Redelem_int ->
                    script_redeemer_used := true;
                    Cardano_validity_redeemer
                | _ ->
                    script_fail line "PASC-E2308"
                      (Printf.sprintf
                         "Context.Validity.StartsAtOrAfter reads an int \
                          redeemer, but %s is bound as bytes ('redeemer %s: \
                          int')"
                         name name))
            | _ ->
                script_fail line "PASC-E2308"
                  (Printf.sprintf
                     "operand %S is not the redeemer binding%s; the validity \
                      bound is a datum read (%s.Datum.<field>) or an int \
                      redeemer ('redeemer <name>: int')"
                     operand
                     (match sr.sr_redeemer_name with
                      | Some name -> Printf.sprintf " %S" name
                      | None -> " (no redeemer is bound)")
                     sr.sr_ctx_name))
      | Some _, _ ->
          script_fail line "PASC-E2308"
            (Printf.sprintf
               "unknown require path %s.%s(%s) in the script-argument record \
                surface (forms: <Name>.Tx.SignedBy(<redeemer> | \
                <Name>.Datum.<field>) | <Name>.Validity.StartsAtOrAfter(\
                <redeemer> | <Name>.Datum.<field>))"
               owner method_name operand))

(** Types from the current program header (set in [program] production).
    Used for Constr-style [when Tag] exhaustiveness on enum/variant. *)
let current_types : type_decl list ref = ref []

(** Static bounds from [bound name max] headers (PASC-4); used by
    [require-len] / [list]. *)
let current_bounds : (string * int) list ref = ref []

(** Expand [list name v1 v2 …] into binds + optional BOUND_EXCEEDED require.
    Injects [name_len] and [present] (count of non-zero weights) for threshold. *)
let list_body_items ~(name : string) (vals : int list) : body_item list =
  let len = List.length vals in
  let present =
    List.fold_left (fun acc x -> if x <> 0 then acc + 1 else acc) 0 vals
  in
  match List.assoc_opt name !current_bounds with
  | None ->
      failwith
        (Printf.sprintf
           "PasCard parse: list unknown bound %S (declare with 'bound %s \
            <max>')"
           name name)
  | Some max_len ->
      if len > max_len then
        [
          Bind (name ^ "_len", Int len);
          Bind ("present", Int present);
          Stmt
            (Require
               ( Bool false,
                 Printf.sprintf "BOUND_EXCEEDED: %s len %d > max %d" name len
                   max_len ));
        ]
      else
        [
          Bind (name ^ "_len", Int len);
          Bind ("present", Int present);
          Stmt (Require (Bool true, "list-ok"));
        ]

let tags_of_type_decl = function
  | Enum { tags; _ } | Variant { tags; _ } -> Some tags
  | Record _ -> None

(** If [pat_names] are constructor tags of one declared enum/variant, require
    every constructor appears or [has_otherwise]. Numeric [when] arms skip. *)
let check_case_exhaustiveness ~(has_otherwise : bool)
    (arms : (expr * stmt) list) : unit =
  let pat_names =
    List.filter_map
      (function Var name, _ -> Some name | _ -> None)
      arms
  in
  if pat_names = [] then ()
  else
    let rec find_owning = function
      | [] -> None
      | td :: rest -> (
          match tags_of_type_decl td with
          | None -> find_owning rest
          | Some tags ->
              if List.exists (fun p -> List.exists (String.equal p) tags) pat_names
              then Some tags
              else find_owning rest)
    in
    match find_owning !current_types with
    | None -> ()
    | Some all_tags ->
        (* Duplicates *)
        let rec dups seen = function
          | [] -> None
          | x :: xs ->
              if List.exists (String.equal x) seen then Some x
              else dups (x :: seen) xs
        in
        (match dups [] pat_names with
        | Some d ->
            failwith
              (Printf.sprintf "PasCard parse: duplicate when %s in case" d)
        | None -> ());
        let missing =
          List.filter
            (fun t -> not (List.exists (String.equal t) pat_names))
            all_tags
        in
        if missing <> [] && not has_otherwise then
          failwith
            (Printf.sprintf
               "PasCard parse: case not exhaustive (missing when %s; add \
                otherwise or cover all tags)"
               (String.concat ", " missing))

(** Resolve a constructor [label] to its 0-based tag index in the owning
    enum/variant in [!current_types], or [None] if not a declared tag. *)
let resolve_tag_index (label : string) : int option =
  let rec go = function
    | [] -> None
    | td :: rest -> (
        match tags_of_type_decl td with
        | None -> go rest
        | Some tags -> (
            match
              List.find_map
                (fun (i, t) -> if String.equal t label then Some i else None)
                (List.mapi (fun i t -> (i, t)) tags)
            with
            | Some i -> Some i
            | None -> go rest))
  in
  go !current_types

(** Resolve a constructor label and retain whether it belongs to a variant.
    Wirth cases preserve direct [Case] nodes. Bare variant labels therefore
    need to become [When_arm] rather than the scalar [Int] desugaring used by
    legacy and enum cases. *)
let resolve_tag_kind (label : string) : [ `Enum | `Variant ] * int option =
  let rec go = function
    | [] -> (`Enum, None)
    | td :: rest -> (
        match td with
        | Enum { tags; _ } | Variant { tags; _ } ->
            (match
               List.find_map
                 (fun (i, tag) ->
                   if String.equal tag label then Some i else None)
                 (List.mapi (fun i tag -> (i, tag)) tags)
             with
            | Some index ->
                ((match td with
                  | Enum _ -> `Enum
                  | Variant _ -> `Variant
                  | Record _ -> assert false),
                 Some index)
            | None -> go rest)
        | Record _ -> go rest)
  in
  go !current_types

let resolve_wirth_case_pattern (pat : expr)
    (binds : (string * expr) list) : expr =
  match pat with
  | Ast.Var label -> (
      match resolve_tag_kind label with
      | `Variant, Some tag ->
          When_arm
            {
              pat_tag = tag;
              pat_binds = List.mapi (fun i (name, _) -> (name, i)) binds;
              pat_label = label;
            }
      | `Enum, Some tag when binds = [] -> Ast.Int tag
      | `Enum, Some _ ->
          failwith
            (Printf.sprintf
               "PasCard parse: PASC-E2106: enum constructor %S cannot bind a payload"
               label)
      | _, None -> pat)
  | _ -> pat

let resolve_tag_owner (label : string) : (string * int) option =
  let rec go = function
    | [] -> None
    | td :: rest -> (
        match td with
        | Enum { name; tags } | Variant { name; tags } -> (
            match
              List.find_map
                (fun (i, t) -> if String.equal t label then Some (name, i) else None)
                (List.mapi (fun i t -> (i, t)) tags)
            with
            | Some owner -> Some owner
            | None -> go rest)
        | Record _ -> go rest)
  in
  go !current_types

(** W15 / PASC-1/2: rewrite [case] arms whose pattern is a constructor label
    into [When_arm] patterns carrying the on-chain tag index + field binds.
    A [when Tag(b0,b1,…)] payload attaches 0-based field indices; bare
    [when Tag] arms resolve to a nullary [When_arm] (no field projection).
    Numeric / non-label arms are left untouched (legacy host-equality).

    Returns the (possibly rewritten) arms list. *)
let resolve_case_arms (arms : (expr * (string * expr) list * stmt) list) :
    (expr * stmt) list =
  List.map
    (fun ((pat : Ast.expr), binds, body) ->
      match pat with
      | Var label -> (
          match resolve_tag_kind label with
          | `Variant, Some tag ->
              let pat_binds = List.mapi (fun i (n, _) -> (n, i)) binds in
              (When_arm { pat_tag = tag; pat_binds; pat_label = label }, body)
          | `Enum, Some tag when binds = [] -> (Ast.Int tag, body)
          | `Enum, Some _ ->
              failwith
                (Printf.sprintf
                   "PasCard parse: PASC-E2106: enum constructor %S cannot bind a payload"
                   label)
          | _, None ->
              (* Undeclared label: keep as legacy [Var] operand pattern. *)
              (pat, body))
      | _ -> (pat, body))
    arms

(** Build a [case] statement. When at least one arm has a field-bind payload
    ([when Tag(bind)]), all label arms are resolved to [When_arm] and a
    residual [Case] node is produced (on-chain Data decode). Otherwise the
    arms stay as operand patterns and the legacy [nest_case] host-equality
    chain is used (host-int / bare-tag scrutinees). *)
let build_case ~(scrut : expr)
    ~(raw_arms : (expr * (string * expr) list * stmt) list)
    ~(otherwise : stmt) : stmt =
  let has_field_binds =
    List.exists
      (function Var _, _ :: _, _ -> true | _ -> false)
      raw_arms
  in
  if (match scrut with Context_redeemer _ -> true | _ -> false) then
    let arms =
      if has_field_binds then resolve_case_arms raw_arms
      else List.map (fun (p, _binds, b) -> (p, b)) raw_arms
    in
    Case
      { scrut; arms; default = otherwise }
  else if has_field_binds then
    let arms = resolve_case_arms raw_arms in
    Case { scrut; arms; default = otherwise }
  else
    let arms =
      List.map (fun (p, _binds, b) -> (p, b)) raw_arms
    in
    nest_case scrut arms otherwise

let validate_scalar_case_labels (arms : (expr * (string * expr) list * stmt) list) :
    unit =
  let key (e : expr) =
    match e with
    | Ast.Int n -> Some ("tag:" ^ string_of_int n)
    | Ast.Bool b -> Some ("bool:" ^ string_of_bool b)
    | Ast.Var name -> (
        match resolve_tag_owner name with
        | Some (_owner, tag) -> Some ("tag:" ^ string_of_int tag)
        | None -> Some ("enum:" ^ name))
    | _ -> None
  in
  let owners =
    List.filter_map
      (fun (pat, _, _) ->
        match pat with
        | Ast.Var label -> (
            match resolve_tag_owner label with
            | Some (owner, _) -> Some owner
            | None -> None)
        | _ -> None)
      arms
  in
  (match owners with
  | owner :: rest when List.exists (fun other -> not (String.equal owner other)) rest ->
      failwith "PasCard parse: PASC-E2105: mixed enum case label owners"
  | _ -> ());
  let rec find seen = function
    | [] -> ()
    | (pat, _, _) :: rest -> (
        match key pat with
        | None -> find seen rest
        | Some label ->
            if List.exists (String.equal label) seen then
              failwith
                "PasCard parse: PASC-E2101: duplicate scalar case label"
            else find (label :: seen) rest)
  in
  find [] arms

let validate_wirth_case_arms ~(has_otherwise : bool)
    (arms : (expr * (string * expr) list * stmt) list) : unit =
  if arms = [] then
    failwith "PasCard parse: PASC-E2103: case needs at least one scalar arm";
  List.iter
    (fun (pat, _, _) ->
      match pat with
      | Ast.Var label ->
          if resolve_tag_index label = None then
            failwith
              (Printf.sprintf "PasCard parse: PASC-E2104: undeclared case label %S"
                 label)
      | _ -> ())
    arms;
  validate_scalar_case_labels arms;
  let arms_for_check = List.map (fun (p, _binds, b) -> (p, b)) arms in
  check_case_exhaustiveness ~has_otherwise arms_for_check

let merge_wirth_declarations (prep : header_prep)
    ((decl_types, decl_funs) : type_decl list * fun_decl list) =
  let params, purpose, target, redeemer, script_arg, schema, types, bounds =
    prep
  in
  let names =
    List.map
      (function
        | Enum { name; _ } | Variant { name; _ } | Record { name; _ } -> name)
      types
  in
  let new_names =
    List.map
      (function
        | Enum { name; _ } | Variant { name; _ } | Record { name; _ } -> name)
      decl_types
  in
  reject_duplicate_names ~kind:"type name" (names @ new_names);
  List.iter
    (function
      | Enum { tags; _ } | Variant { tags; _ } ->
          reject_duplicate_names ~kind:"constructor tag" tags
      | Record _ -> ())
    (types @ decl_types);
  reject_duplicate_names ~kind:"constructor tag"
    (List.concat
       (List.filter_map
          (function
            | Enum { tags; _ } | Variant { tags; _ } -> Some tags
            | Record _ -> None)
          (types @ decl_types)));
  let fun_names = List.map (fun f -> f.fun_name) decl_funs in
  reject_duplicate_names ~kind:"function name" fun_names;
  ( (params, purpose, target, redeemer, script_arg, schema, types @ decl_types, bounds),
    decl_funs )

let validate_wirth_names (prep : header_prep) (funs : fun_decl list) =
  let params, _, _, _, _, _, types, _ = prep in
  reject_duplicate_names ~kind:"parameter" params;
  reject_duplicate_names ~kind:"type name"
    (List.map
       (function
         | Enum { name; _ } | Variant { name; _ } | Record { name; _ } -> name)
       types);
  reject_duplicate_names ~kind:"constructor tag"
    (List.concat
       (List.filter_map
          (function
            | Enum { tags; _ } | Variant { tags; _ } -> Some tags
            | Record _ -> None)
          types));
  reject_duplicate_names ~kind:"function name"
    (List.map (fun f -> f.fun_name) funs);
  List.iter
    (fun f -> reject_duplicate_names ~kind:"function parameter" f.fun_params)
    funs

(** Build a [program] record from shared header prep + a body statement and
    the function decls collected from the body stream. Used by both the
    line-oriented [program] and the Wirth [wirth_program] forms so they
    produce structurally identical AST.

    This is where declared-but-never-used record-surface bindings are
    reported: the usage flags were set while the body parsed, and the
    header lines are where the reader looks. It is also where the m8
    narrowing resolver runs — a narrowing's names are known only once its
    whole body has parsed — and where the purpose and redeemer the
    narrowings state are written back onto the program: narrowing
    [ctx.script] {e is} the purpose declaration, so that is where the
    program's purpose comes from on this surface. *)
let finish_program ~(name : string) ~(prep : header_prep) ~(body : stmt)
    ~(body_funs : fun_decl list) : program =
  let ( params,
        purpose,
        target,
        redeemer,
        script_arg,
        schema,
        types,
        _bounds ) = prep in
  check_script_usage ();
  let (body, purpose, script_arg) =
    match !current_narrow_surface with
    | None -> (body, purpose, script_arg)
    | Some surface ->
        let body = resolve_narrow_program ~surface ~types body in
        if !narrow_script_count = 0 then
          narrow_fail surface.nv_line "PASC-E2317"
            (Printf.sprintf
               "%s names the script argument; narrow it exactly once — \
                'with %s.script as Spending do' is what states the purpose"
               surface.nv_ctx surface.nv_ctx);
        let purpose =
          match !narrow_purpose with
          | Some p -> Some p
          | None -> purpose (* unreachable: a narrowing sets one *)
        in
        let script_arg =
          match script_arg with
          | Some arg ->
              Some
                { arg with
                  Ast.redeemer = !narrow_redeemer_binding;
                  narrowed = true
                }
          | None -> script_arg
        in
        (body, purpose, script_arg)
  in
  (match schema with
   | None -> ()
   | Some s ->
       List.iter
         (fun (fname, typ) ->
           if not (known_type types typ) then
             failwith
               (Printf.sprintf
                  "PasCard parse: schema field %S has unknown type %S"
                  fname typ))
         s.fields);
  {
    name;
    params;
    body;
    purpose;
    spending_view = None;
    redeemer;
    script_argument = script_arg;
    target;
    schema;
    types;
    functions = body_funs;
  }
%}

%token <int> INT
%token <string> V2_INT
%token <string> IDENT
%token <string> STRING
%token PROGRAM PARAMS PLUTUS PURPOSE REDEEMER SCHEMA TYPE ENUM VARIANT RECORD
%token FUNCTION END_FUNCTION CALL ADD
%token ACCEPT REJECT CONST LET
%token IF THEN NOT
%token REQUIRE
%token REQUIRE_EQ REQUIRE_NE REQUIRE_LT REQUIRE_LE REQUIRE_GT REQUIRE_GE
%token REQUIRE_BETWEEN
%token REQUIRE_TRUE REQUIRE_FALSE
%token REQUIRE_SCHEMA_LOCK
%token REQUIRE_TX_SIGNED_BY REQUIRE_TX_SIGNER_COUNT
%token REQUIRE_TX_LOWER_BOUND REQUIRE_TX_VALUE_PAID_TO
%token REQUIRE_ALWAYS_ACCEPT
%token REQUIRE_TX_REDEEMER_MESSAGE REQUIRE_TX_REDEEMER_SHA256
%token REQUIRE_AUTHORITY REQUIRE_MINTS_ONE
%token IF_TRUE_ACCEPT IF_EQ_ACCEPT IF_NE_ACCEPT IF_GT_ACCEPT IF_GE_ACCEPT
%token IF_EQ IF_NE IF_LT IF_LE IF_GT IF_GE ELSE END_IF
%token CASE WHEN OTHERWISE END_CASE
%token BEGIN_KW END_KW
%token VAR_KW INTEGER_KW BOOLEAN_KW
%token LOVELACE_LEQ REQUIRE_VALUE_LEQ
%token BOUND REQUIRE_LEN LIST THRESHOLD OF AND
%token SPENDING MINTING REWARDING CERTIFYING VOTING PROPOSING
%token UNIT TRUE FALSE OPAQUE
%token WITH AS DO
%token EQ COLON LPAREN RPAREN COMMA
%token LT_OP LE_OP GT_OP GE_OP NE_OP PLUS MINUS
%token ASSIGN SEMI DOT
%token NEWLINE
%token EOF

%type <Ast.expr> wirth_expr wirth_comparison wirth_additive
%type <Ast.expr> wirth_not_expr wirth_signed_primary wirth_primary

%start <Ast.program> main
%%

main:
  | p = program EOF { p }
  | nl p = program EOF { p }
  | wp = wirth_program EOF { wp }
  | wp = wirth_program nl EOF { wp }
  | nl wp = wirth_program EOF { wp }
  | nl wp = wirth_program nl EOF { wp }
  ;

(** Headers + install [current_types]/[current_bounds] before body items. *)
program_prep:
  | headers = headers
    {
      let prep = apply_headers headers in
      let _, _, _, _, _, _, types, bounds = prep in
      current_types := types;
      current_bounds := bounds;
      prep
    }
  ;

program:
  | PROGRAM name = IDENT nl prep = program_prep items = body_items
    {
      let stmt_items, body_funs = partition_body_items items in
      let body =
        match stmt_items with
        | [] -> failwith "PasCard parse: missing body"
        | _ -> assemble_body stmt_items
      in
      finish_program ~name ~prep ~body ~body_funs
    }
  ;

(** W6-010: Wirth dual-parse form — [program P; begin … end.].

    Same AST as the line-oriented [program]; only the surface delimiter
    differs ([;]/[begin]/[end.] instead of newlines). Optional [;] after
    the program name, an optional [var] decl block (W6-011), then a
    [begin]/[end.] compound body whose statements are separated by [;]
    or newlines. [end.] (DOT) terminates the whole program. *)
wirth_program:
  (** [opt_sep] after the program name so [program P;\nvar …] / [program P;\nbegin]
      consumes the newline that empty [headers] would otherwise leave for [var]/[begin]. *)
  | PROGRAM name = IDENT   opt_semi opt_sep prep = program_prep
    decls = wirth_declarations
    var = wirth_var_decl_opt
    opt_sep BEGIN_KW opt_sep items = semi_body_items END_KW DOT
    {
      let prep, decl_funs = merge_wirth_declarations prep decls in
      current_types := (let _, _, _, _, _, _, types, _ = prep in types);
      let stmt_items, body_funs = partition_body_items (var @ items) in
      let body =
        match stmt_items with
        | [] -> failwith "PasCard parse: missing body"
        | _ -> assemble_body stmt_items
      in
      validate_wirth_names prep (decl_funs @ body_funs);
      finish_program ~name ~prep ~body
        ~body_funs:(decl_funs @ body_funs)
    }
  ;

(** Optional [;] after [program Name] in the Wirth form. *)
opt_semi:
  | { () }
  | SEMI { () }
  ;

(** Non-empty separator inside a Wirth compound: newline and/or [;].
    Must not be nullable — an empty [sep] cycles with [semi_body_items]. *)
sep:
  | nl { () }
  | SEMI { () }
  | SEMI nl { () }
  | nl SEMI { () }
  ;

(** Optional separator (nullable) — only at program/begin boundaries. *)
opt_sep:
  | { () }
  | sep { () }
  ;

(** W6-011: optional [var x: integer; y: integer; …] declaration block.

    The declared names become [Bind (name, default)] items prepended to the
    body so residual references lower to [TVar]. [integer] defaults to 0,
    [boolean] to false. The block is purely host sugar — there is no
    mutable on-chain store. *)
var_decl:
  | ids = separated_nonempty_list(COMMA, IDENT) COLON t = var_type
    {
      (* Qualify Ast.* — redeemer_tag also has Int/Bool constructors. *)
      let init : expr =
        match t with
        | `Integer -> Ast.Int 0
        | `Boolean -> Ast.Bool false
      in
      List.map (fun n -> Bind (n, init)) ids
    }
  ;

var_type:
  | INTEGER_KW { `Integer }
  | BOOLEAN_KW { `Boolean }
  ;

(** Wirth declarations may have a trailing separator before [begin]. Keep
    this list separate from the line-oriented declaration rules so a trailing
    semicolon cannot be mistaken for the start of another declaration. *)
wirth_var_decl_opt:
  | { [] }
  | VAR_KW d = var_decl rest = wirth_var_decl_tail { d @ rest }
  ;

wirth_var_decl_tail:
  | { [] }
  | sep rest = wirth_var_decl_after_sep { rest }
  ;

wirth_var_decl_after_sep:
  | d = var_decl rest = wirth_var_decl_tail { d @ rest }
  | { [] }
  ;

(** Canonical Wirth declarations live before the main [begin].  They remain
    separate from [headers] so the legacy line-oriented header grammar and
    block-function routes are unchanged. *)
wirth_declarations:
  | { ([], []) }
  | ds = wirth_decl_items { ds }
  ;

wirth_decl_items:
  | d = wirth_decl rest = wirth_decl_items
    {
      let types, funs = d in
      let rest_types, rest_funs = rest in
      (types @ rest_types, funs @ rest_funs)
    }
  | d = wirth_decl { d }
  ;

wirth_decl:
  | FUNCTION name = IDENT LPAREN params = separated_list(COMMA, IDENT)
      RPAREN EQ body = wirth_expr SEMI nl
    {
      reject_duplicate_names ~kind:"function parameter" params;
      ( [],
        [
          {
            fun_name = name;
            fun_params = params;
            fun_body = Pure body;
          };
        ] )
    }
  ;

(** Explicit Wirth scalar expression precedence. Comparisons have one
    non-associative layer; [not] binds tighter than comparisons; addition
    is left-associative; unary minus only accepts an integer literal so it
    cannot introduce subtraction. *)
wirth_expr:
  | e = wirth_comparison { e }
  ;

wirth_comparison:
  | e = wirth_not_expr { e }
  | a = wirth_not_expr EQ b = wirth_not_expr { Eq (a, b) }
  | a = wirth_not_expr NE_OP b = wirth_not_expr { Ne (a, b) }
  | a = wirth_not_expr LT_OP b = wirth_not_expr { Lt (a, b) }
  | a = wirth_not_expr LE_OP b = wirth_not_expr { Le (a, b) }
  | a = wirth_not_expr GT_OP b = wirth_not_expr { Lt (b, a) }
  | a = wirth_not_expr GE_OP b = wirth_not_expr { Le (b, a) }
  ;

wirth_not_expr:
  | NOT e = wirth_not_expr { Not e }
  | e = wirth_additive { e }
  ;

wirth_additive:
  | e = wirth_signed_primary { e }
  | a = wirth_additive PLUS b = wirth_signed_primary { Add (a, b) }
  ;

wirth_signed_primary:
  | MINUS n = INT { Ast.Int (-n) }
  | e = wirth_primary { e }
  ;

wirth_primary:
  | n = INT { (Ast.Int n : Ast.expr) }
  | context = IDENT DOT REDEEMER
    {
      (match !current_script_record with
      | Some sr when String.equal context sr.sr_ctx_name ->
          script_ctx_used := true
      | _ -> ());
      (Ast.Context_redeemer { context; projection = "Redeemer" } : Ast.expr)
    }
  | context = IDENT DOT owner = IDENT DOT method_name = IDENT
    LPAREN operand = narrow_operand RPAREN
    {
      let line = $startpos(operand).Lexing.pos_lnum in
      (Ast.Cardano
         (ident_operand_cardano ~line ~context ~owner ~method_name ~operand)
        : Ast.expr)
    }
  | context = IDENT DOT tx_seg = IDENT DOT validity = IDENT
    DOT method_name = IDENT LPAREN operand = narrow_operand RPAREN
    {
      let line = $startpos(operand).Lexing.pos_lnum in
      match !current_narrow_surface with
      | Some ns ->
          if not (String.equal context ns.nv_ctx) then
            script_fail line "PASC-E2308"
              (Printf.sprintf
                 "%S is not the script argument (bound as %S by the params \
                  line)"
                 context ns.nv_ctx)
          else if
            not
              (String.equal (canon tx_seg) "tx"
              && String.equal (canon validity) "validity"
              && String.equal (canon method_name) "startsatorafter")
          then
            script_fail line "PASC-E2308"
              (Printf.sprintf
                 "unknown path %s.%s.%s(%s) on the narrowing surface \
                  (forms: %s.tx.SignedBy(<name>) | \
                  %s.tx.Validity.StartsAtOrAfter(<name>))"
                 tx_seg validity method_name operand ns.nv_ctx ns.nv_ctx)
          else
            (Ast.Cardano (Ast.Cardano_validity_name (operand, line)) : Ast.expr)
      | None ->
          script_fail line "PASC-E2308"
            "ctx.tx.Validity.StartsAtOrAfter(<name>) is the narrowing \
             surface's validity leg — the legacy and record surfaces spell \
             it Context.Validity.StartsAtOrAfter(…)"
    }
  | id = IDENT { (Ast.Var id : Ast.expr) }
  | TRUE { (Ast.Bool true : Ast.expr) }
  | FALSE { (Ast.Bool false : Ast.expr) }
  | id = IDENT LPAREN args = wirth_call_args RPAREN
    { (Ast.Call (id, args) : Ast.expr) }
  | LPAREN e = wirth_expr RPAREN { e }
  ;

wirth_call_args:
  | { [] }
  | args = separated_nonempty_list(COMMA, wirth_expr) { args }
  ;

(* One or more newlines (blank lines already skipped by lexer mostly). *)
nl:
  | NEWLINE { () }
  | NEWLINE nl { () }
  ;

headers:
  | { [] }
  | h = header nl rest = headers { h :: rest }
  ;

header:
  | PARAMS ps = param_specs
    { HParams (ps, $startpos.Lexing.pos_lnum) }
  | PLUTUS v = plutus_version
    { HPlutus (v, $startpos.Lexing.pos_lnum) }
  | PURPOSE p = purpose_tok { HPurpose p }
  | REDEEMER r = redeemer_tok { HRedeemer (r, $startpos.Lexing.pos_lnum) }
  | TYPE name = IDENT EQ LPAREN tags = separated_nonempty_list(COMMA, IDENT)
      RPAREN SEMI
    { HType (Enum { name; tags }) }
  | TYPE name = IDENT EQ VARIANT LPAREN
      tags = separated_nonempty_list(COMMA, IDENT) RPAREN SEMI
    { HType (Variant { name; tags }) }
  | TYPE name = IDENT ENUM tags = idents
    {
      if tags = [] then
        failwith "PasCard parse: type expects 'type <Name> enum <Tag>…'";
      HType (Enum { name; tags })
    }
  | TYPE name = IDENT VARIANT tags = idents
    {
      if tags = [] then
        failwith "PasCard parse: type expects 'type <Name> variant <Tag>…'";
      HType (Variant { name; tags })
    }
  | TYPE name = IDENT RECORD fields = schema_fields
    {
      if fields = [] then
        failwith
          "PasCard parse: type expects 'type <Name> record field:Type …'";
      HType (Record { name; fields })
    }
  | SCHEMA name = IDENT ver = INT fields = schema_fields
    {
      HSchema
        { schema_name = name; schema_version = ver; fields }
    }
  | BOUND name = IDENT max_len = INT { HBound (name, max_len) }
  ;

(** Params items are separated by [;]. A bare item names a context
    parameter; a [Name: Type] item binds the spending datum against a
    declared record type ([params Datum: VestingDatum; Context]); a
    [Name: ScriptContext (of <Record>)?] item binds the script argument
    itself as a named record ([params Context: ScriptContext of
    VestingDatum]). The legacy single-bare form ([params ctx]) parses as a
    one-item list. *)
param_specs:
  | ps = separated_list(SEMI, param_spec) { ps }
  ;

param_spec:
  | id = IDENT { Bare_param id }
  | id = IDENT COLON typ = IDENT
    { if is_script_context_type typ then
        Script_param
          { sp_name = id; sp_typ = typ; sp_datum_record = None;
            sp_line = $startpos(id).Lexing.pos_lnum }
      else Typed_datum (id, typ) }
  | id = IDENT COLON typ = IDENT OF record_name = IDENT
    { if not (is_script_context_type typ) then
        script_fail ($startpos(id).Lexing.pos_lnum) "PASC-E2311"
          (Printf.sprintf
             "'of' names the ScriptContext datum record; %s: %s of %s is \
              not a script-argument binding (the typed datum form is \
              'params %s: %s')"
             id typ record_name id typ)
      else
        Script_param
          { sp_name = id; sp_typ = typ; sp_datum_record = Some record_name;
            sp_line = $startpos(id).Lexing.pos_lnum } }
  ;

(** [plutus v1|v2|v3] — the source states its compilation target. *)
plutus_version:
  | word = IDENT
    { plutus_version_of ~line:($startpos.Lexing.pos_lnum) ~word }
  ;

purpose_tok:
  | SPENDING { Cabol_kernel.Script_context.Spending }
  | MINTING { Cabol_kernel.Script_context.Minting }
  | REWARDING { Cabol_kernel.Script_context.Rewarding }
  | CERTIFYING { Cabol_kernel.Script_context.Certifying }
  | VOTING { Cabol_kernel.Script_context.Voting }
  | PROPOSING { Cabol_kernel.Script_context.Proposing }
  | id = IDENT
    {
      match Cabol_kernel.Script_context.purpose_of_string id with
      | Some p -> p
      | None ->
          failwith
            (Printf.sprintf
               "PasCard parse: unknown purpose %S (expected spending | \
                minting | rewarding | certifying | voting | proposing)"
               id)
    }
  ;

(** Legacy host-tag shapes plus the record-surface forms: [_] explicitly
    ignores the redeemer; [<name>: bytes|int] binds it. *)
redeemer_tok:
  | UNIT { R_legacy_tag Unit }
  | TRUE { R_legacy_tag (Bool true) }
  | FALSE { R_legacy_tag (Bool false) }
  | OPAQUE { R_legacy_tag Opaque }
  | n = INT { R_legacy_tag (Int n) }
  | MINUS n = INT { R_legacy_tag (Int (-n)) }
  | id = IDENT
    { if String.equal id "_" then R_ignore
      else
        script_fail ($startpos.Lexing.pos_lnum) "PASC-E2305"
          (Printf.sprintf
             "unknown redeemer declaration %S (bind with 'redeemer %s: \
              bytes|int' or ignore with 'redeemer _')"
             id id) }
  | id = IDENT COLON elem = IDENT { R_bound (id, elem) }
  ;

idents:
  | { [] }
  | id = IDENT rest = idents { id :: rest }
  ;

schema_fields:
  | { [] }
  | name = IDENT COLON typ = IDENT rest = schema_fields
    { (name, typ) :: rest }
  ;

body_items:
  | { [] }
  | item = body_item nl rest = body_items { item :: rest }
  | items = list_line nl rest = body_items { items @ rest }
  ;

(** [list name v1 v2 …] — host int list against [bound]; injects [name_len]
    and [present] (non-zero count) for threshold residual. *)
list_line:
  | LIST name = IDENT vals = int_list
    {
      if vals = [] then
        failwith "PasCard parse: list expects at least one integer";
      list_body_items ~name vals
    }
  ;

int_list:
  | n = INT { [ n ] }
  | n = INT rest = int_list { n :: rest }
  ;

body_item:
  | LET id = IDENT EQ e = expr { Bind (id, e) }
  (** W6-011: Pascal-style [let x := e] dual-parse for [let x = e]. *)
  | LET id = IDENT ASSIGN e = expr { Bind (id, e) }
  | s = stmt { Stmt s }
  (** Pure expression function (same line as [=]). *)
  | FUNCTION name = IDENT fparams = idents EQ e = expr
    {
      Fun
        {
          fun_name = name;
          fun_params = fparams;
          fun_body = Pure e;
        }
    }
  (** Multi-stmt block function. *)
  | FUNCTION name = IDENT fparams = idents nl items = fun_block_items
    END_FUNCTION
    {
      let body = assemble_body items in
      Fun
        {
          fun_name = name;
          fun_params = fparams;
          fun_body = Block body;
        }
    }
  ;

(** W6-010: Wirth [begin … end.] body items — [semi_body_item] separated by
    one or more [;]/newline separators, with an optional trailing separator.
    [END_KW] (the closing [end]) is not a valid [semi_body_item] start, so the
    list terminates naturally there. An empty body yields a [missing body]
    error via [assemble_body]. Mirrors the existing [fun_block_items] shape to
    avoid empty-rules that reduce before body keywords. *)
semi_body_items:
  | { [] }
  | item = semi_body_item seps rest = semi_body_items { item :: rest }
  | item = semi_body_item { [ item ] }
  ;

(** One or more [;]/newline separators between two items. A single separator
    suffices; extras (e.g. [;;]) collapse harmlessly because empty bodies are
    caught later as [missing body]. *)
seps:
  | sep { () }
  | sep seps { () }
  ;

(** W6-011: bare Pascal assignment [x := e] inside a [begin … end] block
    desugars to the same [Bind] as [let x = e] (the remainder is wrapped as
    [Let (x, e, body)]). Otherwise identical to [body_item]. *)
semi_body_item:
  | CONST id = IDENT EQ e = wirth_expr { Bind (id, e) }
  | item = body_item { item }
  | id = IDENT ASSIGN e = wirth_expr { Bind (id, e) }
  ;

(** Block function body: ≥1 items (lets + full [stmt], so nested if/case).
    No empty rule — avoids S/R that reduces empty before body keywords.
    Nested [function] not allowed (only [stmt], not [body_item]). *)
fun_block_items:
  | item = fun_block_item NEWLINE rest = fun_block_items { item :: rest }
  | item = fun_block_item NEWLINE { [ item ] }
  | item = fun_block_item { [ item ] }
  ;

fun_block_item:
  | LET id = IDENT EQ e = expr { Bind (id, e) }
  | s = stmt { Stmt s }
  ;

(** Scalar expressions for let RHS and function bodies. *)
expr:
  | n = INT { Int n }
  | context = IDENT DOT owner = IDENT DOT method_name = IDENT
    LPAREN operand = narrow_operand RPAREN
    {
      let line = $startpos(operand).Lexing.pos_lnum in
      Cardano
        (ident_operand_cardano ~line ~context ~owner ~method_name ~operand)
    }
  | id = IDENT { Var id }
  | TRUE { Bool true }
  | FALSE { Bool false }
  | NOT e = expr { Not e }
  | ADD a = operand b = operand { Add (a, b) }
  | CALL f = IDENT args = call_args { Call (f, args) }
  ;

call_args:
  | { [] }
  | a = operand rest = call_args { a :: rest }
  ;

(** One atomic require (no [and] chain). *)
simple_require:
  | REQUIRE_TX_SIGNED_BY signer = legacy_pkh
    { Require_cardano (Cardano_signed_by signer) }
  | REQUIRE_TX_SIGNER_COUNT threshold = INT
      authorized = legacy_pkhs
    { Require_cardano (Cardano_signer_count_at_least (threshold, authorized)) }
  | REQUIRE_TX_LOWER_BOUND n = INT
    { Require_cardano (Cardano_validity_starts_at_or_after n) }
  | REQUIRE_TX_VALUE_PAID_TO addr = legacy_pkh need = INT
    { Require_cardano (Cardano_value_paid_to_at_least (addr, need)) }
  | REQUIRE_ALWAYS_ACCEPT
    { Require_cardano Cardano_always_accept }
  | REQUIRE_TX_REDEEMER_MESSAGE message = STRING
    { Require_cardano (Cardano_redeemer_message message) }
  | REQUIRE_TX_REDEEMER_SHA256 digest = legacy_pkh
    { Require_cardano (Cardano_redeemer_sha256 digest) }
  | REQUIRE_AUTHORITY tx = legacy_pkh index = INT
    { Require_cardano (Cardano_authority (tx, index)) }
  | REQUIRE_MINTS_ONE
    { Require_cardano Cardano_mints_one }
  (** Datum-bound operands: the value is read from the spending datum at
      run time ([params Datum: <Record>; …] + [Datum.<field>]), so one
      compiled artifact serves every agreement. [Context.Tx.SignedBy] wants
      a PubKeyHash (bytes) field, [Context.Validity.StartsAtOrAfter] a
      PosixTime (integer) field; both share the token shape
      [require Owner.Receiver(a.f)] so one production dispatches on the
      canonical path. In the script-argument record surface this legacy
      spelling is refused: there the datum is reached by projecting the
      named context ([<Name>.Datum.<field>]). *)
  | REQUIRE context = IDENT DOT owner = IDENT DOT method_name = IDENT
  LPAREN datum = IDENT DOT field = IDENT RPAREN
    {
      let line = $startpos(datum).Lexing.pos_lnum in
      (match !current_script_record with
      | Some sr ->
          script_fail line "PASC-E2308"
            (Printf.sprintf
               "the script-argument record surface reaches the datum by \
                projecting the context: %s.Datum.%s (the typed datum \
                parameter '%s.%s' is the legacy surface)"
               sr.sr_ctx_name field datum field)
      | None ->
          let canonical =
            ( String.lowercase_ascii context,
              String.lowercase_ascii owner,
              String.lowercase_ascii method_name )
          in
          match canonical with
          | "context", "tx", "signedby" ->
              let index =
                datum_field_index ~line ~datum ~field
                  ~element:Datum_field_bytes ~accepts:"Context.Tx.SignedBy"
              in
              Require_cardano (Cardano_signed_by_datum (field, index))
          | "context", "validity", "startsatorafter" ->
              let index =
                datum_field_index ~line ~datum ~field
                  ~element:Datum_field_int
                  ~accepts:"Context.Validity.StartsAtOrAfter"
              in
              Require_cardano (Cardano_validity_datum (field, index))
          | _ ->
              failwith
                (Printf.sprintf
                   "PasCard parse: line %d: unknown require path %s.%s(%s.%s) \
                    (datum-bound forms: Context.Tx.SignedBy(<datum>.<field>) | \
                    Context.Validity.StartsAtOrAfter(<datum>.<field>))"
                   line context owner datum field))
    }
  (** m8 validity leg: [require <ctx>.tx.Validity.StartsAtOrAfter(<name>)].
      Four components, because the design's path is written out — the
      validity interval lives inside [ctx.tx], and the leg says so. The
      operand is a name an enclosing narrowing opened; the narrowing pass
      resolves it. The shorter [ctx.Validity.…] spelling is refused above
      precisely because it hides the [.tx] step. *)
  | REQUIRE context = IDENT DOT tx_seg = IDENT DOT validity = IDENT
  DOT method_name = IDENT LPAREN operand = narrow_operand RPAREN
    {
      let line = $startpos(operand).Lexing.pos_lnum in
      match !current_narrow_surface with
      | Some ns ->
          if not (String.equal context ns.nv_ctx) then
            script_fail line "PASC-E2308"
              (Printf.sprintf
                 "%S is not the script argument (bound as %S by the params \
                  line)"
                 context ns.nv_ctx)
          else if
            not
              (String.equal (canon tx_seg) "tx"
              && String.equal (canon validity) "validity"
              && String.equal (canon method_name) "startsatorafter")
          then
            script_fail line "PASC-E2308"
              (Printf.sprintf
                 "unknown require path %s.%s.%s(%s) on the narrowing surface \
                  (forms: %s.tx.SignedBy(<name>) | \
                  %s.tx.Validity.StartsAtOrAfter(<name>), with names opened \
                  by 'with … as … do')"
                 tx_seg validity method_name operand ns.nv_ctx ns.nv_ctx)
          else Require_cardano (Cardano_validity_name (operand, line))
      | None ->
          script_fail line "PASC-E2308"
            "ctx.tx.Validity.StartsAtOrAfter(<name>) is the narrowing \
             surface's validity leg — the legacy and record surfaces spell \
             it Context.Validity.StartsAtOrAfter(…)"
    }
  (** Record-surface datum projection: [require <Name>.Tx.SignedBy(
      <Name>.Datum.<field>)] and the Validity twin. The ScriptContext is a
      record, so binding script arguments is ordinary field projection:
      field 2 narrows to the Spending variant (that is the work
      [purpose spending] does), field 1 of that is the Maybe Datum, and
      the datum's [index]th field is the value. *)
  | REQUIRE context = IDENT DOT owner = IDENT DOT method_name = IDENT
  LPAREN dctx = IDENT DOT dsel = IDENT DOT field = IDENT RPAREN
    {
      let line = $startpos(dctx).Lexing.pos_lnum in
      let canonical =
        ( String.lowercase_ascii owner,
          String.lowercase_ascii method_name )
      in
      match canonical with
      | "tx", "signedby" | "validity", "startsatorafter" -> (
          let accepts =
            match canonical with
            | "tx", "signedby" -> "Context.Tx.SignedBy"
            | _ -> "Context.Validity.StartsAtOrAfter"
          in
          let element =
            match canonical with
            | "tx", "signedby" -> Datum_field_bytes
            | _ -> Datum_field_int
          in
          match (!current_narrow_surface, !current_script_record) with
          | Some ns, _ ->
              script_fail line "PASC-E2308"
                (Printf.sprintf
                   "the datum is reached by narrowing on this surface — \
                    'with datum as <Record> do' opens the record's fields as \
                    names; %s.Datum.%s is the record surface's spelling"
                   ns.nv_ctx field)
          | None, None ->
              script_fail line "PASC-E2308"
                (Printf.sprintf
                   "projecting %s.Datum.%s needs the script-argument record \
                    surface: declare 'params <Name>: ScriptContext of \
                    <Record>' (and a 'plutus v1|v2|v3' line)"
                   dsel field)
          | None, Some sr ->
              if not (String.equal context sr.sr_ctx_name) then
                script_fail line "PASC-E2308"
                  (Printf.sprintf
                     "%S is not the context parameter (bound as %S by the \
                      params line)"
                     context sr.sr_ctx_name)
              else if not (String.equal dctx sr.sr_ctx_name) then
                script_fail line "PASC-E2308"
                  (Printf.sprintf
                     "%S is not the context parameter (bound as %S by the \
                      params line)"
                     dctx sr.sr_ctx_name)
              else if not (String.equal (canon dsel) "datum") then
                script_fail line "PASC-E2308"
                  (Printf.sprintf
                     "%S is not a projection of the script argument (the \
                      datum is %s.Datum.<field>)"
                     dsel sr.sr_ctx_name)
              else (
                script_ctx_used := true;
                match sr.sr_datum_fields with
                | None ->
                    script_fail line "PASC-E2313"
                      (Printf.sprintf
                         "%s.Datum.%s: the params line does not name a datum \
                          record — declare 'params %s: ScriptContext of \
                          <Record>' to read it"
                         sr.sr_ctx_name field sr.sr_ctx_name)
                | Some (fields, record) ->
                    let index =
                      script_datum_field_index ~line ~field ~element
                        ~accepts ~fields ~record
                    in
                    match canonical with
                    | "tx", "signedby" ->
                        Require_cardano (Cardano_signed_by_datum (field, index))
                    | _ ->
                        Require_cardano
                          (Cardano_validity_datum (field, index))))
      | _ ->
          script_fail line "PASC-E2308"
            (Printf.sprintf
               "unknown require path %s.%s(%s.%s.%s) (record-surface forms: \
                %s.Tx.SignedBy(<Name>.Datum.<field>) | \
                %s.Validity.StartsAtOrAfter(<Name>.Datum.<field>))"
               owner method_name dctx dsel field context context)
    }
  (** Ident-operand canonical require: dispatches on the canonical path.
      Legacy surface: [Context.Tx.SignedBy(<pkh>)] keeps its literal signer.
      Record surface: the operand must be the bound redeemer — a literal
      signer ident would silently bake a name (and a typo of the binding
      would become that literal), so literals are located errors here. The
      Validity twin reads an [int]-bound redeemer.
      Narrowing surface: the operand is a name an enclosing narrowing
      opened, resolved (or refused as unresolved — never read as a
      literal) by the narrowing pass after the body parses. [redeemer] is
      a keyword, so the operand rule takes it as the name a
      [ctx.redeemer] narrowing opens. *)
  | REQUIRE context = IDENT DOT owner = IDENT DOT method_name = IDENT
  LPAREN operand = narrow_operand RPAREN
    {
      let line = $startpos(operand).Lexing.pos_lnum in
      Require_cardano
        (ident_operand_cardano ~line ~context ~owner ~method_name ~operand)
    }
  | REQUIRE context = IDENT DOT validity = IDENT DOT method_name = IDENT
      LPAREN n = INT RPAREN
    {
      (match (!current_narrow_surface, !current_script_record) with
       | Some ns, _ ->
           script_fail ($startpos(n).Lexing.pos_lnum) "PASC-E2308"
             (Printf.sprintf
                "a literal validity bound is not part of the narrowing \
                 surface — read a name a narrowing opened ('with datum as \
                 <Record> do' or 'with %s.redeemer as PosixTime do')"
                ns.nv_ctx)
       | None, Some sr ->
           script_fail ($startpos(n).Lexing.pos_lnum) "PASC-E2308"
             (Printf.sprintf
                "a literal validity bound is not part of the script-argument \
                 record surface — read the datum (%s.Datum.<field>) or an \
                 int redeemer ('redeemer <name>: int')"
                sr.sr_ctx_name)
       | None, None -> ());
      validate_canonical_component ~path:"Context.Validity.StartsAtOrAfter"
        ~expected:"context" context;
      validate_canonical_component ~path:"Context.Validity.StartsAtOrAfter"
        ~expected:"validity" validity;
      validate_canonical_component ~path:"Context.Validity.StartsAtOrAfter"
        ~expected:"startsatorafter" method_name;
      Require_cardano (Cardano_validity_starts_at_or_after n)
    }
  | REQUIRE context = IDENT DOT tx = IDENT DOT method_name = IDENT
      LPAREN addr = IDENT COMMA n = INT RPAREN
    {
      (match !current_narrow_surface with
       | Some ns ->
           script_fail ($startpos(addr).Lexing.pos_lnum) "PASC-E2308"
             (Printf.sprintf
                "the narrowing surface reads %s.tx.SignedBy(<name>) and \
                 %s.tx.Validity.StartsAtOrAfter(<name>) with names opened by \
                 'with … as … do'; literal-operand forms are not part of it"
                ns.nv_ctx ns.nv_ctx)
       | None -> ());
      validate_canonical_component ~path:"Context.Tx.ValuePaidToAtLeast"
        ~expected:"context" context;
      validate_canonical_component ~path:"Context.Tx.ValuePaidToAtLeast"
        ~expected:"tx" tx;
      validate_canonical_component ~path:"Context.Tx.ValuePaidToAtLeast"
        ~expected:"valuepaidtoatleast" method_name;
      Require_cardano (Cardano_value_paid_to_at_least (addr, n))
    }
  | REQUIRE context = IDENT DOT tx = IDENT DOT method_name = IDENT
      LPAREN threshold = INT COMMA authorized = separated_nonempty_list(COMMA, IDENT)
      RPAREN
    {
      (match !current_narrow_surface with
       | Some ns ->
           script_fail ($startpos(threshold).Lexing.pos_lnum) "PASC-E2308"
             (Printf.sprintf
                "the narrowing surface reads %s.tx.SignedBy(<name>) and \
                 %s.tx.Validity.StartsAtOrAfter(<name>) with names opened by \
                 'with … as … do'; literal-operand forms are not part of it"
                ns.nv_ctx ns.nv_ctx)
       | None -> ());
      validate_canonical_component ~path:"Context.Tx.SignerCountAtLeast"
        ~expected:"context" context;
      validate_canonical_component ~path:"Context.Tx.SignerCountAtLeast"
        ~expected:"tx" tx;
      validate_canonical_component ~path:"Context.Tx.SignerCountAtLeast"
        ~expected:"signercountatleast" method_name;
      Require_cardano (Cardano_signer_count_at_least (threshold, authorized))
    }
  | REQUIRE_TRUE { Require (Bool true, "require-true") }
  | REQUIRE_FALSE { Require (Bool false, "require-false") }
  | REQUIRE_EQ a = operand b = operand
    { Require (Eq (a, b), "require-eq") }
  (** Incomplete arity: prefer this reduce over shifting into the next
      statement so the diagnostic names the require line, not [accept]. *)
  | REQUIRE_EQ _a = operand
    {
      script_fail $startpos.Lexing.pos_lnum "PASC-E2001"
        "require-eq needs two operands"
    }
  | REQUIRE_NE a = operand b = operand
    { Require (Ne (a, b), "require-ne") }
  | REQUIRE_LT a = operand b = operand
    { Require (Lt (a, b), "require-lt") }
  | REQUIRE_LE a = operand b = operand
    { Require (Le (a, b), "require-le") }
  (** [a > b] ≡ [b < a]; [a ≥ b] ≡ [b ≤ a] (residual PLt/PLte only). *)
  | REQUIRE_GT a = operand b = operand
    { Require (Lt (b, a), "require-gt") }
  | REQUIRE_GE a = operand b = operand
    { Require (Le (b, a), "require-ge") }
  (** [lo ≤ x ≤ hi] as [require-le lo x and require-le x hi]. *)
  | REQUIRE_BETWEEN lo = operand x = operand hi = operand
    {
      Seq
        ( Require (Le (lo, x), "require-between-lo"),
          Require (Le (x, hi), "require-between-hi") )
    }
  | REQUIRE_SCHEMA_LOCK hex = IDENT
    { Require (Bool false, "schema-lock:" ^ String.lowercase_ascii hex) }
  | REQUIRE_LEN name = IDENT n = INT
    {
      match List.assoc_opt name !current_bounds with
      | None ->
          failwith
            (Printf.sprintf
               "PasCard parse: require-len unknown bound %S (declare with \
                'bound %s <max>')"
               name name)
      | Some max_len ->
          if n < 0 then
            failwith "PasCard parse: require-len length must be ≥ 0"
          else if n > max_len then
            Require
              ( Bool false,
                Printf.sprintf "BOUND_EXCEEDED: %s len %d > max %d" name n
                  max_len )
          else Require (Bool true, "require-len")
    }
  | THRESHOLD need = operand OF present = operand
    {
      (* Multi-sig / treasury: need ≤ present (residual PLte when Vars). *)
      Require (Le (need, present), "threshold")
    }
  | LOVELACE_LEQ need = INT have = INT
    {
      RequireLovelaceLeq
        { need; have; message = "lovelace-insufficient" }
    }
  | REQUIRE_VALUE_LEQ need = INT have = INT
    {
      RequireValueLeq
        {
          need_lovelace = need;
          have_lovelace = have;
          need_assets = [];
          have_assets = [];
          message = "value-insufficient";
        }
    }
  ;

legacy_pkh:
  | id = IDENT { id }
  | quoted = STRING { quoted }
  ;

legacy_pkhs:
  | pkh = legacy_pkh { [ pkh ] }
  | pkh = legacy_pkh rest = legacy_pkhs { pkh :: rest }
  ;

(** [require-eq a b and require-le c d and …] — desugars to nested [Seq]. *)
require_chain:
  | r = simple_require { r }
  | r = simple_require AND rest = require_chain { Seq (r, rest) }
  ;

stmt:
  | ACCEPT { Accept }
  | REJECT msg = reject_words { Reject msg }
  | REJECT LPAREN msg = STRING RPAREN { Reject msg }
  | CALL f = IDENT args = call_args { Call_stmt (f, args) }
  | REQUIRE LPAREN e = wirth_expr RPAREN { Require (e, "require") }
  | r = require_chain { r }
  | IF c = wirth_expr THEN opt_sep th = stmt ELSE opt_sep el = stmt
    { If (c, th, el) }
  | IF c = wirth_expr THEN opt_sep th = stmt
    { If (c, th, Accept) }
  | BEGIN_KW opt_sep items = semi_body_items END_KW
    {
      match items with
      | [] ->
          failwith
            "PasCard parse: PASC-E2002: empty begin-end compound"
      | _ -> assemble_body items
    }
  | IF_TRUE_ACCEPT { If (Bool true, Accept, Reject "else") }
  | IF_EQ_ACCEPT a = operand b = operand
    { If (Eq (a, b), Accept, Reject "else") }
  | IF_NE_ACCEPT a = operand b = operand
    { If (Ne (a, b), Accept, Reject "else") }
  | IF_GT_ACCEPT a = operand b = operand
    { If (Lt (b, a), Accept, Reject "else") }
  | IF_GE_ACCEPT a = operand b = operand
    { If (Le (b, a), Accept, Reject "else") }
  | IF_EQ a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Eq (a, b), th, el) }
  | IF_EQ a = operand b = operand nl th = arm_body END_IF
    { If (Eq (a, b), th, Reject "else") }
  | IF_NE a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Ne (a, b), th, el) }
  | IF_NE a = operand b = operand nl th = arm_body END_IF
    { If (Ne (a, b), th, Reject "else") }
  | IF_LT a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Lt (a, b), th, el) }
  | IF_LT a = operand b = operand nl th = arm_body END_IF
    { If (Lt (a, b), th, Reject "else") }
  | IF_LE a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Le (a, b), th, el) }
  | IF_LE a = operand b = operand nl th = arm_body END_IF
    { If (Le (a, b), th, Reject "else") }
  | IF_GT a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Lt (b, a), th, el) }
  | IF_GT a = operand b = operand nl th = arm_body END_IF
    { If (Lt (b, a), th, Reject "else") }
  | IF_GE a = operand b = operand nl th = arm_body ELSE nl el = arm_body END_IF
    { If (Le (b, a), th, el) }
  | IF_GE a = operand b = operand nl th = arm_body END_IF
    { If (Le (b, a), th, Reject "else") }
  | CASE scrut = operand nl arms = when_arms other = otherwise_opt END_CASE
    {
      if arms = [] then
        script_fail $startpos.Lexing.pos_lnum "PASC-E2001"
          "case needs at least one when arm";
      let has_otherwise = match other with Some _ -> true | None -> false in
      (* Exhaustiveness check sees patterns without the bind lists. *)
      let arms_for_check =
        List.map (fun (p, _binds, b) -> (p, b)) arms
      in
      check_case_exhaustiveness ~has_otherwise arms_for_check;
      let o =
        match other with Some s -> s | None -> Reject "case-no-match"
      in
      build_case ~scrut ~raw_arms:arms ~otherwise:o
    }
  (** W6-012: Wirth [case scrut of pat: stmt; … else stmt; end] dual-parse.
      Arms are [pat : stmt] separated by [;]/newlines; an optional
      [else stmt] arm is the default; the construct closes with bare [end]
      ([END_KW]). Uses token [OF] (same as threshold-of) — not a second [of]
      keyword. Same AST as the [case]/[when]/[end-case] form. *)
  | CASE scrut = wirth_expr OF opt_sep arms = of_arms opt_sep other = of_else_opt
    opt_sep END_KW
    {
      let has_otherwise = match other with Some _ -> true | None -> false in
      validate_wirth_case_arms ~has_otherwise arms;
      let arms =
        List.map
          (fun (pat, binds, body) ->
            (resolve_wirth_case_pattern pat binds, binds, body))
          arms
      in
      let o =
        match other with Some s -> s | None -> Reject "case-no-match"
      in
      Case
        {
          scrut;
          arms = List.map (fun (pat, _, body) -> (pat, body)) arms;
          default = o;
        }
    }
  | CASE context = IDENT DOT REDEEMER OF opt_sep
      arms = of_arms opt_sep other = of_else_opt opt_sep END_KW
    {
      (match !current_script_record with
       | Some sr when String.equal context sr.sr_ctx_name ->
           script_ctx_used := true
       | _ -> ());
      let has_otherwise = match other with Some _ -> true | None -> false in
      validate_wirth_case_arms ~has_otherwise arms;
      let arms =
        List.map
          (fun (pat, binds, body) ->
            (resolve_wirth_case_pattern pat binds, binds, body))
          arms
      in
      let o = match other with Some s -> s | None -> Reject "case-no-match" in
      let scrut =
        Ast.Context_redeemer { context; projection = "Redeemer" }
      in
      Case
        {
          scrut;
          arms = List.map (fun (pat, _, body) -> (pat, body)) arms;
          default = o;
        }
    }
  (** m8 narrowing: [with <subject> as <claim> do <stmt>] — Pascal's [with],
      which opens a record into scope, with [as] adding the proof
      obligation. The body is one statement, so a multi-statement body is
      the usual [begin … end] and the narrowing's scope is bounded by it;
      nested narrowings parse as a [with] body directly, as in the design
      example. *)
  | WITH subject = with_subject AS claim = with_claim DO opt_sep body = stmt
    { Narrow { nw_subject = subject; nw_claim = claim; nw_body = body } }
  ;

(** What a narrowing narrows: a projection of the script argument
    ([ctx.script] / [ctx.redeemer]) or a name an enclosing narrowing opened
    ([datum]). The selector is checked against [Ledger_v3.script_context]
    by the resolver, not here — the grammar only carries the spelling. *)
with_subject:
  | root = IDENT DOT sel = IDENT
    { Narrow_path
        { root; selector = sel; line = $startpos(root).Lexing.pos_lnum } }
  | root = IDENT DOT REDEEMER
    { Narrow_path
        { root; selector = "redeemer";
          line = $startpos(root).Lexing.pos_lnum } }
  | name = IDENT
    { Narrow_name { name; line = $startpos(name).Lexing.pos_lnum } }
  ;

(** What a narrowing proves: a ScriptInfo variant (the six purpose words —
    ledger types are supplied by the version, a source cannot declare
    them), or a name — a declared record for a datum narrowing, an element
    word for a redeemer narrowing; which one depends on the subject, so
    the resolver decides. *)
with_claim:
  | SPENDING { Claim_variant "Spending" }
  | MINTING { Claim_variant "Minting" }
  | REWARDING { Claim_variant "Rewarding" }
  | CERTIFYING { Claim_variant "Certifying" }
  | VOTING { Claim_variant "Voting" }
  | PROPOSING { Claim_variant "Proposing" }
  | id = IDENT { Claim_name id }
  ;

(** An operand name of a narrowing-surface require. [redeemer] is a
    reserved word, so it needs its own case: it is the name the
    [with <ctx>.redeemer as … do] narrowing opens. *)
narrow_operand:
  | id = IDENT { id }
  | REDEEMER { "redeemer" }
  ;

(** W6-012: [pat : stmt] arms for [case … of … end], separated by [;]/nl.
      The pattern reuses [when_pat] (int | var | Tag(bind)). *)
of_arm:
  | pat = when_pat COLON body = arm_body { let (pe, binds) = pat in (pe, binds, body) }
  ;

of_arms:
  | { [] }
  | a = of_arm seps rest = of_arms { a :: rest }
  | a = of_arm { [ a ] }
  ;

of_else_opt:
  | { None }
  | ELSE seps body = arm_body { Some body }
  | ELSE body = arm_body { Some body }
  ;

(** Pattern: int | var | tag | [tag(bind,bind,…)] payload form. Binds are
    captured as [(bind_name, bind_expr)] so [resolve_case_arms] can attach
    0-based field indices to [When_arm] patterns. *)
when_pat:
  | p = operand { (p, []) }
  | MINUS n = INT { (Int (-n), []) }
  | tag = IDENT LPAREN binds = separated_nonempty_list(COMMA, IDENT) RPAREN
    { (Var tag, List.map (fun n -> (n, Var n)) binds) }
  ;

when_arms:
  | { [] }
  | WHEN pat = when_pat nl body = arm_body rest = when_arms
    { let (pe, binds) = pat in (pe, binds, body) :: rest }
  ;

otherwise_opt:
  | { None }
  | OTHERWISE nl body = arm_body { Some body }
  ;

(* Arm bodies: non-empty list of lets + full [stmt] (nested if/case allowed).
   Closers ELSE / END_IF / WHEN / OTHERWISE / END_CASE remain for the parent
   because they are not valid [arm_item] starts. *)
arm_body:
  | items = arm_items
    {
      match items with
      | [] -> failwith "PasCard parse: empty block body"
      | _ -> assemble_body items
    }
  ;

(* Prefer multi-item list; allow trailing newline after last item so
   WHEN/OTHERWISE/ELSE/END_* closers remain for the parent. *)
arm_items:
  | item = arm_item NEWLINE rest = arm_items { item :: rest }
  | item = arm_item NEWLINE { [ item ] }
  | item = arm_item { [ item ] }
  ;

(** Nested control uses full [stmt] (if-eq/case blocks), not only scalars. *)
arm_item:
  | LET id = IDENT EQ e = expr { Bind (id, e) }
  | s = stmt { Stmt s }
  ;

operand:
  | n = INT { Int n }
  | id = IDENT { Var id }
  | TRUE { Bool true }
  | FALSE { Bool false }
  ;

reject_words:
  | { "reject" }
  | w = word rest = words { String.concat " " (w :: rest) }
  ;

words:
  | { [] }
  | w = word rest = words { w :: rest }
  ;

word:
  | id = IDENT { id }
  | n = INT { string_of_int n }
  ;
