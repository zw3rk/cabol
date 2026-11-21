(* Installed API compatibility + legacy compile pins for FL-W2.
   Built only inside a fresh temp directory by test_fl_w2_installed_client.
   Pins exact base 334beefb2 public types (optional labels included) and
   Narrowing/Script_argument.compile Invalid_argument strings. *)

module Surface = Cabol_karda.Surface
module Narrowing = Cabol_karda.Narrowing
module Script_argument = Cabol_karda.Script_argument
module Syntax = Cabol_karda.Syntax
module Typed = Cabol_karda.Typed
module Family_policy = Cabol_karda.Family_policy
module Fc01_live = Cabol_karda.Fc01_live
module Fc05_live = Cabol_karda.Fc05_live
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts

(* ---- Exact public value types (334beefb2 + compile_located) ---- *)

let (_ : string) = Surface.public_fc03_guard_id
let (_ : string) = Surface.public_fc03_default_path
let (_ : string) = Surface.public_fc01_guard_id
let (_ : string) = Surface.public_fc05_output_guard_id
let (_ : string) = Surface.public_fc05_signer_guard_id

let (_ : string -> (Surface.vector_sc_legs, string) result) =
  Surface.parse_vector_sc_legs

let (_ : string -> (Surface.vector_sc, string) result) = Surface.parse_vector_sc

let (_ :
      ?name:string ->
      ?residual_mode:Arts.residual_mode ->
      Surface.vector_sc ->
      Compile.compile_outcome) =
  Surface.compile_vector_sc

let (_ :
      ?name:string ->
      ?residual_mode:Arts.residual_mode ->
      ?path:string ->
      Surface.vector_sc_legs ->
      Compile.compile_outcome) =
  Surface.compile_vector_sc_legs

(* R4P1K capability flip (KRD-29): the deployment sidecar option joined
       compile_auto — this pin names the new exact installed type. *)
let (_ :
      ?name:string ->
      ?path:string ->
      ?fc01_specialization:Fc01_live.specialization ->
      ?fc05_specialization:Fc05_live.specialization ->
      ?residual_mode:Arts.residual_mode ->
      ?params_sidecar:string * string ->
      string ->
      Compile.compile_outcome) =
  Surface.compile_auto

let (_ :
      ?name:string ->
      ?path:string ->
      ?fc01_specialization:Fc01_live.specialization ->
      ?fc05_specialization:Fc05_live.specialization ->
      ?residual_mode:Arts.residual_mode ->
      string ->
      Compile.compile_outcome) =
  Surface.compile_located

let (_ : Syntax.program -> Surface.canonical_route) = Surface.canonical_route

let (_ : string -> bytes option) = Surface.decode_hex

let (_ : string) = Surface.vector_shape_error

let (_ : Syntax.program -> Family_policy.legs option) = Surface.family_policy_of

let (_ :
      ?name:string ->
      ?path:string ->
      ?fc01_specialization:Fc01_live.specialization ->
      ?fc05_specialization:Fc05_live.specialization ->
      ?residual_mode:Arts.residual_mode ->
      ?params_sidecar:string * string ->
      string ->
      Compile.compile_outcome) =
  Surface.compile_without_header

let (_ :
      path:string ->
      residual_mode:Arts.residual_mode ->
      Surface.vector_sc_legs ->
      Compile.compile_outcome) =
  Surface.compile_minting_legs

let (_ :
      path:string ->
      residual_mode:Arts.residual_mode ->
      Surface.vector_sc_legs ->
      Compile.compile_outcome) =
  Surface.compile_redeemer_legs

let (_ :
      path:string ->
      residual_mode:Arts.residual_mode ->
      Surface.vector_sc_legs ->
      Compile.compile_outcome) =
  Surface.compile_datum_deadline_legs

let (_ :
      ?residual_mode:Arts.residual_mode ->
      path:string ->
      Family_policy.legs ->
      Compile.compile_outcome) =
  Surface.compile_family_datum_bound

let (_ : string -> (Narrowing.split option, Typed.error) result) = Narrowing.split

let (_ :
      ?redeemer_fields:Narrowing.constr_field list ->
      Narrowing.split ->
      Syntax.program ->
      (unit, Typed.error) result) =
  Narrowing.typecheck_program

let (_ : path:string -> Narrowing.split -> Compile.compile_outcome) =
  Narrowing.compile

let (_ : string -> (Script_argument.split option, Typed.error) result) =
  Script_argument.split

let (_ : path:string -> Script_argument.split -> Compile.compile_outcome) =
  Script_argument.compile

(* Construct/pattern-match public record and variant shapes.
   Every variant payload and every vector_sc_legs field is constructed and
   destructured at a concrete type so fatal warning 8 catches drift. *)
let (_ : Surface.vector_sc) =
  match (Surface.Vec_signer "x" : Surface.vector_sc) with
  | Vec_signer s ->
      let (_ : string) = s in
      Vec_signer s
  | Vec_paid _ | Vec_valid _ | Vec_signer_count _ -> assert false

let (_ : Surface.vector_sc) =
  match (Surface.Vec_paid ("addr", 1) : Surface.vector_sc) with
  | Vec_paid (a, n) ->
      let (_ : string) = a in
      let (_ : int) = n in
      Vec_paid (a, n)
  | Vec_signer _ | Vec_valid _ | Vec_signer_count _ -> assert false

let (_ : Surface.vector_sc) =
  match (Surface.Vec_valid 42 : Surface.vector_sc) with
  | Vec_valid n ->
      let (_ : int) = n in
      Vec_valid n
  | Vec_signer _ | Vec_paid _ | Vec_signer_count _ -> assert false

let (_ : Surface.vector_sc) =
  match
    (Surface.Vec_signer_count { threshold = 2; authorized = [ "a"; "b" ]
      } : Surface.vector_sc)
  with
  | Vec_signer_count { threshold; authorized } ->
      let (_ : int) = threshold in
      let (_ : string list) = authorized in
      Vec_signer_count { threshold; authorized }
  | Vec_signer _ | Vec_paid _ | Vec_valid _ -> assert false

let vector_sc_legs_pin : Surface.vector_sc_legs =
  {
    signers = ([ "ben" ] : string list);
    valid = (Some 1 : int option);
    paid = (Some ("addr", 2) : (string * int) option);
    signer_count = (Some (2, [ "a"; "b" ]) : (int * string list) option);
    redeemer_message = (Some "hi" : string option);
    redeemer_sha256 = (Some "deadbeef" : string option);
    valid_from_datum = (false : bool);
    mint_one = (Some (1, "policy") : (int * string) option);
    authority = (Some (0, "tx", "h", 1) : (int * string * string * int) option);
    vacuous = (false : bool);
    mode =
      (Some (Arts.Residual, 1)
        : (Arts.residual_mode * int) option);
  }

let (_ : Surface.vector_sc_legs) =
  match vector_sc_legs_pin with
  | {
   signers;
   valid;
   paid;
   signer_count;
   redeemer_message;
   redeemer_sha256;
   valid_from_datum;
   mint_one;
   authority;
   vacuous;
   mode;
  } ->
      let (_ : string list) = signers in
      let (_ : int option) = valid in
      let (_ : (string * int) option) = paid in
      let (_ : (int * string list) option) = signer_count in
      let (_ : string option) = redeemer_message in
      let (_ : string option) = redeemer_sha256 in
      let (_ : bool) = valid_from_datum in
      let (_ : (int * string) option) = mint_one in
      let (_ : (int * string * string * int) option) = authority in
      let (_ : bool) = vacuous in
      let (_ : (Arts.residual_mode * int) option) = mode in
      vector_sc_legs_pin

let (_ : Surface.canonical_route) =
  match (`Fc03 : Surface.canonical_route) with
  | `Fc01 | `Fc03 | `Fc05 | `Array_live | `Value_view | `Unsupported as r -> r

(* ---- Array_live public vals (334beefb2 mli; fatal w8) ---- *)

module Array_live = Cabol_karda.Array_live

let (_ :
      path:string ->
      guard_id:string ->
      ?maximum:Z.t ->
      string ->
      (Array_live.plan, Typed.error) result) =
  Array_live.lower_source

let (_ : Array_live.plan -> (Array_live.compiled, Typed.error) result) =
  Array_live.compile

let (_ : Array_live.plan -> Cabol_karda.Array_ir.plan) = Array_live.array_plan

let (_ : Array_live.plan -> Typed.checked_program) = Array_live.checked_program

let (_ : Array_live.plan -> string) = Array_live.source

let (_ : Array_live.plan -> string) = Array_live.path

let (_ : Array_live.compiled -> Arts.t) = Array_live.artifact

let (_ : Array_live.compiled -> Array_live.plan) = Array_live.plan

let (_ : Typed.error -> string) = Array_live.string_of_error

let (_ :
      ?guard_id:string ->
      ?maximum:Z.t ->
      Syntax.program ->
      bool) =
  Array_live.recognises_program

let (_ : string -> bool) = Array_live.family_policy_declines

(* Abstract plan/compiled flow: only public accessors; no field projection. *)
let _array_live_abstract_flow (src : string) =
  match Array_live.lower_source ~path:"pin.karda" ~guard_id:"pin" src with
  | Error e ->
      let (_ : string) = Array_live.string_of_error e in
      ()
  | Ok plan -> (
      let (_ : string) = Array_live.path plan in
      let (_ : string) = Array_live.source plan in
      let (_ : Typed.checked_program) = Array_live.checked_program plan in
      let (_ : Cabol_karda.Array_ir.plan) = Array_live.array_plan plan in
      match Array_live.compile plan with
      | Error e ->
          let (_ : string) = Array_live.string_of_error e in
          ()
      | Ok compiled ->
          let (_ : Arts.t) = Array_live.artifact compiled in
          let (_ : Array_live.plan) = Array_live.plan compiled in
          ())

(* ---- Narrowing public types: every constructor + every record field ---- *)

module L = Cabol_common.Ledger_v3

let (_ : Narrowing.target) =
  match Narrowing.Decl_v3 with
  | Decl_v1 | Decl_v2 | Decl_v3 as t -> t

(* element is an alias of Ledger_v3.element — pin via alias + exhaustive match *)
let (_ : Narrowing.element) = (L.PubKeyHash : Narrowing.element)

let (_ : Narrowing.element) =
  match (L.PubKeyHash : Narrowing.element) with
  | L.Bytes | L.Integer | L.Data | L.PubKeyHash | L.CurrencySymbol | L.PosixTime
  | L.Lovelace | L.Address | L.Value as e ->
      e

let narrowing_rfield : Narrowing.rfield =
  {
    name = "beneficiary";
    element = L.PubKeyHash;
    line = 1;
    column = 1;
  }

let (_ : Narrowing.rfield) =
  match narrowing_rfield with
  | { name; element; line; column } ->
      let (_ : string) = name in
      let (_ : Narrowing.element) = element in
      let (_ : int) = line in
      let (_ : int) = column in
      narrowing_rfield

let narrowing_record : Narrowing.record_decl =
  { record_name = "VestingDatum"; fields = [ narrowing_rfield ]; line = 1 }

let (_ : Narrowing.record_decl) =
  match narrowing_record with
  | { record_name; fields; line } ->
      let (_ : string) = record_name in
      let (_ : Narrowing.rfield list) = fields in
      let (_ : int) = line in
      narrowing_record

let narrowing_constr_field : Narrowing.constr_field = narrowing_rfield

let (_ : Narrowing.constr_field) =
  match narrowing_constr_field with
  | { name; element; line; column } ->
      let (_ : string) = name in
      let (_ : Narrowing.element) = element in
      let (_ : int) = line in
      let (_ : int) = column in
      narrowing_constr_field

let narrowing_constr : Narrowing.constr_decl =
  {
    constr_name = "Claim";
    tag = 0;
    constr_fields = [ narrowing_constr_field ];
    line = 1;
  }

let (_ : Narrowing.constr_decl) =
  match narrowing_constr with
  | { constr_name; tag; constr_fields; line } ->
      let (_ : string) = constr_name in
      let (_ : int) = tag in
      let (_ : Narrowing.constr_field list) = constr_fields in
      let (_ : int) = line in
      narrowing_constr

let narrowing_arg : Narrowing.arg_narrowing =
  {
    bound = "d";
    record = narrowing_record;
    subject = `Datum;
    line = 1;
  }

let (_ : Narrowing.arg_narrowing) =
  match narrowing_arg with
  | { bound; record; subject; line } ->
      let (_ : string) = bound in
      let (_ : Narrowing.record_decl) = record in
      let (_ : [ `Datum | `Redeemer ]) =
        match subject with `Datum | `Redeemer as s -> s
      in
      let (_ : int) = line in
      narrowing_arg

let narrowing_split : Narrowing.split =
  {
    target = Decl_v3;
    arg_name = "ctx";
    arg_line = 1;
    records = [ narrowing_record ];
    constrs = [ narrowing_constr ];
    script_variant = "Spending";
    script_bind = "s";
    script_line = 1;
    arg_narrowings = [ narrowing_arg ];
    body = "";
    first_line = 1;
  }

let (_ : Narrowing.split) =
  match narrowing_split with
  | {
   target;
   arg_name;
   arg_line;
   records;
   constrs;
   script_variant;
   script_bind;
   script_line;
   arg_narrowings;
   body;
   first_line;
  } ->
      let (_ : Narrowing.target) = target in
      let (_ : string) = arg_name in
      let (_ : int) = arg_line in
      let (_ : Narrowing.record_decl list) = records in
      let (_ : Narrowing.constr_decl list) = constrs in
      let (_ : string) = script_variant in
      let (_ : string) = script_bind in
      let (_ : int) = script_line in
      let (_ : Narrowing.arg_narrowing list) = arg_narrowings in
      let (_ : string) = body in
      let (_ : int) = first_line in
      narrowing_split

(* ---- Script_argument public types: every constructor + every field ---- *)

let (_ : Script_argument.target) =
  match Script_argument.Decl_v3 with
  | Decl_v1 | Decl_v2 | Decl_v3 as t -> t

let (_ : Script_argument.purpose) =
  match Script_argument.Decl_spending with
  | Decl_spending | Decl_minting as p -> p

let (_ : Script_argument.element) =
  match Script_argument.Ele_payment_key_hash with
  | Ele_payment_key_hash | Ele_posix_time | Ele_lovelace | Ele_integer
  | Ele_string as e ->
      e

let sa_field : Script_argument.field =
  {
    name = "beneficiary";
    element = Ele_payment_key_hash;
    line = 1;
    column = 1;
  }

let (_ : Script_argument.field) =
  match sa_field with
  | { name; element; line; column } ->
      let (_ : string) = name in
      let (_ : Script_argument.element) = element in
      let (_ : int) = line in
      let (_ : int) = column in
      sa_field

let (_ : Script_argument.datum_decl) =
  match Script_argument.Datum_ignored with
  | Datum_ignored | Datum_record _ as d -> d

let (_ : Script_argument.datum_decl) =
  match Script_argument.Datum_record [ sa_field ] with
  | Datum_ignored -> assert false
  | Datum_record fields ->
      let (_ : Script_argument.field list) = fields in
      Datum_record fields

let (_ : Script_argument.redeemer_decl) =
  match Script_argument.Redeemer_ignored with
  | Redeemer_ignored | Redeemer_record _ as r -> r

let (_ : Script_argument.redeemer_decl) =
  match Script_argument.Redeemer_record [ sa_field ] with
  | Redeemer_ignored -> assert false
  | Redeemer_record fields ->
      let (_ : Script_argument.field list) = fields in
      Redeemer_record fields

let sa_header : Script_argument.header =
  {
    target = Decl_v3;
    purpose = Decl_spending;
    datum = Datum_ignored;
    redeemer = Redeemer_ignored;
  }

let (_ : Script_argument.header) =
  match sa_header with
  | { target; purpose; datum; redeemer } ->
      let (_ : Script_argument.target) = target in
      let (_ : Script_argument.purpose) = purpose in
      let (_ : Script_argument.datum_decl) = datum in
      let (_ : Script_argument.redeemer_decl) = redeemer in
      sa_header

let sa_split : Script_argument.split =
  { header = sa_header; body = ""; first_line = 1 }

let (_ : Script_argument.split) =
  match sa_split with
  | { header; body; first_line } ->
      let (_ : Script_argument.header) = header in
      let (_ : string) = body in
      let (_ : int) = first_line in
      sa_split

(* ---- Family_policy public types: every field of action_branch / legs ---- *)

let fp_span : Syntax.span =
  {
    start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 2 };
  }

let fp_branch : Family_policy.action_branch =
  {
    tag = "CLAIM";
    tag_span = fp_span;
    authorized = [ "ben" ];
    threshold = 1;
    deadline = Some 10;
    paid = Some ("addr", 1);
  }

let (_ : Family_policy.action_branch) =
  match fp_branch with
  | { tag; tag_span; authorized; threshold; deadline; paid } ->
      let (_ : string) = tag in
      let (_ : Syntax.span) = tag_span in
      let (_ : string list) = authorized in
      let (_ : int) = threshold in
      let (_ : int option) = deadline in
      let (_ : (string * int) option) = paid in
      fp_branch

let fp_legs : Family_policy.legs =
  {
    authorized = [ "ben" ];
    threshold = 1;
    deadline = None;
    signer_datum_field = None;
    validity_datum_field = None;
    datum_fields = [];
    message = Some "hi";
    sha256 = Some ("aa", fp_span);
    authority = Some ("txid", 0, fp_span);
    mints_one = false;
    paid = None;
    always = false;
    dispatch = Some (fp_branch, { fp_branch with tag = "CANCEL" });
  }

let (_ : Family_policy.legs) =
  match fp_legs with
  | {
   authorized;
   threshold;
   deadline;
   signer_datum_field;
   validity_datum_field;
   datum_fields;
   message;
   sha256;
   authority;
   mints_one;
   paid;
   always;
   dispatch;
  } ->
      let (_ : string list) = authorized in
      let (_ : int) = threshold in
      let (_ : int option) = deadline in
      let (_ : string option) = signer_datum_field in
      let (_ : string option) = validity_datum_field in
      let (_ : string list) = datum_fields in
      let (_ : string option) = message in
      let (_ : (string * Syntax.span) option) = sha256 in
      let (_ : (string * int * Syntax.span) option) = authority in
      let (_ : bool) = mints_one in
      let (_ : (string * int) option) = paid in
      let (_ : bool) = always in
      let (_ : (Family_policy.action_branch * Family_policy.action_branch) option)
          =
        dispatch
      in
      fp_legs

let (_ : Syntax.program -> Family_policy.legs option) = Family_policy.recognise

let legacy_n_compile =
  "KARD-E2615 line 4, column 14-line 4, column 15: this route lowers signer \
   membership over the signatories path and validity bounds over the \
   lower-bound path, with literals or narrowed names as operands; the \
   conjunct is not one of them"

let legacy_a_compile =
  "KARD-E2511 line 5, column 14-line 5, column 15: this route lowers signer \
   membership and validity bounds over the declared datum and redeemer \
   fields; the conjunct is not one of them"

let legacy_empty = "karda vector: empty"

let legacy_redeemer_paid =
  "karda vector redeemer: REDEEMER-IS composes with ASSERT ... IN SIGNERS \
   and VALID-LOWER; PAID-TO and SIGNER-COUNT are not yet wired to this route"

let legacy_narrow_split =
  "KARD-E2601 line 1, column 1-line 1, column 1: a narrowing source must \
   state its Plutus version: `plutus: v3`"

let legacy_sa_split =
  "KARD-E2501 line 1, column 1-line 1, column 1: a source with a declaration \
   header must state its Plutus version: `plutus: v3`"

let legacy_table =
  "t.karda:1:1: KARD-E1008: the tabular dialect is not Karda: \"TABLE\" \
   belongs to the retired TABLE/ROW/SCHEMA/THRESHOLD/CONSTRAINT surface, \
   which the public Karda route no longer accepts. Karda is an APL/K/q-inspired \
   array language; rewrite this program with array syntax. A SQL-like table \
   language (CardaSQL) is separate future work and is not part of Karda."

let legacy_datum_deadline =
  "karda vector datum deadline: VALID-LOWER >= DATUM-DEADLINE composes with \
   ASSERT ... IN SIGNERS only; PAID-TO and SIGNER-COUNT are not yet wired to \
   this route"

let legacy_e2215_digest = "zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz"

let legacy_e2215 =
  "KARD-E2215 line 7, column 17-line 7, column 24: sha256' digest must be \
   64 hex characters (32 bytes), got \"" ^ legacy_e2215_digest ^ "\""

(* G2 (class 5): scalar equality is refused with the route law on schemas
   without scalar equality (including the default schema). *)
let legacy_typing_e2304 =
  "KARD-E2304 line 1, column 4-line 1, column 9: scalar equality is not \
   available on this route; equality needs a bounded Output/Input/Asset \
   vector and a matching scalar"

let legacy_n_split_v4 =
  "KARD-E2602 line 1, column 9-line 1, column 9: unknown Plutus version \
   `v4`; expected v1, v2, or v3"

let legacy_a_split_nope =
  "KARD-E2502 line 2, column 10-line 2, column 10: unknown purpose `nope`; \
   this route lowers spending and minting"

let empty_legs : Surface.vector_sc_legs =
  {
    signers = [];
    valid = None;
    paid = None;
    signer_count = None;
    redeemer_message = None;
    redeemer_sha256 = None;
    valid_from_datum = false;
    mint_one = None;
    authority = None;
    vacuous = false;
    mode = None;
  }

let expect_ia ~label ~exact f =
  try
    ignore (f ());
    prerr_endline (label ^ " missing IA");
    exit 1
  with Invalid_argument s when s = exact -> ()
     | Invalid_argument s ->
         prerr_endline (label ^ " IA mismatch: " ^ s);
         exit 1
     | exn ->
         prerr_endline (label ^ " leaked " ^ Printexc.to_string exn);
         exit 1

let contains_sub text sub =
  let n = String.length sub in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = sub || loop (i + 1))
  in
  n = 0 || loop 0

type legacy_auto = Exact of string | Includes of string
type legacy_located = Code of string | Compiles

(* FAM-1: source-level routes retire — compile_auto raises Invalid_argument
   carrying KARD-SURFACE-RETIRED plus the shape phrase; compile_without_header
   surfaces the same refusal as Typed.Refuse. With retirement OFF the older
   route runs and the legacy expectation pins its behavior (lane r7 probe:
   the empty and headerless sources refuse "karda vector: empty", the
   hashlock refuses KARD-E2215, MODE conflicts with KARD-E2470). *)
let expect_auto ~label ~shape ~legacy f =
  if !Surface.retirement_enabled then
    try
      ignore (f ());
      prerr_endline (label ^ " retired route compiled");
      exit 1
    with Invalid_argument s
      when contains_sub s "KARD-SURFACE-RETIRED" && contains_sub s shape -> ()
       | Typed.Refuse e
         when String.equal e.Typed.code "KARD-SURFACE-RETIRED"
              && contains_sub (Typed.string_of_error e) shape -> ()
       | Invalid_argument s ->
           prerr_endline (label ^ " wrong retirement: " ^ s);
           exit 1
       | Typed.Refuse e ->
           prerr_endline (label ^ " wrong refusal: " ^ Typed.string_of_error e);
           exit 1
       | exn ->
           prerr_endline (label ^ " leaked " ^ Printexc.to_string exn);
           exit 1
  else
    match legacy with
    | Exact exact -> (
        try
          ignore (f ());
          prerr_endline (label ^ " legacy compiled");
          exit 1
        with Invalid_argument s when s = exact -> ()
          | Invalid_argument s ->
              prerr_endline (label ^ " legacy mismatch: " ^ s);
              exit 1
          | Typed.Refuse e ->
              prerr_endline
                (label ^ " legacy refused: " ^ Typed.string_of_error e);
              exit 1
          | exn ->
              prerr_endline (label ^ " legacy leaked " ^ Printexc.to_string exn);
              exit 1)
    | Includes sub -> (
        try
          ignore (f ());
          prerr_endline (label ^ " legacy compiled");
          exit 1
        with Invalid_argument s
          when contains_sub s sub
               && not (contains_sub s "KARD-SURFACE-RETIRED") -> ()
          | Invalid_argument s ->
              prerr_endline (label ^ " legacy mismatch: " ^ s);
              exit 1
          | Typed.Refuse e ->
              prerr_endline
                (label ^ " legacy refused: " ^ Typed.string_of_error e);
              exit 1
          | exn ->
              prerr_endline (label ^ " legacy leaked " ^ Printexc.to_string exn);
              exit 1)

(* FAM-1: compile_located reports the retired route as one located
   KARD-SURFACE-RETIRED diagnostic with no artifacts. With retirement OFF
   the older route runs and the legacy expectation pins its behavior. *)
let expect_located ~label ~shape ~path ~legacy src =
  if !Surface.retirement_enabled then
    (match Surface.compile_located ~path src with
     | { Compile.artifacts = None; diagnostics = [ d ]; _ }
       when d.code = "KARD-SURFACE-RETIRED"
            && contains_sub (Cabol_backend.Diagnostic.to_string d) shape ->
         ()
     | out ->
         prerr_endline
           (label ^ " expected one retired diagnostic, got: "
           ^ String.concat "; "
               (List.map Cabol_backend.Diagnostic.to_string out.diagnostics));
         exit 1)
  else
    match legacy with
    | Code code -> (
        match Surface.compile_located ~path src with
        | { Compile.artifacts = None; diagnostics = [ d ]; _ }
          when d.code = code -> ()
        | out ->
            prerr_endline
              (label ^ " expected one " ^ code ^ " diagnostic, got: "
              ^ String.concat "; "
                  (List.map Cabol_backend.Diagnostic.to_string out.diagnostics));
            exit 1)
    | Compiles -> (
        match Surface.compile_located ~path src with
        | { Compile.artifacts = Some arts; diagnostics; _ }
          when String.length arts.Arts.uplc_text > 0
               && not (Cabol_backend.Diagnostic.has_error diagnostics) -> ()
        | out ->
            prerr_endline
              (label ^ " expected legacy artifacts, got: "
              ^ String.concat "; "
                  (List.map Cabol_backend.Diagnostic.to_string out.diagnostics));
            exit 1)

let () =
  (* FAM-1: the empty source retires before the legacy vector diagnostic. *)
  print_endline
    ("installed retirement=" ^ string_of_bool !Surface.retirement_enabled);
  expect_auto ~label:"empty auto" ~shape:"not the locked module form"
    ~legacy:(Exact legacy_empty)
    (fun () -> ignore (Surface.compile_auto ""));
  (match Narrowing.split "ctx: ScriptContext\nrequire[\"x\"] 1\n" with
   | Error e when Typed.string_of_error e = legacy_narrow_split -> ()
   | Error e ->
       prerr_endline ("narrow split mismatch: " ^ Typed.string_of_error e);
       exit 1
   | Ok _ ->
       prerr_endline "narrow split expected Error";
       exit 1);
  (match
     Script_argument.split
       "purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
   with
   | Error e when Typed.string_of_error e = legacy_sa_split -> ()
   | Error e ->
       prerr_endline ("sa split mismatch: " ^ Typed.string_of_error e);
       exit 1
   | Ok _ ->
       prerr_endline "sa split expected Error";
       exit 1);
  (* Indented purpose: public legacy split remains exact 1:1; native located
     lands on the purpose token (cols 3–10). *)
  let indented_sa =
    "  purpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
  in
  (match Script_argument.split indented_sa with
   | Error e when Typed.string_of_error e = legacy_sa_split -> ()
   | Error e ->
       prerr_endline ("indented sa split mismatch: " ^ Typed.string_of_error e);
       exit 1
   | Ok _ ->
       prerr_endline "indented sa split expected Error";
       exit 1);
  (* FAM-1: the malformed script-argument source retires before the old
     E2501 missing-version diagnostic runs. *)
  expect_located ~label:"indented sa"
    ~shape:"retired script-argument surface" ~path:"sa-indented.karda"
    ~legacy:(Code "KARD-E2501") indented_sa;
  (* Public split malformed pins stay base point+trimmed even when indented. *)
  (match Narrowing.split "  plutus: v4\nctx: ScriptContext\nrequire[\"x\"] 1\n" with
   | Error e when Typed.string_of_error e = legacy_n_split_v4 -> ()
   | Error e ->
       prerr_endline ("N.split v4 mismatch: " ^ Typed.string_of_error e);
       exit 1
   | Ok _ ->
       prerr_endline "N.split v4 expected Error";
       exit 1);
  (match
     Script_argument.split
       "plutus: v3\n  purpose: nope\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
   with
   | Error e when Typed.string_of_error e = legacy_a_split_nope -> ()
   | Error e ->
       prerr_endline ("A.split nope mismatch: " ^ Typed.string_of_error e);
       exit 1
   | Ok _ ->
       prerr_endline "A.split nope expected Error";
       exit 1
   | exception Invalid_argument s ->
       prerr_endline ("A.split nope unexpected IA: " ^ s);
       exit 1);
  let nsrc =
    "plutus: v3\nctx: ScriptContext\ns: Spending $ ctx`script\nrequire[\"x\"] 1\n"
  in
  (match Narrowing.split nsrc with
   | Ok (Some sp) -> (
       try
         ignore (Narrowing.compile ~path:"n.karda" sp);
         prerr_endline "N.compile missing IA";
         exit 1
       with Invalid_argument s when s = legacy_n_compile -> ()
          | Invalid_argument s ->
              prerr_endline ("N.compile mismatch: " ^ s);
              exit 1)
   | _ ->
       prerr_endline "N.split expected Some";
       exit 1);
  let asrc =
    "plutus: v3\npurpose: spending\ndatum: _\nredeemer: _\nrequire[\"x\"] 1\n"
  in
  (match Script_argument.split asrc with
   | Ok (Some sp) -> (
       try
         ignore (Script_argument.compile ~path:"a.karda" sp);
         prerr_endline "A.compile missing IA";
         exit 1
       with Invalid_argument s when s = legacy_a_compile -> ()
          | Invalid_argument s ->
              prerr_endline ("A.compile mismatch: " ^ s);
              exit 1)
   | exception Invalid_argument s ->
       prerr_endline ("A.split unexpected IA: " ^ s);
       exit 1
   | _ ->
       prerr_endline "A.split expected Some";
       exit 1);
  (* Surface helper: VALID-LOWER now composes with REDEEMER-IS on the shipped
     redeemer route. PAID-TO still fail-closes with the exact KARD-E2400 IA. *)
  (match
     Surface.compile_redeemer_legs ~path:"r.karda" ~residual_mode:Arts.Residual
       { empty_legs with redeemer_message = Some "x"; valid = Some 1 }
   with
   | { Compile.artifacts = Some arts; diagnostics }
     when not (Cabol_backend.Diagnostic.has_error diagnostics)
          && String.length arts.uplc_text > 0 ->
       ()
   | _ ->
       prerr_endline "compile_redeemer_legs+valid must emit artifacts";
       exit 1);
  (match
     Surface.compile_vector_sc_legs ~path:"v.karda"
       { empty_legs with redeemer_message = Some "x"; valid = Some 1 }
   with
   | { Compile.artifacts = Some arts; diagnostics }
     when not (Cabol_backend.Diagnostic.has_error diagnostics)
          && String.length arts.uplc_text > 0 ->
       ()
   | _ ->
       prerr_endline "compile_vector_sc_legs+valid must emit artifacts";
       exit 1);
  expect_ia ~label:"compile_redeemer_legs_paid" ~exact:legacy_redeemer_paid
    (fun () ->
      Surface.compile_redeemer_legs ~path:"r.karda" ~residual_mode:Arts.Residual
        { empty_legs with redeemer_message = Some "x"; paid = Some ("addr", 1) });
  expect_ia ~label:"compile_vector_sc_legs_paid" ~exact:legacy_redeemer_paid
    (fun () ->
      Surface.compile_vector_sc_legs ~path:"v.karda"
        { empty_legs with redeemer_message = Some "x"; paid = Some ("addr", 1) });
  expect_ia ~label:"compile_datum_deadline_legs" ~exact:legacy_datum_deadline
    (fun () ->
      Surface.compile_datum_deadline_legs ~path:"d.karda"
        ~residual_mode:Arts.Residual
        { empty_legs with paid = Some ("addr", 1) });
  (* FAM-1: the headerless canonical route retires on compile_without_header. *)
  expect_auto ~label:"compile_without_header"
    ~shape:"not the locked module form" ~legacy:(Exact legacy_empty)
    (fun () -> Surface.compile_without_header ~path:"w.karda" "");
  expect_ia ~label:"canonical_route" ~exact:legacy_typing_e2304 (fun () ->
      match Syntax.parse "x: 1 = 1\nrequire[\"x\"] x\n" with
      | Error _ -> failwith "parse"
      | Ok prog -> ignore (Surface.canonical_route prog));
  (* compile_minting_legs: public inputs that reach Controlled are unreachable;
     empty and mint-one both compile successfully (structural invariant). *)
  (match
     Surface.compile_minting_legs ~path:"m.karda" ~residual_mode:Arts.Residual
       empty_legs
   with
   | { Compile.artifacts = Some _; _ } -> ()
   | _ ->
       prerr_endline "minting_legs empty must succeed";
       exit 1);
  (match
     Surface.compile_minting_legs ~path:"m.karda" ~residual_mode:Arts.Residual
       { empty_legs with mint_one = Some (1, "policy") }
   with
   | { Compile.artifacts = Some _; _ } -> ()
   | _ ->
       prerr_endline "minting_legs mint_one must succeed";
       exit 1);
  (* compile_family_datum_bound: empty legs always lower (structural invariant). *)
  (match
     Surface.compile_family_datum_bound ~path:"f.karda"
       {
         authorized = [];
         threshold = 0;
         deadline = None;
         signer_datum_field = None;
         validity_datum_field = None;
         datum_fields = [];
         message = None;
         sha256 = None;
         authority = None;
         mints_one = false;
         paid = None;
         always = false;
         dispatch = None;
       }
   with
   | { Compile.artifacts = Some _; _ } -> ()
   | _ ->
       prerr_endline "family_datum_bound empty must succeed";
       exit 1);
  expect_ia ~label:"TABLE" ~exact:legacy_table (fun () ->
      ignore (Surface.compile_auto ~path:"t.karda" "TABLE t\n"));
  let out = Surface.compile_located ~path:"t.karda" "TABLE t\n" in
  (match out.artifacts with Some _ -> exit 1 | None -> ());
  let hashlock =
    String.concat "\n"
      [ "authorized: [\"ben\"]";
        "signed: authorized in tx`signatories";
        "flags: int' signed";
        "count: +/ flags";
        "signer_ok: count >= 1";
        "hash_ok: sha256' redeemer`message = \"" ^ legacy_e2215_digest ^ "\"";
        "ok: signer_ok & hash_ok";
        "require[\"claim\"] ok" ]
  in
  (* FAM-1: the hashlock canonical source retires before the old E2215
     digest diagnostic runs. *)
  expect_auto ~label:"E2215" ~shape:"retired canonical array route"
    ~legacy:(Exact legacy_e2215)
    (fun () -> ignore (Surface.compile_auto ~path:"h.karda" hashlock));
  (match Syntax.parse hashlock with
   | Error _ ->
       prerr_endline "hashlock parse failed";
       exit 1
   | Ok prog -> (
       match Family_policy.recognise prog with
       | None ->
           prerr_endline "recognise None";
           exit 1
       | Some legs -> (
           match legs.sha256 with
           | Some (_, sp)
             when sp.start_pos.line = 7 && sp.start_pos.column = 17
                  && sp.end_pos.column = 24 ->
               ()
           | Some (_, sp) ->
               prerr_endline
                 (Printf.sprintf "public sha span %d:%d-%d"
                    sp.start_pos.line sp.start_pos.column sp.end_pos.column);
               exit 1
           | None ->
               prerr_endline "public sha missing";
               exit 1)));
  (* FAM-1: the MODE-conflict vector source retires before the old E2470
     leg diagnostic runs, on both entries. *)
  let mode_src = "  MODE RESIDUAL\nASSERT \"ben\" IN SIGNERS\n" in
  expect_auto ~label:"MODE conflict" ~shape:"retired residual-vector route"
    ~legacy:(Includes "KARD-E2470")
    (fun () ->
      ignore
        (Surface.compile_auto ~path:"mode.karda"
           ~residual_mode:Arts.Fixture_residual mode_src));
  expect_located ~label:"MODE located"
    ~shape:"retired residual-vector route" ~path:"mode.karda" ~legacy:Compiles
    mode_src;
  print_endline "ox_fl_w2_karda api compat client ok"
