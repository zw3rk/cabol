(** A4g-S1 — additive composable ScriptContext CPS fragments. *)

open Cabol_cps

module A = Cabol_common.Ast
module P = Cabol_common.Plutus_v3
module C = Cps_ast

(* Historical teaching bound was 8. It is not a language or ledger limit.
   Author-declared MAX n, when supplied, is a remaining-counter; omitting MAX
   walks until the list is null (execution units are the real stop). *)

type list_bound =
  | Walk_unbounded
  | Walk_at_most of Z.t

type remaining_counter_names = {
  remaining : string;
  remaining2 : string;
  decrement_k : string;
  bound_k : string;
  over_bound : string;
}

type site = {
  stable_name : string;
  loc : A.loc;
}

type scope = { stable_name : string }

type error = {
  code : string;
  message : string;
}

type evidence = {
  name : string;
  loc : A.loc;
  use_site : bool;
}

(** S-02: which script purpose a finalized route claims.

    The gate proves the ScriptInfo constructor and arity for exactly this
    purpose, so a Spending route rejects a Minting context and a Minting route
    rejects a Spending one. *)
type guard_purpose =
  | Guard_spending
  | Guard_minting
  | Guard_rewarding
  | Guard_certifying
  | Guard_voting
  | Guard_proposing

(** S-02: what a finalized route must prove about ScriptInfo.

    Recorded by each public entry point and discharged once, by {!term}, as a
    prefix that dominates the whole body. In-context fragments stay
    unfinalized and carry no guard, so a guard is emitted exactly once per
    finalized program. *)
type spending_guard = {
  guard_context_var : string;
  guard_site : site;
  guard_reject : string;
  guard_purpose : guard_purpose;
  (** [true] only for an explicit [declare_purpose]. Other entry points have
      their own generated business-leg names and keep their frozen mapping
      inventory unchanged. *)
  map_generated_names : bool;
}

(** Ledger-context opt-out for the envelope decodes and the discharged
    purpose gate (lane 96 r4, ruling 18). Every entry point below
    defaults to [`All], so the checked artifacts are unchanged; a
    frontend proving the same verdicts without the ledger-context
    class passes [`Purpose_tag_only], and the decode proves raw
    projections (faulting builtins on malformed shapes) while the gate
    proves only the purpose tag. *)
type ledger_checks = Purpose_gate.ledger_checks

type fragment = {
  scope : scope;
  body : C.term;
  evidence : evidence list;
  generated_names : string list;
  owner : unit ref option;
  spending_guard : spending_guard option;
  (* Lane 96 r4 item 2b: a recorded spent-output-reference intent. [None]
     everywhere except a fragment wrapped in [with_spent_ref_checked],
     which records [Some (site, reject)]; [term] discharges it fused into
     the purpose gate's ScriptInfo walk instead of a separate fragment
     re-decoding ScriptContext/ScriptInfo around the gate. *)
  spent_ref : (site * string) option;
  (* S-02: the context variable this fragment decoded, if it decoded one.
     [term] uses it to tell a program that deliberately reads no context
     (which needs no purpose gate) from one that reads a context and forgot
     the gate (which is the S-02 defect). Without this, a missing guard and
     an unneeded guard are the same value and finalize identically. *)
  decoded_context : string option;
}

type constr_branch = {
  constr_tag : int;
  constr_arity : int;
  constr_site : site;
  constr_branch : fragment;
}

type decoded_context = {
  owner : unit ref;
  purpose : guard_purpose;
  scope : scope;
  context_var : string;
  projection_site : site option;
  raw_context_fields : string;
  raw_redeemer : string;
  raw_outputs : string;
  raw_valid_range : string;
  raw_signatories : string;
}

(** A Spending datum whose Maybe envelope, constructor tag, and complete field
    list have been validated inside one [decoded_context].  The raw field list
    is private so a caller can only consume it through the checked projection
    API below.  [maybe_tag] names the already-bound integer tag of the Maybe
    wrapper, so a selected arm can retain an explicit [Nothing] predicate on
    the shared wrapper without re-walking ScriptContext. *)
type decoded_datum = {
  owner : unit ref;
  scope : scope;
  context_var : string;
  raw_fields : string;
  maybe_tag : string;
  constr_arity : int;
}

let ( let* ) = Result.bind

let error_code e = e.code
let error_message e = e.message

let error ~code message = Error { code; message }

let validate_optional_z_max ~code ~label ~minimum = function
  | None -> Ok Walk_unbounded
  | Some n when Z.lt n (Z.of_int minimum) ->
      error ~code (Printf.sprintf "A4g %s must be at least %d" label minimum)
  | Some n -> Ok (Walk_at_most n)

let validate_optional_max ~code ~label ~minimum maximum =
  validate_optional_z_max ~code ~label ~minimum (Option.map Z.of_int maximum)

let make_scope stable_name =
  if String.trim stable_name = "" then
    error ~code:"A4G-E-SCOPE" "A4g scope must not be empty"
  else Ok { stable_name }

let scope = make_scope

let valid_loc (loc : A.loc) =
  String.trim loc.filename <> ""
  && loc.line_start >= 1
  && loc.line_end >= loc.line_start
  && loc.col_start >= 0
  && loc.col_end >= loc.col_start

let validate_scope scope =
  if String.trim scope.stable_name = "" then
    error ~code:"A4G-E-SCOPE" "A4g scope must not be empty"
  else Ok ()

let validate_site (site : site) =
  if String.trim site.stable_name = "" then
    error ~code:"A4G-E-SITE" "A4g site stable_name must not be empty"
  else if not (valid_loc site.loc) then
    error ~code:"A4G-E-SITE"
      (Printf.sprintf "A4g site %S has an invalid source location"
         site.stable_name)
  else Ok ()

let validate_context context_var =
  if String.trim context_var = "" then
    error ~code:"A4G-E-CONTEXT" "A4g context variable must not be empty"
  else
    let has_whitespace = ref false in
    String.iter
      (fun c -> if Char.code c <= 32 then has_whitespace := true)
      context_var;
    if !has_whitespace then
      error ~code:"A4G-E-CONTEXT"
        "A4g context variable must not contain whitespace"
    else Ok ()

let validate_message label message =
  if message = "" then
    error ~code:"A4G-E-MESSAGE"
      (Printf.sprintf "A4g %s message must not be empty" label)
  else Ok ()

(* Backend_input.No_fields is an invariant of these fragments, not merely a
   property of the current constructors.  Validate the complete supplied
   continuation before composing it so a future fragment implementation
   cannot smuggle a field selection into the shared builder. *)
let rec validate_no_fields_term (term : C.term) =
  let rec validate_terms terms =
    match terms with
    | [] -> Ok ()
    | term :: rest ->
        let* () = validate_no_fields_term term in
        validate_terms rest
  in
  match term with
  | C.TLocated (_, term) -> validate_no_fields_term term
  | C.TValue _ | C.TVar _ | C.TError _ -> Ok ()
  | C.TSelect (_, field) ->
      error ~code:"A4G-E-FIELD-SELECT"
        (Printf.sprintf
           "A4g fragment contains field selection TSelect .%s under No_fields"
           field)
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      let* () = validate_no_fields_term value in
      validate_no_fields_term body
  | C.TApp (fn, args) ->
      let* () = validate_no_fields_term fn in
      validate_terms args
  | C.TContApp (_, args) -> validate_terms args
  | C.TPrimApp (_, args, _) -> validate_terms args
  | C.TIf (condition, when_true, when_false) ->
      let* () = validate_no_fields_term condition in
      let* () = validate_no_fields_term when_true in
      validate_no_fields_term when_false
  | C.THalt body -> validate_no_fields_term body

let span (site : site) : Cps_builder.span =
  {
    filename = site.loc.filename;
    line_start = site.loc.line_start;
    line_end = site.loc.line_end;
    col_start = site.loc.col_start;
    col_end = site.loc.col_end;
  }

(* Encode every input byte as a fixed-width token that survives the UPLC
   printer's name sanitisation.  Encoding every byte, including letters and
   digits, avoids collisions such as ["x2d"] versus ["-"]. *)
let encode_name text =
  let b = Buffer.create (String.length text * 3) in
  String.iter
    (fun c ->
      let n = Char.code c in
      Buffer.add_string b (Printf.sprintf "x%02x" n))
    text;
  Buffer.contents b

type builder = {
  scope : scope;
  context_var : string;
  downstream : fragment;
  used : (string, unit) Hashtbl.t;
  reserved : (string, unit) Hashtbl.t;
  mutable local_evidence : evidence list;
  mutable local_generated : string list;
}

(* Private binders occur in the emitted term, so they use the same legal
   identifier alphabet as public UPLC names.  Allocation is local to one
   construction and considers both the downstream CPS term and all public
   evidence already reserved by this builder. *)
let private_name_candidates =
  [ "a4g0"; "a4g1"; "a4g2"; "a4g3"; "a4g4"; "a4g5"; "a4g6"; "a4g7" ]

let rec reserve_term_names reserved = function
  | C.TLocated (_, term) -> reserve_term_names reserved term
  | C.TValue _ | C.TError _ -> ()
  | C.TVar name -> Hashtbl.replace reserved name ()
  | C.TLet (name, value, body) ->
      Hashtbl.replace reserved name ();
      reserve_term_names reserved value;
      reserve_term_names reserved body
  | C.TLetCont (name, params, body, rest) ->
      Hashtbl.replace reserved name ();
      List.iter (fun param -> Hashtbl.replace reserved param ()) params;
      reserve_term_names reserved body;
      reserve_term_names reserved rest
  | C.TApp (fn, args) ->
      reserve_term_names reserved fn;
      List.iter (reserve_term_names reserved) args
  | C.TContApp (name, args) ->
      Hashtbl.replace reserved name ();
      List.iter (reserve_term_names reserved) args
  | C.TPrimApp (_, args, continuation) ->
      Hashtbl.replace reserved continuation ();
      List.iter (reserve_term_names reserved) args
  | C.TIf (condition, when_true, when_false) ->
      reserve_term_names reserved condition;
      reserve_term_names reserved when_true;
      reserve_term_names reserved when_false
  | C.TSelect (term, _) | C.THalt term -> reserve_term_names reserved term

let private_name_taken b name =
  Hashtbl.mem b.used name || Hashtbl.mem b.reserved name

let fresh_private b ~preferred =
  let candidates =
    preferred
    :: List.filter (fun candidate -> candidate <> preferred)
         private_name_candidates
  in
  let rec choose = function
    | candidate :: rest when private_name_taken b candidate -> choose rest
    | candidate :: _ ->
        Hashtbl.add b.reserved candidate ();
        Ok candidate
    | [] ->
        let rec fallback index =
          let candidate = Printf.sprintf "a4g%d" index in
          if private_name_taken b candidate then fallback (index + 1)
          else (
            Hashtbl.add b.reserved candidate ();
            Ok candidate)
        in
        fallback 0
  in
  choose candidates

let duplicate_name name =
  error ~code:"A4G-E-DUPLICATE-NAME"
    (Printf.sprintf "A4g generated/source-map name %S occurs more than once"
       name)

let ownership_error message = error ~code:"A4G-E-OWNERSHIP" message

let accept_downstream ~expected_owner (fragment : fragment) =
  match expected_owner, fragment.owner with
  | None, None -> Ok ()
  | Some _, None -> Ok ()
  | Some owner, Some owner' when owner' == owner -> Ok ()
  | None, Some _ ->
      ownership_error
        "A4g standalone builder cannot consume an owned fragment"
  | Some _, Some _ ->
      ownership_error "A4g fragment belongs to a different decoded context"

let accept_callback ~owner (fragment : fragment) =
  match fragment.owner with
  | None -> Ok ()
  | Some callback_owner when callback_owner == owner -> Ok ()
  | Some _ ->
      ownership_error "A4g decoded-context callback returned a foreign fragment"

let scope_mismatch expected actual =
  error ~code:"A4G-E-SCOPE-MISMATCH"
    (Printf.sprintf "A4g fragment scope %S does not match requested scope %S"
       actual.stable_name expected.stable_name)

let add_evidence b ~name ~loc ~use_site =
  if Hashtbl.mem b.used name then duplicate_name name
  else (
    Hashtbl.add b.used name ();
    b.local_evidence <- b.local_evidence @ [ { name; loc; use_site } ];
    Ok ())

(** The generated binder name for a scope/site/role/index.

    Split out of [fresh] because a caller sometimes has to know the name
    before a builder exists. [with_datum_field] hands the bound variable to a
    callback, and that callback's fragment is what the builder needs as its
    downstream — so the name has to be computable first. It is a pure
    function of values the caller already holds, and [fresh] remains the only
    thing that reserves it. *)
let binder_name ~(scope : scope) ~(site : site) ~(role : string)
    ~(index : int) =
  Printf.sprintf "a4g_%s_%s_%s_%d" (encode_name scope.stable_name)
    (encode_name site.stable_name) (encode_name role) index

let fresh b ~(role : string) ~(index : int) (site : site) =
  let name = binder_name ~scope:b.scope ~site ~role ~index in
  if Hashtbl.mem b.reserved name then duplicate_name name
  else
    let* () = add_evidence b ~name ~loc:site.loc ~use_site:true in
    b.local_generated <- b.local_generated @ [ name ];
    Ok name

(** Reserve a binder that the downstream term deliberately refers to.

    [fresh] refuses any name already present in the downstream term, which is
    correct for a temporary and wrong for a binding: [with_datum_field] exists
    precisely to introduce a name its body already mentions, so the downstream
    naming it is the intended case rather than a collision. The evidence is
    still recorded, so the binder appears in the source map like any other. *)
let bind_downstream_name b ~(role : string) ~(index : int) (site : site) =
  let name = binder_name ~scope:b.scope ~site ~role ~index in
  let* () = add_evidence b ~name ~loc:site.loc ~use_site:true in
  b.local_generated <- b.local_generated @ [ name ];
  Ok name

let add_site b (site : site) =
  add_evidence b ~name:site.stable_name ~loc:site.loc ~use_site:false

(** DEF-D-02: claim an ad-hoc derived binder name for [b].

    Some builders derive mechanical step binders from an already generated
    name (a [_m<N>] / [_s<N>] suffix) instead of going through [fresh]. The
    derived string must still respect the builder's tables: if the
    downstream term or prior evidence already uses it, the derived binder
    would silently capture that reference, so the claim refuses with the
    ordinary duplicate-name error. Claimed names are then reserved so later
    [fresh] / [fresh_private] allocations avoid them. Derived binders are
    projections of an already-recorded site, so no extra source-map evidence
    is recorded. *)
let claim_generated b name =
  if Hashtbl.mem b.used name || Hashtbl.mem b.reserved name then
    (* [duplicate_name] is already the wrapped [Error _] result. *)
    duplicate_name name
  else (
    Hashtbl.add b.reserved name ();
    Hashtbl.replace b.used name ();
    Ok ())

let builder ?(expected_owner = None) ~(scope : scope) ~(context_var : string)
    ~(success : fragment) (sites : site list) =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_no_fields_term success.body in
  let* () = accept_downstream ~expected_owner success in
  if success.scope.stable_name <> scope.stable_name then
    scope_mismatch scope success.scope
  else
    let rec validate_sites = function
      | [] -> Ok ()
      | site :: rest ->
          let* () = validate_site site in
          validate_sites rest
    in
    let* () = validate_sites sites in
    let used = Hashtbl.create 128 in
    let reserved = Hashtbl.create 2 in
    Hashtbl.add reserved context_var ();
    let b =
      {
        scope;
        context_var;
        downstream = success;
        used;
        reserved;
        local_evidence = [];
        local_generated = [];
      }
    in
    reserve_term_names reserved success.body;
    List.iter (fun e -> Hashtbl.replace b.used e.name ()) success.evidence;
    let rec add_sites = function
      | [] -> Ok b
      | site :: rest ->
          let* () = add_site b site in
          add_sites rest
    in
    add_sites sites

let finish ?(owner = None) ?spending_guard
    ?(spent_ref : (site * string) option = None) b body =
  {
    scope = b.scope;
    body;
    evidence = b.local_evidence @ b.downstream.evidence;
    generated_names = b.local_generated @ b.downstream.generated_names;
    owner;
    (* An explicit guard belongs to this entry point; otherwise inherit, so
       composing through a success continuation keeps the outermost guard. *)
    spending_guard =
      (match spending_guard with
       | Some _ as g -> g
       | None -> b.downstream.spending_guard);
    (* A recorded spent-reference intent belongs to the wrapping entry
       point; otherwise inherit, so composing through a success
       continuation keeps the outermost intent. *)
    spent_ref =
      (match spent_ref with
       | Some _ as s -> s
       | None -> b.downstream.spent_ref);
    decoded_context = b.downstream.decoded_context;
  }

let v sp name = Cps_builder.var sp name
let i sp n = Cps_builder.int sp n
let iz sp z = Cps_builder.integer sp z

(* D2 (user decision 2026-11-05): a kind probe immediately before an
   unwrap is a fault guard — at default/O3 the probe is dropped (the
   builtin faults on the wrong kind) and at -O0/-O1/-O2 the named check
   runs. The [_d2] entry points below take an explicit mandatory
   [~d2_checks] argument: AdaBasic passes
   [Cabol_common.Check_policy.d2_checks_wanted requested_optimization].
   The base entry points fix [d2_checks] to [false], which preserves
   every existing caller byte-for-byte, including the other languages
   sharing this module. Probes allocate [fresh_private] names
   (raw-private [a4g0d2_] shape, never the public [a4g_] evidence
   namespace), so the public generated-name set is untouched; with
   [d2_checks = false] the builder is untouched and the emitted term
   is identical. *)
(* Pure core of {!d2_kind_probe} over preallocated binders, for call
   sites (the paid legs' [wrap_outputs]) that can only build pure terms
   where the probe must sit. *)
let d2_kind_check sp ~kind_k ~kind ~value ~want ~reject body =
  Cps_builder.letcont sp kind_k [ kind ]
    (Cps_builder.if_ sp (v sp kind) body (Cps_builder.error sp reject))
    (Cps_builder.prim sp C.PChooseData
       [ v sp value;
         Cps_builder.bool sp (want = 0);
         Cps_builder.bool sp (want = 1);
         Cps_builder.bool sp (want = 2);
         Cps_builder.bool sp (want = 3);
         Cps_builder.bool sp (want = 4);
         Cps_builder.bool sp (want = 5) ]
       kind_k)

let d2_kind_probe b sp ~label ~value ~want ~reject body =
  let* kind_k = fresh_private b ~preferred:("a4g0d2_" ^ label ^ "_kind_k") in
  let* kind = fresh_private b ~preferred:("a4g0d2_" ^ label ^ "_kind") in
  Ok (d2_kind_check sp ~kind_k ~kind ~value ~want ~reject body)

(* D2 companion: the list must be non-empty before a head/tail step, else
   the named reject. Same opt-in contract as [d2_kind_probe]. *)
let d2_nonempty b sp ~label ~xs ~reject body =
  let* null_k =
    fresh_private b ~preferred:("a4g0d2_" ^ label ^ "_null_k")
  in
  let* is_null =
    fresh_private b ~preferred:("a4g0d2_" ^ label ^ "_is_null")
  in
  Ok
    (Cps_builder.letcont sp null_k [ is_null ]
       (Cps_builder.if_ sp (v sp is_null)
          (Cps_builder.error sp reject) body)
       (Cps_builder.prim sp C.PNullList [ v sp xs ] null_k))
let bytes sp value = Cps_builder.value sp (C.VByteString (Bytes.copy value))

let lambda name body =
  C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar name; body ])

let fix_term body = C.TApp (C.TValue (C.VBuiltin "fix"), [ body ])

(** [self xs ?remaining ?found walk] as a Z-combinator. *)
let fix_list_walk ~self ~xs ?remaining ?found walk =
  let rec wrap names body =
    match names with
    | [] -> body
    | name :: rest -> lambda name (wrap rest body)
  in
  let inner_names =
    (match remaining with None -> [] | Some remaining -> [ remaining ])
    @ (match found with None -> [] | Some found -> [ found ])
  in
  fix_term (lambda self (lambda xs (wrap inner_names walk)))

let list_walk_advance ~sp ~self ~xs ~tail_k ~tail ~next_args
    (counter : remaining_counter_names option) =
  match counter with
  | None ->
      Cps_builder.letcont sp tail_k [ tail ]
        (C.TApp (C.TVar self, v sp tail :: next_args))
        (Cps_builder.prim sp C.PTailList [ v sp xs ] tail_k)
  | Some r ->
      Cps_builder.letcont sp tail_k [ tail ]
        (Cps_builder.letcont sp r.decrement_k [ r.remaining2 ]
           (C.TApp
              (C.TVar self, [ v sp tail; v sp r.remaining2 ] @ next_args))
           (Cps_builder.prim sp C.PSub [ v sp r.remaining; i sp 1 ]
              r.decrement_k))
        (Cps_builder.prim sp C.PTailList [ v sp xs ] tail_k)

let list_walk_null ?overflow_sp ~sp ~xs ~null_k ~is_nil ~on_null ~on_element
    ~reject_term
    (counter : remaining_counter_names option) =
  let overflow_sp = Option.value ~default:sp overflow_sp in
  match counter with
  | None ->
      Cps_builder.letcont sp null_k [ is_nil ]
        (Cps_builder.if_ sp (v sp is_nil) on_null on_element)
        (Cps_builder.prim sp C.PNullList [ v sp xs ] null_k)
  | Some r ->
      Cps_builder.letcont sp null_k [ is_nil ]
        (Cps_builder.if_ sp (v sp is_nil) on_null
           (Cps_builder.letcont overflow_sp r.bound_k [ r.over_bound ]
              (Cps_builder.if_ overflow_sp (v overflow_sp r.over_bound)
                 reject_term on_element)
              (Cps_builder.prim overflow_sp C.PLte
                 [ v overflow_sp r.remaining; i overflow_sp 0 ]
                 r.bound_k)))
        (Cps_builder.prim sp C.PNullList [ v sp xs ] null_k)

let start_list_walk ~sp ~loop ~xs_term extra = function
  | Walk_unbounded -> C.TApp (C.TVar loop, xs_term :: extra)
  | Walk_at_most n -> C.TApp (C.TVar loop, (xs_term :: iz sp n :: extra))

type context_names = {
  sc_uc_k : string;
  sc_pair : string;
  sc_snd_k : string;
  sc_fields : string;
  txinfo_k : string;
  txinfo : string;
  ti_uc_k : string;
  ti_pair : string;
  ti_snd_k : string;
  ti_fields : string;
}

let context_names b site =
  let* sc_uc_k = fresh b ~role:"context_unconstr_k" ~index:0 site in
  let* sc_pair = fresh b ~role:"context_pair" ~index:0 site in
  let* sc_snd_k = fresh b ~role:"context_snd_k" ~index:0 site in
  let* sc_fields = fresh b ~role:"context_fields" ~index:0 site in
  let* txinfo_k = fresh b ~role:"txinfo_head_k" ~index:0 site in
  let* txinfo = fresh b ~role:"txinfo" ~index:0 site in
  let* ti_uc_k = fresh b ~role:"txinfo_unconstr_k" ~index:0 site in
  let* ti_pair = fresh b ~role:"txinfo_pair" ~index:0 site in
  let* ti_snd_k = fresh b ~role:"txinfo_snd_k" ~index:0 site in
  let* ti_fields = fresh b ~role:"txinfo_fields" ~index:0 site in
  Ok
    {
      sc_uc_k;
      sc_pair;
      sc_snd_k;
      sc_fields;
      txinfo_k;
      txinfo;
      ti_uc_k;
      ti_pair;
      ti_snd_k;
      ti_fields;
    }

(* Emit exactly [n] PTailList operations and then apply [k]. *)
let rec tails b site ~(from_var : string) ~(n : int) ~(k : string) =
  if n <= 0 then Ok (Cps_builder.cont_app (span site) k [ v (span site) from_var ])
  else
    let* next_k = fresh b ~role:"context_tail_k" ~index:n site in
    let* next = fresh b ~role:"context_tail" ~index:n site in
    let* body = tails b site ~from_var:next ~n:(n - 1) ~k in
    Ok
      (Cps_builder.letcont (span site) next_k [ next ] body
         (Cps_builder.prim (span site) C.PTailList [ v (span site) from_var ] next_k))

(* Check a Data constructor field list without projecting from it.  The fixed
   tail chain fails closed on short lists; its single lazy null check rejects
   excess fields without traversing them. *)
let[@warning "-16"] validate_exact_list b site ~(label : string)
    ~(from_var : string) ~(expected : int) ~(reject : string)
    ?(d2_checks = false) ~(body : C.term) =
  let sp = span site in
  let rec build from_var n =
    if n <= 0 then
      let* null_k =
        fresh b ~role:("shape_" ^ label ^ "_null_k") ~index:0 site
      in
      let* is_null =
        fresh b ~role:("shape_" ^ label ^ "_is_null") ~index:0 site
      in
      Ok
        (Cps_builder.letcont sp null_k [ is_null ]
           (Cps_builder.if_ sp (v sp is_null) body
              (Cps_builder.error sp reject))
           (Cps_builder.prim sp C.PNullList [ v sp from_var ] null_k))
    else
      let* tail_k =
        fresh b ~role:("shape_" ^ label ^ "_tail_k") ~index:n site
      in
      let* tail =
        fresh b ~role:("shape_" ^ label ^ "_tail") ~index:n site
      in
      let* rest = build tail (n - 1) in
      let step =
        Cps_builder.letcont sp tail_k [ tail ] rest
          (Cps_builder.prim sp C.PTailList [ v sp from_var ] tail_k)
      in
      (* D2: null-prove every tail step, so a short list rejects by
         name at -O0/-O1/-O2 instead of faulting the tail builtin.
         At default/O3 the raw step stands. *)
      if d2_checks then
        d2_nonempty b sp ~label:("shape_" ^ label) ~xs:from_var ~reject:reject
          step
      else Ok step
  in
  build from_var expected

(* D2 null-proven fixed tail chain: exactly [n] tails, each preceded by
   a non-emptiness check rejecting [reject]. Used by the datum field
   projection; every other [tails] caller keeps the raw chain. *)
let tails_checked b site ~label ~reject ~(from_var : string) ~(n : int)
    ~(k : string) =
  let sp = span site in
  let rec build from_var n =
    if n <= 0 then Ok (Cps_builder.cont_app sp k [ v sp from_var ])
    else
      let* next_k = fresh b ~role:(label ^ "_tail_k") ~index:n site in
      let* next = fresh b ~role:(label ^ "_tail") ~index:n site in
      let* body = build next (n - 1) in
      let step =
        Cps_builder.letcont sp next_k [ next ] body
          (Cps_builder.prim sp C.PTailList [ v sp from_var ] next_k)
      in
      d2_nonempty b sp ~label ~xs:from_var ~reject:reject step
  in
  build from_var n

(* Validate a fixed-length list while retaining one field for the body.  The
   retained field is read at its fixed position, but the remaining tails are
   still validated before the body runs.  This is used by signer_present to
   avoid validating TxInfo's sixteen fields and then traversing its first
   eight fields a second time.
   D2: like {!validate_exact_list}, every tail step — and the retained
   head — is null-proven when [d2_checks], so a short list rejects by
   name at -O0/-O1/-O2 instead of faulting the tail/head builtin.  At
   default/O3 the raw steps stand.  Lane 99 r12 (review r11 N3): at the
   retained index the head proof covers the tail step, so only the head
   is proven there. *)
let[@warning "-16"] validate_exact_list_with_field b site ~(from_var : string)
    ~(expected : int) ~(field_index : int) ~(field_k : string)
    ~(field_var : string) ~(reject : string) ?(d2_checks = false)
    ~(body : C.term) =
  let sp = span site in
  let rec build current index =
    if index >= expected then
      let* null_k = fresh b ~role:"shape_txinfo_null_k" ~index:0 site in
      let* is_null = fresh b ~role:"shape_txinfo_is_null" ~index:0 site in
      Ok
        (Cps_builder.letcont sp null_k [ is_null ]
           (Cps_builder.if_ sp (v sp is_null) body
              (Cps_builder.error sp reject))
           (Cps_builder.prim sp C.PNullList [ v sp current ] null_k))
    else
      let tail_index = expected - index in
      let* tail_k =
        fresh b ~role:"shape_txinfo_tail_k" ~index:tail_index site
      in
      let* tail =
        fresh b ~role:"shape_txinfo_tail" ~index:tail_index site
      in
      let* rest = build tail (index + 1) in
      let after_tail =
        Cps_builder.letcont sp tail_k [ tail ] rest
          (Cps_builder.prim sp C.PTailList [ v sp current ] tail_k)
      in
      if index = field_index then (
        (* Lane 99 r12 (review r11 N3): the head proof below already proves
           [current] non-empty, so the tail-step null proof is redundant
           here (it could never fire): the retained field's tail runs on
           the raw step. Indices without a retained field keep the
           tail-step proof. *)
        let head_step =
          Cps_builder.letcont sp field_k [ field_var ] after_tail
            (Cps_builder.prim sp C.PHeadList [ v sp current ] field_k)
        in
        if d2_checks then
          d2_nonempty b sp ~label:"shape_txinfo" ~xs:current ~reject
            head_step
        else Ok head_step)
      else if d2_checks then
        d2_nonempty b sp ~label:"shape_txinfo" ~xs:current ~reject
          after_tail
      else Ok after_tail
  in
  build from_var 0

type exact_shape_names = {
  shape_tail_k : string list;
  shape_tail : string list;
  shape_null_k : string;
  shape_is_null : string;
}

let allocate_exact_shape_names b site ~label ~expected =
  let rec allocate index tail_k tail =
    if index > expected then Ok (List.rev tail_k, List.rev tail)
    else
      let* k =
        fresh b ~role:("shape_" ^ label ^ "_tail_k") ~index site
      in
      let* value =
        fresh b ~role:("shape_" ^ label ^ "_tail") ~index site
      in
      allocate (index + 1) (k :: tail_k) (value :: tail)
  in
  let* shape_tail_k, shape_tail = allocate 1 [] [] in
  let* shape_null_k =
    fresh b ~role:("shape_" ^ label ^ "_null_k") ~index:0 site
  in
  let* shape_is_null =
    fresh b ~role:("shape_" ^ label ^ "_is_null") ~index:0 site
  in
  Ok { shape_tail_k; shape_tail; shape_null_k; shape_is_null }

(* Same contract as {!validate_exact_list_with_field}, but the tail binders
   are preallocated ([shape]) so several fields can be retained for the
   body.  Used by the decoded-context outer walk (TxInfo fields retained
   for the in-context legs) and by the Spending datum envelope walks.
   D2: like {!validate_exact_list}, every tail step — and each retained
   head — is null-proven when [d2_checks].  Lane 99 r12 (review r11 N3):
   at retained indices the head proof covers the tail step, so only the
   head is proven there.  The datum envelope walks
   keep the default (their tag and arity dispatch already names every
   short list); the decoded-context ScriptContext field walk keeps the
   default (the discharged gate proves the ScriptInfo arity first); the
   decoded-context TxInfo walk passes [d2_checks] through. *)
let[@warning "-16"] validate_exact_list_with_named_fields b site
    ~(label : string) ~(from_var : string) ~(expected : int)
    ~(shape : exact_shape_names)
    ~(fields : (int * string * string) list) ~(reject : string)
    ?(d2_checks = false) ~(body : C.term) =
  let sp = span site in
  let field_at index =
    List.find_opt (fun (field_index, _, _) -> field_index = index) fields
  in
  let rec build current index =
    if index >= expected then
      Ok
        (Cps_builder.letcont sp shape.shape_null_k [ shape.shape_is_null ]
           (Cps_builder.if_ sp (v sp shape.shape_is_null) body
              (Cps_builder.error sp reject))
           (Cps_builder.prim sp C.PNullList [ v sp current ]
              shape.shape_null_k))
    else
      let tail_k = List.nth shape.shape_tail_k index in
      let tail = List.nth shape.shape_tail index in
      let* rest = build tail (index + 1) in
      let after_tail =
        Cps_builder.letcont sp tail_k [ tail ] rest
          (Cps_builder.prim sp C.PTailList [ v sp current ] tail_k)
      in
      (* Lane 99 r12 (review r11 N3): like {!validate_exact_list_with_field},
         the retained field's head proof already proves [current]
         non-empty, so the tail-step null proof is redundant at retained
         indices. Indices without a retained field keep it. *)
      match field_at index with
      | None ->
          if d2_checks then
            d2_nonempty b sp ~label:("shape_" ^ label) ~xs:current ~reject
              after_tail
          else Ok after_tail
      | Some (_, field_k, field_var) ->
          let head_step =
            Cps_builder.letcont sp field_k [ field_var ] after_tail
              (Cps_builder.prim sp C.PHeadList [ v sp current ] field_k)
          in
          if d2_checks then
            d2_nonempty b sp ~label:("shape_" ^ label) ~xs:current ~reject
              head_step
          else Ok head_step
  in
  build from_var 0

let[@warning "-16"] wrap_context b site n ~reject ~txinfo_validation
    ?(d2_checks = false) ~(body : C.term) =
  let sp = span site in
  let* sc_tag_k = fresh b ~role:"context_tag_k" ~index:0 site in
  let* sc_tag = fresh b ~role:"context_tag" ~index:0 site in
  let* sc_tag_equal_k =
    fresh b ~role:"context_tag_equals_k" ~index:0 site
  in
  let* sc_tag_equal =
    fresh b ~role:"context_tag_equals" ~index:0 site
  in
  let* txinfo_tag_k = fresh b ~role:"txinfo_tag_k" ~index:0 site in
  let* txinfo_tag = fresh b ~role:"txinfo_tag" ~index:0 site in
  let* txinfo_tag_equal_k =
    fresh b ~role:"txinfo_tag_equals_k" ~index:0 site
  in
  let* txinfo_tag_equal =
    fresh b ~role:"txinfo_tag_equals" ~index:0 site
  in
  let* txinfo_validated =
    match txinfo_validation with
    | Some build -> build ~from_var:n.ti_fields ~body
    | None ->
        validate_exact_list b site ~d2_checks ~label:"txinfo" ~from_var:n.ti_fields
          ~expected:(P.TxInfo.treasury_donation + 1) ~reject ~body
  in
  let txinfo_fields_body =
    Cps_builder.letcont sp n.ti_snd_k [ n.ti_fields ] txinfo_validated
      (Cps_builder.prim sp C.PSndPair [ v sp n.ti_pair ] n.ti_snd_k)
  in
  let txinfo_tag_body =
    Cps_builder.letcont sp txinfo_tag_equal_k [ txinfo_tag_equal ]
      (Cps_builder.if_ sp (v sp txinfo_tag_equal) txinfo_fields_body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PEq
         [ v sp txinfo_tag; i sp P.TxInfo.constr_tag ] txinfo_tag_equal_k)
  in
  let txinfo_pair_body =
    Cps_builder.letcont sp txinfo_tag_k [ txinfo_tag ] txinfo_tag_body
      (Cps_builder.prim sp C.PFstPair [ v sp n.ti_pair ] txinfo_tag_k)
  in
  let txinfo_unwrap =
    Cps_builder.letcont sp n.ti_uc_k [ n.ti_pair ] txinfo_pair_body
      (Cps_builder.prim sp C.PUnConstrData [ v sp n.txinfo ] n.ti_uc_k)
  in
  (* D2: the TxInfo kind probe drops at default/O3 (the unwrap faults)
     and runs at -O0/-O1/-O2, rejecting a non-Constr TxInfo by name. *)
  (* D2: the discharged gate kind-tests TxInfo only under payload, so
     the TxInfo probe is live on every other path: at default/O3 the
     unwrap faults, at -O0/-O1/-O2 a non-Constr TxInfo rejects by name. *)
  let* txinfo_body =
    if d2_checks then
      d2_kind_probe b sp ~label:"txinfo" ~value:n.txinfo ~want:0 ~reject:reject
        txinfo_unwrap
    else Ok txinfo_unwrap
  in
  let context_after_validation =
    Cps_builder.letcont sp n.txinfo_k [ n.txinfo ] txinfo_body
      (Cps_builder.prim sp C.PHeadList [ v sp n.sc_fields ] n.txinfo_k)
  in
  let* context_validated =
    validate_exact_list b site ~d2_checks ~label:"script_context" ~from_var:n.sc_fields
      ~expected:(P.ScriptContext.script_info_idx + 1) ~reject
      ~body:context_after_validation
  in
  let context_fields_body =
    Cps_builder.letcont sp n.sc_snd_k [ n.sc_fields ] context_validated
      (Cps_builder.prim sp C.PSndPair [ v sp n.sc_pair ] n.sc_snd_k)
  in
  let context_tag_body =
    Cps_builder.letcont sp sc_tag_equal_k [ sc_tag_equal ]
      (Cps_builder.if_ sp (v sp sc_tag_equal) context_fields_body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PEq
         [ v sp sc_tag; i sp P.ScriptContext.constr_tag ] sc_tag_equal_k)
  in
  let context_pair_body =
    Cps_builder.letcont sp sc_tag_k [ sc_tag ] context_tag_body
      (Cps_builder.prim sp C.PFstPair [ v sp n.sc_pair ] sc_tag_k)
  in
  (* D2: no context probe here — the discharged gate kind-tests the
     context on every path, so it would never fire. *)
  Ok
    (Cps_builder.letcont sp n.sc_uc_k [ n.sc_pair ] context_pair_body
       (Cps_builder.prim sp C.PUnConstrData [ v sp b.context_var ] n.sc_uc_k))

let unit_success ~scope ~site =
  let* () = validate_scope scope in
  let* () = validate_site site in
  let sp = span site in
  Ok
    { scope;
      body = Cps_builder.halt sp (Cps_builder.unit sp);
      evidence = [ { name = site.stable_name; loc = site.loc; use_site = false } ];
      generated_names = [];
      owner = None;
      spending_guard = None;
      (* A bare unit halt reads no context, so it needs no purpose gate. *)
      spent_ref = None;
      decoded_context = None }

(* Whether a supplied term mentions [name] at all. [reserve_term_names]
   already walks every binder and variable reference a CPS term contains, so
   collecting its result answers the membership question without a second
   walker. A let-bound name counts: this predicate only ever decides the
   fail-closed direction (record the S-02 obligation), and a term that
   shadows the context variable with its own binder is refused by finalization
   rather than silently treated as context-free. *)
let term_mentions_var name (term : C.term) =
  let reserved = Hashtbl.create 16 in
  reserve_term_names reserved term;
  Hashtbl.mem reserved name

(** S-C gap01: the leaf-fragment constructor. Wrap a frontend-lowered
    predicate leg — a CPS term the language frontend built with its own
    walkers — into a {!fragment} so it can compose with this module's legs in
    one program body: hand it as the [success] / [body] result of any other
    entry point ({!signer_present}, {!validity_starts_at_or_after},
    {!declare_purpose}, the datum/redeemer binders, ...), or continue it with
    {!unit_success}. This is the seam the W1 lanes recorded as their mixing
    wall (V-P: "exposing a fragment-from-term seam ... would let a later lane
    wire composition"; V-A: "a lane-V-A leaf fragment constructor").

    Contracts:

    - [term] must satisfy the same [No_fields] invariant every composing
      constructor enforces; it is validated here, before anything composes.
    - The [site] is retained as source-map evidence for the leg (like
      {!unit_success}, no generated binder of its own).
    - The leaf introduces no purpose gate of its own: it is a leg, not a
      program. If [term] mentions [context_var] the leaf records the S-02
      context obligation, so finalizing it without any gating leg raises
      [A4G-E-UNGATED-CONTEXT] at {!term} — a context-reading program with no
      declared purpose must not emit. Compose the leaf under a leg that
      records a gate (the outermost guard wins) or under an explicit
      {!declare_purpose}. A term that reads no context finalizes like
      {!unit_success}. *)
let leaf_term ~scope ~context_var ~site ~(term : C.term) =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_no_fields_term term in
  Ok
    { scope;
      body = term;
      evidence = [ { name = site.stable_name; loc = site.loc; use_site = false } ];
      generated_names = [];
      owner = None;
      spending_guard = None;
      spent_ref = None;
      decoded_context =
        (if term_mentions_var context_var term then Some context_var else None) }

type signer_present_core_names = {
  signer_null_k : string;
  signer_is_nil : string;
  signer_head_k : string;
  signer_head : string;
  signer_bytes_k : string;
  signer_head_bytes : string;
  signer_eq_k : string;
  signer_equal : string;
  signer_tail_k : string;
  signer_tail : string;
  signer_self : string;
  signer_xs : string;
  signer_loop : string;
  signer_list_k : string;
  signer_list : string;
}

let signer_present_names b site =
  let* signer_null_k = fresh b ~role:"signer_null_k" ~index:0 site in
  let* signer_is_nil = fresh b ~role:"signer_is_nil" ~index:0 site in
  let* signer_head_k = fresh b ~role:"signer_head_k" ~index:0 site in
  let* signer_head = fresh b ~role:"signer_head" ~index:0 site in
  let* signer_bytes_k = fresh b ~role:"signer_unb_k" ~index:0 site in
  let* signer_head_bytes = fresh b ~role:"signer_bytes" ~index:0 site in
  let* signer_eq_k = fresh b ~role:"signer_equals_k" ~index:0 site in
  let* signer_equal = fresh b ~role:"signer_equal" ~index:0 site in
  let* signer_tail_k = fresh b ~role:"signer_tail_k" ~index:0 site in
  let* signer_tail = fresh b ~role:"signer_tail" ~index:0 site in
  let* signer_self = fresh b ~role:"signer_self" ~index:0 site in
  let* signer_xs = fresh b ~role:"signer_xs" ~index:0 site in
  let* signer_loop = fresh b ~role:"signer_loop" ~index:0 site in
  let* signer_list_k = fresh b ~role:"signer_list_k" ~index:0 site in
  let* signer_list = fresh b ~role:"signer_list" ~index:0 site in
  Ok
    { signer_null_k; signer_is_nil; signer_head_k; signer_head;
      signer_bytes_k; signer_head_bytes; signer_eq_k; signer_equal;
      signer_tail_k; signer_tail; signer_self; signer_xs; signer_loop;
      signer_list_k; signer_list }

type signer_cardinality_names = {
  signer_bound_null_k : string;
  signer_bound_is_nil : string;
  signer_bound_tail_k : string;
  signer_bound_tail : string;
  signer_bound_self : string;
  signer_bound_xs : string;
  signer_bound_loop : string;
  signer_bound_list_k : string;
  signer_bound_list : string;
  signer_bound_counter : remaining_counter_names;
}

let signer_cardinality_names b membership_site overflow_site =
  let* signer_bound_null_k =
    fresh b ~role:"signer_bound_null_k" ~index:0 membership_site
  in
  let* signer_bound_is_nil =
    fresh b ~role:"signer_bound_is_nil" ~index:0 membership_site
  in
  let* signer_bound_tail_k =
    fresh b ~role:"signer_bound_tail_k" ~index:0 membership_site
  in
  let* signer_bound_tail =
    fresh b ~role:"signer_bound_tail" ~index:0 membership_site
  in
  let* signer_bound_self =
    fresh b ~role:"signer_bound_self" ~index:0 membership_site
  in
  let* signer_bound_xs =
    fresh b ~role:"signer_bound_xs" ~index:0 membership_site
  in
  let* signer_bound_loop =
    fresh b ~role:"signer_bound_loop" ~index:0 membership_site
  in
  let* signer_bound_list_k =
    fresh b ~role:"signer_bound_list_k" ~index:0 membership_site
  in
  let* signer_bound_list =
    fresh b ~role:"signer_bound_list" ~index:0 membership_site
  in
  let* remaining = fresh b ~role:"signer_remaining" ~index:0 membership_site in
  let* remaining2 =
    fresh b ~role:"signer_remaining2" ~index:0 membership_site
  in
  let* decrement_k =
    fresh b ~role:"signer_decrement_k" ~index:0 membership_site
  in
  let* bound_k =
    fresh b ~role:"signer_overflow_bound_k" ~index:0 overflow_site
  in
  let* over_bound =
    fresh b ~role:"signer_overflow_bound" ~index:0 overflow_site
  in
  Ok
    { signer_bound_null_k; signer_bound_is_nil; signer_bound_tail_k;
      signer_bound_tail; signer_bound_self; signer_bound_xs;
      signer_bound_loop; signer_bound_list_k; signer_bound_list;
      signer_bound_counter =
        { remaining; remaining2; decrement_k; bound_k; over_bound } }

let signer_cardinality_guard ~sp ~overflow_sp ~overflow_reject
    ~signatories_data ~on_valid ~bound (names : signer_cardinality_names) =
  let counter = Some names.signer_bound_counter in
  let advance =
    list_walk_advance ~sp ~self:names.signer_bound_self
      ~xs:names.signer_bound_xs ~tail_k:names.signer_bound_tail_k
      ~tail:names.signer_bound_tail ~next_args:[] counter
  in
  let walk =
    list_walk_null ~sp ~xs:names.signer_bound_xs
      ~null_k:names.signer_bound_null_k ~is_nil:names.signer_bound_is_nil
      ~on_null:on_valid ~on_element:advance
      ~reject_term:(Cps_builder.error overflow_sp overflow_reject) counter
  in
  Cps_builder.letcont sp names.signer_bound_list_k
    [ names.signer_bound_list ]
    (Cps_builder.let_ sp names.signer_bound_loop
       (fix_list_walk ~self:names.signer_bound_self
          ~xs:names.signer_bound_xs
          ~remaining:names.signer_bound_counter.remaining walk)
       (start_list_walk ~sp ~loop:names.signer_bound_loop
          ~xs_term:(v sp names.signer_bound_list) [] bound))
    (Cps_builder.prim sp C.PUnListData [ v sp signatories_data ]
       names.signer_bound_list_k)

(* First-match membership: null → reject; head equals pkh → success; else
   self (tail). Same shape as [Residual_sc_pred.signer_member_core].
   D2 (lane 99 r12): the per-signatory element kind probe is threaded
   through [~d2_checks]: at default/O3 the raw unBData stands (a non-bytes
   element faults), at -O0/-O1/-O2 it rejects by name. [b] allocates the
   probe binders (untouched when [d2_checks] is false); the three [gen]
   callers pass it through. *)
let signer_present_core b ~sp ~pkh_term ~reject ~success ~signatories_data
    ~d2_checks (names : signer_present_core_names) =
  let null_k = names.signer_null_k in
  let is_nil = names.signer_is_nil in
  let head_k = names.signer_head_k in
  let head = names.signer_head in
  let bytes_k = names.signer_bytes_k in
  let head_bytes = names.signer_head_bytes in
  let eq_k = names.signer_eq_k in
  let equal = names.signer_equal in
  let tail_k = names.signer_tail_k in
  let tail = names.signer_tail in
  let self = names.signer_self in
  let xs = names.signer_xs in
  let loop = names.signer_loop in
  let sig_list_k = names.signer_list_k in
  let sig_list = names.signer_list in
  let head_decode =
    Cps_builder.letcont sp bytes_k [ head_bytes ]
      (Cps_builder.letcont sp eq_k [ equal ]
         (Cps_builder.if_ sp (v sp equal) success.body
            (Cps_builder.letcont sp tail_k [ tail ]
               (C.TApp (C.TVar self, [ v sp tail ]))
               (Cps_builder.prim sp C.PTailList [ v sp xs ] tail_k)))
         (Cps_builder.prim sp C.PEqualsByteString
            [ pkh_term; v sp head_bytes ] eq_k))
      (Cps_builder.prim sp C.PUnBData [ v sp head ] bytes_k)
  in
  (* D2: kind-probe the signatory element before its unBData. *)
  let* head_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"signatory_element" ~value:head ~want:4
        ~reject head_decode
    else Ok head_decode
  in
  let walk =
    Cps_builder.letcont sp null_k [ is_nil ]
      (Cps_builder.if_ sp (v sp is_nil)
         (Cps_builder.error sp reject)
         (Cps_builder.letcont sp head_k [ head ] head_checked
            (Cps_builder.prim sp C.PHeadList [ v sp xs ] head_k)))
      (Cps_builder.prim sp C.PNullList [ v sp xs ] null_k)
  in
  Ok
    (Cps_builder.letcont sp sig_list_k [ sig_list ]
       (C.TLet
          ( loop,
            fix_list_walk ~self ~xs walk,
            C.TApp (C.TVar loop, [ v sp sig_list ]) ))
       (Cps_builder.prim sp C.PUnListData
          [ v sp signatories_data ] sig_list_k))

let[@warning "-16"] signer_present_gen ~scope ~context_var ~pkh_term ~site ~reject
    ?(d2_checks = false) ~success =
  let* () = validate_message "reject" reject in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  (* Preserve the original public evidence order: walk binders, retained
     TxInfo field, then decoded-list binders.  [to_source_map_locs] exposes
     this order, so moving the field allocation ahead of the walk would be an
     installed metadata change even though the generated binder strings and
     CPS behavior stayed equal. *)
  let* signer_null_k = fresh b ~role:"signer_null_k" ~index:0 site in
  let* signer_is_nil = fresh b ~role:"signer_is_nil" ~index:0 site in
  let* signer_head_k = fresh b ~role:"signer_head_k" ~index:0 site in
  let* signer_head = fresh b ~role:"signer_head" ~index:0 site in
  let* signer_bytes_k = fresh b ~role:"signer_unb_k" ~index:0 site in
  let* signer_head_bytes = fresh b ~role:"signer_bytes" ~index:0 site in
  let* signer_eq_k = fresh b ~role:"signer_equals_k" ~index:0 site in
  let* signer_equal = fresh b ~role:"signer_equal" ~index:0 site in
  let* signer_tail_k = fresh b ~role:"signer_tail_k" ~index:0 site in
  let* signer_tail = fresh b ~role:"signer_tail" ~index:0 site in
  let* signer_self = fresh b ~role:"signer_self" ~index:0 site in
  let* signer_xs = fresh b ~role:"signer_xs" ~index:0 site in
  let* signer_loop = fresh b ~role:"signer_loop" ~index:0 site in
  let* sig_data_k = fresh b ~role:"signer_data_k" ~index:0 site in
  let* sig_data = fresh b ~role:"signer_data" ~index:0 site in
  let* signer_list_k = fresh b ~role:"signer_list_k" ~index:0 site in
  let* signer_list = fresh b ~role:"signer_list" ~index:0 site in
  let names =
    { signer_null_k; signer_is_nil; signer_head_k; signer_head;
      signer_bytes_k; signer_head_bytes; signer_eq_k; signer_equal;
      signer_tail_k; signer_tail; signer_self; signer_xs; signer_loop;
      signer_list_k; signer_list }
  in
  let* cn = context_names b site in
  let* core =
    signer_present_core b ~sp ~pkh_term:(pkh_term sp) ~reject ~success
      ~signatories_data:sig_data ~d2_checks names
  in
  (* D2: kind-probe the signatories before the membership unListData. *)
  let* core_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"signatories" ~value:sig_data ~want:2
        ~reject:reject core
    else Ok core
  in
  let txinfo_validation ~from_var ~body =
    validate_exact_list_with_field b site ~from_var
      ~expected:(P.TxInfo.treasury_donation + 1)
      ~field_index:P.TxInfo.signatories
      ~field_k:sig_data_k ~field_var:sig_data ~reject ~d2_checks ~body
  in
  let* body =
    wrap_context b site cn ~d2_checks ~reject
      ~txinfo_validation:(Some txinfo_validation) ~body:core_checked
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = Guard_spending;
           map_generated_names = false })

let[@warning "-16"] signer_present_bound_with_max_gen ~max_signatories
    ~(overflow_site : site) ~overflow_reject ~scope ~context_var ~pkh_term
    ~(site : site) ~reject ?(d2_checks = false) ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_message "overflow" overflow_reject in
  let* bound =
    validate_optional_max ~code:"A4G-E-MAX-SIGNATORIES"
      ~label:"max_signatories" ~minimum:0 (Some max_signatories)
  in
  let* () = validate_site overflow_site in
  let builder_sites : site list =
    if String.equal overflow_site.stable_name site.stable_name then [ site ]
    else [ site; overflow_site ]
  in
  let* b = builder ~scope ~context_var ~success builder_sites in
  let sp = span site in
  let overflow_sp = span overflow_site in
  let* sig_data_k = fresh b ~role:"signer_data_k" ~index:0 site in
  let* sig_data = fresh b ~role:"signer_data" ~index:0 site in
  let* membership_names = signer_present_names b site in
  let* cardinality_names = signer_cardinality_names b site overflow_site in
  let* membership =
    signer_present_core b ~sp ~pkh_term:(pkh_term sp) ~reject ~success
      ~signatories_data:sig_data ~d2_checks membership_names
  in
  let cardinality =
    signer_cardinality_guard ~sp ~overflow_sp ~overflow_reject
      ~signatories_data:sig_data ~on_valid:membership ~bound
      cardinality_names
  in
  (* D2: kind-probe the signatories before the count/membership
     unListData walks. *)
  let* cardinality_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"signatories" ~value:sig_data ~want:2
        ~reject:reject cardinality
    else Ok cardinality
  in
  let* cn = context_names b site in
  let txinfo_validation ~from_var ~body =
    validate_exact_list_with_field b site ~from_var
      ~expected:(P.TxInfo.treasury_donation + 1)
      ~field_index:P.TxInfo.signatories ~field_k:sig_data_k
      ~field_var:sig_data ~reject ~d2_checks ~body
  in
  let* body =
    wrap_context b site cn ~d2_checks ~reject
      ~txinfo_validation:(Some txinfo_validation) ~body:cardinality_checked
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = Guard_spending;
           map_generated_names = false })

type dispatch_redeemer_int_core_names = {
  redeemer_int_k : string;
  redeemer_int : string;
  first_equal_k : string;
  first_equal : string;
  second_equal_k : string;
  second_equal : string;
}

let dispatch_redeemer_int_core ~raw_redeemer
    (names : dispatch_redeemer_int_core_names) ~first_branch ~second_branch
    ~first_tag ~second_tag ~projection_sp ~dispatch_sp ~reject =
  let dispatch_body =
    Cps_builder.letcont dispatch_sp names.second_equal_k [ names.second_equal ]
      (Cps_builder.if_ dispatch_sp (v dispatch_sp names.second_equal)
         second_branch.body (Cps_builder.error dispatch_sp reject))
      (Cps_builder.prim dispatch_sp C.PEq
         [ v dispatch_sp names.redeemer_int; i dispatch_sp second_tag ]
         names.second_equal_k)
  in
  let first_body =
    Cps_builder.letcont dispatch_sp names.first_equal_k [ names.first_equal ]
      (Cps_builder.if_ dispatch_sp (v dispatch_sp names.first_equal)
         first_branch.body dispatch_body)
      (Cps_builder.prim dispatch_sp C.PEq
         [ v dispatch_sp names.redeemer_int; i dispatch_sp first_tag ]
         names.first_equal_k)
  in
  Cps_builder.letcont projection_sp names.redeemer_int_k [ names.redeemer_int ]
    first_body
    (Cps_builder.prim projection_sp C.PUnIData
       [ v projection_sp raw_redeemer ] names.redeemer_int_k)

let in_context_builder (context : decoded_context) ~(success : fragment)
    sites =
  builder ~expected_owner:(Some context.owner) ~scope:context.scope
    ~context_var:context.context_var ~success sites

let validate_fragment_metadata (fragment : fragment) =
  let use_names =
    List.filter_map
      (fun e -> if e.use_site then Some e.name else None)
      fragment.evidence
  in
  if use_names <> fragment.generated_names then
    error ~code:"A4G-E-NAME-INVARIANT"
      "A4g generated_names must equal evidence use-site names"
  else Ok ()

let reserve_peer_metadata b (peer : fragment) =
  let rec reserve = function
    | [] -> Ok ()
    | evidence :: rest ->
        if Hashtbl.mem b.used evidence.name then duplicate_name evidence.name
        else (
          Hashtbl.add b.used evidence.name ();
          reserve rest)
  in
  let* () = validate_fragment_metadata peer in
  reserve peer.evidence

(** The original constant-key entry point, unchanged for callers. *)
let signer_present_d2 ~scope ~context_var ~pkh ~site ~reject ~d2_checks
    ~success =
  signer_present_gen ~scope ~context_var
    ~pkh_term:(fun sp -> bytes sp pkh) ~site ~reject ~d2_checks ~success

let signer_present ~scope ~context_var ~pkh ~site ~reject ~success =
  signer_present_d2 ~scope ~context_var ~pkh ~site ~reject ~d2_checks:false
    ~success

let signer_present_bound_d2 ~scope ~context_var ~pkh_var ~site ~reject
    ~d2_checks ~success =
  let* () = validate_context pkh_var in
  signer_present_gen ~scope ~context_var
    ~pkh_term:(fun sp -> v sp pkh_var) ~site ~reject ~d2_checks ~success

(** [signer_present] with the key read from a bound variable rather than
    baked in. The variable must hold decoded bytes, which is what
    {!with_datum_field} produces for [Datum_bytes]. *)
let signer_present_bound ~scope ~context_var ~pkh_var ~site ~reject ~success =
  let* () = validate_context pkh_var in
  signer_present_bound_d2 ~scope ~context_var ~pkh_var ~site ~reject
    ~d2_checks:false ~success

let signer_present_with_max_d2 ~max_signatories ~overflow_site
    ~overflow_reject ~scope ~context_var ~pkh ~site ~reject ~d2_checks
    ~success =
  signer_present_bound_with_max_gen ~max_signatories ~overflow_site
    ~overflow_reject ~scope ~context_var
    ~pkh_term:(fun sp -> bytes sp pkh) ~site ~reject ~d2_checks ~success

let signer_present_with_max ~max_signatories ~overflow_site
    ~overflow_reject ~scope ~context_var ~pkh ~site ~reject ~success =
  signer_present_with_max_d2 ~max_signatories ~overflow_site
    ~overflow_reject ~scope ~context_var ~pkh ~site ~reject ~d2_checks:false
    ~success

let signer_present_bound_with_max_d2 ~max_signatories ~overflow_site
    ~overflow_reject ~scope ~context_var ~pkh_var ~site ~reject ~d2_checks
    ~success =
  let* () = validate_context pkh_var in
  signer_present_bound_with_max_gen ~max_signatories ~overflow_site
    ~overflow_reject ~scope ~context_var
    ~pkh_term:(fun sp -> v sp pkh_var) ~site ~reject ~d2_checks ~success

let signer_present_bound_with_max ~max_signatories ~overflow_site
    ~overflow_reject ~scope ~context_var ~pkh_var ~site ~reject ~success =
  let* () = validate_context pkh_var in
  signer_present_bound_with_max_d2 ~max_signatories ~overflow_site
    ~overflow_reject ~scope ~context_var ~pkh_var ~site ~reject
    ~d2_checks:false ~success

let signer_present_in_context_gen ?max_signatories ?overflow_site
    ?overflow_reject ~context ~pkh_term ~site ~reject ?(d2_checks = false)
    ~success () =
  let* () = validate_message "reject" reject in
  let* bound =
    validate_optional_max ~code:"A4G-E-MAX-SIGNATORIES"
      ~label:"max_signatories" ~minimum:0 max_signatories
  in
  let overflow_reject =
    Option.value overflow_reject
      ~default:"tx.signatories length exceeds the checked bound"
  in
  let membership_site : site = site in
  let overflow_site = Option.value overflow_site ~default:membership_site in
  let* () =
    match bound with
    | Walk_unbounded -> Ok ()
    | Walk_at_most _ ->
        let* () = validate_site overflow_site in
        validate_message "overflow" overflow_reject
  in
  let builder_sites =
    match bound with
    | Walk_unbounded -> [ membership_site ]
    | Walk_at_most _ when overflow_site.stable_name = membership_site.stable_name
      ->
        [ membership_site ]
    | Walk_at_most _ -> [ membership_site; overflow_site ]
  in
  let* b = in_context_builder context ~success builder_sites in
  let sp = span membership_site in
  let* membership_names = signer_present_names b membership_site in
  let* cardinality_names =
    match bound with
    | Walk_unbounded -> Ok None
    | Walk_at_most _ ->
        let* names = signer_cardinality_names b membership_site overflow_site in
        Ok (Some names)
  in
  let* membership =
    signer_present_core b ~sp ~pkh_term:(pkh_term sp) ~reject ~success
      ~signatories_data:context.raw_signatories ~d2_checks membership_names
  in
  let body =
    match cardinality_names with
    | None -> membership
    | Some names ->
        signer_cardinality_guard ~sp ~overflow_sp:(span overflow_site)
          ~overflow_reject ~signatories_data:context.raw_signatories
          ~on_valid:membership ~bound names
  in
  (* D2: kind-probe the signatories before the membership/count
     unListData walks. *)
  let* body_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"signatories"
        ~value:context.raw_signatories ~want:2 ~reject:reject body
    else Ok body
  in
  Ok (finish ~owner:(Some context.owner) b body_checked)

let signer_present_in_context_d2 ?max_signatories ?overflow_site
    ?overflow_reject ~context ~pkh ~site ~reject ~d2_checks ~success () =
  signer_present_in_context_gen ?max_signatories ?overflow_site
    ?overflow_reject ~context ~pkh_term:(fun sp -> bytes sp pkh) ~site
    ~reject ~d2_checks ~success ()

let signer_present_in_context ?max_signatories ?overflow_site ?overflow_reject
    ~context ~pkh ~site ~reject ~success () =
  signer_present_in_context_d2 ?max_signatories ?overflow_site
    ?overflow_reject ~context ~pkh ~site ~reject ~d2_checks:false ~success ()

let signer_present_bound_in_context_d2 ?max_signatories ?overflow_site
    ?overflow_reject ~context ~pkh_var ~site ~reject ~d2_checks
    ~success () =
  let* () = validate_context pkh_var in
  signer_present_in_context_gen ?max_signatories ?overflow_site
    ?overflow_reject ~context ~pkh_term:(fun sp -> v sp pkh_var) ~site
    ~reject ~d2_checks ~success ()

let signer_present_bound_in_context ?max_signatories ?overflow_site
    ?overflow_reject ~context ~pkh_var ~site ~reject ~success () =
  let* () = validate_context pkh_var in
  signer_present_bound_in_context_d2 ?max_signatories ?overflow_site
    ?overflow_reject ~context ~pkh_var ~site ~reject ~d2_checks:false
    ~success ()

let dispatch_redeemer_int_in_context ~context ~first_tag ~first_branch_site
    ~(first_branch : fragment) ~second_tag ~second_branch_site
    ~(second_branch : fragment) ~dispatch_site ~reject =
  let* () = validate_message "reject" reject in
  let* projection_site =
    match context.projection_site with
    | Some site -> Ok site
    | None ->
        error ~code:"A4G-E-PROJECTION"
          "A4g in-context redeemer dispatch requires stable projection evidence"
  in
  let* () = validate_site first_branch_site in
  let* () = validate_site second_branch_site in
  let* () = validate_site dispatch_site in
  let* () = validate_fragment_metadata first_branch in
  let* () = validate_fragment_metadata second_branch in
  if first_tag = second_tag then
    error ~code:"A4G-E-EQUAL-TAGS"
      "A4g dispatcher integer tags must be distinct"
  else if first_branch.scope.stable_name <> context.scope.stable_name then
    scope_mismatch context.scope first_branch.scope
  else if second_branch.scope.stable_name <> context.scope.stable_name then
    scope_mismatch context.scope second_branch.scope
  else
    let* () = accept_downstream ~expected_owner:(Some context.owner) first_branch in
    let* () = accept_downstream ~expected_owner:(Some context.owner) second_branch in
    let* b =
      in_context_builder context ~success:first_branch
        [ first_branch_site; second_branch_site; dispatch_site ]
    in
    let* () = reserve_peer_metadata b second_branch in
    let* redeemer_int_k =
      fresh b ~role:"redeemer_int_k" ~index:0 projection_site
    in
    let* redeemer_int =
      fresh b ~role:"redeemer_int" ~index:0 projection_site
    in
    let* first_equal_k =
      fresh b ~role:"redeemer_first_equals_k" ~index:0 dispatch_site
    in
    let* first_equal =
      fresh b ~role:"redeemer_first_equals" ~index:0 dispatch_site
    in
    let* second_equal_k =
      fresh b ~role:"redeemer_second_equals_k" ~index:0 dispatch_site
    in
    let* second_equal =
      fresh b ~role:"redeemer_second_equals" ~index:0 dispatch_site
    in
    let names =
      { redeemer_int_k; redeemer_int; first_equal_k; first_equal;
        second_equal_k; second_equal }
    in
    let body =
      dispatch_redeemer_int_core ~raw_redeemer:context.raw_redeemer names
        ~first_branch ~second_branch ~first_tag ~second_tag
        ~projection_sp:(span projection_site) ~dispatch_sp:(span dispatch_site)
        ~reject
    in
    Ok
      { scope = context.scope; body;
        evidence = b.local_evidence @ first_branch.evidence
                   @ second_branch.evidence;
        generated_names = b.local_generated @ first_branch.generated_names
                          @ second_branch.generated_names;
        owner = Some context.owner;
        spending_guard = None;
        spent_ref = None;
        (* Owned, so it can never be finalized directly; the enclosing
           with_decoded_context carries the decoded-context record. *)
        decoded_context = None }

(* S-02: decoding a ScriptContext obliges the finalized program to check the
   script purpose, so this entry point records the guard itself rather than
   hoping the callback did. [?purpose] defaults to Spending; a caller that
   means Minting says so. A guard already carried by the callback wins, so a
   gated inner fragment is not gated twice. [purpose] is required rather
   than defaulted: which purpose a route demands is a decision, and a default
   would let it be made by omission. *)
let with_decoded_context_d2 ~purpose ~scope ~context_var
    ~decoder_use_site ~stable_projection_site ~reject ~d2_checks ~body =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site decoder_use_site in
  let* () = validate_message "reject" reject in
  let* () =
    match stable_projection_site with
    | None -> Ok ()
    | Some site -> validate_site site
  in
  let dummy =
    { scope;
      body = Cps_builder.halt (span decoder_use_site)
        (Cps_builder.unit (span decoder_use_site));
      evidence = []; generated_names = []; owner = None;
      spending_guard = None; spent_ref = None; decoded_context = None }
  in
  (* This builder is deliberately created before the callback.  Every name
     used by the outer decoder is allocated from it before [body] runs. *)
  let* b =
    builder ~scope ~context_var ~success:dummy
      (Option.to_list stable_projection_site)
  in
  let site = decoder_use_site in
  let* sc_uc_k = fresh b ~role:"context_unconstr_k" ~index:0 site in
  let* sc_pair = fresh b ~role:"context_pair" ~index:0 site in
  let* sc_tag_k = fresh b ~role:"context_tag_k" ~index:0 site in
  let* sc_tag = fresh b ~role:"context_tag" ~index:0 site in
  let* sc_tag_equal_k =
    fresh b ~role:"context_tag_equals_k" ~index:0 site
  in
  let* sc_tag_equal =
    fresh b ~role:"context_tag_equals" ~index:0 site
  in
  let* sc_fields_k = fresh b ~role:"context_fields_k" ~index:0 site in
  let* sc_fields = fresh b ~role:"context_fields" ~index:0 site in
  let* sc_shape =
    allocate_exact_shape_names b site ~label:"script_context"
      ~expected:(P.ScriptContext.script_info_idx + 1)
  in
  let* txinfo_k = fresh b ~role:"txinfo_head_k" ~index:0 site in
  let* txinfo = fresh b ~role:"txinfo" ~index:0 site in
  let* redeemer_k = fresh b ~role:"redeemer_head_k" ~index:0 site in
  let* redeemer = fresh b ~role:"redeemer" ~index:0 site in
  let* ti_uc_k = fresh b ~role:"txinfo_unconstr_k" ~index:0 site in
  let* ti_pair = fresh b ~role:"txinfo_pair" ~index:0 site in
  let* ti_tag_k = fresh b ~role:"txinfo_tag_k" ~index:0 site in
  let* ti_tag = fresh b ~role:"txinfo_tag" ~index:0 site in
  let* ti_tag_equal_k =
    fresh b ~role:"txinfo_tag_equals_k" ~index:0 site
  in
  let* ti_tag_equal =
    fresh b ~role:"txinfo_tag_equals" ~index:0 site
  in
  let* ti_fields_k = fresh b ~role:"txinfo_fields_k" ~index:0 site in
  let* ti_fields = fresh b ~role:"txinfo_fields" ~index:0 site in
  let* ti_shape =
    allocate_exact_shape_names b site ~label:"txinfo"
      ~expected:(P.TxInfo.treasury_donation + 1)
  in
  let* outputs_k = fresh b ~role:"outputs_head_k" ~index:0 site in
  let* outputs = fresh b ~role:"outputs" ~index:0 site in
  let* valid_range_k = fresh b ~role:"valid_range_head_k" ~index:0 site in
  let* valid_range = fresh b ~role:"valid_range" ~index:0 site in
  let* signatories_k =
    fresh b ~role:"signatories_head_k" ~index:0 site
  in
  let* signatories = fresh b ~role:"signatories" ~index:0 site in
  let owner = ref () in
  let context =
    { owner; purpose; scope; context_var;
      projection_site = stable_projection_site;
      raw_context_fields = sc_fields;
      raw_redeemer = redeemer; raw_outputs = outputs;
      raw_valid_range = valid_range; raw_signatories = signatories }
  in
  let* callback = body context in
  let* () = accept_callback ~owner callback in
  let* () = validate_fragment_metadata callback in
  if callback.scope.stable_name <> scope.stable_name then
    scope_mismatch scope callback.scope
  else
    let callback_collision =
      List.find_opt (fun evidence -> Hashtbl.mem b.used evidence.name)
        callback.evidence
    in
    match callback_collision with
    | Some evidence -> duplicate_name evidence.name
    | None ->
        let sp = span site in
        let* txinfo_validated =
          validate_exact_list_with_named_fields b site ~label:"txinfo"
            ~from_var:ti_fields
            ~expected:(P.TxInfo.treasury_donation + 1) ~shape:ti_shape
            ~fields:[ (P.TxInfo.outputs, outputs_k, outputs);
                      (P.TxInfo.valid_range, valid_range_k, valid_range);
                      (P.TxInfo.signatories, signatories_k, signatories) ]
            ~reject ~d2_checks ~body:callback.body
        in
        let txinfo_fields_body =
          Cps_builder.letcont sp ti_fields_k [ ti_fields ] txinfo_validated
            (Cps_builder.prim sp C.PSndPair [ v sp ti_pair ] ti_fields_k)
        in
        let txinfo_tag_body =
          Cps_builder.letcont sp ti_tag_equal_k [ ti_tag_equal ]
            (Cps_builder.if_ sp (v sp ti_tag_equal) txinfo_fields_body
               (Cps_builder.error sp reject))
            (Cps_builder.prim sp C.PEq
               [ v sp ti_tag; i sp P.TxInfo.constr_tag ] ti_tag_equal_k)
        in
        let txinfo_pair_body =
          Cps_builder.letcont sp ti_tag_k [ ti_tag ] txinfo_tag_body
            (Cps_builder.prim sp C.PFstPair [ v sp ti_pair ] ti_tag_k)
        in
        let txinfo_unwrap =
          Cps_builder.letcont sp ti_uc_k [ ti_pair ] txinfo_pair_body
            (Cps_builder.prim sp C.PUnConstrData [ v sp txinfo ] ti_uc_k)
        in
        (* D2: the TxInfo kind probe drops at default/O3 (the unwrap
           faults) and runs at -O0/-O1/-O2. *)
        let* txinfo_body =
          if d2_checks then
            d2_kind_probe b sp ~label:"txinfo" ~value:txinfo ~want:0
              ~reject:reject txinfo_unwrap
          else Ok txinfo_unwrap
        in
        (* The second field is captured from the already validated outer
           list.  Its raw value is never decoded by this prefix.
           D2: no null proofs here — the discharged gate proves the
           ScriptContext arity first (ctx:arity2 is named at every
           level), so a short script-context list never reaches this
           walk; the default keeps the established bytes. *)
        let* sc_validated =
          validate_exact_list_with_named_fields b site
            ~label:"script_context" ~from_var:sc_fields
            ~expected:(P.ScriptContext.script_info_idx + 1)
            ~shape:sc_shape
            ~fields:[ (P.ScriptContext.txinfo_idx, txinfo_k, txinfo);
                      (P.ScriptContext.redeemer_idx, redeemer_k, redeemer) ]
            ~reject ~d2_checks:false ~body:txinfo_body
        in
        let context_fields_body =
          Cps_builder.letcont sp sc_fields_k [ sc_fields ] sc_validated
            (Cps_builder.prim sp C.PSndPair [ v sp sc_pair ] sc_fields_k)
        in
        let context_tag_body =
          Cps_builder.letcont sp sc_tag_equal_k [ sc_tag_equal ]
            (Cps_builder.if_ sp (v sp sc_tag_equal) context_fields_body
               (Cps_builder.error sp reject))
            (Cps_builder.prim sp C.PEq
               [ v sp sc_tag; i sp P.ScriptContext.constr_tag ] sc_tag_equal_k)
        in
        let context_pair_body =
          Cps_builder.letcont sp sc_tag_k [ sc_tag ] context_tag_body
            (Cps_builder.prim sp C.PFstPair [ v sp sc_pair ] sc_tag_k)
        in
        (* D2: no context probe here — the discharged gate kind-tests
           the context on every path, so it would never fire. *)
        let decoded_body =
          Cps_builder.letcont sp sc_uc_k [ sc_pair ] context_pair_body
            (Cps_builder.prim sp C.PUnConstrData
               [ v sp context_var ] sc_uc_k)
        in
        let stable_evidence =
          List.filter (fun e -> not e.use_site) b.local_evidence
        in
        let outer_generated_evidence =
          List.filter (fun e -> e.use_site) b.local_evidence
        in
        Ok
          { scope; body = decoded_body;
            evidence = stable_evidence @ callback.evidence
                       @ outer_generated_evidence;
            generated_names = callback.generated_names
                              @ b.local_generated;
            owner = None;
            (* The declared purpose wins over anything the callback recorded.

               This used to be the other way round: a guard carried by the
               callback beat the [~purpose] this entry point requires, so a
               caller that declared Minting and nested a leg recording
               Spending — [signer_present] records one — silently got a
               Spending-gated program. The declaration was mandatory and
               ignored.

               It also disagreed with [finish], which keeps the outermost
               explicit guard. Two opposite precedence rules in one API is a
               trap whichever way each is read; they now agree, and the rule
               is the same in both places: the outermost explicit declaration
               is the program's purpose.

               This entry point decodes the ScriptContext, so the finalized
               program must carry a gate; [purpose] is required, so there is
               always one to record. *)
            spending_guard =
              Some { guard_context_var = context_var;
                     guard_site = decoder_use_site;
                     guard_reject = reject;
                     guard_purpose = purpose;
                     map_generated_names = false };
            (* The callback's spent intent, if any, rides along: the
               decoded entry point wraps but does not replace it. *)
            spent_ref = callback.spent_ref;
            decoded_context = Some context_var }

let with_decoded_context ~purpose ~scope ~context_var
    ~decoder_use_site ~stable_projection_site ~reject ~body =
  with_decoded_context_d2 ~purpose ~scope ~context_var
    ~decoder_use_site ~stable_projection_site ~reject ~d2_checks:false ~body

(** Project the ScriptContext/TxInfo fields without proving any envelope
    shape (lane 96 r4, ruling 18 opt-out). The callback receives the same
    [decoded_context] record [with_decoded_context] hands out, so every
    [in_context] leg runs unchanged; the projections are raw walks, so a
    malformed envelope faults a builtin or runs the legs instead of
    ending in an error term — exactly the general route's unchecked
    projection. The purpose gate is still recorded (a finalized program
    must carry one); {!term} discharges it tag-only when the frontend
    passes [`Purpose_tag_only]. *)
let with_projected_context ~purpose ~scope ~context_var ~decoder_use_site
    ~stable_projection_site ~reject ~body =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site decoder_use_site in
  let* () = validate_message "reject" reject in
  let* () =
    match stable_projection_site with
    | None -> Ok ()
    | Some site -> validate_site site
  in
  let dummy =
    { scope;
      body = Cps_builder.halt (span decoder_use_site)
        (Cps_builder.unit (span decoder_use_site));
      evidence = []; generated_names = []; owner = None;
      spending_guard = None; spent_ref = None; decoded_context = None }
  in
  let* b =
    builder ~scope ~context_var ~success:dummy
      (Option.to_list stable_projection_site)
  in
  let site = decoder_use_site in
  let* cn = context_names b site in
  let* redeemer_t_k = fresh b ~role:"projected_redeemer_tail_k" ~index:0 site in
  let* redeemer_t = fresh b ~role:"projected_redeemer_tail" ~index:0 site in
  let* redeemer_k = fresh b ~role:"projected_redeemer_head_k" ~index:0 site in
  let* redeemer = fresh b ~role:"projected_redeemer" ~index:0 site in
  let* outputs_at_k = fresh b ~role:"projected_outputs_tail_k" ~index:0 site in
  let* outputs_at = fresh b ~role:"projected_outputs_tail" ~index:0 site in
  let* outputs_k = fresh b ~role:"projected_outputs_head_k" ~index:0 site in
  let* outputs = fresh b ~role:"projected_outputs" ~index:0 site in
  let* range_at_k =
    fresh b ~role:"projected_range_tail_k" ~index:0 site
  in
  let* range_at = fresh b ~role:"projected_range_tail" ~index:0 site in
  let* range_k = fresh b ~role:"projected_range_head_k" ~index:0 site in
  let* valid_range = fresh b ~role:"projected_valid_range" ~index:0 site in
  let* sigs_at_k = fresh b ~role:"projected_signatories_tail_k" ~index:0 site in
  let* sigs_at = fresh b ~role:"projected_signatories_tail" ~index:0 site in
  let* sigs_k = fresh b ~role:"projected_signatories_head_k" ~index:0 site in
  let* signatories = fresh b ~role:"projected_signatories" ~index:0 site in
  let owner = ref () in
  let context =
    { owner; purpose; scope; context_var;
      projection_site = stable_projection_site;
      raw_context_fields = cn.sc_fields;
      raw_redeemer = redeemer; raw_outputs = outputs;
      raw_valid_range = valid_range; raw_signatories = signatories }
  in
  let* callback = body context in
  let* () = accept_callback ~owner callback in
  let* () = validate_fragment_metadata callback in
  if callback.scope.stable_name <> scope.stable_name then
    scope_mismatch scope callback.scope
  else
    let callback_collision =
      List.find_opt (fun evidence -> Hashtbl.mem b.used evidence.name)
        callback.evidence
    in
    match callback_collision with
    | Some evidence -> duplicate_name evidence.name
    | None ->
        let sp = span site in
        (* Raw head projection: [head_var] is the head of the [n]-times
           tail of [from_var]. Short lists fault the tail/head builtin
           (the general route's unchecked projection does the same);
           extra fields stay ignored. Each projection walks under its own
           sub-site: the shared [tails] helper names its binders per
           site, so overlapping walks (outputs/range/signatories) from
           one site would collide. *)
        let project_field suffix tail_k tail_var head_k head_var ~from_var
            ~n body =
          let sub =
            { site with stable_name = site.stable_name ^ "-" ^ suffix }
          in
          let sub_sp = span sub in
          let* tail_term = tails b sub ~from_var ~n ~k:tail_k in
          Ok
            (Cps_builder.letcont sub_sp tail_k [ tail_var ]
               (Cps_builder.letcont sub_sp head_k [ head_var ] body
                  (Cps_builder.prim sub_sp C.PHeadList [ v sub_sp tail_var ]
                     head_k))
               tail_term)
        in
        let* with_signatories =
          project_field "signatories" sigs_at_k sigs_at sigs_k signatories
            ~from_var:cn.ti_fields ~n:P.TxInfo.signatories callback.body
        in
        let* with_range =
          project_field "range" range_at_k range_at range_k valid_range
            ~from_var:cn.ti_fields ~n:P.TxInfo.valid_range with_signatories
        in
        let* with_outputs =
          project_field "outputs" outputs_at_k outputs_at outputs_k outputs
            ~from_var:cn.ti_fields ~n:P.TxInfo.outputs with_range
        in
        let* with_redeemer =
          project_field "redeemer" redeemer_t_k redeemer_t redeemer_k
            redeemer ~from_var:cn.sc_fields ~n:1 with_outputs
        in
        let ti_fields_body =
          Cps_builder.letcont sp cn.ti_snd_k [ cn.ti_fields ] with_redeemer
            (Cps_builder.prim sp C.PSndPair [ v sp cn.ti_pair ] cn.ti_snd_k)
        in
        let ti_body =
          Cps_builder.letcont sp cn.ti_uc_k [ cn.ti_pair ] ti_fields_body
            (Cps_builder.prim sp C.PUnConstrData
               [ v sp cn.txinfo ] cn.ti_uc_k)
        in
        let txinfo_body =
          Cps_builder.letcont sp cn.txinfo_k [ cn.txinfo ] ti_body
            (Cps_builder.prim sp C.PHeadList [ v sp cn.sc_fields ]
               cn.txinfo_k)
        in
        let sc_fields_body =
          Cps_builder.letcont sp cn.sc_snd_k [ cn.sc_fields ] txinfo_body
            (Cps_builder.prim sp C.PSndPair [ v sp cn.sc_pair ] cn.sc_snd_k)
        in
        let decoded_body =
          Cps_builder.letcont sp cn.sc_uc_k [ cn.sc_pair ] sc_fields_body
            (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ]
               cn.sc_uc_k)
        in
        let stable_evidence =
          List.filter (fun e -> not e.use_site) b.local_evidence
        in
        let outer_generated_evidence =
          List.filter (fun e -> e.use_site) b.local_evidence
        in
        Ok
          { scope; body = decoded_body;
            evidence = stable_evidence @ callback.evidence
                       @ outer_generated_evidence;
            generated_names = callback.generated_names
                              @ b.local_generated;
            owner = None;
            (* Same S-02 obligation as [with_decoded_context]: this entry
               point projects the ScriptContext, so the finalized program
               must carry the declared purpose gate. *)
            spending_guard =
              Some { guard_context_var = context_var;
                     guard_site = decoder_use_site;
                     guard_reject = reject;
                     guard_purpose = purpose;
                     map_generated_names = false };
            (* The callback's spent intent, if any, rides along: the
               projected entry point wraps but does not replace it. *)
            spent_ref = callback.spent_ref;
            decoded_context = Some context_var }

(** Dispatch a constructor-valued redeemer after the shared outer decoder has
    established the exact V3 ScriptContext and TxInfo shapes. *)
let dispatch_redeemer_constr_in_context_d2 ~context ~branches ~dispatch_site
    ~reject ~d2_checks =
  let* () = validate_message "reject" reject in
  let* projection_site =
    match context.projection_site with
    | Some site -> Ok site
    | None ->
        error ~code:"A4G-E-PROJECTION"
          "A4g constructor dispatch requires stable projection evidence"
  in
  let* () = validate_site dispatch_site in
  let rec validate_branches seen = function
    | [] -> Ok ()
    | branch :: rest ->
        let* () = validate_site branch.constr_site in
        if branch.constr_tag < 0 then
          error ~code:"A4G-E-CONSTR-TAG"
            "A4g constructor dispatch tags must be non-negative"
        else if branch.constr_arity < 0 then
          error ~code:"A4G-E-CONSTR-ARITY"
            "A4g constructor dispatch arities must be non-negative"
        else if List.mem branch.constr_tag seen then
          error ~code:"A4G-E-EQUAL-TAGS"
            "A4g constructor dispatch tags must be distinct"
        else if
          branch.constr_branch.scope.stable_name
          <> context.scope.stable_name
        then scope_mismatch context.scope branch.constr_branch.scope
        else
          let* () = validate_fragment_metadata branch.constr_branch in
          let* () =
            validate_no_fields_term branch.constr_branch.body
          in
          let* () =
            accept_downstream ~expected_owner:(Some context.owner)
              branch.constr_branch
          in
          validate_branches (branch.constr_tag :: seen) rest
  in
  (match branches with
  | [] ->
      error ~code:"A4G-E-CONSTR-BRANCHES"
        "A4g constructor dispatch needs at least one branch"
  | first :: peers ->
      let* () = validate_branches [] branches in
      let sites = List.map (fun branch -> branch.constr_site) branches in
      let* b =
        in_context_builder context ~success:first.constr_branch
          (sites @ [ dispatch_site ])
      in
      let rec reserve_peers = function
        | [] -> Ok ()
        | branch :: rest ->
            let* () = reserve_peer_metadata b branch.constr_branch in
            reserve_peers rest
      in
      let* () = reserve_peers peers in
      let* redeemer_pair_k =
        fresh b ~role:"redeemer_constr_pair_k" ~index:0 projection_site
      in
      let* redeemer_pair =
        fresh b ~role:"redeemer_constr_pair" ~index:0 projection_site
      in
      let* redeemer_tag_k =
        fresh b ~role:"redeemer_constr_tag_k" ~index:0 projection_site
      in
      let* redeemer_tag =
        fresh b ~role:"redeemer_constr_tag" ~index:0 projection_site
      in
      let* redeemer_fields_k =
        fresh b ~role:"redeemer_constr_fields_k" ~index:0 projection_site
      in
      let* redeemer_fields =
        fresh b ~role:"redeemer_constr_fields" ~index:0 projection_site
      in
      let dispatch_sp = span dispatch_site in
      let rec build_branches index = function
        | [] -> Ok (Cps_builder.error dispatch_sp reject)
        | branch :: rest ->
            (* D2: null-prove the redeemer-fields walk, so a short
               redeemer (fewer fields than the arm's arity) rejects by
               name at -O0/-O1/-O2 instead of faulting tailList
               (redeemer-shape class, ADDENDUM 3).  At default/O3 the raw
               steps stand. *)
            let* exact =
              validate_exact_list b branch.constr_site ~d2_checks
                ~label:("redeemer_constr_" ^ string_of_int index)
                ~from_var:redeemer_fields ~expected:branch.constr_arity
                ~reject ~body:branch.constr_branch.body
            in
            let* equal_k =
              fresh b ~role:"redeemer_constr_equals_k" ~index
                branch.constr_site
            in
            let* equal =
              fresh b ~role:"redeemer_constr_equals" ~index
                branch.constr_site
            in
            let* next = build_branches (index + 1) rest in
            let sp = span branch.constr_site in
            Ok
              (Cps_builder.letcont sp equal_k [ equal ]
                 (Cps_builder.if_ sp (v sp equal) exact next)
                 (Cps_builder.prim sp C.PEq
                    [ v sp redeemer_tag; i sp branch.constr_tag ] equal_k))
      in
      let* branch_body = build_branches 0 branches in
      let projection_sp = span projection_site in
      let body =
        Cps_builder.letcont projection_sp redeemer_pair_k [ redeemer_pair ]
          (Cps_builder.letcont projection_sp redeemer_tag_k [ redeemer_tag ]
             (Cps_builder.letcont projection_sp redeemer_fields_k
                [ redeemer_fields ] branch_body
                (Cps_builder.prim projection_sp C.PSndPair
                   [ v projection_sp redeemer_pair ] redeemer_fields_k))
             (Cps_builder.prim projection_sp C.PFstPair
                [ v projection_sp redeemer_pair ] redeemer_tag_k))
          (Cps_builder.prim projection_sp C.PUnConstrData
             [ v projection_sp context.raw_redeemer ] redeemer_pair_k)
      in
      (* D2: kind-probe the redeemer before the dispatch unwrap, so a
         non-Constr redeemer rejects by name at -O0/-O1/-O2 instead of
         faulting UnConstrData (redeemer-shape class, ADDENDUM 3).  At
         default/O3 the unwrap faults. *)
      let* body_checked =
        if d2_checks then
          d2_kind_probe b projection_sp ~label:"redeemer"
            ~value:context.raw_redeemer ~want:0 ~reject body
        else Ok body
      in
      let all_evidence =
        List.concat_map
          (fun branch -> branch.constr_branch.evidence)
          branches
      in
      let all_generated =
        List.concat_map
          (fun branch -> branch.constr_branch.generated_names)
          branches
      in
      Ok
        { scope = context.scope; body = body_checked;
          evidence = b.local_evidence @ all_evidence;
          generated_names = b.local_generated @ all_generated;
          owner = Some context.owner; spending_guard = None;
          spent_ref = None;
          decoded_context = None })

let dispatch_redeemer_constr_in_context ~context ~branches ~dispatch_site
    ~reject =
  dispatch_redeemer_constr_in_context_d2 ~context ~branches ~dispatch_site
    ~reject ~d2_checks:false

let dispatch_redeemer_constr_d2 ~purpose ~scope ~context_var ~projection_site
    ~branches ~dispatch_site ~d2_checks ~reject =
  with_decoded_context_d2 ~purpose ~scope ~context_var
    ~decoder_use_site:projection_site
    ~stable_projection_site:(Some projection_site) ~reject ~d2_checks
    ~body:(fun context ->
      dispatch_redeemer_constr_in_context_d2 ~context ~branches
        ~dispatch_site ~reject ~d2_checks)

let dispatch_redeemer_constr ~purpose ~scope ~context_var ~projection_site
    ~branches ~dispatch_site ~reject =
  dispatch_redeemer_constr_d2 ~purpose ~scope ~context_var ~projection_site
    ~branches ~dispatch_site ~d2_checks:false ~reject

(* A dispatcher has two opaque peer continuations rather than the
   downstream/success shape used by the predicate builders above.  Reserve
   all peer names before allocating local names, and retain evidence in the
   documented order: four local sites (projection, first branch, second
   branch, dispatch), first-branch evidence, then second-branch evidence. *)
(** W10-D003 / S-02 Minting: accept iff the script is running for the Minting
    purpose and its own CurrencySymbol equals [policy].

    The gate emitted by {!term} proves the ScriptInfo is [Constr 0] with one
    field, so this body's own walk to the policy bytes cannot be reached under
    a Spending context. The comparison is on the exact CurrencySymbol bytes
    projected from ScriptInfo, not on any host-supplied value.

    This is the Minting counterpart of {!signer_present}: it is a purpose and
    identity check, not a full one-shot policy. *)
let minting_policy_is ~scope ~context_var ~policy ~site ~reject ~success =
  let* () = validate_message "reject" reject in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let* uc_k = fresh b ~role:"mint_context_unconstr_k" ~index:0 site in
  let* pair = fresh b ~role:"mint_context_pair" ~index:0 site in
  let* snd_k = fresh b ~role:"mint_context_snd_k" ~index:0 site in
  let* fields = fresh b ~role:"mint_context_fields" ~index:0 site in
  let* t1_k = fresh b ~role:"mint_context_tail_k" ~index:1 site in
  let* t1 = fresh b ~role:"mint_context_tail" ~index:1 site in
  let* t2_k = fresh b ~role:"mint_context_tail_k" ~index:2 site in
  let* t2 = fresh b ~role:"mint_context_tail" ~index:2 site in
  let* si_k = fresh b ~role:"mint_script_info_k" ~index:0 site in
  let* si = fresh b ~role:"mint_script_info" ~index:0 site in
  let* si_uc_k = fresh b ~role:"mint_script_info_unconstr_k" ~index:0 site in
  let* si_pair = fresh b ~role:"mint_script_info_pair" ~index:0 site in
  let* si_snd_k = fresh b ~role:"mint_script_info_snd_k" ~index:0 site in
  let* si_fields = fresh b ~role:"mint_script_info_fields" ~index:0 site in
  let* policy_k = fresh b ~role:"mint_policy_data_k" ~index:0 site in
  let* policy_data = fresh b ~role:"mint_policy_data" ~index:0 site in
  let* bytes_k = fresh b ~role:"mint_policy_unb_k" ~index:0 site in
  let* policy_bytes = fresh b ~role:"mint_policy_bytes" ~index:0 site in
  let* eq_k = fresh b ~role:"mint_policy_equals_k" ~index:0 site in
  let* equal = fresh b ~role:"mint_policy_equal" ~index:0 site in
  let decision =
    Cps_builder.letcont sp eq_k [ equal ]
      (Cps_builder.if_ sp (v sp equal) success.body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PEqualsByteString
         [ v sp policy_bytes; bytes sp policy ] eq_k)
  in
  let unwrap_policy =
    Cps_builder.letcont sp bytes_k [ policy_bytes ] decision
      (Cps_builder.prim sp C.PUnBData [ v sp policy_data ] bytes_k)
  in
  let project_policy =
    Cps_builder.letcont sp policy_k [ policy_data ] unwrap_policy
      (Cps_builder.prim sp C.PHeadList [ v sp si_fields ] policy_k)
  in
  let script_info_fields =
    Cps_builder.letcont sp si_snd_k [ si_fields ] project_policy
      (Cps_builder.prim sp C.PSndPair [ v sp si_pair ] si_snd_k)
  in
  let script_info_pair =
    Cps_builder.letcont sp si_uc_k [ si_pair ] script_info_fields
      (Cps_builder.prim sp C.PUnConstrData [ v sp si ] si_uc_k)
  in
  let script_info =
    Cps_builder.letcont sp si_k [ si ] script_info_pair
      (Cps_builder.prim sp C.PHeadList [ v sp t2 ] si_k)
  in
  let context_tails =
    Cps_builder.letcont sp t1_k [ t1 ]
      (Cps_builder.letcont sp t2_k [ t2 ] script_info
         (Cps_builder.prim sp C.PTailList [ v sp t1 ] t2_k))
      (Cps_builder.prim sp C.PTailList [ v sp fields ] t1_k)
  in
  let context_fields =
    Cps_builder.letcont sp snd_k [ fields ] context_tails
      (Cps_builder.prim sp C.PSndPair [ v sp pair ] snd_k)
  in
  let body =
    Cps_builder.letcont sp uc_k [ pair ] context_fields
      (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] uc_k)
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = Guard_minting;
           map_generated_names = false })

(** W10-D003 / FC04 mint leg: accept iff, under this script's own
    CurrencySymbol, the transaction mints exactly one TokenName at quantity
    exactly one.

    The policy is projected from ScriptInfo, never supplied by the host, so the
    check is about *this* script's own policy. Assets of unrelated policies are
    allowed and skipped, which is what makes this usable in a real transaction
    that mints more than one policy. A second entry for our own policy is
    rejected rather than merged.

    When [max_policies] is omitted the walk continues until the map is null.
    When it is supplied, exceeding that author-declared bound rejects rather
    than truncating. There is no teaching ceiling. This is the mint half of a
    one-shot policy: it does not yet require the authority TxOutRef to be
    consumed.

    Envelope sharing: when [~ti_fields_var] names a variable already bound
    to the TxInfo fields list (decoded from the same context upstream),
    the mint tail walks off that variable instead of decoding the
    ScriptContext and TxInfo envelopes a second time. The caller
    guarantees the envelope: with the ledger checks on, the upstream
    decode proves the same tag, arity and length the skipped walk would;
    with ledger-context (or txinfo-arity) off, the skipped checks are the
    ledger-envelope checks the flag drops. The ScriptInfo policy
    projection is per-leg and unchanged. No other caller passes it, so
    every existing call keeps the previous term bit-identical. *)
let[@warning "-16"] minting_exactly_one_token_d2 ~scope ~context_var ?max_policies
    ?ti_fields_var ~d2_checks ~site ~reject ?fail_term ~success =
  let* () = validate_message "reject" reject in
  let* bound =
    validate_optional_max ~code:"A4G-E-MINT-BOUND" ~label:"minting bound"
      ~minimum:1 max_policies
  in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let n role index = fresh b ~role:("mint1_" ^ role) ~index site in
  let* c_uc_k = n "ctx_uc_k" 0 in
  let* c_pair = n "ctx_pair" 0 in
  let* c_snd_k = n "ctx_snd_k" 0 in
  let* c_fields = n "ctx_fields" 0 in
  let* st1_k = n "si_tail_k" 1 in
  let* st1 = n "si_tail" 1 in
  let* st2_k = n "si_tail_k" 2 in
  let* st2 = n "si_tail" 2 in
  let* si_k = n "si_k" 0 in
  let* si = n "si" 0 in
  let* si_uc_k = n "si_uc_k" 0 in
  let* si_pair = n "si_pair" 0 in
  let* si_snd_k = n "si_snd_k" 0 in
  let* si_fields = n "si_fields" 0 in
  let* pol_k = n "policy_data_k" 0 in
  let* pol_data = n "policy_data" 0 in
  let* polb_k = n "policy_unb_k" 0 in
  let* policy_bytes = n "policy_bytes" 0 in
  let* ti_k = n "txinfo_k" 0 in
  let* ti = n "txinfo" 0 in
  let* ti_uc_k = n "txinfo_uc_k" 0 in
  let* ti_pair = n "txinfo_pair" 0 in
  let* ti_snd_k = n "txinfo_snd_k" 0 in
  let* ti_fields = n "txinfo_fields" 0 in
  let* mint_k = n "mint_k" 0 in
  let* mint_data = n "mint_data" 0 in
  let* map_k = n "mint_map_k" 0 in
  let* map_list = n "mint_map" 0 in
  let* self = n "self" 0 in
  let* xs = n "xs" 0 in
  let* counter =
    match bound with
    | Walk_unbounded -> Ok None
    | Walk_at_most _ ->
        let* remaining = n "remaining" 0 in
        let* bound_k = n "bound_k" 0 in
        let* over_bound = n "over_bound" 0 in
        let* decrement_k = n "decrement_k" 0 in
        let* remaining2 = n "remaining2" 0 in
        Ok
          (Some
             { remaining; remaining2; decrement_k; bound_k; over_bound })
  in
  let* found = n "found" 0 in
  let* null_k = n "null_k" 0 in
  let* is_nil = n "is_nil" 0 in
  let* head_k = n "head_k" 0 in
  let* head_pair = n "head_pair" 0 in
  let* fst_k = n "key_k" 0 in
  let* key_data = n "key_data" 0 in
  let* keyb_k = n "key_unb_k" 0 in
  let* key_bytes = n "key_bytes" 0 in
  let* eq_k = n "key_equals_k" 0 in
  let* matches = n "matches" 0 in
  let* tail_k = n "tail_k" 0 in
  let* tail = n "tail" 0 in
  let* next_found = n "next_found" 0 in
  let* loop = n "loop" 0 in
  let* tm_k = n "tokens_data_k" 0 in
  let* tm_data = n "tokens_data" 0 in
  let* tml_k = n "tokens_map_k" 0 in
  let* tm_list = n "tokens_map" 0 in
  let* tok_k = n "token_head_k" 0 in
  let* tok_pair = n "token_pair" 0 in
  let* tt_k = n "token_tail_k" 0 in
  let* tok_tail = n "token_tail" 0 in
  let* one_k = n "token_null_k" 0 in
  let* is_one = n "token_is_one" 0 in
  let* q_k = n "quantity_data_k" 0 in
  let* qty_data = n "quantity_data" 0 in
  let* qi_k = n "quantity_k" 0 in
  let* qty = n "quantity" 0 in
  let* qeq_k = n "quantity_equals_k" 0 in
  let* qty_ok = n "quantity_ok" 0 in
  let reject_term = Cps_builder.error sp reject in
  (* Lane 88 (B1): the leg-false branch. Verdict sites (wrong quantity,
     wrong token count, policy absent) run [fail_term] when given, so the
     leg honors [or]/[not]/[if]; the duplicate-policy entry stays a located
     reject (a second entry for our policy is a malformed Value, rejected
     rather than merged — the backend walk law). The bound overflow and
     builtin faults are unchanged. [None] keeps every site bit-identical. *)
  let* fail_k =
    match fail_term with
    | None -> Ok None
    | Some _ ->
        let* k = fresh b ~role:"leg_fail_k" ~index:0 site in
        Ok (Some k)
  in
  let fail_branch =
    match (fail_term, fail_k) with
    | Some _, Some k -> Cps_builder.cont_app sp k []
    | _ -> reject_term
  in
  (* Recurse with [next_found] bound to whether our policy has been seen. *)
  let remaining_name =
    match counter with None -> None | Some r -> Some r.remaining
  in
  let advance =
    list_walk_advance ~sp ~self ~xs ~tail_k ~tail
      ~next_args:[ v sp next_found ] counter
  in
  let skip = C.TLet (next_found, v sp found, advance) in
  (* Our policy: exactly one token name, quantity exactly one. *)
  let inspect_tokens =
    let quantity_is_one =
      Cps_builder.letcont sp q_k [ qty_data ]
        (Cps_builder.letcont sp qi_k [ qty ]
           (Cps_builder.letcont sp qeq_k [ qty_ok ]
              (Cps_builder.if_ sp (v sp qty_ok)
                 (C.TLet (next_found, Cps_builder.bool sp true, advance))
                 fail_branch)
              (Cps_builder.prim sp C.PEq [ v sp qty; i sp 1 ] qeq_k))
           (Cps_builder.prim sp C.PUnIData [ v sp qty_data ] qi_k))
        (Cps_builder.prim sp C.PSndPair [ v sp tok_pair ] q_k)
    in
    let exactly_one_name =
      Cps_builder.letcont sp tok_k [ tok_pair ]
        (Cps_builder.letcont sp tt_k [ tok_tail ]
           (Cps_builder.letcont sp one_k [ is_one ]
              (Cps_builder.if_ sp (v sp is_one) quantity_is_one fail_branch)
              (Cps_builder.prim sp C.PNullList [ v sp tok_tail ] one_k))
           (Cps_builder.prim sp C.PTailList [ v sp tm_list ] tt_k))
        (Cps_builder.prim sp C.PHeadList [ v sp tm_list ] tok_k)
    in
    Cps_builder.letcont sp tm_k [ tm_data ]
      (Cps_builder.letcont sp tml_k [ tm_list ] exactly_one_name
         (Cps_builder.prim sp C.PUnMapData [ v sp tm_data ] tml_k))
      (Cps_builder.prim sp C.PSndPair [ v sp head_pair ] tm_k)
  in
  (* A second entry for our own policy is a malformed Value; reject it rather
     than letting the first match stand. *)
  let on_match =
    Cps_builder.if_ sp (v sp found) reject_term inspect_tokens
  in
  let classify_entry =
    Cps_builder.letcont sp head_k [ head_pair ]
      (Cps_builder.letcont sp fst_k [ key_data ]
         (Cps_builder.letcont sp keyb_k [ key_bytes ]
            (Cps_builder.letcont sp eq_k [ matches ]
               (Cps_builder.if_ sp (v sp matches) on_match skip)
               (Cps_builder.prim sp C.PEqualsByteString
                  [ v sp key_bytes; v sp policy_bytes ] eq_k))
            (Cps_builder.prim sp C.PUnBData [ v sp key_data ] keyb_k))
         (Cps_builder.prim sp C.PFstPair [ v sp head_pair ] fst_k))
      (Cps_builder.prim sp C.PHeadList [ v sp xs ] head_k)
  in
  let walk =
    list_walk_null ~sp ~xs ~null_k ~is_nil
      ~on_null:(Cps_builder.if_ sp (v sp found) success.body fail_branch)
      ~on_element:classify_entry ~reject_term counter
  in
  let walk_fix =
    fix_list_walk ~self ~xs ?remaining:remaining_name ~found walk
  in
  let run_walk =
    Cps_builder.letcont sp map_k [ map_list ]
      (C.TLet
         ( loop,
           walk_fix,
           start_list_walk ~sp ~loop ~xs_term:(v sp map_list)
             [ Cps_builder.bool sp false ] bound ))
      (Cps_builder.prim sp C.PUnMapData [ v sp mint_data ] map_k)
  in
  (* TxInfo field 4 is the mint Value. The step binders [tails] derives
     below are <mint_k>_m<N> / <mint_data>_m<N>; claim each through the
     builder before building so a downstream match is a duplicate-name
     error rather than a silent capture (DEF-D-02). *)
  let rec claim_mint_steps index =
    if index < 1 then Ok ()
    else
      let* () = claim_generated b (Printf.sprintf "%s_m%d" mint_k index) in
      let* () = claim_generated b (Printf.sprintf "%s_m%d" mint_data index) in
      claim_mint_steps (index - 1)
  in
  let* () = claim_mint_steps P.TxInfo.mint in
  let mint_ti_fields =
    match ti_fields_var with Some v -> v | None -> ti_fields
  in
  let project_mint =
    let rec tails current index body =
      if index = 0 then body
      else
        let k = Printf.sprintf "%s_m%d" mint_k index in
        let value = Printf.sprintf "%s_m%d" mint_data index in
        Cps_builder.letcont sp k [ value ] (tails value (index - 1) body)
          (Cps_builder.prim sp C.PTailList [ v sp current ] k)
    in
    let last = Printf.sprintf "%s_m%d" mint_data 1 in
    tails mint_ti_fields P.TxInfo.mint
      (Cps_builder.letcont sp mint_k [ mint_data ] run_walk
         (Cps_builder.prim sp C.PHeadList [ v sp last ] mint_k))
  in
  (* D2: kind-probe TxInfo before its unwrap; the head above is
     safe on a Constr context (the probe below runs first). *)
  let txinfo_unwrap =
    Cps_builder.prim sp C.PUnConstrData [ v sp ti ] ti_uc_k
  in
  let* txinfo_unwrap_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"mint1_txinfo" ~value:ti ~want:0
        ~reject:reject txinfo_unwrap
    else Ok txinfo_unwrap
  in
  let txinfo_fields_body =
    Cps_builder.letcont sp ti_k [ ti ]
      (Cps_builder.letcont sp ti_uc_k [ ti_pair ]
         (Cps_builder.letcont sp ti_snd_k [ ti_fields ] project_mint
            (Cps_builder.prim sp C.PSndPair [ v sp ti_pair ] ti_snd_k))
         txinfo_unwrap_checked)
      (Cps_builder.prim sp C.PHeadList [ v sp c_fields ] ti_k)
  in
  let after_policy =
    (* Shared envelope: the mint tail already walks off the upstream
       fields list, so the per-leg TxInfo decode is dropped; otherwise
       decode as before. *)
    match ti_fields_var with Some _ -> project_mint | None -> txinfo_fields_body
  in
  (* ScriptInfo field 2 carries our own CurrencySymbol. *)
  let project_policy =
    Cps_builder.letcont sp st1_k [ st1 ]
      (Cps_builder.letcont sp st2_k [ st2 ]
         (Cps_builder.letcont sp si_k [ si ]
            (Cps_builder.letcont sp si_uc_k [ si_pair ]
               (Cps_builder.letcont sp si_snd_k [ si_fields ]
                  (Cps_builder.letcont sp pol_k [ pol_data ]
                     (Cps_builder.letcont sp polb_k [ policy_bytes ]
                        after_policy
                        (Cps_builder.prim sp C.PUnBData
                           [ v sp pol_data ] polb_k))
                     (Cps_builder.prim sp C.PHeadList [ v sp si_fields ] pol_k))
                  (Cps_builder.prim sp C.PSndPair [ v sp si_pair ] si_snd_k))
               (Cps_builder.prim sp C.PUnConstrData [ v sp si ] si_uc_k))
            (Cps_builder.prim sp C.PHeadList [ v sp st2 ] si_k))
         (Cps_builder.prim sp C.PTailList [ v sp st1 ] st2_k))
      (Cps_builder.prim sp C.PTailList [ v sp c_fields ] st1_k)
  in
  (* D2: kind-probe the context before its unwrap. *)
  let context_unwrap =
    Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] c_uc_k
  in
  let* context_unwrap_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"mint1_ctx" ~value:context_var
        ~want:0 ~reject:reject context_unwrap
    else Ok context_unwrap
  in
  let body =
    Cps_builder.letcont sp c_uc_k [ c_pair ]
      (Cps_builder.letcont sp c_snd_k [ c_fields ] project_policy
         (Cps_builder.prim sp C.PSndPair [ v sp c_pair ] c_snd_k))
      context_unwrap_checked
  in
  (* Lane 88 (B1): bind the leg-false continuation once around the whole
     walk, so every verdict site jumps to one shared node instead of
     duplicating the other branch at each site. *)
  let body =
    match (fail_term, fail_k) with
    | Some t, Some k -> Cps_builder.letcont sp k [] t body
    | _ -> body
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = Guard_minting;
           map_generated_names = false })

let[@warning "-16"] minting_exactly_one_token ~scope ~context_var ?max_policies
    ?ti_fields_var ~site ~reject ?fail_term ~success =
  minting_exactly_one_token_d2 ~scope ~context_var ?max_policies
    ?ti_fields_var ~d2_checks:false ~site ~reject ?fail_term ~success

(** W10-D003 / FC04 authority leg: accept iff the frozen authority reference is
    among [TxInfo.inputs] exactly once.

    Composing this above {!minting_exactly_one_token} gives a one-shot policy:
    the authority reference can be consumed only once on chain, so the mint it
    authorises cannot be repeated.

    Occurring twice rejects rather than counting as present. When
    [max_inputs] is omitted the walk continues until the list is null. When
    it is supplied, exceeding that author-declared bound rejects rather than
    truncating. There is no teaching ceiling.

    The input encoding is the ledger's [TxInInfo = Constr 0 [TxOutRef,
    TxOut]] with [TxOutRef = Constr 0 [TxId ByteString, Integer]] (S1 ABI
    migration; was the DEF-011 teaching [Constr 0 [B; I; TxOut]] flat
    form).  A non-Constr TxInInfo/TxOutRef fails the [PUnConstrData]
    builtin and the validator fails closed.

    Envelope sharing: when [~ti_fields_var] names a variable already bound
    to the TxInfo fields list (decoded from the same context upstream),
    the inputs tail walks off that variable instead of decoding the
    ScriptContext and TxInfo envelopes a second time. The caller
    guarantees the envelope: with the ledger checks on, the upstream
    decode proves the same tag, arity and length the skipped walk would;
    with ledger-context (or txinfo-arity) off, the skipped checks are the
    ledger-envelope checks the flag drops. No other caller passes it, so
    every existing call keeps the previous term bit-identical. *)
let[@warning "-16"] minting_authority_input_spent_d2 ~scope ~context_var ~tx_id
    ~index ?max_inputs ?ti_fields_var ~d2_checks ~site ~reject ?fail_term
    ~success =
  let* () = validate_message "reject" reject in
  let* bound =
    validate_optional_max ~code:"A4G-E-AUTHORITY-BOUND"
      ~label:"authority bound" ~minimum:1 max_inputs
  in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let n role idx = fresh b ~role:("auth_" ^ role) ~index:idx site in
  let* c_uc_k = n "ctx_uc_k" 0 in
  let* c_pair = n "ctx_pair" 0 in
  let* c_snd_k = n "ctx_snd_k" 0 in
  let* c_fields = n "ctx_fields" 0 in
  let* ti_k = n "txinfo_k" 0 in
  let* ti = n "txinfo" 0 in
  let* ti_uc_k = n "txinfo_uc_k" 0 in
  let* ti_pair = n "txinfo_pair" 0 in
  let* ti_snd_k = n "txinfo_snd_k" 0 in
  let* ti_fields = n "txinfo_fields" 0 in
  let* in_k = n "inputs_k" 0 in
  let* in_data = n "inputs_data" 0 in
  let* list_k = n "inputs_list_k" 0 in
  let* in_list = n "inputs_list" 0 in
  let* self = n "self" 0 in
  let* xs = n "xs" 0 in
  let* counter =
    match bound with
    | Walk_unbounded -> Ok None
    | Walk_at_most _ ->
        let* remaining = n "remaining" 0 in
        let* bound_k = n "bound_k" 0 in
        let* over_bound = n "over_bound" 0 in
        let* decrement_k = n "decrement_k" 0 in
        let* remaining2 = n "remaining2" 0 in
        Ok
          (Some
             { remaining; remaining2; decrement_k; bound_k; over_bound })
  in
  let* found = n "found" 0 in
  let* null_k = n "null_k" 0 in
  let* is_nil = n "is_nil" 0 in
  let* head_k = n "head_k" 0 in
  let* head_in = n "head_input" 0 in
  let* uc_k = n "input_uc_k" 0 in
  let* in_pair = n "input_pair" 0 in
  let* snd_k = n "input_snd_k" 0 in
  let* in_fields = n "input_fields" 0 in
  (* TxOutRef layer: field 0 of TxInInfo is the wrapped reference. *)
  let* ref_k = n "ref_data_k" 0 in
  let* ref_data = n "ref_data" 0 in
  let* ref_uc_k = n "ref_uc_k" 0 in
  let* ref_pair = n "ref_pair" 0 in
  let* ref_snd_k = n "ref_snd_k" 0 in
  let* ref_fields = n "ref_fields" 0 in
  let* id_k = n "tx_id_data_k" 0 in
  let* id_data = n "tx_id_data" 0 in
  let* idb_k = n "tx_id_unb_k" 0 in
  let* id_bytes = n "tx_id_bytes" 0 in
  let* ideq_k = n "tx_id_equals_k" 0 in
  let* id_eq = n "tx_id_equal" 0 in
  let* rest_k = n "index_rest_k" 0 in
  let* rest = n "index_rest" 0 in
  let* ix_k = n "index_data_k" 0 in
  let* ix_data = n "index_data" 0 in
  let* ixi_k = n "index_k" 0 in
  let* ix = n "index" 0 in
  let* ixeq_k = n "index_equals_k" 0 in
  let* ix_eq = n "index_equal" 0 in
  let* tail_k = n "tail_k" 0 in
  let* tail = n "tail" 0 in
  let* next_found = n "next_found" 0 in
  let* loop = n "loop" 0 in
  let reject_term = Cps_builder.error sp reject in
  (* Lane 88 (B1): only the walk-end verdict (the reference is absent)
     runs [fail_term] when given; the exactly-once duplicate stays a
     located reject, and the bound overflow and builtin faults are
     unchanged. [None] keeps every site bit-identical. *)
  let fail_branch =
    match fail_term with None -> reject_term | Some t -> t
  in
  let remaining_name =
    match counter with None -> None | Some r -> Some r.remaining
  in
  let advance =
    list_walk_advance ~sp ~self ~xs ~tail_k ~tail
      ~next_args:[ v sp next_found ] counter
  in
  let skip = C.TLet (next_found, v sp found, advance) in
  (* A second occurrence of the authority reference is rejected: "exactly
     once" is the property that makes the mint one-shot. *)
  let on_match =
    Cps_builder.if_ sp (v sp found) reject_term
      (C.TLet (next_found, Cps_builder.bool sp true, advance))
  in
  let match_index =
    Cps_builder.letcont sp rest_k [ rest ]
      (Cps_builder.letcont sp ix_k [ ix_data ]
         (Cps_builder.letcont sp ixi_k [ ix ]
            (Cps_builder.letcont sp ixeq_k [ ix_eq ]
               (Cps_builder.if_ sp (v sp ix_eq) on_match skip)
               (Cps_builder.prim sp C.PEq [ v sp ix; i sp index ] ixeq_k))
            (Cps_builder.prim sp C.PUnIData [ v sp ix_data ] ixi_k))
         (Cps_builder.prim sp C.PHeadList [ v sp rest ] ix_k))
      (Cps_builder.prim sp C.PTailList [ v sp ref_fields ] rest_k)
  in
  (* TxInInfo = Constr 0 [TxOutRef, TxOut]; TxOutRef = Constr 0 [TxId,
     Integer]: unwrap the reference, then compare field 0 (TxId bytes) and,
     on match, field 1 (index).  [classify_entry_body] consumes the bound
     head; the [on_element] wrapper below reads it off [xs]. *)
  let classify_entry_body =
    Cps_builder.letcont sp uc_k [ in_pair ]
      (Cps_builder.letcont sp snd_k [ in_fields ]
         (Cps_builder.letcont sp ref_k [ ref_data ]
            (Cps_builder.letcont sp ref_uc_k [ ref_pair ]
               (Cps_builder.letcont sp ref_snd_k [ ref_fields ]
                  (Cps_builder.letcont sp id_k [ id_data ]
                     (Cps_builder.letcont sp idb_k [ id_bytes ]
                        (Cps_builder.letcont sp ideq_k [ id_eq ]
                           (Cps_builder.if_ sp (v sp id_eq) match_index skip)
                           (Cps_builder.prim sp C.PEqualsByteString
                              [ v sp id_bytes; bytes sp tx_id ] ideq_k))
                        (Cps_builder.prim sp C.PUnBData
                           [ v sp id_data ] idb_k))
                     (Cps_builder.prim sp C.PHeadList
                        [ v sp ref_fields ] id_k))
                  (Cps_builder.prim sp C.PSndPair
                     [ v sp ref_pair ] ref_snd_k))
               (Cps_builder.prim sp C.PUnConstrData
                  [ v sp ref_data ] ref_uc_k))
            (Cps_builder.prim sp C.PHeadList
               [ v sp in_fields ] ref_k))
         (Cps_builder.prim sp C.PSndPair [ v sp in_pair ] snd_k))
      (Cps_builder.prim sp C.PUnConstrData [ v sp head_in ] uc_k)
  in
  let classify_entry =
    Cps_builder.letcont sp head_k [ head_in ]
      classify_entry_body
      (Cps_builder.prim sp C.PHeadList [ v sp xs ] head_k)
  in
  let walk =
    list_walk_null ~sp ~xs ~null_k ~is_nil
      ~on_null:(Cps_builder.if_ sp (v sp found) success.body fail_branch)
      ~on_element:classify_entry ~reject_term counter
  in
  let walk_fix =
    fix_list_walk ~self ~xs ?remaining:remaining_name ~found walk
  in
  let run_walk =
    Cps_builder.letcont sp list_k [ in_list ]
      (C.TLet
         ( loop,
           walk_fix,
           start_list_walk ~sp ~loop ~xs_term:(v sp in_list)
             [ Cps_builder.bool sp false ] bound ))
      (Cps_builder.prim sp C.PUnListData [ v sp in_data ] list_k)
  in
  let inputs_tail fields_var =
    Cps_builder.letcont sp in_k [ in_data ] run_walk
      (Cps_builder.prim sp C.PHeadList [ v sp fields_var ] in_k)
  in
  (* D2: kind-probe TxInfo before its unwrap; the head above is
     safe on a Constr context (the probe below runs first). *)
  let txinfo_unwrap =
    Cps_builder.prim sp C.PUnConstrData [ v sp ti ] ti_uc_k
  in
  let* txinfo_unwrap_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"authority_txinfo" ~value:ti ~want:0
        ~reject:reject txinfo_unwrap
    else Ok txinfo_unwrap
  in
  let project_inputs =
    Cps_builder.letcont sp ti_k [ ti ]
      (Cps_builder.letcont sp ti_uc_k [ ti_pair ]
         (Cps_builder.letcont sp ti_snd_k [ ti_fields ] (inputs_tail ti_fields)
            (Cps_builder.prim sp C.PSndPair [ v sp ti_pair ] ti_snd_k))
         txinfo_unwrap_checked)
      (Cps_builder.prim sp C.PHeadList [ v sp c_fields ] ti_k)
  in
  (* D2: kind-probe the context before its unwrap. *)
  let context_unwrap =
    Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] c_uc_k
  in
  let* context_unwrap_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"authority_ctx" ~value:context_var
        ~want:0 ~reject:reject context_unwrap
    else Ok context_unwrap
  in
  let body =
    match ti_fields_var with
    | Some v ->
        (* Shared envelope: the inputs tail already walks off the
           upstream fields list, so the per-leg ScriptContext and TxInfo
           decode is not emitted at all. *)
        inputs_tail v
    | None ->
        Cps_builder.letcont sp c_uc_k [ c_pair ]
          (Cps_builder.letcont sp c_snd_k [ c_fields ] project_inputs
             (Cps_builder.prim sp C.PSndPair [ v sp c_pair ] c_snd_k))
          context_unwrap_checked
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = Guard_minting;
           map_generated_names = false })

let[@warning "-16"] minting_authority_input_spent ~scope ~context_var ~tx_id
    ~index ?max_inputs ?ti_fields_var ~site ~reject ?fail_term ~success =
  minting_authority_input_spent_d2 ~scope ~context_var ~tx_id
    ~index ?max_inputs ?ti_fields_var ~d2_checks:false ~site ~reject
    ?fail_term ~success

(** W10-D001 / FC02: accept iff the ScriptContext redeemer is exactly
    [message].

    ScriptContext field 1 is the redeemer. This compares the exact bytes, so a
    prefix, a suffix, a differing byte, or a redeemer that is not a byte string
    at all all reject. It composes with the signer legs through the success
    continuation, which is how FC02 states "message ok AND owner signed". *)
let redeemer_message_is_d2 ~scope ~context_var ~message ~site ~reject
    ~d2_checks ~success =
  let* () = validate_message "reject" reject in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let n role = fresh b ~role:("redeemer_" ^ role) ~index:0 site in
  let* uc_k = n "ctx_uc_k" in
  let* pair = n "ctx_pair" in
  let* snd_k = n "ctx_snd_k" in
  let* fields = n "ctx_fields" in
  let* tail_k = n "tail_k" in
  let* tail = n "tail" in
  let* head_k = n "data_k" in
  let* data = n "data" in
  let* unb_k = n "unb_k" in
  let* value = n "bytes" in
  let* eq_k = n "equals_k" in
  let* equal = n "equal" in
  let decision =
    Cps_builder.letcont sp eq_k [ equal ]
      (Cps_builder.if_ sp (v sp equal) success.body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PEqualsByteString
         [ v sp value; bytes sp message ] eq_k)
  in
  let unwrap =
    Cps_builder.letcont sp unb_k [ value ] decision
      (Cps_builder.prim sp C.PUnBData [ v sp data ] unb_k)
  in
  (* D2: kind-probe the redeemer before unBData, so a non-bytes
     redeemer rejects by name at -O0/-O1/-O2 instead of faulting.
     At default/O3 the unwrap faults. *)
  let* unwrap_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"redeemer" ~value:data ~want:4 ~reject
        unwrap
    else Ok unwrap
  in
  let project =
    Cps_builder.letcont sp head_k [ data ] unwrap_checked
      (Cps_builder.prim sp C.PHeadList [ v sp tail ] head_k)
  in
  let skip_txinfo =
    Cps_builder.letcont sp tail_k [ tail ] project
      (Cps_builder.prim sp C.PTailList [ v sp fields ] tail_k)
  in
  let body =
    Cps_builder.letcont sp uc_k [ pair ]
      (Cps_builder.letcont sp snd_k [ fields ] skip_txinfo
         (Cps_builder.prim sp C.PSndPair [ v sp pair ] snd_k))
      (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] uc_k)
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = Guard_spending;
           map_generated_names = false })

let redeemer_message_is ~scope ~context_var ~message ~site ~reject ~success =
  redeemer_message_is_d2 ~scope ~context_var ~message ~site ~reject
    ~d2_checks:false ~success

(** {!redeemer_message_is} against an already decoded context. The comparison
    is the same byte-string equality over the same redeemer field the shared
    decoder projected; only the standalone UnConstrData / SndPair / TailList /
    HeadList projection repeats are removed, so moving a read here changes
    cost, not checks. *)
let redeemer_message_is_in_context_d2 ~context ~message ~site ~reject
    ~d2_checks ~success =
  let* () = validate_message "reject" reject in
  let* b = in_context_builder context ~success [ site ] in
  let sp = span site in
  let* unb_k = fresh b ~role:"redeemer_unb_k" ~index:0 site in
  let* value = fresh b ~role:"redeemer_bytes" ~index:0 site in
  let* eq_k = fresh b ~role:"redeemer_equals_k" ~index:0 site in
  let* equal = fresh b ~role:"redeemer_equal" ~index:0 site in
  let decision =
    Cps_builder.letcont sp eq_k [ equal ]
      (Cps_builder.if_ sp (v sp equal) success.body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PEqualsByteString
         [ v sp value; bytes sp message ] eq_k)
  in
  let body =
    Cps_builder.letcont sp unb_k [ value ] decision
      (Cps_builder.prim sp C.PUnBData [ v sp context.raw_redeemer ] unb_k)
  in
  (* D2: kind-probe the redeemer before unBData, so a non-bytes
     redeemer rejects by name at -O0/-O1/-O2 instead of faulting.
     At default/O3 the unwrap faults. *)
  let* body_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"redeemer" ~value:context.raw_redeemer
        ~want:4 ~reject body
    else Ok body
  in
  Ok (finish ~owner:(Some context.owner) b body_checked)

let redeemer_message_is_in_context ~context ~message ~site ~reject ~success =
  redeemer_message_is_in_context_d2 ~context ~message ~site ~reject
    ~d2_checks:false ~success

(** W10-D004 / FC06: accept iff [sha256(redeemer)] equals [digest].

    The redeemer carries the preimage and [digest] is the frozen hashlock, so
    the residual computes the hash on chain rather than trusting a host-side
    comparison. Composes with the signer legs through [success], which is how
    FC06's claim path states "preimage opens the lock AND the buyer signed".

    Only the digest is frozen; the preimage is whatever the spender supplies. *)
let redeemer_hash_is_d2 ~scope ~context_var ~digest ~site ~reject ~d2_checks
    ~success =
  let* () = validate_message "reject" reject in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let n role = fresh b ~role:("hashlock_" ^ role) ~index:0 site in
  let* uc_k = n "ctx_uc_k" in
  let* pair = n "ctx_pair" in
  let* snd_k = n "ctx_snd_k" in
  let* fields = n "ctx_fields" in
  let* tail_k = n "tail_k" in
  let* tail = n "tail" in
  let* head_k = n "data_k" in
  let* data = n "data" in
  let* unb_k = n "unb_k" in
  let* preimage = n "preimage" in
  let* sha_k = n "sha_k" in
  let* computed = n "computed" in
  let* eq_k = n "equals_k" in
  let* equal = n "equal" in
  let decision =
    Cps_builder.letcont sp eq_k [ equal ]
      (Cps_builder.if_ sp (v sp equal) success.body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PEqualsByteString
         [ v sp computed; bytes sp digest ] eq_k)
  in
  let hash =
    Cps_builder.letcont sp sha_k [ computed ] decision
      (Cps_builder.prim sp C.PSha256 [ v sp preimage ] sha_k)
  in
  let unwrap =
    Cps_builder.letcont sp unb_k [ preimage ] hash
      (Cps_builder.prim sp C.PUnBData [ v sp data ] unb_k)
  in
  (* D2: kind-probe the redeemer before unBData, so a non-bytes
     redeemer rejects by name at -O0/-O1/-O2 instead of faulting.
     At default/O3 the unwrap faults. *)
  let* unwrap_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"redeemer" ~value:data ~want:4 ~reject
        unwrap
    else Ok unwrap
  in
  let project =
    Cps_builder.letcont sp head_k [ data ] unwrap_checked
      (Cps_builder.prim sp C.PHeadList [ v sp tail ] head_k)
  in
  let skip_txinfo =
    Cps_builder.letcont sp tail_k [ tail ] project
      (Cps_builder.prim sp C.PTailList [ v sp fields ] tail_k)
  in
  let body =
    Cps_builder.letcont sp uc_k [ pair ]
      (Cps_builder.letcont sp snd_k [ fields ] skip_txinfo
         (Cps_builder.prim sp C.PSndPair [ v sp pair ] snd_k))
      (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] uc_k)
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = Guard_spending;
           map_generated_names = false })
let redeemer_hash_is ~scope ~context_var ~digest ~site ~reject ~success =
  redeemer_hash_is_d2 ~scope ~context_var ~digest ~site ~reject
    ~d2_checks:false ~success

(* Emit [count] PTailList steps from [from_var], binding the final list to
   [var] via [k], then continue with [body]. The intermediate step binders
   are derived from [k]/[var] by a [_s<N>] suffix; [b] routes each derived
   name through the builder's used/reserved tables so a downstream match is
   a duplicate-name error rather than a silent capture (DEF-D-02).
   [count < 1] would make the walk recurse on [index - 1] forever, so it is
   an internal invariant break (DEF-D-04): the sole caller passes the
   canonical P.TxInfo.valid_range index. *)
let tails_to b sp ~from_var ~count ~k ~var body =
  if count < 1 then invalid_arg "tails_to";
  let rec walk current index =
    if index = 0 then
      Ok
        (Cps_builder.letcont sp k [ var ] body
           (Cps_builder.prim sp C.PTailList [ v sp current ] k))
    else
      let step_k = Printf.sprintf "%s_s%d" k index in
      let step = Printf.sprintf "%s_s%d" var index in
      let* () = claim_generated b step_k in
      let* () = claim_generated b step in
      let* rest = walk step (index - 1) in
      Ok
        (Cps_builder.letcont sp step_k [ step ] rest
           (Cps_builder.prim sp C.PTailList [ v sp current ] step_k))
  in
  walk from_var (count - 1)


(** W10-D008 / W9-004: accept iff the transaction's validity lower bound is at
    least the deadline stored in the Spending datum.

    The existing validity leg compares against a deadline written into the
    frontend source. This one projects the deadline out of the datum instead,
    so the same compiled program enforces whatever deadline the locked output
    actually carries, rather than one frozen at compile time. Changing the
    datum changes the decision.

    Shapes: ScriptInfo Spending is [Constr 1 [TxOutRef; Maybe Datum]] with the
    datum under [Constr 0 [_]]; the vesting datum is
    [Constr 0 [beneficiary; deadline]]; the validity range is the REAL
    Plutus V3 [Interval = Constr 0 [LowerBound, UpperBound]] with
    [Bound = Constr 0 [Extended, Closure]] and the Closure Bool honored
    (kernel interval.ml effective-endpoint semantics — S1 ABI migration;
    was the teaching integer-pair range). *)
(** {1 Binding a field of the spending datum}

    Everything above takes its comparison operand as a constant: a signer is
    [pkh:bytes], a deadline is [deadline:int], and the value is baked into
    the artifact. That is why a frontend built only on those legs compiles one
    script per beneficiary — the datum is read to reach the purpose gate and
    then never consulted for a value.

    The projection itself is not new; {!validity_lower_at_least_datum_deadline}
    already walks ScriptContext to ScriptInfo to the datum and reads one field.
    What was missing is a way to bind that field and hand it to something else,
    so this exposes the walk on its own and lets the legs take a variable where
    they took a literal.

    The walk is the V3 spending shape: ScriptContext field 2 is ScriptInfo,
    ScriptInfo field 1 is the Maybe Datum, its field 0 is the datum, and the
    datum's [index]th field is the value. Every step decodes rather than
    assumes, so a redeemer-only context, a [Nothing] datum, or a datum with
    fewer fields fails closed rather than reading whatever is there. *)

type datum_element = Datum_int | Datum_bytes

let datum_field_role = "datum_field_value"

(** Validate the inline Spending datum envelope before a frontend projects
    any of its fields. [with_datum_field] deliberately knows only one field
    index, so it cannot reject an otherwise readable constructor with the
    wrong tag or surplus fields. This guard supplies that record-level check. *)
let guard_spending_datum_constr_d2 ~scope ~context_var ~constr_tag ~constr_arity
    ~site ~reject ~d2_checks ~success =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  if constr_tag < 0 then
    error ~code:"A4G-E-DATUM-TAG"
      (Printf.sprintf "datum constructor tag must not be negative, got %d"
         constr_tag)
  else if constr_arity < 0 then
    error ~code:"A4G-E-DATUM-ARITY"
      (Printf.sprintf "datum constructor arity must not be negative, got %d"
         constr_arity)
  else
    let* b = builder ~scope ~context_var ~success [ site ] in
    let sp = span site in
    let n role = fresh b ~role:("datum_shape_" ^ role) ~index:0 site in
    let* sc_uc_k = n "ctx_uc_k" in
    let* sc_pair = n "ctx_pair" in
    let* sc_snd_k = n "ctx_snd_k" in
    let* sc_fields = n "ctx_fields" in
    let* si_tail1_k = n "si_tail1_k" in
    let* si_tail1 = n "si_tail1" in
    let* si_tail2_k = n "si_tail2_k" in
    let* si_tail2 = n "si_tail2" in
    let* si_k = n "si_k" in
    let* si = n "si" in
    let* si_uc_k = n "si_uc_k" in
    let* si_pair = n "si_pair" in
    let* si_snd_k = n "si_snd_k" in
    let* si_fields = n "si_fields" in
    let* maybe_tail_k = n "maybe_tail_k" in
    let* maybe_tail = n "maybe_tail" in
    let* maybe_k = n "maybe_k" in
    let* maybe_datum = n "maybe" in
    let* maybe_uc_k = n "maybe_uc_k" in
    let* maybe_pair = n "maybe_pair" in
    let* maybe_tag_k = n "maybe_tag_k" in
    let* maybe_tag = n "maybe_tag" in
    let* maybe_tag_eq_k = n "maybe_tag_eq_k" in
    let* maybe_tag_eq = n "maybe_tag_eq" in
    let* maybe_snd_k = n "maybe_snd_k" in
    let* maybe_fields = n "maybe_fields" in
    let* datum_k = n "datum_k" in
    let* datum = n "datum" in
    let* datum_uc_k = n "datum_uc_k" in
    let* datum_pair = n "datum_pair" in
    let* datum_tag_k = n "datum_tag_k" in
    let* datum_tag = n "datum_tag" in
    let* datum_tag_eq_k = n "datum_tag_eq_k" in
    let* datum_tag_eq = n "datum_tag_eq" in
    let* datum_snd_k = n "datum_snd_k" in
    let* datum_fields = n "datum_fields" in
    let* exact_datum =
      validate_exact_list b site ~d2_checks ~label:"datum"
        ~from_var:datum_fields ~expected:constr_arity ~reject
        ~body:success.body
    in
    let datum_shape =
      Cps_builder.letcont sp datum_tag_k [ datum_tag ]
        (Cps_builder.letcont sp datum_tag_eq_k [ datum_tag_eq ]
           (Cps_builder.if_ sp (v sp datum_tag_eq)
              (Cps_builder.letcont sp datum_snd_k [ datum_fields ] exact_datum
                 (Cps_builder.prim sp C.PSndPair [ v sp datum_pair ]
                    datum_snd_k))
              (Cps_builder.error sp reject))
           (Cps_builder.prim sp C.PEq
              [ v sp datum_tag; i sp constr_tag ] datum_tag_eq_k))
        (Cps_builder.prim sp C.PFstPair [ v sp datum_pair ] datum_tag_k)
    in
    (* D2: kind-probe the datum before its unwrap. The head above is
       safe: the D2-aware [exact_just] walk proves [maybe_fields]
       non-empty first (at default/O3 the raw unwrap faults). *)
    let datum_unwrap =
      Cps_builder.prim sp C.PUnConstrData [ v sp datum ] datum_uc_k
    in
    let* datum_unwrap_checked =
      if d2_checks then
        d2_kind_probe b sp ~label:"datum" ~value:datum ~want:0 ~reject:reject
          datum_unwrap
      else Ok datum_unwrap
    in
    let decode_datum =
      Cps_builder.letcont sp datum_k [ datum ]
        (Cps_builder.letcont sp datum_uc_k [ datum_pair ] datum_shape
           datum_unwrap_checked)
        (Cps_builder.prim sp C.PHeadList [ v sp maybe_fields ] datum_k)
    in
    let* exact_just =
      validate_exact_list b site ~d2_checks ~label:"maybe_datum"
        ~from_var:maybe_fields ~expected:1 ~reject ~body:decode_datum
    in
    (* D2: kind-probe the Maybe wrapper before its unwrap. *)
    let maybe_unwrap =
      Cps_builder.prim sp C.PUnConstrData [ v sp maybe_datum ] maybe_uc_k
    in
    let* maybe_unwrap_checked =
      if d2_checks then
        d2_kind_probe b sp ~label:"datum_maybe" ~value:maybe_datum ~want:0
          ~reject:reject maybe_unwrap
      else Ok maybe_unwrap
    in
    let maybe_shape_inner =
      Cps_builder.letcont sp maybe_tag_k [ maybe_tag ]
        (Cps_builder.letcont sp maybe_tag_eq_k [ maybe_tag_eq ]
           (Cps_builder.if_ sp (v sp maybe_tag_eq)
              (Cps_builder.letcont sp maybe_snd_k [ maybe_fields ] exact_just
                 (Cps_builder.prim sp C.PSndPair [ v sp maybe_pair ]
                    maybe_snd_k))
              (Cps_builder.error sp reject))
           (Cps_builder.prim sp C.PEq
              [ v sp maybe_tag; i sp P.Maybe.just_tag ] maybe_tag_eq_k))
        (Cps_builder.prim sp C.PFstPair [ v sp maybe_pair ] maybe_tag_k)
    in
    let maybe_head =
      Cps_builder.letcont sp maybe_k [ maybe_datum ]
        (Cps_builder.letcont sp maybe_uc_k [ maybe_pair ] maybe_shape_inner
           maybe_unwrap_checked)
        (Cps_builder.prim sp C.PHeadList [ v sp maybe_tail ] maybe_k)
    in
    (* D2: the head is safe only after the tail is proven non-empty. *)
    let* maybe_shape =
      if d2_checks then
        d2_nonempty b sp ~label:"datum_maybe_head" ~xs:maybe_tail ~reject:reject
          maybe_head
      else Ok maybe_head
    in
    (* D2: no context/ScriptInfo probes or walk checks here — the
       outer spent guard (D2-aware) and the discharged gate kind-test
       both before this walk runs. The si-fields tail below is the
       exception: neither proves the ScriptInfo arity, so a one-field
       ScriptInfo still reaches it raw. *)
    let maybe_tail_raw =
      Cps_builder.letcont sp maybe_tail_k [ maybe_tail ] maybe_shape
        (Cps_builder.prim sp C.PTailList [ v sp si_fields ] maybe_tail_k)
    in
    let* maybe_walk =
      if d2_checks then
        d2_nonempty b sp ~label:"datum_si_fields" ~xs:si_fields ~reject:reject
          maybe_tail_raw
      else Ok maybe_tail_raw
    in
    let project =
      Cps_builder.letcont sp si_tail1_k [ si_tail1 ]
        (Cps_builder.letcont sp si_tail2_k [ si_tail2 ]
           (Cps_builder.letcont sp si_k [ si ]
              (Cps_builder.letcont sp si_uc_k [ si_pair ]
                 (Cps_builder.letcont sp si_snd_k [ si_fields ] maybe_walk
                    (Cps_builder.prim sp C.PSndPair [ v sp si_pair ] si_snd_k))
                 (Cps_builder.prim sp C.PUnConstrData [ v sp si ] si_uc_k))
              (Cps_builder.prim sp C.PHeadList [ v sp si_tail2 ] si_k))
           (Cps_builder.prim sp C.PTailList [ v sp si_tail1 ] si_tail2_k))
        (Cps_builder.prim sp C.PTailList [ v sp sc_fields ] si_tail1_k)
    in
    let body =
      Cps_builder.letcont sp sc_uc_k [ sc_pair ]
        (Cps_builder.letcont sp sc_snd_k [ sc_fields ] project
           (Cps_builder.prim sp C.PSndPair [ v sp sc_pair ] sc_snd_k))
        (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] sc_uc_k)
    in
    Ok
      (finish b body
         ~spending_guard:
           { guard_context_var = context_var; guard_site = site;
             guard_reject = reject; guard_purpose = Guard_spending;
             map_generated_names = false })

let guard_spending_datum_constr ~scope ~context_var ~constr_tag ~constr_arity
    ~site ~reject ~success =
  guard_spending_datum_constr_d2 ~scope ~context_var ~constr_tag ~constr_arity
    ~site ~reject ~d2_checks:false ~success

(** The binder [with_datum_field] will introduce, computable in advance.

    Exposed because the body callback has to build a fragment that refers to
    the variable, and the builder needs that fragment before it can reserve
    any names. *)
let datum_field_binder ~scope ~site ~index =
  binder_name ~scope ~site ~role:datum_field_role ~index

let with_datum_field ~scope ~context_var ~index ~element ~site ~reject ~body =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  if index < 0 then
    error ~code:"A4G-E-DATUM-INDEX"
      (Printf.sprintf "datum field index must not be negative, got %d" index)
  else
    let bound = datum_field_binder ~scope ~site ~index in
    let* success = body bound in
    let* b = builder ~scope ~context_var ~success [ site ] in
    let sp = span site in
    let n role = fresh b ~role:("datum_bind_" ^ role) ~index site in
    let* uc_k = n "ctx_uc_k" in
    let* pair = n "ctx_pair" in
    let* snd_k = n "ctx_snd_k" in
    let* fields = n "ctx_fields" in
    let* s1_k = n "si_tail1_k" in
    let* s1 = n "si_tail1" in
    let* s2_k = n "si_tail2_k" in
    let* s2 = n "si_tail2" in
    let* si_k = n "si_k" in
    let* si = n "si" in
    let* si_uc_k = n "si_uc_k" in
    let* si_pair = n "si_pair" in
    let* si_snd_k = n "si_snd_k" in
    let* si_fields = n "si_fields" in
    let* mb_tail_k = n "maybe_tail_k" in
    let* mb_tail = n "maybe_tail" in
    let* mb_k = n "maybe_k" in
    let* maybe_datum = n "maybe" in
    let* mb_uc_k = n "maybe_uc_k" in
    let* mb_pair = n "maybe_pair" in
    let* mb_snd_k = n "maybe_snd_k" in
    let* mb_fields = n "maybe_fields" in
    let* mb_tag_k = n "maybe_tag_k" in
    let* mb_tag = n "maybe_tag" in
    let* mb_nothing_k = n "maybe_is_nothing_k" in
    let* mb_nothing = n "maybe_is_nothing" in
    let* datum_k = n "datum_k" in
    let* datum = n "datum" in
    let* d_uc_k = n "datum_uc_k" in
    let* d_pair = n "datum_pair" in
    let* d_snd_k = n "datum_snd_k" in
    let* d_fields = n "datum_fields" in
    let* field_list_k = n "field_list_k" in
    let* field_list = n "field_list" in
    let* field_data_k = n "field_data_k" in
    let* field_data = n "field_data" in
    let* value_k = n "value_k" in
    let* value_name = bind_downstream_name b ~role:datum_field_role ~index site in
    (* [fresh] is deterministic, so this is the same string the body was
       given; reserving it here is what puts it in the evidence table. *)
    let* () =
      if String.equal value_name bound then Ok ()
      else
        error ~code:"A4G-E-DATUM-BINDER"
          "datum field binder name disagreed with the reserved name"
    in
    (* Walk [index] tails, then take the head: field 0 is the head of the
       datum's field list, field n is the head after n tails. *)
    let* to_field = tails b site ~from_var:d_fields ~n:index ~k:field_list_k in
    let decode = match element with Datum_int -> C.PUnIData | Datum_bytes -> C.PUnBData in
    let project =
      Cps_builder.letcont sp s1_k [ s1 ]
        (Cps_builder.letcont sp s2_k [ s2 ]
           (Cps_builder.letcont sp si_k [ si ]
              (Cps_builder.letcont sp si_uc_k [ si_pair ]
                 (Cps_builder.letcont sp si_snd_k [ si_fields ]
                     (Cps_builder.letcont sp mb_tail_k [ mb_tail ]
                        (Cps_builder.letcont sp mb_k [ maybe_datum ]
                           (Cps_builder.letcont sp mb_uc_k [ mb_pair ]
                              (Cps_builder.letcont sp mb_tag_k [ mb_tag ]
                                 (Cps_builder.letcont sp mb_nothing_k
                                    [ mb_nothing ]
                                    (* A Spending output carrying no inline
                                       datum is a legitimate ledger shape, not
                                       a malformed blob: there is no field to
                                       read, so the honest decision is the
                                       leg's reject, never a crash. Found by
                                       the 2026-08-23 independent review:
                                       every earlier no-datum test rejected in
                                       an earlier leg and never reached this
                                       walk. *)
                                    (Cps_builder.if_ sp (v sp mb_nothing)
                                       (Cps_builder.error sp reject)
                                       (Cps_builder.letcont sp mb_snd_k
                                          [ mb_fields ]
                                          (Cps_builder.letcont sp datum_k
                                             [ datum ]
                                             (Cps_builder.letcont sp d_uc_k
                                                [ d_pair ]
                                                (Cps_builder.letcont sp d_snd_k
                                                   [ d_fields ]
                                                   (Cps_builder.letcont sp
                                                      field_list_k [ field_list ]
                                                      (Cps_builder.letcont sp
                                                         field_data_k
                                                         [ field_data ]
                                                         (Cps_builder.letcont sp
                                                            value_k [ value_name ]
                                                            success.body
                                                            (Cps_builder.prim sp
                                                               decode
                                                               [ v sp field_data ]
                                                               value_k))
                                                         (Cps_builder.prim sp
                                                            C.PHeadList
                                                            [ v sp field_list ]
                                                            field_data_k))
                                                   to_field)
                                                (Cps_builder.prim sp C.PSndPair
                                                   [ v sp d_pair ] d_snd_k))
                                             (Cps_builder.prim sp C.PUnConstrData
                                                [ v sp datum ] d_uc_k))
                                          (Cps_builder.prim sp C.PHeadList
                                             [ v sp mb_fields ] datum_k))
                                       (Cps_builder.prim sp C.PSndPair
                                          [ v sp mb_pair ] mb_snd_k)))
                                 (Cps_builder.prim sp C.PEq
                                    [ v sp mb_tag; i sp P.Maybe.nothing_tag ]
                                    mb_nothing_k))
                              (Cps_builder.prim sp C.PFstPair
                                 [ v sp mb_pair ] mb_tag_k))
                           (Cps_builder.prim sp C.PUnConstrData
                              [ v sp maybe_datum ] mb_uc_k))
                        (Cps_builder.prim sp C.PHeadList [ v sp mb_tail ] mb_k))
                       (Cps_builder.prim sp C.PTailList [ v sp si_fields ]
                          mb_tail_k))
                    (Cps_builder.prim sp C.PSndPair [ v sp si_pair ] si_snd_k))
                 (Cps_builder.prim sp C.PUnConstrData [ v sp si ] si_uc_k))
              (Cps_builder.prim sp C.PHeadList [ v sp s2 ] si_k))
           (Cps_builder.prim sp C.PTailList [ v sp s1 ] s2_k))
        (Cps_builder.prim sp C.PTailList [ v sp fields ] s1_k)
    in
    let body_term =
      Cps_builder.letcont sp uc_k [ pair ]
        (Cps_builder.letcont sp snd_k [ fields ] project
           (Cps_builder.prim sp C.PSndPair [ v sp pair ] snd_k))
        (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] uc_k)
    in
    Ok
      (finish b body_term
         ~spending_guard:
           { guard_context_var = context_var; guard_site = site;
             guard_reject = reject; guard_purpose = Guard_spending;
             map_generated_names = false })

let with_spending_datum_in_context ~(context : decoded_context) ~constr_tag
    ~constr_arity ~site ~reject ~body =
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  if context.purpose <> Guard_spending then
    error ~code:"A4G-E-DATUM-PURPOSE"
      "a Spending datum scope requires a Spending decoded context"
  else if constr_tag < 0 then
    error ~code:"A4G-E-DATUM-TAG"
      (Printf.sprintf "datum constructor tag must not be negative, got %d"
         constr_tag)
  else if constr_arity < 0 then
    error ~code:"A4G-E-DATUM-ARITY"
      (Printf.sprintf "datum constructor arity must not be negative, got %d"
         constr_arity)
  else
    let dummy =
      { scope = context.scope;
        body = Cps_builder.halt (span site) (Cps_builder.unit (span site));
        evidence = []; generated_names = []; owner = Some context.owner;
        spending_guard = None; spent_ref = None; decoded_context = None }
    in
    (* Allocate every envelope binder before invoking [body].  The callback
       can then build projections that refer to [datum_fields], while the
       outer builder still detects any generated-name collision. *)
    let* b =
      builder ~expected_owner:(Some context.owner) ~scope:context.scope
        ~context_var:context.context_var ~success:dummy [ site ]
    in
    let sp = span site in
    let n role = fresh b ~role:("datum_scope_" ^ role) ~index:0 site in
    let* sc_tail1_k = n "script_info_tail1_k" in
    let* sc_tail1 = n "script_info_tail1" in
    let* sc_tail2_k = n "script_info_tail2_k" in
    let* sc_tail2 = n "script_info_tail2" in
    let* script_info_k = n "script_info_k" in
    let* script_info = n "script_info" in
    let* script_info_uc_k = n "script_info_unconstr_k" in
    let* script_info_pair = n "script_info_pair" in
    let* script_info_fields_k = n "script_info_fields_k" in
    let* script_info_fields = n "script_info_fields" in
    let* maybe_tail_k = n "maybe_tail_k" in
    let* maybe_tail = n "maybe_tail" in
    let* maybe_k = n "maybe_k" in
    let* maybe_datum = n "maybe" in
    let* maybe_uc_k = n "maybe_unconstr_k" in
    let* maybe_pair = n "maybe_pair" in
    let* maybe_tag_k = n "maybe_tag_k" in
    let* maybe_tag = n "maybe_tag" in
    let* maybe_tag_equal_k = n "maybe_tag_equals_k" in
    let* maybe_tag_equal = n "maybe_tag_equals" in
    let* maybe_fields_k = n "maybe_fields_k" in
    let* maybe_fields = n "maybe_fields" in
    let* datum_k = n "datum_k" in
    let* datum = n "datum" in
    let* datum_uc_k = n "datum_unconstr_k" in
    let* datum_pair = n "datum_pair" in
    let* datum_tag_k = n "datum_tag_k" in
    let* datum_tag = n "datum_tag" in
    let* datum_tag_equal_k = n "datum_tag_equals_k" in
    let* datum_tag_equal = n "datum_tag_equals" in
    let* datum_fields_k = n "datum_fields_k" in
    let* datum_fields = n "datum_fields" in
    let* maybe_shape =
      allocate_exact_shape_names b site ~label:"maybe_datum" ~expected:1
    in
    let* datum_shape =
      allocate_exact_shape_names b site ~label:"datum"
        ~expected:constr_arity
    in
    let decoded_datum =
      { owner = context.owner; scope = context.scope;
        context_var = context.context_var; raw_fields = datum_fields;
        maybe_tag; constr_arity }
    in
    let* callback = body decoded_datum in
    let* () = accept_callback ~owner:context.owner callback in
    let* () = validate_fragment_metadata callback in
    let* () = validate_no_fields_term callback.body in
    if callback.scope.stable_name <> context.scope.stable_name then
      scope_mismatch context.scope callback.scope
    else
      let callback_collision =
        List.find_opt
          (fun evidence -> Hashtbl.mem b.used evidence.name)
          callback.evidence
      in
      match callback_collision with
      | Some evidence -> duplicate_name evidence.name
      | None ->
          let* exact_datum =
            validate_exact_list_with_named_fields b site ~label:"datum"
              ~from_var:datum_fields ~expected:constr_arity
              ~shape:datum_shape ~fields:[] ~reject ~d2_checks:false
              ~body:callback.body
          in
          let datum_shape_body =
            Cps_builder.letcont sp datum_tag_k [ datum_tag ]
              (Cps_builder.letcont sp datum_tag_equal_k [ datum_tag_equal ]
                 (Cps_builder.if_ sp (v sp datum_tag_equal)
                    (Cps_builder.letcont sp datum_fields_k [ datum_fields ]
                       exact_datum
                       (Cps_builder.prim sp C.PSndPair
                          [ v sp datum_pair ] datum_fields_k))
                    (Cps_builder.error sp reject))
                 (Cps_builder.prim sp C.PEq
                    [ v sp datum_tag; i sp constr_tag ] datum_tag_equal_k))
              (Cps_builder.prim sp C.PFstPair [ v sp datum_pair ] datum_tag_k)
          in
          let decode_datum =
            Cps_builder.letcont sp datum_uc_k [ datum_pair ] datum_shape_body
              (Cps_builder.prim sp C.PUnConstrData [ v sp datum ] datum_uc_k)
          in
          let* exact_just =
            validate_exact_list_with_named_fields b site
              ~label:"maybe_datum" ~from_var:maybe_fields ~expected:1
              ~shape:maybe_shape
              ~fields:[ (0, datum_k, datum) ] ~reject ~d2_checks:false
              ~body:decode_datum
          in
          let maybe_shape_body =
            Cps_builder.letcont sp maybe_tag_k [ maybe_tag ]
              (Cps_builder.letcont sp maybe_tag_equal_k [ maybe_tag_equal ]
                 (Cps_builder.if_ sp (v sp maybe_tag_equal)
                    (Cps_builder.letcont sp maybe_fields_k [ maybe_fields ]
                       exact_just
                       (Cps_builder.prim sp C.PSndPair
                          [ v sp maybe_pair ] maybe_fields_k))
                    (Cps_builder.error sp reject))
                 (Cps_builder.prim sp C.PEq
                    [ v sp maybe_tag; i sp P.Maybe.just_tag ]
                    maybe_tag_equal_k))
              (Cps_builder.prim sp C.PFstPair [ v sp maybe_pair ] maybe_tag_k)
          in
          let project =
            Cps_builder.letcont sp sc_tail1_k [ sc_tail1 ]
              (Cps_builder.letcont sp sc_tail2_k [ sc_tail2 ]
                 (Cps_builder.letcont sp script_info_k [ script_info ]
                    (Cps_builder.letcont sp script_info_uc_k
                       [ script_info_pair ]
                       (Cps_builder.letcont sp script_info_fields_k
                          [ script_info_fields ]
                          (Cps_builder.letcont sp maybe_tail_k [ maybe_tail ]
                             (Cps_builder.letcont sp maybe_k [ maybe_datum ]
                                (Cps_builder.letcont sp maybe_uc_k
                                   [ maybe_pair ] maybe_shape_body
                                   (Cps_builder.prim sp C.PUnConstrData
                                      [ v sp maybe_datum ] maybe_uc_k))
                                (Cps_builder.prim sp C.PHeadList
                                   [ v sp maybe_tail ] maybe_k))
                             (Cps_builder.prim sp C.PTailList
                                [ v sp script_info_fields ] maybe_tail_k))
                          (Cps_builder.prim sp C.PSndPair
                             [ v sp script_info_pair ] script_info_fields_k))
                       (Cps_builder.prim sp C.PUnConstrData
                          [ v sp script_info ] script_info_uc_k))
                    (Cps_builder.prim sp C.PHeadList [ v sp sc_tail2 ]
                       script_info_k))
                 (Cps_builder.prim sp C.PTailList [ v sp sc_tail1 ]
                    sc_tail2_k))
              (Cps_builder.prim sp C.PTailList
                 [ v sp context.raw_context_fields ] sc_tail1_k)
          in
          Ok
            { scope = context.scope; body = project;
              evidence = b.local_evidence @ callback.evidence;
              generated_names =
                b.local_generated @ callback.generated_names;
              owner = Some context.owner; spending_guard = None;
              spent_ref = None;
              decoded_context = None }

let with_datum_field_in_decoded_d2 ~(datum : decoded_datum) ~index ~element
    ~site ~reject ~d2_checks ~body =
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  if index < 0 || index >= datum.constr_arity then
    error ~code:"A4G-E-DATUM-INDEX"
      (Printf.sprintf "datum field index %d is outside constructor arity %d"
         index datum.constr_arity)
  else
    let bound = datum_field_binder ~scope:datum.scope ~site ~index in
    let* success = body bound in
    let* b =
      builder ~expected_owner:(Some datum.owner) ~scope:datum.scope
        ~context_var:datum.context_var ~success [ site ]
    in
    let sp = span site in
    let n role = fresh b ~role:("datum_field_" ^ role) ~index site in
    let* field_list_k = n "list_k" in
    let* field_list = n "list" in
    let* field_data_k = n "data_k" in
    let* field_data = n "data" in
    let* value_k = n "value_k" in
    let* value_name =
      bind_downstream_name b ~role:datum_field_role ~index site
    in
    let* () =
      if String.equal value_name bound then Ok ()
      else
        error ~code:"A4G-E-DATUM-BINDER"
          "datum field binder name disagreed with the reserved name"
    in
    let* to_field =
      if d2_checks then
        tails_checked b site ~label:"datum_field" ~reject
          ~from_var:datum.raw_fields ~n:index ~k:field_list_k
      else
        tails b site ~from_var:datum.raw_fields ~n:index ~k:field_list_k
    in
    let decode =
      match element with Datum_int -> C.PUnIData | Datum_bytes -> C.PUnBData
    in
    (* D2: the field kind probe drops at default/O3 (the unwrap faults)
       and runs at -O0/-O1/-O2. Data int is kind 3, bytes kind 4. *)
    let want =
      match element with Datum_int -> 3 | Datum_bytes -> 4
    in
    let unwrap =
      Cps_builder.prim sp decode [ v sp field_data ] value_k
    in
    let* unwrap_checked =
      if d2_checks then
        d2_kind_probe b sp ~label:"datum_field" ~value:field_data ~want
          ~reject:reject unwrap
      else Ok unwrap
    in
    let head =
      Cps_builder.letcont sp field_data_k [ field_data ]
        (Cps_builder.letcont sp value_k [ value_name ] success.body
           unwrap_checked)
        (Cps_builder.prim sp C.PHeadList [ v sp field_list ] field_data_k)
    in
    let* head_checked =
      if d2_checks then
        d2_nonempty b sp ~label:"datum_field" ~xs:field_list ~reject:reject head
      else Ok head
    in
    let project =
      Cps_builder.letcont sp field_list_k [ field_list ] head_checked
        to_field
    in
    Ok (finish ~owner:(Some datum.owner) b project)

let with_datum_field_in_decoded ~(datum : decoded_datum) ~index ~element
    ~site ~reject ~body =
  with_datum_field_in_decoded_d2 ~datum ~index ~element
    ~site ~reject ~d2_checks:false ~body

(** Re-stamp the bindings of a dominating {!with_spending_datum_checked}
    envelope with the owner of a decoded context nested under that envelope.

    This is private to this module: only
    {!with_spending_datum_checked_in_context} applies it, to the envelope
    that function itself built around the context, so dominance holds by
    construction. A caller can never re-stamp a datum handle captured from
    any other envelope.

    The checked envelope runs before any TxInfo decode, so a context decoded
    inside its body cannot lend its owner back out: the envelope's
    [decoded_datum] carries the envelope's own owner, while
    {!dispatch_redeemer_constr_in_context} only accepts branches owned by
    the context (or ownerless). Re-stamping the validated bindings with the
    inner context's owner lets every projecting arm read them through
    {!with_datum_field_in_decoded} and still dispatch — with no second
    envelope walk on any path.

    The scope/context-variable checks below are vacuous for the single
    internal caller (it builds both sides from the same declaration) and
    are kept as defence in depth. The bindings themselves ([raw_fields],
    [maybe_tag], [constr_arity]) are carried over unchanged; no code is
    emitted. *)
let adopt_spending_datum_for_context ~(datum : decoded_datum)
    ~(context : decoded_context) =
  if datum.scope.stable_name <> context.scope.stable_name then
    scope_mismatch context.scope datum.scope
  else if not (String.equal datum.context_var context.context_var) then
    error ~code:"A4G-E-DATUM-CONTEXT"
      (Printf.sprintf
         "a Spending datum scope over context variable %S cannot be adopted           by a decoded context over %S"
         datum.context_var context.context_var)
  else Ok { datum with owner = context.owner }

(** Decode the inline Spending datum once and project every field from the
    shared decoded pair.

    This is {!guard_spending_datum_constr} fused with the entry walk of
    {!with_datum_field}: the V3 spending walk ScriptContext to ScriptInfo to
    Maybe Datum to datum runs once, the datum constructor tag and the exact
    field-list arity are checked once, and [body] receives a [decoded_datum]
    whose [raw_fields] every {!with_datum_field_in_decoded} call projects
    with tails and element unwrap only. A frontend binding N datum fields
    through this entry point pays one unConstrData per envelope level and one
    fstPair/sndPair per pair value instead of N of each.

    The checks are exactly the guard's — a non-Spending context, a [Nothing]
    datum, a wrong datum tag, or a short/long datum field list rejects with
    [reject] — and the per-field element decodes stay in
    {!with_datum_field_in_decoded}. Nothing is added or removed; the only
    change is that the shared prefix is emitted once. The explicit
    [Nothing] rejection the old per-field walks each carried is retained
    once here, shared across every projected field, next to the [Just] test.
    Like the guard, the resulting fragment carries the S-02 Spending purpose
    gate.

    Call this only when [body] projects at least one field: the retained
    [Nothing] predicate belongs to projecting paths, so an empty callback
    must use {!guard_spending_datum_constr} instead and keep the legacy
    envelope-only behaviour.

    Hygiene: the field-list binder is computed before [body] runs and
    reserved with [bind_downstream_name]; every other binder (outer
    temporaries and exact-list validator names alike) is allocated with
    [fresh] against the callback term, so an unintended capture fails with
    the duplicate-name diagnostic. Evidence: [body]'s fragment is the
    downstream, so [finish] retains outer evidence then callback evidence
    (and likewise for generated names), preserving order, uniqueness and
    ownership. *)
let with_spending_datum_checked_d2 ~scope ~context_var ~constr_tag ~constr_arity
    ~site ~reject ~d2_checks ~body =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  if constr_tag < 0 then
    error ~code:"A4G-E-DATUM-TAG"
      (Printf.sprintf "datum constructor tag must not be negative, got %d"
         constr_tag)
  else if constr_arity < 0 then
    error ~code:"A4G-E-DATUM-ARITY"
      (Printf.sprintf "datum constructor arity must not be negative, got %d"
         constr_arity)
  else
    (* The field-list binder the callback's projections refer to, computed
       before [body] runs: [body] needs the name to build its fragment, and
       the builder below needs that fragment before it can reserve any name.
       Every other binder is allocated after [body] returns, against the
       callback term, so a callback leaf that happens to use an outer
       temporary name fails with the normal duplicate-name diagnostic
       instead of being captured. *)
    let raw_fields =
      binder_name ~scope ~site ~role:"datum_scope_datum_fields" ~index:0
    in
    (* The Maybe-wrapper tag binder below is named here too: a projecting
       callback may mention it, so it is reserved like [raw_fields]. *)
    let maybe_tag =
      binder_name ~scope ~site ~role:"datum_scope_maybe_tag" ~index:0
    in
    let owner = ref () in
    let datum_scope =
      { owner; scope; context_var; raw_fields; maybe_tag; constr_arity }
    in
    let* callback = body datum_scope in
    let* () = accept_callback ~owner callback in
    let* () = validate_fragment_metadata callback in
    let* () = validate_no_fields_term callback.body in
    if callback.scope.stable_name <> scope.stable_name then
      scope_mismatch scope callback.scope
    else
      (* The callback is the downstream: [finish] then retains its evidence
         and generated names (outer entries first), and every [fresh] below
         — outer temporaries and exact-list validator names alike — refuses
         a name the callback term already uses. Only the deliberately
         exposed [raw_fields] and [maybe_tag] bindings are reserved with
         [bind_downstream_name]. *)
      let* b =
        builder ~expected_owner:(Some owner) ~scope ~context_var
          ~success:callback [ site ]
      in
      let sp = span site in
      let* () =
        let* bound =
          bind_downstream_name b ~role:"datum_scope_datum_fields" ~index:0
            site
        in
        if String.equal bound raw_fields then Ok ()
        else
          error ~code:"A4G-E-DATUM-BINDER"
            "datum field-list binder name disagreed with the reserved name"
      in
      let n role = fresh b ~role:("datum_scope_" ^ role) ~index:0 site in
      let* sc_uc_k = n "ctx_uc_k" in
      let* sc_pair = n "ctx_pair" in
      let* sc_snd_k = n "ctx_snd_k" in
      let* sc_fields = n "ctx_fields" in
      let* si_tail1_k = n "si_tail1_k" in
      let* si_tail1 = n "si_tail1" in
      let* si_tail2_k = n "si_tail2_k" in
      let* si_tail2 = n "si_tail2" in
      let* si_k = n "si_k" in
      let* si = n "si" in
      let* si_uc_k = n "si_uc_k" in
      let* si_pair = n "si_pair" in
      let* si_snd_k = n "si_snd_k" in
      let* si_fields = n "si_fields" in
      let* maybe_tail_k = n "maybe_tail_k" in
      let* maybe_tail = n "maybe_tail" in
      let* maybe_k = n "maybe_k" in
      let* maybe_datum = n "maybe" in
      let* maybe_uc_k = n "maybe_uc_k" in
      let* maybe_pair = n "maybe_pair" in
      let* maybe_tag_k = n "maybe_tag_k" in
      let* () =
        let* bound =
          bind_downstream_name b ~role:"datum_scope_maybe_tag" ~index:0 site
        in
        if String.equal bound maybe_tag then Ok ()
        else
          error ~code:"A4G-E-DATUM-BINDER"
            "datum Maybe-tag binder name disagreed with the reserved name"
      in
      let* maybe_tag_eq_k = n "maybe_tag_eq_k" in
      let* maybe_tag_eq = n "maybe_tag_eq" in
      let* maybe_nothing_k = n "maybe_nothing_k" in
      let* maybe_nothing = n "maybe_nothing" in
      let* maybe_snd_k = n "maybe_snd_k" in
      let* maybe_fields = n "maybe_fields" in
      let* datum_k = n "datum_k" in
      let* datum = n "datum" in
      let* datum_uc_k = n "datum_uc_k" in
      let* datum_pair = n "datum_pair" in
      let* datum_tag_k = n "datum_tag_k" in
      let* datum_tag = n "datum_tag" in
      let* datum_tag_eq_k = n "datum_tag_eq_k" in
      let* datum_tag_eq = n "datum_tag_eq" in
      let* datum_snd_k = n "datum_snd_k" in
      let datum_fields = raw_fields in
      let* exact_datum =
        validate_exact_list b site ~d2_checks ~label:"datum"
          ~from_var:datum_fields ~expected:constr_arity ~reject
          ~body:callback.body
      in
          let datum_shape =
            Cps_builder.letcont sp datum_tag_k [ datum_tag ]
              (Cps_builder.letcont sp datum_tag_eq_k [ datum_tag_eq ]
                 (Cps_builder.if_ sp (v sp datum_tag_eq)
                    (Cps_builder.letcont sp datum_snd_k [ datum_fields ]
                       exact_datum
                       (Cps_builder.prim sp C.PSndPair [ v sp datum_pair ]
                          datum_snd_k))
                    (Cps_builder.error sp reject))
                 (Cps_builder.prim sp C.PEq
                    [ v sp datum_tag; i sp constr_tag ] datum_tag_eq_k))
              (Cps_builder.prim sp C.PFstPair [ v sp datum_pair ] datum_tag_k)
          in
          (* D2: kind-probe the datum before its unwrap; the head is
             safe by the D2-aware [exact_just] walk below. *)
          let datum_unwrap =
            Cps_builder.prim sp C.PUnConstrData [ v sp datum ] datum_uc_k
          in
          let* datum_unwrap_checked =
            if d2_checks then
              d2_kind_probe b sp ~label:"datum" ~value:datum ~want:0
                ~reject:reject datum_unwrap
            else Ok datum_unwrap
          in
          let decode_datum =
            Cps_builder.letcont sp datum_k [ datum ]
              (Cps_builder.letcont sp datum_uc_k [ datum_pair ] datum_shape
                 datum_unwrap_checked)
              (Cps_builder.prim sp C.PHeadList [ v sp maybe_fields ] datum_k)
          in
          let* exact_just =
            validate_exact_list b site ~d2_checks ~label:"maybe_datum"
              ~from_var:maybe_fields ~expected:1 ~reject ~body:decode_datum
          in
          (* The old per-field walks each rejected an explicit [Nothing]
             datum; the shared wrapper retains that predicate once, shared
             across every projected field, next to the [Just] test above. *)
          (* D2: kind-probe the Maybe wrapper before its unwrap. *)
          let maybe_unwrap =
            Cps_builder.prim sp C.PUnConstrData [ v sp maybe_datum ]
              maybe_uc_k
          in
          let* maybe_unwrap_checked =
            if d2_checks then
              d2_kind_probe b sp ~label:"datum_maybe" ~value:maybe_datum
                ~want:0 ~reject:reject maybe_unwrap
            else Ok maybe_unwrap
          in
          let maybe_shape_inner =
            Cps_builder.letcont sp maybe_tag_k [ maybe_tag ]
              (Cps_builder.letcont sp maybe_tag_eq_k [ maybe_tag_eq ]
                 (Cps_builder.if_ sp (v sp maybe_tag_eq)
                    (Cps_builder.letcont sp maybe_nothing_k [ maybe_nothing ]
                       (Cps_builder.if_ sp (v sp maybe_nothing)
                          (Cps_builder.error sp reject)
                          (Cps_builder.letcont sp maybe_snd_k [ maybe_fields ]
                             exact_just
                             (Cps_builder.prim sp C.PSndPair
                                [ v sp maybe_pair ] maybe_snd_k)))
                       (Cps_builder.prim sp C.PEq
                          [ v sp maybe_tag; i sp P.Maybe.nothing_tag ]
                          maybe_nothing_k))
                    (Cps_builder.error sp reject))
                 (Cps_builder.prim sp C.PEq
                    [ v sp maybe_tag; i sp P.Maybe.just_tag ]
                    maybe_tag_eq_k))
              (Cps_builder.prim sp C.PFstPair [ v sp maybe_pair ] maybe_tag_k)
          in
          let maybe_head =
            Cps_builder.letcont sp maybe_k [ maybe_datum ]
              (Cps_builder.letcont sp maybe_uc_k [ maybe_pair ]
                 maybe_shape_inner maybe_unwrap_checked)
              (Cps_builder.prim sp C.PHeadList [ v sp maybe_tail ] maybe_k)
          in
          (* D2: the head is safe only after the tail is proven
             non-empty. *)
          let* maybe_shape =
            if d2_checks then
              d2_nonempty b sp ~label:"datum_maybe_head" ~xs:maybe_tail
                ~reject:reject maybe_head
            else Ok maybe_head
          in
          (* D2: no context/ScriptInfo probes or walk checks here — the
             outer spent guard (D2-aware) and the discharged gate
             kind-test both before this walk runs. The si-fields tail
             below is the exception: neither proves the ScriptInfo
             arity, so a one-field ScriptInfo still reaches it raw. *)
          let maybe_tail_raw =
            Cps_builder.letcont sp maybe_tail_k [ maybe_tail ] maybe_shape
              (Cps_builder.prim sp C.PTailList [ v sp si_fields ]
                 maybe_tail_k)
          in
          let* maybe_walk =
            if d2_checks then
              d2_nonempty b sp ~label:"datum_si_fields" ~xs:si_fields
                ~reject:reject maybe_tail_raw
            else Ok maybe_tail_raw
          in
          let project =
            Cps_builder.letcont sp si_tail1_k [ si_tail1 ]
              (Cps_builder.letcont sp si_tail2_k [ si_tail2 ]
                 (Cps_builder.letcont sp si_k [ si ]
                    (Cps_builder.letcont sp si_uc_k [ si_pair ]
                       (Cps_builder.letcont sp si_snd_k [ si_fields ]
                          maybe_walk
                          (Cps_builder.prim sp C.PSndPair [ v sp si_pair ]
                             si_snd_k))
                       (Cps_builder.prim sp C.PUnConstrData [ v sp si ]
                          si_uc_k))
                    (Cps_builder.prim sp C.PHeadList [ v sp si_tail2 ] si_k))
                 (Cps_builder.prim sp C.PTailList [ v sp si_tail1 ]
                    si_tail2_k))
              (Cps_builder.prim sp C.PTailList [ v sp sc_fields ]
                 si_tail1_k)
          in
          let body_term =
            Cps_builder.letcont sp sc_uc_k [ sc_pair ]
              (Cps_builder.letcont sp sc_snd_k [ sc_fields ] project
                 (Cps_builder.prim sp C.PSndPair [ v sp sc_pair ] sc_snd_k))
              (Cps_builder.prim sp C.PUnConstrData
                 [ v sp context_var ] sc_uc_k)
          in
          Ok
            (finish b body_term
               ~spending_guard:
                 { guard_context_var = context_var; guard_site = site;
                   guard_reject = reject; guard_purpose = Guard_spending;
                   map_generated_names = false })

let with_spending_datum_checked ~scope ~context_var ~constr_tag ~constr_arity
    ~site ~reject ~body =
  with_spending_datum_checked_d2 ~scope ~context_var ~constr_tag ~constr_arity
    ~site ~reject ~d2_checks:false ~body

(** Build the checked Spending datum envelope together with the decoded
    context nested inside it, and hand [body] the envelope's own datum
    handle already adopted for that context.

    This is the only route from a {!with_spending_datum_checked} envelope
    into {!dispatch_redeemer_constr_in_context} arms: the re-stamping above
    is private to this module, so a caller can never adopt a datum handle
    captured from any other envelope. The envelope constructed here
    dominates the context by construction — the context decoder runs inside
    the envelope body — over the same scope and context variable.

    A datum handle from any other envelope still fails inside this context
    with [A4G-E-OWNERSHIP]: projecting through it yields a fragment owned
    by that envelope, which the inner context callback refuses.

    Emitted order is unchanged: purpose gate -> one Maybe/datum envelope
    -> context/TxInfo decode -> dispatch. *)
let with_spending_datum_checked_in_context_d2 ~scope ~context_var ~constr_tag
    ~constr_arity ~envelope_site ~envelope_reject ~decoder_use_site
    ~stable_projection_site ~context_reject ~d2_checks ~body =
  with_spending_datum_checked_d2 ~scope ~context_var ~constr_tag ~constr_arity
    ~site:envelope_site ~reject:envelope_reject ~d2_checks
    ~body:(fun envelope ->
      with_decoded_context_d2 ~purpose:Guard_spending ~scope ~context_var
        ~decoder_use_site ~stable_projection_site ~reject:context_reject
        ~d2_checks
        ~body:(fun context ->
          let* datum =
            adopt_spending_datum_for_context ~datum:envelope ~context
          in
          body datum context))

let with_spending_datum_checked_in_context ~scope ~context_var ~constr_tag
    ~constr_arity ~envelope_site ~envelope_reject ~decoder_use_site
    ~stable_projection_site ~context_reject ~body =
  with_spending_datum_checked_in_context_d2 ~scope ~context_var ~constr_tag
    ~constr_arity ~envelope_site ~envelope_reject ~decoder_use_site
    ~stable_projection_site ~context_reject ~d2_checks:false ~body

(** Decode the ScriptContext once, then check the inline Spending datum
    envelope under that decoded context, and hand [body] the datum handle
    for {!with_datum_field_in_decoded} projections together with the context
    for the shared signer/validity legs.

    This is {!with_decoded_context} around the checked envelope of
    {!with_spending_datum_in_context}: the outer decoder proves the purpose
    gate and the ScriptContext/TxInfo tags and shapes first, keeping the
    outer context guard's site ([decoder_use_site]) and reject
    ([context_reject]); only then do the Maybe [Just] test, the explicit
    [Nothing] predicate, the exact Maybe arity, the datum tag, and the exact
    datum arity run, walking from the already validated ScriptContext
    fields. Emitted order is therefore purpose gate -> ScriptContext/TxInfo
    tags and shapes -> datum envelope -> fields -> legs, the baseline order
    that {!with_spending_datum_checked_in_context} inverts by decoding the
    envelope first.

    The envelope checks are exactly {!with_spending_datum_checked}'s — the
    [Just] tag test, the explicit [Nothing] rejection the old per-field
    walks each carried (retained once here, shared across every projected
    field, next to the [Just] test), the exact Maybe arity, the datum tag,
    and the exact datum arity — and the per-field element decodes stay in
    {!with_datum_field_in_decoded}. The datum handle is owned by the decoded
    context, so its projections compose with the context's signer, validity,
    and redeemer legs. Like {!with_spending_datum_in_context} this requires
    a Spending context and a projecting callback: an empty callback must use
    the baseline nesting with {!guard_spending_datum_constr} instead.

    Hygiene matches {!with_spending_datum_in_context}: every envelope binder
    is allocated with [fresh] against the callback term, so an unintended
    capture fails with the duplicate-name diagnostic; [body]'s fragment is
    the downstream, so the result retains outer evidence then callback
    evidence (and likewise for generated names), preserving order,
    uniqueness and ownership. *)
let with_context_then_checked_spending_datum_d2 ~purpose ~scope ~context_var
    ~constr_tag ~constr_arity ~envelope_site ~envelope_reject
    ~decoder_use_site ~stable_projection_site ~context_reject
    ~d2_checks ~body =
  with_decoded_context_d2 ~purpose ~scope ~context_var
    ~decoder_use_site ~stable_projection_site ~reject:context_reject
    ~d2_checks
    ~body:(fun context ->
      let* () = validate_site envelope_site in
      let* () = validate_message "reject" envelope_reject in
      if context.purpose <> Guard_spending then
        error ~code:"A4G-E-DATUM-PURPOSE"
          "a Spending datum scope requires a Spending decoded context"
      else if constr_tag < 0 then
        error ~code:"A4G-E-DATUM-TAG"
          (Printf.sprintf
             "datum constructor tag must not be negative, got %d" constr_tag)
      else if constr_arity < 0 then
        error ~code:"A4G-E-DATUM-ARITY"
          (Printf.sprintf
             "datum constructor arity must not be negative, got %d"
             constr_arity)
      else
        let dummy =
          { scope = context.scope;
            body =
              Cps_builder.halt (span envelope_site)
                (Cps_builder.unit (span envelope_site));
            evidence = []; generated_names = []; owner = Some context.owner;
            spending_guard = None; spent_ref = None; decoded_context = None }
        in
        (* Allocate every envelope binder before invoking [body].  The
           callback can then build projections that refer to [datum_fields],
           while the outer builder still detects any generated-name
           collision. *)
        let* b =
          builder ~expected_owner:(Some context.owner) ~scope:context.scope
            ~context_var:context.context_var ~success:dummy [ envelope_site ]
        in
        let sp = span envelope_site in
        let n role = fresh b ~role:("datum_scope_" ^ role) ~index:0 envelope_site in
        let* sc_tail1_k = n "script_info_tail1_k" in
        let* sc_tail1 = n "script_info_tail1" in
        let* sc_tail2_k = n "script_info_tail2_k" in
        let* sc_tail2 = n "script_info_tail2" in
        let* script_info_k = n "script_info_k" in
        let* script_info = n "script_info" in
        let* script_info_uc_k = n "script_info_unconstr_k" in
        let* script_info_pair = n "script_info_pair" in
        let* script_info_fields_k = n "script_info_fields_k" in
        let* script_info_fields = n "script_info_fields" in
        let* maybe_tail_k = n "maybe_tail_k" in
        let* maybe_tail = n "maybe_tail" in
        let* maybe_k = n "maybe_k" in
        let* maybe_datum = n "maybe" in
        let* maybe_uc_k = n "maybe_unconstr_k" in
        let* maybe_pair = n "maybe_pair" in
        let* maybe_tag_k = n "maybe_tag_k" in
        let* maybe_tag = n "maybe_tag" in
        let* maybe_tag_equal_k = n "maybe_tag_equals_k" in
        let* maybe_tag_equal = n "maybe_tag_equals" in
        (* The old per-field walks each rejected an explicit [Nothing]
           datum; the shared wrapper retains that predicate once, shared
           across every projected field, next to the [Just] test above —
           exactly as {!with_spending_datum_checked} does. *)
        let* maybe_nothing_k = n "maybe_nothing_k" in
        let* maybe_nothing = n "maybe_nothing" in
        let* maybe_fields_k = n "maybe_fields_k" in
        let* maybe_fields = n "maybe_fields" in
        let* datum_k = n "datum_k" in
        let* datum = n "datum" in
        let* datum_uc_k = n "datum_unconstr_k" in
        let* datum_pair = n "datum_pair" in
        let* datum_tag_k = n "datum_tag_k" in
        let* datum_tag = n "datum_tag" in
        let* datum_tag_equal_k = n "datum_tag_equals_k" in
        let* datum_tag_equal = n "datum_tag_equals" in
        let* datum_fields_k = n "datum_fields_k" in
        let* datum_fields = n "datum_fields" in
        let* maybe_shape =
          allocate_exact_shape_names b envelope_site ~label:"maybe_datum"
            ~expected:1
        in
        let* datum_shape =
          allocate_exact_shape_names b envelope_site ~label:"datum"
            ~expected:constr_arity
        in
        let decoded_datum =
          { owner = context.owner; scope = context.scope;
            context_var = context.context_var; raw_fields = datum_fields;
            maybe_tag; constr_arity }
        in
        let* callback = body decoded_datum context in
        let* () = accept_callback ~owner:context.owner callback in
        let* () = validate_fragment_metadata callback in
        let* () = validate_no_fields_term callback.body in
        if callback.scope.stable_name <> context.scope.stable_name then
          scope_mismatch context.scope callback.scope
        else
          let callback_collision =
            List.find_opt
              (fun evidence -> Hashtbl.mem b.used evidence.name)
              callback.evidence
          in
          (match callback_collision with
          | Some evidence -> duplicate_name evidence.name
          | None ->
              let* exact_datum =
                validate_exact_list_with_named_fields b envelope_site
                  ~label:"datum" ~from_var:datum_fields
                  ~expected:constr_arity ~shape:datum_shape ~fields:[]
                  ~reject:envelope_reject ~d2_checks:false
                  ~body:callback.body
              in
              let datum_shape_body =
                Cps_builder.letcont sp datum_tag_k [ datum_tag ]
                  (Cps_builder.letcont sp datum_tag_equal_k [ datum_tag_equal ]
                     (Cps_builder.if_ sp (v sp datum_tag_equal)
                        (Cps_builder.letcont sp datum_fields_k [ datum_fields ]
                           exact_datum
                           (Cps_builder.prim sp C.PSndPair
                              [ v sp datum_pair ] datum_fields_k))
                        (Cps_builder.error sp envelope_reject))
                     (Cps_builder.prim sp C.PEq
                        [ v sp datum_tag; i sp constr_tag ] datum_tag_equal_k))
                  (Cps_builder.prim sp C.PFstPair [ v sp datum_pair ]
                     datum_tag_k)
              in
              let decode_datum =
                Cps_builder.letcont sp datum_uc_k [ datum_pair ]
                  datum_shape_body
                  (Cps_builder.prim sp C.PUnConstrData [ v sp datum ]
                     datum_uc_k)
              in
              let* exact_just =
                validate_exact_list_with_named_fields b envelope_site
                  ~label:"maybe_datum" ~from_var:maybe_fields ~expected:1
                  ~shape:maybe_shape
                  ~fields:[ (0, datum_k, datum) ] ~reject:envelope_reject
                  ~d2_checks:false ~body:decode_datum
              in
              let maybe_shape_body =
                Cps_builder.letcont sp maybe_tag_k [ maybe_tag ]
                  (Cps_builder.letcont sp maybe_tag_equal_k
                     [ maybe_tag_equal ]
                     (Cps_builder.if_ sp (v sp maybe_tag_equal)
                        (Cps_builder.letcont sp maybe_nothing_k
                           [ maybe_nothing ]
                           (Cps_builder.if_ sp (v sp maybe_nothing)
                              (Cps_builder.error sp envelope_reject)
                              (Cps_builder.letcont sp maybe_fields_k
                                 [ maybe_fields ] exact_just
                                 (Cps_builder.prim sp C.PSndPair
                                    [ v sp maybe_pair ] maybe_fields_k)))
                           (Cps_builder.prim sp C.PEq
                              [ v sp maybe_tag; i sp P.Maybe.nothing_tag ]
                              maybe_nothing_k))
                        (Cps_builder.error sp envelope_reject))
                     (Cps_builder.prim sp C.PEq
                        [ v sp maybe_tag; i sp P.Maybe.just_tag ]
                        maybe_tag_equal_k))
                  (Cps_builder.prim sp C.PFstPair [ v sp maybe_pair ]
                     maybe_tag_k)
              in
              let project =
                Cps_builder.letcont sp sc_tail1_k [ sc_tail1 ]
                  (Cps_builder.letcont sp sc_tail2_k [ sc_tail2 ]
                     (Cps_builder.letcont sp script_info_k [ script_info ]
                        (Cps_builder.letcont sp script_info_uc_k
                           [ script_info_pair ]
                           (Cps_builder.letcont sp script_info_fields_k
                              [ script_info_fields ]
                              (Cps_builder.letcont sp maybe_tail_k
                                 [ maybe_tail ]
                                 (Cps_builder.letcont sp maybe_k [ maybe_datum ]
                                    (Cps_builder.letcont sp maybe_uc_k
                                       [ maybe_pair ] maybe_shape_body
                                       (Cps_builder.prim sp C.PUnConstrData
                                          [ v sp maybe_datum ] maybe_uc_k))
                                    (Cps_builder.prim sp C.PHeadList
                                       [ v sp maybe_tail ] maybe_k))
                                 (Cps_builder.prim sp C.PTailList
                                    [ v sp script_info_fields ] maybe_tail_k))
                              (Cps_builder.prim sp C.PSndPair
                                 [ v sp script_info_pair ]
                                 script_info_fields_k))
                           (Cps_builder.prim sp C.PUnConstrData
                              [ v sp script_info ] script_info_uc_k))
                        (Cps_builder.prim sp C.PHeadList [ v sp sc_tail2 ]
                           script_info_k))
                     (Cps_builder.prim sp C.PTailList [ v sp sc_tail1 ]
                        sc_tail2_k))
                  (Cps_builder.prim sp C.PTailList
                     [ v sp context.raw_context_fields ] sc_tail1_k)
              in
              Ok
                { scope = context.scope; body = project;
                  evidence = b.local_evidence @ callback.evidence;
                  generated_names =
                    b.local_generated @ callback.generated_names;
                  owner = Some context.owner; spending_guard = None;
                  spent_ref = None;
                  decoded_context = None }))

let with_context_then_checked_spending_datum ~purpose ~scope ~context_var
    ~constr_tag ~constr_arity ~envelope_site ~envelope_reject
    ~decoder_use_site ~stable_projection_site ~context_reject ~body =
  with_context_then_checked_spending_datum_d2 ~purpose ~scope ~context_var
    ~constr_tag ~constr_arity ~envelope_site ~envelope_reject
    ~decoder_use_site ~stable_projection_site ~context_reject
    ~d2_checks:false ~body

(** Decode the Spending datum walk once, without checking its constructor
    envelope, and project every field from the shared decoded pair.

    This is the entry walk of {!with_datum_field} — ScriptContext to
    ScriptInfo to Maybe Datum to datum, failing closed with [reject] on a
    [Nothing] datum — run once for all of [body]'s
    {!with_datum_field_in_decoded} projections. Like {!with_datum_field} it
    deliberately checks no datum constructor tag or arity: routes that never
    constrained the envelope keep accepting exactly what they accepted, and a
    datum with fewer fields than a projection reads still fails closed on the
    projection itself.

    [arity] feeds only the {!decoded_datum} bounds check in
    {!with_datum_field_in_decoded}; pass one more than the highest projected
    index (for instance the declared field count). Like {!with_datum_field},
    the resulting fragment carries the S-02 Spending purpose gate.

    Hygiene: the field-list binder is computed before [body] runs and
    reserved with [bind_downstream_name]; every other binder is allocated
    with [fresh] against the callback term, so an unintended capture fails
    with the duplicate-name diagnostic. Evidence: [body]'s fragment is the
    downstream, so [finish] retains outer evidence then callback evidence
    (and likewise for generated names), preserving order, uniqueness and
    ownership. *)
let with_spending_datum_unchecked ~scope ~context_var ~arity ~site ~reject
    ~body =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  if arity < 0 then
    error ~code:"A4G-E-DATUM-ARITY"
      (Printf.sprintf "datum constructor arity must not be negative, got %d"
         arity)
  else
    (* The field-list binder the callback's projections refer to, computed
       before [body] runs: [body] needs the name to build its fragment, and
       the builder below needs that fragment before it can reserve any name.
       Every other binder is allocated after [body] returns, against the
       callback term, so a callback leaf that happens to use an outer
       temporary name fails with the normal duplicate-name diagnostic
       instead of being captured. *)
    let raw_fields =
      binder_name ~scope ~site ~role:"datum_scope_datum_fields" ~index:0
    in
    (* The Maybe-wrapper tag binder below is named here too: a projecting
       callback may mention it, so it is reserved like [raw_fields]. *)
    let maybe_tag =
      binder_name ~scope ~site ~role:"datum_scope_maybe_tag" ~index:0
    in
    let owner = ref () in
    let datum_scope =
      { owner; scope; context_var; raw_fields; maybe_tag;
        constr_arity = arity }
    in
    let* callback = body datum_scope in
    let* () = accept_callback ~owner callback in
    let* () = validate_fragment_metadata callback in
    let* () = validate_no_fields_term callback.body in
    if callback.scope.stable_name <> scope.stable_name then
      scope_mismatch scope callback.scope
    else
      (* The callback is the downstream: [finish] then retains its evidence
         and generated names (outer entries first), and every [fresh] below
         refuses a name the callback term already uses. Only the
         deliberately exposed [raw_fields] and [maybe_tag] bindings are
         reserved with [bind_downstream_name]. *)
      let* b =
        builder ~expected_owner:(Some owner) ~scope ~context_var
          ~success:callback [ site ]
      in
      let sp = span site in
      let* () =
        let* bound =
          bind_downstream_name b ~role:"datum_scope_datum_fields" ~index:0
            site
        in
        if String.equal bound raw_fields then Ok ()
        else
          error ~code:"A4G-E-DATUM-BINDER"
            "datum field-list binder name disagreed with the reserved name"
      in
      let n role = fresh b ~role:("datum_scope_" ^ role) ~index:0 site in
      let* uc_k = n "ctx_uc_k" in
      let* pair = n "ctx_pair" in
      let* snd_k = n "ctx_snd_k" in
      let* fields = n "ctx_fields" in
      let* s1_k = n "si_tail1_k" in
      let* s1 = n "si_tail1" in
      let* s2_k = n "si_tail2_k" in
      let* s2 = n "si_tail2" in
      let* si_k = n "si_k" in
      let* si = n "si" in
      let* si_uc_k = n "si_uc_k" in
      let* si_pair = n "si_pair" in
      let* si_snd_k = n "si_snd_k" in
      let* si_fields = n "si_fields" in
      let* mb_tail_k = n "maybe_tail_k" in
      let* mb_tail = n "maybe_tail" in
      let* mb_k = n "maybe_k" in
      let* maybe_datum = n "maybe" in
      let* mb_uc_k = n "maybe_uc_k" in
      let* mb_pair = n "maybe_pair" in
      let* mb_snd_k = n "maybe_snd_k" in
      let* mb_fields = n "maybe_fields" in
      let* mb_tag_k = n "maybe_tag_k" in
      let* () =
        let* bound =
          bind_downstream_name b ~role:"datum_scope_maybe_tag" ~index:0 site
        in
        if String.equal bound maybe_tag then Ok ()
        else
          error ~code:"A4G-E-DATUM-BINDER"
            "datum Maybe-tag binder name disagreed with the reserved name"
      in
      let* mb_nothing_k = n "maybe_is_nothing_k" in
      let* mb_nothing = n "maybe_is_nothing" in
      let* datum_k = n "datum_k" in
      let* datum = n "datum" in
      let* d_uc_k = n "datum_uc_k" in
      let* d_pair = n "datum_pair" in
      let* d_snd_k = n "datum_snd_k" in
      let d_fields = raw_fields in
      let project =
            Cps_builder.letcont sp s1_k [ s1 ]
              (Cps_builder.letcont sp s2_k [ s2 ]
                 (Cps_builder.letcont sp si_k [ si ]
                    (Cps_builder.letcont sp si_uc_k [ si_pair ]
                       (Cps_builder.letcont sp si_snd_k [ si_fields ]
                           (Cps_builder.letcont sp mb_tail_k [ mb_tail ]
                              (Cps_builder.letcont sp mb_k [ maybe_datum ]
                                 (Cps_builder.letcont sp mb_uc_k [ mb_pair ]
                                    (Cps_builder.letcont sp mb_tag_k [ maybe_tag ]
                                       (Cps_builder.letcont sp mb_nothing_k
                                          [ mb_nothing ]
                                          (Cps_builder.if_ sp
                                             (v sp mb_nothing)
                                             (Cps_builder.error sp reject)
                                             (Cps_builder.letcont sp mb_snd_k
                                                [ mb_fields ]
                                                (Cps_builder.letcont sp
                                                   datum_k [ datum ]
                                                   (Cps_builder.letcont sp
                                                      d_uc_k [ d_pair ]
                                                      (Cps_builder.letcont sp
                                                         d_snd_k [ d_fields ]
                                                         callback.body
                                                         (Cps_builder.prim sp
                                                            C.PSndPair
                                                            [ v sp d_pair ]
                                                            d_snd_k))
                                                      (Cps_builder.prim sp
                                                         C.PUnConstrData
                                                         [ v sp datum ]
                                                         d_uc_k))
                                                (Cps_builder.prim sp
                                                   C.PHeadList
                                                   [ v sp mb_fields ]
                                                   datum_k))
                                             (Cps_builder.prim sp C.PSndPair
                                                [ v sp mb_pair ] mb_snd_k)))
                                       (Cps_builder.prim sp C.PEq
                                          [ v sp maybe_tag;
                                            i sp P.Maybe.nothing_tag ]
                                          mb_nothing_k))
                                    (Cps_builder.prim sp C.PFstPair
                                       [ v sp mb_pair ] mb_tag_k))
                                 (Cps_builder.prim sp C.PUnConstrData
                                    [ v sp maybe_datum ] mb_uc_k))
                              (Cps_builder.prim sp C.PHeadList
                                 [ v sp mb_tail ] mb_k))
                             (Cps_builder.prim sp C.PTailList
                                [ v sp si_fields ] mb_tail_k))
                          (Cps_builder.prim sp C.PSndPair [ v sp si_pair ]
                             si_snd_k))
                       (Cps_builder.prim sp C.PUnConstrData [ v sp si ]
                          si_uc_k))
                    (Cps_builder.prim sp C.PHeadList [ v sp s2 ] si_k))
                 (Cps_builder.prim sp C.PTailList [ v sp s1 ] s2_k))
              (Cps_builder.prim sp C.PTailList [ v sp fields ] s1_k)
          in
          let body_term =
            Cps_builder.letcont sp uc_k [ pair ]
              (Cps_builder.letcont sp snd_k [ fields ] project
                 (Cps_builder.prim sp C.PSndPair [ v sp pair ] snd_k))
              (Cps_builder.prim sp C.PUnConstrData
                 [ v sp context_var ] uc_k)
          in
          Ok
            (finish b body_term
               ~spending_guard:
                 { guard_context_var = context_var; guard_site = site;
                   guard_reject = reject; guard_purpose = Guard_spending;
                   map_generated_names = false })

(** Declare the script's purpose without reading anything else.

    Two lanes reported the same hole from different directions. The gate was
    reachable only as a side effect of legs that wanted something else:
    [signer_present] records Spending, a redeemer binding or a mint fact
    records Minting, and [with_decoded_context] records whatever it is told
    but pays for a full TxInfo decode on the way. So a minting policy whose
    every leg is a signature check had no way to say it was a minting policy
    at its true cost, and both frontends refused to compile one rather than
    emit something mis-gated.

    This is that cost: the gate, and nothing else. It composes like any other
    leg, and because [finish] keeps the outermost explicit guard, wrapping a
    composition in it declares the purpose of the whole program regardless of
    what the inner legs happen to record. *)
let declare_purpose ~purpose ~scope ~context_var ~site ~reject ~success =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  let* b = builder ~scope ~context_var ~success [ site ] in
  Ok
    (finish b success.body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = purpose;
           map_generated_names = true })

(** The spent-output-reference intent, discharged fused into the purpose
    gate (lane 96 r4 item 2). This records [Some (site, reject)] and emits
    no walk itself: [term] discharges the recorded Spending guard with the
    reference check spliced into the gate's own ScriptInfo walk (the gate
    proves the ScriptInfo tag and arity first, then proves the head of the
    ScriptInfo fields — the spent TxOutRef — well-formed with the
    [PP.Txoutref] check set), instead of a separate fragment re-decoding
    ScriptContext/ScriptInfo around the gate. Composes inside or outside
    [declare_purpose] (the intent is inherited through [success]); the
    discharged program must carry a Spending guard, else [term] refuses
    with [invalid_arg] rather than emitting an unchecked program. *)
let with_spent_ref_checked ~scope ~context_var ~site ~reject ~success =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  let* b = builder ~scope ~context_var ~success [ site ] in
  Ok (finish b success.body ~spent_ref:(Some (site, reject)))

(** {1 Comparing bound values}

    Three lanes reported the same gap from three angles. The projections bind
    values, but the only checks that consume a bound one are signer membership
    and the validity bound — so a surface could offer [ctx.spending.ref] and
    then do nothing with it. CardaLog and PasCard refused to surface the path
    at all rather than lead somewhere dead; Karda made it work through
    membership, which type-checks and asks a question nobody wants ("did the
    transaction id sign the transaction?"). My own test for the projection did
    the same thing, with a comment admitting it was a stand-in.

    What was missing is equality. These compare a bound value against a
    literal or against another bound value, which is what makes a projection
    the start of a policy rather than a dead end: the redeemer must name the
    output being spent, the minted token must be under this script's own
    policy, the redeemer must equal exactly N. *)

(* Lane 88 (B1): [?fail_term] routes the mismatch branch to a caller
   continuation instead of the located error, so a comparison leg honors
   [or]/[not]/[if] exactly like the signer leg does. [None] keeps the
   established error term bit-identically. Callers pass it explicitly
   (unerasable optional, like [?max_policies]). *)
let[@warning "-16"] compare_bound_core ~sp ~left ~right ~equal_k ~equal
    ~reject ?fail_term ~success prim =
  let mismatch =
    match fail_term with
    | Some t -> t
    | None -> Cps_builder.error sp reject
  in
  Cps_builder.letcont sp equal_k [ equal ]
    (Cps_builder.if_ sp (v sp equal) success.body mismatch)
    (Cps_builder.prim sp prim [ left; right ] equal_k)

(** Accept iff two bound byte strings are equal. *)
let bound_bytes_equal ~scope ~context_var ~left_var ~right ~site ~reject
    ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_context left_var in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let* equal_k = fresh b ~role:"bound_bytes_equal_k" ~index:0 site in
  let* equal = fresh b ~role:"bound_bytes_equal" ~index:0 site in
  let right_term =
    match right with `Literal value -> bytes sp value | `Bound name -> v sp name
  in
  Ok
    (finish b
       (compare_bound_core ~sp ~left:(v sp left_var) ~right:right_term ~equal_k
          ~equal ~reject ?fail_term:None ~success C.PEqualsByteString))

(** {!bound_bytes_equal} over an already decoded context. Both operands are
    already bound variables, so no ScriptContext/TxInfo decode is emitted;
    the builder only records evidence. Runs inside the decoded context so a
    comparison may sit outside the signer, validity or paid legs on the same
    path — a standalone comparison cannot wrap their owned fragments. *)
let bound_bytes_equal_in_context ~context ~left_var ~right ~site ~reject
    ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_context left_var in
  let* b = in_context_builder context ~success [ site ] in
  let sp = span site in
  let* equal_k = fresh b ~role:"bound_bytes_equal_k" ~index:0 site in
  let* equal = fresh b ~role:"bound_bytes_equal" ~index:0 site in
  let right_term =
    match right with `Literal value -> bytes sp value | `Bound name -> v sp name
  in
  Ok
    (finish ~owner:(Some context.owner) b
       (compare_bound_core ~sp ~left:(v sp left_var) ~right:right_term ~equal_k
          ~equal ~reject ?fail_term:None ~success C.PEqualsByteString))

(** Accept iff two bound integers are equal. *)
let bound_int_equal ~scope ~context_var ~left_var ~right ~site ~reject ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_context left_var in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let* equal_k = fresh b ~role:"bound_int_equal_k" ~index:0 site in
  let* equal = fresh b ~role:"bound_int_equal" ~index:0 site in
  let right_term =
    match right with `Literal n -> i sp n | `Bound name -> v sp name
  in
  Ok
    (finish b
       (compare_bound_core ~sp ~left:(v sp left_var) ~right:right_term ~equal_k
          ~equal ~reject ?fail_term:None ~success C.PEq))

(** {!bound_int_equal} over an already decoded context. Both operands are
    already bound variables, so no ScriptContext/TxInfo decode is emitted;
    the builder only records evidence. Runs inside the decoded context so a
    comparison may sit outside the signer, validity or paid legs on the same
    path — a standalone comparison cannot wrap their owned fragments. *)
let bound_int_equal_in_context ~context ~left_var ~right ~site ~reject ~success
    =
  let* () = validate_message "reject" reject in
  let* () = validate_context left_var in
  let* b = in_context_builder context ~success [ site ] in
  let sp = span site in
  let* equal_k = fresh b ~role:"bound_int_equal_k" ~index:0 site in
  let* equal = fresh b ~role:"bound_int_equal" ~index:0 site in
  let right_term =
    match right with `Literal n -> i sp n | `Bound name -> v sp name
  in
  Ok
    (finish ~owner:(Some context.owner) b
       (compare_bound_core ~sp ~left:(v sp left_var) ~right:right_term ~equal_k
          ~equal ~reject ?fail_term:None ~success C.PEq))

(** S-C gap01 (R-K follow-up): accept iff a bound integer is at least the
    right operand — [left >= right], where [right] is a residual literal or
    another bound variable. Neither side is required to be known at compile
    time, so payload compares like [redeemer amount >= datum minimum] are
    expressible. Equality accepts. Rejects with [reject] otherwise. *)
let bound_int_at_least ~scope ~context_var ~left_var ~right ~site ~reject
    ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_context left_var in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let* at_least_k = fresh b ~role:"bound_int_at_least_k" ~index:0 site in
  let* at_least = fresh b ~role:"bound_int_at_least" ~index:0 site in
  (* [left >= right] is [right <= left]; the primop order encodes the flip. *)
  let right_term =
    match right with `Literal n -> i sp n | `Bound name -> v sp name
  in
  Ok
    (finish b
       (compare_bound_core ~sp ~left:right_term ~right:(v sp left_var)
          ~equal_k:at_least_k ~equal:at_least ~reject ?fail_term:None ~success
            C.PLte))

(** S-C gap01 (R-K follow-up): the strict twin of {!bound_int_at_least} —
    accept iff [left > right]. Equality rejects. *)
let bound_int_greater_than ~scope ~context_var ~left_var ~right ~site ~reject
    ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_context left_var in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let* greater_k =
    fresh b ~role:"bound_int_greater_than_k" ~index:0 site
  in
  let* greater = fresh b ~role:"bound_int_greater_than" ~index:0 site in
  (* [left > right] is [right < left]; the primop order encodes the flip. *)
  let right_term =
    match right with `Literal n -> i sp n | `Bound name -> v sp name
  in
  Ok
    (finish b
       (compare_bound_core ~sp ~left:right_term ~right:(v sp left_var)
          ~equal_k:greater_k ~equal:greater ~reject ?fail_term:None ~success
            C.PLt))

(** Accept iff a bound integer lies inside an inclusive, arbitrary-precision
    range. Keep both comparisons residual: the value is supplied by the
    transaction, while the declared bounds remain exact [Z.t] constants in
    the emitted program. *)
let bound_int_inclusive_range ~scope ~context_var ~value_var ~lower ~upper
    ~lower_site ~upper_site ~reject ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_context value_var in
  let* () =
    if Z.gt lower upper then
      error ~code:"A4G-E-INT-RANGE"
        (Printf.sprintf
           "A4g integer range lower bound %s exceeds upper bound %s"
           (Z.to_string lower) (Z.to_string upper))
    else Ok ()
  in
  let* b = builder ~scope ~context_var ~success [ lower_site; upper_site ] in
  let lower_sp = span lower_site in
  let upper_sp = span upper_site in
  let* lower_k =
    fresh b ~role:"bound_int_range_lower_k" ~index:0 lower_site
  in
  let* lower_ok =
    fresh b ~role:"bound_int_range_lower" ~index:0 lower_site
  in
  let* upper_k =
    fresh b ~role:"bound_int_range_upper_k" ~index:0 upper_site
  in
  let* upper_ok =
    fresh b ~role:"bound_int_range_upper" ~index:0 upper_site
  in
  let upper_check =
    Cps_builder.letcont upper_sp upper_k [ upper_ok ]
      (Cps_builder.if_ upper_sp (v upper_sp upper_ok) success.body
         (Cps_builder.error upper_sp reject))
      (Cps_builder.prim upper_sp C.PLte
         [ v upper_sp value_var; Cps_builder.integer upper_sp upper ] upper_k)
  in
  let body =
    Cps_builder.letcont lower_sp lower_k [ lower_ok ]
      (Cps_builder.if_ lower_sp (v lower_sp lower_ok) upper_check
         (Cps_builder.error lower_sp reject))
      (Cps_builder.prim lower_sp C.PLte
         [ Cps_builder.integer lower_sp lower; v lower_sp value_var ] lower_k)
  in
  Ok (finish b body)

(** Hash one live byte-string binding and compare it with another. *)
let[@warning "-16"] sha2_256_bound_equals ~scope ~context_var ~preimage_var
    ~digest_var ~site ~reject ?fail_term ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_context preimage_var in
  let* () = validate_context digest_var in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let* hash_k = fresh b ~role:"bound_sha2_256_k" ~index:0 site in
  let* computed = fresh b ~role:"bound_sha2_256" ~index:0 site in
  let* equal_k = fresh b ~role:"bound_sha2_256_equal_k" ~index:0 site in
  let* equal = fresh b ~role:"bound_sha2_256_equal" ~index:0 site in
  let decision =
    compare_bound_core ~sp ~left:(v sp computed) ~right:(v sp digest_var)
      ~equal_k ~equal ~reject ?fail_term ~success C.PEqualsByteString
  in
  let body =
    Cps_builder.letcont sp hash_k [ computed ] decision
      (Cps_builder.prim sp C.PSha256 [ v sp preimage_var ] hash_k)
  in
  Ok (finish b body)

(** {!sha2_256_bound_equals} over an already decoded context. Both operands
    are already bound variables, so no ScriptContext/TxInfo decode is
    emitted; the builder only records evidence. Runs inside the decoded
    context so the comparison may sit outside the signer, validity or paid
    legs on the same path — a standalone comparison cannot wrap their owned
    fragments. *)
let sha2_256_bound_equals_in_context ~context ~preimage_var ~digest_var ~site
    ~reject ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_context preimage_var in
  let* () = validate_context digest_var in
  let* b = in_context_builder context ~success [ site ] in
  let sp = span site in
  let* hash_k = fresh b ~role:"bound_sha2_256_k" ~index:0 site in
  let* computed = fresh b ~role:"bound_sha2_256" ~index:0 site in
  let* equal_k = fresh b ~role:"bound_sha2_256_equal_k" ~index:0 site in
  let* equal = fresh b ~role:"bound_sha2_256_equal" ~index:0 site in
  let decision =
    compare_bound_core ~sp ~left:(v sp computed) ~right:(v sp digest_var)
      ~equal_k ~equal ~reject ?fail_term:None ~success C.PEqualsByteString
  in
  let body =
    Cps_builder.letcont sp hash_k [ computed ] decision
      (Cps_builder.prim sp C.PSha256 [ v sp preimage_var ] hash_k)
  in
  Ok (finish ~owner:(Some context.owner) b body)

(** {1 Binding the other ScriptInfo variant fields}

    The datum was the first field of a ScriptInfo variant that could be bound
    rather than only compared. Two others were still checkable-but-not-bindable
    — the spending TxOutRef, which only ever appeared inside
    {!minting_authority_input_spent} as a comparison, and the minting
    CurrencySymbol, which {!minting_policy_is} compares against a constant.

    A surface that presents every variant field as a path needs all of them
    projectable, otherwise two of the paths it promises have to be refused in
    each frontend for a reason that lives here.

    Both walks reach ScriptInfo the same way the datum walk does and stop one
    level higher, and both infer their purpose: a TxOutRef exists only under
    Spending and a CurrencySymbol only under Minting, so unlike the redeemer
    there is nothing for the caller to declare. *)

(** Walk ScriptContext to its ScriptInfo field list and hand the binder to the
    continuation builder. Shared by the two entry points below. *)
let script_info_fields_prelude b ~sp ~context_var n =
  let* uc_k = n "ctx_uc_k" in
  let* pair = n "ctx_pair" in
  let* snd_k = n "ctx_snd_k" in
  let* fields = n "ctx_fields" in
  let* s1_k = n "si_tail1_k" in
  let* s1 = n "si_tail1" in
  let* s2_k = n "si_tail2_k" in
  let* s2 = n "si_tail2" in
  let* si_k = n "si_k" in
  let* si = n "si" in
  let* si_uc_k = n "si_uc_k" in
  let* si_pair = n "si_pair" in
  let* si_snd_k = n "si_snd_k" in
  let* si_fields = n "si_fields" in
  ignore b;
  Ok
    ( si_fields,
      fun inner ->
        Cps_builder.letcont sp uc_k [ pair ]
          (Cps_builder.letcont sp snd_k [ fields ]
             (Cps_builder.letcont sp s1_k [ s1 ]
                (Cps_builder.letcont sp s2_k [ s2 ]
                   (Cps_builder.letcont sp si_k [ si ]
                      (Cps_builder.letcont sp si_uc_k [ si_pair ]
                         (Cps_builder.letcont sp si_snd_k [ si_fields ] inner
                            (Cps_builder.prim sp C.PSndPair [ v sp si_pair ]
                               si_snd_k))
                         (Cps_builder.prim sp C.PUnConstrData [ v sp si ]
                            si_uc_k))
                      (Cps_builder.prim sp C.PHeadList [ v sp s2 ] si_k))
                   (Cps_builder.prim sp C.PTailList [ v sp s1 ] s2_k))
                (Cps_builder.prim sp C.PTailList [ v sp fields ] s1_k))
             (Cps_builder.prim sp C.PSndPair [ v sp pair ] snd_k))
          (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] uc_k) )

let spending_ref_role = "spending_ref_value"

(** The binder [with_spending_ref_field] introduces, computable in advance. *)
let spending_ref_binder ~scope ~site ~index =
  binder_name ~scope ~site ~role:spending_ref_role ~index

(** Bind a field of the spending TxOutRef: field 0 is the transaction id as
    bytes, field 1 the output index as an integer.

    [TxOutRef] is [Constr 0 [TxId; Integer]] — the real Plutus V3 ledger
    TxOutRef shape (S1 ABI migration note: this was previously mislabelled
    the "teaching encoding of DEF-011"; the DEF-011 teaching form was the
    flat TxInInfo [Constr 0 [B; I; TxOut]]). Records the Spending gate,
    since only that variant carries a TxOutRef. *)
let with_spending_ref_field ~scope ~context_var ~index ~element ~site ~reject
    ~body =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  if index < 0 then
    error ~code:"A4G-E-REF-INDEX"
      (Printf.sprintf "TxOutRef field index must not be negative, got %d" index)
  else
    let bound = spending_ref_binder ~scope ~site ~index in
    let* success = body bound in
    let* b = builder ~scope ~context_var ~success [ site ] in
    let sp = span site in
    let n role = fresh b ~role:("spending_ref_" ^ role) ~index site in
    let* si_fields, wrap = script_info_fields_prelude b ~sp ~context_var n in
    let* ref_k = n "ref_k" in
    let* ref_data = n "ref" in
    let* r_uc_k = n "ref_uc_k" in
    let* r_pair = n "ref_pair" in
    let* r_snd_k = n "ref_snd_k" in
    let* r_fields = n "ref_fields" in
    let* list_k = n "field_list_k" in
    let* field_list = n "field_list" in
    let* data_k = n "field_data_k" in
    let* field_data = n "field_data" in
    let* value_k = n "value_k" in
    let* value_name = bind_downstream_name b ~role:spending_ref_role ~index site in
    let* () =
      if String.equal value_name bound then Ok ()
      else
        error ~code:"A4G-E-REF-BINDER"
          "TxOutRef binder name disagreed with the reserved name"
    in
    let* to_field = tails b site ~from_var:r_fields ~n:index ~k:list_k in
    let decode =
      match element with Datum_int -> C.PUnIData | Datum_bytes -> C.PUnBData
    in
    let body_term =
      wrap
        (Cps_builder.letcont sp ref_k [ ref_data ]
           (Cps_builder.letcont sp r_uc_k [ r_pair ]
              (Cps_builder.letcont sp r_snd_k [ r_fields ]
                 (Cps_builder.letcont sp list_k [ field_list ]
                    (Cps_builder.letcont sp data_k [ field_data ]
                       (Cps_builder.letcont sp value_k [ value_name ]
                          success.body
                          (Cps_builder.prim sp decode [ v sp field_data ]
                             value_k))
                       (Cps_builder.prim sp C.PHeadList [ v sp field_list ]
                          data_k))
                    to_field)
                 (Cps_builder.prim sp C.PSndPair [ v sp r_pair ] r_snd_k))
              (Cps_builder.prim sp C.PUnConstrData [ v sp ref_data ] r_uc_k))
           (Cps_builder.prim sp C.PHeadList [ v sp si_fields ] ref_k))
    in
    Ok
      (finish b body_term
         ~spending_guard:
           { guard_context_var = context_var; guard_site = site;
             guard_reject = reject; guard_purpose = Guard_spending;
             map_generated_names = false })

let minting_policy_role = "minting_policy_value"

(** The binder [with_minting_policy] introduces, computable in advance. *)
let minting_policy_binder ~scope ~site =
  binder_name ~scope ~site ~role:minting_policy_role ~index:0

(** Bind this script's own CurrencySymbol.

    {!minting_policy_is} compares it against a constant; this binds it, so a
    policy can use its own symbol as a value — checking that the token it
    mints is under its own policy, say. Records the Minting gate, since only
    that variant carries a CurrencySymbol. *)
let with_minting_policy ~scope ~context_var ~site ~reject ~body =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  let bound = minting_policy_binder ~scope ~site in
  let* success = body bound in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let n role = fresh b ~role:("minting_policy_" ^ role) ~index:0 site in
  let* si_fields, wrap = script_info_fields_prelude b ~sp ~context_var n in
  let* data_k = n "policy_data_k" in
  let* policy_data = n "policy_data" in
  let* value_k = n "value_k" in
  let* value_name =
    bind_downstream_name b ~role:minting_policy_role ~index:0 site
  in
  let* () =
    if String.equal value_name bound then Ok ()
    else
      error ~code:"A4G-E-POLICY-BINDER"
        "CurrencySymbol binder name disagreed with the reserved name"
  in
  let body_term =
    wrap
      (Cps_builder.letcont sp data_k [ policy_data ]
         (Cps_builder.letcont sp value_k [ value_name ] success.body
            (Cps_builder.prim sp C.PUnBData [ v sp policy_data ] value_k))
         (Cps_builder.prim sp C.PHeadList [ v sp si_fields ] data_k))
  in
  Ok
    (finish b body_term
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = Guard_minting;
           map_generated_names = false })

(** {1 Binding the redeemer}

    The redeemer is ScriptContext field 1 and needs no purpose gate of its
    own: every script has one, whatever it is being run for. That is the only
    real difference from the datum, which exists only for Spending and so
    drags the S-02 gate along with it.

    Two entry points because a redeemer is not always a record. FC02's is a
    bare byte string and FC06's a bare preimage, so demanding a constructor
    field index would make the common case unstateable; a redeemer that IS a
    record needs the index. Both decode rather than assume, so a redeemer of
    the wrong shape fails closed. *)

let redeemer_binder_role = "redeemer_value"

let redeemer_field_binder ~scope ~site ~index =
  binder_name ~scope ~site ~role:redeemer_binder_role ~index

(** Walk ScriptContext to its redeemer field and hand the raw Data binder to
    [k]. Shared by both redeemer entry points. *)
let redeemer_prelude b ~sp ~context_var n =
  let* uc_k = n "ctx_uc_k" in
  let* pair = n "ctx_pair" in
  let* snd_k = n "ctx_snd_k" in
  let* fields = n "ctx_fields" in
  let* tail_k = n "redeemer_tail_k" in
  let* tail = n "redeemer_tail" in
  let* raw_k = n "redeemer_raw_k" in
  let* raw = n "redeemer_raw" in
  ignore b;
  Ok
    ( raw,
      fun inner ->
        Cps_builder.letcont sp uc_k [ pair ]
          (Cps_builder.letcont sp snd_k [ fields ]
             (Cps_builder.letcont sp tail_k [ tail ]
                (Cps_builder.letcont sp raw_k [ raw ] inner
                   (Cps_builder.prim sp C.PHeadList [ v sp tail ] raw_k))
                (Cps_builder.prim sp C.PTailList [ v sp fields ] tail_k))
             (Cps_builder.prim sp C.PSndPair [ v sp pair ] snd_k))
          (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] uc_k) )

(** Bind the redeemer itself, decoded at [element].

    For a redeemer that is a bare value rather than a record: FC02 compares
    one against a message, FC06 hashes one.

    [purpose] is required and never defaulted. The redeemer exists under every
    purpose, so unlike the datum this route cannot infer one — and a
    context-reading program that declares no purpose is exactly the S-02
    defect, a residual that accepts whatever it is run as. Making the caller
    say which one keeps that a decision rather than an omission. *)
let with_redeemer_value ~purpose ~scope ~context_var ~element ~site ~reject
    ~body =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  let bound = redeemer_field_binder ~scope ~site ~index:0 in
  let* success = body bound in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let n role = fresh b ~role:("redeemer_bind_" ^ role) ~index:0 site in
  let* raw, wrap = redeemer_prelude b ~sp ~context_var n in
  let* value_k = n "value_k" in
  let* value_name =
    bind_downstream_name b ~role:redeemer_binder_role ~index:0 site
  in
  let* () =
    if String.equal value_name bound then Ok ()
    else
      error ~code:"A4G-E-REDEEMER-BINDER"
        "redeemer binder name disagreed with the reserved name"
  in
  let decode =
    match element with Datum_int -> C.PUnIData | Datum_bytes -> C.PUnBData
  in
  let body_term =
    wrap
      (Cps_builder.letcont sp value_k [ value_name ] success.body
         (Cps_builder.prim sp decode [ v sp raw ] value_k))
  in
  Ok
    (finish b body_term
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = purpose;
           map_generated_names = false })

(** Bind field [index] of a record redeemer, decoded at [element].
    D2: like {!with_datum_field_in_decoded_d2}, the tail walk, the head
    and the element kind are proven/probed when [d2_checks] (lane 99
    r13, review r12 N1: the fc06port Claim arm reads its preimage
    through this standalone helper, not the in-context one). *)
let with_redeemer_field ~purpose ~scope ~context_var ~index ~element ~site
    ~reject ~d2_checks ~body =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  if index < 0 then
    error ~code:"A4G-E-REDEEMER-INDEX"
      (Printf.sprintf "redeemer field index must not be negative, got %d" index)
  else
    let bound = redeemer_field_binder ~scope ~site ~index in
    let* success = body bound in
    let* b = builder ~scope ~context_var ~success [ site ] in
    let sp = span site in
    let n role = fresh b ~role:("redeemer_bind_" ^ role) ~index site in
    let* raw, wrap = redeemer_prelude b ~sp ~context_var n in
    let* r_uc_k = n "rd_uc_k" in
    let* r_pair = n "rd_pair" in
    let* r_snd_k = n "rd_snd_k" in
    let* r_fields = n "rd_fields" in
    let* field_list_k = n "rd_field_list_k" in
    let* field_list = n "rd_field_list" in
    let* field_data_k = n "rd_field_data_k" in
    let* field_data = n "rd_field_data" in
    let* value_k = n "rd_value_k" in
    let* value_name =
      bind_downstream_name b ~role:redeemer_binder_role ~index site
    in
    let* () =
      if String.equal value_name bound then Ok ()
      else
        error ~code:"A4G-E-REDEEMER-BINDER"
          "redeemer binder name disagreed with the reserved name"
    in
    (* D2 (lane 99 r14, review r13 N2): no tail proofs here — the
       dispatch that selects this arm
       ({!dispatch_redeemer_constr_in_context_d2}, reached through
       {!dispatch_redeemer_constr_d2}) has already null-proven the exact
       arity walk of the same redeemer value when [d2_checks]
       (expected = arity > index; binds range-checked at ABAS-E2254),
       so re-walking [index] tails cannot fault. Same omission as
       {!with_redeemer_field_in_context}; only the element kind unwrap
       keeps its probe. *)
    let* to_field = tails b site ~from_var:r_fields ~n:index ~k:field_list_k in
    let decode =
      match element with Datum_int -> C.PUnIData | Datum_bytes -> C.PUnBData
    in
    (* D2: the field kind probe drops at default/O3 (the unwrap faults)
       and runs at -O0/-O1/-O2. Data int is kind 3, bytes kind 4. The
       head needs no proof (see above): the dispatch already proved the
       [index < arity] walk, so the retained list is non-empty. *)
    let want =
      match element with Datum_int -> 3 | Datum_bytes -> 4
    in
    let unwrap =
      Cps_builder.prim sp decode [ v sp field_data ] value_k
    in
    let* unwrap_checked =
      if d2_checks then
        d2_kind_probe b sp ~label:"redeemer_field" ~value:field_data ~want
          ~reject unwrap
      else Ok unwrap
    in
    let head =
      Cps_builder.letcont sp field_data_k [ field_data ]
        (Cps_builder.letcont sp value_k [ value_name ] success.body
           unwrap_checked)
        (Cps_builder.prim sp C.PHeadList [ v sp field_list ] field_data_k)
    in
    let head_checked = head in
    let body_term =
      wrap
        (Cps_builder.letcont sp r_uc_k [ r_pair ]
           (Cps_builder.letcont sp r_snd_k [ r_fields ]
              (Cps_builder.letcont sp field_list_k [ field_list ] head_checked
                 to_field)
              (Cps_builder.prim sp C.PSndPair [ v sp r_pair ] r_snd_k))
           (Cps_builder.prim sp C.PUnConstrData [ v sp raw ] r_uc_k))
    in
    Ok
      (finish b body_term
         ~spending_guard:
           { guard_context_var = context_var; guard_site = site;
             guard_reject = reject; guard_purpose = purpose;
             map_generated_names = false })

(** Bind field [index] of a record redeemer from an already decoded
    ScriptContext, without walking ScriptContext again.

    {!with_redeemer_field} re-decodes ScriptContext for every field, so an
    arm that reads N redeemer fields pays N context decodes. Inside
    {!with_decoded_context} the redeemer Data value is already bound as
    [context.raw_redeemer]; this decodes that value once per field and
    projects from it. The dispatch that selects the arm
    ({!dispatch_redeemer_constr_in_context}) has already established the
    constructor tag and exact arity, so like {!with_redeemer_field} this
    only projects [index] and decodes it at [element]. The bound name is
    {!redeemer_field_binder}, identical to {!with_redeemer_field}'s at the
    same scope/site/index.

    This is the redeemer analogue of {!with_datum_field_in_decoded}: only
    the redeemer constructor itself is decoded here. Every step decodes
    rather than assumes — a non-Constr redeemer fails closed at
    UnConstrData — and the element decode is the same
    [Datum_int]/[Datum_bytes] projection {!with_redeemer_field} performs,
    so moving a read to this entry point changes cost, not checks. *)
let with_redeemer_field_in_context ~(context : decoded_context) ~index
    ~element ~site ~reject ~d2_checks ~body =
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  if index < 0 then
    error ~code:"A4G-E-REDEEMER-INDEX"
      (Printf.sprintf "redeemer field index must not be negative, got %d" index)
  else
    let bound = redeemer_field_binder ~scope:context.scope ~site ~index in
    let* success = body bound in
    let* b =
      builder ~expected_owner:(Some context.owner) ~scope:context.scope
        ~context_var:context.context_var ~success [ site ]
    in
    let sp = span site in
    let n role = fresh b ~role:("redeemer_field_" ^ role) ~index site in
    let* r_uc_k = n "rd_uc_k" in
    let* r_pair = n "rd_pair" in
    let* r_snd_k = n "rd_snd_k" in
    let* r_fields = n "rd_fields" in
    let* field_list_k = n "rd_field_list_k" in
    let* field_list = n "rd_field_list" in
    let* field_data_k = n "rd_field_data_k" in
    let* field_data = n "rd_field_data" in
    let* value_k = n "rd_value_k" in
    let* value_name =
      bind_downstream_name b ~role:redeemer_binder_role ~index site
    in
    let* () =
      if String.equal value_name bound then Ok ()
      else
        error ~code:"A4G-E-REDEEMER-BINDER"
          "redeemer binder name disagreed with the reserved name"
    in
    let* to_field = tails b site ~from_var:r_fields ~n:index ~k:field_list_k in
    let decode =
      match element with Datum_int -> C.PUnIData | Datum_bytes -> C.PUnBData
    in
    (* D2: the field kind probe drops at default/O3 (the unwrap faults)
       and runs at -O0/-O1/-O2. Data int is kind 3, bytes kind 4.
       Lane 99 r13 (review r12 N1): no tail/head proofs here — the
       dispatch that selects this arm
       ({!dispatch_redeemer_constr_in_context_d2}) has already
       null-proven the exact arity walk of the same redeemer value when
       [d2_checks], so re-walking [index < arity] tails and the head
       cannot fault; only the element kind unwrap needs its probe. *)
    let want =
      match element with Datum_int -> 3 | Datum_bytes -> 4
    in
    let unwrap =
      Cps_builder.prim sp decode [ v sp field_data ] value_k
    in
    let* unwrap_checked =
      if d2_checks then
        d2_kind_probe b sp ~label:"redeemer_field" ~value:field_data ~want
          ~reject unwrap
      else Ok unwrap
    in
    let project =
      Cps_builder.letcont sp r_uc_k [ r_pair ]
        (Cps_builder.letcont sp r_snd_k [ r_fields ]
           (Cps_builder.letcont sp field_list_k [ field_list ]
              (Cps_builder.letcont sp field_data_k [ field_data ]
                 (Cps_builder.letcont sp value_k [ value_name ] success.body
                    unwrap_checked)
                 (Cps_builder.prim sp C.PHeadList [ v sp field_list ]
                    field_data_k))
              to_field)
           (Cps_builder.prim sp C.PSndPair [ v sp r_pair ] r_snd_k))
        (Cps_builder.prim sp C.PUnConstrData
           [ v sp context.raw_redeemer ] r_uc_k)
    in
    Ok (finish ~owner:(Some context.owner) b project)

(** Binder role for {!with_redeemer_tag}. Distinct from
    [redeemer_binder_role] so an arm that reads both the tag and field 0
    reserves two different binder names at the same site instead of
    colliding on one. *)
let redeemer_tag_binder_role = "redeemer_tag_value"

(** Bind the Constr tag of a record redeemer, as an integer variable.

    {!dispatch_redeemer_constr} compares exactly this half of the
    UnConstrData pair to dispatch; this entry point binds it instead, so a
    policy can read the tag where a decoded integer is consumed (the same
    contract the [*_bound] consumers document). UnConstrData yields
    (tag, fields) and the tag half is already a plain integer in the CPS
    term language, so no UnIData step applies. A redeemer that is not a
    Constr fails closed at UnConstrData. *)
let with_redeemer_tag ~purpose ~scope ~context_var ~site ~reject ~body =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_site site in
  let* () = validate_message "reject" reject in
  let bound =
    binder_name ~scope ~site ~role:redeemer_tag_binder_role ~index:0
  in
  let* success = body bound in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let n role = fresh b ~role:("redeemer_bind_" ^ role) ~index:0 site in
  let* raw, wrap = redeemer_prelude b ~sp ~context_var n in
  let* r_uc_k = n "rd_uc_k" in
  let* r_pair = n "rd_pair" in
  let* tag_k = n "rd_tag_k" in
  let* value_name =
    bind_downstream_name b ~role:redeemer_tag_binder_role ~index:0 site
  in
  let* () =
    if String.equal value_name bound then Ok ()
    else
      error ~code:"A4G-E-REDEEMER-BINDER"
        "redeemer binder name disagreed with the reserved name"
  in
  let body_term =
    wrap
      (Cps_builder.letcont sp r_uc_k [ r_pair ]
         (Cps_builder.letcont sp tag_k [ value_name ] success.body
            (Cps_builder.prim sp C.PFstPair [ v sp r_pair ] tag_k))
         (Cps_builder.prim sp C.PUnConstrData [ v sp raw ] r_uc_k))
  in
  Ok
    (finish b body_term
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = purpose;
           map_generated_names = false })

let dispatch_redeemer_int ~scope ~context_var ~projection_site ~first_tag
    ~first_branch_site ~(first_branch : fragment) ~second_tag
    ~second_branch_site ~(second_branch : fragment) ~dispatch_site ~reject =
  let* () = validate_scope scope in
  let* () = validate_context context_var in
  let* () = validate_message "reject" reject in
  let* () = validate_site projection_site in
  let* () = validate_site first_branch_site in
  let* () = validate_site second_branch_site in
  let* () = validate_site dispatch_site in
  let* () = accept_downstream ~expected_owner:None first_branch in
  let* () = accept_downstream ~expected_owner:None second_branch in
  let* () = validate_fragment_metadata first_branch in
  let* () = validate_fragment_metadata second_branch in
  if first_tag = second_tag then
    error ~code:"A4G-E-EQUAL-TAGS"
      "A4g dispatcher integer tags must be distinct"
  else if first_branch.scope.stable_name <> scope.stable_name then
    scope_mismatch scope first_branch.scope
  else if second_branch.scope.stable_name <> scope.stable_name then
    scope_mismatch scope second_branch.scope
  else
    let* () = validate_no_fields_term first_branch.body in
    let* () = validate_no_fields_term second_branch.body in
    let used = Hashtbl.create 256 in
    let generated = Hashtbl.create 128 in
    let reserve name =
      if Hashtbl.mem used name then duplicate_name name
      else (
        Hashtbl.add used name ();
        Ok ())
    in
    let reserve_list reserve_one names =
      let rec loop = function
        | [] -> Ok ()
        | name :: rest ->
            let* () = reserve_one name in
            loop rest
      in
      loop names
    in
    let reserve_generated name =
      if Hashtbl.mem generated name then duplicate_name name
      else (
        Hashtbl.add generated name ();
        if Hashtbl.mem used name then Ok () else reserve name)
    in
    let* () = reserve_list reserve [ projection_site.stable_name;
                                    first_branch_site.stable_name;
                                    second_branch_site.stable_name;
                                    dispatch_site.stable_name ]
    in
    let* () = reserve_list (fun name -> reserve name)
      (List.map (fun e -> e.name) first_branch.evidence)
    in
    let* () = reserve_list (fun name -> reserve name)
      (List.map (fun e -> e.name) second_branch.evidence)
    in
    let* () =
      reserve_list reserve_generated first_branch.generated_names
    in
    let* () =
      reserve_list reserve_generated second_branch.generated_names
    in
    let reserved = Hashtbl.create 2 in
    Hashtbl.add reserved context_var ();
    (* DEF-D-01: reserve every name either branch body references, exactly
       as [builder] reserves its downstream before minting names. A
       dispatcher binder generated over an unreserved branch-body name would
       silently capture that reference instead of failing as a duplicate. *)
    reserve_term_names reserved first_branch.body;
    reserve_term_names reserved second_branch.body;
    let b =
      { scope;
        context_var;
        downstream = first_branch;
        used;
        reserved;
        local_evidence = [
          { name = projection_site.stable_name; loc = projection_site.loc;
            use_site = false };
          { name = first_branch_site.stable_name; loc = first_branch_site.loc;
            use_site = false };
          { name = second_branch_site.stable_name;
            loc = second_branch_site.loc; use_site = false };
          { name = dispatch_site.stable_name; loc = dispatch_site.loc;
            use_site = false } ];
        local_generated = [] }
    in
    let fresh_dispatch ~role site = fresh b ~role ~index:0 site in
    let* context_unconstr_k =
      fresh_dispatch ~role:"redeemer_context_unconstr_k" projection_site
    in
    let* context_pair =
      fresh_dispatch ~role:"redeemer_context_pair" projection_site
    in
    let* context_tag_k =
      fresh_dispatch ~role:"redeemer_context_tag_k" projection_site
    in
    let* context_tag =
      fresh_dispatch ~role:"redeemer_context_tag" projection_site
    in
    let* context_tag_equal_k =
      fresh_dispatch ~role:"redeemer_context_tag_equals_k" projection_site
    in
    let* context_tag_equal =
      fresh_dispatch ~role:"redeemer_context_tag_equals" projection_site
    in
    let* context_fields_k =
      fresh_dispatch ~role:"redeemer_context_fields_k" projection_site
    in
    let* context_fields =
      fresh_dispatch ~role:"redeemer_context_fields" projection_site
    in
    let* txinfo_k =
      fresh_dispatch ~role:"redeemer_txinfo_k" projection_site
    in
    let* txinfo =
      fresh_dispatch ~role:"redeemer_txinfo" projection_site
    in
    let* txinfo_unconstr_k =
      fresh_dispatch ~role:"redeemer_txinfo_unconstr_k" projection_site
    in
    let* txinfo_pair =
      fresh_dispatch ~role:"redeemer_txinfo_pair" projection_site
    in
    let* txinfo_tag_k =
      fresh_dispatch ~role:"redeemer_txinfo_tag_k" projection_site
    in
    let* txinfo_tag =
      fresh_dispatch ~role:"redeemer_txinfo_tag" projection_site
    in
    let* txinfo_tag_equal_k =
      fresh_dispatch ~role:"redeemer_txinfo_tag_equals_k" projection_site
    in
    let* txinfo_tag_equal =
      fresh_dispatch ~role:"redeemer_txinfo_tag_equals" projection_site
    in
    let* txinfo_fields_k =
      fresh_dispatch ~role:"redeemer_txinfo_fields_k" projection_site
    in
    let* txinfo_fields =
      fresh_dispatch ~role:"redeemer_txinfo_fields" projection_site
    in
    let* redeemer_tail_k =
      fresh_dispatch ~role:"redeemer_tail_k" projection_site
    in
    let* redeemer_tail =
      fresh_dispatch ~role:"redeemer_tail" projection_site
    in
    let* redeemer_head_k =
      fresh_dispatch ~role:"redeemer_head_k" projection_site
    in
    let* redeemer_data =
      fresh_dispatch ~role:"redeemer_data" projection_site
    in
    let* redeemer_int_k =
      fresh_dispatch ~role:"redeemer_int_k" projection_site
    in
    let* redeemer_int =
      fresh_dispatch ~role:"redeemer_int" projection_site
    in
    let* first_equal_k =
      fresh_dispatch ~role:"redeemer_first_equals_k" dispatch_site
    in
    let* first_equal =
      fresh_dispatch ~role:"redeemer_first_equals" dispatch_site
    in
    let* second_equal_k =
      fresh_dispatch ~role:"redeemer_second_equals_k" dispatch_site
    in
    let* second_equal =
      fresh_dispatch ~role:"redeemer_second_equals" dispatch_site
    in
    let dispatch_names =
      { redeemer_int_k;
        redeemer_int;
        first_equal_k;
        first_equal;
        second_equal_k;
        second_equal }
    in
    let projection_sp = span projection_site in
    let dispatch_sp = span dispatch_site in
    let redeemer_body =
      Cps_builder.letcont projection_sp redeemer_tail_k [ redeemer_tail ]
        (Cps_builder.letcont projection_sp redeemer_head_k [ redeemer_data ]
           (dispatch_redeemer_int_core ~raw_redeemer:redeemer_data
              dispatch_names ~first_branch ~second_branch ~first_tag
              ~second_tag ~projection_sp ~dispatch_sp ~reject)
           (Cps_builder.prim projection_sp C.PHeadList
              [ v projection_sp redeemer_tail ] redeemer_head_k))
        (Cps_builder.prim projection_sp C.PTailList
           [ v projection_sp context_fields ] redeemer_tail_k)
    in
    let* txinfo_validated =
      validate_exact_list b projection_site ~d2_checks:false ~label:"txinfo"
        ~from_var:txinfo_fields
        ~expected:(P.TxInfo.treasury_donation + 1) ~reject
        ~body:redeemer_body
    in
    let txinfo_tag_body =
      Cps_builder.letcont projection_sp txinfo_tag_equal_k [ txinfo_tag_equal ]
        (Cps_builder.if_ projection_sp (v projection_sp txinfo_tag_equal)
           (Cps_builder.letcont projection_sp txinfo_fields_k [ txinfo_fields ]
              txinfo_validated
              (Cps_builder.prim projection_sp C.PSndPair
                 [ v projection_sp txinfo_pair ] txinfo_fields_k))
           (Cps_builder.error projection_sp reject))
        (Cps_builder.prim projection_sp C.PEq
           [ v projection_sp txinfo_tag; i projection_sp P.TxInfo.constr_tag ]
           txinfo_tag_equal_k)
    in
    let txinfo_pair_body =
      Cps_builder.letcont projection_sp txinfo_tag_k [ txinfo_tag ]
        txinfo_tag_body
        (Cps_builder.prim projection_sp C.PFstPair
           [ v projection_sp txinfo_pair ] txinfo_tag_k)
    in
    let txinfo_body =
      Cps_builder.letcont projection_sp txinfo_unconstr_k [ txinfo_pair ]
        txinfo_pair_body
        (Cps_builder.prim projection_sp C.PUnConstrData
           [ v projection_sp txinfo ] txinfo_unconstr_k)
    in
    let context_after_validation =
      Cps_builder.letcont projection_sp txinfo_k [ txinfo ] txinfo_body
        (Cps_builder.prim projection_sp C.PHeadList
           [ v projection_sp context_fields ] txinfo_k)
    in
    let* context_validated =
      validate_exact_list b projection_site ~d2_checks:false ~label:"script_context"
        ~from_var:context_fields
        ~expected:(P.ScriptContext.script_info_idx + 1) ~reject
        ~body:context_after_validation
    in
    let context_fields_body =
      Cps_builder.letcont projection_sp context_fields_k [ context_fields ]
        context_validated
        (Cps_builder.prim projection_sp C.PSndPair
           [ v projection_sp context_pair ] context_fields_k)
    in
    let context_tag_body =
      Cps_builder.letcont projection_sp context_tag_equal_k [ context_tag_equal ]
        (Cps_builder.if_ projection_sp (v projection_sp context_tag_equal)
           context_fields_body (Cps_builder.error projection_sp reject))
        (Cps_builder.prim projection_sp C.PEq
           [ v projection_sp context_tag; i projection_sp P.ScriptContext.constr_tag ]
           context_tag_equal_k)
    in
    let context_pair_body =
      Cps_builder.letcont projection_sp context_tag_k [ context_tag ]
        context_tag_body
        (Cps_builder.prim projection_sp C.PFstPair
           [ v projection_sp context_pair ] context_tag_k)
    in
    let body =
      Cps_builder.letcont projection_sp context_unconstr_k [ context_pair ]
        context_pair_body
        (Cps_builder.prim projection_sp C.PUnConstrData
           [ v projection_sp context_var ] context_unconstr_k)
    in
    Ok
      { scope;
        body;
        evidence = b.local_evidence @ first_branch.evidence
                   @ second_branch.evidence;
        generated_names = b.local_generated @ first_branch.generated_names
                          @ second_branch.generated_names;
        owner = None;
        (* S-02: the direct dispatcher is a public Spending entry point; it
           guards at its own projection site. *)
        spending_guard =
          Some { guard_context_var = context_var;
                 guard_site = projection_site;
                 guard_reject = reject;
                 guard_purpose = Guard_spending;
                 map_generated_names = false };
        (* No branch carries a spent intent today (no dispatch route wraps
           [with_spent_ref_checked]); the first branch's rides along so a
           future one is not silently dropped by the join. *)
        spent_ref = first_branch.spent_ref;
        decoded_context = Some context_var }

let validate_authorized authorized =
  let rec loop seen = function
    | [] -> Ok ()
    | pkh :: rest ->
        if Bytes.length pkh = 0 then
          error ~code:"A4G-E-AUTHORIZED"
            "A4g authorized signer keys must not be empty"
        else if List.exists (Bytes.equal pkh) seen then
          error ~code:"A4G-E-DUPLICATE-AUTHORIZED"
            "A4g authorized signer keys must be distinct"
        else loop (pkh :: seen) rest
  in
  if authorized = [] then
    error ~code:"A4G-E-AUTHORIZED"
      "A4g authorized signer axis must not be empty"
  else loop [] authorized

(* Construct the compile-time authorized axis as [List Data].  Keeping it as a
   runtime list lets one recursive membership/count body serve every key; the
   emitted program therefore grows linearly with M instead of duplicating the
   downstream continuation for every true/false membership branch. *)
type authorized_data_list_names =
  | Authorized_data_nil of {
      authorized_nil_k : string;
      authorized_nil : string;
    }
  | Authorized_data_cons of {
      authorized_tail_k : string;
      authorized_tail : string;
      authorized_data_k : string;
      authorized_data : string;
      authorized_cons_k : string;
      authorized_cons : string;
      authorized_rest : authorized_data_list_names;
    }

let rec allocate_authorized_data_list_names b site authorized ~index =
  match authorized with
  | [] ->
      let* authorized_nil_k = fresh b ~role:"authorized_nil_k" ~index site in
      let* authorized_nil = fresh b ~role:"authorized_nil" ~index site in
      Ok (Authorized_data_nil { authorized_nil_k; authorized_nil })
  | _ :: rest ->
      let* authorized_tail_k =
        fresh b ~role:"authorized_tail_k" ~index site
      in
      let* authorized_tail = fresh b ~role:"authorized_tail" ~index site in
      let* authorized_data_k =
        fresh b ~role:"authorized_data_k" ~index site
      in
      let* authorized_data =
        fresh b ~role:"authorized_data" ~index site
      in
      let* authorized_cons_k =
        fresh b ~role:"authorized_cons_k" ~index site
      in
      let* authorized_cons =
        fresh b ~role:"authorized_cons" ~index site
      in
      let* authorized_rest =
        allocate_authorized_data_list_names b site rest ~index:(index + 1)
      in
      Ok
        (Authorized_data_cons
           { authorized_tail_k; authorized_tail; authorized_data_k;
             authorized_data; authorized_cons_k; authorized_cons;
             authorized_rest })

let rec authorized_data_list ~sp authorized ~k names =
  match (authorized, names) with
  | [], Authorized_data_nil { authorized_nil_k; authorized_nil } ->
      Ok
        (Cps_builder.letcont sp authorized_nil_k [ authorized_nil ]
           (Cps_builder.cont_app sp k [ v sp authorized_nil ])
           (Cps_builder.prim sp C.PMkNilData [ Cps_builder.unit sp ]
              authorized_nil_k))
  | pkh :: rest,
    Authorized_data_cons
      { authorized_tail_k; authorized_tail; authorized_data_k;
        authorized_data; authorized_cons_k; authorized_cons; authorized_rest }
    ->
      let* rest_term =
        authorized_data_list ~sp rest ~k:authorized_tail_k authorized_rest
      in
      Ok
        (Cps_builder.letcont sp authorized_tail_k [ authorized_tail ]
           (Cps_builder.letcont sp authorized_data_k [ authorized_data ]
              (Cps_builder.letcont sp authorized_cons_k [ authorized_cons ]
                 (Cps_builder.cont_app sp k [ v sp authorized_cons ])
                 (Cps_builder.prim sp C.PMkCons
                    [ v sp authorized_data; v sp authorized_tail ]
                    authorized_cons_k))
              (Cps_builder.prim sp C.PBData [ bytes sp pkh ]
                 authorized_data_k))
           rest_term)
  | _ ->
      error ~code:"A4G-E-AUTHORIZED"
        "A4g authorized axis names do not match authorized keys"

type bounded_authorized_signer_count_core_names = {
  signatories : string;
  threshold_k : string;
  final_count : string;
  threshold_result_k : string;
  threshold_result : string;
  auth_loop : string;
  auth_self : string;
  auth_xs : string;
  count : string;
  auth_null_k : string;
  auth_nil : string;
  auth_head_k : string;
  auth_head_data : string;
  needle_k : string;
  needle : string;
  found_k : string;
  found : string;
  add_k : string;
  incremented : string;
  next_count_k : string;
  next_count : string;
  auth_tail_k : string;
  auth_tail : string;
  member_loop : string;
  member_self : string;
  member_xs : string;
  member_null_k : string;
  member_nil : string;
  member_head_k : string;
  member_head_data : string;
  actual_k : string;
  actual : string;
  equal_k : string;
  equal : string;
  member_tail_k : string;
  member_tail : string;
  authorized_ready_k : string;
  authorized_list : string;
  authorized_axis : authorized_data_list_names;
  validate_loop : string;
  validate_self : string;
  validate_xs : string;
  validate_null_k : string;
  validate_nil : string;
  validate_head_k : string;
  validate_head : string;
  validate_bytes_k : string;
  validate_bytes : string;
  validate_equal_k : string;
  validate_equal : string;
  validate_tail_k : string;
  validate_tail : string;
  validate_counter : remaining_counter_names option;
  sig_list_k : string;
}

type bounded_authorized_signer_count_core_terms = {
  validation : C.term;
  threshold_body : C.term;
}

(* D2 (lane 99 r12): the per-signatory element kind probes (member and
   validate walks) are threaded through [~d2_checks]: at default/O3 the
   raw unBData steps stand, at -O0/-O1/-O2 a non-bytes element rejects by
   name. [b] allocates the probe binders (untouched when [d2_checks] is
   false); the two [_d2] callers pass it through. *)
let bounded_authorized_signer_count_at_least_core b ~loop_sp ~member_sp
    ~sum_sp ~threshold_sp ~overflow_sp ~authorized ~threshold_term ~bound
    ~reject ~overflow_reject ~success:(success : fragment) ~signatories_data
    ~d2_checks
    (names : bounded_authorized_signer_count_core_names) :
    (bounded_authorized_signer_count_core_terms, error) result =
  let signatories = names.signatories in
  let threshold_k = names.threshold_k in
  let final_count = names.final_count in
  let threshold_result_k = names.threshold_result_k in
  let threshold_result = names.threshold_result in
  let auth_loop = names.auth_loop in
  let auth_self = names.auth_self in
  let auth_xs = names.auth_xs in
  let count = names.count in
  let auth_null_k = names.auth_null_k in
  let auth_nil = names.auth_nil in
  let auth_head_k = names.auth_head_k in
  let auth_head_data = names.auth_head_data in
  let needle_k = names.needle_k in
  let needle = names.needle in
  let found_k = names.found_k in
  let found = names.found in
  let add_k = names.add_k in
  let incremented = names.incremented in
  let next_count_k = names.next_count_k in
  let next_count = names.next_count in
  let auth_tail_k = names.auth_tail_k in
  let auth_tail = names.auth_tail in
  let member_loop = names.member_loop in
  let member_self = names.member_self in
  let member_xs = names.member_xs in
  let member_null_k = names.member_null_k in
  let member_nil = names.member_nil in
  let member_head_k = names.member_head_k in
  let member_head_data = names.member_head_data in
  let actual_k = names.actual_k in
  let actual = names.actual in
  let equal_k = names.equal_k in
  let equal = names.equal in
  let member_tail_k = names.member_tail_k in
  let member_tail = names.member_tail in
  let authorized_ready_k = names.authorized_ready_k in
  let authorized_list = names.authorized_list in
  let validate_loop = names.validate_loop in
  let validate_self = names.validate_self in
  let validate_xs = names.validate_xs in
  let validate_null_k = names.validate_null_k in
  let validate_nil = names.validate_nil in
  let validate_head_k = names.validate_head_k in
  let validate_head = names.validate_head in
  let validate_bytes_k = names.validate_bytes_k in
  let validate_bytes = names.validate_bytes in
  let validate_equal_k = names.validate_equal_k in
  let validate_equal = names.validate_equal in
  let validate_tail_k = names.validate_tail_k in
  let validate_tail = names.validate_tail in
  let validate_counter = names.validate_counter in
  let sig_list_k = names.sig_list_k in
  (* Final threshold. *)
  let threshold_body =
    Cps_builder.letcont threshold_sp threshold_result_k [ threshold_result ]
      (Cps_builder.if_ threshold_sp (v threshold_sp threshold_result)
         success.body (Cps_builder.error threshold_sp reject))
      (Cps_builder.prim threshold_sp C.PLte
         [ threshold_term; v threshold_sp final_count ]
         threshold_result_k)
  in
  (* One recursive walk over the authorized axis.  Its inner walk asks
     whether the current authorized key occurs anywhere in the live signer
     list and contributes exactly zero or one to the accumulator. *)
  let member_decode =
    Cps_builder.letcont member_sp actual_k [ actual ]
      (Cps_builder.letcont member_sp equal_k [ equal ]
         (Cps_builder.if_ member_sp (v member_sp equal)
            (Cps_builder.cont_app member_sp found_k
               [ Cps_builder.bool member_sp true ])
            (Cps_builder.letcont member_sp member_tail_k [ member_tail ]
               (C.TApp
                  (C.TVar member_self,
                   [ v member_sp member_tail ]))
               (Cps_builder.prim member_sp C.PTailList
                  [ v member_sp member_xs ] member_tail_k)))
         (Cps_builder.prim member_sp C.PEqualsByteString
            [ v member_sp needle; v member_sp actual ] equal_k))
      (Cps_builder.prim member_sp C.PUnBData
         [ v member_sp member_head_data ] actual_k)
  in
  (* D2: kind-probe the member element before its unBData. *)
  let* member_checked =
    if d2_checks then
      d2_kind_probe b member_sp ~label:"signatory_member"
        ~value:member_head_data ~want:4 ~reject member_decode
    else Ok member_decode
  in
  let member_walk =
    Cps_builder.letcont member_sp member_null_k [ member_nil ]
      (Cps_builder.if_ member_sp (v member_sp member_nil)
         (Cps_builder.cont_app member_sp found_k
            [ Cps_builder.bool member_sp false ])
         (Cps_builder.letcont member_sp member_head_k [ member_head_data ]
            member_checked
            (Cps_builder.prim member_sp C.PHeadList
               [ v member_sp member_xs ] member_head_k)))
      (Cps_builder.prim member_sp C.PNullList
         [ v member_sp member_xs ] member_null_k)
  in
  let member_fix =
    C.TApp
      (C.TValue (C.VBuiltin "fix"),
       [ C.TApp
           (C.TValue (C.VBuiltin "lambda"),
            [ C.TVar member_self;
              C.TApp
                (C.TValue (C.VBuiltin "lambda"),
                 [ C.TVar member_xs; member_walk ]) ]) ])
  in
  let advance_authorized =
    Cps_builder.letcont loop_sp auth_tail_k [ auth_tail ]
      (C.TApp
         (C.TVar auth_self,
          [ v loop_sp auth_tail; v sum_sp next_count ]))
      (Cps_builder.prim loop_sp C.PTailList
         [ v loop_sp auth_xs ] auth_tail_k)
  in
  let membership_result =
    Cps_builder.letcont sum_sp next_count_k [ next_count ]
      advance_authorized
      (Cps_builder.if_ sum_sp (v sum_sp found)
         (Cps_builder.letcont sum_sp add_k [ incremented ]
            (Cps_builder.cont_app sum_sp next_count_k
               [ v sum_sp incremented ])
            (Cps_builder.prim sum_sp C.PAdd
               [ v sum_sp count; i sum_sp 1 ] add_k))
         (Cps_builder.cont_app sum_sp next_count_k [ v sum_sp count ]))
  in
  let auth_walk =
    Cps_builder.letcont loop_sp auth_null_k [ auth_nil ]
      (Cps_builder.if_ loop_sp (v loop_sp auth_nil)
         (Cps_builder.cont_app threshold_sp threshold_k [ v sum_sp count ])
         (Cps_builder.letcont loop_sp auth_head_k [ auth_head_data ]
            (Cps_builder.letcont member_sp needle_k [ needle ]
               (Cps_builder.letcont member_sp found_k [ found ]
                  membership_result
                  (Cps_builder.let_ member_sp member_loop member_fix
                     (C.TApp
                        (C.TVar member_loop,
                         [ v member_sp signatories ]))))
               (Cps_builder.prim member_sp C.PUnBData
                  [ v loop_sp auth_head_data ] needle_k))
            (Cps_builder.prim loop_sp C.PHeadList
               [ v loop_sp auth_xs ] auth_head_k)))
      (Cps_builder.prim loop_sp C.PNullList
         [ v loop_sp auth_xs ] auth_null_k)
  in
  let auth_fix =
    C.TApp
      (C.TValue (C.VBuiltin "fix"),
       [ C.TApp
           (C.TValue (C.VBuiltin "lambda"),
            [ C.TVar auth_self;
              C.TApp
                (C.TValue (C.VBuiltin "lambda"),
                 [ C.TVar auth_xs;
                   C.TApp
                     (C.TValue (C.VBuiltin "lambda"),
                      [ C.TVar count; auth_walk ]) ]) ]) ])
  in
  let* authorized_list_term =
    authorized_data_list ~sp:loop_sp authorized ~k:authorized_ready_k
      names.authorized_axis
  in
  let start_authorized =
    Cps_builder.letcont loop_sp authorized_ready_k [ authorized_list ]
      (Cps_builder.let_ loop_sp auth_loop auth_fix
         (C.TApp
            (C.TVar auth_loop,
             [ v loop_sp authorized_list; i sum_sp 0 ])))
      authorized_list_term
  in
  (* Validate the complete live signer list before evaluating any authorized
     membership. Duplicate runtime signers remain valid but cannot increase
     the authorized-axis count more than once. When MAX is omitted the walk
     continues until the list is null. *)
  let remaining_name =
    match validate_counter with None -> None | Some r -> Some r.remaining
  in
  let advance_validated =
    list_walk_advance ~sp:loop_sp ~self:validate_self ~xs:validate_xs
      ~tail_k:validate_tail_k ~tail:validate_tail ~next_args:[]
      validate_counter
  in
  (* [PUnBData] is an intentional full-list validation, not dead
     projection.  Feed the decoded bytes into a control dependency so the
     UPLC dead-binding pass cannot erase a possibly-failing decode after an
     earlier authorized signer has already satisfied membership. *)
  let validate_decoded =
    Cps_builder.letcont member_sp validate_equal_k [ validate_equal ]
      (Cps_builder.if_ member_sp (v member_sp validate_equal)
         advance_validated (Cps_builder.error member_sp reject))
      (Cps_builder.prim member_sp C.PEqualsByteString
         [ v member_sp validate_bytes; v member_sp validate_bytes ]
         validate_equal_k)
  in
  let validate_decode =
    Cps_builder.letcont member_sp validate_bytes_k [ validate_bytes ]
      validate_decoded
      (Cps_builder.prim member_sp C.PUnBData
         [ v loop_sp validate_head ] validate_bytes_k)
  in
  (* D2: kind-probe the validated element before its unBData. *)
  let* validate_checked =
    if d2_checks then
      d2_kind_probe b member_sp ~label:"signatory_validate"
        ~value:validate_head ~want:4 ~reject validate_decode
    else Ok validate_decode
  in
  let decode_head =
    Cps_builder.letcont loop_sp validate_head_k [ validate_head ]
      validate_checked
      (Cps_builder.prim loop_sp C.PHeadList
         [ v loop_sp validate_xs ] validate_head_k)
  in
  let overflow_term = Cps_builder.error overflow_sp overflow_reject in
  let validate_walk =
    list_walk_null ~sp:loop_sp ~xs:validate_xs ~null_k:validate_null_k
      ~is_nil:validate_nil ~on_null:start_authorized ~on_element:decode_head
      ~reject_term:overflow_term validate_counter
  in
  let validate_fix =
    fix_list_walk ~self:validate_self ~xs:validate_xs ?remaining:remaining_name
      validate_walk
  in
  Ok
    { validation =
        Cps_builder.letcont loop_sp sig_list_k [ signatories ]
          (Cps_builder.let_ loop_sp validate_loop validate_fix
             (start_list_walk ~sp:loop_sp ~loop:validate_loop
                ~xs_term:(v loop_sp signatories) [] bound))
          (Cps_builder.prim loop_sp C.PUnListData
             [ v loop_sp signatories_data ] sig_list_k);
      threshold_body }

let[@warning "-16"] bounded_authorized_signer_count_at_least_d2 ~scope ~context_var
    ~authorized ~threshold ?max_signatories ~d2_checks ~loop_site
    ~membership_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_message "overflow" overflow_reject in
  let* () = validate_scope scope in
  let* () = validate_authorized authorized in
  let* bound =
    validate_optional_max ~code:"A4G-E-MAX-SIGNATORIES"
      ~label:"max_signatories" ~minimum:0 max_signatories
  in
  if threshold < 0 || threshold > List.length authorized then
    error ~code:"A4G-E-THRESHOLD"
      "A4g signer threshold must be between 0 and the authorized cardinality"
  else
    let* b =
      builder ~scope ~context_var ~success
        [ loop_site; membership_site; sum_site; threshold_site; overflow_site ]
    in
    let loop_sp = span loop_site in
    let member_sp = span membership_site in
    let sum_sp = span sum_site in
    let threshold_sp = span threshold_site in
    let overflow_sp = span overflow_site in
    let* signatories = fresh b ~role:"signers_list" ~index:0 loop_site in
    let* threshold_k =
      fresh b ~role:"authorized_threshold_k" ~index:0 threshold_site
    in
    let* final_count =
      fresh b ~role:"authorized_final_count" ~index:0 threshold_site
    in
    let* threshold_result_k =
      fresh b ~role:"authorized_threshold_result_k" ~index:0 threshold_site
    in
    let* threshold_result =
      fresh b ~role:"authorized_threshold_result" ~index:0 threshold_site
    in
    let* auth_loop = fresh b ~role:"authorized_loop" ~index:0 loop_site in
    let* auth_self =
      fresh b ~role:"authorized_loop_self" ~index:0 loop_site
    in
    let* auth_xs = fresh b ~role:"authorized_loop_xs" ~index:0 loop_site in
    let* count = fresh b ~role:"authorized_loop_count" ~index:0 sum_site in
    let* auth_null_k =
      fresh b ~role:"authorized_null_k" ~index:0 loop_site
    in
    let* auth_nil =
      fresh b ~role:"authorized_is_nil" ~index:0 loop_site
    in
    let* auth_head_k =
      fresh b ~role:"authorized_head_k" ~index:0 loop_site
    in
    let* auth_head_data =
      fresh b ~role:"authorized_head_data" ~index:0 loop_site
    in
    let* needle_k =
      fresh b ~role:"authorized_unb_k" ~index:0 membership_site
    in
    let* needle = fresh b ~role:"authorized_key" ~index:0 membership_site in
    let* found_k =
      fresh b ~role:"membership_found_k" ~index:0 membership_site
    in
    let* found = fresh b ~role:"membership_found" ~index:0 membership_site in
    let* add_k =
      fresh b ~role:"authorized_sum_add_k" ~index:0 sum_site
    in
    let* incremented =
      fresh b ~role:"authorized_sum_incremented" ~index:0 sum_site
    in
    let* next_count_k =
      fresh b ~role:"authorized_sum_next_k" ~index:0 sum_site
    in
    let* next_count =
      fresh b ~role:"authorized_sum_next" ~index:0 sum_site
    in
    let* auth_tail_k =
      fresh b ~role:"authorized_tail_runtime_k" ~index:0 loop_site
    in
    let* auth_tail =
      fresh b ~role:"authorized_tail_runtime" ~index:0 loop_site
    in
    let* member_loop =
      fresh b ~role:"membership_loop" ~index:0 membership_site
    in
    let* member_self =
      fresh b ~role:"membership_loop_self" ~index:0 membership_site
    in
    let* member_xs =
      fresh b ~role:"membership_loop_xs" ~index:0 membership_site
    in
    let* member_null_k =
      fresh b ~role:"membership_null_k" ~index:0 membership_site
    in
    let* member_nil =
      fresh b ~role:"membership_is_nil" ~index:0 membership_site
    in
    let* member_head_k =
      fresh b ~role:"membership_head_k" ~index:0 membership_site
    in
    let* member_head_data =
      fresh b ~role:"membership_head_data" ~index:0 membership_site
    in
    let* actual_k =
      fresh b ~role:"membership_unb_k" ~index:0 membership_site
    in
    let* actual =
      fresh b ~role:"membership_actual" ~index:0 membership_site
    in
    let* equal_k =
      fresh b ~role:"membership_equals_k" ~index:0 membership_site
    in
    let* equal =
      fresh b ~role:"membership_equal" ~index:0 membership_site
    in
    let* member_tail_k =
      fresh b ~role:"membership_tail_k" ~index:0 membership_site
    in
    let* member_tail =
      fresh b ~role:"membership_tail" ~index:0 membership_site
    in
    let* authorized_ready_k =
      fresh b ~role:"authorized_ready_k" ~index:0 loop_site
    in
    let* authorized_list =
      fresh b ~role:"authorized_list" ~index:0 loop_site
    in
    let* authorized_axis =
      allocate_authorized_data_list_names b loop_site authorized ~index:0
    in
    let* validate_loop =
      fresh b ~role:"signer_validate_loop" ~index:0 loop_site
    in
    let* validate_self =
      fresh b ~role:"signer_validate_self" ~index:0 loop_site
    in
    let* validate_xs =
      fresh b ~role:"signer_validate_xs" ~index:0 loop_site
    in
    let* remaining_opt =
      match bound with
      | Walk_unbounded -> Ok None
      | Walk_at_most _ ->
          let* remaining =
            fresh b ~role:"signer_validate_remaining" ~index:0 loop_site
          in
          Ok (Some remaining)
    in
    let* validate_null_k =
      fresh b ~role:"signer_validate_null_k" ~index:0 loop_site
    in
    let* validate_nil =
      fresh b ~role:"signer_validate_is_nil" ~index:0 loop_site
    in
    let* overflow_opt =
      match bound with
      | Walk_unbounded -> Ok None
      | Walk_at_most _ ->
          let* bound_k =
            fresh b ~role:"signer_overflow_bound_k" ~index:0 overflow_site
          in
          let* over_bound =
            fresh b ~role:"signer_overflow_bound" ~index:0 overflow_site
          in
          Ok (Some (bound_k, over_bound))
    in
    let* validate_head_k =
      fresh b ~role:"signer_validate_head_k" ~index:0 loop_site
    in
    let* validate_head =
      fresh b ~role:"signer_validate_head" ~index:0 loop_site
    in
    let* validate_bytes_k =
      fresh b ~role:"signer_validate_unb_k" ~index:0 membership_site
    in
    let* validate_bytes =
      fresh b ~role:"signer_validate_bytes" ~index:0 membership_site
    in
    let* validate_equal_k =
      fresh b ~role:"signer_validate_equals_k" ~index:0 membership_site
    in
    let* validate_equal =
      fresh b ~role:"signer_validate_equals" ~index:0 membership_site
    in
    let* validate_tail_k =
      fresh b ~role:"signer_validate_tail_k" ~index:0 loop_site
    in
    let* validate_tail =
      fresh b ~role:"signer_validate_tail" ~index:0 loop_site
    in
    let* decrement_opt =
      match bound with
      | Walk_unbounded -> Ok None
      | Walk_at_most _ ->
          let* decrement_k =
            fresh b ~role:"signer_validate_decrement_k" ~index:0 loop_site
          in
          let* remaining2 =
            fresh b ~role:"signer_validate_remaining2" ~index:0 loop_site
          in
          Ok (Some (decrement_k, remaining2))
    in
    let validate_counter =
      match remaining_opt, overflow_opt, decrement_opt with
      | None, None, None -> None
      | ( Some remaining,
          Some (bound_k, over_bound),
          Some (decrement_k, remaining2) ) ->
          Some { remaining; remaining2; decrement_k; bound_k; over_bound }
      | _ -> None
    in
    let* sig_data_k =
      fresh b ~role:"signers_data_k" ~index:0 loop_site
    in
    let* sig_data = fresh b ~role:"signers_data" ~index:0 loop_site in
    let* sig_list_k =
      fresh b ~role:"signers_list_k" ~index:0 loop_site
    in
    let* cn = context_names b loop_site in
    let names =
      { signatories; threshold_k; final_count; threshold_result_k;
        threshold_result; auth_loop; auth_self; auth_xs; count; auth_null_k;
        auth_nil; auth_head_k; auth_head_data; needle_k; needle; found_k;
        found; add_k; incremented; next_count_k; next_count; auth_tail_k;
        auth_tail; member_loop; member_self; member_xs; member_null_k;
        member_nil; member_head_k; member_head_data; actual_k; actual; equal_k;
        equal; member_tail_k; member_tail; authorized_ready_k; authorized_list;
        authorized_axis; validate_loop; validate_self; validate_xs;
        validate_null_k; validate_nil; validate_head_k;
        validate_head; validate_bytes_k; validate_bytes; validate_equal_k;
        validate_equal; validate_tail_k; validate_tail; validate_counter;
        sig_list_k }
    in
    let* core_terms =
      bounded_authorized_signer_count_at_least_core b ~loop_sp ~member_sp
        ~sum_sp ~threshold_sp ~overflow_sp ~authorized
        ~threshold_term:(i threshold_sp threshold)
        ~bound ~reject ~overflow_reject ~success
        ~signatories_data:sig_data ~d2_checks names
    in
    (* The signatories field is read during the single TxInfo validation
       descent (like {!signer_present}), not re-descended afterwards: the
       baseline validated every TxInfo field and then walked the first
       {!P.TxInfo.signatories} fields a second time to reach it. Every
       constructor tag and arity test still runs, in the same order. *)
    let txinfo_validation ~from_var ~body =
      validate_exact_list_with_field b loop_site ~from_var
        ~expected:(P.TxInfo.treasury_donation + 1)
        ~field_index:P.TxInfo.signatories ~field_k:sig_data_k
        ~field_var:sig_data ~reject ~d2_checks ~body
    in
    let core =
      Cps_builder.letcont threshold_sp threshold_k [ final_count ]
        core_terms.threshold_body core_terms.validation
    in
    (* D2: kind-probe the signatories before the count unListData. *)
    let* core_checked =
      if d2_checks then
        d2_kind_probe b (span loop_site) ~label:"signatories" ~value:sig_data
          ~want:2 ~reject:reject core
      else Ok core
    in
    let* body =
      wrap_context b loop_site cn ~d2_checks ~reject
        ~txinfo_validation:(Some txinfo_validation) ~body:core_checked
    in
    Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = loop_site;
           guard_reject = reject; guard_purpose = Guard_spending;
           map_generated_names = false })

let[@warning "-16"] bounded_authorized_signer_count_at_least ~scope ~context_var
    ~authorized ~threshold ?max_signatories ~loop_site ~membership_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject ~success =
  bounded_authorized_signer_count_at_least_d2 ~scope ~context_var
    ~authorized ~threshold ?max_signatories ~d2_checks:false ~loop_site
    ~membership_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~success

let[@warning "-16"] bounded_authorized_signer_count_at_least_in_context_d2 ~context
    ~authorized ~threshold ?max_signatories ~d2_checks ~loop_site
    ~membership_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_message "overflow" overflow_reject in
  let* () = validate_authorized authorized in
  let* bound =
    validate_optional_z_max ~code:"A4G-E-MAX-SIGNATORIES"
      ~label:"max_signatories" ~minimum:0 max_signatories
  in
  if threshold < 0 || threshold > List.length authorized then
    error ~code:"A4G-E-THRESHOLD"
      "A4g signer threshold must be between 0 and the authorized cardinality"
  else
    let* b =
      in_context_builder context ~success
        [ loop_site; membership_site; sum_site; threshold_site; overflow_site ]
    in
    let loop_sp = span loop_site in
    let member_sp = span membership_site in
    let sum_sp = span sum_site in
    let threshold_sp = span threshold_site in
    let overflow_sp = span overflow_site in
    let* signatories = fresh b ~role:"signers_list" ~index:0 loop_site in
    let* threshold_k = fresh b ~role:"authorized_threshold_k" ~index:0 threshold_site in
    let* final_count = fresh b ~role:"authorized_final_count" ~index:0 threshold_site in
    let* threshold_result_k = fresh b ~role:"authorized_threshold_result_k" ~index:0 threshold_site in
    let* threshold_result = fresh b ~role:"authorized_threshold_result" ~index:0 threshold_site in
    let* auth_loop = fresh b ~role:"authorized_loop" ~index:0 loop_site in
    let* auth_self = fresh b ~role:"authorized_loop_self" ~index:0 loop_site in
    let* auth_xs = fresh b ~role:"authorized_loop_xs" ~index:0 loop_site in
    let* count = fresh b ~role:"authorized_loop_count" ~index:0 sum_site in
    let* auth_null_k = fresh b ~role:"authorized_null_k" ~index:0 loop_site in
    let* auth_nil = fresh b ~role:"authorized_is_nil" ~index:0 loop_site in
    let* auth_head_k = fresh b ~role:"authorized_head_k" ~index:0 loop_site in
    let* auth_head_data = fresh b ~role:"authorized_head_data" ~index:0 loop_site in
    let* needle_k = fresh b ~role:"authorized_unb_k" ~index:0 membership_site in
    let* needle = fresh b ~role:"authorized_key" ~index:0 membership_site in
    let* found_k = fresh b ~role:"membership_found_k" ~index:0 membership_site in
    let* found = fresh b ~role:"membership_found" ~index:0 membership_site in
    let* add_k = fresh b ~role:"authorized_sum_add_k" ~index:0 sum_site in
    let* incremented = fresh b ~role:"authorized_sum_incremented" ~index:0 sum_site in
    let* next_count_k = fresh b ~role:"authorized_sum_next_k" ~index:0 sum_site in
    let* next_count = fresh b ~role:"authorized_sum_next" ~index:0 sum_site in
    let* auth_tail_k = fresh b ~role:"authorized_tail_runtime_k" ~index:0 loop_site in
    let* auth_tail = fresh b ~role:"authorized_tail_runtime" ~index:0 loop_site in
    let* member_loop = fresh b ~role:"membership_loop" ~index:0 membership_site in
    let* member_self = fresh b ~role:"membership_loop_self" ~index:0 membership_site in
    let* member_xs = fresh b ~role:"membership_loop_xs" ~index:0 membership_site in
    let* member_null_k = fresh b ~role:"membership_null_k" ~index:0 membership_site in
    let* member_nil = fresh b ~role:"membership_is_nil" ~index:0 membership_site in
    let* member_head_k = fresh b ~role:"membership_head_k" ~index:0 membership_site in
    let* member_head_data = fresh b ~role:"membership_head_data" ~index:0 membership_site in
    let* actual_k = fresh b ~role:"membership_unb_k" ~index:0 membership_site in
    let* actual = fresh b ~role:"membership_actual" ~index:0 membership_site in
    let* equal_k = fresh b ~role:"membership_equals_k" ~index:0 membership_site in
    let* equal = fresh b ~role:"membership_equal" ~index:0 membership_site in
    let* member_tail_k = fresh b ~role:"membership_tail_k" ~index:0 membership_site in
    let* member_tail = fresh b ~role:"membership_tail" ~index:0 membership_site in
    let* authorized_ready_k = fresh b ~role:"authorized_ready_k" ~index:0 loop_site in
    let* authorized_list = fresh b ~role:"authorized_list" ~index:0 loop_site in
    let* authorized_axis =
      allocate_authorized_data_list_names b loop_site authorized ~index:0
    in
    let* validate_loop = fresh b ~role:"signer_validate_loop" ~index:0 loop_site in
    let* validate_self = fresh b ~role:"signer_validate_self" ~index:0 loop_site in
    let* validate_xs = fresh b ~role:"signer_validate_xs" ~index:0 loop_site in
    let* remaining_opt =
      match bound with
      | Walk_unbounded -> Ok None
      | Walk_at_most _ ->
          let* remaining =
            fresh b ~role:"signer_validate_remaining" ~index:0 loop_site
          in
          Ok (Some remaining)
    in
    let* validate_null_k = fresh b ~role:"signer_validate_null_k" ~index:0 loop_site in
    let* validate_nil = fresh b ~role:"signer_validate_is_nil" ~index:0 loop_site in
    let* overflow_opt =
      match bound with
      | Walk_unbounded -> Ok None
      | Walk_at_most _ ->
          let* bound_k =
            fresh b ~role:"signer_overflow_bound_k" ~index:0 overflow_site
          in
          let* over_bound =
            fresh b ~role:"signer_overflow_bound" ~index:0 overflow_site
          in
          Ok (Some (bound_k, over_bound))
    in
    let* validate_head_k = fresh b ~role:"signer_validate_head_k" ~index:0 loop_site in
    let* validate_head = fresh b ~role:"signer_validate_head" ~index:0 loop_site in
    let* validate_bytes_k = fresh b ~role:"signer_validate_unb_k" ~index:0 membership_site in
    let* validate_bytes = fresh b ~role:"signer_validate_bytes" ~index:0 membership_site in
    let* validate_equal_k = fresh b ~role:"signer_validate_equals_k" ~index:0 membership_site in
    let* validate_equal = fresh b ~role:"signer_validate_equals" ~index:0 membership_site in
    let* validate_tail_k = fresh b ~role:"signer_validate_tail_k" ~index:0 loop_site in
    let* validate_tail = fresh b ~role:"signer_validate_tail" ~index:0 loop_site in
    let* decrement_opt =
      match bound with
      | Walk_unbounded -> Ok None
      | Walk_at_most _ ->
          let* decrement_k =
            fresh b ~role:"signer_validate_decrement_k" ~index:0 loop_site
          in
          let* remaining2 =
            fresh b ~role:"signer_validate_remaining2" ~index:0 loop_site
          in
          Ok (Some (decrement_k, remaining2))
    in
    let validate_counter =
      match remaining_opt, overflow_opt, decrement_opt with
      | None, None, None -> None
      | ( Some remaining,
          Some (bound_k, over_bound),
          Some (decrement_k, remaining2) ) ->
          Some { remaining; remaining2; decrement_k; bound_k; over_bound }
      | _ -> None
    in
    let* sig_list_k = fresh b ~role:"signers_list_k" ~index:0 loop_site in
    let names =
      { signatories; threshold_k; final_count; threshold_result_k;
        threshold_result; auth_loop; auth_self; auth_xs; count; auth_null_k;
        auth_nil; auth_head_k; auth_head_data; needle_k; needle; found_k;
        found; add_k; incremented; next_count_k; next_count; auth_tail_k;
        auth_tail; member_loop; member_self; member_xs; member_null_k;
        member_nil; member_head_k; member_head_data; actual_k; actual; equal_k;
        equal; member_tail_k; member_tail; authorized_ready_k; authorized_list;
        authorized_axis; validate_loop; validate_self; validate_xs;
        validate_null_k; validate_nil; validate_head_k;
        validate_head; validate_bytes_k; validate_bytes; validate_equal_k;
        validate_equal; validate_tail_k; validate_tail; validate_counter;
        sig_list_k }
    in
    let* core_terms =
      bounded_authorized_signer_count_at_least_core b
        ~loop_sp ~member_sp ~sum_sp ~threshold_sp ~overflow_sp ~authorized
        ~threshold_term:(i threshold_sp threshold)
        ~bound ~reject ~overflow_reject ~success
        ~signatories_data:context.raw_signatories ~d2_checks names
    in
    let body =
      Cps_builder.letcont threshold_sp threshold_k [ final_count ]
        core_terms.threshold_body core_terms.validation
    in
    (* D2: kind-probe the signatories before the count unListData. *)
    let* body_checked =
      if d2_checks then
        d2_kind_probe b loop_sp ~label:"signatories"
          ~value:context.raw_signatories ~want:2 ~reject:reject body
      else Ok body
    in
    Ok (finish ~owner:(Some context.owner) b body_checked)

let[@warning "-16"] bounded_authorized_signer_count_at_least_in_context ~context
    ~authorized ~threshold ?max_signatories ~loop_site ~membership_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject ~success =
  bounded_authorized_signer_count_at_least_in_context_d2 ~context
    ~authorized ~threshold ?max_signatories ~d2_checks:false ~loop_site
    ~membership_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~success

(* S-C gap01: a live CountUnique threshold must not be negative — a negative
   [threshold <= count] is trivially true and would accept with no authorized
   signer at all. The same runtime guard the paid-bound legs apply to their
   live minimum, hoisted before the count walk; a negative live threshold
   rejects with the leg's own reject message. *)
let threshold_nonnegative_guard b ~threshold_var ~site ~reject body =
  let sp = span site in
  let* nonnegative_k =
    fresh b ~role:"authorized_threshold_nonnegative_k" ~index:0 site
  in
  let* nonnegative =
    fresh b ~role:"authorized_threshold_nonnegative" ~index:0 site
  in
  Ok
    (Cps_builder.letcont sp nonnegative_k [ nonnegative ]
       (Cps_builder.if_ sp (v sp nonnegative) body
          (Cps_builder.error sp reject))
       (Cps_builder.prim sp C.PLte [ i sp 0; v sp threshold_var ]
          nonnegative_k))

(** S-C gap01 (R-P follow-up): {!bounded_authorized_signer_count_at_least}
    with the CountUnique threshold read from a bound variable holding a
    decoded integer (e.g. a redeemer field), instead of a compile-time
    constant. One compiled program now enforces whatever threshold the
    transaction supplies.

    There is no compile-time range to check, so the two live failure modes
    are handled at run time, fail closed: a negative live threshold rejects
    with [reject] (a negative [threshold <= count] would be trivially true
    and accept with no authorized signer present), and a live threshold above
    the authorized cardinality is simply never satisfied — the count can
    never exceed {!validate_authorized}'s distinct-key cardinality. *)
let[@warning "-16"] bounded_authorized_signer_count_at_least_bound_d2 ~scope
    ~context_var ~authorized ~threshold_var ?max_signatories
    ~d2_checks ~loop_site ~membership_site ~sum_site ~threshold_site
    ~overflow_site ~reject ~overflow_reject ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_message "overflow" overflow_reject in
  let* () = validate_scope scope in
  let* () = validate_context threshold_var in
  let* () = validate_authorized authorized in
  let* bound =
    validate_optional_max ~code:"A4G-E-MAX-SIGNATORIES"
      ~label:"max_signatories" ~minimum:0 max_signatories
  in
  let* b =
    builder ~scope ~context_var ~success
      [ loop_site; membership_site; sum_site; threshold_site; overflow_site ]
  in
  let loop_sp = span loop_site in
  let member_sp = span membership_site in
  let sum_sp = span sum_site in
  let threshold_sp = span threshold_site in
  let overflow_sp = span overflow_site in
  let* signatories = fresh b ~role:"signers_list" ~index:0 loop_site in
  let* threshold_k =
    fresh b ~role:"authorized_threshold_k" ~index:0 threshold_site
  in
  let* final_count =
    fresh b ~role:"authorized_final_count" ~index:0 threshold_site
  in
  let* threshold_result_k =
    fresh b ~role:"authorized_threshold_result_k" ~index:0 threshold_site
  in
  let* threshold_result =
    fresh b ~role:"authorized_threshold_result" ~index:0 threshold_site
  in
  let* auth_loop = fresh b ~role:"authorized_loop" ~index:0 loop_site in
  let* auth_self =
    fresh b ~role:"authorized_loop_self" ~index:0 loop_site
  in
  let* auth_xs = fresh b ~role:"authorized_loop_xs" ~index:0 loop_site in
  let* count = fresh b ~role:"authorized_loop_count" ~index:0 sum_site in
  let* auth_null_k =
    fresh b ~role:"authorized_null_k" ~index:0 loop_site
  in
  let* auth_nil =
    fresh b ~role:"authorized_is_nil" ~index:0 loop_site
  in
  let* auth_head_k =
    fresh b ~role:"authorized_head_k" ~index:0 loop_site
  in
  let* auth_head_data =
    fresh b ~role:"authorized_head_data" ~index:0 loop_site
  in
  let* needle_k =
    fresh b ~role:"authorized_unb_k" ~index:0 membership_site
  in
  let* needle = fresh b ~role:"authorized_key" ~index:0 membership_site in
  let* found_k =
    fresh b ~role:"membership_found_k" ~index:0 membership_site
  in
  let* found = fresh b ~role:"membership_found" ~index:0 membership_site in
  let* add_k =
    fresh b ~role:"authorized_sum_add_k" ~index:0 sum_site
  in
  let* incremented =
    fresh b ~role:"authorized_sum_incremented" ~index:0 sum_site
  in
  let* next_count_k =
    fresh b ~role:"authorized_sum_next_k" ~index:0 sum_site
  in
  let* next_count =
    fresh b ~role:"authorized_sum_next" ~index:0 sum_site
  in
  let* auth_tail_k =
    fresh b ~role:"authorized_tail_runtime_k" ~index:0 loop_site
  in
  let* auth_tail =
    fresh b ~role:"authorized_tail_runtime" ~index:0 loop_site
  in
  let* member_loop =
    fresh b ~role:"membership_loop" ~index:0 membership_site
  in
  let* member_self =
    fresh b ~role:"membership_loop_self" ~index:0 membership_site
  in
  let* member_xs =
    fresh b ~role:"membership_loop_xs" ~index:0 membership_site
  in
  let* member_null_k =
    fresh b ~role:"membership_null_k" ~index:0 membership_site
  in
  let* member_nil =
    fresh b ~role:"membership_is_nil" ~index:0 membership_site
  in
  let* member_head_k =
    fresh b ~role:"membership_head_k" ~index:0 membership_site
  in
  let* member_head_data =
    fresh b ~role:"membership_head_data" ~index:0 membership_site
  in
  let* actual_k =
    fresh b ~role:"membership_unb_k" ~index:0 membership_site
  in
  let* actual =
    fresh b ~role:"membership_actual" ~index:0 membership_site
  in
  let* equal_k =
    fresh b ~role:"membership_equals_k" ~index:0 membership_site
  in
  let* equal =
    fresh b ~role:"membership_equal" ~index:0 membership_site
  in
  let* member_tail_k =
    fresh b ~role:"membership_tail_k" ~index:0 membership_site
  in
  let* member_tail =
    fresh b ~role:"membership_tail" ~index:0 membership_site
  in
  let* authorized_ready_k =
    fresh b ~role:"authorized_ready_k" ~index:0 loop_site
  in
  let* authorized_list =
    fresh b ~role:"authorized_list" ~index:0 loop_site
  in
  let* authorized_axis =
    allocate_authorized_data_list_names b loop_site authorized ~index:0
  in
  let* validate_loop = fresh b ~role:"signer_validate_loop" ~index:0 loop_site in
  let* validate_self = fresh b ~role:"signer_validate_self" ~index:0 loop_site in
  let* validate_xs = fresh b ~role:"signer_validate_xs" ~index:0 loop_site in
  let* remaining_opt =
    match bound with
    | Walk_unbounded -> Ok None
    | Walk_at_most _ ->
        let* remaining =
          fresh b ~role:"signer_validate_remaining" ~index:0 loop_site
        in
        Ok (Some remaining)
  in
  let* validate_null_k = fresh b ~role:"signer_validate_null_k" ~index:0 loop_site in
  let* validate_nil = fresh b ~role:"signer_validate_is_nil" ~index:0 loop_site in
  let* overflow_opt =
    match bound with
    | Walk_unbounded -> Ok None
    | Walk_at_most _ ->
        let* bound_k =
          fresh b ~role:"signer_overflow_bound_k" ~index:0 overflow_site
        in
        let* over_bound =
          fresh b ~role:"signer_overflow_bound" ~index:0 overflow_site
        in
        Ok (Some (bound_k, over_bound))
  in
  let* validate_head_k = fresh b ~role:"signer_validate_head_k" ~index:0 loop_site in
  let* validate_head = fresh b ~role:"signer_validate_head" ~index:0 loop_site in
  let* validate_bytes_k = fresh b ~role:"signer_validate_unb_k" ~index:0 membership_site in
  let* validate_bytes = fresh b ~role:"signer_validate_bytes" ~index:0 membership_site in
  let* validate_equal_k = fresh b ~role:"signer_validate_equals_k" ~index:0 membership_site in
  let* validate_equal = fresh b ~role:"signer_validate_equals" ~index:0 membership_site in
  let* validate_tail_k = fresh b ~role:"signer_validate_tail_k" ~index:0 loop_site in
  let* validate_tail = fresh b ~role:"signer_validate_tail" ~index:0 loop_site in
  let* decrement_opt =
    match bound with
    | Walk_unbounded -> Ok None
    | Walk_at_most _ ->
        let* decrement_k =
          fresh b ~role:"signer_validate_decrement_k" ~index:0 loop_site
        in
        let* remaining2 =
          fresh b ~role:"signer_validate_remaining2" ~index:0 loop_site
        in
        Ok (Some (decrement_k, remaining2))
  in
  let validate_counter =
    match remaining_opt, overflow_opt, decrement_opt with
    | None, None, None -> None
    | ( Some remaining,
        Some (bound_k, over_bound),
        Some (decrement_k, remaining2) ) ->
        Some { remaining; remaining2; decrement_k; bound_k; over_bound }
    | _ -> None
  in
  let* at8_k = fresh b ~role:"signers_at8_k" ~index:0 loop_site in
  let* at8 = fresh b ~role:"signers_at8" ~index:0 loop_site in
  let* sig_data_k =
    fresh b ~role:"signers_data_k" ~index:0 loop_site
  in
  let* sig_data = fresh b ~role:"signers_data" ~index:0 loop_site in
  let* sig_list_k = fresh b ~role:"signers_list_k" ~index:0 loop_site in
  let* cn = context_names b loop_site in
  let* after_field =
    tails b loop_site ~from_var:cn.ti_fields ~n:P.TxInfo.signatories ~k:at8_k
  in
  let names =
    { signatories; threshold_k; final_count; threshold_result_k;
      threshold_result; auth_loop; auth_self; auth_xs; count; auth_null_k;
      auth_nil; auth_head_k; auth_head_data; needle_k; needle; found_k;
      found; add_k; incremented; next_count_k; next_count; auth_tail_k;
      auth_tail; member_loop; member_self; member_xs; member_null_k;
      member_nil; member_head_k; member_head_data; actual_k; actual; equal_k;
      equal; member_tail_k; member_tail; authorized_ready_k; authorized_list;
      authorized_axis; validate_loop; validate_self; validate_xs;
      validate_null_k; validate_nil; validate_head_k;
      validate_head; validate_bytes_k; validate_bytes; validate_equal_k;
      validate_equal; validate_tail_k; validate_tail; validate_counter;
      sig_list_k }
  in
  let* core_terms =
    bounded_authorized_signer_count_at_least_core b
      ~loop_sp ~member_sp ~sum_sp ~threshold_sp ~overflow_sp ~authorized
      ~threshold_term:(v threshold_sp threshold_var)
      ~bound ~reject ~overflow_reject ~success
      ~signatories_data:sig_data ~d2_checks names
  in
  let* guarded =
    threshold_nonnegative_guard b ~threshold_var ~site:threshold_site
      ~reject core_terms.validation
  in
  let projected_core =
    Cps_builder.letcont loop_sp at8_k [ at8 ]
      (Cps_builder.letcont loop_sp sig_data_k [ sig_data ] guarded
         (Cps_builder.prim loop_sp C.PHeadList
            [ v loop_sp at8 ] sig_data_k))
      after_field
  in
  let core =
    Cps_builder.letcont threshold_sp threshold_k [ final_count ]
      core_terms.threshold_body projected_core
  in
  (* D2: kind-probe the signatories before the count unListData. *)
  let* core_checked =
    if d2_checks then
      d2_kind_probe b loop_sp ~label:"signatories" ~value:sig_data ~want:2
        ~reject:reject core
    else Ok core
  in
  let* body =
    wrap_context b loop_site cn ~d2_checks ~reject ~txinfo_validation:None
      ~body:core_checked
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = loop_site;
           guard_reject = reject; guard_purpose = Guard_spending;
           map_generated_names = false })

let[@warning "-16"] bounded_authorized_signer_count_at_least_bound ~scope
    ~context_var ~authorized ~threshold_var ?max_signatories ~loop_site
    ~membership_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~success =
  bounded_authorized_signer_count_at_least_bound_d2 ~scope
    ~context_var ~authorized ~threshold_var ?max_signatories
    ~d2_checks:false ~loop_site ~membership_site ~sum_site ~threshold_site
    ~overflow_site ~reject ~overflow_reject ~success

let bounded_authorized_signer_count_at_least_bound_in_context_d2 ~context
    ~authorized ~threshold_var ?max_signatories ~loop_site
    ~membership_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~d2_checks ~success () =
  let* () = validate_message "reject" reject in
  let* () = validate_message "overflow" overflow_reject in
  let* () = validate_context threshold_var in
  let* () = validate_authorized authorized in
  let* bound =
    validate_optional_max ~code:"A4G-E-MAX-SIGNATORIES"
      ~label:"max_signatories" ~minimum:0 max_signatories
  in
  let* b =
    in_context_builder context ~success
      [ loop_site; membership_site; sum_site; threshold_site; overflow_site ]
  in
  let loop_sp = span loop_site in
  let member_sp = span membership_site in
  let sum_sp = span sum_site in
  let threshold_sp = span threshold_site in
  let overflow_sp = span overflow_site in
  let* signatories = fresh b ~role:"signers_list" ~index:0 loop_site in
  let* threshold_k = fresh b ~role:"authorized_threshold_k" ~index:0 threshold_site in
  let* final_count = fresh b ~role:"authorized_final_count" ~index:0 threshold_site in
  let* threshold_result_k = fresh b ~role:"authorized_threshold_result_k" ~index:0 threshold_site in
  let* threshold_result = fresh b ~role:"authorized_threshold_result" ~index:0 threshold_site in
  let* auth_loop = fresh b ~role:"authorized_loop" ~index:0 loop_site in
  let* auth_self = fresh b ~role:"authorized_loop_self" ~index:0 loop_site in
  let* auth_xs = fresh b ~role:"authorized_loop_xs" ~index:0 loop_site in
  let* count = fresh b ~role:"authorized_loop_count" ~index:0 sum_site in
  let* auth_null_k = fresh b ~role:"authorized_null_k" ~index:0 loop_site in
  let* auth_nil = fresh b ~role:"authorized_is_nil" ~index:0 loop_site in
  let* auth_head_k = fresh b ~role:"authorized_head_k" ~index:0 loop_site in
  let* auth_head_data = fresh b ~role:"authorized_head_data" ~index:0 loop_site in
  let* needle_k = fresh b ~role:"authorized_unb_k" ~index:0 membership_site in
  let* needle = fresh b ~role:"authorized_key" ~index:0 membership_site in
  let* found_k = fresh b ~role:"membership_found_k" ~index:0 membership_site in
  let* found = fresh b ~role:"membership_found" ~index:0 membership_site in
  let* add_k = fresh b ~role:"authorized_sum_add_k" ~index:0 sum_site in
  let* incremented = fresh b ~role:"authorized_sum_incremented" ~index:0 sum_site in
  let* next_count_k = fresh b ~role:"authorized_sum_next_k" ~index:0 sum_site in
  let* next_count = fresh b ~role:"authorized_sum_next" ~index:0 sum_site in
  let* auth_tail_k = fresh b ~role:"authorized_tail_runtime_k" ~index:0 loop_site in
  let* auth_tail = fresh b ~role:"authorized_tail_runtime" ~index:0 loop_site in
  let* member_loop = fresh b ~role:"membership_loop" ~index:0 membership_site in
  let* member_self = fresh b ~role:"membership_loop_self" ~index:0 membership_site in
  let* member_xs = fresh b ~role:"membership_loop_xs" ~index:0 membership_site in
  let* member_null_k = fresh b ~role:"membership_null_k" ~index:0 membership_site in
  let* member_nil = fresh b ~role:"membership_is_nil" ~index:0 membership_site in
  let* member_head_k = fresh b ~role:"membership_head_k" ~index:0 membership_site in
  let* member_head_data = fresh b ~role:"membership_head_data" ~index:0 membership_site in
  let* actual_k = fresh b ~role:"membership_unb_k" ~index:0 membership_site in
  let* actual = fresh b ~role:"membership_actual" ~index:0 membership_site in
  let* equal_k = fresh b ~role:"membership_equals_k" ~index:0 membership_site in
  let* equal = fresh b ~role:"membership_equal" ~index:0 membership_site in
  let* member_tail_k = fresh b ~role:"membership_tail_k" ~index:0 membership_site in
  let* member_tail = fresh b ~role:"membership_tail" ~index:0 membership_site in
  let* authorized_ready_k = fresh b ~role:"authorized_ready_k" ~index:0 loop_site in
  let* authorized_list = fresh b ~role:"authorized_list" ~index:0 loop_site in
  let* authorized_axis =
    allocate_authorized_data_list_names b loop_site authorized ~index:0
  in
  let* validate_loop = fresh b ~role:"signer_validate_loop" ~index:0 loop_site in
  let* validate_self = fresh b ~role:"signer_validate_self" ~index:0 loop_site in
  let* validate_xs = fresh b ~role:"signer_validate_xs" ~index:0 loop_site in
  let* remaining_opt =
    match bound with
    | Walk_unbounded -> Ok None
    | Walk_at_most _ ->
        let* remaining =
          fresh b ~role:"signer_validate_remaining" ~index:0 loop_site
        in
        Ok (Some remaining)
  in
  let* validate_null_k = fresh b ~role:"signer_validate_null_k" ~index:0 loop_site in
  let* validate_nil = fresh b ~role:"signer_validate_is_nil" ~index:0 loop_site in
  let* overflow_opt =
    match bound with
    | Walk_unbounded -> Ok None
    | Walk_at_most _ ->
        let* bound_k =
          fresh b ~role:"signer_overflow_bound_k" ~index:0 overflow_site
        in
        let* over_bound =
          fresh b ~role:"signer_overflow_bound" ~index:0 overflow_site
        in
        Ok (Some (bound_k, over_bound))
  in
  let* validate_head_k = fresh b ~role:"signer_validate_head_k" ~index:0 loop_site in
  let* validate_head = fresh b ~role:"signer_validate_head" ~index:0 loop_site in
  let* validate_bytes_k = fresh b ~role:"signer_validate_unb_k" ~index:0 membership_site in
  let* validate_bytes = fresh b ~role:"signer_validate_bytes" ~index:0 membership_site in
  let* validate_equal_k = fresh b ~role:"signer_validate_equals_k" ~index:0 membership_site in
  let* validate_equal = fresh b ~role:"signer_validate_equals" ~index:0 membership_site in
  let* validate_tail_k = fresh b ~role:"signer_validate_tail_k" ~index:0 loop_site in
  let* validate_tail = fresh b ~role:"signer_validate_tail" ~index:0 loop_site in
  let* decrement_opt =
    match bound with
    | Walk_unbounded -> Ok None
    | Walk_at_most _ ->
        let* decrement_k =
          fresh b ~role:"signer_validate_decrement_k" ~index:0 loop_site
        in
        let* remaining2 =
          fresh b ~role:"signer_validate_remaining2" ~index:0 loop_site
        in
        Ok (Some (decrement_k, remaining2))
  in
  let validate_counter =
    match remaining_opt, overflow_opt, decrement_opt with
    | None, None, None -> None
    | ( Some remaining,
        Some (bound_k, over_bound),
        Some (decrement_k, remaining2) ) ->
        Some { remaining; remaining2; decrement_k; bound_k; over_bound }
    | _ -> None
  in
  let* sig_list_k = fresh b ~role:"signers_list_k" ~index:0 loop_site in
  let names =
    { signatories; threshold_k; final_count; threshold_result_k;
      threshold_result; auth_loop; auth_self; auth_xs; count; auth_null_k;
      auth_nil; auth_head_k; auth_head_data; needle_k; needle; found_k;
      found; add_k; incremented; next_count_k; next_count; auth_tail_k;
      auth_tail; member_loop; member_self; member_xs; member_null_k;
      member_nil; member_head_k; member_head_data; actual_k; actual; equal_k;
      equal; member_tail_k; member_tail; authorized_ready_k; authorized_list;
      authorized_axis; validate_loop; validate_self; validate_xs;
      validate_null_k; validate_nil; validate_head_k;
      validate_head; validate_bytes_k; validate_bytes; validate_equal_k;
      validate_equal; validate_tail_k; validate_tail; validate_counter;
      sig_list_k }
  in
  let* core_terms =
    bounded_authorized_signer_count_at_least_core b
      ~loop_sp ~member_sp ~sum_sp ~threshold_sp ~overflow_sp ~authorized
      ~threshold_term:(v threshold_sp threshold_var)
      ~bound ~reject ~overflow_reject ~success
      ~signatories_data:context.raw_signatories ~d2_checks names
  in
  let* guarded =
    threshold_nonnegative_guard b ~threshold_var ~site:threshold_site
      ~reject core_terms.validation
  in
  let body =
    Cps_builder.letcont threshold_sp threshold_k [ final_count ]
      core_terms.threshold_body guarded
  in
  (* D2: kind-probe the signatories before the count unListData. *)
  let* body_checked =
    if d2_checks then
      d2_kind_probe b loop_sp ~label:"signatories"
        ~value:context.raw_signatories ~want:2 ~reject:reject body
    else Ok body
  in
  Ok (finish ~owner:(Some context.owner) b body_checked)

let bounded_authorized_signer_count_at_least_bound_in_context ~context
    ~authorized ~threshold_var ?max_signatories ~loop_site ~membership_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject ~success
    () =
  bounded_authorized_signer_count_at_least_bound_in_context_d2 ~context
    ~authorized ~threshold_var ?max_signatories ~d2_checks:false ~loop_site
    ~membership_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~success ()

type validity_private_names = {
  validity_arity_tail1_k : string;
  validity_arity_tail1 : string;
  validity_arity_tail2_k : string;
  validity_arity_tail2 : string;
  validity_arity_exact_k : string;
  validity_arity_exact : string;
  validity_arity_lower_data : string;
  validity_arity_lower : string;
  validity_arity_compare : string;
  (* S1 real-Interval decode layer: Bound/Extended/closure plumbing is
     structural, so it takes private names (no source-map evidence). *)
  validity_lb_uc_k : string;
  validity_lb_pair : string;
  validity_lb_tag_k : string;
  validity_lb_tag : string;
  validity_lb_tag_equal_k : string;
  validity_lb_tag_equal : string;
  validity_lb_snd_k : string;
  validity_lb_fields : string;
  validity_ext_data_k : string;
  validity_ext_data : string;
  validity_ext_uc_k : string;
  validity_ext_pair : string;
  validity_ext_tag_k : string;
  validity_ext_tag : string;
  validity_ext_finite_k : string;
  validity_ext_finite : string;
  validity_ext_snd_k : string;
  validity_ext_fields : string;
  validity_finite_val_k : string;
  validity_finite_val : string;
  validity_closure_tail_k : string;
  validity_closure_tail : string;
  validity_closure_data_k : string;
  validity_closure_data : string;
  validity_closure_uc_k : string;
  validity_closure_pair : string;
  validity_closure_tag_k : string;
  validity_closure_tag : string;
  validity_closed_k : string;
  validity_closed : string;
  validity_open_add_k : string;
  validity_open_lower : string;
  validity_eff_k : string;
  validity_eff : string;
  (* Strict Bool closure: kind, empty fields, and the 0/1 tag, on the
     one [unConstrData] pair. Appended so a4g0..a4g42 stay put. *)
  validity_closure_kind_k : string;
  validity_closure_kind : string;
  validity_closure_kind_eq_k : string;
  validity_closure_kind_eq : string;
  validity_closure_fields_k : string;
  validity_closure_fields : string;
  validity_closure_empty_k : string;
  validity_closure_empty : string;
  validity_closure_range_k : string;
  validity_closure_in_range : string;
}
type validity_starts_core_names = {
  validity_range_uc_k : string;
  validity_range_pair : string;
  validity_range_tag_k : string;
  validity_range_tag : string;
  validity_range_tag_equal_k : string;
  validity_range_tag_equal : string;
  validity_range_fields_k : string;
  validity_range_fields : string;
  validity_lower_data_k : string;
  validity_lower_k : string;
  validity_compare_k : string;
  (* S1: Bound/Extended/closure decode plumbing rides in privately. *)
  validity_private : validity_private_names;
}


let allocate_validity_private_names b =
  let priv i = fresh_private b ~preferred:("a4g" ^ string_of_int i) in
  let* arity_lower_data = priv 0 in
  let* arity_tail1_k = priv 1 in
  let* arity_tail1 = priv 2 in
  let* arity_tail2_k = priv 3 in
  let* arity_tail2 = priv 4 in
  let* arity_exact_k = priv 5 in
  let* arity_exact = priv 6 in
  let* arity_lower = priv 7 in
  let* arity_compare = priv 8 in
  let* lb_uc_k = priv 9 in
  let* lb_pair = priv 10 in
  let* lb_tag_k = priv 11 in
  let* lb_tag = priv 12 in
  let* lb_tag_equal_k = priv 13 in
  let* lb_tag_equal = priv 14 in
  let* lb_snd_k = priv 15 in
  let* lb_fields = priv 16 in
  let* ext_data_k = priv 17 in
  let* ext_data = priv 18 in
  let* ext_uc_k = priv 19 in
  let* ext_pair = priv 20 in
  let* ext_tag_k = priv 21 in
  let* ext_tag = priv 22 in
  let* ext_finite_k = priv 23 in
  let* ext_finite = priv 24 in
  let* ext_snd_k = priv 25 in
  let* ext_fields = priv 26 in
  let* finite_val_k = priv 27 in
  let* finite_val = priv 28 in
  let* closure_tail_k = priv 29 in
  let* closure_tail = priv 30 in
  let* closure_data_k = priv 31 in
  let* closure_data = priv 32 in
  let* closure_uc_k = priv 33 in
  let* closure_pair = priv 34 in
  let* closure_tag_k = priv 35 in
  let* closure_tag = priv 36 in
  let* closed_k = priv 37 in
  let* closed = priv 38 in
  let* open_add_k = priv 39 in
  let* open_lower = priv 40 in
  let* eff_k = priv 41 in
  let* eff = priv 42 in
  let* closure_kind_k = priv 43 in
  let* closure_kind = priv 44 in
  let* closure_kind_eq_k = priv 45 in
  let* closure_kind_eq = priv 46 in
  let* closure_fields_k = priv 47 in
  let* closure_fields = priv 48 in
  let* closure_empty_k = priv 49 in
  let* closure_empty = priv 50 in
  let* closure_range_k = priv 51 in
  let* closure_in_range = priv 52 in
  Ok
    { validity_arity_tail1_k = arity_tail1_k;
      validity_arity_tail1 = arity_tail1;
      validity_arity_tail2_k = arity_tail2_k;
      validity_arity_tail2 = arity_tail2;
      validity_arity_exact_k = arity_exact_k;
      validity_arity_exact = arity_exact;
      validity_arity_lower_data = arity_lower_data;
      validity_arity_lower = arity_lower;
      validity_arity_compare = arity_compare;
      validity_lb_uc_k = lb_uc_k;
      validity_lb_pair = lb_pair;
      validity_lb_tag_k = lb_tag_k;
      validity_lb_tag = lb_tag;
      validity_lb_tag_equal_k = lb_tag_equal_k;
      validity_lb_tag_equal = lb_tag_equal;
      validity_lb_snd_k = lb_snd_k;
      validity_lb_fields = lb_fields;
      validity_ext_data_k = ext_data_k;
      validity_ext_data = ext_data;
      validity_ext_uc_k = ext_uc_k;
      validity_ext_pair = ext_pair;
      validity_ext_tag_k = ext_tag_k;
      validity_ext_tag = ext_tag;
      validity_ext_finite_k = ext_finite_k;
      validity_ext_finite = ext_finite;
      validity_ext_snd_k = ext_snd_k;
      validity_ext_fields = ext_fields;
      validity_finite_val_k = finite_val_k;
      validity_finite_val = finite_val;
      validity_closure_tail_k = closure_tail_k;
      validity_closure_tail = closure_tail;
      validity_closure_data_k = closure_data_k;
      validity_closure_data = closure_data;
      validity_closure_uc_k = closure_uc_k;
      validity_closure_pair = closure_pair;
      validity_closure_tag_k = closure_tag_k;
      validity_closure_tag = closure_tag;
      validity_closed_k = closed_k;
      validity_closed = closed;
      validity_open_add_k = open_add_k;
      validity_open_lower = open_lower;
      validity_eff_k = eff_k;
      validity_eff = eff;
      validity_closure_kind_k = closure_kind_k;
      validity_closure_kind = closure_kind;
      validity_closure_kind_eq_k = closure_kind_eq_k;
      validity_closure_kind_eq = closure_kind_eq;
      validity_closure_fields_k = closure_fields_k;
      validity_closure_fields = closure_fields;
      validity_closure_empty_k = closure_empty_k;
      validity_closure_empty = closure_empty;
      validity_closure_range_k = closure_range_k;
      validity_closure_in_range = closure_in_range }

(* D2 (lane 99 r12): the range-arity null proofs and the lower-bound kind
   probe are threaded through [~d2_checks] like the r11 range kind probe:
   at default/O3 the raw steps stand (the builtins fault), at
   -O0/-O1/-O2 a short range or a non-Constr lower bound rejects by name.
   [b] allocates the probe binders (untouched when [d2_checks] is false);
   the two [gen] callers pass it through. *)
let validity_starts_core b ~strict ~sp ~deadline_term ~reject ~success
    ~valid_range_data ~d2_checks (names : validity_starts_core_names) =
  let range_uc_k = names.validity_range_uc_k in
  let range_pair = names.validity_range_pair in
  let range_tag_k = names.validity_range_tag_k in
  let range_tag = names.validity_range_tag in
  let range_tag_equal_k = names.validity_range_tag_equal_k in
  let range_tag_equal = names.validity_range_tag_equal in
  let range_fields_k = names.validity_range_fields_k in
  let range_fields = names.validity_range_fields in
  let lower_data_k = names.validity_lower_data_k in
  let compare_k = names.validity_compare_k in
  let priv = names.validity_private in
  let arity_tail1_k = priv.validity_arity_tail1_k in
  let arity_tail1 = priv.validity_arity_tail1 in
  let arity_tail2_k = priv.validity_arity_tail2_k in
  let arity_tail2 = priv.validity_arity_tail2 in
  let arity_exact_k = priv.validity_arity_exact_k in
  let arity_exact = priv.validity_arity_exact in
  let lb_data = priv.validity_arity_lower_data in
  let lower = priv.validity_arity_lower in
  let compare = priv.validity_arity_compare in
  let lb_uc_k = priv.validity_lb_uc_k in
  let lb_pair = priv.validity_lb_pair in
  let lb_tag_k = priv.validity_lb_tag_k in
  let lb_tag = priv.validity_lb_tag in
  let lb_tag_equal_k = priv.validity_lb_tag_equal_k in
  let lb_tag_equal = priv.validity_lb_tag_equal in
  let lb_snd_k = priv.validity_lb_snd_k in
  let lb_fields = priv.validity_lb_fields in
  let ext_data_k = priv.validity_ext_data_k in
  let ext_data = priv.validity_ext_data in
  let ext_uc_k = priv.validity_ext_uc_k in
  let ext_pair = priv.validity_ext_pair in
  let ext_tag_k = priv.validity_ext_tag_k in
  let ext_tag = priv.validity_ext_tag in
  let ext_finite_k = priv.validity_ext_finite_k in
  let ext_finite = priv.validity_ext_finite in
  let ext_snd_k = priv.validity_ext_snd_k in
  let ext_fields = priv.validity_ext_fields in
  let finite_val_k = priv.validity_finite_val_k in
  let finite_val = priv.validity_finite_val in
  let closure_tail_k = priv.validity_closure_tail_k in
  let closure_tail = priv.validity_closure_tail in
  let closure_data_k = priv.validity_closure_data_k in
  let closure_data = priv.validity_closure_data in
  let closure_uc_k = priv.validity_closure_uc_k in
  let closure_pair = priv.validity_closure_pair in
  let closure_tag_k = priv.validity_closure_tag_k in
  let closure_tag = priv.validity_closure_tag in
  let closed_k = priv.validity_closed_k in
  let closed = priv.validity_closed in
  let open_add_k = priv.validity_open_add_k in
  let open_lower = priv.validity_open_lower in
  let closure_kind_k = priv.validity_closure_kind_k in
  let closure_kind = priv.validity_closure_kind in
  let closure_kind_eq_k = priv.validity_closure_kind_eq_k in
  let closure_kind_eq = priv.validity_closure_kind_eq in
  let closure_fields_k = priv.validity_closure_fields_k in
  let closure_fields = priv.validity_closure_fields in
  let closure_empty_k = priv.validity_closure_empty_k in
  let closure_empty = priv.validity_closure_empty in
  let closure_range_k = priv.validity_closure_range_k in
  let closure_in_range = priv.validity_closure_in_range in
  (* S1 ABI migration: the walk decodes the REAL Plutus V3 interval:

       Interval    = Constr 0 [LowerBound, UpperBound]
       Bound       = Constr 0 [Extended, Closure]
       Extended    = NegInf (Constr 0 []) | Finite (Constr 1 [POSIXTime])
                   | PosInf (Constr 2 [])
       Closure     = False (Constr 0 []) | True (Constr 1 [])

     Only a Finite lower bound is decidable here: NegInf starts before any
     deadline (reject) and PosInf is a degenerate interval, so both fail
     closed with the ordinary reject — matching the CABOL path, which
     errors ±∞ ranges at runtime by design.

     The closure boolean is honored with the kernel interval.ml
     effective-endpoint semantics: a strict (open) lower bound t means the
     interval starts at t+1, so the deadline comparison uses t+1; a closed
     bound uses t (defaults on chain: lower-closed / upper-strict).
     A closure is that Bool and nothing else: constructor kind, zero
     fields, tag 0 or tag 1. Any other shape is this walk's explicit
     reject. On a CBOR-decoded ledger context the tag is non-negative,
     so [tag < 2] is exactly those two. *)
  (* Effective lower bound join.  Vesting-style policies accept when
     [deadline <= eff].  Refund policies that say "after" use the strict
     [deadline < eff] form.  Single deadline compare: the bound is chosen
     by the closure flag, so the UPLC emits one [PLte]/[PLt] whose second
     argument is [if closed then lower else lower + 1]. The [PAdd] sits
     inside the open branch, so the closed path runs no add and the same
     single compare runs on every path. *)
  let compare_body =
    Cps_builder.letcont sp compare_k [ compare ]
      (Cps_builder.if_ sp (v sp compare) success.body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp (if strict then C.PLt else C.PLte)
         [ deadline_term;
           Cps_builder.if_ sp (v sp closed) (v sp lower)
             (Cps_builder.letcont sp open_add_k [ open_lower ]
                (v sp open_lower)
                (Cps_builder.prim sp C.PAdd [ v sp lower; i sp 1 ]
                   open_add_k)) ]
         compare_k)
  in
  let closed_body =
    (* Plutus encodes Closure = Bool as False = Constr 0, True = Constr 1
       (PlutusTx.IsData.Instances) — tag 1 is the CLOSED bound. The
       surrounding range check has already admitted only tag 0 or 1, so
       the false branch is open (effective [t + 1]). *)
    Cps_builder.letcont sp closed_k [ closed ] compare_body
      (Cps_builder.prim sp C.PEq [ v sp closure_tag; i sp 1 ] closed_k)
  in
  (* One comparison on the tag already taken from the pair. *)
  let ranged_body =
    Cps_builder.letcont sp closure_range_k [ closure_in_range ]
      (Cps_builder.if_ sp (v sp closure_in_range) closed_body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PLt [ v sp closure_tag; i sp 2 ] closure_range_k)
  in
  (* fst and snd of the single unConstrData pair, then zero fields. *)
  let closure_decode =
    Cps_builder.letcont sp closure_uc_k [ closure_pair ]
      (Cps_builder.letcont sp closure_fields_k [ closure_fields ]
         (Cps_builder.letcont sp closure_empty_k [ closure_empty ]
            (Cps_builder.if_ sp (v sp closure_empty)
               (Cps_builder.letcont sp closure_tag_k [ closure_tag ]
                  ranged_body
                  (Cps_builder.prim sp C.PFstPair [ v sp closure_pair ]
                     closure_tag_k))
               (Cps_builder.error sp reject))
            (Cps_builder.prim sp C.PNullList [ v sp closure_fields ]
               closure_empty_k))
         (Cps_builder.prim sp C.PSndPair [ v sp closure_pair ]
            closure_fields_k))
      (Cps_builder.prim sp C.PUnConstrData [ v sp closure_data ] closure_uc_k)
  in
  (* Constructor kind before unConstrData. chooseData branch order is
     constr, map, list, int, bytes, and the unused sixth. *)
  let closure_kind_check =
    Cps_builder.letcont sp closure_kind_k [ closure_kind ]
      (Cps_builder.letcont sp closure_kind_eq_k [ closure_kind_eq ]
         (Cps_builder.if_ sp (v sp closure_kind_eq) closure_decode
            (Cps_builder.error sp reject))
         (Cps_builder.prim sp C.PEq [ v sp closure_kind; i sp 0 ]
            closure_kind_eq_k))
      (Cps_builder.prim sp C.PChooseData
         [ v sp closure_data;
           i sp 0; i sp 1; i sp 2; i sp 3; i sp 4; i sp 5 ]
         closure_kind_k)
  in
  (* after the Finite check: unwrap the POSIXTime and decode the closure.
     Lane 99 r13 (review r12 N1): the closure tail and the finite value
     are null-proven / kind-probed when [d2_checks], so a lower bound of
     [Constr 0 [ext]] (no closure tail) or a non-integer finite value
     rejects by name instead of faulting headList/unIData. At
     default/O3 the raw steps stand. The [tailList] of [lb_fields] needs
     no proof: the lower-bound null proof below already establishes
     [lb_fields] non-empty on every path reaching it. *)
  let closure_data_step =
    Cps_builder.letcont sp closure_data_k [ closure_data ] closure_kind_check
      (Cps_builder.prim sp C.PHeadList [ v sp closure_tail ]
         closure_data_k)
  in
  let* closure_data_checked =
    if d2_checks then
      d2_nonempty b sp ~label:"valid_range_closure_tail" ~xs:closure_tail
        ~reject closure_data_step
    else Ok closure_data_step
  in
  let closure_tail_step =
    Cps_builder.letcont sp closure_tail_k [ closure_tail ]
      closure_data_checked
      (Cps_builder.prim sp C.PTailList [ v sp lb_fields ] closure_tail_k)
  in
  let lower_step =
    Cps_builder.letcont sp names.validity_lower_k [ lower ]
      closure_tail_step
      (Cps_builder.prim sp C.PUnIData [ v sp finite_val ]
         names.validity_lower_k)
  in
  let* lower_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"valid_range_finite" ~value:finite_val
        ~want:3 ~reject lower_step
    else Ok lower_step
  in
  let finite_val_step =
    Cps_builder.letcont sp finite_val_k [ finite_val ] lower_checked
      (Cps_builder.prim sp C.PHeadList [ v sp ext_fields ] finite_val_k)
  in
  let* finite_val_checked =
    if d2_checks then
      d2_nonempty b sp ~label:"valid_range_ext_fields" ~xs:ext_fields
        ~reject finite_val_step
    else Ok finite_val_step
  in
  let finite_body =
    Cps_builder.letcont sp ext_snd_k [ ext_fields ] finite_val_checked
      (Cps_builder.prim sp C.PSndPair [ v sp ext_pair ] ext_snd_k)
  in
  let ext_check_body =
    Cps_builder.letcont sp ext_finite_k [ ext_finite ]
      (Cps_builder.if_ sp (v sp ext_finite) finite_body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PEq [ v sp ext_tag; i sp 1 ] ext_finite_k)
  in
  (* Lane 99 r13 (review r12 N1): the lower-bound fields are
     null-proven and the extended bound is kind-probed when [d2_checks],
     so [Constr 0 []] (no extended bound) and a non-Constr extended
     bound reject by name instead of faulting headList/unConstrData.
     At default/O3 the raw steps stand. *)
  let ext_tag_step =
    Cps_builder.letcont sp ext_tag_k [ ext_tag ] ext_check_body
      (Cps_builder.prim sp C.PFstPair [ v sp ext_pair ] ext_tag_k)
  in
  let ext_uc_step =
    Cps_builder.letcont sp ext_uc_k [ ext_pair ] ext_tag_step
      (Cps_builder.prim sp C.PUnConstrData [ v sp ext_data ] ext_uc_k)
  in
  let* ext_uc_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"valid_range_ext" ~value:ext_data ~want:0
        ~reject ext_uc_step
    else Ok ext_uc_step
  in
  let ext_data_step =
    Cps_builder.letcont sp ext_data_k [ ext_data ] ext_uc_checked
      (Cps_builder.prim sp C.PHeadList [ v sp lb_fields ] ext_data_k)
  in
  let* ext_data_checked =
    if d2_checks then
      d2_nonempty b sp ~label:"valid_range_lb" ~xs:lb_fields ~reject
        ext_data_step
    else Ok ext_data_step
  in
  let bound_check_body =
    Cps_builder.letcont sp lb_tag_equal_k [ lb_tag_equal ]
      (Cps_builder.if_ sp (v sp lb_tag_equal)
         (Cps_builder.letcont sp lb_snd_k [ lb_fields ] ext_data_checked
            (Cps_builder.prim sp C.PSndPair [ v sp lb_pair ] lb_snd_k))
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PEq [ v sp lb_tag; i sp 0 ] lb_tag_equal_k)
  in
  (* D2: kind-probe the lower bound before its unConstrData, so a
     non-Constr lower bound rejects by name instead of faulting. *)
  let lb_consumer =
    Cps_builder.letcont sp lb_tag_k [ lb_tag ] bound_check_body
      (Cps_builder.prim sp C.PFstPair [ v sp lb_pair ] lb_tag_k)
  in
  let lb_unwrap =
    Cps_builder.letcont sp lb_uc_k [ lb_pair ] lb_consumer
      (Cps_builder.prim sp C.PUnConstrData [ v sp lb_data ] lb_uc_k)
  in
  let* lb_unwrap_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"valid_range_lower" ~value:lb_data ~want:0
        ~reject lb_unwrap
    else Ok lb_unwrap
  in
  (* D2: null-prove the range-fields head and every arity tail step, so a
     short range (arity 0/1) rejects by name instead of faulting
     headList/tailList. *)
  let arity_exact_step =
    Cps_builder.letcont sp arity_exact_k [ arity_exact ]
      (Cps_builder.if_ sp (v sp arity_exact) lb_unwrap_checked
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PNullList [ v sp arity_tail2 ] arity_exact_k)
  in
  let tail2_step =
    Cps_builder.letcont sp arity_tail2_k [ arity_tail2 ] arity_exact_step
      (Cps_builder.prim sp C.PTailList [ v sp arity_tail1 ] arity_tail2_k)
  in
  let* tail2_checked =
    if d2_checks then
      d2_nonempty b sp ~label:"valid_range_tail2" ~xs:arity_tail1
        ~reject tail2_step
    else Ok tail2_step
  in
  let tail1_step =
    Cps_builder.letcont sp arity_tail1_k [ arity_tail1 ] tail2_checked
      (Cps_builder.prim sp C.PTailList [ v sp range_fields ] arity_tail1_k)
  in
  (* Lane 99 r13 (review r12 N2): the tail1 null proof duplicated the
     head proof on the same variable ([range_fields]): the removed proof
     ran only through the head proof's else branch, where [range_fields]
     is already non-empty, so it could never fire and [tailList] on a
     non-empty list cannot fault. The remaining head proof dominates the
     removed one on every path; the raw step stands. *)
  let head_step =
    Cps_builder.letcont sp lower_data_k [ lb_data ] tail1_step
      (Cps_builder.prim sp C.PHeadList [ v sp range_fields ] lower_data_k)
  in
  let* head_checked =
    if d2_checks then
      d2_nonempty b sp ~label:"valid_range_head" ~xs:range_fields
        ~reject head_step
    else Ok head_step
  in
  let fields_body =
    Cps_builder.letcont sp range_fields_k [ range_fields ] head_checked
      (Cps_builder.prim sp C.PSndPair [ v sp range_pair ] range_fields_k)
  in
  let tag_body =
    Cps_builder.letcont sp range_tag_equal_k [ range_tag_equal ]
      (Cps_builder.if_ sp (v sp range_tag_equal) fields_body
         (Cps_builder.error sp reject))
      (Cps_builder.prim sp C.PEq
         [ v sp range_tag; i sp P.Interval.constr_tag ]
         range_tag_equal_k)
  in
  Ok
    (Cps_builder.letcont sp range_uc_k [ range_pair ]
       (Cps_builder.letcont sp range_tag_k [ range_tag ] tag_body
          (Cps_builder.prim sp C.PFstPair [ v sp range_pair ] range_tag_k))
       (Cps_builder.prim sp C.PUnConstrData
          [ v sp valid_range_data ] range_uc_k))

let validity_lower_at_least_datum_deadline ~scope ~context_var ~site ~reject
    ~success =
  let* () = validate_message "reject" reject in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let n role = fresh b ~role:("datum_deadline_" ^ role) ~index:0 site in
  let* uc_k = n "ctx_uc_k" in
  let* pair = n "ctx_pair" in
  let* snd_k = n "ctx_snd_k" in
  let* fields = n "ctx_fields" in
  (* ScriptInfo → Maybe Datum → datum → deadline *)
  let* s1_k = n "si_tail1_k" in
  let* s1 = n "si_tail1" in
  let* s2_k = n "si_tail2_k" in
  let* s2 = n "si_tail2" in
  let* si_k = n "si_k" in
  let* si = n "si" in
  let* si_uc_k = n "si_uc_k" in
  let* si_pair = n "si_pair" in
  let* si_snd_k = n "si_snd_k" in
  let* si_fields = n "si_fields" in
  let* mb_tail_k = n "maybe_tail_k" in
  let* mb_tail = n "maybe_tail" in
  let* mb_k = n "maybe_k" in
  let* maybe_datum = n "maybe" in
  let* mb_uc_k = n "maybe_uc_k" in
  let* mb_pair = n "maybe_pair" in
  let* mb_snd_k = n "maybe_snd_k" in
  let* mb_fields = n "maybe_fields" in
  let* datum_k = n "datum_k" in
  let* datum = n "datum" in
  let* d_uc_k = n "datum_uc_k" in
  let* d_pair = n "datum_pair" in
  let* d_snd_k = n "datum_snd_k" in
  let* d_fields = n "datum_fields" in
  let* dl_tail_k = n "deadline_tail_k" in
  let* dl_tail = n "deadline_tail" in
  let* dl_data_k = n "deadline_data_k" in
  let* dl_data = n "deadline_data" in
  let* dl_k = n "deadline_k" in
  let* deadline = n "deadline" in
  (* TxInfo → valid range: the shared real-Interval core (S1) — the same
     Bound/Extended/Closure decode and closure-honoring effective lower
     bound as every other validity walk, with the deadline read from the
     datum above. *)
  let* ti_k = n "txinfo_k" in
  let* ti = n "txinfo" in
  let* ti_uc_k = n "txinfo_uc_k" in
  let* ti_pair = n "txinfo_pair" in
  let* ti_snd_k = n "txinfo_snd_k" in
  let* ti_fields = n "ti_fields" in
  let* at7_k = n "at7_k" in
  let* at7 = n "at7" in
  let* vr_k = n "range_k" in
  let* vr = n "range" in
  let* v_range_uc_k = n "validity_range_unconstr_k" in
  let* v_range_pair = n "validity_range_pair" in
  let* v_range_tag_k = n "validity_range_tag_k" in
  let* v_range_tag = n "validity_range_tag" in
  let* v_range_tag_equal_k = n "validity_range_tag_equals_k" in
  let* v_range_tag_equal = n "validity_range_tag_equals" in
  let* v_range_fields_k = n "validity_range_fields_k" in
  let* v_range_fields = n "validity_range_fields" in
  let* v_lower_data_k = n "validity_lower_data_k" in
  let* v_lower_k = n "validity_lower_k" in
  let* v_compare_k = n "validity_compare_k" in
  let* v_private = allocate_validity_private_names b in
  let validity_names =
    { validity_range_uc_k = v_range_uc_k;
      validity_range_pair = v_range_pair;
      validity_range_tag_k = v_range_tag_k;
      validity_range_tag = v_range_tag;
      validity_range_tag_equal_k = v_range_tag_equal_k;
      validity_range_tag_equal = v_range_tag_equal;
      validity_range_fields_k = v_range_fields_k;
      validity_range_fields = v_range_fields;
      validity_lower_data_k = v_lower_data_k;
      validity_lower_k = v_lower_k;
      validity_compare_k = v_compare_k;
      validity_private = v_private }
  in
  (* The datum-deadline leg keeps the raw walk: no [~d2_checks] reaches
     this entry point (pascard/karda share it), so the core runs with the
     checks off and the builder is untouched. *)
  let* deadline_core =
    validity_starts_core b ~strict:false ~sp
      ~deadline_term:(v sp deadline) ~reject ~success
      ~valid_range_data:vr ~d2_checks:false validity_names
  in
  let* tails_valid_range =
    tails_to b sp ~from_var:ti_fields ~count:P.TxInfo.valid_range
      ~k:at7_k ~var:at7
      (Cps_builder.letcont sp vr_k [ vr ]
         deadline_core
         (Cps_builder.prim sp C.PHeadList [ v sp at7 ] vr_k))
  in
  let project_lower =
    Cps_builder.letcont sp ti_k [ ti ]
      (Cps_builder.letcont sp ti_uc_k [ ti_pair ]
         (Cps_builder.letcont sp ti_snd_k [ ti_fields ]
            (* tails count is P.TxInfo.valid_range, not a raw 7: a divergent
               literal would silently read the wrong TxInfo field. *)
            tails_valid_range
            (Cps_builder.prim sp C.PSndPair [ v sp ti_pair ] ti_snd_k))
         (Cps_builder.prim sp C.PUnConstrData [ v sp ti ] ti_uc_k))
      (Cps_builder.prim sp C.PHeadList [ v sp fields ] ti_k)
  in
  let project_deadline =
    Cps_builder.letcont sp s1_k [ s1 ]
      (Cps_builder.letcont sp s2_k [ s2 ]
         (Cps_builder.letcont sp si_k [ si ]
            (Cps_builder.letcont sp si_uc_k [ si_pair ]
               (Cps_builder.letcont sp si_snd_k [ si_fields ]
                  (Cps_builder.letcont sp mb_tail_k [ mb_tail ]
                     (Cps_builder.letcont sp mb_k [ maybe_datum ]
                        (Cps_builder.letcont sp mb_uc_k [ mb_pair ]
                           (Cps_builder.letcont sp mb_snd_k [ mb_fields ]
                              (Cps_builder.letcont sp datum_k [ datum ]
                                 (Cps_builder.letcont sp d_uc_k [ d_pair ]
                                    (Cps_builder.letcont sp d_snd_k [ d_fields ]
                                       (Cps_builder.letcont sp dl_tail_k
                                          [ dl_tail ]
                                          (Cps_builder.letcont sp dl_data_k
                                             [ dl_data ]
                                             (Cps_builder.letcont sp dl_k
                                                [ deadline ] project_lower
                                                (Cps_builder.prim sp
                                                   C.PUnIData
                                                   [ v sp dl_data ] dl_k))
                                             (Cps_builder.prim sp C.PHeadList
                                                [ v sp dl_tail ] dl_data_k))
                                          (Cps_builder.prim sp C.PTailList
                                             [ v sp d_fields ] dl_tail_k))
                                       (Cps_builder.prim sp C.PSndPair
                                          [ v sp d_pair ] d_snd_k))
                                    (Cps_builder.prim sp C.PUnConstrData
                                       [ v sp datum ] d_uc_k))
                                 (Cps_builder.prim sp C.PHeadList
                                    [ v sp mb_fields ] datum_k))
                              (Cps_builder.prim sp C.PSndPair [ v sp mb_pair ]
                                 mb_snd_k))
                           (Cps_builder.prim sp C.PUnConstrData
                              [ v sp maybe_datum ] mb_uc_k))
                        (Cps_builder.prim sp C.PHeadList [ v sp mb_tail ] mb_k))
                     (Cps_builder.prim sp C.PTailList [ v sp si_fields ]
                        mb_tail_k))
                  (Cps_builder.prim sp C.PSndPair [ v sp si_pair ] si_snd_k))
               (Cps_builder.prim sp C.PUnConstrData [ v sp si ] si_uc_k))
            (Cps_builder.prim sp C.PHeadList [ v sp s2 ] si_k))
         (Cps_builder.prim sp C.PTailList [ v sp s1 ] s2_k))
      (Cps_builder.prim sp C.PTailList [ v sp fields ] s1_k)
  in
  let body =
    Cps_builder.letcont sp uc_k [ pair ]
      (Cps_builder.letcont sp snd_k [ fields ] project_deadline
         (Cps_builder.prim sp C.PSndPair [ v sp pair ] snd_k))
      (Cps_builder.prim sp C.PUnConstrData [ v sp context_var ] uc_k)
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = Guard_spending;
           map_generated_names = false })

let[@warning "-16"] validity_starts_at_or_after_in_context_gen ~strict ~context
    ~deadline_term ~site ~reject ?(d2_checks = false) ~success =
  let* () = validate_message "reject" reject in
  let* b = in_context_builder context ~success [ site ] in
  let sp = span site in
  let* range_uc_k =
    fresh b ~role:"validity_range_unconstr_k" ~index:0 site
  in
  let* range_pair = fresh b ~role:"validity_range_pair" ~index:0 site in
  let* range_tag_k =
    fresh b ~role:"validity_range_tag_k" ~index:0 site
  in
  let* range_tag = fresh b ~role:"validity_range_tag" ~index:0 site in
  let* range_tag_equal_k =
    fresh b ~role:"validity_range_tag_equals_k" ~index:0 site
  in
  let* range_tag_equal =
    fresh b ~role:"validity_range_tag_equals" ~index:0 site
  in
  let* range_fields_k =
    fresh b ~role:"validity_range_fields_k" ~index:0 site
  in
  let* range_fields =
    fresh b ~role:"validity_range_fields" ~index:0 site
  in
  let* lower_data_k =
    fresh b ~role:"validity_lower_data_k" ~index:0 site
  in
  let* lower_k = fresh b ~role:"validity_lower_k" ~index:0 site in
  let* compare_k = fresh b ~role:"validity_compare_k" ~index:0 site in
  let* private_names = allocate_validity_private_names b in
  let names =
    { validity_range_uc_k = range_uc_k; validity_range_pair = range_pair;
      validity_range_tag_k = range_tag_k; validity_range_tag = range_tag;
      validity_range_tag_equal_k = range_tag_equal_k;
      validity_range_tag_equal = range_tag_equal;
      validity_range_fields_k = range_fields_k;
      validity_range_fields = range_fields;
      validity_lower_data_k = lower_data_k; validity_lower_k = lower_k;
      validity_compare_k = compare_k;
      validity_private = private_names }
  in
  let* body =
    validity_starts_core b ~strict ~sp ~deadline_term:(deadline_term sp)
      ~reject ~success ~d2_checks
      ~valid_range_data:context.raw_valid_range names
  in
  (* D2: kind-probe the validity range before the interval unwrap, so a
     non-Constr range rejects by name at -O0/-O1/-O2 instead of faulting
     UnConstrData.  At default/O3 the unwrap faults. *)
  let* body_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"valid_range"
        ~value:context.raw_valid_range ~want:0 ~reject body
    else Ok body
  in
  Ok (finish ~owner:(Some context.owner) b body_checked)

let validity_starts_at_or_after_in_context_d2 ~context ~deadline ~site
    ~reject ~d2_checks ~success =
  validity_starts_at_or_after_in_context_gen ~strict:false ~context
    ~deadline_term:(fun sp -> i sp deadline) ~site ~reject ~d2_checks
    ~success

let validity_starts_at_or_after_in_context ~context ~deadline ~site ~reject
    ~success =
  validity_starts_at_or_after_in_context_d2 ~context ~deadline ~site
    ~reject ~d2_checks:false ~success

let validity_starts_at_or_after_bound_in_context_d2 ~context ~deadline_var
    ~site ~reject ~d2_checks ~success =
  let* () = validate_context deadline_var in
  validity_starts_at_or_after_in_context_gen ~strict:false ~context
    ~deadline_term:(fun sp -> v sp deadline_var) ~site ~reject ~d2_checks
    ~success

let validity_starts_at_or_after_bound_in_context ~context ~deadline_var ~site
    ~reject ~success =
  let* () = validate_context deadline_var in
  validity_starts_at_or_after_bound_in_context_d2 ~context ~deadline_var
    ~site ~reject ~d2_checks:false ~success

(** Strict counterpart of {!validity_starts_at_or_after_bound_in_context}.
    The effective interval lower endpoint must be greater than the live
    deadline read from a bound decoded integer. Equality rejects. Runs over
    the already decoded context's validated validity range, so no
    ScriptContext or TxInfo decode repeats on paths that already hold one. *)
let validity_starts_after_bound_in_context_d2 ~context ~deadline_var ~site
    ~reject ~d2_checks ~success =
  let* () = validate_context deadline_var in
  validity_starts_at_or_after_in_context_gen ~strict:true ~context
    ~deadline_term:(fun sp -> v sp deadline_var) ~site ~reject ~d2_checks
    ~success

let validity_starts_after_bound_in_context ~context ~deadline_var ~site ~reject
    ~success =
  let* () = validate_context deadline_var in
  validity_starts_after_bound_in_context_d2 ~context ~deadline_var ~site
    ~reject ~d2_checks:false ~success

let[@warning "-16"] validity_starts_gen ~strict ~scope ~context_var ~deadline_term ~site ~reject
    ?(d2_checks = false) ~success =
  let* () = validate_message "reject" reject in
  let* b = builder ~scope ~context_var ~success [ site ] in
  let sp = span site in
  let* at7_k = fresh b ~role:"validity_at7_k" ~index:0 site in
  let* at7 = fresh b ~role:"validity_at7" ~index:0 site in
  let* range_k = fresh b ~role:"validity_range_k" ~index:0 site in
  let* range = fresh b ~role:"validity_range" ~index:0 site in
  let* range_uc_k = fresh b ~role:"validity_range_unconstr_k" ~index:0 site in
  let* range_pair = fresh b ~role:"validity_range_pair" ~index:0 site in
  let* range_tag_k = fresh b ~role:"validity_range_tag_k" ~index:0 site in
  let* range_tag = fresh b ~role:"validity_range_tag" ~index:0 site in
  let* range_tag_equal_k =
    fresh b ~role:"validity_range_tag_equals_k" ~index:0 site
  in
  let* range_tag_equal =
    fresh b ~role:"validity_range_tag_equals" ~index:0 site
  in
  let* range_fields_k = fresh b ~role:"validity_range_fields_k" ~index:0 site in
  let* range_fields = fresh b ~role:"validity_range_fields" ~index:0 site in
  let* lower_data_k = fresh b ~role:"validity_lower_data_k" ~index:0 site in
  let* lower_k = fresh b ~role:"validity_lower_k" ~index:0 site in
  let* compare_k = fresh b ~role:"validity_compare_k" ~index:0 site in
  let* private_names = allocate_validity_private_names b in
  let* cn = context_names b site in
  let* after_field = tails b site ~from_var:cn.ti_fields ~n:P.TxInfo.valid_range ~k:at7_k in
  let names =
    { validity_range_uc_k = range_uc_k;
      validity_range_pair = range_pair;
      validity_range_tag_k = range_tag_k;
      validity_range_tag = range_tag;
      validity_range_tag_equal_k = range_tag_equal_k;
      validity_range_tag_equal = range_tag_equal;
      validity_range_fields_k = range_fields_k;
      validity_range_fields = range_fields;
      validity_lower_data_k = lower_data_k;
      validity_lower_k = lower_k;
      validity_compare_k = compare_k;
      validity_private = private_names }
  in
  (* D2: kind-probe the validity range before the interval unwrap, so a
     non-Constr range rejects by name at -O0/-O1/-O2 instead of faulting
     UnConstrData.  At default/O3 the unwrap faults. *)
  let* core_term =
    validity_starts_core b ~strict ~sp ~deadline_term:(deadline_term sp)
      ~reject ~success ~d2_checks ~valid_range_data:range names
  in
  let* core_checked =
    if d2_checks then
      d2_kind_probe b sp ~label:"valid_range" ~value:range ~want:0 ~reject
        core_term
    else Ok core_term
  in
  let core =
    Cps_builder.letcont sp at7_k [ at7 ]
      (Cps_builder.letcont sp range_k [ range ] core_checked
         (Cps_builder.prim sp C.PHeadList [ v sp at7 ] range_k))
      after_field
  in
  let* body =
    wrap_context b site cn ~d2_checks ~reject ~txinfo_validation:None
      ~body:core
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = site;
           guard_reject = reject; guard_purpose = Guard_spending;
           map_generated_names = false })

(** The original constant-deadline entry point, unchanged for callers. *)
let validity_starts_at_or_after_d2 ~scope ~context_var ~deadline ~site ~reject
    ~d2_checks ~success =
  validity_starts_gen ~strict:false ~scope ~context_var
    ~deadline_term:(fun sp -> i sp deadline) ~site ~reject ~d2_checks ~success

let validity_starts_at_or_after ~scope ~context_var ~deadline ~site ~reject
    ~success =
  validity_starts_at_or_after_d2 ~scope ~context_var ~deadline ~site ~reject
    ~d2_checks:false ~success

let validity_starts_after_d2 ~scope ~context_var ~deadline ~site ~reject
    ~d2_checks ~success =
  validity_starts_gen ~strict:true ~scope ~context_var
    ~deadline_term:(fun sp -> i sp deadline) ~site ~reject ~d2_checks ~success

let validity_starts_after ~scope ~context_var ~deadline ~site ~reject ~success =
  validity_starts_after_d2 ~scope ~context_var ~deadline ~site ~reject
    ~d2_checks:false ~success

let validity_starts_at_or_after_bound_d2 ~scope ~context_var ~deadline_var ~site
    ~reject ~d2_checks ~success =
  let* () = validate_context deadline_var in
  validity_starts_gen ~strict:false ~scope ~context_var
    ~deadline_term:(fun sp -> v sp deadline_var) ~site ~reject ~d2_checks
    ~success

(** [validity_starts_at_or_after] with the deadline read from a bound
    variable. The variable must hold a decoded integer, which is what
    {!with_datum_field} produces for [Datum_int]. *)
let validity_starts_at_or_after_bound ~scope ~context_var ~deadline_var ~site
    ~reject ~success =
  let* () = validate_context deadline_var in
  validity_starts_at_or_after_bound_d2 ~scope ~context_var ~deadline_var ~site
    ~reject ~d2_checks:false ~success

let validity_starts_after_bound_d2 ~scope ~context_var ~deadline_var ~site ~reject
    ~d2_checks ~success =
  let* () = validate_context deadline_var in
  validity_starts_gen ~strict:true ~scope ~context_var
    ~deadline_term:(fun sp -> v sp deadline_var) ~site ~reject ~d2_checks
    ~success

(** Strict counterpart of [validity_starts_at_or_after_bound].  The effective
    interval lower endpoint must be greater than the live deadline. *)
let validity_starts_after_bound ~scope ~context_var ~deadline_var ~site ~reject
    ~success =
  let* () = validate_context deadline_var in
  validity_starts_after_bound_d2 ~scope ~context_var ~deadline_var ~site ~reject
    ~d2_checks:false ~success

(* S1 ABI migration: the outputs walk decodes the REAL Plutus V3 ledger
   shapes, not the DEF-011 teaching encoding:

   - TxOut      = Constr 0 [Address, Value, OutputDatum, Maybe ScriptRef]
                  (fields 2/3 exist but are not projected by this walk);
   - Address    = Constr 0 [Credential, Maybe StakingCredential];
   - Credential = Constr 0 [PubKeyHash] | Constr 1 [ScriptHash] — only a
                  PubKey credential (tag 0) can match [beneficiary_credential];
   - Value      = Map CurrencySymbol (Map TokenName Integer) — Ada is the
                  entry with the empty currency symbol 0x and empty token
                  name 0x; every other policy/token entry is skipped.

   The sum is over EVERY output (one row per list element): two outputs
   paying the same amount both count, including byte-identical TxOuts.
   On the Cardano ledger a transaction's outputs form a list, not a set:
   two identical outputs are legal and are distinct UTxOs distinguished
   by their index, and both pay the beneficiary. The family SPECs state
   the threshold over the paid total (e.g. valuePaidTo(ben) >= min) and
   are silent on byte-identity, so every matching output contributes
   (lane l97-paidsum: the earlier Set-semantics seen-list dedup by
   [PEqualsData] was a wrong-verdict defect on equal amounts).
   Malformed shapes fail closed: a
   non-Constr TxOut/Address/Credential, or a non-Map Value, errors the
   builtin at UPLC runtime and the validator fails; a Constr with the
   WRONG tag — a TxOut or Address other than Constr 0, or a Credential
   tag outside 0/1 — is equally rejected: the tag is checked for
   equality before any field is projected, erroring the ordinary
   [reject] rather than being decoded permissively. A Script credential
   (Constr 1) is a well-formed Credential that cannot match a PubKey
   beneficiary and skips the output without failing. *)
type bounded_value_paid_to_at_least_core_names = {
  paid_outputs_list_k : string;
  paid_outputs_list : string;
  paid_sum_identity : string;
  paid_threshold_k : string;
  paid_threshold_acc : string;
  paid_threshold_result : string;
  paid_threshold_ok : string;
  paid_loop : string;
  paid_loop_self : string;
  paid_loop_xs : string;
  paid_loop_acc : string;
  paid_loop_null_k : string;
  paid_loop_is_nil : string;
  paid_remaining : remaining_counter_names option;
  paid_advance_k : string;
  paid_adv_acc : string;
  paid_loop_tail_k : string;
  paid_loop_tail : string;
  paid_projection_head_k : string;
  paid_projection_head : string;
  (* TxOut = Constr 0 [Address, Value, ...]; a wrong tag fails closed *)
  paid_projection_txout_pair_k : string;
  paid_projection_txout_pair : string;
  paid_projection_txout_tag_k : string;
  paid_projection_txout_tag : string;
  paid_projection_txout_tag_ok_k : string;
  paid_projection_txout_tag_ok : string;
  paid_projection_txout_fields_k : string;
  paid_projection_txout_fields : string;
  paid_projection_addr_data_k : string;
  paid_projection_addr_data : string;
  paid_projection_after_addr_k : string;
  paid_projection_after_addr : string;
  paid_projection_value_data_k : string;
  paid_projection_value_data : string;
  (* Address = Constr 0 [Credential, Maybe Staking]; wrong tag fails closed *)
  paid_projection_addr_pair_k : string;
  paid_projection_addr_pair : string;
  paid_projection_addr_tag_k : string;
  paid_projection_addr_tag : string;
  paid_projection_addr_tag_ok_k : string;
  paid_projection_addr_tag_ok : string;
  paid_projection_addr_fields_k : string;
  paid_projection_addr_fields : string;
  paid_projection_cred_data_k : string;
  paid_projection_cred_data : string;
  (* Credential = Constr 0 [PubKeyHash] | Constr 1 [ScriptHash]; a tag
     outside 0/1 is not a Credential and fails closed *)
  paid_projection_cred_pair_k : string;
  paid_projection_cred_pair : string;
  paid_projection_cred_tag_k : string;
  paid_projection_cred_tag : string;
  paid_projection_cred_tag_ok_k : string;
  paid_projection_cred_tag_ok : string;
  paid_filter_cred_script_k : string;
  paid_filter_cred_script : string;
  paid_projection_cred_fields_k : string;
  paid_projection_cred_fields : string;
  paid_projection_pkh_data_k : string;
  paid_projection_pkh_data : string;
  paid_projection_pkh_k : string;
  paid_projection_pkh : string;
  paid_filter_equals_k : string;
  paid_filter_matches : string;
  (* Value = Map CS (Map TN Integer): nested distinct-walk sums the Ada entry *)
  paid_value_outer_k : string;
  paid_value_outer : string;
  paid_value_sym_loop : string;
  paid_value_sym_self : string;
  paid_value_sym_xs : string;
  paid_value_sym_acc : string;
  paid_value_sym_null_k : string;
  paid_value_sym_nil : string;
  paid_value_sym_head_k : string;
  paid_value_sym_head : string;
  paid_value_outer_tail_k : string;
  paid_value_outer_tail : string;
  paid_value_sym_data_k : string;
  paid_value_sym_data : string;
  paid_value_inner_map_k : string;
  paid_value_inner_map : string;
  paid_value_sym_k : string;
  paid_value_sym : string;
  paid_value_sym_ok_k : string;
  paid_value_sym_ok : string;
  paid_value_inner_k : string;
  paid_value_inner : string;
  paid_value_tn_loop : string;
  paid_value_tn_self : string;
  paid_value_tn_xs : string;
  paid_value_tn_acc : string;
  paid_value_tn_null_k : string;
  paid_value_tn_nil : string;
  paid_value_tn_head_k : string;
  paid_value_tn_head : string;
  paid_value_inner_tail_k : string;
  paid_value_inner_tail : string;
  paid_value_tn_data_k : string;
  paid_value_tn_data : string;
  paid_value_qty_data_k : string;
  paid_value_qty_data : string;
  paid_value_tn_k : string;
  paid_value_tn : string;
  paid_value_tn_ok_k : string;
  paid_value_tn_ok : string;
  paid_value_qty_k : string;
  paid_value_qty : string;
  paid_value_inner_add_k : string;
  paid_value_inner_acc2 : string;
  paid_value_inner_resume_k : string;
  paid_value_inner_total : string;
  paid_value_outer_add_k : string;
  paid_value_outer_acc2 : string;
  paid_value_total_k : string;
  paid_value_total : string;
  paid_sum_add_k : string;
  paid_sum_acc2 : string;
}

(* One allocator for every name the paid-value core uses, so the
   in-context and standalone entry points cannot drift apart. *)
let allocate_bounded_value_paid_names b ~loop_site ~projection_site
    ~filter_site ~sum_site ~threshold_site ~overflow_site ~bound =
  let at site role = fresh b ~role ~index:0 site in
  let loop name = at loop_site ("paid_" ^ name) in
  let proj name = at projection_site ("paid_projection_" ^ name) in
  let filt name = at filter_site ("paid_" ^ name) in
  let sum name = at sum_site ("paid_" ^ name) in
  let thr name = at threshold_site ("paid_" ^ name) in
  let* outputs_k = thr "outputs_list_k" in
  let* outputs = thr "outputs_list" in
  let* acc0 = sum "sum_identity" in
  let* threshold_k = thr "threshold_k" in
  let* threshold_acc = thr "threshold_acc" in
  let* threshold_result = thr "threshold_result" in
  let* threshold_ok = thr "threshold_ok" in
  let* loop_name = loop "loop" in
  let* self = loop "loop_self" in
  let* xs = loop "loop_xs" in
  let* acc = loop "loop_acc" in
  let* null_k = loop "loop_null_k" in
  let* is_nil = loop "loop_is_nil" in
  let* advance_k = loop "advance_k" in
  let* adv_acc = loop "advance_acc" in
  let* remaining_opt =
    match bound with
    | Walk_unbounded -> Ok None
    | Walk_at_most _ ->
        let* remaining = loop "loop_remaining" in
        let* bound_k = at overflow_site "paid_overflow_bound_k" in
        let* over_bound = at overflow_site "paid_overflow_bound" in
        let* decrement_k = loop "loop_decrement_k" in
        let* remaining2 = loop "loop_remaining2" in
        Ok (Some { remaining; remaining2; decrement_k; bound_k; over_bound })
  in
  let* tail_k = loop "loop_tail_k" in
  let* tail = loop "loop_tail" in
  let* head_k = proj "head_k" in
  let* head = proj "head" in
  let* txout_pair_k = proj "txout_pair_k" in
  let* txout_pair = proj "txout_pair" in
  let* txout_tag_k = proj "txout_tag_k" in
  let* txout_tag = proj "txout_tag" in
  let* txout_tag_ok_k = proj "txout_tag_ok_k" in
  let* txout_tag_ok = proj "txout_tag_ok" in
  let* txout_fields_k = proj "txout_fields_k" in
  let* txout_fields = proj "txout_fields" in
  let* addr_data_k = proj "addr_data_k" in
  let* addr_data = proj "addr_data" in
  let* after_addr_k = proj "after_addr_k" in
  let* after_addr = proj "after_addr" in
  let* value_data_k = proj "value_data_k" in
  let* value_data = proj "value_data" in
  let* addr_pair_k = proj "addr_pair_k" in
  let* addr_pair = proj "addr_pair" in
  let* addr_tag_k = proj "addr_tag_k" in
  let* addr_tag = proj "addr_tag" in
  let* addr_tag_ok_k = proj "addr_tag_ok_k" in
  let* addr_tag_ok = proj "addr_tag_ok" in
  let* addr_fields_k = proj "addr_fields_k" in
  let* addr_fields = proj "addr_fields" in
  let* cred_data_k = proj "cred_data_k" in
  let* cred_data = proj "cred_data" in
  let* cred_pair_k = proj "cred_pair_k" in
  let* cred_pair = proj "cred_pair" in
  let* cred_tag_k = proj "cred_tag_k" in
  let* cred_tag = proj "cred_tag" in
  let* cred_tag_ok_k = filt "cred_tag_ok_k" in
  let* cred_tag_ok = filt "cred_tag_ok" in
  let* cred_script_k = filt "cred_script_k" in
  let* cred_script = filt "cred_script" in
  let* cred_fields_k = proj "cred_fields_k" in
  let* cred_fields = proj "cred_fields" in
  let* pkh_data_k = proj "pkh_data_k" in
  let* pkh_data = proj "pkh_data" in
  let* pkh_k = proj "pkh_k" in
  let* pkh = proj "pkh" in
  let* eq_k = filt "filter_equals_k" in
  let* matches = filt "filter_matches" in
  let* value_outer_k = sum "value_outer_k" in
  let* value_outer = sum "value_outer" in
  let* value_sym_loop = sum "value_sym_loop" in
  let* value_sym_self = sum "value_sym_self" in
  let* value_sym_xs = sum "value_sym_xs" in
  let* value_sym_acc = sum "value_sym_acc" in
  let* value_sym_null_k = sum "value_sym_null_k" in
  let* value_sym_nil = sum "value_sym_nil" in
  let* value_sym_head_k = sum "value_sym_head_k" in
  let* value_sym_head = sum "value_sym_head" in
  let* value_outer_tail_k = sum "value_outer_tail_k" in
  let* value_outer_tail = sum "value_outer_tail" in
  let* value_sym_data_k = sum "value_sym_data_k" in
  let* value_sym_data = sum "value_sym_data" in
  let* value_inner_map_k = sum "value_inner_map_k" in
  let* value_inner_map = sum "value_inner_map" in
  let* value_sym_k = sum "value_sym_k" in
  let* value_sym = sum "value_sym" in
  let* value_sym_ok_k = sum "value_sym_ok_k" in
  let* value_sym_ok = sum "value_sym_ok" in
  let* value_inner_k = sum "value_inner_k" in
  let* value_inner = sum "value_inner" in
  let* value_tn_loop = sum "value_tn_loop" in
  let* value_tn_self = sum "value_tn_self" in
  let* value_tn_xs = sum "value_tn_xs" in
  let* value_tn_acc = sum "value_tn_acc" in
  let* value_tn_null_k = sum "value_tn_null_k" in
  let* value_tn_nil = sum "value_tn_nil" in
  let* value_tn_head_k = sum "value_tn_head_k" in
  let* value_tn_head = sum "value_tn_head" in
  let* value_inner_tail_k = sum "value_inner_tail_k" in
  let* value_inner_tail = sum "value_inner_tail" in
  let* value_tn_data_k = sum "value_tn_data_k" in
  let* value_tn_data = sum "value_tn_data" in
  let* value_qty_data_k = sum "value_qty_data_k" in
  let* value_qty_data = sum "value_qty_data" in
  let* value_tn_k = sum "value_tn_k" in
  let* value_tn = sum "value_tn" in
  let* value_tn_ok_k = sum "value_tn_ok_k" in
  let* value_tn_ok = sum "value_tn_ok" in
  let* value_qty_k = sum "value_qty_k" in
  let* value_qty = sum "value_qty" in
  let* value_inner_add_k = sum "value_inner_add_k" in
  let* value_inner_acc2 = sum "value_inner_acc2" in
  let* value_inner_resume_k = sum "value_inner_resume_k" in
  let* value_inner_total = sum "value_inner_total" in
  let* value_outer_add_k = sum "value_outer_add_k" in
  let* value_outer_acc2 = sum "value_outer_acc2" in
  let* value_total_k = sum "value_total_k" in
  let* value_total = sum "value_total" in
  let* add_k = sum "sum_add_k" in
  let* acc2 = sum "sum_acc2" in
  Ok
    { paid_outputs_list_k = outputs_k;
      paid_outputs_list = outputs;
      paid_sum_identity = acc0;
      paid_threshold_k = threshold_k;
      paid_threshold_acc = threshold_acc;
      paid_threshold_result = threshold_result;
      paid_threshold_ok = threshold_ok;
      paid_loop = loop_name;
      paid_loop_self = self;
      paid_loop_xs = xs;
      paid_loop_acc = acc;
      paid_loop_null_k = null_k;
      paid_loop_is_nil = is_nil;
      paid_remaining = remaining_opt;
      paid_advance_k = advance_k;
      paid_adv_acc = adv_acc;
      paid_loop_tail_k = tail_k;
      paid_loop_tail = tail;
      paid_projection_head_k = head_k;
      paid_projection_head = head;
      paid_projection_txout_pair_k = txout_pair_k;
      paid_projection_txout_pair = txout_pair;
      paid_projection_txout_tag_k = txout_tag_k;
      paid_projection_txout_tag = txout_tag;
      paid_projection_txout_tag_ok_k = txout_tag_ok_k;
      paid_projection_txout_tag_ok = txout_tag_ok;
      paid_projection_txout_fields_k = txout_fields_k;
      paid_projection_txout_fields = txout_fields;
      paid_projection_addr_data_k = addr_data_k;
      paid_projection_addr_data = addr_data;
      paid_projection_after_addr_k = after_addr_k;
      paid_projection_after_addr = after_addr;
      paid_projection_value_data_k = value_data_k;
      paid_projection_value_data = value_data;
      paid_projection_addr_pair_k = addr_pair_k;
      paid_projection_addr_pair = addr_pair;
      paid_projection_addr_tag_k = addr_tag_k;
      paid_projection_addr_tag = addr_tag;
      paid_projection_addr_tag_ok_k = addr_tag_ok_k;
      paid_projection_addr_tag_ok = addr_tag_ok;
      paid_projection_addr_fields_k = addr_fields_k;
      paid_projection_addr_fields = addr_fields;
      paid_projection_cred_data_k = cred_data_k;
      paid_projection_cred_data = cred_data;
      paid_projection_cred_pair_k = cred_pair_k;
      paid_projection_cred_pair = cred_pair;
      paid_projection_cred_tag_k = cred_tag_k;
      paid_projection_cred_tag = cred_tag;
      paid_projection_cred_tag_ok_k = cred_tag_ok_k;
      paid_projection_cred_tag_ok = cred_tag_ok;
      paid_filter_cred_script_k = cred_script_k;
      paid_filter_cred_script = cred_script;
      paid_projection_cred_fields_k = cred_fields_k;
      paid_projection_cred_fields = cred_fields;
      paid_projection_pkh_data_k = pkh_data_k;
      paid_projection_pkh_data = pkh_data;
      paid_projection_pkh_k = pkh_k;
      paid_projection_pkh = pkh;
      paid_filter_equals_k = eq_k;
      paid_filter_matches = matches;
      paid_value_outer_k = value_outer_k;
      paid_value_outer = value_outer;
      paid_value_sym_loop = value_sym_loop;
      paid_value_sym_self = value_sym_self;
      paid_value_sym_xs = value_sym_xs;
      paid_value_sym_acc = value_sym_acc;
      paid_value_sym_null_k = value_sym_null_k;
      paid_value_sym_nil = value_sym_nil;
      paid_value_sym_head_k = value_sym_head_k;
      paid_value_sym_head = value_sym_head;
      paid_value_outer_tail_k = value_outer_tail_k;
      paid_value_outer_tail = value_outer_tail;
      paid_value_sym_data_k = value_sym_data_k;
      paid_value_sym_data = value_sym_data;
      paid_value_inner_map_k = value_inner_map_k;
      paid_value_inner_map = value_inner_map;
      paid_value_sym_k = value_sym_k;
      paid_value_sym = value_sym;
      paid_value_sym_ok_k = value_sym_ok_k;
      paid_value_sym_ok = value_sym_ok;
      paid_value_inner_k = value_inner_k;
      paid_value_inner = value_inner;
      paid_value_tn_loop = value_tn_loop;
      paid_value_tn_self = value_tn_self;
      paid_value_tn_xs = value_tn_xs;
      paid_value_tn_acc = value_tn_acc;
      paid_value_tn_null_k = value_tn_null_k;
      paid_value_tn_nil = value_tn_nil;
      paid_value_tn_head_k = value_tn_head_k;
      paid_value_tn_head = value_tn_head;
      paid_value_inner_tail_k = value_inner_tail_k;
      paid_value_inner_tail = value_inner_tail;
      paid_value_tn_data_k = value_tn_data_k;
      paid_value_tn_data = value_tn_data;
      paid_value_qty_data_k = value_qty_data_k;
      paid_value_qty_data = value_qty_data;
      paid_value_tn_k = value_tn_k;
      paid_value_tn = value_tn;
      paid_value_tn_ok_k = value_tn_ok_k;
      paid_value_tn_ok = value_tn_ok;
      paid_value_qty_k = value_qty_k;
      paid_value_qty = value_qty;
      paid_value_inner_add_k = value_inner_add_k;
      paid_value_inner_acc2 = value_inner_acc2;
      paid_value_inner_resume_k = value_inner_resume_k;
      paid_value_inner_total = value_inner_total;
      paid_value_outer_add_k = value_outer_add_k;
      paid_value_outer_acc2 = value_outer_acc2;
      paid_value_total_k = value_total_k;
      paid_value_total = value_total;
      paid_sum_add_k = add_k;
      paid_sum_acc2 = acc2 }

(* D2 (lane 99 r12): the per-output element kind probe is threaded through
   [~d2_checks] like the r11 outputs-list probe: at default/O3 the raw
   unwrap stands (a non-Constr output faults unConstrData), at -O0/-O1/-O2
   it rejects by name. [b] allocates the probe binders (untouched when
   [d2_checks] is false); the three [_d2] callers pass it through.
   Lane 88 (B1): [?fail_term] runs the threshold verdict (paid below the
   minimum) on a caller continuation instead of the located reject, so a
   paid leg honors [or]/[not]/[if]; per-output shape checks, overflow and
   negative-minimum guards stay located rejects. [None] keeps the site
   bit-identical. *)
let[@warning "-16"] bounded_value_paid_to_at_least_core b ~loop_site
    ~projection_site
    ~filter_site ~sum_site ~threshold_site ~overflow_site ~outputs_data
    ~beneficiary_credential_term ~minimum_term ~bound ~reject ~overflow_reject
    ?fail_term ~success ~wrap_outputs ~d2_checks
    (names : bounded_value_paid_to_at_least_core_names) =
  (* Phase origins belong to the operations constructed here, independently
     of the frozen generated-name/evidence allocation above. In particular,
     distinct uses of the accumulator need not share its binder's origin. *)
  let loop_sp = span loop_site and projection_sp = span projection_site in
  let filter_sp = span filter_site and sum_sp = span sum_site in
  let threshold_sp = span threshold_site and overflow_sp = span overflow_site in
  (* Keep the pseudo-lambda chain raw: CPS passes recognize its binding
     syntax structurally. Its enclosing fix application supplies the phase
     origin to the whole chain; every nested operation owns its own span. *)
  let fix_term sp body =
    Cps_builder.app sp (C.TValue (C.VBuiltin "fix")) [ body ]
  in
  let outputs_k = names.paid_outputs_list_k in
  let outputs = names.paid_outputs_list in
  let acc0 = names.paid_sum_identity in
  let threshold_k = names.paid_threshold_k in
  let threshold_acc = names.paid_threshold_acc in
  let threshold_result = names.paid_threshold_result in
  let threshold_ok = names.paid_threshold_ok in
  let loop = names.paid_loop in
  let self = names.paid_loop_self in
  let xs = names.paid_loop_xs in
  let acc = names.paid_loop_acc in
  let null_k = names.paid_loop_null_k in
  let is_nil = names.paid_loop_is_nil in
  let paid_remaining = names.paid_remaining in
  let advance_k = names.paid_advance_k in
  let adv_acc = names.paid_adv_acc in
  let tail_k = names.paid_loop_tail_k in
  let tail = names.paid_loop_tail in
  let head_k = names.paid_projection_head_k in
  let head = names.paid_projection_head in
  let txout_pair_k = names.paid_projection_txout_pair_k in
  let txout_pair = names.paid_projection_txout_pair in
  let txout_tag_k = names.paid_projection_txout_tag_k in
  let txout_tag = names.paid_projection_txout_tag in
  let txout_tag_ok_k = names.paid_projection_txout_tag_ok_k in
  let txout_tag_ok = names.paid_projection_txout_tag_ok in
  let txout_fields_k = names.paid_projection_txout_fields_k in
  let txout_fields = names.paid_projection_txout_fields in
  let addr_data_k = names.paid_projection_addr_data_k in
  let addr_data = names.paid_projection_addr_data in
  let after_addr_k = names.paid_projection_after_addr_k in
  let after_addr = names.paid_projection_after_addr in
  let value_data_k = names.paid_projection_value_data_k in
  let value_data = names.paid_projection_value_data in
  let addr_pair_k = names.paid_projection_addr_pair_k in
  let addr_pair = names.paid_projection_addr_pair in
  let addr_tag_k = names.paid_projection_addr_tag_k in
  let addr_tag = names.paid_projection_addr_tag in
  let addr_tag_ok_k = names.paid_projection_addr_tag_ok_k in
  let addr_tag_ok = names.paid_projection_addr_tag_ok in
  let addr_fields_k = names.paid_projection_addr_fields_k in
  let addr_fields = names.paid_projection_addr_fields in
  let cred_data_k = names.paid_projection_cred_data_k in
  let cred_data = names.paid_projection_cred_data in
  let cred_pair_k = names.paid_projection_cred_pair_k in
  let cred_pair = names.paid_projection_cred_pair in
  let cred_tag_k = names.paid_projection_cred_tag_k in
  let cred_tag = names.paid_projection_cred_tag in
  let cred_tag_ok_k = names.paid_projection_cred_tag_ok_k in
  let cred_tag_ok = names.paid_projection_cred_tag_ok in
  let cred_script_k = names.paid_filter_cred_script_k in
  let cred_script = names.paid_filter_cred_script in
  let cred_fields_k = names.paid_projection_cred_fields_k in
  let cred_fields = names.paid_projection_cred_fields in
  let pkh_data_k = names.paid_projection_pkh_data_k in
  let pkh_data = names.paid_projection_pkh_data in
  let pkh_k = names.paid_projection_pkh_k in
  let pkh = names.paid_projection_pkh in
  let eq_k = names.paid_filter_equals_k in
  let matches = names.paid_filter_matches in
  let value_outer_k = names.paid_value_outer_k in
  let value_outer = names.paid_value_outer in
  let value_sym_loop = names.paid_value_sym_loop in
  let value_sym_self = names.paid_value_sym_self in
  let value_sym_xs = names.paid_value_sym_xs in
  let value_sym_acc = names.paid_value_sym_acc in
  let value_sym_null_k = names.paid_value_sym_null_k in
  let value_sym_nil = names.paid_value_sym_nil in
  let value_sym_head_k = names.paid_value_sym_head_k in
  let value_sym_head = names.paid_value_sym_head in
  let value_outer_tail_k = names.paid_value_outer_tail_k in
  let value_outer_tail = names.paid_value_outer_tail in
  let value_sym_data_k = names.paid_value_sym_data_k in
  let value_sym_data = names.paid_value_sym_data in
  let value_inner_map_k = names.paid_value_inner_map_k in
  let value_inner_map = names.paid_value_inner_map in
  let value_sym_k = names.paid_value_sym_k in
  let value_sym = names.paid_value_sym in
  let value_sym_ok_k = names.paid_value_sym_ok_k in
  let value_sym_ok = names.paid_value_sym_ok in
  let value_inner_k = names.paid_value_inner_k in
  let value_inner = names.paid_value_inner in
  let value_tn_loop = names.paid_value_tn_loop in
  let value_tn_self = names.paid_value_tn_self in
  let value_tn_xs = names.paid_value_tn_xs in
  let value_tn_acc = names.paid_value_tn_acc in
  let value_tn_null_k = names.paid_value_tn_null_k in
  let value_tn_nil = names.paid_value_tn_nil in
  let value_tn_head_k = names.paid_value_tn_head_k in
  let value_tn_head = names.paid_value_tn_head in
  let value_inner_tail_k = names.paid_value_inner_tail_k in
  let value_inner_tail = names.paid_value_inner_tail in
  let value_tn_data_k = names.paid_value_tn_data_k in
  let value_tn_data = names.paid_value_tn_data in
  let value_qty_data_k = names.paid_value_qty_data_k in
  let value_qty_data = names.paid_value_qty_data in
  let value_tn_k = names.paid_value_tn_k in
  let value_tn = names.paid_value_tn in
  let value_tn_ok_k = names.paid_value_tn_ok_k in
  let value_tn_ok = names.paid_value_tn_ok in
  let value_qty_k = names.paid_value_qty_k in
  let value_qty = names.paid_value_qty in
  let value_inner_add_k = names.paid_value_inner_add_k in
  let value_inner_acc2 = names.paid_value_inner_acc2 in
  let value_inner_resume_k = names.paid_value_inner_resume_k in
  let value_inner_total = names.paid_value_inner_total in
  let value_outer_add_k = names.paid_value_outer_add_k in
  let value_outer_acc2 = names.paid_value_outer_acc2 in
  let value_total_k = names.paid_value_total_k in
  let value_total = names.paid_value_total in
  let add_k = names.paid_sum_add_k in
  let acc2 = names.paid_sum_acc2 in
  let ada_symbol = bytes sum_sp (Bytes.of_string "") in
  (* Advance the outputs fold: a single shared join point
     ([advance_k] over [adv_acc]) so the remaining-counter decrement is
     emitted once, not once per path.  Every output counts (one row per
     list element): the match path adds this output's Ada and the skip
     paths (script credential, non-matching party) advance with the
     accumulator unchanged.  Parameter order after the list is
     (acc, remaining?) and the fix below wraps the body in exactly that
     order. *)
  let advance_body =
    let sp = loop_sp in
    match paid_remaining with
    | None -> Cps_builder.app sp (C.TVar self) [ v sp tail; v sp adv_acc ]
    | Some r ->
        Cps_builder.letcont sp r.decrement_k [ r.remaining2 ]
          (Cps_builder.app sp (C.TVar self)
             [ v sp tail; v sp adv_acc; v sp r.remaining2 ])
          (Cps_builder.prim sp C.PSub
             [ v sp r.remaining; i sp 1 ] r.decrement_k)
  in
  (* Sum the Ada of a ledger Value = Map CurrencySymbol (Map TokenName
     Integer), delivering the integer to [value_total_k].  Two nested
     Z-walks: the outer over currency symbols, the inner over the Ada
     symbol's token map.  Non-Ada symbols and non-Ada token names are
     skipped, not errors — a real multi-asset Value contributes exactly its
     lovelace entry (empty symbol, empty name).  A non-Map Value fails the
     [PUnMapData] builtin and the validator fails closed. *)
  (* D2 (lane 99 r14, review r13 N1): kind-probe the lovelace amount
     before its unIData, so a non-integer amount rejects by name at -O1
     instead of faulting. The probe sits on the ADA-token arm only, so
     skipped non-ADA token names never see it. At default/O3 the raw
     step stands. *)
  let qty_body_raw =
    Cps_builder.letcont sum_sp value_qty_k
      [ value_qty ]
      (Cps_builder.letcont sum_sp value_inner_add_k
         [ value_inner_acc2 ]
         (Cps_builder.app sum_sp (C.TVar value_tn_self)
            [ v sum_sp value_inner_tail;
              v sum_sp value_inner_acc2 ])
         (Cps_builder.prim sum_sp C.PAdd
            [ v sum_sp value_tn_acc; v sum_sp value_qty ]
            value_inner_add_k))
      (Cps_builder.prim sum_sp C.PUnIData
         [ v sum_sp value_qty_data ] value_qty_k)
  in
  let* qty_body_checked =
    if d2_checks then
      d2_kind_probe b sum_sp ~label:"paid_value_qty" ~value:value_qty_data
        ~want:3 ~reject qty_body_raw
    else Ok qty_body_raw
  in
  let qty_arm_raw =
    Cps_builder.letcont sum_sp value_qty_data_k
      [ value_qty_data ]
      qty_body_checked
      (Cps_builder.prim sum_sp C.PSndPair
         [ v sum_sp value_tn_head ] value_qty_data_k)
  in
  (* D2 (lane 99 r14, review r13 N1): kind-probe the token name before
     its unBData, so a non-bytes token name rejects by name at -O1
     instead of faulting. The probe runs on every token entry like the
     raw step and rejects exactly where the builtin would fault. At
     default/O3 the raw step stands. *)
  let tn_arm_raw =
    Cps_builder.letcont sum_sp value_tn_k [ value_tn ]
      (Cps_builder.letcont sum_sp value_tn_ok_k [ value_tn_ok ]
         (Cps_builder.if_ sum_sp (v sum_sp value_tn_ok)
            qty_arm_raw
            (Cps_builder.app sum_sp (C.TVar value_tn_self)
               [ v sum_sp value_inner_tail; v sum_sp value_tn_acc ]))
         (Cps_builder.prim sum_sp C.PEqualsByteString
            [ ada_symbol; v sum_sp value_tn ] value_tn_ok_k))
      (Cps_builder.prim sum_sp C.PUnBData
         [ v sum_sp value_tn_data ] value_tn_k)
  in
  let* tn_arm_checked =
    if d2_checks then
      d2_kind_probe b sum_sp ~label:"paid_value_tn" ~value:value_tn_data
        ~want:4 ~reject tn_arm_raw
    else Ok tn_arm_raw
  in
  let inner_walk_body =
    let sp = sum_sp in
    Cps_builder.letcont sp value_tn_null_k [ value_tn_nil ]
      (Cps_builder.if_ sp (v sp value_tn_nil)
         (Cps_builder.cont_app sp value_inner_resume_k [ v sp value_tn_acc ])
         (Cps_builder.letcont sp value_tn_head_k [ value_tn_head ]
            (Cps_builder.letcont sp value_inner_tail_k [ value_inner_tail ]
               (Cps_builder.letcont sp value_tn_data_k [ value_tn_data ]
                  tn_arm_checked
                  (Cps_builder.prim sp C.PFstPair
                     [ v sp value_tn_head ] value_tn_data_k))
               (Cps_builder.prim sp C.PTailList
                  [ v sp value_tn_xs ] value_inner_tail_k))
            (Cps_builder.prim sp C.PHeadList
               [ v sp value_tn_xs ] value_tn_head_k)))
      (Cps_builder.prim sp C.PNullList [ v sp value_tn_xs ] value_tn_null_k)
  in
  let inner_walk =
    let sp = sum_sp in
    fix_term sp
      (lambda value_tn_self
         (lambda value_tn_xs (lambda value_tn_acc inner_walk_body)))
  in
  (* D2 (lane 99 r14, review r13 N1): kind-probe the ADA token map
     before its unMapData, so a non-map inner value rejects by name at
     -O1 instead of faulting. The probe sits on the ADA-symbol arm only,
     so skipped non-ADA symbols never see it. At default/O3 the raw
     step stands. *)
  let ada_arm_raw =
    Cps_builder.letcont sum_sp value_inner_k
      [ value_inner ]
      (Cps_builder.let_ sum_sp value_tn_loop inner_walk
         (Cps_builder.app sum_sp (C.TVar value_tn_loop)
            [ v sum_sp value_inner; i sum_sp 0 ]))
      (Cps_builder.prim sum_sp C.PUnMapData
         [ v sum_sp value_inner_map ] value_inner_k)
  in
  let* ada_arm_checked =
    if d2_checks then
      d2_kind_probe b sum_sp ~label:"paid_value_inner" ~value:value_inner_map
        ~want:1 ~reject ada_arm_raw
    else Ok ada_arm_raw
  in
  let sym_ok_body =
    Cps_builder.letcont sum_sp value_sym_ok_k
      [ value_sym_ok ]
      (Cps_builder.if_ sum_sp (v sum_sp value_sym_ok)
         ada_arm_checked
         (Cps_builder.app sum_sp (C.TVar value_sym_self)
            [ v sum_sp value_outer_tail;
              v sum_sp value_sym_acc ]))
      (Cps_builder.prim sum_sp C.PEqualsByteString
         [ ada_symbol; v sum_sp value_sym ] value_sym_ok_k)
  in
  (* D2 (lane 99 r14, review r13 N1): kind-probe the currency symbol
     before its unBData, so a non-bytes symbol rejects by name at -O1
     instead of faulting. The probe wraps the symbol continuation and
     sits under the symbol binding, so it dominates the unwrap and runs
     on every symbol entry like the raw step. At default/O3 the raw
     step stands. *)
  let sym_raw =
    Cps_builder.letcont sum_sp value_sym_k [ value_sym ]
      (Cps_builder.letcont sum_sp value_inner_map_k
         [ value_inner_map ]
         sym_ok_body
         (Cps_builder.prim sum_sp C.PSndPair
            [ v sum_sp value_sym_head ] value_inner_map_k))
      (Cps_builder.prim sum_sp C.PUnBData
         [ v sum_sp value_sym_data ] value_sym_k)
  in
  let* sym_checked =
    if d2_checks then
      d2_kind_probe b sum_sp ~label:"paid_value_sym" ~value:value_sym_data
        ~want:4 ~reject sym_raw
    else Ok sym_raw
  in
  let outer_walk_body =
    let sp = sum_sp in
    Cps_builder.letcont sp value_sym_null_k [ value_sym_nil ]
      (Cps_builder.if_ sp (v sp value_sym_nil)
         (Cps_builder.cont_app sp value_total_k [ v sp value_sym_acc ])
         (Cps_builder.letcont sp value_sym_head_k [ value_sym_head ]
            (Cps_builder.letcont sp value_outer_tail_k [ value_outer_tail ]
               (* The inner walk finishes by resuming the outer walk with
                  the token-map total added to the symbol accumulator, so
                  [value_inner_resume_k] is in scope inside both walks. *)
               (Cps_builder.letcont sp value_inner_resume_k
                  [ value_inner_total ]
                  (Cps_builder.letcont sp value_outer_add_k
                     [ value_outer_acc2 ]
                     (Cps_builder.app sp (C.TVar value_sym_self)
                        [ v sp value_outer_tail; v sp value_outer_acc2 ])
                     (Cps_builder.prim sp C.PAdd
                        [ v sp value_sym_acc; v sp value_inner_total ]
                        value_outer_add_k))
                  (Cps_builder.letcont sp value_sym_data_k [ value_sym_data ]
                     sym_checked
                     (Cps_builder.prim sp C.PFstPair
                        [ v sp value_sym_head ] value_sym_data_k)))
               (Cps_builder.prim sp C.PTailList
                  [ v sp value_sym_xs ] value_outer_tail_k))
            (Cps_builder.prim sp C.PHeadList
               [ v sp value_sym_xs ] value_sym_head_k)))
      (Cps_builder.prim sp C.PNullList [ v sp value_sym_xs ] value_sym_null_k)
  in
  let outer_walk =
    let sp = sum_sp in
    fix_term sp
      (lambda value_sym_self
         (lambda value_sym_xs (lambda value_sym_acc outer_walk_body)))
  in
  (* Entry of the value walk: unwrap the outer Map of the output's Value.
     Lane 99 r14 (review r13 N1): the Value is kind-probed when
     [d2_checks], so a non-Map Value rejects by name at -O1 instead of
     faulting unMapData. The probe runs only on the address-match path
     (this is that path's entry), so non-matching outputs still skip the
     walk. At default/O3 the raw step stands. *)
  let value_walk_start_raw =
    let sp = sum_sp in
    Cps_builder.letcont sp value_outer_k [ value_outer ]
      (Cps_builder.let_ sp value_sym_loop outer_walk
         (Cps_builder.app sp (C.TVar value_sym_loop) [ v sp value_outer; i sp 0 ]))
      (Cps_builder.prim sp C.PUnMapData [ v sp value_data ] value_outer_k)
  in
  let* value_walk_start =
    if d2_checks then
      d2_kind_probe b sum_sp ~label:"paid_value" ~value:value_data
        ~want:1 ~reject value_walk_start_raw
    else Ok value_walk_start_raw
  in
  (* Ledger address decode: Address = Constr 0 [Credential, Maybe Staking];
     a Credential matches the beneficiary iff it is the PubKey variant
     (Constr 0) AND its hash bytes equal [beneficiary_credential].  A script
     credential (Constr 1) cannot match and simply skips the output; a tag
     outside 0/1 is not a Credential and errors (fail closed), as does a
     wrong-tag Address or TxOut Constr.
     Lane 99 r14 (review r13 N1): the credential and its hash are
     kind-probed and the address/credential field lists null-proven when
     [d2_checks], so an empty address, a non-Constr credential, an empty
     credential or a non-bytes hash rejects by name instead of faulting
     headList/unConstrData/unBData. At default/O3 the raw steps stand. *)
  (* D2 (lane 99 r14, review r13 N1): kind-probe the hash before its
     unBData, so a non-bytes hash rejects by name at -O1 instead of
     faulting. The probe wraps the hash continuation and sits under the
     hash binding, so it dominates the unwrap. At default/O3 the raw
     step stands. *)
  let* pkh_checked =
    let raw =
      Cps_builder.letcont projection_sp pkh_k [ pkh ]
        (Cps_builder.letcont filter_sp eq_k
           [ matches ]
           (Cps_builder.if_ filter_sp
              (v filter_sp matches)
              value_walk_start
              (Cps_builder.cont_app
                 filter_sp advance_k
                 [ v filter_sp acc ]))
           (Cps_builder.prim filter_sp
              C.PEqualsByteString
              [
                beneficiary_credential_term;
                v filter_sp pkh;
              ]
              eq_k))
        (Cps_builder.prim projection_sp C.PUnBData
           [ v projection_sp pkh_data ] pkh_k)
    in
    if d2_checks then
      d2_kind_probe b projection_sp ~label:"paid_pkh" ~value:pkh_data
        ~want:4 ~reject raw
    else Ok raw
  in
  let* pkh_data_checked =
    let raw =
      Cps_builder.letcont projection_sp pkh_data_k
        [ pkh_data ]
        pkh_checked
        (Cps_builder.prim projection_sp C.PHeadList
           [ v projection_sp cred_fields ] pkh_data_k)
    in
    if d2_checks then
      d2_nonempty b projection_sp ~label:"paid_cred_fields" ~xs:cred_fields
        ~reject raw
    else Ok raw
  in
  (* D2 (lane 99 r14, review r13 N1): kind-probe the credential before
     its unConstrData, so a non-Constr credential rejects by name at -O1
     instead of faulting. The probe wraps the credential continuation and
     sits under the credential binding, so it dominates the unwrap. At
     default/O3 the raw step stands. *)
  let* cred_checked =
    let raw =
      Cps_builder.letcont projection_sp cred_pair_k [ cred_pair ]
        (Cps_builder.letcont projection_sp cred_tag_k [ cred_tag ]
           (Cps_builder.letcont filter_sp cred_tag_ok_k [ cred_tag_ok ]
              (Cps_builder.if_ filter_sp (v filter_sp cred_tag_ok)
                 (Cps_builder.letcont projection_sp cred_fields_k
                    [ cred_fields ]
                    pkh_data_checked
                    (Cps_builder.prim projection_sp C.PSndPair
                       [ v projection_sp cred_pair ] cred_fields_k))
                 (Cps_builder.letcont filter_sp cred_script_k
                    [ cred_script ]
                    (Cps_builder.if_ filter_sp (v filter_sp cred_script)
                       (* Script credential: no comparable
                          hash — skip the output, do not
                          fail. *)
                       (Cps_builder.cont_app filter_sp
                          advance_k
                          [ v filter_sp acc ])
                       (Cps_builder.error filter_sp reject))
                    (Cps_builder.prim filter_sp C.PEq
                       [ v filter_sp cred_tag; i filter_sp 1 ] cred_script_k))
                 )
              (Cps_builder.prim filter_sp C.PEq
                 [ v filter_sp cred_tag; i filter_sp 0 ] cred_tag_ok_k))
           (Cps_builder.prim projection_sp C.PFstPair
              [ v projection_sp cred_pair ] cred_tag_k))
        (Cps_builder.prim projection_sp C.PUnConstrData
           [ v projection_sp cred_data ] cred_pair_k)
    in
    if d2_checks then
      d2_kind_probe b projection_sp ~label:"paid_cred" ~value:cred_data
        ~want:0 ~reject raw
    else Ok raw
  in
  let* cred_data_checked =
    let raw =
      Cps_builder.letcont projection_sp cred_data_k [ cred_data ]
        cred_checked
        (Cps_builder.prim projection_sp C.PHeadList
           [ v projection_sp addr_fields ] cred_data_k)
    in
    if d2_checks then
      d2_nonempty b projection_sp ~label:"paid_addr_fields" ~xs:addr_fields
        ~reject raw
    else Ok raw
  in
  let address_branch =
    let sp = projection_sp in
    Cps_builder.letcont sp addr_pair_k [ addr_pair ]
      (Cps_builder.letcont sp addr_tag_k [ addr_tag ]
         (Cps_builder.letcont sp addr_tag_ok_k [ addr_tag_ok ]
            (Cps_builder.if_ sp (v sp addr_tag_ok)
               (Cps_builder.letcont sp addr_fields_k [ addr_fields ]
                  cred_data_checked
                  (Cps_builder.prim sp C.PSndPair
                     [ v sp addr_pair ] addr_fields_k))
               (Cps_builder.error sp reject))
            (Cps_builder.prim sp C.PEq
               [ v sp addr_tag; i sp 0 ] addr_tag_ok_k))
         (Cps_builder.prim sp C.PFstPair [ v sp addr_pair ] addr_tag_k))
      (Cps_builder.prim sp C.PUnConstrData
         [ v sp addr_data ] addr_pair_k)
  in
  (* TxOut = Constr 0 [Address, Value, ...]: a wrong-tag TxOut Constr is
     not a TxOut and errors (fail closed) before any field is projected.
     Lane 99 r13 (review r12 N1): the TxOut fields are null-proven and
     the address is kind-probed when [d2_checks], so a field-less TxOut
     ([Constr 0 []]) or a non-Constr address rejects by name instead of
     faulting headList/unConstrData. The single [txout_fields] proof also
     covers the [after_addr] tail step (same variable, head runs first);
     [after_addr] itself is proven before the value head. At default/O3
     the raw steps stand. *)
  let* projection_unwrap =
    let sp = projection_sp in
    let* address_checked =
      if d2_checks then
        d2_kind_probe b sp ~label:"paid_addr" ~value:addr_data ~want:0
          ~reject address_branch
      else Ok address_branch
    in
    let value_step =
      Cps_builder.letcont sp value_data_k [ value_data ] address_checked
        (Cps_builder.prim sp C.PHeadList [ v sp after_addr ] value_data_k)
    in
    let* value_checked =
      if d2_checks then
        d2_nonempty b sp ~label:"paid_after_addr" ~xs:after_addr ~reject
          value_step
      else Ok value_step
    in
    let after_step =
      Cps_builder.letcont sp after_addr_k [ after_addr ] value_checked
        (Cps_builder.prim sp C.PTailList [ v sp txout_fields ] after_addr_k)
    in
    let addr_step =
      Cps_builder.letcont sp addr_data_k [ addr_data ] after_step
        (Cps_builder.prim sp C.PHeadList [ v sp txout_fields ] addr_data_k)
    in
    let* addr_checked =
      if d2_checks then
        d2_nonempty b sp ~label:"paid_txout_fields" ~xs:txout_fields ~reject
          addr_step
      else Ok addr_step
    in
    Ok
      (Cps_builder.letcont sp txout_pair_k [ txout_pair ]
         (Cps_builder.letcont sp txout_tag_k [ txout_tag ]
            (Cps_builder.letcont sp txout_tag_ok_k [ txout_tag_ok ]
               (Cps_builder.if_ sp (v sp txout_tag_ok)
                  (Cps_builder.letcont sp txout_fields_k [ txout_fields ]
                     addr_checked
                     (Cps_builder.prim sp C.PSndPair
                        [ v sp txout_pair ] txout_fields_k))
                  (Cps_builder.error sp reject))
               (Cps_builder.prim sp C.PEq
                  [ v sp txout_tag; i sp P.TxOut.constr_tag ]
                  txout_tag_ok_k))
            (Cps_builder.prim sp C.PFstPair
               [ v sp txout_pair ] txout_tag_k))
         (Cps_builder.prim sp C.PUnConstrData [ v sp head ] txout_pair_k))
  in
  (* D2: kind-probe the output element before its unConstrData, so a
     non-Constr output rejects by name instead of faulting. *)
  let* projection_branch =
    if d2_checks then
      d2_kind_probe b projection_sp ~label:"paid_output" ~value:head
        ~want:0 ~reject projection_unwrap
    else Ok projection_unwrap
  in
  (* Per-element composition.  [head] is bound outermost because the
     projection decodes it; [tail] next, because [advance_branch] recurses
     on it.  The join points sit inside their bodies: value_total_k (this
     output's Ada total, add it and advance).  The projection branch is
     the entry: every output is decoded and, on a party match, its Ada
     added — identical outputs count once each. *)
  let per_element =
    let sp = sum_sp in
    Cps_builder.letcont projection_sp head_k [ head ]
      (Cps_builder.letcont loop_sp tail_k [ tail ]
         (Cps_builder.letcont loop_sp advance_k [ adv_acc ]
            advance_body
            (Cps_builder.letcont sp value_total_k [ value_total ]
               (Cps_builder.letcont sp add_k [ acc2 ]
                  (Cps_builder.cont_app sp advance_k [ v sp acc2 ])
                  (Cps_builder.prim sp C.PAdd
                     [ v sp acc; v sp value_total ] add_k))
               projection_branch))
         (Cps_builder.prim loop_sp C.PTailList [ v loop_sp xs ] tail_k))
      (Cps_builder.prim projection_sp C.PHeadList [ v projection_sp xs ] head_k)
  in
  let overflow_term = Cps_builder.error overflow_sp overflow_reject in
  let recursive_loop_body =
    list_walk_null ~sp:loop_sp ~overflow_sp ~xs ~null_k ~is_nil
      ~on_null:(Cps_builder.cont_app threshold_sp threshold_k [ v threshold_sp acc ])
      ~on_element:per_element ~reject_term:overflow_term paid_remaining
  in
  let fix_body =
    let sp = loop_sp in
    match paid_remaining with
    | None -> fix_term sp (lambda self (lambda xs (lambda acc recursive_loop_body)))
    | Some { remaining; _ } ->
        fix_term sp
          (lambda self
             (lambda xs (lambda acc (lambda remaining recursive_loop_body))))
  in
  let start_args =
    let sp = loop_sp in
    match bound with
    | Walk_unbounded -> [ v sp outputs; v sp acc0 ]
    | Walk_at_most n -> [ v sp outputs; v sp acc0; iz sp n ]
  in
  let recursive_loop_binding =
    let sp = loop_sp in
    Cps_builder.let_ sp loop fix_body
      (Cps_builder.app sp (C.TVar loop) start_args)
  in
  let loop_body = Cps_builder.let_ sum_sp acc0 (i sum_sp 0) recursive_loop_binding in
  let output_core =
    let sp = projection_sp in
    wrap_outputs
      (Cps_builder.letcont sp outputs_k [ outputs ]
         loop_body
         (Cps_builder.prim sp C.PUnListData
            [ v sp outputs_data ] outputs_k))
  in
  (* The threshold continuation is outside the fold.  Every null branch
     jumps here with its current accumulator; the overflow branch errors
     before any head/projection of element M+1. *)
  let sp = threshold_sp in
  (* Lane 88 (B1): only the threshold verdict (paid below the minimum)
     runs [fail_term] when given; the per-output shape checks, the
     overflow and the negative-minimum guards stay located rejects, and
     builtin faults are unchanged. *)
  let threshold_mismatch =
    match fail_term with
    | Some t -> t
    | None -> Cps_builder.error sp reject
  in
  Ok
    (Cps_builder.letcont sp threshold_k [ threshold_acc ]
       (Cps_builder.letcont sp threshold_ok [ threshold_result ]
          (Cps_builder.if_ sp (v sp threshold_result) success.body
             threshold_mismatch)
          (Cps_builder.prim sp C.PLte
             [ minimum_term; v sp threshold_acc ] threshold_ok))
       output_core)

let[@warning "-16"] bounded_value_paid_to_at_least_in_context_d2 ~context
    ~beneficiary_credential ~minimum ?max_outputs ~loop_site ~projection_site
    ~filter_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~d2_checks ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_message "overflow" overflow_reject in
  let* bound =
    validate_optional_z_max ~code:"A4G-E-MAX-OUTPUTS" ~label:"max_outputs"
      ~minimum:0 max_outputs
  in
  if minimum < 0 then
    error ~code:"A4G-E-MINIMUM" "A4g minimum must be non-negative"
  else
    let* b =
      in_context_builder context ~success
        [ loop_site; projection_site; filter_site; sum_site; threshold_site;
          overflow_site ]
    in
    let* names =
      allocate_bounded_value_paid_names b ~loop_site ~projection_site
        ~filter_site ~sum_site ~threshold_site ~overflow_site ~bound
    in
    let* body =
      bounded_value_paid_to_at_least_core b
        ~loop_site ~projection_site ~filter_site ~sum_site ~threshold_site
        ~overflow_site
        ~outputs_data:context.raw_outputs
        ~beneficiary_credential_term:
          (bytes (span filter_site) beneficiary_credential)
        ~minimum_term:(i (span threshold_site) minimum)
        ~bound ~reject ~overflow_reject ?fail_term:None ~success
        ~wrap_outputs:(fun body -> body) ~d2_checks names
    in
    (* D2: kind-probe the outputs before the fold's unListData, so a
       non-list outputs rejects by name at -O0/-O1/-O2 instead of
       faulting.  At default/O3 the unwrap faults. *)
    let* body_checked =
      if d2_checks then
        d2_kind_probe b (span projection_site) ~label:"outputs"
          ~value:context.raw_outputs ~want:2 ~reject body
      else Ok body
    in
    Ok (finish ~owner:(Some context.owner) b body_checked)

let[@warning "-16"] bounded_value_paid_to_at_least_in_context ~context
    ~beneficiary_credential ~minimum ?max_outputs ~loop_site ~projection_site
    ~filter_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~success =
  bounded_value_paid_to_at_least_in_context_d2 ~context
    ~beneficiary_credential ~minimum ?max_outputs ~loop_site ~projection_site
    ~filter_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~d2_checks:false ~success

let paid_nonnegative_guard b ~minimum_var ~site ~reject body =
  let sp = span site in
  let* nonnegative_k =
    fresh b ~role:"paid_minimum_nonnegative_k" ~index:0 site
  in
  let* nonnegative =
    fresh b ~role:"paid_minimum_nonnegative" ~index:0 site
  in
  Ok
    (Cps_builder.letcont sp nonnegative_k [ nonnegative ]
       (Cps_builder.if_ sp (v sp nonnegative) body
          (Cps_builder.error sp reject))
       (Cps_builder.prim sp C.PLte [ i sp 0; v sp minimum_var ]
          nonnegative_k))

let[@warning "-16"] bounded_value_paid_to_at_least_bound_in_context_d2
    ~context ~beneficiary_var ~minimum_var ?max_outputs ~loop_site
    ~projection_site ~filter_site ~sum_site ~threshold_site ~overflow_site
    ~reject ~overflow_reject ~d2_checks ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_message "overflow" overflow_reject in
  let* () = validate_context beneficiary_var in
  let* () = validate_context minimum_var in
  let* bound =
    validate_optional_z_max ~code:"A4G-E-MAX-OUTPUTS" ~label:"max_outputs"
      ~minimum:0 max_outputs
  in
  let* b =
    in_context_builder context ~success
      [ loop_site; projection_site; filter_site; sum_site; threshold_site;
        overflow_site ]
  in
  let* names =
    allocate_bounded_value_paid_names b ~loop_site ~projection_site
      ~filter_site ~sum_site ~threshold_site ~overflow_site ~bound
  in
  let sp = span threshold_site in
  let* core =
    bounded_value_paid_to_at_least_core b
      ~loop_site ~projection_site ~filter_site ~sum_site ~threshold_site
      ~overflow_site
      ~outputs_data:context.raw_outputs
      ~beneficiary_credential_term:(v (span filter_site) beneficiary_var)
      ~minimum_term:(v sp minimum_var) ~bound ~reject ~overflow_reject
      ?fail_term:None ~success ~wrap_outputs:(fun body -> body) ~d2_checks
      names
  in
  (* D2: kind-probe the outputs before the fold's unListData, so a
     non-list outputs rejects by name at -O0/-O1/-O2 instead of
     faulting.  At default/O3 the unwrap faults. *)
  let* core_checked =
    if d2_checks then
      d2_kind_probe b (span projection_site) ~label:"outputs"
        ~value:context.raw_outputs ~want:2 ~reject core
    else Ok core
  in
  let* body =
    paid_nonnegative_guard b ~minimum_var ~site:threshold_site ~reject
      core_checked
  in
  Ok (finish ~owner:(Some context.owner) b body)

let[@warning "-16"] bounded_value_paid_to_at_least_bound_in_context ~context
    ~beneficiary_var ~minimum_var ?max_outputs ~loop_site ~projection_site
    ~filter_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~success =
  bounded_value_paid_to_at_least_bound_in_context_d2 ~context
    ~beneficiary_var ~minimum_var ?max_outputs ~loop_site ~projection_site
    ~filter_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~d2_checks:false ~success

let[@warning "-16"] bounded_value_paid_to_at_least_d2 ~scope ~context_var
    ~beneficiary_credential ~minimum ?max_outputs ~d2_checks
    ~loop_site ~projection_site ~filter_site ~sum_site ~threshold_site
    ~overflow_site ~reject ~overflow_reject ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_message "overflow" overflow_reject in
  let* () = validate_scope scope in
  let* bound =
    validate_optional_max ~code:"A4G-E-MAX-OUTPUTS" ~label:"max_outputs"
      ~minimum:0 max_outputs
  in
  if minimum < 0 then
    error ~code:"A4G-E-MINIMUM" "A4g minimum must be non-negative"
  else
    let* b =
      builder ~scope ~context_var ~success
        [ loop_site; projection_site; filter_site; sum_site; threshold_site;
          overflow_site ]
    in
    let sp = span threshold_site in
    let* at2_k = fresh b ~role:"paid_outputs_at2_k" ~index:0 loop_site in
    let* at2 = fresh b ~role:"paid_outputs_at2" ~index:0 loop_site in
    let* outputs_data_k = fresh b ~role:"paid_outputs_data_k" ~index:0 projection_site in
    let* outputs_data = fresh b ~role:"paid_outputs_data" ~index:0 projection_site in
    let* names =
      allocate_bounded_value_paid_names b ~loop_site ~projection_site
        ~filter_site ~sum_site ~threshold_site ~overflow_site ~bound
    in

    let* cn = context_names b loop_site in
    let* output_tail = tails b loop_site ~from_var:cn.ti_fields ~n:P.TxInfo.outputs ~k:at2_k in
    (* D2: kind-probe the outputs before the fold's unListData, so a
       non-list outputs rejects by name at -O0/-O1/-O2 instead of
       faulting.  The binders are preallocated here because the probe
       must sit inside the pure [wrap_outputs] closure, after the
       outputs are bound; the preferred names match
       [d2_kind_probe ~label:"outputs"].  At default/O3 nothing is
       allocated and the closure is unchanged. *)
    let* outputs_probe =
      if d2_checks then
        let* kind_k =
          fresh_private b ~preferred:"a4g0d2_outputs_kind_k"
        in
        let* kind = fresh_private b ~preferred:"a4g0d2_outputs_kind" in
        Ok (Some (kind_k, kind))
      else Ok None
    in
    let wrap_outputs body =
      let probed =
        match outputs_probe with
        | None -> body
        | Some (kind_k, kind) ->
            d2_kind_check (span projection_site) ~kind_k ~kind
              ~value:outputs_data ~want:2 ~reject body
      in
      Cps_builder.letcont (span loop_site) at2_k [ at2 ]
        (Cps_builder.letcont (span projection_site) outputs_data_k [ outputs_data ] probed
           (Cps_builder.prim (span projection_site) C.PHeadList
              [ v (span projection_site) at2 ] outputs_data_k))
        output_tail
    in
    let* core =
      bounded_value_paid_to_at_least_core b
        ~loop_site ~projection_site ~filter_site ~sum_site ~threshold_site
        ~overflow_site ~outputs_data
        ~beneficiary_credential_term:(bytes (span filter_site) beneficiary_credential)
        ~minimum_term:(i sp minimum) ~bound ~reject
        ~overflow_reject ?fail_term:None ~success ~wrap_outputs ~d2_checks
        names
    in
    let* body =
      wrap_context b loop_site cn ~d2_checks ~reject ~txinfo_validation:None
        ~body:core
    in
    Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = threshold_site;
           guard_reject = reject; guard_purpose = Guard_spending;
           map_generated_names = false })

(** Envelope sharing: when [~ti_fields_var] names a variable already bound
    to the TxInfo fields list (decoded from the same context upstream),
    the walk projects outputs off that variable instead of decoding the
    ScriptContext and TxInfo envelopes a second time. The caller
    guarantees the envelope: with the ledger checks on, the upstream
    decode proves the same tag, arity and length the skipped walk would;
    with ledger-context (or txinfo-arity) off, the skipped checks are the
    ledger-envelope checks the flag drops. No other caller passes it, so
    every existing call keeps the previous term bit-identical. *)
let[@warning "-16"] bounded_value_paid_to_at_least ~scope ~context_var
    ~beneficiary_credential ~minimum ?max_outputs ~loop_site ~projection_site
    ~filter_site ~sum_site ~threshold_site ~overflow_site ~reject
    ~overflow_reject ~success =
  bounded_value_paid_to_at_least_d2 ~scope ~context_var
    ~beneficiary_credential ~minimum ?max_outputs ~d2_checks:false
    ~loop_site ~projection_site ~filter_site ~sum_site ~threshold_site
    ~overflow_site ~reject ~overflow_reject ~success

let[@warning "-16"] bounded_value_paid_to_at_least_bound_d2 ~scope ~context_var
    ~beneficiary_var ~minimum_var ?max_outputs ?ti_fields_var ~d2_checks
    ~loop_site ~projection_site ~filter_site ~sum_site ~threshold_site
    ~overflow_site ~reject ~overflow_reject ?fail_term ~success =
  let* () = validate_message "reject" reject in
  let* () = validate_message "overflow" overflow_reject in
  let* () = validate_scope scope in
  let* () = validate_context beneficiary_var in
  let* () = validate_context minimum_var in
  let* bound =
    validate_optional_max ~code:"A4G-E-MAX-OUTPUTS" ~label:"max_outputs"
      ~minimum:0 max_outputs
  in
  let* b =
    builder ~scope ~context_var ~success
      [ loop_site; projection_site; filter_site; sum_site; threshold_site;
        overflow_site ]
  in
  let sp = span threshold_site in
  let* at2_k = fresh b ~role:"paid_outputs_at2_k" ~index:0 loop_site in
  let* at2 = fresh b ~role:"paid_outputs_at2" ~index:0 loop_site in
  let* outputs_data_k =
    fresh b ~role:"paid_outputs_data_k" ~index:0 projection_site
  in
  let* outputs_data =
    fresh b ~role:"paid_outputs_data" ~index:0 projection_site
  in
  let* names =
    allocate_bounded_value_paid_names b ~loop_site ~projection_site
      ~filter_site ~sum_site ~threshold_site ~overflow_site ~bound
  in
  let* cn = context_names b loop_site in
  let* output_tail =
    tails b loop_site
      ~from_var:(match ti_fields_var with Some v -> v | None -> cn.ti_fields)
      ~n:P.TxInfo.outputs ~k:at2_k
  in
  (* D2: kind-probe the outputs before the fold's unListData, so a
     non-list outputs rejects by name at -O0/-O1/-O2 instead of
     faulting.  The binders are preallocated here because the probe
     must sit inside the pure [wrap_outputs] closure, after the
     outputs are bound; the preferred names match
     [d2_kind_probe ~label:"outputs"].  At default/O3 nothing is
     allocated and the closure is unchanged. *)
  let* outputs_probe =
    if d2_checks then
      let* kind_k =
        fresh_private b ~preferred:"a4g0d2_outputs_kind_k"
      in
      let* kind = fresh_private b ~preferred:"a4g0d2_outputs_kind" in
      Ok (Some (kind_k, kind))
    else Ok None
  in
  let wrap_outputs body =
    let probed =
      match outputs_probe with
      | None -> body
      | Some (kind_k, kind) ->
          d2_kind_check (span projection_site) ~kind_k ~kind
            ~value:outputs_data ~want:2 ~reject body
    in
    Cps_builder.letcont (span loop_site) at2_k [ at2 ]
      (Cps_builder.letcont (span projection_site) outputs_data_k [ outputs_data ] probed
         (Cps_builder.prim (span projection_site) C.PHeadList
            [ v (span projection_site) at2 ] outputs_data_k))
      output_tail
  in
  let* core =
    bounded_value_paid_to_at_least_core b
      ~loop_site ~projection_site ~filter_site ~sum_site ~threshold_site
      ~overflow_site ~outputs_data
      ~beneficiary_credential_term:(v (span filter_site) beneficiary_var)
      ~minimum_term:(v sp minimum_var) ~bound ~reject ~overflow_reject
      ?fail_term ~success ~wrap_outputs ~d2_checks names
  in
  let* guarded =
    paid_nonnegative_guard b ~minimum_var ~site:threshold_site ~reject core
  in
  let* body =
    match ti_fields_var with
    | Some _ -> Ok guarded
    | None ->
        wrap_context b loop_site cn ~d2_checks ~reject ~txinfo_validation:None
          ~body:guarded
  in
  Ok
    (finish b body
       ~spending_guard:
         { guard_context_var = context_var; guard_site = threshold_site;
           guard_reject = reject; guard_purpose = Guard_spending;
           map_generated_names = false })

let[@warning "-16"] bounded_value_paid_to_at_least_bound ~scope ~context_var
    ~beneficiary_var ~minimum_var ?max_outputs ?ti_fields_var ~loop_site
    ~projection_site ~filter_site ~sum_site ~threshold_site ~overflow_site
    ~reject ~overflow_reject ?fail_term ~success =
  bounded_value_paid_to_at_least_bound_d2 ~scope ~context_var
    ~beneficiary_var ~minimum_var ?max_outputs ?ti_fields_var
    ~d2_checks:false ~loop_site ~projection_site ~filter_site ~sum_site
    ~threshold_site ~overflow_site ~reject ~overflow_reject ?fail_term
    ~success

(* ------------------------------------------------------------------ *)
(* S-02: the ScriptInfo purpose gate.                                   *)
(*                                                                      *)
(* The gate itself lives in [Purpose_gate] so the same code also guards *)
(* the hand-built residuals in [Residual_sc_pred]. Keeping a private     *)
(* copy here is what let 28 of 44 shipped sources go ungated.           *)
(* ------------------------------------------------------------------ *)

let purpose_of_guard = function
  | Guard_spending -> Purpose_gate.Spending
  | Guard_minting -> Purpose_gate.Minting
  | Guard_rewarding -> Purpose_gate.Rewarding
  | Guard_certifying -> Purpose_gate.Certifying
  | Guard_voting -> Purpose_gate.Voting
  | Guard_proposing -> Purpose_gate.Proposing

let[@warning "-16"] spending_gate ~sp ~context_var ~reject ~purpose ~payload
    ~spent_ref ?reject_term_opt ~(body : C.term) =
  Purpose_gate.gate_term_core ~sp ~context_var ~reject ~reject_tag:reject
    ~payload ~purpose:(purpose_of_guard purpose)
    ~spent_ref:
      (Option.map (fun (site, message) -> (span site, message)) spent_ref)
    ?reject_term_opt ~body

(* Lane 63: [~payload:true] discharges the recorded guard with the
   ScriptInfo payload checks fused into the same walk (the lane-61
   separate pre-walk, removed at the call site), instead of wrapping the
   discharged program in a second walk. [~skip_guard:true] discharges
   nothing: the caller proves the purpose through an outer policy gate
   that already covers tag, arity and payload (CardaLog FC05/FC06), so
   the inner walk would be dead code. Both default to the established
   single-gate discharge. Lane 96 r4 (ruling 18 opt-out):
   [~ledger_checks:`Purpose_tag_only] discharges the recorded guard
   with only the purpose tag proven (raw context/ScriptInfo projection
   plus the tag equality); every other envelope, arity, payload and
   spent-reference check is dropped. [~payload:true] with
   [`Purpose_tag_only] is a programming error. *)
(* Lane 88 (B1): [?guard_reject_term] runs the given continuation on
   every purpose-guard failure instead of the located error, so a guarded
   leg honors [or]/[not]/[if] exactly like the signer leg does (a guard
   failure means the leg cannot hold in this purpose). [None] (the default)
   discharges the guard exactly as before. With [`Purpose_tag_only] a
   [Some] reject term is a programming error. *)
let[@warning "-16"] term ?(payload = false) ?(skip_guard = false)
    ?(ledger_checks : ledger_checks = `All) ?guard_reject_term
    (fragment : fragment) =
  match fragment.owner with
  | None -> (
      (* S-02: discharge the recorded Spending guard exactly once, here, where
         the program is finalized. In-context fragments never reach this. *)
      match fragment.spending_guard with
      | None when fragment.decoded_context <> None ->
          (* S-02 fail-closed: this fragment decoded a ScriptContext but
             recorded no purpose gate. Emitting it would produce a residual
             that accepts any script purpose.

             Unreachable through the public API today, because
             with_decoded_context and with_projected_context — the only
             ways to set decoded_context — always record a guard. It is
             kept as a backstop: it converts a future entry point that
             decodes a context and forgets the gate from a silently
             permissive validator into a build failure. *)
          invalid_arg "A4G-E-UNGATED-CONTEXT"
      | None when fragment.spent_ref <> None ->
          (* S-02 fail-closed twin of the guard backstop above: a recorded
             spent-reference intent with no purpose gate to fuse into is a
             programming error, not an unchecked program. *)
          invalid_arg "A4G-E-UNGATED-CONTEXT"
      | None -> fragment.body
      | Some _ when skip_guard ->
          if fragment.spent_ref <> None then
            invalid_arg
              "Residual_sc_fragment.term: spent_ref needs the gate \
               (skip_guard drops the discharge it fuses into)";
          fragment.body
      | Some guard -> (
          (* Lane 96 r4 item 2b: a recorded spent-reference intent is
             discharged fused into the gate walk. It needs the Spending
             gate itself (never skipped, never tag-only): anything else
             is a programming error, failed here rather than silently
             discharging without the recorded check. *)
          (match fragment.spent_ref with
           | None -> ()
           | Some _ -> (
               (match ledger_checks with
                | `Purpose_tag_only ->
                    invalid_arg
                      "Residual_sc_fragment.term: spent_ref with \
                       Purpose_tag_only";
                | `All -> ());
               if guard.guard_purpose <> Guard_spending then
                 invalid_arg
                   "Residual_sc_fragment.term: spent_ref requires a \
                    Spending guard"));
          (match guard_reject_term with
           | Some _ -> (
               match ledger_checks with
               | `Purpose_tag_only ->
                   invalid_arg
                     "Residual_sc_fragment.term: guard_reject_term with \
                      Purpose_tag_only";
               | `All -> ())
           | None -> ());
          match ledger_checks with
          | `All ->
              spending_gate ~sp:(span guard.guard_site)
                ~context_var:guard.guard_context_var
                ~reject:guard.guard_reject ~purpose:guard.guard_purpose
                ~payload ~spent_ref:fragment.spent_ref
                ?reject_term_opt:guard_reject_term ~body:fragment.body
          | `Purpose_tag_only ->
              if payload then
                invalid_arg
                  "Residual_sc_fragment.term: payload with \
                   Purpose_tag_only";
              Purpose_gate.gate_term_tag_only ~sp:(span guard.guard_site)
                ~context_var:guard.guard_context_var
                ~reject:guard.guard_reject
                ~reject_tag:guard.guard_reject
                ~purpose:(purpose_of_guard guard.guard_purpose)
                ~body:fragment.body))
  | Some _ -> invalid_arg "A4G-E-UNWRAPPED-CONTEXT"

let to_source_map_locs ~output_file (fragment : fragment) =
  match fragment.owner with
  | Some _ ->
      error ~code:"A4G-E-UNWRAPPED-CONTEXT"
        "A4g owned fragment must be closed before source-map conversion"
  | None ->
      if String.trim output_file = "" then
        error ~code:"A4G-E-OUTPUT-FILE" "A4g output_file must not be empty"
      else
        (* [declare_purpose] records its guard before [term] inserts the shared
           purpose-gate wrapper. Predict the exact collision-free wrapper
           names from the same body so even a purpose-only validator has real
           generated names mapped to the declared source site. *)
        let purpose_gate_evidence =
          match fragment.spending_guard with
          | None -> []
          | Some guard when guard.map_generated_names ->
              List.map
                (fun name ->
                  { name; loc = guard.guard_site.loc; use_site = true })
                (Purpose_gate_names.for_body ~body:fragment.body)
          | Some _ -> []
        in
        let evidence = fragment.evidence @ purpose_gate_evidence in
        let loc_map = List.map (fun e -> (e.name, e.loc)) evidence in
        let use_locs =
          List.filter_map
            (fun e -> if e.use_site then Some (e.name, e.loc) else None)
            evidence
        in
        let use_site_names =
          List.filter_map (fun e -> if e.use_site then Some e.name else None)
            evidence
        in
        Ok Backend_input.{ loc_map; use_locs; use_site_names; output_file }
