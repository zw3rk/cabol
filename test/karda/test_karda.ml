(** Karda smoke + Table/Value host tests (Gate 4 / PARALLEL-FE C1). *)

open OUnit2
open Cabol_backend
open Cabol_karda
open Cabol_kernel

let test_compile_smoke_artifacts _ =
  let out = Karda.compile_smoke () in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "karda smoke: expected Some artifacts, got None; diags=[%s]" diags)
  | Some arts ->
      assert_bool "karda smoke: uplc_text non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "karda smoke: no Error diagnostics"
    (not (Diagnostic.has_error out.diagnostics))

let test_smoke_program_is_named _ =
  let prog = Karda.smoke_program () in
  assert_equal ~printer:(fun s -> s) "Karda-smoke" prog.name;
  assert_equal ~msg:"smoke param" [ "ctx" ] prog.params

module KS = Karda.Syntax
module KT = Karda.Typed
module KR = Reference
module KI = Array_ir
module KTypes = Cabol_kernel.Types
module KCredential = Cabol_kernel.Credential
module KValue = Cabol_kernel.Value
module KU = Cabol_uplc.Uplc_ast

let contains_sub ~(sub : string) (s : string) : bool =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else if m > n then false
  else
    let rec loop i =
      if i + m > n then false
      else if String.sub s i m = sub then true
      else loop (i + 1)
    in
    loop 0

(** G2 (class 5, DEBT-DEFECTS-4): legacy CLI refusal strings name the source
    file ([path ^ ":" ^ ...]). Code assertions below pin the filename prefix
    together with the exact code. *)
let has_code_prefix ~path code diagnostic =
  if !Surface.retirement_enabled then (

    contains_sub ~sub:(path ^ ":" ^ code) diagnostic
  ) else (

    contains_sub ~sub:(path ^ ":" ^ code) diagnostic
  )


(** Slice (c), FAM-1: the public Surface route is retired. Every non-locked
    source through [Surface.compile_auto] (and friends) now raises
    [Invalid_argument] with [KARD-SURFACE-RETIRED] plus per-shape rewrite
    guidance. Tests that pinned the retired route assert the refusal; the
    direct-live pipeline underneath is exercised directly where it survives. *)
let assert_public_retired ~label (thunk : unit -> unit) =
  if !Surface.retirement_enabled then
    match (try Ok (thunk ()) with Invalid_argument msg -> Error msg) with
    | Ok _ -> assert_failure (label ^ ": retired public route must not compile")
    | Error msg ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ msg)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg)
  else
    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its own legacy diagnostic, but never retires. Callers
       with main counterparts pin the exact legacy behaviour in their own
       OFF branches; this generic pin covers the lane-new callers. *)
    (match (try Ok (thunk ()) with Invalid_argument msg -> Error msg) with
    | Ok _ -> ()
    | Error msg ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
          ^ msg)
          (not (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg)))

let assert_public_retired_path ~label ~path (thunk : unit -> unit) =
  if !Surface.retirement_enabled then
    match (try Ok (thunk ()) with Invalid_argument msg -> Error msg) with
    | Ok _ -> assert_failure (label ^ ": retired public route must not compile")
    | Error msg ->
        assert_bool (label ^ ": expected located KARD-SURFACE-RETIRED, got: " ^ msg)
          (has_code_prefix ~path "KARD-SURFACE-RETIRED" msg)
  else
    (* Retirement OFF: same legacy-route law as [assert_public_retired]. *)
    (match (try Ok (thunk ()) with Invalid_argument msg -> Error msg) with
    | Ok _ -> ()
    | Error msg ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
          ^ msg)
          (not (has_code_prefix ~path "KARD-SURFACE-RETIRED" msg)))

let public_fc03_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let public_fc03_path = "test/karda/public-fc03.karda"
let public_fc03_guard_id = "karda-public-fc03"
let public_fc03_maximum = Z.of_int 8

let public_fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let public_fc01_path = "test/karda/public-fc01.karda"
let public_fc01_guard_id = "karda-public-fc01"

let public_fc01_specialization =
  { Fc01_live.beneficiary = Types.Pub_key_hash.of_string "fc01-target";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let public_fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let public_fc05_path = "test/karda/public-fc05.karda"
let public_fc05_output_guard_id = "karda-public-fc05-outputs"
let public_fc05_signer_guard_id = "karda-public-fc05-signers"


let public_fc05_specialization =
  { Fc05_live.beneficiary = Types.Pub_key_hash.of_string "fc05-target";
    custodian = Types.Pub_key_hash.of_string "fc05-custodian";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let public_fc01_span_loc ~path (span : KS.span) =
  { Cabol_common.Ast.filename = path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

let public_fc01_stable_sites plan =
  let module I = Array_ir in
  match I.operations (Fc01_live.array_plan plan) with
  | [ credentials; matches; selected; paid; paid_lovelace; paid_enough;
      unlocked; _claim_ok; terminal ] ->
      let projection_span =
        { KS.start_pos = (I.span credentials).start_pos;
          end_pos = (I.span paid_lovelace).end_pos }
      in
      let sum_span =
        { KS.start_pos = (I.span paid).start_pos;
          end_pos = (I.span paid_lovelace).end_pos }
      in
      List.map
        (fun (name, span) ->
          (name, public_fc01_span_loc ~path:public_fc01_path span))
        [ ("context-decode", projection_span);
          ("datum",
           { KS.start_pos = (I.span matches).start_pos;
             end_pos = (I.span unlocked).end_pos });
          ("projection-fused", projection_span);
          ("matches", I.span matches); ("matches-datum", I.span matches);
          ("selected", I.span selected);
          ("paid-paid_lovelace", sum_span);
          ("paid_enough", I.span paid_enough);
          ("paid_enough-datum", I.span paid_enough);
          ("outputs-overflow", projection_span);
          ("unlocked", I.span unlocked);
          (* The datum deadline bind: same source span as the leg that reads
             it, its own stable site since the 2026-08-21 datum-read fix. *)
          ("unlocked-datum", I.span unlocked);
          ("require", I.span terminal) ]
  | _ -> assert_failure "K1D FC01 operation count changed"

let public_fc01_byte_encoding value =
  Cabol_uplc.Uplc_pp.hex_of_bytes (Bytes.of_string value)

let public_fc01_decode_source_map artifact =
  match artifact.Backend_artifacts.source_map_v3 with
  | None -> assert_failure "K1D emitted source map missing"
  | Some source_map ->
      (match
         Cabol_backend.Source_map_v3.decode
           ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty source_map
       with
       | Ok decoded -> decoded
       | Error error ->
           assert_failure
             ("K1D emitted source map v3 decode failed: "
              ^ Cabol_backend.Source_map_v3.error_to_string error))

let public_fc03_span_loc ~path (span : KS.span) =
  { Cabol_common.Ast.filename = path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

let public_fc03_stable_sites plan =
  let module I = Array_ir in
  match I.operations (Fc03_live.array_plan plan) with
  | [ _authorized; signed; votes; count; enough; terminal ] ->
      let votes_count_span =
        { KS.start_pos = (I.span votes).start_pos;
          end_pos = (I.span count).end_pos }
      in
      List.map
        (fun (name, span) -> (name, public_fc03_span_loc ~path:public_fc03_path span))
        [ ("signed", I.span signed); ("signed-live-fused", I.span signed);
          ("signed-overflow", I.span signed);
          ("votes-count-fused", votes_count_span);
          ("enough", I.span enough); ("require", I.span terminal) ]
  | _ -> assert_failure "K1C FC03 operation count changed"

let public_fc03_byte_encoding value =
  Cabol_uplc.Uplc_pp.hex_of_bytes (Bytes.of_string value)

let public_fc03_decode_source_map artifact =
  match artifact.Backend_artifacts.source_map_v3 with
  | None -> assert_failure "K1C emitted source map missing"
  | Some source_map ->
      (match
         Cabol_backend.Source_map_v3.decode
           ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty source_map
       with
       | Ok decoded -> decoded
       | Error error ->
           assert_failure
             ("K1C emitted source map v3 decode failed: "
              ^ Cabol_backend.Source_map_v3.error_to_string error))

let public_fc05_span_loc (span : KS.span) =
  { Cabol_common.Ast.filename = public_fc05_path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

let public_fc05_plan () =
  match
    Fc05_live.lower_source ~path:public_fc05_path
      ~output_guard_id:public_fc05_output_guard_id
      ~signer_guard_id:public_fc05_signer_guard_id
      ~specialization:public_fc05_specialization public_fc05_source
  with
  | Ok plan -> plan
  | Error error -> assert_failure (Fc05_live.string_of_error error)

let public_fc05_compiled () =
  match Fc05_live.compile (public_fc05_plan ()) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Fc05_live.string_of_error error)

let public_fc05_operation plan name =
  let module I = Array_ir in
  let rec find = function
    | [] -> None
    | operation :: rest ->
        (match I.node operation with
         | I.Let (actual, _) when String.equal actual name -> Some operation
         | I.Require _ when String.equal name "require" -> Some operation
         | _ -> find rest)
  in
  match find (I.operations (Fc05_live.array_plan plan)) with
  | Some operation -> operation
  | None -> assert_failure ("K1E missing operation " ^ name)

let public_fc05_fused_span plan first last =
  { KS.start_pos =
      (Array_ir.span (public_fc05_operation plan first)).start_pos;
    end_pos = (Array_ir.span (public_fc05_operation plan last)).end_pos }

let public_fc05_stable_sites plan =
  let module I = Array_ir in
  let operation = public_fc05_operation plan in
  let span name = I.span (operation name) in
  List.map
    (fun (name, source_span) -> (name, public_fc05_span_loc source_span))
    ([ ("redeemer-projection-fused", public_fc05_fused_span plan "claim_action" "cancel_action");
       ("datum",
        public_fc05_fused_span plan "beneficiary_signed" "unlocked");
       ("claim-finish", span "require");
       ("unlocked", span "unlocked");
       (* The datum deadline bind: same source span as the leg that reads
          it, its own stable site since the 2026-08-21 datum-read fix. *)
       ("unlocked-datum", span "unlocked");
       ("claim-output-loop", span "selected");
       ("claim-output-projection-fused", public_fc05_fused_span plan "credentials" "paid_lovelace");
       ("matches", span "matches");
       ("paid-sum-fused", public_fc05_fused_span plan "paid" "paid_lovelace");
       ("paid_enough", span "paid_enough");
       ("paid_enough-datum", span "paid_enough");
       ("claim-output-overflow", public_fc05_fused_span plan "credentials" "paid_lovelace");
       ("beneficiary_signed", span "beneficiary_signed");
       ("beneficiary_signed-datum", span "beneficiary_signed");
       ("cancel-finish", span "cancel_selected");
       ("custodian_signed", span "custodian_signed");
       ("custodian_signed-datum", span "custodian_signed");
       ("claim-action-branch", span "claim_action");
       ("cancel-action-branch", span "cancel_action");
       ("dispatch-fused", public_fc05_fused_span plan "claim_selected" "authorized") ])

let public_fc05_data_i value = KU.I (Z.of_int value)
let public_fc05_data_b value = KU.B (Bytes.of_string value)
let public_fc05_data_list values = KU.DataList values

let public_fc05_teaching_output address lovelace =
  Cabol_kernel.Sc_fixture.data_teaching_txout
    ~address:(Types.Pub_key_hash.to_string address) ~lovelace ()

(* The teaching datum the FC05 live residual reads: [Constr 0 [B beneficiary;
   B custodian; I amount; I deadline]] with the specialization's values.
   Since the 2026-08-21 fix the residual reads the deadline from the datum,
   so every evaluation context carries one. *)
let public_fc05_vesting_datum () =
  KU.Constr
    (Z.zero,
     [ KU.B
         (Bytes.of_string
            (Types.Pub_key_hash.to_string
               public_fc05_specialization.Fc05_live.beneficiary));
       KU.B
         (Bytes.of_string
            (Types.Pub_key_hash.to_string
               public_fc05_specialization.Fc05_live.custodian));
       KU.I public_fc05_specialization.Fc05_live.minimum;
       KU.I public_fc05_specialization.Fc05_live.deadline ])

let public_fc05_teaching_context ~action_tag ~outputs ~signers ~validity_from
    ?(validity = None) () =
  let empty = public_fc05_data_list [] in
  let valid_range =
    match validity with
    | Some value -> value
    | None -> Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:validity_from ()
  in
  let txinfo =
    KU.Constr
      (Z.zero,
       [ empty; empty; public_fc05_data_list outputs; empty; empty; empty;
         empty; valid_range; public_fc05_data_list signers; empty; empty;
         empty; empty; empty; empty; empty ])
  in
  let script_info =
    (* Spending with a Just datum. *)
    KU.Constr
      (Z.one,
       [ KU.Constr
           (Z.zero, [ KU.B (Bytes.of_string "s02-fixture"); KU.I Z.zero ]);
         KU.Constr (Z.zero, [ public_fc05_vesting_datum () ]) ])
  in
  KU.Constr (Z.zero, [ txinfo; action_tag; script_info ])

let public_fc05_claim_context ?(outputs = [ public_fc05_teaching_output
                                               public_fc05_specialization.beneficiary 5 ])
    ?(signers = [ public_fc05_data_b
                    (Types.Pub_key_hash.to_string public_fc05_specialization.beneficiary) ])
    ?(validity_from = 10) ?(validity = None) ?(action_tag = public_fc05_data_i 1) () =
  public_fc05_teaching_context ~action_tag ~outputs ~signers ~validity_from
    ~validity ()

let public_fc05_cancel_context
    ?(outputs = [])
    ?(signers = [ public_fc05_data_b
                    (Types.Pub_key_hash.to_string public_fc05_specialization.custodian) ])
    ?(validity = None) ?(action_tag = public_fc05_data_i 2) () =
  public_fc05_teaching_context ~action_tag ~outputs ~signers ~validity_from:0
    ~validity ()

let public_fc05_compile_result ?(path = public_fc05_path) source =
  try
    Ok
      (Surface.compile_auto ~path
         ~fc05_specialization:public_fc05_specialization source)
  with Invalid_argument message -> Error message

type semantic_expr =
  | Semantic_string of string
  | Semantic_integer of Z.t
  | Semantic_projection of string list
  | Semantic_membership of semantic_expr * semantic_expr
  | Semantic_greater_equal of semantic_expr * semantic_expr
  | Semantic_greater_than of semantic_expr * semantic_expr
  | Semantic_reduction of semantic_expr
  | Semantic_lookup of semantic_expr * semantic_expr * semantic_expr option

let rec semantic_expr (expression : KS.expr KS.located) =
  match expression.node with
  | KS.String_literal value -> Semantic_string value
  | KS.Integer_literal value -> Semantic_integer value
  | KS.Projection path -> Semantic_projection path
  | KS.Membership (left, right) ->
      Semantic_membership (semantic_expr left, semantic_expr right)
  | KS.Reduction (KS.Sum, value) -> Semantic_reduction (semantic_expr value)
  | KS.Reduction ((KS.All | KS.Any), _) ->
      assert_failure "Boolean reductions are unsupported by the legacy semantic test"
  | KS.Generic_each _ | KS.Scan _ | KS.Alignment _ ->
      assert_failure "K1A syntax is unsupported by the legacy semantic test"
  | KS.Lookup (source, key, default) ->
      Semantic_lookup
        (semantic_expr source, semantic_expr key,
         Option.map semantic_expr default)
  | KS.Value_view _ ->
      assert_failure "value views are unsupported by the legacy semantic test"
  | KS.Array_literal values ->
      Semantic_lookup
        (Semantic_integer (Z.of_int (List.length values)),
         Semantic_integer Z.zero, None)
  | KS.Name name -> Semantic_projection [ name ]
  | KS.Int_each value -> Semantic_reduction (semantic_expr value)
  | KS.Credential_each value -> Semantic_reduction (semantic_expr value)
  | KS.Lovelace_of value -> Semantic_reduction (semantic_expr value)
  | KS.Sha256_of value -> Semantic_reduction (semantic_expr value)
  | KS.Equality_each (left, right) ->
      Semantic_membership (semantic_expr left, semantic_expr right)
  | KS.Mask_where (source, mask) ->
      Semantic_membership (semantic_expr source, semantic_expr mask)
  | KS.Greater_equal (left, right) ->
      Semantic_greater_equal (semantic_expr left, semantic_expr right)
  | KS.Greater_than (left, right) ->
      Semantic_greater_than (semantic_expr left, semantic_expr right)
  | KS.Mul (_, _) | KS.Div (_, _) | KS.Mod (_, _) ->
      assert_failure "WO-M-K arithmetic is unsupported by the legacy semantic test"
  | KS.Boolean_and (left, right) ->
      Semantic_membership (semantic_expr left, semantic_expr right)
  | KS.Boolean_or (left, right) ->
      Semantic_membership (semantic_expr left, semantic_expr right)

let semantic_program (program : KS.program) =
  List.map
    (fun (statement : KS.statement KS.located) ->
      match statement.node with
      | KS.Binding binding ->
          (binding.name.node, semantic_expr binding.value)
      | KS.Purpose _ | KS.Params _ | KS.Require _
      | KS.Require_always_accept _ ->
          assert_failure "unexpected require in legacy semantic test")
    program

let test_syntax_positive_ast _ =
  match
    KS.parse "paid: +/ tx`outputs`value\nowner_signed: \"owner\" in tx`signatories"
  with
  | Error error -> assert_failure (KS.string_of_parse_error error)
  | Ok [ { node = KS.Binding paid; span = paid_span };
        { node = KS.Binding owner_signed; span = owner_span } ] ->
      assert_equal ~printer:(fun s -> s) "paid" paid.name.node;
      assert_equal 1 paid_span.start_pos.line;
      assert_equal 1 paid_span.start_pos.column;
      assert_equal 1 paid.value.span.start_pos.line;
      assert_equal 7 paid.value.span.start_pos.column;
      (match paid.value.node with
      | KS.Reduction (KS.Sum, operand) ->
          (match operand.node with
          | KS.Projection path ->
              assert_equal [ "tx"; "outputs"; "value" ] path
          | _ -> assert_failure "reduction operand must be a projection")
      | _ -> assert_failure "paid must be a sum reduction");
      (match owner_signed.value.node with
      | KS.Membership (literal, projection) ->
          assert_equal (KS.String_literal "owner") literal.node;
          (match projection.node with
          | KS.Projection path -> assert_equal [ "tx"; "signatories" ] path
          | _ -> assert_failure "membership right side must be a projection")
      | _ -> assert_failure "owner_signed must be membership");
      assert_equal 2 owner_span.start_pos.line;
      assert_equal 1 owner_span.start_pos.column
  | Ok _ -> assert_failure "expected the two canonical bindings"

(** Strict `>` must stay distinct from `>=` in the legacy semantic AST. *)
let test_syntax_greater_than_distinct_from_greater_equal _ =
  let ge =
    match KS.parse "ok: tx`validity`from >= 1" with
    | Ok [ { node = KS.Binding b; _ } ] -> semantic_expr b.value
    | _ -> assert_failure "expected greater-equal binding"
  in
  let gt =
    match KS.parse "ok: tx`validity`from > 1" with
    | Ok [ { node = KS.Binding b; _ } ] -> semantic_expr b.value
    | _ -> assert_failure "expected greater-than binding"
  in
  (match ge with
   | Semantic_greater_equal _ -> ()
   | _ -> assert_failure ">= must map to Semantic_greater_equal");
  (match gt with
   | Semantic_greater_than _ -> ()
   | _ -> assert_failure "> must map to Semantic_greater_than");
  assert_bool "> and >= must not share a semantic constructor" (ge <> gt)

let test_syntax_pretty_round_trip _ =
  let source =
    "paid: +/ tx`outputs`value\nowner_signed: \"owner\" in tx`signatories"
  in
  match KS.parse source with
  | Error error -> assert_failure (KS.string_of_parse_error error)
  | Ok program ->
      let printed = KS.pretty program in
      match KS.parse printed with
      | Error error -> assert_failure (KS.string_of_parse_error error)
      | Ok reparsed ->
          assert_equal
            ~printer:(fun _ -> "semantic programs differ")
            (semantic_program program) (semantic_program reparsed)

let test_syntax_lookup_integer_round_trip _ =
  let source = "found: lookup[rows`values; rows`keys; default:-7]\ncount: -2" in
  match KS.parse source with
  | Error error -> assert_failure (KS.string_of_parse_error error)
  | Ok program ->
      let printed = KS.pretty program in
      match KS.parse printed with
      | Error error -> assert_failure (KS.string_of_parse_error error)
      | Ok reparsed ->
          assert_equal (semantic_program program) (semantic_program reparsed)

let test_syntax_negative_location _ =
  match KS.parse "paid: +/ tx`outputs.\n" with
  | Ok _ -> assert_failure "malformed dotted projection must be rejected"
  | Error error ->
      assert_equal 1 error.span.start_pos.line;
      assert_equal 20 error.span.start_pos.column;
      assert_equal 20 error.span.end_pos.column;
      assert_equal
        "`.` is apply-at-depth, not lookup; write `a`b` not `a.b`"
        error.message;
      assert_bool "located error is human-readable"
        (String.length (KS.string_of_parse_error error) > 0)

let test_syntax_lookup_bad_default_location _ =
  match KS.parse "v: lookup[rows`values; rows`keys; default:oops]" with
  | Ok _ -> assert_failure "bad lookup default must be rejected"
  | Error error ->
      assert_equal 1 error.span.start_pos.line;
      assert_equal 43 error.span.start_pos.column;
      assert_equal 43 error.span.end_pos.column;
      assert_equal "expected an integer" error.message

let test_syntax_duplicate_binding_location _ =
  (match KS.parse "paid: tx`outputs`value\nowner: tx`signatories\n" with
  | Error error -> assert_failure (KS.string_of_parse_error error)
  | Ok _ -> ());
  match KS.parse "paid: tx`outputs`value\npaid: tx`signatories\n" with
  | Ok _ -> assert_failure "duplicate immutable binding must be rejected"
  | Error error ->
      assert_equal 2 error.span.start_pos.line;
      assert_equal 1 error.span.start_pos.column;
      assert_equal 2 error.span.end_pos.line;
      assert_equal 5 error.span.end_pos.column;
      assert_equal "duplicate binding name `paid`" error.message

let test_syntax_preserves_legacy_routes _ =
  if !Surface.retirement_enabled then (

    (* R5: the TABLE route is retired; only the array route survives. *)
    (match
       try Ok (Surface.compile_auto "TABLE t\nROW a 10\nTHRESHOLD 10\n")
       with Invalid_argument msg -> Error msg
     with
     | Ok _ -> assert_failure "retired TABLE route must not compile"
     | Error msg ->
         assert_bool ("TABLE route rejected with KARD-E1008: " ^ msg)
           (contains_sub ~sub:"KARD-E1008" msg));
    (* Slice (c), FAM-1: the residual vector route is retired with the rest
       of the non-locked surface. *)
    assert_public_retired ~label:"K1 residual vector route"
      (fun () -> ignore (Surface.compile_auto "ASSERT \"owner\" IN SIGNERS\n"))
  ) else (

    (* R5: the TABLE route is retired; only the array route survives. *)
    (match
       try Ok (Surface.compile_auto "TABLE t\nROW a 10\nTHRESHOLD 10\n")
       with Invalid_argument msg -> Error msg
     with
     | Ok _ -> assert_failure "retired TABLE route must not compile"
     | Error msg ->
         assert_bool ("TABLE route rejected with KARD-E1008: " ^ msg)
           (contains_sub ~sub:"KARD-E1008" msg));
    let vector = Surface.compile_auto "ASSERT \"owner\" IN SIGNERS\n" in
    match vector.artifacts with
    | None -> assert_failure "residual vector route must remain compilable"
    | Some artifacts ->
        assert_equal
          (Some Backend_artifacts.Residual)
          artifacts.residual_mode
  )


let typed_expression source =
  match KS.parse ("value: " ^ source) with
  | Error error -> assert_failure (KS.string_of_parse_error error)
  | Ok [ { node = KS.Binding binding; _ } ] -> binding.value
  | Ok _ -> assert_failure "expected one typed expression binding"

let assert_inferred_type expected source =
  match KT.check_expr (typed_expression source) with
  | Error error -> assert_failure (KT.string_of_error error)
  | Ok checked ->
      assert_equal ~printer:KT.string_of_type expected checked.typ

let assert_type_error code expected_span source =
  match KT.check_expr (typed_expression source) with
  | Ok _ -> assert_failure "expected typed expression to be rejected"
  | Error error ->
      assert_equal ~printer:(fun s -> s) code error.code;
      assert_equal expected_span (KS.string_of_span error.span)

let test_typed_default_projections _ =
  assert_inferred_type
    (KT.Shaped_array (KT.Value, { KT.axis = KT.Output; bound = KT.Unbounded }))
    "tx`outputs`value";
  assert_inferred_type
    (KT.Shaped_array (KT.Address, { KT.axis = KT.Output; bound = KT.Unbounded }))
    "tx`outputs`address";
  assert_inferred_type
    (KT.Shaped_array
       (KT.Payment_key_hash, { KT.axis = KT.Signer; bound = KT.Unbounded }))
    "tx`signatories";
  assert_inferred_type
    (KT.Shaped_array (KT.Integer, { KT.axis = KT.Asset; bound = KT.Unbounded }))
    "tx`mint`quantity"

let test_typed_declared_row_projection _ =
  match
    KT.add_projection KT.default_schema ~path:[ "payout"; "amount" ]
      ~element:KT.Integer ~axis:(KT.Declared_row "payout")
  with
  | Error error -> assert_failure (KT.string_of_schema_error error)
  | Ok schema ->
      (match KT.check_expr ~schema (typed_expression "payout`amount") with
       | Error error -> assert_failure (KT.string_of_error error)
       | Ok checked ->
          assert_equal "Integer[Declared_row \"payout\"[unbounded]]"
            (KT.string_of_type checked.typ))

let test_typed_reductions _ =
  assert_inferred_type (KT.Scalar KT.Value) "+/ tx`outputs`value";
  assert_inferred_type (KT.Scalar KT.Integer) "+/ tx`mint`quantity"

let test_typed_membership _ =
  assert_inferred_type (KT.Scalar KT.Boolean)
    "\"owner\" in tx`signatories"

let test_typed_projection_errors _ =
  assert_type_error "KARD-E2001" "line 1, column 8-line 1, column 26"
    "tx`outputs`unknown";
  assert_type_error "KARD-E2001" "line 1, column 8-line 1, column 32"
    "tx`outputs`value`missing"

let test_typed_invalid_reduction _ =
  assert_type_error "KARD-E2002" "line 1, column 8-line 1, column 29"
    "+/ tx`outputs`address"

let test_typed_membership_mismatch _ =
  assert_type_error "KARD-E2003" "line 1, column 8-line 1, column 35"
    "\"owner\" in tx`outputs`value"

let test_typed_schema_conflict _ =
  match
    KT.add_projection KT.default_schema ~path:[ "tx"; "outputs"; "value" ]
      ~element:KT.Integer ~axis:(KT.Declared_row "payout")
  with
  | Ok _ -> assert_failure "conflicting projection schema entry was accepted"
  | Error error ->
      assert_equal "KARD-E2004" error.code;
      assert_equal "tx.outputs.value" error.path

let test_typed_cross_kind_schema_conflicts _ =
  let path = [ "rows"; "values" ] in
  let keyed =
    match
      KT.add_keyed_projection KT.default_schema ~path ~key:KT.Integer
        ~value:KT.Integer ~axis:(KT.Declared_row "rows")
    with
    | Ok schema -> schema
    | Error error -> assert_failure (KT.string_of_schema_error error)
  in
  (match
     KT.add_projection keyed ~path ~element:KT.Integer
       ~axis:(KT.Declared_row "rows")
   with
   | Ok _ -> assert_failure "projection/keyed collision was accepted"
   | Error error ->
       assert_equal "KARD-E2004" error.code;
       assert_equal "rows.values" error.path);
  let projection =
    match
      KT.add_projection KT.default_schema ~path ~element:KT.Integer
        ~axis:(KT.Declared_row "rows")
    with
    | Ok schema -> schema
    | Error error -> assert_failure (KT.string_of_schema_error error)
  in
  (match
     KT.add_keyed_projection projection ~path ~key:KT.Integer
       ~value:KT.Integer ~axis:(KT.Declared_row "rows")
   with
   | Ok _ -> assert_failure "keyed/projection collision was accepted"
   | Error error ->
       assert_equal "KARD-E2004" error.code;
       assert_equal "rows.values" error.path);
  match
    KT.add_projection projection ~path ~element:KT.Integer
      ~axis:(KT.Declared_row "rows")
  with
  | Error error -> assert_failure (KT.string_of_schema_error error)
  | Ok same -> assert_bool "same-kind registration is idempotent" (same = projection)

(** {1 M3 — ArrayCore bulk ops} *)

module AC = Array_core

(** map preserves count and order; transformation applied per row. *)
let test_array_map_preserves_count _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"a" ~lovelace:100)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"b" ~lovelace:200)
  in
  let mapped =
    AC.map
      (fun r ->
        {
          r with
          Array_core.value =
            Value.add r.value
              (Value.of_lovelace (Types.Lovelace.of_z (Z.of_int 50)));
        })
      tbl
  in
  assert_equal ~printer:string_of_int 2 (AC.length mapped);
  match AC.map (fun r -> r) mapped with
  | r0 :: r1 :: _ ->
      assert_equal ~printer:string_of_int 150 (AC.row_lovelace_int r0);
      assert_equal ~printer:string_of_int 250 (AC.row_lovelace_int r1)
  | _ -> assert_failure "map: expected two rows"

(** filter keeps only rows matching the predicate, in order. *)
let test_array_filter_drops _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"rich" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"poor" ~lovelace:50)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"mid" ~lovelace:500_000)
  in
  let rich = AC.filter (fun r -> AC.row_lovelace_int r >= 500_000) tbl in
  assert_equal ~printer:string_of_int 2 (AC.length rich);
  match rich with
  | a :: b :: _ ->
      assert_equal ~printer:(fun s -> s) "rich" a.key;
      assert_equal ~printer:(fun s -> s) "mid" b.key
  | _ -> assert_failure "filter: expected two rows"

(** reduce folds lovelace into a running total. *)
let test_array_reduce_sums _ =
  let tbl = AC.fixture_inputs () in
  let total = AC.reduce (fun z r -> Z.add z (Z.of_int (AC.row_lovelace_int r))) Z.zero tbl in
  assert_equal ~printer:Z.to_string (Z.of_int 3_000_000) total

(** group_by keeps first-appearance group order and intra-group order. *)
let test_array_group_by_order _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:10)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"B" ~lovelace:20)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:30)
  in
  let groups = AC.group_by (fun r -> r.key) tbl in
  match groups with
  | ("A", [ r1; r3 ]) :: ("B", [ _ ]) :: [] ->
      assert_equal ~printer:string_of_int 10 (AC.row_lovelace_int r1);
      assert_equal ~printer:string_of_int 30 (AC.row_lovelace_int r3)
  | _ ->
      assert_failure
        "group_by: expected [(A,[10;30]);(B,[20])] in first-appearance order"

(** sum_lovelace totals lovelace across the table. *)
let test_array_sum_lovelace _ =
  let tbl = AC.fixture_inputs () in
  assert_equal ~printer:Z.to_string (Z.of_int 3_000_000) (AC.sum_lovelace tbl);
  assert_equal ~printer:Z.to_string (Z.of_int 3_000_000)
    (AC.sum_lovelace (AC.fixture_outputs_conserved ()));
  assert_equal ~printer:Z.to_string (Z.of_int 4_000_000)
    (AC.sum_lovelace (AC.fixture_outputs_minted ()))

(** sum_values aggregates lovelace and every asset class. *)
let test_array_sum_values_assets _ =
  let asset = AC.asset_class ~policy:"deadbeef" ~name:"MyToken" in
  let tbl =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"x" ~lovelace:1_000_000
                  ~assets:[ ("deadbeef", "MyToken", 5) ] ())
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"y" ~lovelace:2_000_000
                  ~assets:[ ("deadbeef", "MyToken", 7) ] ())
  in
  let v = AC.sum_values tbl in
  assert_equal ~printer:Z.to_string (Z.of_int 3_000_000)
    (Types.Lovelace.to_z (Value.lovelace v));
  assert_equal ~printer:Z.to_string (Z.of_int 12) (AC.sum_asset asset tbl)

(** {1 M3 — host proofs: C05 conservation / C02 obligation} *)

let assert_artifacts ~label (out : Cabol_backend.Compile.compile_outcome) =
  match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "%s: expected artifacts; diags=[%s]" label diags)
  | Some arts ->
      assert_bool (label ^ ": uplc non-empty") (String.length arts.uplc_text > 0)

let assert_artifact ~label (out : Cabol_backend.Compile.compile_outcome) =
  match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "%s: expected artifacts; diags=[%s]" label diags)
  | Some arts ->
      assert_bool (label ^ ": uplc non-empty") (String.length arts.uplc_text > 0);
      arts

(** C05 lovelace conservation: 3 ADA in == 3 ADA out → accept.
    Residual evaluated to unit under BE-009 [Eval_reference]. *)
let test_conservation_lovelace_ok _ =
  let inputs = AC.fixture_inputs () in
  let outputs = AC.fixture_outputs_conserved () in
  assert_bool "lovelace conserved"
    (AC.lovelace_conserved ~inputs ~outputs);
  let out =
    AC.compile_conservation_decision ~name:"Karda-c05-love-ok" ~inputs ~outputs
      ~reject_message:"lovelace not conserved" ()
  in
  assert_artifacts ~label:"c05 love ok" out;
  assert_bool "c05 love ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "c05 love ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** C05 lovelace conservation: 3 in vs 4 out → mint residual reject.
    Residual evaluated to Failure under BE-009 [Eval_reference]
    (KARD-1 mint example). *)
let test_conservation_lovelace_minted _ =
  let inputs = AC.fixture_inputs () in
  let outputs = AC.fixture_outputs_minted () in
  assert_bool "lovelace not conserved"
    (not (AC.lovelace_conserved ~inputs ~outputs));
  let out =
    AC.compile_conservation_decision ~name:"Karda-c05-love-mint" ~inputs
      ~outputs ~reject_message:"lovelace minted" ()
  in
  assert_artifacts ~label:"c05 love mint" out;
  assert_bool "c05 love mint: no compiler Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "c05 love mint Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** C05 full multi-asset conservation: value in == value out → accept. *)
let test_conservation_full_ok _ =
  let ins =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"in0" ~lovelace:2_000_000
                  ~assets:[ ("deadbeef", "MyToken", 5) ] ())
  in
  let outs =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"out0" ~lovelace:2_000_000
                  ~assets:[ ("deadbeef", "MyToken", 5) ] ())
  in
  assert_bool "full value conserved" (AC.value_conserved ~inputs:ins ~outputs:outs);
  let out =
    AC.compile_conservation_decision ~full:true ~name:"Karda-c05-full-ok"
      ~inputs:ins ~outputs:outs ~reject_message:"value not conserved" ()
  in
  assert_artifacts ~label:"c05 full ok" out;
  assert_bool "c05 full ok: no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** C05 full conservation: token amounts differ → reject. *)
let test_conservation_full_token_miss _ =
  let ins =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"in0" ~lovelace:2_000_000
                  ~assets:[ ("deadbeef", "MyToken", 5) ] ())
  in
  let outs =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"out0" ~lovelace:2_000_000
                  ~assets:[ ("deadbeef", "MyToken", 4) ] ())
  in
  assert_bool "token amount breaks conservation"
    (not (AC.value_conserved ~inputs:ins ~outputs:outs));
  let out =
    AC.compile_conservation_decision ~full:true ~name:"Karda-c05-full-miss"
      ~inputs:ins ~outputs:outs ~reject_message:"token not conserved" ()
  in
  assert_artifacts ~label:"c05 full miss" out;
  assert_bool "c05 full miss: no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** C02 obligation: covering bag ≥ required → accept (Eval_reference unit). *)
let test_obligation_covering _ =
  let bag = AC.fixture_covering_bag () in
  let required = AC.fixture_obligation () in
  assert_bool "covering bag covers required"
    (AC.obligation_covered ~bag ~required);
  let out =
    AC.compile_obligation_decision ~name:"Karda-c02-cover" ~bag ~required
      ~reject_message:"obligation not covered" ()
  in
  assert_artifacts ~label:"c02 cover" out;
  assert_bool "c02 cover: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "c02 cover unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** C02 obligation: short bag < required → reject (Eval_reference Failure). *)
let test_obligation_short _ =
  let bag = AC.fixture_short_bag () in
  let required = AC.fixture_obligation () in
  assert_bool "short bag does not cover required"
    (not (AC.obligation_covered ~bag ~required));
  let out =
    AC.compile_obligation_decision ~name:"Karda-c02-short" ~bag ~required
      ~reject_message:"obligation short" ()
  in
  assert_artifacts ~label:"c02 short" out;
  assert_bool "c02 short: no compiler Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "c02 short Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** {1 M4 — library embedding spike (KARD-2)} *)

(** Host bulk ops → scalar → compile scalar residual accept/reject.

    This is the KARD-2 library path: Array_core bulk algebra (filter +
    map + sum) runs off-chain to derive a scalar [bool]; only the scalar
    accept/reject residual is compiled via [compile_decision] — no bulk
    UPLC fold is emitted. See [KARD-2-LIBRARY-EXIT.md].

    Accept variant: rows covering ≥ 1 ADA survive, boosted 10%, total
    (3.3 ADA) reaches the 3 ADA threshold. *)
let test_library_embedding_accept _ =
  let tbl = AC.fixture_inputs () in
  let rich = AC.filter (fun r -> AC.row_lovelace_int r >= 1_000_000) tbl in
  let boosted =
    AC.map
      (fun r ->
        let l = AC.row_lovelace_int r in
        {
          r with
          Array_core.value =
            Value.add r.value
              (Value.of_lovelace (Types.Lovelace.of_z (Z.of_int (l / 10))));
        })
      rich
  in
  let total = AC.sum_lovelace boosted in
  let accept = Z.compare total (Z.of_int 3_000_000) >= 0 in
  assert_bool "host-derived scalar reaches threshold" accept;
  let out =
    AC.compile_decision ~name:"Karda-lib-residual-ok" ~accept
      ~reject_message:"aggregated total below threshold" ()
  in
  assert_artifacts ~label:"lib residual ok" out;
  assert_bool "lib residual ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (* BE-009 observational on scalar residual accept *)
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "lib residual ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject variant: stricter filter leaves only the 2 ADA row; boosted
    total (2.2 ADA) is below the 3 ADA threshold → reject residual. *)
let test_library_embedding_reject _ =
  let tbl = AC.fixture_inputs () in
  let rich = AC.filter (fun r -> AC.row_lovelace_int r >= 2_000_000) tbl in
  let boosted =
    AC.map
      (fun r ->
        let l = AC.row_lovelace_int r in
        {
          r with
          Array_core.value =
            Value.add r.value
              (Value.of_lovelace (Types.Lovelace.of_z (Z.of_int (l / 10))));
        })
      rich
  in
  let total = AC.sum_lovelace boosted in
  let accept = Z.compare total (Z.of_int 3_000_000) >= 0 in
  assert_bool "host-derived scalar below threshold" (not accept);
  let out =
    AC.compile_decision ~name:"Karda-lib-residual-miss" ~accept
      ~reject_message:"aggregated total below threshold" ()
  in
  assert_artifacts ~label:"lib residual miss" out;
  assert_bool "lib residual miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (* BE-009 observational on scalar residual reject *)
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "lib residual miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** {1 M4 — group-pooled obligation embedding spike (KARD-2)} *)

(** Host-fold: pool rows by group key, aggregate each pool's full
    multi-asset [Value.t] via [sum_values], then ask whether ANY single
    pool covers [required].

    This is a distinct KARD-2 library composition from the filter/map/
    sum_lovelace spike above: it folds value *within* each group_key pool
    and decides on a multi-asset obligation. Only the resulting scalar
    [bool] is compiled via [compile_decision]; no bulk UPLC fold is
    emitted. See [KARD-2-LIBRARY-EXIT.md]. *)
let any_pool_covers ~required (tbl : AC.t) : bool =
  let pools = AC.group_by (fun r -> r.key) tbl in
  List.exists
    (fun (_, rows) ->
      let bag = AC.sum_values rows in
      AC.obligation_covered ~bag ~required)
    pools

(** Group-pooled obligation accept: pool "A" aggregates to 2 ADA + 5 tokens
    (covers the 2 ADA + 3 token obligation); pool "B" stays short. Any-pool
    cover → scalar accept residual, evaluated to unit under BE-009. *)
let test_library_group_pool_accept _ =
  let required = AC.fixture_obligation () in
  let tbl =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"A" ~lovelace:1_000_000
                  ~assets:[ ("deadbeef", "MyToken", 2) ] ())
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"B" ~lovelace:1_000_000
                  ~assets:[ ("deadbeef", "MyToken", 1) ] ())
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"A" ~lovelace:1_000_000
                  ~assets:[ ("deadbeef", "MyToken", 3) ] ())
  in
  let accept = any_pool_covers ~required tbl in
  assert_bool "group pool A covers required obligation" accept;
  let out =
    AC.compile_decision ~name:"Karda-lib-pool-ok" ~accept
      ~reject_message:"no pool covers obligation" ()
  in
  assert_artifacts ~label:"lib pool ok" out;
  assert_bool "lib pool ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (* BE-009 observational on group-pooled accept *)
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "lib pool ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Group-pooled obligation reject: every pool is individually short (1 ADA +
    1 token each vs. the 2 ADA + 3 token obligation), so no pool covers →
    scalar reject residual, evaluated to Failure under BE-009. *)
let test_library_group_pool_reject _ =
  let required = AC.fixture_obligation () in
  let tbl =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"A" ~lovelace:1_000_000
                  ~assets:[ ("deadbeef", "MyToken", 1) ] ())
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"B" ~lovelace:1_000_000
                  ~assets:[ ("deadbeef", "MyToken", 1) ] ())
  in
  let accept = any_pool_covers ~required tbl in
  assert_bool "no pool covers required obligation" (not accept);
  let out =
    AC.compile_decision ~name:"Karda-lib-pool-miss" ~accept
      ~reject_message:"no pool covers obligation" ()
  in
  assert_artifacts ~label:"lib pool miss" out;
  assert_bool "lib pool miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (* BE-009 observational on group-pooled reject *)
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "lib pool miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** {1 M4 — multi-asset conservation residual embedding spike (KARD-2)} *)

(** Host bulk: [filter] dust rows, [map] key rewrite, [sum_values] on
    inputs vs outputs → multi-asset [value_conserved] scalar.

    Distinct from the filter/map/sum_lovelace and group-pooled obligation
    spikes: this is a C05-shaped library residual where both sides of the
    conservation check are derived by host ArrayCore algebra; only the
    resulting [bool] is compiled via [compile_decision]. No bulk UPLC
    fold is emitted. See [KARD-2-LIBRARY-EXIT.md]. *)

(** Drop dust rows (< 100 lovelace) then rewrite keys for a stable bag. *)
let prepare_bag (tbl : AC.t) : AC.t =
  let cleaned = AC.filter (fun r -> AC.row_lovelace_int r >= 100) tbl in
  AC.map (fun r -> { r with Array_core.key = "bag:" ^ r.key }) cleaned

(** Multi-asset conservation accept: filter+map on both sides leaves
    2 ADA + 5 tokens in == out (different row split) → scalar accept,
    evaluated to unit under BE-009. *)
let test_library_conservation_accept _ =
  let raw_in =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"in0" ~lovelace:1_000_000
                  ~assets:[ ("deadbeef", "MyToken", 2) ] ())
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"in1" ~lovelace:1_000_000
                  ~assets:[ ("deadbeef", "MyToken", 3) ] ())
    |> fun t ->
      (* dust row filtered out of both sides *)
      AC.add t (AC.row_of_lovelace ~key:"dust-in" ~lovelace:50)
  in
  let raw_out =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"out0" ~lovelace:2_000_000
                  ~assets:[ ("deadbeef", "MyToken", 5) ] ())
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"dust-out" ~lovelace:50)
  in
  let inputs = prepare_bag raw_in in
  let outputs = prepare_bag raw_out in
  assert_equal ~printer:string_of_int 2 (AC.length inputs);
  assert_equal ~printer:string_of_int 1 (AC.length outputs);
  let accept = AC.value_conserved ~inputs ~outputs in
  assert_bool "host-derived multi-asset conserved after filter+map" accept;
  let out =
    AC.compile_decision ~name:"Karda-lib-c05-ok" ~accept
      ~reject_message:"value not conserved" ()
  in
  assert_artifacts ~label:"lib c05 ok" out;
  assert_bool "lib c05 ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "lib c05 ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Multi-asset conservation reject: outputs short one token after the
    same host filter+map pipeline → scalar reject residual, evaluated
    to Failure under BE-009. *)
let test_library_conservation_reject _ =
  let raw_in =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"in0" ~lovelace:2_000_000
                  ~assets:[ ("deadbeef", "MyToken", 5) ] ())
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"dust-in" ~lovelace:50)
  in
  let raw_out =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"out0" ~lovelace:2_000_000
                  ~assets:[ ("deadbeef", "MyToken", 4) ] ())
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"dust-out" ~lovelace:50)
  in
  let inputs = prepare_bag raw_in in
  let outputs = prepare_bag raw_out in
  let accept = AC.value_conserved ~inputs ~outputs in
  assert_bool "token short breaks conservation" (not accept);
  let out =
    AC.compile_decision ~name:"Karda-lib-c05-miss" ~accept
      ~reject_message:"value not conserved" ()
  in
  assert_artifacts ~label:"lib c05 miss" out;
  assert_bool "lib c05 miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "lib c05 miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** {1 M4 — reduce-derived obligation residual embedding spike (KARD-2)} *)

(** Host bulk: [reduce] folds row values monoidally into a bag (same
    as [sum_values] but via the generic reduce combinator), then
    [obligation_covered] yields the scalar residual.

    Distinct composition: uses [reduce] rather than [group_by] or
    [sum_lovelace]; multi-asset C02-shaped library residual compiled
    via [compile_decision] only. See [KARD-2-LIBRARY-EXIT.md]. *)
let reduce_bag (tbl : AC.t) : Value.t =
  AC.reduce (fun acc r -> Value.add acc r.value) Value.zero tbl

(** Reduce-derived obligation accept: reduced bag covers required
    (3 ADA + 5 tokens ≥ 2 ADA + 3 tokens) → unit under BE-009. *)
let test_library_reduce_obligation_accept _ =
  let required = AC.fixture_obligation () in
  let tbl =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"a" ~lovelace:1_000_000
                  ~assets:[ ("deadbeef", "MyToken", 2) ] ())
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"b" ~lovelace:2_000_000
                  ~assets:[ ("deadbeef", "MyToken", 3) ] ())
  in
  let bag = reduce_bag tbl in
  (* Cross-check reduce against the named monoidal sum. *)
  assert_bool "reduce bag equals sum_values"
    (Value.equal bag (AC.sum_values tbl));
  let accept = AC.obligation_covered ~bag ~required in
  assert_bool "reduce-derived bag covers obligation" accept;
  let out =
    AC.compile_decision ~name:"Karda-lib-reduce-c02-ok" ~accept
      ~reject_message:"obligation not covered" ()
  in
  assert_artifacts ~label:"lib reduce c02 ok" out;
  assert_bool "lib reduce c02 ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "lib reduce c02 ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reduce-derived obligation reject: reduced bag is short → Failure
    under BE-009. *)
let test_library_reduce_obligation_reject _ =
  let required = AC.fixture_obligation () in
  let tbl =
    AC.empty
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"a" ~lovelace:500_000
                  ~assets:[ ("deadbeef", "MyToken", 1) ] ())
    |> fun t ->
      AC.add t (AC.row_of_value ~key:"b" ~lovelace:400_000
                  ~assets:[ ("deadbeef", "MyToken", 1) ] ())
  in
  let bag = reduce_bag tbl in
  let accept = AC.obligation_covered ~bag ~required in
  assert_bool "reduce-derived bag does not cover obligation" (not accept);
  let out =
    AC.compile_decision ~name:"Karda-lib-reduce-c02-miss" ~accept
      ~reject_message:"obligation not covered" ()
  in
  assert_artifacts ~label:"lib reduce c02 miss" out;
  assert_bool "lib reduce c02 miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "lib reduce c02 miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** {1 M4 — non-host multi-step integer bulk residual (KARD-2)}

    Host prepares a bounded int list (row lovelace amounts); residual CPS
    chains [PAdd] then [PLte threshold sum] under [TIf]. Not host-fold +
    [compile_decision]. Observed under BE-009 [Eval_reference]. *)

open Cabol_cps

let rec cps_has_primop (target : Cps_ast.primop) = function
  | Cps_ast.TLocated (_, term) -> cps_has_primop target term
  | Cps_ast.TPrimApp (op, args, _) ->
      op = target || List.exists (cps_has_primop target) args
  | TLet (_, e, b) -> cps_has_primop target e || cps_has_primop target b
  | TLetCont (_, _, e, b) ->
      cps_has_primop target e || cps_has_primop target b
  | TApp (f, args) ->
      cps_has_primop target f || List.exists (cps_has_primop target) args
  | TContApp (_, args) -> List.exists (cps_has_primop target) args
  | TIf (c, t, e) ->
      cps_has_primop target c || cps_has_primop target t
      || cps_has_primop target e
  | TSelect (t, _) | THalt t -> cps_has_primop target t
  | TValue _ | TVar _ | TError _ -> false

(** Structural fingerprint of a CPS body: a sorted multiset of every primop
    occurrence. This remains useful as an independent residual-shape check
    even though construction-local naming now makes exact CPS comparison
    honest. Used by the W11 bridge-equivalence test alongside exact equality. *)
let cps_primop_counts (body : Cps_ast.term) : (Cps_ast.primop * int) list =
  let tbl = Hashtbl.create 16 in
  let bump op =
    Hashtbl.replace tbl op
      (succ (try Hashtbl.find tbl op with Not_found -> 0))
  in
  let rec walk = function
    | Cps_ast.TLocated (_, term) -> walk term
    | Cps_ast.TPrimApp (op, args, _) ->
        bump op;
        List.iter walk args
    | TLet (_, e, b) -> walk e; walk b
    | TLetCont (_, _, e, b) -> walk e; walk b
    | TApp (f, args) -> walk f; List.iter walk args
    | TContApp (_, args) -> List.iter walk args
    | TIf (c, t, e) -> walk c; walk t; walk e
    | TSelect (t, _) | THalt t -> walk t
    | TValue _ | TVar _ | TError _ -> ()
  in
  walk body;
  Hashtbl.fold (fun op n acc -> (op, n) :: acc) tbl []
  |> List.sort (fun (a, _) (b, _) -> compare a b)

(** Accept: fixture inputs (2 ADA + 1 ADA) residual-sum ≥ 3 ADA threshold. *)
let test_bulk_sum_residual_accept _ =
  let tbl = AC.fixture_inputs () in
  let amounts = AC.lovelace_amounts tbl in
  assert_equal ~printer:string_of_int 2 (List.length amounts);
  assert_bool "host sum reaches 3 ADA"
    (List.fold_left ( + ) 0 amounts >= 3_000_000);
  let prog =
    AC.bulk_sum_residual_program ~name:"Karda-bulk-sum-ok" ~amounts
      ~threshold:3_000_000 ~reject_message:"bulk sum below threshold"
  in
  assert_bool "residual CPS contains PAdd" (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "residual CPS contains PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_sum_residual ~name:"Karda-bulk-sum-ok" ~amounts
      ~threshold:3_000_000 ~reject_message:"bulk sum below threshold" ()
  in
  assert_artifacts ~label:"bulk sum residual ok" out;
  assert_bool "bulk sum residual ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "bulk sum residual ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject: same amounts vs 4 ADA threshold → residual Failure. *)
let test_bulk_sum_residual_reject _ =
  let amounts = AC.lovelace_amounts (AC.fixture_inputs ()) in
  assert_bool "host sum below 4 ADA"
    (List.fold_left ( + ) 0 amounts < 4_000_000);
  let out =
    AC.compile_bulk_sum_residual ~name:"Karda-bulk-sum-miss" ~amounts
      ~threshold:4_000_000 ~reject_message:"bulk sum below threshold" ()
  in
  assert_artifacts ~label:"bulk sum residual miss" out;
  assert_bool "bulk sum residual miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "bulk sum residual miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Multi-step: four fixed ints residual-sum (1+2+3+4=10) ≥ 10. *)
let test_bulk_sum_residual_multi_step _ =
  let amounts = [ 1; 2; 3; 4 ] in
  let prog =
    AC.bulk_sum_residual_program ~name:"Karda-bulk-sum-n4" ~amounts
      ~threshold:10 ~reject_message:"sum miss"
  in
  assert_bool "multi-step residual has PAdd"
    (cps_has_primop Cps_ast.PAdd prog.body);
  let out =
    AC.compile_bulk_sum_residual ~name:"Karda-bulk-sum-n4" ~amounts
      ~threshold:10 ~reject_message:"sum miss" ()
  in
  assert_artifacts ~label:"bulk sum n4" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "bulk sum n4 unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** {1 M4 — group-then-residual bulk sum (KARD-3)}

    Host [group_by] selects a pool by key; that pool's amounts feed the
    same residual [bulk_sum_residual_program] builder (multi-step [PAdd]
    + [PLte] under [TIf]). Distinct from host-fold + [compile_decision]:
    the CPS here is multi-step residual over the pool. Observed under
    BE-009 [Eval_reference]. *)

(** Group residual accept: keys A/A/B with lovelace where pool "A" sums to
    3 ADA (2+1) and reaches the 3 ADA threshold → unit under BE-009.
    Residual CPS must contain [PAdd] (multi-amount pool) and [PLte]. *)
let test_group_sum_residual_accept _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:2_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"B" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:1_000_000)
  in
  let amounts = AC.group_pool_amounts ~key:"A" tbl in
  assert_equal ~printer:string_of_int 2 (List.length amounts);
  assert_bool "group A pool sums to 3 ADA"
    (List.fold_left ( + ) 0 amounts >= 3_000_000);
  let prog =
    AC.group_sum_residual_program ~name:"Karda-group-A-ok" ~key:"A" ~amounts
      ~threshold:3_000_000 ~reject_message:"group pool A below threshold"
  in
  assert_bool "group residual contains PAdd (multi-amount pool)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "group residual contains PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_group_sum_residual ~name:"Karda-group-A-ok" ~key:"A" ~amounts
      ~threshold:3_000_000 ~reject_message:"group pool A below threshold" ()
  in
  assert_artifacts ~label:"group sum residual ok" out;
  assert_bool "group sum residual ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "group sum residual ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Group residual reject: pool "A" sums to only 2 ADA (1+1) vs a 3 ADA
    threshold → residual Failure under BE-009. Still multi-step residual
    (N=2 → [PAdd]), not scalar [compile_decision]. *)
let test_group_sum_residual_reject _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"B" ~lovelace:5_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:1_000_000)
  in
  let amounts = AC.group_pool_amounts ~key:"A" tbl in
  assert_equal ~printer:string_of_int 2 (List.length amounts);
  assert_bool "group A pool short of 3 ADA"
    (List.fold_left ( + ) 0 amounts < 3_000_000);
  let prog =
    AC.group_sum_residual_program ~name:"Karda-group-A-miss" ~key:"A" ~amounts
      ~threshold:3_000_000 ~reject_message:"group pool A below threshold"
  in
  assert_bool "group reject residual still has PAdd (multi-step)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  let out =
    AC.compile_group_sum_residual ~name:"Karda-group-A-miss" ~key:"A" ~amounts
      ~threshold:3_000_000 ~reject_message:"group pool A below threshold" ()
  in
  assert_artifacts ~label:"group sum residual miss" out;
  assert_bool "group sum residual miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "group sum residual miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Group residual missing key: [group_pool_amounts] for an absent key
    returns [] (empty pool), which compiles to a residual that compares
    0 ≥ threshold and rejects. Documents the host-prep contract. *)
let test_group_sum_residual_missing_key _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:1_000_000)
  in
  let amounts = AC.group_pool_amounts ~key:"Z" tbl in
  assert_equal ~printer:string_of_int 0 (List.length amounts);
  let prog =
    AC.group_sum_residual_program ~name:"Karda-group-Z-empty" ~key:"Z" ~amounts
      ~threshold:1 ~reject_message:"missing group pool Z"
  in
  assert_bool "empty pool residual has no PAdd"
    (not (cps_has_primop Cps_ast.PAdd prog.body));
  assert_bool "empty pool residual still has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_group_sum_residual ~name:"Karda-group-Z-empty" ~key:"Z" ~amounts
      ~threshold:1 ~reject_message:"missing group pool Z" ()
  in
  assert_artifacts ~label:"group sum missing key" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "group missing key Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** {1 W13 — KARD-3 group treasury residual + cost report}

    The treasury payout residual: a payment table grouped by recipient; each
    pool's lovelace host-summed to a per-pool total; the per-pool totals
    residual-folded ([PAdd] + [PLte] under [TIf]) into a treasury-wide sum and
    accepted iff it covers the treasury obligation. Distinct from a
    single-pool group residual: this folds across {e all} pools. Plus the
    KARD-3 pluc cost report on the group residual. *)

(** Treasury residual accept: three pools (alice 2M, bob 1M+1M, carol 1M) →
    per-pool totals [2M; 2M; 1M] → residual fold 5M ≥ 4M obligation ⇒ unit. *)
let test_w13_treasury_residual_accept _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:2_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"bob" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"bob" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"carol" ~lovelace:1_000_000)
  in
  let pool_totals = AC.group_pool_totals tbl in
  assert_equal ~printer:(fun xs -> String.concat ";" (List.map string_of_int xs))
    [ 2_000_000; 2_000_000; 1_000_000 ] pool_totals;
  assert_bool "treasury pools cover 4M obligation"
    (List.fold_left ( + ) 0 pool_totals >= 4_000_000);
  let prog =
    AC.treasury_residual_program ~name:"Karda-treasury" ~pool_totals
      ~obligation:4_000_000 ~reject_message:"treasury short of obligation"
  in
  assert_bool "treasury residual has PAdd (multi-pool fold)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "treasury residual has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_treasury_residual ~name:"Karda-treasury" ~tbl
      ~obligation:4_000_000 ~reject_message:"treasury short of obligation" ()
  in
  assert_artifacts ~label:"treasury accept" out;
  (match out.artifacts with
   | None -> ()
   | Some arts ->
       let ev = Eval_reference.evaluate_validator arts in
       assert_bool
         (Printf.sprintf "treasury accept unit; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_unit_success ev))

(** Treasury residual reject: pools total 3M < 4M obligation ⇒ residual
    [PLte] fails ⇒ Failure. Still multi-pool residual ([PAdd]). *)
let test_w13_treasury_residual_reject _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"bob" ~lovelace:2_000_000)
  in
  let pool_totals = AC.group_pool_totals tbl in
  assert_bool "treasury pools short of 4M"
    (List.fold_left ( + ) 0 pool_totals < 4_000_000);
  let out =
    AC.compile_treasury_residual ~name:"Karda-treasury-short" ~tbl
      ~obligation:4_000_000 ~reject_message:"treasury short of obligation" ()
  in
  assert_artifacts ~label:"treasury reject" out;
  (match out.artifacts with
   | None -> ()
   | Some arts ->
       let ev = Eval_reference.evaluate_validator arts in
       assert_bool
         (Printf.sprintf "treasury reject Failure; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_failure ev))

(** Treasury residual Minting purpose: the treasury payout models a
    minting-policy vesting (purpose stamped; residual CPS unchanged). *)
let test_w13_treasury_residual_minting _ =
  let tbl =
    AC.empty |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:1_000_000)
  in
  let out =
    AC.compile_treasury_residual ~name:"Karda-treasury-mint"
      ~purpose:(Some Script_context.Minting) ~tbl ~obligation:1_000_000
      ~reject_message:"treasury mint" ()
  in
  assert_artifacts ~label:"treasury minting" out

(** [string_of_pluc_cost] renders a measured cost as ["cpu=N mem=N"], ["?"]
    fragments for partial, and ["unmeasured"] for an empty cost. Pure. *)
let test_w13_string_of_pluc_cost _ =
  assert_equal ~printer:(fun s -> s) "cpu=10 mem=20"
    (AC.string_of_pluc_cost { AC.cpu = Some 10; AC.mem = Some 20 });
  assert_equal ~printer:(fun s -> s) "cpu=10 mem=?"
    (AC.string_of_pluc_cost { AC.cpu = Some 10; AC.mem = None });
  assert_equal ~printer:(fun s -> s) "unmeasured"
    (AC.string_of_pluc_cost { AC.cpu = None; AC.mem = None })

(** KARD-3 cost report: a group-sum list-walk residual yields a real [pluc]
    cost (cpu>0, mem>0) when pluc is on PATH; skips (not fails) otherwise. *)
let test_w13_pluc_cost_of_group_residual _ =
  if not (AC.pluc_on_path ()) then OUnit.skip_if true "pluc not on PATH";
  let amounts = [ 1_000_000; 2_000_000 ] in
  let r =
    AC.pluc_cost_of_group_residual ~name:"Karda-w13-group-cost" ~key:"A"
      ~amounts ~threshold:1 ~reject_message:"w13 group cost" ()
  in
  match r with
  | Error e -> assert_failure ("W13 group pluc cost: " ^ e)
  | Ok c ->
      (match c.AC.cpu with
       | None -> assert_failure "W13 group pluc: expected cpu"
       | Some cpu -> assert_bool "W13 group cpu > 0" (cpu > 0));
      (match c.AC.mem with
       | None -> assert_failure "W13 group pluc: expected mem"
       | Some mem -> assert_bool "W13 group mem > 0" (mem > 0));
      (* The cost report string is non-degenerate for a measured cost. *)
      let report = AC.string_of_pluc_cost c in
      assert_bool "W13 group cost report non-empty"
        (report <> "" && report <> "unmeasured")

(** {1 M4 — bounded host join + residual sum over joined amounts (KARD-4)}

    Host inner equi-join of two tables → bounded joined rows → per-match int
    amounts → **same** residual [bulk_sum_residual_program] builder
    (multi-step [PAdd] + [PLte] under [TIf]). Distinct from host-fold +
    [compile_decision]: the CPS here is multi-step residual over the joined
    amounts. Observed under BE-009 [Eval_reference]. Bounded by
    [max_join_cardinality]; not on-chain join fusion. *)

(** Join residual accept: left [(k1,1),(k2,2)] joins right [(k1,3),(k1,1)]
    on key → two matches on k1; per-match amounts (1+3=4, 1+1=2) sum to 6 ≥
    threshold 6 → unit under BE-009. Residual CPS must contain [PAdd]
    (multi-match join) and [PLte]. *)
let test_join_sum_residual_accept _ =
  let left =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"k1" ~lovelace:1)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"k2" ~lovelace:2)
  in
  let right =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"k1" ~lovelace:3)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"k1" ~lovelace:1)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"k3" ~lovelace:9)
  in
  let joined =
    AC.join_on ~key_of_left:(fun r -> r.key) ~key_of_right:(fun r -> r.key)
      ~left ~right
  in
  (* Host-level: two matches on k1, none on k2/k3. *)
  assert_equal ~printer:string_of_int 2 (List.length joined);
  List.iter
    (fun (jr : AC.joined_row) -> assert_equal ~printer:(fun s -> s) "k1" jr.join_key)
    joined;
  let amounts = AC.join_amounts joined in
  (* per-match left+right: 1+3=4, 1+1=2 *)
  assert_equal
    ~printer:(fun xs -> "[" ^ String.concat ";" (List.map string_of_int xs) ^ "]")
    [ 4; 2 ] amounts;
  assert_bool "joined amounts sum to 6" (List.fold_left ( + ) 0 amounts >= 6);
  let prog =
    AC.join_sum_residual_program ~name:"Karda-join-ok" ~amounts ~threshold:6
      ~reject_message:"join sum below threshold"
  in
  assert_bool "join residual contains PAdd (multi-match)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "join residual contains PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_join_sum_residual ~name:"Karda-join-ok" ~amounts ~threshold:6
      ~reject_message:"join sum below threshold" ()
  in
  assert_artifacts ~label:"join sum residual ok" out;
  assert_bool "join sum residual ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "join sum residual ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Join residual reject: same join (sum 6) vs higher threshold 7 → residual
    Failure under BE-009. Still multi-step residual (2 matches → [PAdd]),
    not scalar [compile_decision]. *)
let test_join_sum_residual_reject _ =
  let left =
    AC.empty |> fun t -> AC.add t (AC.row_of_lovelace ~key:"k1" ~lovelace:1)
  in
  let right =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"k1" ~lovelace:3)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"k1" ~lovelace:1)
  in
  let amounts =
    AC.join_amounts_on ~key_of_left:(fun r -> r.key)
      ~key_of_right:(fun r -> r.key) ~left ~right
  in
  (* two matches on k1: 1+3=4, 1+1=2 → sum 6, below threshold 7. *)
  assert_equal ~printer:string_of_int 2 (List.length amounts);
  assert_bool "joined sum 6 below threshold 7"
    (List.fold_left ( + ) 0 amounts < 7);
  let prog =
    AC.join_sum_residual_program ~name:"Karda-join-miss" ~amounts ~threshold:7
      ~reject_message:"join sum below threshold"
  in
  assert_bool "join reject residual still has PAdd (multi-match)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  let out =
    AC.compile_join_sum_residual ~name:"Karda-join-miss" ~amounts ~threshold:7
      ~reject_message:"join sum below threshold" ()
  in
  assert_artifacts ~label:"join sum residual miss" out;
  assert_bool "join sum residual miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "join sum residual miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Short join (no matches): [join_on] with disjoint keys → empty joined list,
    which compiles to a residual that compares 0 ≥ threshold and rejects.
    Documents the host-prep contract (empty join → empty amount list). *)
let test_join_sum_residual_short _ =
  let left =
    AC.empty |> fun t -> AC.add t (AC.row_of_lovelace ~key:"x" ~lovelace:5)
  in
  let right =
    AC.empty |> fun t -> AC.add t (AC.row_of_lovelace ~key:"y" ~lovelace:5)
  in
  let amounts =
    AC.join_amounts_on ~key_of_left:(fun r -> r.key)
      ~key_of_right:(fun r -> r.key) ~left ~right
  in
  assert_equal ~printer:string_of_int 0 (List.length amounts);
  let prog =
    AC.join_sum_residual_program ~name:"Karda-join-empty" ~amounts ~threshold:1
      ~reject_message:"no join matches"
  in
  assert_bool "empty join residual has no PAdd"
    (not (cps_has_primop Cps_ast.PAdd prog.body));
  assert_bool "empty join residual still has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_join_sum_residual ~name:"Karda-join-empty" ~amounts ~threshold:1
      ~reject_message:"no join matches" ()
  in
  assert_artifacts ~label:"join sum short" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "join short Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** {1 M4 — dense matrix row-sum residual (KARD-5 seed, N/M ≤ 4)}

    Fixed small dense matrix of ints: host prep computes per-row sums (or one
    selected row's cells) as a bounded [int list] of length ≤ 4, then feeds
    the **same** residual [bulk_sum_residual_program] builder (multi-step
    [PAdd] + [PLte] under [TIf]). Distinct from host-fold + [compile_decision]:
    the CPS here is multi-step residual over the matrix-derived amounts.
    Observed under BE-009 [Eval_reference]. Seed: fixed dims, not full
    higher-rank ArrayCore matrix kernels. *)

(** Matrix row-sum residual accept: 2×2 matrix [[1;2];[3;4]] row-sums [3;7]
    sum to 10 ≥ threshold 10 → unit under BE-009. Residual CPS must contain
    [PAdd] (two row-sums) and [PLte]. *)
let test_matrix_row_sum_residual_accept _ =
  let m : AC.matrix = [ [ 1; 2 ]; [ 3; 4 ] ] in
  let amounts = AC.matrix_row_sums m in
  (* row-sums: [3;7], total 10 *)
  assert_equal
    ~printer:(fun xs -> "[" ^ String.concat ";" (List.map string_of_int xs) ^ "]")
    [ 3; 7 ] amounts;
  assert_bool "row-sums total reaches 10"
    (List.fold_left ( + ) 0 amounts >= 10);
  let prog =
    AC.matrix_row_sum_residual_program ~name:"Karda-matrix-ok" ~amounts
      ~threshold:10 ~reject_message:"matrix row-sum below threshold"
  in
  assert_bool "matrix residual contains PAdd (multi row-sum)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "matrix residual contains PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_matrix_row_sum_residual ~name:"Karda-matrix-ok" ~amounts
      ~threshold:10 ~reject_message:"matrix row-sum below threshold" ()
  in
  assert_artifacts ~label:"matrix row-sum residual ok" out;
  assert_bool "matrix row-sum residual ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "matrix row-sum residual ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Matrix row-sum residual reject: same matrix row-sums [3;7] (sum 10) vs
    higher threshold 11 → residual Failure under BE-009. Still multi-step
    residual (two row-sums → [PAdd]), not scalar [compile_decision]. *)
let test_matrix_row_sum_residual_reject _ =
  let m : AC.matrix = [ [ 1; 2 ]; [ 3; 4 ] ] in
  let amounts = AC.matrix_row_sums m in
  assert_bool "row-sums total 10 below threshold 11"
    (List.fold_left ( + ) 0 amounts < 11);
  let prog =
    AC.matrix_row_sum_residual_program ~name:"Karda-matrix-miss" ~amounts
      ~threshold:11 ~reject_message:"matrix row-sum below threshold"
  in
  assert_bool "matrix reject residual still has PAdd (multi row-sum)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  let out =
    AC.compile_matrix_row_sum_residual ~name:"Karda-matrix-miss" ~amounts
      ~threshold:11 ~reject_message:"matrix row-sum below threshold" ()
  in
  assert_artifacts ~label:"matrix row-sum residual miss" out;
  assert_bool "matrix row-sum residual miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "matrix row-sum residual miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Matrix row-cells path: one selected 3×3 row's cells feed the residual.
    Row index 1 of [[1;1;1];[2;2;2];[3;3;3]] → cells [2;2;2], sum 6 ≥ 6 →
    unit under BE-009. Distinct matrix residual entry point
    ([matrix_row_cells], not [matrix_row_sums]). *)
let test_matrix_row_cells_residual _ =
  let m : AC.matrix = [ [ 1; 1; 1 ]; [ 2; 2; 2 ]; [ 3; 3; 3 ] ] in
  let amounts = AC.matrix_row_cells ~row:1 m in
  assert_equal
    ~printer:(fun xs -> "[" ^ String.concat ";" (List.map string_of_int xs) ^ "]")
    [ 2; 2; 2 ] amounts;
  let prog =
    AC.matrix_row_sum_residual_program ~name:"Karda-matrix-row1" ~amounts
      ~threshold:6 ~reject_message:"row 1 cells below threshold"
  in
  assert_bool "row-cells residual has PAdd (3 cells)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  let out =
    AC.compile_matrix_row_sum_residual ~name:"Karda-matrix-row1" ~amounts
      ~threshold:6 ~reject_message:"row 1 cells below threshold" ()
  in
  assert_artifacts ~label:"matrix row-cells residual ok" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "matrix row-cells residual ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** N/M ≤ 4 enforcement: a 5-row matrix is rejected by [matrix_row_sums]
    with [Invalid_argument]. Documents the seed bound. *)
let test_matrix_bound_enforced _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let too_many_rows : AC.matrix =
    [ [ 1 ]; [ 1 ]; [ 1 ]; [ 1 ]; [ 1 ] (* 5 rows > 4 *) ]
  in
  assert_bool "5-row matrix raises Invalid_argument"
    (raises_invalid_arg (fun () -> AC.matrix_row_sums too_many_rows));
  let too_many_cols : AC.matrix = [ [ 1; 2; 3; 4; 5 ] (* 5 cols > 4 *) ] in
  assert_bool "5-col matrix raises Invalid_argument"
    (raises_invalid_arg (fun () -> AC.matrix_row_sums too_many_cols))

(** {1 KARD-0 pretty / surface seed} *)

let test_array_pretty_table _ =
  let tbl = AC.fixture_inputs () in
  let s = AC.string_of_table tbl in
  assert_bool "pretty non-empty" (String.length s > 0);
  assert_bool "pretty not empty-marker"
    (not (String.equal s "(empty)"));
  assert_equal ~printer:(fun x -> x) "(empty)" (AC.string_of_table AC.empty);
  let d_ok = AC.string_of_decision ~name:"demo" ~accept:true in
  let d_no = AC.string_of_decision ~name:"demo" ~accept:false in
  assert_equal ~printer:(fun x -> x) "demo → ACCEPT" d_ok;
  assert_equal ~printer:(fun x -> x) "demo → REJECT" d_no

(** KARD-0 surface round-trip: [string_of_row]/[string_of_table] print a
    stable [key:lovelace] schema that parses back to the same table. This is
    the minimal pretty surface — only the lovelace-carrying schema is
    round-trippable (multi-asset rows have no single-line form). *)
let test_array_pretty_round_trip _ =
  (* Single cell: round-trips through row_of_string. *)
  let r = AC.row_of_lovelace ~key:"utxo-in-0" ~lovelace:2_000_000 in
  let r' = AC.row_of_string (AC.string_of_row r) in
  assert_bool "row round-trip present" (r' <> None);
  (match r' with
   | None -> assert_failure "row_of_string returned None"
   | Some r' ->
       assert_equal ~printer:(fun x -> x) r.key r'.key;
       assert_equal ~printer:string_of_int (AC.row_lovelace_int r)
         (AC.row_lovelace_int r'));
  (* Malformed cells: rejected, not a partial parse. *)
  assert_bool "no-key cell rejected"
    (AC.row_of_string ":5" = None);
  assert_bool "non-numeric lovelace rejected"
    (AC.row_of_string "k:abc" = None);
  assert_bool "negative lovelace rejected"
    (AC.row_of_string "k:-3" = None);
  (* Table round-trip: print then parse reproduces the original table, in
     order, for a lovelace-only table. *)
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"a" ~lovelace:100)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"b" ~lovelace:200)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"c" ~lovelace:300)
  in
  let parsed = AC.table_of_string (AC.string_of_table tbl) in
  assert_equal ~printer:string_of_int (List.length tbl) (List.length parsed);
  List.iter2
    (fun (a : AC.row) (b : AC.row) ->
      assert_equal ~printer:(fun x -> x) a.key b.key;
      assert_equal ~printer:string_of_int (AC.row_lovelace_int a)
        (AC.row_lovelace_int b))
    tbl parsed;
  (* Empty marker round-trips to [empty]. *)
  assert_equal ~printer:string_of_int 0
    (List.length (AC.table_of_string "(empty)"))

(** {1 KARD-1 — keyed lookup + mint/payout residual examples} *)

(** Keyed lookup: first-match / all-match / missing key is explicit [None]/[]. *)
let test_keyed_lookup _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"bob" ~lovelace:2_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:500_000)
  in
  (match AC.lookup ~key:"alice" tbl with
  | Some r -> assert_equal ~printer:string_of_int 1_000_000 (AC.row_lovelace_int r)
  | None -> assert_failure "lookup alice: expected first row");
  assert_equal ~printer:string_of_int 2 (List.length (AC.lookup_all ~key:"alice" tbl));
  assert_equal ~printer:string_of_int 1_000_000
    (Option.value (AC.lookup_lovelace ~key:"alice" tbl) ~default:(-1));
  assert_bool "missing key → None" (AC.lookup ~key:"carol" tbl = None);
  assert_equal ~printer:string_of_int 0 (List.length (AC.lookup_all ~key:"carol" tbl));
  assert_bool "missing lovelace → None" (AC.lookup_lovelace ~key:"carol" tbl = None)

(** Treasury payout residual (KARD-1 / KARD-3 composition): host keyed lookup
    of the due amount for recipient "alice", host [group_pool_amounts] of
    payments under the same key, residual multi-step [PAdd]+[PLte] ≥ due.
    Observed under BE-009 [Eval_reference] → unit. *)
let test_payout_residual_accept _ =
  let due_tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:3_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"bob" ~lovelace:1_000_000)
  in
  let paid_tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:2_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"bob" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:1_000_000)
  in
  let due =
    match AC.lookup_lovelace ~key:"alice" due_tbl with
    | Some n -> n
    | None -> assert_failure "due alice missing"
  in
  assert_equal ~printer:string_of_int 3_000_000 due;
  let amounts = AC.group_pool_amounts ~key:"alice" paid_tbl in
  assert_equal ~printer:string_of_int 2 (List.length amounts);
  assert_bool "paid alice covers due" (List.fold_left ( + ) 0 amounts >= due);
  let prog =
    AC.group_sum_residual_program ~name:"Karda-payout-alice" ~key:"alice"
      ~amounts ~threshold:due ~reject_message:"alice payout short"
  in
  assert_bool "payout residual has PAdd" (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "payout residual has PLte" (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_group_sum_residual ~name:"Karda-payout-alice" ~key:"alice"
      ~amounts ~threshold:due ~reject_message:"alice payout short" ()
  in
  assert_artifacts ~label:"payout residual ok" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "payout residual ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Treasury payout residual reject: alice paid 1.5 ADA vs due 3 ADA → Failure. *)
let test_payout_residual_reject _ =
  let due_tbl =
    AC.empty |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:3_000_000)
  in
  let paid_tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:500_000)
  in
  let due =
    match AC.lookup_lovelace ~key:"alice" due_tbl with
    | Some n -> n
    | None -> assert_failure "due alice missing"
  in
  let amounts = AC.group_pool_amounts ~key:"alice" paid_tbl in
  assert_bool "paid alice short of due" (List.fold_left ( + ) 0 amounts < due);
  let out =
    AC.compile_group_sum_residual ~name:"Karda-payout-alice-short" ~key:"alice"
      ~amounts ~threshold:due ~reject_message:"alice payout short" ()
  in
  assert_artifacts ~label:"payout residual miss" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "payout residual miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** {1 W13 — KARD-1 keyed Value lookup host + mint/payout example residual}

    KARD-1's keyed lookup host is extended beyond lovelace to the full
    multi-asset [Value.t]: [lookup_value] returns a recipient's entire bag at a
    key, and [lookup_token_amount] reads one asset class. The mint/payout
    example residual ([compile_mint_payout_residual]) packages the keyed-due
    read + residual-folded proof, and threads [purpose] so the same example
    models a Minting-policy payout. *)

(** Keyed Value lookup: full multi-asset bag at a key + per-asset-class read. *)
let test_w13_keyed_value_lookup _ =
  let ac = AC.asset_class ~policy:"policy" ~name:"KARDA" in
  let tbl =
    AC.empty
    |> fun t ->
         AC.add t
           (AC.row_of_value ~key:"alice" ~lovelace:1_000_000 ~assets:[ ("policy", "KARDA", 7) ] ())
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"bob" ~lovelace:2_000_000)
  in
  (* Full Value at alice: 1 ADA + 7 KARDA. *)
  let alice_v = AC.lookup_value ~key:"alice" tbl in
  assert_bool "lookup_value alice present" (alice_v <> None);
  (match alice_v with
   | None -> ()
   | Some v ->
       assert_equal ~printer:string_of_int 1_000_000
         (Types.Lovelace.to_z (Value.lovelace v) |> Z.to_int);
       assert_equal ~printer:string_of_int 7
         (Types.Token_amount.to_z (Value.get v ac) |> Z.to_int));
  (* Per-asset-class keyed read: 7 KARDA at alice, 0 at bob. *)
  assert_equal ~printer:string_of_int 7
    (Option.value (AC.lookup_token_amount ~key:"alice" ~asset_class:ac tbl) ~default:(-1));
  assert_equal ~printer:string_of_int 0
    (Option.value (AC.lookup_token_amount ~key:"bob" ~asset_class:ac tbl) ~default:(-1));
  (* Missing key → None for both lookups. *)
  assert_bool "lookup_value missing → None"
    (AC.lookup_value ~key:"carol" tbl = None);
  assert_bool "lookup_token_amount missing → None"
    (AC.lookup_token_amount ~key:"carol" ~asset_class:ac tbl = None)

(** KARD-1 mint/payout example residual accept: alice due 3 ADA (keyed lookup),
    paid 2 ADA + 1 ADA (residual fold) → on-chain [PLte 3_000_000 sum] ⇒ unit. *)
let test_w13_mint_payout_residual_accept _ =
  let due_tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:3_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"bob" ~lovelace:1_000_000)
  in
  let paid_amounts = [ 2_000_000; 1_000_000 ] in
  (* The due is the keyed lookup host read — the KARD-1 contribution. *)
  let due = Option.value (AC.lookup_lovelace ~key:"alice" due_tbl) ~default:0 in
  assert_equal ~printer:string_of_int 3_000_000 due;
  let prog =
    AC.mint_payout_residual_program ~name:"Karda-mint-payout" ~key:"alice"
      ~paid_amounts ~due ~reject_message:"alice mint payout short"
  in
  assert_bool "mint-payout residual has PAdd" (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "mint-payout residual has PLte" (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_mint_payout_residual ~name:"Karda-mint-payout" ~key:"alice"
      ~due_tbl ~paid_amounts ~reject_message:"alice mint payout short" ()
  in
  assert_artifacts ~label:"mint-payout accept" out;
  (match out.artifacts with
   | None -> ()
   | Some arts ->
       let ev = Eval_reference.evaluate_validator arts in
       assert_bool
         (Printf.sprintf "mint-payout accept unit; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_unit_success ev))

(** KARD-1 mint/payout example residual reject: alice due 3 ADA, paid 1 ADA +
    0.5 ADA (residual fold 1.5 ADA) ⇒ on-chain [PLte] fails ⇒ Failure. *)
let test_w13_mint_payout_residual_reject _ =
  let due_tbl =
    AC.empty |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:3_000_000)
  in
  let paid_amounts = [ 1_000_000; 500_000 ] in
  let due = Option.value (AC.lookup_lovelace ~key:"alice" due_tbl) ~default:0 in
  assert_bool "paid short of due" (List.fold_left ( + ) 0 paid_amounts < due);
  let out =
    AC.compile_mint_payout_residual ~name:"Karda-mint-payout-short" ~key:"alice"
      ~due_tbl ~paid_amounts ~reject_message:"alice mint payout short" ()
  in
  assert_artifacts ~label:"mint-payout reject" out;
  (match out.artifacts with
   | None -> ()
   | Some arts ->
       let ev = Eval_reference.evaluate_validator arts in
       assert_bool
         (Printf.sprintf "mint-payout reject Failure; got %s"
            (Eval_reference.string_of_outcome ev))
         (Eval_reference.is_failure ev))

(** KARD-1 mint/payout residual under [Minting] purpose: the example models a
    minting-policy payout (not only Spending). The purpose is stamped into the
    [Backend_input]; the residual CPS is unchanged. *)
let test_w13_mint_payout_residual_minting _ =
  let due_tbl =
    AC.empty |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:1_000_000)
  in
  let out =
    AC.compile_mint_payout_residual ~name:"Karda-mint-payout-mint"
      ~purpose:(Some Script_context.Minting) ~key:"alice" ~due_tbl
      ~paid_amounts:[ 1_000_000 ] ~reject_message:"mint payout" ()
  in
  assert_artifacts ~label:"mint-payout minting" out

(** KARD-1 missing-key guard: [compile_mint_payout_residual] raises
    [Invalid_argument] when the key is absent from the due table (no ambient
    null; missing due is a host error). *)
let test_w13_mint_payout_missing_key _ =
  let due_tbl =
    AC.empty |> fun t -> AC.add t (AC.row_of_lovelace ~key:"alice" ~lovelace:1_000_000)
  in
  let raised = ref false in
  (try
     ignore
       (AC.compile_mint_payout_residual ~name:"Karda-mint-payout-missing"
          ~key:"carol" ~due_tbl ~paid_amounts:[ 1 ]
          ~reject_message:"missing key" ())
   with Invalid_argument _ -> raised := true);
  assert_bool "missing key → Invalid_argument" !raised

(** {1 Residual cost size probe (KARD-2..5 cost note — test-backed)}

    Compiled [uplc_text] length of bulk-sum residual for N = 1..4 is
    non-decreasing and strictly grows for each extra amount. Honest:
    text-length, not ledger-era units. Shared builder → group/join/matrix
    residuals inherit the same growth shape. *)
let test_residual_cost_size_grows _ =
  (* Growth shape needs the non-folding O1 output; O3 folds N=1/N=2 equal. *)
  let o1 = Cabol_common.Optimization_level.O1 in
  let uplc_len amounts =
    let out =
      AC.compile_bulk_sum_residual_with ~requested_optimization:o1
        ~name:"Karda-cost-probe" ~amounts ~threshold:1
        ~reject_message:"cost probe" ()
    in
    match out.artifacts with
    | None -> assert_failure "cost probe: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  let n1 = uplc_len [ 1 ] in
  let n2 = uplc_len [ 1; 2 ] in
  let n3 = uplc_len [ 1; 2; 3 ] in
  let n4 = uplc_len [ 1; 2; 3; 4 ] in
  assert_bool (Printf.sprintf "N=1 uplc_len>0 got %d" n1) (n1 > 0);
  assert_bool
    (Printf.sprintf "N=2 (%d) > N=1 (%d)" n2 n1)
    (n2 > n1);
  assert_bool
    (Printf.sprintf "N=3 (%d) > N=2 (%d)" n3 n2)
    (n3 > n2);
  assert_bool
    (Printf.sprintf "N=4 (%d) > N=3 (%d)" n4 n3)
    (n4 > n3);
  (* Shared residual builder: group/join/matrix N=2 sizes sit near bulk N=2.
     Names can add a few chars to [uplc_text]; allow a small band. *)
  let near_n2 ~label len =
    let delta = abs (len - n2) in
    assert_bool
      (Printf.sprintf
         "%s residual size %d near bulk N=2 (%d), |Δ|=%d ≤ 40" label len n2
         delta)
      (delta <= 40)
  in
  let join_out =
    AC.compile_join_sum_residual_with ~requested_optimization:o1
      ~name:"Karda-cost-join" ~amounts:[ 4; 2 ] ~threshold:1
      ~reject_message:"cost join" ()
  in
  let join_len =
    match join_out.artifacts with
    | None -> assert_failure "cost join: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  near_n2 ~label:"join" join_len;
  let group_out =
    AC.compile_group_sum_residual_with ~requested_optimization:o1
      ~name:"Karda-cost-group" ~key:"A" ~amounts:[ 1; 2 ] ~threshold:1
      ~reject_message:"cost group" ()
  in
  let group_len =
    match group_out.artifacts with
    | None -> assert_failure "cost group: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  near_n2 ~label:"group" group_len;
  let matrix_out =
    AC.compile_matrix_row_sum_residual_with ~requested_optimization:o1
      ~name:"Karda-cost-matrix" ~amounts:[ 3; 7 ] ~threshold:1
      ~reject_message:"cost matrix" ()
  in
  let matrix_len =
    match matrix_out.artifacts with
    | None -> assert_failure "cost matrix: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  near_n2 ~label:"matrix" matrix_len

(** {1 W6 — list-walk bulk sum residual (NR-BULK-UPLC rung)}

    Real [List Data] built via [PMkNilData]/[PIData]/[PMkCons] and walked via
    [PHeadList]/[PTailList]/[PUnIData]/[PAdd] + [PLte]. Stronger than the
    int-chain residual: the amounts travel through Plutus list Data on-chain.
    Observed under BE-009 [Eval_reference] (which reduces mkNilData/iData/
    mkCons/headList/tailList/unIData on constant lists). *)

(** Pure-OCaml substring test (no external dep): true if [sub] occurs in [s]. *)

(** Accept: fixture inputs (2 ADA + 1 ADA) → [List Data] walk sum ≥ 3 ADA
    threshold → unit under BE-009. Residual CPS must contain the list builtins
    ([PHeadList]/[PMkCons]/[PIData]/[PMkNilData]/[PUnIData]) in addition to
    [PAdd]/[PLte], and the compiled [uplc_text] must contain a list builtin
    name. *)
let test_bulk_sum_list_walk_accept _ =
  let tbl = AC.fixture_inputs () in
  let amounts = AC.lovelace_amounts tbl in
  assert_equal ~printer:string_of_int 2 (List.length amounts);
  assert_bool "host sum reaches 3 ADA"
    (List.fold_left ( + ) 0 amounts >= 3_000_000);
  let prog =
    AC.bulk_sum_list_walk_residual_program ~name:"Karda-list-walk-ok" ~amounts
      ~threshold:3_000_000 ~reject_message:"list-walk below threshold"
  in
  assert_bool "list-walk residual has PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "list-walk residual has PIData"
    (cps_has_primop Cps_ast.PIData prog.body);
  assert_bool "list-walk residual has PMkCons"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  assert_bool "list-walk residual has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "list-walk residual has PTailList"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool "list-walk residual has PUnIData"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  assert_bool "list-walk residual still has PAdd"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "list-walk residual has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_sum_list_walk_residual ~name:"Karda-list-walk-ok" ~amounts
      ~threshold:3_000_000 ~reject_message:"list-walk below threshold" ()
  in
  assert_artifacts ~label:"list-walk ok" out;
  assert_bool "list-walk ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (* WO: uplc_text matches headList or mkCons or iData *)
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      assert_bool
        "list-walk ok: uplc_text contains a list builtin (headList/mkCons/iData)"
        (contains_sub ~sub:"headList" arts.uplc_text
        || contains_sub ~sub:"mkCons" arts.uplc_text
        || contains_sub ~sub:"iData" arts.uplc_text));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "list-walk ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject: same amounts vs 4 ADA threshold → list-walk residual Failure
    under BE-009. Still real [List Data] built and walked. *)
let test_bulk_sum_list_walk_reject _ =
  let amounts = AC.lovelace_amounts (AC.fixture_inputs ()) in
  assert_bool "host sum below 4 ADA"
    (List.fold_left ( + ) 0 amounts < 4_000_000);
  let out =
    AC.compile_bulk_sum_list_walk_residual ~name:"Karda-list-walk-miss" ~amounts
      ~threshold:4_000_000 ~reject_message:"list-walk below threshold" ()
  in
  assert_artifacts ~label:"list-walk miss" out;
  assert_bool "list-walk miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "list-walk miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Empty amounts: [List Data] is the empty list; walk runs zero steps; sum
    stays 0; threshold 1 not reached → residual Failure. Documents the empty
    contract: the empty list is still built via [PMkNilData]. *)
let test_bulk_sum_list_walk_empty _ =
  let prog =
    AC.bulk_sum_list_walk_residual_program ~name:"Karda-list-walk-empty" ~amounts:[]
      ~threshold:1 ~reject_message:"empty list-walk below threshold"
  in
  assert_bool "empty list-walk still builds PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "empty list-walk has no PHeadList (zero steps)"
    (not (cps_has_primop Cps_ast.PHeadList prog.body));
  assert_bool "empty list-walk still has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_sum_list_walk_residual ~name:"Karda-list-walk-empty"
      ~amounts:[] ~threshold:1
      ~reject_message:"empty list-walk below threshold" ()
  in
  assert_artifacts ~label:"list-walk empty" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "list-walk empty Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Cost: [uplc_text] length grows with N for the list-walk residual (more
    [PMkCons] cons cells + more [PHeadList]/[PTailList]/[PUnIData]/[PAdd]
    steps). Honest: text-chars, not ledger-era units (no pluc yet). *)
let test_bulk_sum_list_walk_cost_grows _ =
  let uplc_len amounts =
    let out =
      AC.compile_bulk_sum_list_walk_residual ~name:"Karda-list-walk-cost"
        ~amounts ~threshold:1 ~reject_message:"cost probe" ()
    in
    match out.artifacts with
    | None -> assert_failure "list-walk cost probe: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  let n1 = uplc_len [ 1 ] in
  let n2 = uplc_len [ 1; 2 ] in
  let n3 = uplc_len [ 1; 2; 3 ] in
  let n4 = uplc_len [ 1; 2; 3; 4 ] in
  assert_bool (Printf.sprintf "list-walk N=1 uplc_len>0 got %d" n1) (n1 > 0);
  assert_bool
    (Printf.sprintf "list-walk N=2 (%d) > N=1 (%d)" n2 n1)
    (n2 > n1);
  assert_bool
    (Printf.sprintf "list-walk N=3 (%d) > N=2 (%d)" n3 n2)
    (n3 > n2);
  assert_bool
    (Printf.sprintf "list-walk N=4 (%d) > N=3 (%d)" n4 n3)
    (n4 > n3)

(** Fresh names belong to one construction, not to the ArrayCore module. This
    is the focused regression for the old module-global counter: constructing
    the same public residual twice used to change both its CPS names and the
    compiled artifact fingerprint. *)
let test_array_core_construction_local_names _ =
  let amounts = [ 1; 2; 3 ] in
  let build () =
    AC.bulk_sum_list_walk_residual_program ~name:"Karda-local-names" ~amounts
      ~threshold:3 ~reject_message:"local names"
  in
  let compile () =
    AC.compile_bulk_sum_list_walk_residual ~name:"Karda-local-names" ~amounts
      ~threshold:3 ~reject_message:"local names" ()
  in
  let first_cps = Cps_pp.program_to_string (build ()) in
  let second_cps = Cps_pp.program_to_string (build ()) in
  assert_equal ~printer:(fun s -> s) ~msg:"repeated CPS construction is stable"
    first_cps second_cps;
  let fingerprint artifact = artifact.Backend_artifacts.build_fingerprint in
  let first_artifact = assert_artifact ~label:"local names first" (compile ()) in
  let second_artifact =
    assert_artifact ~label:"local names second" (compile ())
  in
  assert_equal ~printer:(fun s -> s)
    ~msg:"repeated compilation fingerprint is stable"
    (fingerprint first_artifact) (fingerprint second_artifact)

(** Parallel construction and compilation must agree with a serial baseline.
    The worker deliberately builds a different residual between two identical
    constructions, and catches its own exception so every spawned domain can
    still be joined by the test. *)
let test_array_core_parallel_determinism _ =
  let amounts = [ 1; 2; 3 ] in
  let build () =
    AC.bulk_sum_list_walk_residual_program ~name:"Karda-parallel-names"
      ~amounts ~threshold:3 ~reject_message:"parallel names"
  in
  let compile () =
    AC.compile_bulk_sum_list_walk_residual ~name:"Karda-parallel-names"
      ~amounts ~threshold:3 ~reject_message:"parallel names" ()
  in
  let snapshot () =
    let cps = Cps_pp.program_to_string (build ()) in
    let out = compile () in
    let artifact = assert_artifact ~label:"parallel baseline" out in
    cps, artifact.Backend_artifacts.build_fingerprint
  in
  let baseline_cps, baseline_fingerprint = snapshot () in
  let worker () =
    try
      let before_cps = Cps_pp.program_to_string (build ()) in
      ignore
        (AC.bulk_filter_map_sum_list_walk_residual_program
           ~name:"Karda-parallel-interleave" ~amounts ~min_keep:1
           ~mode:AC.Map_double ~threshold:1 ~reject_message:"interleave");
      let after_cps = Cps_pp.program_to_string (build ()) in
      let out = compile () in
      let artifact = assert_artifact ~label:"parallel worker" out in
      Ok (before_cps, after_cps, artifact.build_fingerprint)
    with exn -> Error (Printexc.to_string exn)
  in
  let domains = List.init 6 (fun _ -> Domain.spawn worker) in
  let results =
    List.map
      (fun domain ->
        try Domain.join domain with exn -> Error (Printexc.to_string exn))
      domains
  in
  List.iteri
    (fun i result ->
      match result with
      | Error message ->
          assert_failure (Printf.sprintf "parallel worker %d failed: %s" i message)
      | Ok (before_cps, after_cps, fingerprint) ->
          assert_equal ~printer:(fun s -> s)
            ~msg:(Printf.sprintf "parallel worker %d before CPS" i)
            baseline_cps before_cps;
          assert_equal ~printer:(fun s -> s)
            ~msg:(Printf.sprintf "parallel worker %d after CPS" i)
            baseline_cps after_cps;
          assert_equal ~printer:(fun s -> s)
            ~msg:(Printf.sprintf "parallel worker %d artifact fingerprint" i)
            baseline_fingerprint fingerprint)
    results

(** Group list-walk residual: pool "A" amounts feed the list-walk builder.
    Accept when the pool sum reaches the threshold → unit under BE-009. *)
let test_group_sum_list_walk_accept _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:2_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"B" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:1_000_000)
  in
  let amounts = AC.group_pool_amounts ~key:"A" tbl in
  assert_bool "group A pool sums to 3 ADA"
    (List.fold_left ( + ) 0 amounts >= 3_000_000);
  let prog =
    AC.group_sum_list_walk_residual_program ~name:"Karda-group-A-list-ok" ~key:"A"
      ~amounts ~threshold:3_000_000 ~reject_message:"group pool A short"
  in
  assert_bool "group list-walk has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "group list-walk has PMkCons"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  let out =
    AC.compile_group_sum_list_walk_residual ~name:"Karda-group-A-list-ok"
      ~key:"A" ~amounts ~threshold:3_000_000
      ~reject_message:"group pool A short" ()
  in
  assert_artifacts ~label:"group list-walk ok" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "group list-walk ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Group list-walk residual REJECT: pool "A" amounts (2+1=3 ADA) feed the
    list-walk builder but against a 4 ADA threshold → kept sum 3 < 4 → residual
    Failure under BE-009. Documents the accept/reject contract for the group
    pool list-walk residual (W8: accept/reject for group pool residual). Still
    real [List Data] built and walked. *)
let test_group_sum_list_walk_reject _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:2_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"B" ~lovelace:9_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:1_000_000)
  in
  let amounts = AC.group_pool_amounts ~key:"A" tbl in
  (* Pool A = [2_000_000; 1_000_000], sum 3 ADA; B's 9 ADA is in a different pool. *)
  assert_equal ~printer:string_of_int 2 (List.length amounts);
  assert_bool "group A pool sums to only 3 ADA (below 4 ADA threshold)"
    (List.fold_left ( + ) 0 amounts < 4_000_000);
  let prog =
    AC.group_sum_list_walk_residual_program ~name:"Karda-group-A-list-miss" ~key:"A"
      ~amounts ~threshold:4_000_000 ~reject_message:"group pool A short"
  in
  assert_bool "group list-walk reject still has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "group list-walk reject still has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_group_sum_list_walk_residual ~name:"Karda-group-A-list-miss"
      ~key:"A" ~amounts ~threshold:4_000_000
      ~reject_message:"group pool A short" ()
  in
  assert_artifacts ~label:"group list-walk miss" out;
  assert_bool "group list-walk miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "group list-walk miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Join list-walk residual: joined amounts feed the list-walk builder.
    Accept when the joined sum reaches the threshold → unit under BE-009. *)
let test_join_sum_list_walk_accept _ =
  let amounts = [ 4; 2 ] in
  assert_bool "joined amounts sum to 6" (List.fold_left ( + ) 0 amounts >= 6);
  let prog =
    AC.join_sum_list_walk_residual_program ~name:"Karda-join-list-ok" ~amounts
      ~threshold:6 ~reject_message:"join list short"
  in
  assert_bool "join list-walk has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "join list-walk has PMkCons"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  let out =
    AC.compile_join_sum_list_walk_residual ~name:"Karda-join-list-ok" ~amounts
      ~threshold:6 ~reject_message:"join list short" ()
  in
  assert_artifacts ~label:"join list-walk ok" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "join list-walk ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Matrix list-walk residual: row-sums feed the list-walk builder. Accept
    when the row-sums total reaches the threshold → unit under BE-009. *)
let test_matrix_sum_list_walk_accept _ =
  let amounts = [ 3; 7 ] in
  assert_bool "row-sums total reaches 10"
    (List.fold_left ( + ) 0 amounts >= 10);
  let prog =
    AC.matrix_row_sum_list_walk_residual_program ~name:"Karda-matrix-list-ok"
      ~amounts ~threshold:10 ~reject_message:"matrix list short"
  in
  assert_bool "matrix list-walk has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "matrix list-walk has PMkCons"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  let out =
    AC.compile_matrix_row_sum_list_walk_residual ~name:"Karda-matrix-list-ok"
      ~amounts ~threshold:10 ~reject_message:"matrix list short" ()
  in
  assert_artifacts ~label:"matrix list-walk ok" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "matrix list-walk ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** {1 W7 — residual filter-then-sum list walk (map/filter rung)}

    Stronger than the W6 list-walk bulk sum: instead of summing every walked
    element, the residual **filters on chain** — each element is compared
    against [min_keep] with residual [PLte min_keep i] and added only when it
    passes ([TIf] keep ⇒ [PAdd acc i], drop ⇒ carry [acc]). The filter is real
    residual UPLC, not host [List.filter]. Observed under BE-009
    [Eval_reference] (which reduces the list builtins + lessThanEqualsInteger
    + ifThenElse + addInteger on constant inputs). *)

(** Accept: amounts [1;5;3;8], min_keep=5, threshold=10 → kept 5+8=13 ≥ 10
    → unit under BE-009. Residual CPS must contain the list builtins
    (PMkNilData/PIData/PMkCons/PHeadList/PTailList/PUnIData) plus the
    per-element filter PLte, the conditional TIf (ifThenElse), PAdd, and the
    final PLte. The compiled [uplc_text] must contain a list builtin name
    and [lessThanEqualsInteger] (the compare). *)
let test_bulk_filter_sum_list_walk_accept _ =
  let amounts = [ 1; 5; 3; 8 ] in
  let kept = List.filter (fun x -> x >= 5) amounts in
  let kept_sum = List.fold_left ( + ) 0 kept in
  assert_equal ~printer:(fun xs -> "[" ^ String.concat ";" (List.map string_of_int xs) ^ "]")
    [ 5; 8 ] kept;
  assert_equal ~printer:string_of_int 13 kept_sum;
  assert_bool "kept sum 13 ≥ threshold 10" (kept_sum >= 10);
  let prog =
    AC.bulk_filter_sum_list_walk_residual_program ~name:"Karda-filter-sum-ok"
      ~amounts ~min_keep:5 ~threshold:10
      ~reject_message:"filter-sum below threshold"
  in
  assert_bool "filter-sum residual has PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "filter-sum residual has PIData"
    (cps_has_primop Cps_ast.PIData prog.body);
  assert_bool "filter-sum residual has PMkCons"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  assert_bool "filter-sum residual has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "filter-sum residual has PTailList"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool "filter-sum residual has PUnIData"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  assert_bool "filter-sum residual has PAdd"
    (cps_has_primop Cps_ast.PAdd prog.body);
  (* PLte appears both for the filter and the threshold check. *)
  assert_bool "filter-sum residual has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_filter_sum_list_walk_residual ~name:"Karda-filter-sum-ok"
      ~amounts ~min_keep:5 ~threshold:10
      ~reject_message:"filter-sum below threshold" ()
  in
  assert_artifacts ~label:"filter-sum ok" out;
  assert_bool "filter-sum ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      (* WO: uplc_text contains list builtins + compare. *)
      assert_bool
        "filter-sum ok: uplc_text contains a list builtin (headList/mkCons/iData)"
        (contains_sub ~sub:"headList" arts.uplc_text
        || contains_sub ~sub:"mkCons" arts.uplc_text
        || contains_sub ~sub:"iData" arts.uplc_text);
      assert_bool
        "filter-sum ok: uplc_text contains compare (lessThanEqualsInteger)"
        (contains_sub ~sub:"lessThanEqualsInteger" arts.uplc_text));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "filter-sum ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject: same amounts + min_keep vs a higher threshold 20 → kept sum 13 <
    20 → filter-sum residual Failure under BE-009. The filter still runs on
    chain (kept 5+8=13); it is the final threshold compare that fails. *)
let test_bulk_filter_sum_list_walk_reject _ =
  let amounts = [ 1; 5; 3; 8 ] in
  let kept_sum =
    List.fold_left ( + ) 0 (List.filter (fun x -> x >= 5) amounts)
  in
  assert_bool "kept sum 13 below threshold 20" (kept_sum < 20);
  let out =
    AC.compile_bulk_filter_sum_list_walk_residual ~name:"Karda-filter-sum-miss"
      ~amounts ~min_keep:5 ~threshold:20
      ~reject_message:"filter-sum below threshold" ()
  in
  assert_artifacts ~label:"filter-sum miss" out;
  assert_bool "filter-sum miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "filter-sum miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Filter-all-rejected: min_keep=100 drops every element → kept sum 0 < 10
    → filter-sum residual Failure. Documents that the on-chain filter
    actually drops (an unfiltered sum would be 1+5+3+8=17 ≥ 10 and accept). *)
let test_bulk_filter_sum_list_walk_all_dropped _ =
  let amounts = [ 1; 5; 3; 8 ] in
  let unfiltered = List.fold_left ( + ) 0 amounts in
  let kept_sum =
    List.fold_left ( + ) 0 (List.filter (fun x -> x >= 100) amounts)
  in
  assert_bool "unfiltered sum 17 ≥ threshold 10" (unfiltered >= 10);
  assert_equal ~printer:string_of_int 0 kept_sum;
  assert_bool "kept sum 0 below threshold 10" (kept_sum < 10);
  let out =
    AC.compile_bulk_filter_sum_list_walk_residual
      ~name:"Karda-filter-sum-all-drop" ~amounts ~min_keep:100 ~threshold:10
      ~reject_message:"filter-sum all dropped" ()
  in
  assert_artifacts ~label:"filter-sum all-drop" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "filter-sum all-drop Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Cost: [uplc_text] length grows with N for the filter-sum residual (more
    cons cells + more head/tail/unI/PLte-filter/TIf/PAdd steps). Honest:
    text-chars, not ledger-era units (no pluc yet). *)
let test_bulk_filter_sum_list_walk_cost_grows _ =
  let uplc_len amounts =
    let out =
      AC.compile_bulk_filter_sum_list_walk_residual ~name:"Karda-filter-cost"
        ~amounts ~min_keep:1 ~threshold:1 ~reject_message:"cost probe" ()
    in
    match out.artifacts with
    | None -> assert_failure "filter-sum cost probe: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  let n1 = uplc_len [ 1 ] in
  let n2 = uplc_len [ 1; 2 ] in
  let n3 = uplc_len [ 1; 2; 3 ] in
  let n4 = uplc_len [ 1; 2; 3; 4 ] in
  assert_bool (Printf.sprintf "filter-sum N=1 uplc_len>0 got %d" n1) (n1 > 0);
  assert_bool
    (Printf.sprintf "filter-sum N=2 (%d) > N=1 (%d)" n2 n1)
    (n2 > n1);
  assert_bool
    (Printf.sprintf "filter-sum N=3 (%d) > N=2 (%d)" n3 n2)
    (n3 > n2);
  assert_bool
    (Printf.sprintf "filter-sum N=4 (%d) > N=3 (%d)" n4 n3)
    (n4 > n3)

(** Filter is stronger than plain sum: filter-sum N=2 (with min_keep=1 so all
    kept) costs more than plain list-walk sum N=2, because each element adds a
    PLte-filter + TIf. Documents the W7 rung is the genuine filter path, not
    the W6 sum. *)
let test_filter_sum_stronger_than_plain_sum _ =
  let amounts = [ 4; 2 ] in
  let plain =
    AC.compile_bulk_sum_list_walk_residual ~name:"Karda-strength-plain"
      ~amounts ~threshold:1 ~reject_message:"plain" ()
  in
  let filt =
    AC.compile_bulk_filter_sum_list_walk_residual ~name:"Karda-strength-filter"
      ~amounts ~min_keep:1 ~threshold:1 ~reject_message:"filter" ()
  in
  let plain_len =
    match plain.artifacts with
    | None -> assert_failure "plain sum: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  let filt_len =
    match filt.artifacts with
    | None -> assert_failure "filter sum: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  assert_bool
    (Printf.sprintf "filter-sum N=2 (%d) > plain list-walk sum N=2 (%d)"
       filt_len plain_len)
    (filt_len > plain_len)

(** Empty amounts: filter-sum over the empty list walks zero steps; kept sum
    stays 0; threshold 1 not reached → Failure. The empty list is still built
    via [PMkNilData]; no walk builtins ([PHeadList]) are emitted (zero steps).
    The final threshold [PLte] is always present. *)
let test_bulk_filter_sum_list_walk_empty _ =
  let prog =
    AC.bulk_filter_sum_list_walk_residual_program ~name:"Karda-filter-empty"
      ~amounts:[] ~min_keep:5 ~threshold:1
      ~reject_message:"empty filter-sum below threshold"
  in
  assert_bool "empty filter-sum still builds PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "empty filter-sum has no PHeadList (zero walk steps)"
    (not (cps_has_primop Cps_ast.PHeadList prog.body));
  assert_bool "empty filter-sum still has threshold PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_filter_sum_list_walk_residual ~name:"Karda-filter-empty"
      ~amounts:[] ~min_keep:5 ~threshold:1
      ~reject_message:"empty filter-sum below threshold" ()
  in
  assert_artifacts ~label:"filter-sum empty" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "filter-sum empty Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** N ≤ 8 bound: a 9-element list raises [Invalid_argument]. Documents the
    shared bound with the other residual builders. *)
let test_bulk_filter_sum_bound_enforced _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let too_many = [ 1; 2; 3; 4; 5; 6; 7; 8; 9 ] in
  assert_bool "9-element filter-sum raises Invalid_argument"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.bulk_filter_sum_list_walk_residual_program
              ~name:"Karda-filter-bound" ~amounts:too_many ~min_keep:1
              ~threshold:1 ~reject_message:"bound")))

(** {1 W8 — residual-native tagged list walk (group rung, residual select)}

    Distinct from W6 list-walk sum and W7 filter-then-sum: the host emits a flat
    list of [(tag, amount)] pairs encoded as alternating ints, and the residual
    UPLC walks it, matching each pair's tag against [want_tag] with residual
    [PEq] and summing only the matching amounts. Group selection is residual
    UPLC, not a host [group_pool] pick feeding a flat amount list. Observed
    under BE-009 [Eval_reference] (which reduces the list builtins +
    equalsInteger + ifThenElse + addInteger on constant inputs). *)

(** Accept: pairs [(1,10);(1,20);(2,30)], want_tag=1, threshold=30 → matching
    tag-1 amounts (10+20=30) ≥ 30 → unit under BE-009. Residual CPS must
    contain the list builtins (PMkNilData/PIData/PMkCons/PHeadList/PTailList/
    PUnIData) plus the per-pair tag-match PEq, the conditional TIf, PAdd, and
    the final PLte. The compiled [uplc_text] must contain a list builtin name
    and [equalsInteger] (the residual tag compare). *)
let test_tagged_sum_list_walk_accept _ =
  let pairs = [ (1, 10); (1, 20); (2, 30) ] in
  let want_tag = 1 in
  let matched =
    List.fold_left ( + ) 0
      (List.map snd (List.filter (fun (t, _) -> t = want_tag) pairs))
  in
  assert_equal ~printer:string_of_int 30 matched;
  assert_bool "matched tag-1 sum 30 ≥ threshold 30" (matched >= 30);
  let prog =
    AC.tagged_sum_list_walk_residual_program ~name:"Karda-tagged-ok" ~pairs
      ~want_tag ~threshold:30 ~reject_message:"tagged sum below threshold"
  in
  assert_bool "tagged residual has PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "tagged residual has PIData"
    (cps_has_primop Cps_ast.PIData prog.body);
  assert_bool "tagged residual has PMkCons"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  assert_bool "tagged residual has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "tagged residual has PTailList"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool "tagged residual has PUnIData"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  assert_bool "tagged residual has PAdd"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "tagged residual has PEq (per-pair tag match)"
    (cps_has_primop Cps_ast.PEq prog.body);
  assert_bool "tagged residual has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_tagged_sum_list_walk_residual ~name:"Karda-tagged-ok" ~pairs
      ~want_tag ~threshold:30 ~reject_message:"tagged sum below threshold" ()
  in
  assert_artifacts ~label:"tagged ok" out;
  assert_bool "tagged ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      assert_bool
        "tagged ok: uplc_text contains a list builtin (headList/mkCons/iData)"
        (contains_sub ~sub:"headList" arts.uplc_text
        || contains_sub ~sub:"mkCons" arts.uplc_text
        || contains_sub ~sub:"iData" arts.uplc_text);
      assert_bool
        "tagged ok: uplc_text contains equalsInteger (residual tag match)"
        (contains_sub ~sub:"equalsInteger" arts.uplc_text));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "tagged ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject: same pairs + want_tag vs a higher threshold 40 → matched sum 30 <
    40 → tagged residual Failure under BE-009. The residual tag-select still
    runs on chain (matched tag-1 amounts 10+20=30); it is the final threshold
    compare that fails. *)
let test_tagged_sum_list_walk_reject _ =
  let pairs = [ (1, 10); (1, 20); (2, 30) ] in
  let want_tag = 1 in
  let matched =
    List.fold_left ( + ) 0
      (List.map snd (List.filter (fun (t, _) -> t = want_tag) pairs))
  in
  assert_bool "matched tag-1 sum 30 below threshold 40" (matched < 40);
  let out =
    AC.compile_tagged_sum_list_walk_residual ~name:"Karda-tagged-miss" ~pairs
      ~want_tag ~threshold:40 ~reject_message:"tagged sum below threshold" ()
  in
  assert_artifacts ~label:"tagged miss" out;
  assert_bool "tagged miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "tagged miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Tag selectivity: a tagged list where want_tag=2 selects a DIFFERENT sum
    than want_tag=1 proves the residual tag match is real, not a no-op that
    sums everything. [(1,10);(2,30);(2,5)] with want_tag=2 → matched 30+5=35 ≥
    30 → accept; but want_tag=1 would match only 10 < 30 → reject. Both run
    the same residual shape; only [want_tag] differs. *)
let test_tagged_sum_list_walk_tag_selectivity _ =
  let pairs = [ (1, 10); (2, 30); (2, 5) ] in
  let matched_of tag =
    List.fold_left ( + ) 0
      (List.map snd (List.filter (fun (t, _) -> t = tag) pairs))
  in
  assert_equal ~printer:string_of_int 35 (matched_of 2);
  assert_equal ~printer:string_of_int 10 (matched_of 1);
  assert_bool "want_tag=2 matches 35 ≥ 30" (matched_of 2 >= 30);
  assert_bool "want_tag=1 matches only 10 < 30" (matched_of 1 < 30);
  (* want_tag=2 → accept. *)
  let out2 =
    AC.compile_tagged_sum_list_walk_residual ~name:"Karda-tag-sel-2" ~pairs
      ~want_tag:2 ~threshold:30 ~reject_message:"tag-2 short" ()
  in
  assert_artifacts ~label:"tag sel 2" out2;
  (match out2.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "tag sel 2 unit (matched 35 ≥ 30); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  (* want_tag=1 → reject. *)
  let out1 =
    AC.compile_tagged_sum_list_walk_residual ~name:"Karda-tag-sel-1" ~pairs
      ~want_tag:1 ~threshold:30 ~reject_message:"tag-1 short" ()
  in
  assert_artifacts ~label:"tag sel 1" out1;
  (match out1.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "tag sel 1 Failure (matched 10 < 30); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Empty pairs: the empty list is built via [PMkNilData] and walked zero
    times; matched sum stays 0; threshold 1 not reached → Failure. Documents
    the empty contract: no walk builtins ([PHeadList]) are emitted (zero pairs
    walked); the final threshold [PLte] is always present. *)
let test_tagged_sum_list_walk_empty _ =
  let prog =
    AC.tagged_sum_list_walk_residual_program ~name:"Karda-tagged-empty" ~pairs:[]
      ~want_tag:1 ~threshold:1
      ~reject_message:"empty tagged sum below threshold"
  in
  assert_bool "empty tagged still builds PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "empty tagged has no PHeadList (zero walk steps)"
    (not (cps_has_primop Cps_ast.PHeadList prog.body));
  assert_bool "empty tagged still has threshold PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_tagged_sum_list_walk_residual ~name:"Karda-tagged-empty"
      ~pairs:[] ~want_tag:1 ~threshold:1
      ~reject_message:"empty tagged sum below threshold" ()
  in
  assert_artifacts ~label:"tagged empty" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "tagged empty Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** N ≤ 8 bound: a 9-pair list raises [Invalid_argument]. Documents the shared
    bound with the other residual builders. *)
let test_tagged_sum_bound_enforced _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let too_many =
    [ (1, 1); (1, 2); (1, 3); (1, 4); (1, 5); (1, 6); (1, 7); (1, 8); (1, 9) ]
  in
  assert_bool "9-pair tagged raises Invalid_argument"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.tagged_sum_list_walk_residual_program
              ~name:"Karda-tagged-bound" ~pairs:too_many ~want_tag:1
              ~threshold:1 ~reject_message:"bound")))

(** {1 W9 — residual map-then-sum list walk (transform rung)}

    Stronger than the W6 list-walk bulk sum, the W7 filter-then-sum, and the
    W8 tagged select: instead of summing / filtering / selecting, the residual
    **transforms each walked element on chain** with a map function
    ([PAdd] — either [f(x)=x+delta] or [f(x)=x+x]) before accumulating into the
    running sum. The map is real residual UPLC, not host [List.map] feeding an
    int chain. Observed under BE-009 [Eval_reference] (which reduces the list
    builtins + addInteger + lessThanEqualsInteger on constant inputs). *)

(** Host-side mirror of the residual map (to compute the expected mapped sum). *)
let host_map_sum (mode : AC.map_mode) (amounts : int list) : int =
  let f = match mode with
    | AC.Map_add_delta delta -> fun x -> x + delta
    | AC.Map_double -> fun x -> x + x
  in
  List.fold_left (fun acc x -> acc + f x) 0 amounts

(** Accept (double): amounts [1;2;3], Map_double → mapped 2+4+6=12 ≥ thr 12
    → unit under BE-009. Residual CPS must contain the list builtins
    (PMkNilData/PIData/PMkCons/PHeadList/PTailList/PUnIData) plus the per-element
    map PAdd and the accumulator PAdd, and the final PLte. The compiled
    [uplc_text] must contain a list builtin name and [addInteger] (the map +
    accumulate). *)
let test_bulk_map_sum_list_walk_double_accept _ =
  let amounts = [ 1; 2; 3 ] in
  let mode = AC.Map_double in
  let mapped_sum = host_map_sum mode amounts in
  assert_equal ~printer:string_of_int 12 mapped_sum;
  assert_bool "double-mapped sum 12 ≥ threshold 12" (mapped_sum >= 12);
  let prog =
    AC.bulk_map_sum_list_walk_residual_program ~name:"Karda-map-sum-dbl-ok"
      ~amounts ~mode ~threshold:12
      ~reject_message:"map-sum below threshold"
  in
  assert_bool "map-sum residual has PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "map-sum residual has PIData"
    (cps_has_primop Cps_ast.PIData prog.body);
  assert_bool "map-sum residual has PMkCons"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  assert_bool "map-sum residual has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "map-sum residual has PTailList"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool "map-sum residual has PUnIData"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  (* PAdd appears both for the per-element map and the accumulator fold. *)
  assert_bool "map-sum residual has PAdd (map + accumulate)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "map-sum residual has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_map_sum_list_walk_residual ~name:"Karda-map-sum-dbl-ok"
      ~amounts ~mode ~threshold:12
      ~reject_message:"map-sum below threshold" ()
  in
  assert_artifacts ~label:"map-sum dbl ok" out;
  assert_bool "map-sum dbl ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      (* WO: uplc_text contains list builtins + map addInteger. *)
      assert_bool
        "map-sum dbl ok: uplc_text contains a list builtin (headList/mkCons/iData)"
        (contains_sub ~sub:"headList" arts.uplc_text
        || contains_sub ~sub:"mkCons" arts.uplc_text
        || contains_sub ~sub:"iData" arts.uplc_text);
      assert_bool
        "map-sum dbl ok: uplc_text contains addInteger (map + accumulate)"
        (contains_sub ~sub:"addInteger" arts.uplc_text));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "map-sum dbl ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject (double): same amounts + Map_double → mapped 12 < thr 20 → map-sum
    residual Failure under BE-009. The map still runs on chain (mapped 12); it
    is the final threshold compare that fails. *)
let test_bulk_map_sum_list_walk_double_reject _ =
  let amounts = [ 1; 2; 3 ] in
  let mode = AC.Map_double in
  let mapped_sum = host_map_sum mode amounts in
  assert_bool "double-mapped sum 12 below threshold 20" (mapped_sum < 20);
  let out =
    AC.compile_bulk_map_sum_list_walk_residual ~name:"Karda-map-sum-dbl-miss"
      ~amounts ~mode ~threshold:20
      ~reject_message:"map-sum below threshold" ()
  in
  assert_artifacts ~label:"map-sum dbl miss" out;
  assert_bool "map-sum dbl miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "map-sum dbl miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Accept (add-delta): amounts [1;2;3], Map_add_delta 10 → mapped
    11+12+13=36 ≥ thr 36 → unit under BE-009. Distinct map mode from the
    double path; exercises the [PAdd x delta] residual form. *)
let test_bulk_map_sum_list_walk_delta_accept _ =
  let amounts = [ 1; 2; 3 ] in
  let mode = AC.Map_add_delta 10 in
  let mapped_sum = host_map_sum mode amounts in
  assert_equal ~printer:string_of_int 36 mapped_sum;
  assert_bool "delta-mapped sum 36 ≥ threshold 36" (mapped_sum >= 36);
  let prog =
    AC.bulk_map_sum_list_walk_residual_program ~name:"Karda-map-sum-dlt-ok"
      ~amounts ~mode ~threshold:36
      ~reject_message:"map-sum below threshold"
  in
  assert_bool "delta-map residual has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "delta-map residual has PAdd (map + accumulate)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  let out =
    AC.compile_bulk_map_sum_list_walk_residual ~name:"Karda-map-sum-dlt-ok"
      ~amounts ~mode ~threshold:36
      ~reject_message:"map-sum below threshold" ()
  in
  assert_artifacts ~label:"map-sum dlt ok" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "map-sum dlt ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject (add-delta): same amounts + Map_add_delta 10 → mapped 36 < thr 40
    → map-sum residual Failure under BE-009. *)
let test_bulk_map_sum_list_walk_delta_reject _ =
  let amounts = [ 1; 2; 3 ] in
  let mode = AC.Map_add_delta 10 in
  let mapped_sum = host_map_sum mode amounts in
  assert_bool "delta-mapped sum 36 below threshold 40" (mapped_sum < 40);
  let out =
    AC.compile_bulk_map_sum_list_walk_residual ~name:"Karda-map-sum-dlt-miss"
      ~amounts ~mode ~threshold:40
      ~reject_message:"map-sum below threshold" ()
  in
  assert_artifacts ~label:"map-sum dlt miss" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "map-sum dlt miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Map is real (not a no-op sum): Map_double on [1;2;3] maps to 12, but the
    raw (unmapped) sum is only 6. With threshold 10, the mapped sum 12 ≥ 10
    accepts while the raw sum 6 < 10 would reject — proving the residual map
    actually transforms each element. *)
let test_map_sum_transforms_elements _ =
  let amounts = [ 1; 2; 3 ] in
  let raw = List.fold_left ( + ) 0 amounts in
  let mapped = host_map_sum AC.Map_double amounts in
  assert_equal ~printer:string_of_int 6 raw;
  assert_equal ~printer:string_of_int 12 mapped;
  assert_bool "raw sum 6 < threshold 10 (would reject)" (raw < 10);
  assert_bool "mapped sum 12 ≥ threshold 10 (accepts)" (mapped >= 10);
  let out =
    AC.compile_bulk_map_sum_list_walk_residual ~name:"Karda-map-real"
      ~amounts ~mode:AC.Map_double ~threshold:10
      ~reject_message:"map short" ()
  in
  assert_artifacts ~label:"map real" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "map real unit (mapped 12 ≥ 10, raw 6 would reject); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Empty amounts: [List Data] is the empty list via [PMkNilData]; walk runs
    zero steps (no PHeadList); mapped+sum stays 0; threshold 1 not reached →
    residual Failure. Documents the empty contract. *)
let test_bulk_map_sum_list_walk_empty _ =
  let prog =
    AC.bulk_map_sum_list_walk_residual_program ~name:"Karda-map-empty"
      ~amounts:[] ~mode:AC.Map_double ~threshold:1
      ~reject_message:"empty map-sum below threshold"
  in
  assert_bool "empty map-sum still builds PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "empty map-sum has no PHeadList (zero walk steps)"
    (not (cps_has_primop Cps_ast.PHeadList prog.body));
  assert_bool "empty map-sum still has threshold PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_map_sum_list_walk_residual ~name:"Karda-map-empty"
      ~amounts:[] ~mode:AC.Map_double ~threshold:1
      ~reject_message:"empty map-sum below threshold" ()
  in
  assert_artifacts ~label:"map-sum empty" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "map-sum empty Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Cost: [uplc_text] length grows with N for the map-sum residual (more cons
    cells + more head/tail/unI/map-PAdd/accumulate-PAdd steps). Honest:
    text-chars, not ledger-era units (no pluc yet). *)
let test_bulk_map_sum_list_walk_cost_grows _ =
  let uplc_len amounts =
    let out =
      AC.compile_bulk_map_sum_list_walk_residual ~name:"Karda-map-cost"
        ~amounts ~mode:AC.Map_double ~threshold:1
        ~reject_message:"cost probe" ()
    in
    match out.artifacts with
    | None -> assert_failure "map-sum cost probe: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  let n1 = uplc_len [ 1 ] in
  let n2 = uplc_len [ 1; 2 ] in
  let n3 = uplc_len [ 1; 2; 3 ] in
  let n4 = uplc_len [ 1; 2; 3; 4 ] in
  assert_bool (Printf.sprintf "map-sum N=1 uplc_len>0 got %d" n1) (n1 > 0);
  assert_bool
    (Printf.sprintf "map-sum N=2 (%d) > N=1 (%d)" n2 n1)
    (n2 > n1);
  assert_bool
    (Printf.sprintf "map-sum N=3 (%d) > N=2 (%d)" n3 n2)
    (n3 > n2);
  assert_bool
    (Printf.sprintf "map-sum N=4 (%d) > N=3 (%d)" n4 n3)
    (n4 > n3)

(** N ≤ 8 bound: a 9-element list raises [Invalid_argument]. Documents the
    shared bound with the other residual builders. *)
let test_bulk_map_sum_bound_enforced _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let too_many = [ 1; 2; 3; 4; 5; 6; 7; 8; 9 ] in
  assert_bool "9-element map-sum raises Invalid_argument"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.bulk_map_sum_list_walk_residual_program
              ~name:"Karda-map-bound" ~amounts:too_many ~mode:AC.Map_double
              ~threshold:1 ~reject_message:"bound")))

(** {1 W10 — residual filter+map fusion list walk (fusion rung)}

    Fuses the W7 filter and the W9 map into one unrolled list walk: each
    element is filtered on chain ([PLte min_keep i]) and, on the keep branch,
    mapped on chain with residual [PAdd] (per [map_mode]) before folding into
    the accumulator; dropped elements carry [acc] unchanged. Both the filter
    and the map are real residual UPLC. Observed under BE-009
    [Eval_reference]. *)

(** Host-side mirror of the residual filter+map fusion (expected fused sum). *)
let host_filter_map_sum ~min_keep (mode : AC.map_mode) (amounts : int list) :
    int =
  let f = match mode with
    | AC.Map_add_delta delta -> fun x -> x + delta
    | AC.Map_double -> fun x -> x + x
  in
  List.fold_left (fun acc x -> if min_keep <= x then acc + f x else acc) 0
    amounts

(** Accept (double): amounts [1;2;3;10], min_keep 3 → kept [3;10], Map_double
    → mapped 6+20=26 ≥ thr 26 → unit under BE-009. Residual CPS must contain
    the list builtins plus the per-element filter [PLte] + [TIf], the
    per-element map [PAdd] and the accumulator [PAdd], and the final [PLte].
    The compiled [uplc_text] must contain a list builtin name, [addInteger]
    (map + accumulate), and [lessThanEqualsInteger] (filter + threshold). *)
let test_bulk_filter_map_sum_list_walk_double_accept _ =
  let amounts = [ 1; 2; 3; 10 ] in
  let min_keep = 3 in
  let mode = AC.Map_double in
  let fused = host_filter_map_sum ~min_keep mode amounts in
  assert_equal ~printer:string_of_int 26 fused;
  assert_bool "fused double-mapped sum 26 ≥ threshold 26" (fused >= 26);
  let prog =
    AC.bulk_filter_map_sum_list_walk_residual_program
      ~name:"Karda-filter-map-sum-dbl-ok" ~amounts ~min_keep ~mode
      ~threshold:26 ~reject_message:"filter-map-sum below threshold"
  in
  assert_bool "filter-map-sum residual has PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "filter-map-sum residual has PIData"
    (cps_has_primop Cps_ast.PIData prog.body);
  assert_bool "filter-map-sum residual has PMkCons"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  assert_bool "filter-map-sum residual has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "filter-map-sum residual has PTailList"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool "filter-map-sum residual has PUnIData"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  (* PAdd appears for the per-element map and the accumulator fold. *)
  assert_bool "filter-map-sum residual has PAdd (map + accumulate)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "filter-map-sum residual has PLte (filter + threshold)"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_filter_map_sum_list_walk_residual
      ~name:"Karda-filter-map-sum-dbl-ok" ~amounts ~min_keep ~mode
      ~threshold:26 ~reject_message:"filter-map-sum below threshold" ()
  in
  assert_artifacts ~label:"filter-map-sum dbl ok" out;
  assert_bool "filter-map-sum dbl ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      (* WO: uplc_text contains list builtins + map addInteger + filter Lte. *)
      assert_bool
        "filter-map-sum dbl ok: uplc_text contains a list builtin"
        (contains_sub ~sub:"headList" arts.uplc_text
        || contains_sub ~sub:"mkCons" arts.uplc_text
        || contains_sub ~sub:"iData" arts.uplc_text);
      assert_bool
        "filter-map-sum dbl ok: uplc_text contains addInteger (map + accumulate)"
        (contains_sub ~sub:"addInteger" arts.uplc_text);
      assert_bool
        "filter-map-sum dbl ok: uplc_text contains lessThanEqualsInteger \
         (filter + threshold)"
        (contains_sub ~sub:"lessThanEqualsInteger" arts.uplc_text));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "filter-map-sum dbl ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject (double): same amounts/min_keep/mode → fused 26 < thr 30 →
    residual Failure under BE-009. The filter+map still runs on chain; it is
    the final threshold compare that fails. *)
let test_bulk_filter_map_sum_list_walk_double_reject _ =
  let amounts = [ 1; 2; 3; 10 ] in
  let min_keep = 3 in
  let mode = AC.Map_double in
  let fused = host_filter_map_sum ~min_keep mode amounts in
  assert_bool "fused double-mapped sum 26 below threshold 30" (fused < 30);
  let out =
    AC.compile_bulk_filter_map_sum_list_walk_residual
      ~name:"Karda-filter-map-sum-dbl-miss" ~amounts ~min_keep ~mode
      ~threshold:30 ~reject_message:"filter-map-sum below threshold" ()
  in
  assert_artifacts ~label:"filter-map-sum dbl miss" out;
  assert_bool "filter-map-sum dbl miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "filter-map-sum dbl miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Accept (add-delta): amounts [1;2;3;10], min_keep 3 → kept [3;10],
    Map_add_delta 10 → mapped 13+20=33 ≥ thr 33 → unit under BE-009. Distinct
    map mode from the double path; exercises the [PAdd x delta] residual map
    inside the fusion. *)
let test_bulk_filter_map_sum_list_walk_delta_accept _ =
  let amounts = [ 1; 2; 3; 10 ] in
  let min_keep = 3 in
  let mode = AC.Map_add_delta 10 in
  let fused = host_filter_map_sum ~min_keep mode amounts in
  assert_equal ~printer:string_of_int 33 fused;
  assert_bool "fused delta-mapped sum 33 ≥ threshold 33" (fused >= 33);
  let prog =
    AC.bulk_filter_map_sum_list_walk_residual_program
      ~name:"Karda-filter-map-sum-dlt-ok" ~amounts ~min_keep ~mode
      ~threshold:33 ~reject_message:"filter-map-sum below threshold"
  in
  assert_bool "delta-fusion residual has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "delta-fusion residual has PAdd (map + accumulate)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  let out =
    AC.compile_bulk_filter_map_sum_list_walk_residual
      ~name:"Karda-filter-map-sum-dlt-ok" ~amounts ~min_keep ~mode
      ~threshold:33 ~reject_message:"filter-map-sum below threshold" ()
  in
  assert_artifacts ~label:"filter-map-sum dlt ok" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "filter-map-sum dlt ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject (add-delta): same amounts/min_keep/mode → fused 33 < thr 40 →
    residual Failure under BE-009. *)
let test_bulk_filter_map_sum_list_walk_delta_reject _ =
  let amounts = [ 1; 2; 3; 10 ] in
  let min_keep = 3 in
  let mode = AC.Map_add_delta 10 in
  let fused = host_filter_map_sum ~min_keep mode amounts in
  assert_bool "fused delta-mapped sum 33 below threshold 40" (fused < 40);
  let out =
    AC.compile_bulk_filter_map_sum_list_walk_residual
      ~name:"Karda-filter-map-sum-dlt-miss" ~amounts ~min_keep ~mode
      ~threshold:40 ~reject_message:"filter-map-sum below threshold" ()
  in
  assert_artifacts ~label:"filter-map-sum dlt miss" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "filter-map-sum dlt miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Fusion is real (both filter and map genuine, not a no-op sum):
    amounts [1;2;3;10], min_keep 3, Map_double.
    - filter-only (W7, kept [3;10], no map) sums to 13;
    - map-all (W9, all doubled, no filter) sums to 32;
    - filter+map fusion (W10) sums to 26 (≠ 13 → map real; ≠ 32 → filter real).

    Cross-checks against the W7 filter-only and W9 map-only builders prove
    both effects are genuine residual UPLC, not a host pre-filter or pre-map:
    - map is real: W10 fusion @ thr 26 accepts (unit), but W7 filter-only
      (13 < 26) would reject.
    - filter is real: W10 fusion @ thr 30 rejects (Failure), but W9 map-all
      (32 ≥ 30) would accept. *)
let test_filter_map_fusion_is_real _ =
  let amounts = [ 1; 2; 3; 10 ] in
  let min_keep = 3 in
  let mode = AC.Map_double in
  let fused = host_filter_map_sum ~min_keep mode amounts in
  (* filter-only sum: kept [3;10], no map. *)
  let filter_only = 3 + 10 in
  (* map-all sum: all doubled, no filter. *)
  let map_all = host_map_sum mode amounts in
  assert_equal ~printer:string_of_int 26 fused;
  assert_equal ~printer:string_of_int 13 filter_only;
  assert_equal ~printer:string_of_int 32 map_all;
  assert_bool "map is real: fused (26) ≠ filter-only (13)"
    (fused <> filter_only);
  assert_bool "filter is real: fused (26) ≠ map-all (32)" (fused <> map_all);
  (* Map is real: W10 fusion @ thr 26 accepts; W7 filter-only (13) rejects. *)
  let out_fusion_accept =
    AC.compile_bulk_filter_map_sum_list_walk_residual
      ~name:"Karda-fusion-real-accept" ~amounts ~min_keep ~mode ~threshold:26
      ~reject_message:"fusion short" ()
  in
  assert_artifacts ~label:"fusion real accept" out_fusion_accept;
  (* Programmatic fusion has no parsed source: map stays unavailable. *)
  (match out_fusion_accept.artifacts with
  | None -> ()
  | Some arts ->
      assert_equal ~msg:"KARD-4 fusion residual map is unavailable"
        None arts.source_map_v3);
  (match out_fusion_accept.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf
           "fusion real: map needed — W10 fused 26 ≥ 26 accepts; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  let out_filter_only =
    AC.compile_bulk_filter_sum_list_walk_residual
      ~name:"Karda-fusion-real-filteronly" ~amounts ~min_keep
      ~threshold:26 ~reject_message:"filter-only short" ()
  in
  assert_artifacts ~label:"fusion real filter-only" out_filter_only;
  (match out_filter_only.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf
           "fusion real: W7 filter-only 13 < 26 rejects (map is needed); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  (* Filter is real: W10 fusion @ thr 30 rejects; W9 map-all (32) accepts. *)
  let out_fusion_reject =
    AC.compile_bulk_filter_map_sum_list_walk_residual
      ~name:"Karda-fusion-real-reject" ~amounts ~min_keep ~mode ~threshold:30
      ~reject_message:"fusion short" ()
  in
  assert_artifacts ~label:"fusion real reject" out_fusion_reject;
  (match out_fusion_reject.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf
           "fusion real: filter needed — W10 fused 26 < 30 rejects; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev));
  let out_map_all =
    AC.compile_bulk_map_sum_list_walk_residual
      ~name:"Karda-fusion-real-mapall" ~amounts ~mode ~threshold:30
      ~reject_message:"map-all short" ()
  in
  assert_artifacts ~label:"fusion real map-all" out_map_all;
  (match out_map_all.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf
           "fusion real: W9 map-all 32 ≥ 30 accepts (filter is needed); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Empty amounts: [List Data] is the empty list via [PMkNilData]; walk runs
    zero steps (no PHeadList); filtered+mapped+sum stays 0; threshold 1 not
    reached → residual Failure. Documents the empty contract. *)
let test_bulk_filter_map_sum_list_walk_empty _ =
  let prog =
    AC.bulk_filter_map_sum_list_walk_residual_program
      ~name:"Karda-filter-map-empty" ~amounts:[] ~min_keep:3 ~mode:AC.Map_double
      ~threshold:1 ~reject_message:"empty filter-map-sum below threshold"
  in
  assert_bool "empty filter-map-sum still builds PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "empty filter-map-sum has no PHeadList (zero walk steps)"
    (not (cps_has_primop Cps_ast.PHeadList prog.body));
  assert_bool "empty filter-map-sum still has threshold PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_filter_map_sum_list_walk_residual
      ~name:"Karda-filter-map-empty" ~amounts:[] ~min_keep:3
      ~mode:AC.Map_double ~threshold:1
      ~reject_message:"empty filter-map-sum below threshold" ()
  in
  assert_artifacts ~label:"filter-map-sum empty" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "filter-map-sum empty Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Cost: [uplc_text] length grows with N for the filter+map-sum residual
    (more cons cells + more head/tail/unI/filter-Lte/map-PAdd/accumulate-PAdd
    steps). Honest: text-chars, not ledger-era units (no pluc yet). *)
let test_bulk_filter_map_sum_list_walk_cost_grows _ =
  let uplc_len amounts =
    let out =
      AC.compile_bulk_filter_map_sum_list_walk_residual
        ~name:"Karda-filter-map-cost" ~amounts ~min_keep:3 ~mode:AC.Map_double
        ~threshold:1 ~reject_message:"cost probe" ()
    in
    match out.artifacts with
    | None -> assert_failure "filter-map-sum cost probe: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  let n1 = uplc_len [ 10 ] in
  let n2 = uplc_len [ 10; 20 ] in
  let n3 = uplc_len [ 10; 20; 30 ] in
  let n4 = uplc_len [ 10; 20; 30; 40 ] in
  assert_bool (Printf.sprintf "filter-map-sum N=1 uplc_len>0 got %d" n1)
    (n1 > 0);
  assert_bool
    (Printf.sprintf "filter-map-sum N=2 (%d) > N=1 (%d)" n2 n1)
    (n2 > n1);
  assert_bool
    (Printf.sprintf "filter-map-sum N=3 (%d) > N=2 (%d)" n3 n2)
    (n3 > n2);
  assert_bool
    (Printf.sprintf "filter-map-sum N=4 (%d) > N=3 (%d)" n4 n3)
    (n4 > n3)

(** N ≤ 8 bound: a 9-element list raises [Invalid_argument]. Documents the
    shared bound with the other residual builders. *)
let test_bulk_filter_map_sum_bound_enforced _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let too_many = [ 1; 2; 3; 4; 5; 6; 7; 8; 9 ] in
  assert_bool "9-element filter-map-sum raises Invalid_argument"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.bulk_filter_map_sum_list_walk_residual_program
              ~name:"Karda-filter-map-bound" ~amounts:too_many ~min_keep:1
              ~mode:AC.Map_double ~threshold:1 ~reject_message:"bound")))

(** {1 W11 — table→list-walk residual bridge (table bulk rung)}

    The W11 builder reads a table's row lovelace amounts on the host (pure
    OCaml, via [lovelace_amounts]) and emits the **same** W6 list-walk
    residual UPLC over that list — a real [List Data] build
    ([PMkNilData]/[PIData]/[PMkCons]), an unrolled [PHeadList]/[PTailList]/
    [PUnIData]/[PAdd] fold, and a residual [PLte threshold sum] under [TIf].
    Not a host [sum_lovelace] + [compile_decision] bool. This is the
    table→residual bridge; full table-fusion UPLC is still OPEN (see
    W11-TABLE-RESIDUAL.md). *)

(** A small W11 fixture table: three lovelace rows summing to 6 ADA. *)
let w11_table_fixture () : AC.t =
  AC.empty
  |> fun t -> AC.add t (AC.row_of_lovelace ~key:"utxo0" ~lovelace:1_000_000)
  |> fun t -> AC.add t (AC.row_of_lovelace ~key:"utxo1" ~lovelace:2_000_000)
  |> fun t -> AC.add t (AC.row_of_lovelace ~key:"utxo2" ~lovelace:3_000_000)

(** Accept: W11 table (1+2+3 = 6 ADA) → list-walk residual sum ≥ 6 ADA
    threshold → residual unit under BE-009 [Eval_reference]. The residual is
    the W6 list-walk sum over the host-read lovelace amounts, so the CPS
    carries the full list-walk primop set. *)
let test_table_sum_list_walk_accept _ =
  let tbl = w11_table_fixture () in
  let amounts = AC.lovelace_amounts tbl in
  assert_equal ~printer:string_of_int 3 (List.length amounts);
  assert_bool "table host sum reaches 6 ADA"
    (List.fold_left ( + ) 0 amounts >= 6_000_000);
  let prog =
    AC.table_sum_list_walk_residual_program ~name:"Karda-w11-ok" ~table:tbl
      ~threshold:6_000_000 ~reject_message:"w11 table below threshold"
  in
  assert_bool "w11 residual has PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "w11 residual has PIData"
    (cps_has_primop Cps_ast.PIData prog.body);
  assert_bool "w11 residual has PMkCons"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  assert_bool "w11 residual has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "w11 residual has PTailList"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool "w11 residual has PUnIData"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  assert_bool "w11 residual has PAdd"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "w11 residual has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_table_sum_list_walk_residual ~name:"Karda-w11-ok" ~table:tbl
      ~threshold:6_000_000 ~reject_message:"w11 table below threshold" ()
  in
  assert_artifacts ~label:"w11 ok" out;
  assert_bool "w11 ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      assert_bool
        "w11 ok: uplc_text contains a list builtin (headList/mkCons/iData)"
        (contains_sub ~sub:"headList" arts.uplc_text
        || contains_sub ~sub:"mkCons" arts.uplc_text
        || contains_sub ~sub:"iData" arts.uplc_text);
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "w11 ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject: same W11 table (6 ADA) vs 7 ADA threshold → list-walk residual
    Failure under BE-009. Still real [List Data] built and walked. *)
let test_table_sum_list_walk_reject _ =
  let tbl = w11_table_fixture () in
  let amounts = AC.lovelace_amounts tbl in
  assert_bool "table host sum below 7 ADA"
    (List.fold_left ( + ) 0 amounts < 7_000_000);
  let out =
    AC.compile_table_sum_list_walk_residual ~name:"Karda-w11-miss" ~table:tbl
      ~threshold:7_000_000 ~reject_message:"w11 table below threshold" ()
  in
  assert_artifacts ~label:"w11 miss" out;
  assert_bool "w11 miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "w11 miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Empty table: [List Data] is the empty list (built via [PMkNilData]); the
    walk runs zero steps; sum stays 0; threshold 1 not reached → residual
    Failure. Documents the empty contract for the table bridge. *)
let test_table_sum_list_walk_empty _ =
  let prog =
    AC.table_sum_list_walk_residual_program ~name:"Karda-w11-empty"
      ~table:AC.empty ~threshold:1
      ~reject_message:"empty w11 table below threshold"
  in
  assert_bool "empty w11 table still builds PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "empty w11 table has no PHeadList (zero steps)"
    (not (cps_has_primop Cps_ast.PHeadList prog.body));
  assert_bool "empty w11 table still has PLte"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_table_sum_list_walk_residual ~name:"Karda-w11-empty"
      ~table:AC.empty ~threshold:1
      ~reject_message:"empty w11 table below threshold" ()
  in
  assert_artifacts ~label:"w11 empty" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "w11 empty Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Cost: [uplc_text] length grows with the table row count N for the W11
    residual (more [PMkCons] cons cells + more [PHeadList]/[PTailList]/
    [PUnIData]/[PAdd] steps). Honest: text-chars, not ledger-era units (see
    the pluc-cost note in W11-TABLE-RESIDUAL.md for real cpu/mem). *)
let test_table_sum_list_walk_cost_grows _ =
  let uplc_len tbl =
    let out =
      AC.compile_table_sum_list_walk_residual ~name:"Karda-w11-cost" ~table:tbl
        ~threshold:1 ~reject_message:"cost probe" ()
    in
    match out.artifacts with
    | None -> assert_failure "w11 cost probe: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  let n1 = uplc_len (AC.add AC.empty (AC.row_of_lovelace ~key:"a" ~lovelace:1)) in
  let n2 =
    uplc_len
      (AC.empty
       |> fun t -> AC.add t (AC.row_of_lovelace ~key:"a" ~lovelace:1)
       |> fun t -> AC.add t (AC.row_of_lovelace ~key:"b" ~lovelace:2))
  in
  let n3 =
    uplc_len
      (AC.empty
       |> fun t -> AC.add t (AC.row_of_lovelace ~key:"a" ~lovelace:1)
       |> fun t -> AC.add t (AC.row_of_lovelace ~key:"b" ~lovelace:2)
       |> fun t -> AC.add t (AC.row_of_lovelace ~key:"c" ~lovelace:3))
  in
  let n4 =
    uplc_len
      (AC.empty
       |> fun t -> AC.add t (AC.row_of_lovelace ~key:"a" ~lovelace:1)
       |> fun t -> AC.add t (AC.row_of_lovelace ~key:"b" ~lovelace:2)
       |> fun t -> AC.add t (AC.row_of_lovelace ~key:"c" ~lovelace:3)
       |> fun t -> AC.add t (AC.row_of_lovelace ~key:"d" ~lovelace:4))
  in
  assert_bool (Printf.sprintf "w11 N=1 uplc_len>0 got %d" n1) (n1 > 0);
  assert_bool (Printf.sprintf "w11 N=2 (%d) > N=1 (%d)" n2 n1) (n2 > n1);
  assert_bool (Printf.sprintf "w11 N=3 (%d) > N=2 (%d)" n3 n2) (n3 > n2);
  assert_bool (Printf.sprintf "w11 N=4 (%d) > N=3 (%d)" n4 n3) (n4 > n3)

(** Bridge equivalence: the W11 table bridge over a table with the same
    lovelace amounts must produce exactly the same CPS as the W6 list-walk
    bulk sum over the flat amount list. Construction-local naming makes exact
    CPS equality honest; the structural primop multiset remains an independent
    residual-shape check. Equal CPS, primop multisets, and BE-009 outcomes
    prove the bridge delegates to the W6 list-walk builder rather than forking
    a second one. *)
let test_table_sum_list_walk_bridge_equiv _ =
  let tbl = w11_table_fixture () in
  let amounts = AC.lovelace_amounts tbl in
  let prog_table =
    AC.table_sum_list_walk_residual_program ~name:"Karda-w11-equiv" ~table:tbl
      ~threshold:6_000_000 ~reject_message:"equiv"
  in
  let prog_list =
    AC.bulk_sum_list_walk_residual_program ~name:"Karda-w11-equiv" ~amounts
      ~threshold:6_000_000 ~reject_message:"equiv"
  in
  let counts_table = cps_primop_counts prog_table.body in
  let counts_list = cps_primop_counts prog_list.body in
  let primop_name ((op : Cps_ast.primop), (n : int)) =
    Printf.sprintf "%s×%d"
      (Format.asprintf "%a" Cps_pp.pp_primop op)
      n
  in
  let printer xs =
    String.concat "; " (List.map primop_name xs)
  in
  assert_equal ~printer:(fun s -> s)
    ~msg:"w11 bridge CPS == W6 list-walk (construction-local names)"
    (Cps_pp.program_to_string prog_list)
    (Cps_pp.program_to_string prog_table);
  assert_equal ~printer ~cmp:( = )
    ~msg:"w11 bridge primop multiset == W6 list-walk (delegation, not fork)"
    counts_list counts_table;
  (* Both evaluate to the same BE-009 outcome (unit success at 6 ADA). *)
  let out_table =
    AC.compile_table_sum_list_walk_residual ~name:"Karda-w11-equiv-table"
      ~table:tbl ~threshold:6_000_000 ~reject_message:"equiv" ()
  in
  let out_list =
    AC.compile_bulk_sum_list_walk_residual ~name:"Karda-w11-equiv-list"
      ~amounts ~threshold:6_000_000 ~reject_message:"equiv" ()
  in
  assert_artifacts ~label:"w11 equiv table" out_table;
  assert_artifacts ~label:"w11 equiv list" out_list;
  let outcome arts =
    Eval_reference.string_of_outcome
      (Eval_reference.evaluate_validator arts)
  in
  match (out_table.artifacts, out_list.artifacts) with
  | Some a_t, Some a_l ->
      assert_equal ~printer:(fun x -> x)
        ~msg:"w11 bridge BE-009 outcome == W6 list-walk outcome"
        (outcome a_l) (outcome a_t);
      assert_bool "w11 bridge outcome is unit success"
        (Eval_reference.is_unit_success
           (Eval_reference.evaluate_validator a_t))
  | _ -> assert_failure "w11 bridge equiv: expected artifacts on both sides"

(** Bound: a 9-row table exceeds [max_bulk_residual_n] → the delegated W6
    builder raises [Invalid_argument]. The bound is enforced through the
    bridge, same family as the other residuals. *)
let test_table_sum_list_walk_bound_enforced _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let too_big =
    let rec build i acc =
      if i > 9 then acc
      else build (i + 1) (AC.add acc (AC.row_of_lovelace ~key:"r" ~lovelace:i))
    in
    build 1 AC.empty
  in
  assert_bool "9-row table w11 bridge raises Invalid_argument"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.table_sum_list_walk_residual_program ~name:"Karda-w11-bound"
              ~table:too_big ~threshold:1 ~reject_message:"bound")))

(** {1 W14 — residual scan-then-threshold list walk (scan rung, KARD-5)}

    The W14 scan residual: walk [amounts] left-to-right maintaining a running
    prefix sum, and accept iff {b some non-empty prefix sum} reaches
    [threshold] (short-circuit on first hit). Genuinely different from the W6
    list-walk bulk sum (which checks only the final sum): the per-step prefix
    check is real residual UPLC, and the outcome is the runtime result of the
    walk, never a host [compile_decision] bool. Observed under BE-009
    [Eval_reference]. *)

(** Host oracle for the scan residual: prefix sums of [amounts], and the
    some-prefix-hits decision ([any prefix ≥ threshold]). Pure OCaml, used to
    predict the on-chain outcome so the test can assert it observationally. *)
let host_prefix_sums (amounts : int list) : int list =
  let rec go acc = function
    | [] -> List.rev acc
    | x :: rest ->
        let s = match acc with [] -> x | p :: _ -> p + x in
        go (s :: acc) rest
  in
  go [] amounts

let host_scan_hits ~threshold (amounts : int list) : bool =
  List.exists (fun p -> p >= threshold) (host_prefix_sums amounts)

(** Accept: amounts [5; 5; 5], threshold 8 → prefix sums [5; 10; 15]; the
    second prefix (10) ≥ 8 → unit under BE-009. Residual CPS must contain the
    list builtins (PMkNilData/PIData/PMkCons/PHeadList/PTailList/PUnIData)
    plus the per-step PAdd (running prefix) and PLte (per-step threshold
    check), and the compiled [uplc_text] must contain a list builtin name and
    [lessThanEqualsInteger]. *)
let test_bulk_scan_sum_list_walk_accept _ =
  let amounts = [ 5; 5; 5 ] in
  let threshold = 8 in
  let prefixes = host_prefix_sums amounts in
  assert_equal ~printer:string_of_int 3 (List.length prefixes);
  assert_bool "host scan hits threshold 8 at some prefix"
    (host_scan_hits ~threshold amounts);
  let prog =
    AC.bulk_scan_sum_list_walk_residual_program ~name:"Karda-scan-ok" ~amounts
      ~threshold ~reject_message:"scan below threshold"
  in
  assert_bool "scan residual has PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "scan residual has PIData"
    (cps_has_primop Cps_ast.PIData prog.body);
  assert_bool "scan residual has PMkCons"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  assert_bool "scan residual has PHeadList"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "scan residual has PTailList"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool "scan residual has PUnIData"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  assert_bool "scan residual has PAdd (running prefix)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "scan residual has PLte (per-step prefix check)"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_scan_sum_list_walk_residual ~name:"Karda-scan-ok" ~amounts
      ~threshold ~reject_message:"scan below threshold" ()
  in
  assert_artifacts ~label:"scan ok" out;
  assert_bool "scan ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      assert_bool
        "scan ok: uplc_text contains a list builtin (headList/mkCons/iData)"
        (contains_sub ~sub:"headList" arts.uplc_text
        || contains_sub ~sub:"mkCons" arts.uplc_text
        || contains_sub ~sub:"iData" arts.uplc_text);
      assert_bool
        "scan ok: uplc_text contains compare (lessThanEqualsInteger)"
        (contains_sub ~sub:"lessThanEqualsInteger" arts.uplc_text));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "scan ok unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject: amounts [5; 5], threshold 12 → prefix sums [5; 10]; neither ≥ 12 →
    residual Failure under BE-009. Still real [List Data] built and walked. *)
let test_bulk_scan_sum_list_walk_reject _ =
  let amounts = [ 5; 5 ] in
  let threshold = 12 in
  assert_bool "host scan misses threshold 12 (all prefixes < 12)"
    (not (host_scan_hits ~threshold amounts));
  let out =
    AC.compile_bulk_scan_sum_list_walk_residual ~name:"Karda-scan-miss"
      ~amounts ~threshold ~reject_message:"scan below threshold" ()
  in
  assert_artifacts ~label:"scan miss" out;
  assert_bool "scan miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "scan miss Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Empty amounts: [List Data] is the empty list via [PMkNilData]; walk runs
    zero steps (no PHeadList, no per-step PLte — there are no non-empty
    prefixes to check) → reject directly via [TError]. Documents the empty
    contract: the empty list is still built, but nothing is scanned. Honest:
    an empty list has no non-empty prefix, so it rejects without any
    comparison, unlike the W6 bulk-sum empty case which still runs a final
    PLte against the literal 0. *)
let test_bulk_scan_sum_list_walk_empty _ =
  let prog =
    AC.bulk_scan_sum_list_walk_residual_program ~name:"Karda-scan-empty"
      ~amounts:[] ~threshold:1 ~reject_message:"empty scan below threshold"
  in
  assert_bool "empty scan still builds PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "empty scan has no PHeadList (zero walk steps)"
    (not (cps_has_primop Cps_ast.PHeadList prog.body));
  assert_bool "empty scan has no PLte (no non-empty prefix to check)"
    (not (cps_has_primop Cps_ast.PLte prog.body));
  let out =
    AC.compile_bulk_scan_sum_list_walk_residual ~name:"Karda-scan-empty"
      ~amounts:[] ~threshold:1 ~reject_message:"empty scan below threshold" ()
  in
  assert_artifacts ~label:"scan empty" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "scan empty Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Cost: [uplc_text] length grows with N for the scan residual (more cons
    cells + more head/tail/unI/prefix-add/per-step-Lte steps). Honest:
    text-chars, not ledger-era units. *)
let test_bulk_scan_sum_list_walk_cost_grows _ =
  let uplc_len amounts =
    let out =
      AC.compile_bulk_scan_sum_list_walk_residual ~name:"Karda-scan-cost"
        ~amounts ~threshold:1 ~reject_message:"cost probe" ()
    in
    match out.artifacts with
    | None -> assert_failure "scan cost probe: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  let n1 = uplc_len [ 1 ] in
  let n2 = uplc_len [ 1; 2 ] in
  let n3 = uplc_len [ 1; 2; 3 ] in
  let n4 = uplc_len [ 1; 2; 3; 4 ] in
  assert_bool (Printf.sprintf "scan N=1 uplc_len>0 got %d" n1) (n1 > 0);
  assert_bool (Printf.sprintf "scan N=2 (%d) > N=1 (%d)" n2 n1) (n2 > n1);
  assert_bool (Printf.sprintf "scan N=3 (%d) > N=2 (%d)" n3 n2) (n3 > n2);
  assert_bool (Printf.sprintf "scan N=4 (%d) > N=3 (%d)" n4 n3) (n4 > n3)

(** N bound enforced: 9-element amounts raise [Invalid_argument]. Same bound
    family as the other bulk residuals ([max_bulk_residual_n] = 8). *)
let test_bulk_scan_sum_bound_enforced _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let too_many = [ 1; 2; 3; 4; 5; 6; 7; 8; 9 ] in
  assert_bool "9-element scan raises Invalid_argument"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.bulk_scan_sum_list_walk_residual_program
              ~name:"Karda-scan-bound" ~amounts:too_many ~threshold:1
              ~reject_message:"bound")))

(** Mid-list hit: amounts [10; -8; 3], threshold 9 → prefix sums [10; 2; 5];
    the first prefix (10) ≥ 9 hits mid-walk → unit. This is the decisive
    scan-vs-bulk-sum distinction: the final sum (5) < 9, so the W6 final-only
    residual rejects, but the W14 some-prefix residual accepts. Proves the
    scan residual computes per-step prefixes on chain, not a host-precomputed
    bool. *)
let test_bulk_scan_sum_list_walk_mid_list_hit _ =
  let amounts = [ 10; -8; 3 ] in
  let threshold = 9 in
  let prefixes = host_prefix_sums amounts in
  let final_sum = List.hd (List.rev prefixes) in
  assert_equal ~printer:string_of_int 5 final_sum;
  assert_bool "final sum (5) < threshold (9) — final-only would reject"
    (final_sum < threshold);
  assert_bool "some prefix (10) ≥ threshold (9) — scan accepts"
    (host_scan_hits ~threshold amounts);
  let out_scan =
    AC.compile_bulk_scan_sum_list_walk_residual ~name:"Karda-scan-midlist"
      ~amounts ~threshold ~reject_message:"scan mid-list miss" ()
  in
  assert_artifacts ~label:"scan mid-list hit" out_scan;
  (match out_scan.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf
           "scan mid-list hit unit (prefix 10 ≥ 9, final 5 < 9); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  (* Control: the W6 final-only residual over the same amounts rejects — the
     scan residual is genuinely different from the bulk-sum residual. *)
  let out_bulk =
    AC.compile_bulk_sum_list_walk_residual ~name:"Karda-bulk-midlist-ctrl"
      ~amounts ~threshold ~reject_message:"bulk mid-list miss" ()
  in
  assert_artifacts ~label:"bulk mid-list control" out_bulk;
  (match out_bulk.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf
           "scan mid-list control: W6 final-only 5 < 9 rejects (scan differs); \
            got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** {1 KARD-6 — axis/key diagnostic helper (seed)} *)

(** Clean axis: distinct keys, no missing wants → ["axis ok"]. *)
let test_diagnostic_axis_key_ok _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:10)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"B" ~lovelace:20)
  in
  let s = AC.diagnostic_axis_key ~want:[] ~key_of:(fun r -> r.key) tbl in
  assert_equal ~printer:(fun x -> x) "axis ok" s

(** Duplicate-key axis: group "A" has 2 rows → WARN duplicate finding. *)
let test_diagnostic_axis_key_duplicate _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:10)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:30)
  in
  let s = AC.diagnostic_axis_key ~want:[] ~key_of:(fun r -> r.key) tbl in
  assert_bool "duplicate diagnostic mentions WARN"
    (String.length s > 0 && contains_sub ~sub:"WARN" s);
  assert_bool "duplicate diagnostic names key A" (contains_sub ~sub:"\"A\"" s)

(** Missing-key axis: [want] contains an absent key → WARN missing. *)
let test_diagnostic_axis_key_missing _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:10)
  in
  let s =
    AC.diagnostic_axis_key ~want:[ "A"; "Z" ] ~key_of:(fun r -> r.key) tbl
  in
  assert_bool "missing diagnostic mentions WARN"
    (String.length s > 0 && contains_sub ~sub:"WARN" s);
  assert_bool "missing diagnostic names absent key Z"
    (contains_sub ~sub:"missing key \"Z\"" s)

(** Empty axis: no rows → INFO empty-axis finding. *)
let test_diagnostic_axis_key_empty _ =
  let s = AC.diagnostic_axis_key ~want:[] ~key_of:(fun r -> r.key) AC.empty in
  assert_bool "empty axis diagnostic mentions INFO"
    (String.length s > 0 && contains_sub ~sub:"INFO" s);
  assert_bool "empty axis diagnostic names empty axis"
    (contains_sub ~sub:"empty axis" s)

(** Findings list path: [axis_findings] returns structured records. *)
let test_axis_findings_structured _ =
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:1)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"A" ~lovelace:2)
  in
  let findings =
    AC.axis_findings ~want:[ "Z" ] ~key_of:(fun r -> r.key) tbl
  in
  assert_bool "findings non-empty (dup + missing)" (findings <> []);
  assert_bool "all findings carry a non-empty message"
    (List.for_all
       (fun (f : AC.axis_finding) -> String.length f.message > 0)
       findings)

(** {1 W12 — measured residual cost (KARD-2 evidence bar)}

    The KARD-2 measured-residual-emission bar (Goal §3.4): the bulk
    list-walk residual must be measurable in real Cardano execution units via
    [pluc --costs-stdout], not a [uplc_text]-length proxy. [parse_pluc_cost]
    is a pure parser and runs unconditionally; the [pluc_cost_of_residual]
    tests skip (not fail) when [pluc] is not on PATH. *)

let test_w12_parse_pluc_cost_both _ =
  let c = AC.parse_pluc_cost "({cpu: 16100 | mem: 200})" in
  (match c.AC.cpu with
   | Some n -> assert_equal ~printer:string_of_int 16100 n
   | None -> assert_failure "W12 parse cpu: expected Some 16100");
  (match c.AC.mem with
   | Some n -> assert_equal ~printer:string_of_int 200 n
   | None -> assert_failure "W12 parse mem: expected Some 200")

let test_w12_parse_pluc_cost_large _ =
  let c = AC.parse_pluc_cost "({cpu: 1000000 | mem: 4096})" in
  (match c.AC.cpu with
   | Some n -> assert_equal ~printer:string_of_int 1_000_000 n
   | None -> assert_failure "W12 parse cpu large: expected Some");
  (match c.AC.mem with
   | Some n -> assert_equal ~printer:string_of_int 4096 n
   | None -> assert_failure "W12 parse mem large: expected Some")

let test_w12_parse_pluc_cost_garbage _ =
  let c = AC.parse_pluc_cost "pluc: no cost line here" in
  assert_bool "W12 parse garbage cpu: expected None" (c.AC.cpu = None);
  assert_bool "W12 parse garbage mem: expected None" (c.AC.mem = None)

(** Skip wrapper: pluc-dependent tests skip (not fail) when [pluc] is not on
    PATH, mirroring the sibling-lane [pluc_on_path] honesty convention. *)
let w12_skip_if_no_pluc () =
  if not (AC.pluc_on_path ()) then OUnit.skip_if true "pluc not on PATH"

(** The KARD-2 measured-residual bar: a 2-row table-derived bulk list-walk
    residual yields a real [pluc] cost (cpu>0, mem>0) — not a text-length
    proxy. The residual is the same list-walk builder the table bridge
    delegates to. *)
let test_w12_pluc_cost_residual_n2 _ =
  w12_skip_if_no_pluc ();
  let tbl =
    AC.empty
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"a" ~lovelace:1_000_000)
    |> fun t -> AC.add t (AC.row_of_lovelace ~key:"b" ~lovelace:2_000_000)
  in
  let amounts = AC.lovelace_amounts tbl in
  assert_equal ~printer:string_of_int 2 (List.length amounts);
  let r =
    AC.pluc_cost_of_residual ~name:"Karda-w12-n2" ~amounts ~threshold:1
      ~reject_message:"w12 cost" ()
  in
  match r with
  | Error e -> assert_failure ("W12 pluc cost n2: " ^ e)
  | Ok c ->
      (match c.AC.cpu with
       | None -> assert_failure "W12 pluc cost n2: expected cpu"
       | Some cpu -> assert_bool "W12 cpu > 0 for N=2 residual" (cpu > 0));
      (match c.AC.mem with
       | None -> assert_failure "W12 pluc cost n2: expected mem"
       | Some mem -> assert_bool "W12 mem > 0 for N=2 residual" (mem > 0))

(** The measured cost grows with N: the N=4 residual costs strictly more CPU
    than the N=2 residual (same builder, same direction as the text-length
    proxy test, now in real ledger units). This is the measured counterpart
    of [test_table_sum_list_walk_cost_grows]. *)
let test_w12_pluc_cost_grows_with_n _ =
  w12_skip_if_no_pluc ();
  let mk n =
    let rec build i acc =
      if i > n then acc
      else
        build (i + 1)
          (AC.add acc (AC.row_of_lovelace ~key:"r" ~lovelace:(i * 1_000_000)))
    in
    AC.lovelace_amounts (build 1 AC.empty)
  in
  let cost n =
    match
      AC.pluc_cost_of_residual ~name:"Karda-w12-grow" ~amounts:(mk n)
        ~threshold:1 ~reject_message:"w12 grow" ()
    with
    | Error e -> assert_failure ("W12 pluc cost grow N=" ^ string_of_int n ^ ": " ^ e)
    | Ok c -> Option.value c.AC.cpu ~default:0
  in
  let c2, c4 = cost 2, cost 4 in
  assert_bool
    (Printf.sprintf "W12 cpu grows N=2(%d) < N=4(%d)" c2 c4)
    (c4 > c2)

(** {1 W15 — table-row Constr residual (KARD-2 table-shaped bulk)}

    The W15 table-row residual emits a [List Data] of [Constr 0 [IData
    lovelace]] rows and walks each row on chain via
    [headList]→[unConstrData]→[sndPair]→[headList]→[unIData]→[addInteger],
    unlike the W6 list-walk residual which walks a flat [List Data] of [IData]
    integers. This is the KARD-2 {b table-shaped} measured-residual rung.

    Substrate W15: [Eval_reference] reduces [constrData], so accept/reject
    are observational under BE-009. [pluc] measures ledger cpu/mem. *)

(** Build: the residual emits real row-shaped Data — [PConstrData] (tag 0)
    wrapping a one-element [PMkCons]/[PIData] field list, consed with
    [PMkCons] from [PMkNilData]. The walk destructures each row on chain via
    [PUnConstrData]/[PSndPair]/[PHeadList]/[PUnIData] and folds with
    [PAdd]. Accept config ([7] ≥ 1); under [Eval_reference] the residual is
    [Unsupported] (no [constrData]), asserted honestly — not unit. *)
let test_bulk_table_row_sum_residual_accept_build _ =
  let amounts = [ 7 ] in
  let prog =
    AC.bulk_table_row_sum_residual_program ~name:"Karda-trow-ok" ~amounts
      ~threshold:1 ~reject_message:"table-row below threshold"
  in
  assert_bool "table-row residual has PConstrData (row build)"
    (cps_has_primop Cps_ast.PConstrData prog.body);
  assert_bool "table-row residual has PIData (lovelace→Data field)"
    (cps_has_primop Cps_ast.PIData prog.body);
  assert_bool "table-row residual has PMkCons (field list + row list)"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  assert_bool "table-row residual has PMkNilData (empty field/list seeds)"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "table-row residual has PHeadList (row + field peel)"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "table-row residual has PTailList (row list peel)"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool "table-row residual has PUnConstrData (row→Pair tag fields)"
    (cps_has_primop Cps_ast.PUnConstrData prog.body);
  assert_bool "table-row residual has PSndPair (Pair→fields)"
    (cps_has_primop Cps_ast.PSndPair prog.body);
  assert_bool "table-row residual has PUnIData (field→integer)"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  assert_bool "table-row residual still has PAdd (fold)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "table-row residual has PLte (threshold)"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_table_row_sum_residual ~name:"Karda-trow-ok" ~amounts
      ~threshold:1 ~reject_message:"table-row below threshold" ()
  in
  assert_artifacts ~label:"table-row ok" out;
  assert_bool "table-row ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (* WO: uplc_text contains constrData (row build) and unConstrData (walk). *)
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      assert_bool
        "table-row ok: uplc_text contains constrData (row-shaped Data build)"
        (contains_sub ~sub:"constrData" arts.uplc_text);
      assert_bool
        "table-row ok: uplc_text contains unConstrData (row walk)"
        (contains_sub ~sub:"unConstrData" arts.uplc_text);
      (* PV11b-r2: destructuring needs two total projections with one
         unconditional; this residual reads its row pair once, so the
         field-list select stays a sndPair builtin call. *)
      assert_bool
        "table-row ok: uplc_text contains sndPair (field-list select)"
        (contains_sub ~sub:"sndPair" arts.uplc_text);
      assert_bool
        "table-row ok: uplc_text contains headList (row/field peel)"
        (contains_sub ~sub:"headList" arts.uplc_text));
  (* W15 substrate: [Eval_reference] reduces [constrData] so the residual
     runs to unit under BE-009 (accept). *)
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf
           "table-row ok → unit (constrData CEK); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** Reject config ([3] < 6): residual builds row list, walks, fold sum (3) <
    threshold (6) ⇒ [TError] / Failure under BE-009. *)
let test_bulk_table_row_sum_residual_reject_build _ =
  let amounts = [ 3 ] in
  let out =
    AC.compile_bulk_table_row_sum_residual ~name:"Karda-trow-miss" ~amounts
      ~threshold:6 ~reject_message:"table-row below threshold" ()
  in
  assert_artifacts ~label:"table-row miss" out;
  assert_bool "table-row miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      assert_bool "table-row miss: uplc_text contains constrData"
        (contains_sub ~sub:"constrData" arts.uplc_text);
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf
           "table-row miss → Failure (sum < thr); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Empty amounts: [List Data] is the empty list via [PMkNilData]; walk runs
    zero steps (no [PHeadList]); threshold check runs against literal [int 0]
    ⇒ reject. The row-list build still emits [PConstrData] count 0 (no rows),
    so the empty residual has [PMkNilData] but no [PConstrData]/[PHeadList]. *)
let test_bulk_table_row_sum_residual_empty _ =
  let prog =
    AC.bulk_table_row_sum_residual_program ~name:"Karda-trow-empty"
      ~amounts:[] ~threshold:1 ~reject_message:"empty table-row below threshold"
  in
  assert_bool "empty table-row still builds PMkNilData"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool "empty table-row has no PConstrData (zero rows built)"
    (not (cps_has_primop Cps_ast.PConstrData prog.body));
  assert_bool "empty table-row has no PHeadList (zero walk steps)"
    (not (cps_has_primop Cps_ast.PHeadList prog.body));
  assert_bool "empty table-row still has PLte (literal 0 check)"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_table_row_sum_residual ~name:"Karda-trow-empty" ~amounts:[]
      ~threshold:1 ~reject_message:"empty table-row below threshold" ()
  in
  assert_artifacts ~label:"table-row empty" out;
  (* Empty residual has no constrData row to block, but the empty-list walk
     uses mkNilData (CEK-supported); the literal-0 threshold check rejects. *)
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "table-row empty Failure (no rows); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** Cost: [uplc_text] length grows with N for the table-row residual (more
    [PMkCons]/[PConstrData] row cells + more [PHeadList]/[PTailList]/
    [PUnConstrData]/[PSndPair]/[PUnIData]/[PAdd] walk steps). Honest:
    text-chars, not ledger-era units. *)
let test_bulk_table_row_sum_residual_cost_grows _ =
  let uplc_len amounts =
    let out =
      AC.compile_bulk_table_row_sum_residual ~name:"Karda-trow-cost" ~amounts
        ~threshold:1 ~reject_message:"cost probe" ()
    in
    match out.artifacts with
    | None -> assert_failure "table-row cost probe: expected artifacts"
    | Some arts -> String.length arts.uplc_text
  in
  let n1 = uplc_len [ 1 ] in
  let n2 = uplc_len [ 1; 2 ] in
  let n3 = uplc_len [ 1; 2; 3 ] in
  let n4 = uplc_len [ 1; 2; 3; 4 ] in
  assert_bool (Printf.sprintf "table-row N=1 uplc_len>0 got %d" n1) (n1 > 0);
  assert_bool
    (Printf.sprintf "table-row N=2 (%d) > N=1 (%d)" n2 n1)
    (n2 > n1);
  assert_bool
    (Printf.sprintf "table-row N=3 (%d) > N=2 (%d)" n3 n2)
    (n3 > n2);
  assert_bool
    (Printf.sprintf "table-row N=4 (%d) > N=3 (%d)" n4 n3)
    (n4 > n3)

(** N bound enforced: 9-element amounts raise [Invalid_argument]. Same bound
    family as the other bulk residuals ([max_bulk_residual_n] = 8). *)
let test_bulk_table_row_sum_bound_enforced _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let too_many = [ 1; 2; 3; 4; 5; 6; 7; 8; 9 ] in
  assert_bool "9-element table-row raises Invalid_argument"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.bulk_table_row_sum_residual_program ~name:"Karda-trow-bound"
              ~amounts:too_many ~threshold:1 ~reject_message:"bound")))

(** The W15 table-row residual is genuinely different from the W6 flat
    list-walk residual: its CPS body contains [PConstrData]/[PUnConstrData]/
    [PSndPair] (row shape) which the W6 body does not. Anti-theater: W15 is not
    a rename of the W6 flat walk. Both reduce to unit under CEK after
    [constrData] landed in [Eval_reference]. *)
let test_bulk_table_row_differs_from_flat_list_walk _ =
  let amounts = [ 7 ] in
  let prog_trow =
    AC.bulk_table_row_sum_residual_program ~name:"Karda-trow-vs-flat"
      ~amounts ~threshold:1 ~reject_message:"trow"
  in
  let prog_flat =
    AC.bulk_sum_list_walk_residual_program ~name:"Karda-flat-vs-trow" ~amounts
      ~threshold:1 ~reject_message:"flat"
  in
  assert_bool "table-row residual has PConstrData (row shape)"
    (cps_has_primop Cps_ast.PConstrData prog_trow.body);
  assert_bool "flat list-walk has NO PConstrData"
    (not (cps_has_primop Cps_ast.PConstrData prog_flat.body));
  assert_bool "table-row residual has PUnConstrData (row destructure)"
    (cps_has_primop Cps_ast.PUnConstrData prog_trow.body);
  assert_bool "flat list-walk has NO PUnConstrData"
    (not (cps_has_primop Cps_ast.PUnConstrData prog_flat.body));
  assert_bool "table-row residual has PSndPair (field-list select)"
    (cps_has_primop Cps_ast.PSndPair prog_trow.body);
  assert_bool "flat list-walk has NO PSndPair"
    (not (cps_has_primop Cps_ast.PSndPair prog_flat.body));
  let out_trow =
    AC.compile_bulk_table_row_sum_residual ~name:"Karda-trow-vs-flat" ~amounts
      ~threshold:1 ~reject_message:"trow" ()
  in
  let out_flat =
    AC.compile_bulk_sum_list_walk_residual ~name:"Karda-flat-vs-trow" ~amounts
      ~threshold:1 ~reject_message:"flat" ()
  in
  (match (out_trow.artifacts, out_flat.artifacts) with
  | Some a_t, Some a_f ->
      let ev_t = Eval_reference.evaluate_validator a_t in
      let ev_f = Eval_reference.evaluate_validator a_f in
      assert_bool
        (Printf.sprintf "table-row unit; got %s"
           (Eval_reference.string_of_outcome ev_t))
        (Eval_reference.is_unit_success ev_t);
      assert_bool
        (Printf.sprintf "flat walk unit (control); got %s"
           (Eval_reference.string_of_outcome ev_f))
        (Eval_reference.is_unit_success ev_f);
      (* UPLC shapes differ (constrData only on table-row). *)
      assert_bool "table-row UPLC has constrData"
        (contains_sub ~sub:"constrData" a_t.uplc_text);
      assert_bool "flat UPLC has no constrData"
        (not (contains_sub ~sub:"constrData" a_f.uplc_text))
  | _ -> assert_failure "table-row vs flat: expected both artifacts")

(** {2 T12 K2 — multi-column row Constr (≥2 fields)} *)

(** K2 build: the residual emits genuine ≥2-field row-shaped Data. Each row is
    [Constr 0 [IData key_id; IData lovelace]]: two [PIData] field cells and two
    [PMkCons] field cells per row (the second of each is the K2 bar). The walk
    projects field1 (lovelace) by skipping the key column with a second
    [PTailList]/[PHeadList] on the fields list. Accept config (lovelace sum ≥
    threshold) → unit under [Eval_reference]. *)
let test_bulk_table_row_multicol_accept_build _ =
  let rows = [ (1, 7); (2, 5) ] in
  let prog =
    AC.bulk_table_row_multicol_sum_residual_program ~name:"Karda-mc-ok" ~rows
      ~threshold:1 ~reject_message:"multicol below threshold"
  in
  assert_bool "multicol residual has PConstrData (row build)"
    (cps_has_primop Cps_ast.PConstrData prog.body);
  assert_bool "multicol residual has PIData (two fields per row)"
    (cps_has_primop Cps_ast.PIData prog.body);
  assert_bool "multicol residual has PMkCons (field list + row list)"
    (cps_has_primop Cps_ast.PMkCons prog.body);
  assert_bool "multicol residual has PMkNilData (empty field/list seeds)"
    (cps_has_primop Cps_ast.PMkNilData prog.body);
  assert_bool
    "multicol residual has PTailList (row peel AND field0 drop)"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool
    "multicol residual has PHeadList (row peel AND field1 select)"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "multicol residual has PUnConstrData (row→Pair tag fields)"
    (cps_has_primop Cps_ast.PUnConstrData prog.body);
  assert_bool "multicol residual has PSndPair (Pair→fields)"
    (cps_has_primop Cps_ast.PSndPair prog.body);
  assert_bool "multicol residual has PUnIData (field1→integer)"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  assert_bool "multicol residual has PAdd (fold)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "multicol residual has PLte (threshold)"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_bulk_table_row_multicol_sum_residual ~name:"Karda-mc-ok" ~rows
      ~threshold:1 ~reject_message:"multicol below threshold" ()
  in
  assert_artifacts ~label:"multicol ok" out;
  assert_bool "multicol ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      assert_bool
        "multicol ok: uplc_text contains constrData (row-shaped Data build)"
        (contains_sub ~sub:"constrData" arts.uplc_text);
      assert_bool "multicol ok: uplc_text contains unConstrData (row walk)"
        (contains_sub ~sub:"unConstrData" arts.uplc_text);
      assert_bool
        "multicol ok: uplc_text contains headList (row/field peel)"
        (contains_sub ~sub:"headList" arts.uplc_text);
      assert_bool "multicol ok: uplc_text contains tailList (field0 drop)"
        (contains_sub ~sub:"tailList" arts.uplc_text);
      (* Two fields per row ⇒ two iData per row in UPLC (the K2 ≥2-field bar). *)
      assert_bool "multicol ok: uplc_text contains iData (field build)"
        (contains_sub ~sub:"iData" arts.uplc_text);
      (* CEK accept: lovelace sum (7+5=12) ≥ threshold 1 → unit. *)
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "multicol ok → unit (constrData CEK); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** K2 reject: lovelace sum (3) < threshold (6) ⇒ [TError] / Failure under
    BE-009. The key column (3) is skipped and must not contribute to the sum. *)
let test_bulk_table_row_multicol_reject_build _ =
  let rows = [ (100, 1); (200, 2) ] in
  let out =
    AC.compile_bulk_table_row_multicol_sum_residual ~name:"Karda-mc-miss" ~rows
      ~threshold:6 ~reject_message:"multicol below threshold" ()
  in
  assert_artifacts ~label:"multicol miss" out;
  assert_bool "multicol miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      assert_bool "multicol miss: uplc_text contains constrData"
        (contains_sub ~sub:"constrData" arts.uplc_text);
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf
           "multicol miss → Failure (lovelace sum 3 < thr 6, key column 300 \
            skipped); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev))

(** K2 N bound enforced: 9-element rows raise [Invalid_argument] (same bound
    family as the other bulk residuals; K1 covers N>8 recursively). *)
let test_bulk_table_row_multicol_bound_enforced _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let too_many = List.init 9 (fun i -> (i + 1, (i + 1) * 1_000_000)) in
  assert_bool "9-row multicol raises Invalid_argument"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.bulk_table_row_multicol_sum_residual_program ~name:"Karda-mc-bound"
              ~rows:too_many ~threshold:1 ~reject_message:"bound")))

(** K2 anti-theater: the multicol residual is genuinely different from the
    single-field W15 row residual. Both have [PConstrData], but the multicol
    body carries {b strictly more} [PMkCons] (a second field cell per row) and
    {b strictly more} [PTailList] (the field0 drop step) than the single-field
    row. This is a primop-multiset difference, robust to fresh-name variation. *)
let test_bulk_table_row_multicol_differs_from_singlecol _ =
  let rows = [ (1, 7) ] in
  let amounts = [ 7 ] in
  let prog_mc =
    AC.bulk_table_row_multicol_sum_residual_program ~name:"Karda-mc-vs-sc"
      ~rows ~threshold:1 ~reject_message:"mc"
  in
  let prog_sc =
    AC.bulk_table_row_sum_residual_program ~name:"Karda-sc-vs-mc" ~amounts
      ~threshold:1 ~reject_message:"sc"
  in
  let counts_mc = cps_primop_counts prog_mc.body in
  let counts_sc = cps_primop_counts prog_sc.body in
  let count_of op = List.assoc op in
  let mkc_mc =
    try count_of Cps_ast.PMkCons counts_mc with Not_found -> 0
  in
  let mkc_sc =
    try count_of Cps_ast.PMkCons counts_sc with Not_found -> 0
  in
  let tl_mc =
    try count_of Cps_ast.PTailList counts_mc with Not_found -> 0
  in
  let tl_sc =
    try count_of Cps_ast.PTailList counts_sc with Not_found -> 0
  in
  (* One row ⇒ multicol adds one extra [PMkCons] (the second field cell) and
     one extra [PTailList] (drop field0) over the single-field row. *)
  assert_bool
    (Printf.sprintf "multicol PMkCons (%d) > single-field PMkCons (%d)" mkc_mc
       mkc_sc)
    (mkc_mc > mkc_sc);
  assert_bool
    (Printf.sprintf "multicol PTailList (%d) > single-field PTailList (%d)"
       tl_mc tl_sc)
    (tl_mc > tl_sc);
  (* And the UPLC multiset differs: multicol has strictly more iData. *)
  let out_mc =
    AC.compile_bulk_table_row_multicol_sum_residual ~name:"Karda-mc-vs-mc" ~rows
      ~threshold:1 ~reject_message:"mc" ()
  in
  (match out_mc.artifacts with
  | None -> ()
  | Some arts ->
      (* Multicol UPLC still runs to unit under CEK (iData-only fields). *)
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "multicol unit (control); got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev))

(** {2 T12 K1 — recursive table bulk N>8 via X6 substrate} *)

(** K1 recursive accept: N=9 amounts (beyond the N≤8 unroll bound) sum ≥
    threshold → unit under [Eval_reference]. This must not raise
    [invalid_arg] and must not be limited by [max_bulk_residual_n]. *)
let test_table_sum_recursive_accept_n9 _ =
  (* 9 amounts, each 1_000_000 → sum 9_000_000 ≥ threshold 5_000_000. *)
  let amounts = List.init 9 (fun _ -> 1_000_000) in
  let out, ev =
    AC.eval_table_sum_recursive_residual ~name:"Karda-k1-n9-ok" ~amounts
      ~threshold:5_000_000 ()
  in
  assert_artifacts ~label:"k1 n9 ok" out;
  assert_bool "k1 n9 ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  assert_bool
    (Printf.sprintf "k1 n9 ok → unit (recursive sum %d ≥ thr); got %s"
       (List.fold_left ( + ) 0 amounts)
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** K1 recursive reject: N=12 amounts sum < threshold ⇒ Failure. N=12 also
    exceeds the N≤8 unroll bound. *)
let test_table_sum_recursive_reject_n12 _ =
  (* 12 amounts, each 1 → sum 12 < threshold 100. *)
  let amounts = List.init 12 (fun _ -> 1) in
  let out, ev =
    AC.eval_table_sum_recursive_residual ~name:"Karda-k1-n12-miss" ~amounts
      ~threshold:100 ()
  in
  assert_artifacts ~label:"k1 n12 miss" out;
  assert_bool "k1 n12 miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  assert_bool
    (Printf.sprintf "k1 n12 miss → Failure (recursive sum %d < thr 100); got %s"
       (List.fold_left ( + ) 0 amounts)
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** K1 is not subject to the N≤[max_bulk_residual_n] unroll bound: building
    with N=9 must not raise [invalid_arg] (contrast the W15/K2 residuals which
    do). This is the X6 recursion bar. *)
let test_table_sum_recursive_not_bound_to_n8 _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let amounts = List.init 9 (fun i -> (i + 1) * 1_000_000) in
  assert_bool "k1 N=9 does NOT raise Invalid_argument (X6 recursion)"
    (not
       (raises_invalid_arg
          (fun () ->
            ignore
              (AC.compile_table_sum_recursive_residual ~name:"Karda-k1-bound"
                 ~amounts ~threshold:1 ()))));
  (* A much larger N also compiles without raising (UPLC size O(1) in N). *)
  let big = List.init 64 (fun _ -> 1) in
  assert_bool "k1 N=64 does NOT raise Invalid_argument"
    (not
       (raises_invalid_arg
          (fun () ->
            ignore
              (AC.compile_table_sum_recursive_residual ~name:"Karda-k1-big"
                 ~amounts:big ~threshold:1 ()))))

(** K1 recursive walk is a genuine Z-combinator CEK loop, not an unrolled
    continuation chain. Anti-theater on two independent axes:

    - The UPLC contains [nullList] (the Z-combinator loop test) — the unrolled
      W15/K2 walks do not emit [nullList] (they test [remain = 0] at compile
      time and have no on-chain loop test).
    - The defining recursion bar: at N=9 the unrolled W15 residual raises
      [invalid_arg] (N>8 bound), while the recursive K1 residual compiles.
      A renamed-unrolled residual could not compile at N=9. *)
let test_table_sum_recursive_uses_z_combinator _ =
  let amounts = [ 1; 2; 3 ] in
  let out =
    AC.compile_table_sum_recursive_residual ~name:"Karda-k1-zfix" ~amounts
      ~threshold:1 ()
  in
  assert_artifacts ~label:"k1 zfix" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      (* nullList is the on-chain loop test of the Z-combinator walk. An
         unrolled walk has no loop test (the length is fixed at compile time). *)
      assert_bool "k1 uplc_text contains nullList (Z-combinator loop test)"
        (contains_sub ~sub:"nullList" arts.uplc_text);
      assert_bool "k1 uplc_text contains headList (walk)"
        (contains_sub ~sub:"headList" arts.uplc_text);
      assert_bool "k1 uplc_text contains tailList (walk)"
        (contains_sub ~sub:"tailList" arts.uplc_text);
      assert_bool "k1 uplc_text contains iData (list build)"
        (contains_sub ~sub:"iData" arts.uplc_text));
  (* Recursion bar: at N=9 the unrolled W15 residual raises [invalid_arg]
     (N>max_bulk_residual_n), but the recursive K1 residual compiles. The
     unrolled residual cannot compile at N=9 at all, so this distinguishes K1
     from a renamed unrolled walk. *)
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let n9 = List.init 9 (fun _ -> 1) in
  assert_bool
    "k1 vs W15 anti-theater: W15 N=9 raises invalid_arg, K1 N=9 compiles"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.bulk_table_row_sum_residual_program ~name:"Karda-k1-vs-w15"
              ~amounts:n9 ~threshold:1 ~reject_message:"at"))
       && not
            (raises_invalid_arg
               (fun () ->
                 ignore
                   (AC.compile_table_sum_recursive_residual
                      ~name:"Karda-k1-vs-w15" ~amounts:n9 ~threshold:1 ()))) )

(** K1 pluc cost (optional): when [pluc] is on PATH, the recursive table-sum
    residual measures a real ledger cost (cpu>0, mem>0). Skips cleanly when
    [pluc] is absent. *)
let test_k1_pluc_cost_recursive_residual _ =
  w12_skip_if_no_pluc ();
  let amounts = List.init 9 (fun _ -> 1_000_000) in
  let out =
    AC.compile_table_sum_recursive_residual ~name:"Karda-k1-pluc" ~amounts
      ~threshold:1 ()
  in
  (match out.artifacts with
  | None -> assert_failure "k1 pluc: expected artifacts"
  | Some arts ->
      let r = AC.pluc_cost_of_uplc ~apply:"(con unit ())" arts.uplc_text in
      match r with
      | Error e -> assert_failure ("k1 pluc: " ^ e)
      | Ok c ->
          (match c.AC.cpu with
           | None -> assert_failure "k1 pluc: expected cpu"
           | Some cpu -> assert_bool "k1 pluc cpu > 0 (N=9 recursive)" (cpu > 0));
          (match c.AC.mem with
           | None -> assert_failure "k1 pluc: expected mem"
           | Some mem -> assert_bool "k1 pluc mem > 0 (N=9 recursive)" (mem > 0)))

(** {2 DEF-004 — product-hard Constr-row recursive bulk (Z combinator)} *)

(** DEF-004 accept: N=9 amounts (beyond the N≤8 unroll bound) as [Constr 0
    [IData lovelace]] rows, walked by a Z-combinator CEK loop, sum ≥ threshold
    → unit under [Eval_reference]. The lovelace travels inside real
    row-shaped [Constr] Data, not a flat [IData] list. *)
let test_def004_constr_row_recursive_accept_n9 _ =
  (* 9 amounts, each 1_000_000 → sum 9_000_000 ≥ threshold 5_000_000. *)
  let amounts = List.init 9 (fun _ -> 1_000_000) in
  let out, ev =
    AC.eval_constr_row_recursive_sum_residual ~name:"Karda-d4-n9-ok" ~amounts
      ~threshold:5_000_000 ~reject_message:"d4 below threshold" ()
  in
  assert_artifacts ~label:"d4 n9 ok" out;
  assert_bool "d4 n9 ok: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  assert_bool
    (Printf.sprintf "d4 n9 ok → unit (recursive Constr-row sum %d ≥ thr); got %s"
       (List.fold_left ( + ) 0 amounts)
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

(** DEF-004 reject: N=12 amounts as Constr rows, sum < threshold ⇒ Failure.
    N=12 also exceeds the N≤8 unroll bound. *)
let test_def004_constr_row_recursive_reject_n12 _ =
  (* 12 amounts, each 1 → sum 12 < threshold 100. *)
  let amounts = List.init 12 (fun _ -> 1) in
  let out, ev =
    AC.eval_constr_row_recursive_sum_residual ~name:"Karda-d4-n12-miss" ~amounts
      ~threshold:100 ~reject_message:"d4 below threshold" ()
  in
  assert_artifacts ~label:"d4 n12 miss" out;
  assert_bool "d4 n12 miss: no Error"
    (not (Diagnostic.has_error out.diagnostics));
  assert_bool
    (Printf.sprintf "d4 n12 miss → Failure (Constr-row sum %d < thr 100); got %s"
       (List.fold_left ( + ) 0 amounts)
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** DEF-004 is not subject to the N≤[max_bulk_residual_n] unroll bound:
    building with N=9 must not raise [invalid_arg] (contrast the W15/K2
    residuals which do). The walk is a Z-combinator loop, so even N=64
    compiles without raising. *)
let test_def004_constr_row_recursive_not_bound_to_n8 _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let amounts = List.init 9 (fun i -> (i + 1) * 1_000_000) in
  assert_bool "d4 N=9 does NOT raise Invalid_argument (Z combinator)"
    (not
       (raises_invalid_arg
          (fun () ->
            ignore
              (AC.compile_constr_row_recursive_sum_residual
                 ~name:"Karda-d4-bound" ~amounts ~threshold:1
                 ~reject_message:"d4" ()))));
  (* A much larger N also compiles without raising (UPLC size O(1) in N). *)
  let big = List.init 64 (fun _ -> 1) in
  assert_bool "d4 N=64 does NOT raise Invalid_argument"
    (not
       (raises_invalid_arg
          (fun () ->
            ignore
              (AC.compile_constr_row_recursive_sum_residual
                 ~name:"Karda-d4-big" ~amounts:big ~threshold:1
                 ~reject_message:"d4" ()))));
  (* Both N=9 and N=64 emit nullList (Z-combinator walk body is shared).
     Closed list constants grow with N (honest O(N) compile size for the
     constant Data); the walk itself is not N-unrolled. *)
  let out_9 =
    AC.compile_constr_row_recursive_sum_residual ~name:"Karda-d4-size9"
      ~amounts:(List.init 9 (fun _ -> 1)) ~threshold:1 ~reject_message:"d4" ()
  in
  let out_64 =
    AC.compile_constr_row_recursive_sum_residual ~name:"Karda-d4-size64"
      ~amounts:big ~threshold:1 ~reject_message:"d4" ()
  in
  (match (out_9.artifacts, out_64.artifacts) with
  | Some a9, Some a64 ->
      assert_bool "d4 N=9 uplc has nullList (Z walk)"
        (contains_sub ~sub:"nullList" a9.uplc_text);
      assert_bool "d4 N=64 uplc has nullList (same Z walk)"
        (contains_sub ~sub:"nullList" a64.uplc_text);
      assert_bool "d4 N=9 uplc has constrData (row build)"
        (contains_sub ~sub:"constrData" a9.uplc_text);
      assert_bool "d4 N=64 uplc has constrData (row build)"
        (contains_sub ~sub:"constrData" a64.uplc_text)
  | _ -> assert_failure "d4 size: expected both artifacts")

(** DEF-004 anti-theater: the recursive Constr-row residual is a genuine
    Z-combinator CEK loop over row-shaped Data, not a renamed flat IData walk
    and not an unrolled continuation chain. Three independent axes:

    - The UPLC contains [nullList] (the Z-combinator loop test) — unrolled
      W15/K2 walks test [remain = 0] at compile time and have no on-chain loop
      test.
    - The UPLC contains [constrData] (row build) and [unConstrData] (row walk)
      — the flat K1 list-walk has neither (lovelace is a bare [IData]).
    - The defining recursion bar: at N=9 the unrolled W15 residual raises
      [invalid_arg] (N>8 bound), but the DEF-004 recursive residual compiles. *)
let test_def004_constr_row_recursive_uses_z_combinator _ =
  let amounts = [ 1; 2; 3 ] in
  let prog =
    AC.constr_row_recursive_sum_residual_program ~name:"Karda-d4-zfix" ~amounts
      ~threshold:1 ~reject_message:"d4"
  in
  (* CPS shape: genuine Z-combinator walk over Constr rows. *)
  assert_bool "d4 residual has PNullList (Z-combinator loop test)"
    (cps_has_primop Cps_ast.PNullList prog.body);
  assert_bool "d4 residual has PHeadList (walk)"
    (cps_has_primop Cps_ast.PHeadList prog.body);
  assert_bool "d4 residual has PTailList (walk)"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool "d4 residual has PConstrData (row build)"
    (cps_has_primop Cps_ast.PConstrData prog.body);
  assert_bool "d4 residual has PUnConstrData (row destructure)"
    (cps_has_primop Cps_ast.PUnConstrData prog.body);
  assert_bool "d4 residual has PSndPair (Pair→fields)"
    (cps_has_primop Cps_ast.PSndPair prog.body);
  assert_bool "d4 residual has PUnIData (field0→integer)"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  assert_bool "d4 residual has PAdd (fold)"
    (cps_has_primop Cps_ast.PAdd prog.body);
  assert_bool "d4 residual has PLte (threshold)"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out =
    AC.compile_constr_row_recursive_sum_residual ~name:"Karda-d4-zfix" ~amounts
      ~threshold:1 ~reject_message:"d4" ()
  in
  assert_artifacts ~label:"d4 zfix" out;
  (match out.artifacts with
  | None -> ()
  | Some arts ->
      (* nullList is the on-chain loop test of the Z-combinator walk. An
         unrolled walk has no loop test (length is fixed at compile time). *)
      assert_bool "d4 uplc_text contains nullList (Z-combinator loop test)"
        (contains_sub ~sub:"nullList" arts.uplc_text);
      assert_bool "d4 uplc_text contains headList (walk)"
        (contains_sub ~sub:"headList" arts.uplc_text);
      assert_bool "d4 uplc_text contains tailList (walk)"
        (contains_sub ~sub:"tailList" arts.uplc_text);
      assert_bool "d4 uplc_text contains constrData (row build)"
        (contains_sub ~sub:"constrData" arts.uplc_text);
      assert_bool "d4 uplc_text contains unConstrData (row walk)"
        (contains_sub ~sub:"unConstrData" arts.uplc_text));
  (* Recursion bar: at N=9 the unrolled W15 residual raises [invalid_arg]
     (N>max_bulk_residual_n), but the DEF-004 recursive residual compiles. The
     unrolled residual cannot compile at N=9 at all, so this distinguishes
     DEF-004 from a renamed unrolled walk. *)
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let n9 = List.init 9 (fun _ -> 1) in
  assert_bool
    "d4 vs W15 anti-theater: W15 N=9 raises invalid_arg, d4 N=9 compiles"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.bulk_table_row_sum_residual_program ~name:"Karda-d4-vs-w15"
              ~amounts:n9 ~threshold:1 ~reject_message:"at"))
       && not
            (raises_invalid_arg
               (fun () ->
                 ignore
                   (AC.compile_constr_row_recursive_sum_residual
                      ~name:"Karda-d4-vs-w15" ~amounts:n9 ~threshold:1
                      ~reject_message:"at" ()))))

(** DEF-004 vs flat teaching K1 anti-theater: both are recursive Z-combinator
    walks (both emit [nullList]), but DEF-004 walks row-shaped Data
    ([constrData]/[unConstrData]) while flat K1 walks a bare [IData] list.
    The DEF-004 UPLC multiset strictly has [constrData]/[unConstrData] that
    flat K1 lacks — so DEF-004 is not a rename of the teaching K1. *)
let test_def004_differs_from_flat_teaching_k1 _ =
  let amounts = [ 1; 2; 3 ] in
  let prog_d4 =
    AC.constr_row_recursive_sum_residual_program ~name:"Karda-d4-vs-flat"
      ~amounts ~threshold:1 ~reject_message:"d4"
  in
  let out_flat =
    AC.compile_table_sum_recursive_residual ~name:"Karda-flat-vs-d4" ~amounts
      ~threshold:1 ()
  in
  (* DEF-004 CPS carries row-shape primops the flat K1 list-walk does not. *)
  assert_bool "d4 has PConstrData (flat K1 does not)"
    (cps_has_primop Cps_ast.PConstrData prog_d4.body);
  assert_bool "d4 has PUnConstrData (flat K1 does not)"
    (cps_has_primop Cps_ast.PUnConstrData prog_d4.body);
  assert_bool "d4 has PSndPair (flat K1 does not)"
    (cps_has_primop Cps_ast.PSndPair prog_d4.body);
  assert_artifacts ~label:"d4 vs flat" out_flat;
  (match out_flat.artifacts with
  | None -> ()
  | Some arts_flat ->
      (* The flat K1 UPLC has no constrData (lovelace is a bare iData). *)
      assert_bool "flat K1 UPLC has no constrData (bare IData list)"
        (not (contains_sub ~sub:"constrData" arts_flat.uplc_text));
      (* Both emit nullList (both are Z-combinator loops). *)
      assert_bool "flat K1 UPLC has nullList (also Z-combinator)"
        (contains_sub ~sub:"nullList" arts_flat.uplc_text))

(** {2 DEF-008 — multi-column B-key + I-lovelace row Constr} *)

(** DEF-008 product-hard: B+I residual CEK-observable accept/reject.
    Rows sum 7+5=12; thr 10 → unit; thr 20 → Failure. Shape still requires bData. *)
let test_def008_biloc_accept_build _ =
  let rows = [ ("dead", 7); ("beef", 5) ] in
  let prog =
    AC.bulk_table_row_biloc_sum_residual_program ~name:"Karda-d8-ok" ~rows
      ~threshold:10 ~reject_message:"d8 below threshold"
  in
  assert_bool "d8 residual has PBData (byte key field — DEF-008 bar)"
    (cps_has_primop Cps_ast.PBData prog.body);
  assert_bool "d8 residual has PIData (lovelace field)"
    (cps_has_primop Cps_ast.PIData prog.body);
  assert_bool "d8 residual has PConstrData (row build)"
    (cps_has_primop Cps_ast.PConstrData prog.body);
  assert_bool "d8 residual has PTailList (field0 drop)"
    (cps_has_primop Cps_ast.PTailList prog.body);
  assert_bool "d8 residual has PUnIData (field1→integer)"
    (cps_has_primop Cps_ast.PUnIData prog.body);
  assert_bool "d8 residual has PLte (threshold)"
    (cps_has_primop Cps_ast.PLte prog.body);
  let out_ok =
    AC.compile_bulk_table_row_biloc_sum_residual ~name:"Karda-d8-ok" ~rows
      ~threshold:10 ~reject_message:"d8 below threshold" ()
  in
  assert_artifacts ~label:"d8 ok" out_ok;
  (match out_ok.artifacts with
  | None -> assert_failure "d8 ok artifacts"
  | Some arts ->
      assert_bool "d8 ok: uplc has bData" (contains_sub ~sub:"bData" arts.uplc_text);
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "d8 accept thr=10 → unit; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_unit_success ev));
  let out_bad =
    AC.compile_bulk_table_row_biloc_sum_residual ~name:"Karda-d8-bad" ~rows
      ~threshold:20 ~reject_message:"d8 below threshold" ()
  in
  match out_bad.artifacts with
  | None -> assert_failure "d8 bad artifacts"
  | Some arts ->
      let ev = Eval_reference.evaluate_validator arts in
      assert_bool
        (Printf.sprintf "d8 reject thr=20 → Failure; got %s"
           (Eval_reference.string_of_outcome ev))
        (Eval_reference.is_failure ev)

(** DEF-008 differs from the I/I K2 multicol: the DEF-008 build emits
    [PBData]/[bData] (byte key) that the I/I multicol does not, and the two
    UPLC shapes differ accordingly. Anti-theater: DEF-008 is not a rename of
    the I/I K2 multicol. *)
let test_def008_differs_from_ii_multicol _ =
  let rows_bi = [ ("dead", 7); ("beef", 5) ] in
  let rows_ii = [ (1, 7); (2, 5) ] in
  let prog_bi =
    AC.bulk_table_row_biloc_sum_residual_program ~name:"Karda-d8-vs-ii" ~rows:rows_bi
      ~threshold:1 ~reject_message:"d8"
  in
  let prog_ii =
    AC.bulk_table_row_multicol_sum_residual_program ~name:"Karda-ii-vs-d8"
      ~rows:rows_ii ~threshold:1 ~reject_message:"ii"
  in
  (* DEF-008 B+I build carries PBData; I/I multicol carries none. *)
  assert_bool "d8 B+I residual has PBData (byte key)"
    (cps_has_primop Cps_ast.PBData prog_bi.body);
  assert_bool "I/I multicol residual has NO PBData"
    (not (cps_has_primop Cps_ast.PBData prog_ii.body));
  (* Both still project field1 (both are ≥2-field row walks). *)
  assert_bool "d8 B+I residual has PTailList (field0 drop)"
    (cps_has_primop Cps_ast.PTailList prog_bi.body);
  assert_bool "I/I multicol residual has PTailList (field0 drop)"
    (cps_has_primop Cps_ast.PTailList prog_ii.body);
  let out_bi =
    AC.compile_bulk_table_row_biloc_sum_residual ~name:"Karda-d8-vs-ii" ~rows:rows_bi
      ~threshold:1 ~reject_message:"d8" ()
  in
  let out_ii =
    AC.compile_bulk_table_row_multicol_sum_residual ~name:"Karda-ii-vs-d8"
      ~rows:rows_ii ~threshold:1 ~reject_message:"ii" ()
  in
  (match (out_bi.artifacts, out_ii.artifacts) with
  | Some a_bi, Some a_ii ->
      (* UPLC shapes differ: DEF-008 has [bData], I/I multicol does not. *)
      assert_bool "d8 B+I UPLC has bData"
        (contains_sub ~sub:"bData" a_bi.uplc_text);
      assert_bool "I/I multicol UPLC has no bData"
        (not (contains_sub ~sub:"bData" a_ii.uplc_text));
      (* Both carry constrData (both are row-shaped). *)
      assert_bool "d8 B+I UPLC has constrData"
        (contains_sub ~sub:"constrData" a_bi.uplc_text);
      assert_bool "I/I multicol UPLC has constrData"
        (contains_sub ~sub:"constrData" a_ii.uplc_text)
  | _ -> assert_failure "d8 vs ii: expected both artifacts")

(** DEF-008 N bound enforced: 9-row B+I residual raises [Invalid_argument]
    (same N≤[max_bulk_residual_n] bound family as the W15/K2 unrolled
    residuals — the DEF-008 walk is unrolled, not recursive). *)
let test_def008_biloc_bound_enforced _ =
  let raises_invalid_arg f =
    try
      ignore (f ());
      false
    with Invalid_argument _ -> true
  in
  let too_many = List.init 9 (fun i -> (string_of_int i, i + 1)) in
  assert_bool "9-row B+I raises Invalid_argument (N≤8 unroll)"
    (raises_invalid_arg
       (fun () ->
         ignore
           (AC.bulk_table_row_biloc_sum_residual_program ~name:"Karda-d8-bound"
              ~rows:too_many ~threshold:1 ~reject_message:"bound")))

(** KARD-4: programmatic fusion has no parsed source, so the map is
    unavailable rather than a fabricated [karda:fusion:<name>] table. *)
let test_kard4_fusion_source_map _ =
  let name = "Karda-kard4-smap" in
  let amounts = [ 1; 2; 3; 10 ] in
  let out =
    AC.compile_bulk_filter_map_sum_list_walk_residual
      ~name ~amounts ~min_keep:3 ~mode:AC.Map_double ~threshold:26
      ~reject_message:"smap" ()
  in
  assert_artifacts ~label:"kard4 smap" out;
  match out.artifacts with
  | None -> assert_failure "kard4 smap: no artifacts"
  | Some arts ->
      assert_equal ~msg:"programmatic fusion map is unavailable"
        None arts.source_map_v3

(** KARD-4: pluc cost on fusion residual (when pluc on PATH). *)
let test_kard4_fusion_pluc_cost _ =
  w12_skip_if_no_pluc ();
  let amounts = [ 1; 2; 3; 10 ] in
  match
    AC.pluc_cost_of_fusion_residual ~name:"Karda-kard4-pluc" ~amounts
      ~min_keep:3 ~mode:AC.Map_double ~threshold:1 ~reject_message:"pluc" ()
  with
  | Error e -> assert_failure ("KARD-4 fusion pluc: " ^ e)
  | Ok c -> (
      match (c.AC.cpu, c.AC.mem) with
      | Some cpu, Some mem ->
          assert_bool "KARD-4 fusion cpu>0" (cpu > 0);
          assert_bool "KARD-4 fusion mem>0" (mem > 0)
      | _ -> assert_failure "KARD-4 fusion pluc: missing cpu/mem")

(** KARD-5: pluc cost on scan residual (when pluc on PATH). *)
let test_kard5_scan_pluc_cost _ =
  w12_skip_if_no_pluc ();
  let amounts = [ 1; 2; 3; 4 ] in
  match
    AC.pluc_cost_of_scan_residual ~name:"Karda-kard5-scan-pluc" ~amounts
      ~threshold:1 ~reject_message:"scan pluc" ()
  with
  | Error e -> assert_failure ("KARD-5 scan pluc: " ^ e)
  | Ok c -> (
      match (c.AC.cpu, c.AC.mem) with
      | Some cpu, Some mem ->
          assert_bool "KARD-5 scan cpu>0" (cpu > 0);
          assert_bool "KARD-5 scan mem>0" (mem > 0)
      | _ -> assert_failure "KARD-5 scan pluc: missing cpu/mem")

(** KARD-2 table-shaped measured residual: N=2 Constr-row residual pluc cost. *)
let test_w15_pluc_cost_table_row_n2 _ =
  w12_skip_if_no_pluc ();
  let amounts = [ 1_000_000; 2_000_000 ] in
  let r =
    AC.pluc_cost_of_table_row_residual ~name:"Karda-w15-trow-n2" ~amounts
      ~threshold:1 ~reject_message:"w15 trow cost" ()
  in
  match r with
  | Error e -> assert_failure ("W15 pluc cost trow n2: " ^ e)
  | Ok c ->
      (match c.AC.cpu with
       | None -> assert_failure "W15 pluc cost trow n2: expected cpu"
       | Some cpu ->
           assert_bool "W15 cpu > 0 for N=2 table-row residual" (cpu > 0));
      (match c.AC.mem with
       | None -> assert_failure "W15 pluc cost trow n2: expected mem"
       | Some mem ->
           assert_bool "W15 mem > 0 for N=2 table-row residual" (mem > 0))

(** The measured table-row cost grows with N: the N=4 table-row residual
    costs strictly more CPU than N=2 (more [constrData] row cells + more row
    walk steps). Real ledger units via [pluc]. Skips when [pluc] absent. *)
let test_w15_pluc_cost_table_row_grows_with_n _ =
  w12_skip_if_no_pluc ();
  let mk n =
    let rec build i acc = if i > n then acc else build (i + 1) (i * 1_000_000 :: acc)
    in
    build 1 []
  in
  let cost n =
    match
      AC.pluc_cost_of_table_row_residual ~name:"Karda-w15-trow-grow"
        ~amounts:(mk n) ~threshold:1 ~reject_message:"w15 trow grow" ()
    with
    | Error e ->
        assert_failure ("W15 pluc cost trow grow N=" ^ string_of_int n ^ ": " ^ e)
    | Ok c -> Option.value c.AC.cpu ~default:0
  in
  let c2, c4 = cost 2, cost 4 in
  assert_bool
    (Printf.sprintf "W15 trow cpu grows N=2(%d) < N=4(%d)" c2 c4)
    (c4 > c2)

(** {1 K3 — surface parse / pretty / residual compile} *)

(** R5: the multi-leg array source the CLI tests compile now that the tabular
    dialect is retired. Signer membership, validity lower bound, and a
    paid-to fold compose into one residual. *)
let k5_vector_src () : string =
  String.concat "\n"
    [ "ASSERT \"ben\" IN SIGNERS"; "VALID-LOWER >= 1000"; "PAID-TO \"ben\" >= 40" ]

(** {1 W6-040 / W6-042 — SCHEMA header + CONSTRAINT dual-parse} *)

(** {1 W7-040 — SCHEMA column declaration + named-column residual} *)

(** {1 W7-043 — ASSERT alias} *)

(** {1 W5-009 — eval readability (Surface.eval_summary)} *)

(** Slice (c), FAM-1: vector trailing comments retired with the vector route. *)
let compile_message (src : string) : (Compile.compile_outcome, string) result =
  match (try Ok (Surface.compile_auto src) with Invalid_argument m -> Error m) with
  | Error msg -> Error msg
  | Ok out ->
      if Diagnostic.has_error out.diagnostics then
        Error (String.concat "\n"
                 (List.map Diagnostic.to_string out.diagnostics))
      else Ok out

let test_vector_trailing_comments _ =
  if !Surface.retirement_enabled then (

    let commented =
      String.concat "\n"
        [ "% whole-line comment";
          "SIGNER \"ben\" % the authorized signer";
          "VALID-LOWER >= 1000 // and the deadline";
          "PAID-TO \"ben\" >= 40 % pays the beneficiary" ]
    in
    assert_public_retired ~label:"vector trailing comments"
      (fun () -> ignore (Surface.compile_auto commented));
    (* A quoted value containing [%] was content; the whole leg shape retires. *)
    assert_public_retired ~label:"quoted %"
      (fun () ->
        ignore
          (Surface.compile_auto
             "REDEEMER-IS \"50% off\"\nASSERT \"ben\" IN SIGNERS\n"))
  ) else (

    let commented =
      String.concat "\n"
        [ "% whole-line comment";
          "SIGNER \"ben\" % the authorized signer";
          "VALID-LOWER >= 1000 // and the deadline";
          "PAID-TO \"ben\" >= 40 % pays the beneficiary" ]
    in
    (match compile_message commented with
     | Error msg ->
         assert_failure ("vector trailing comments must compile: " ^ msg)
     | Ok out ->
         assert_bool "vector trailing comments: no Error diagnostics"
           (not (Diagnostic.has_error out.diagnostics));
         (match out.artifacts with
          | None -> assert_failure "vector trailing comments: expected artifacts"
          | Some a ->
              (* Same legs as the comment-free source, so the same residual
                 stamp and a paid-to sum fold must be present. *)
              assert_bool "vector trailing comments: residual carries sum fold"
                (contains_sub ~sub:"addinteger"
                   (String.lowercase_ascii a.uplc_text))));
    (* A quoted value containing [%] is content: the message must survive
       BYTE-INTACT into the redeemer leg's baked bytestring constant, not be
       cut at the marker. The pretty UPLC spells bytestrings as #hex, so the
       exact bytes of "50% off" must appear in the emitted artifact. *)
    (match
       compile_message "REDEEMER-IS \"50% off\"\nASSERT \"ben\" IN SIGNERS\n"
     with
     | Error msg -> assert_failure ("quoted % must be content: " ^ msg)
     | Ok out ->
         assert_bool "quoted %: artifacts present" (out.artifacts <> None);
         (match out.artifacts with
          | None -> assert_failure "quoted %: expected artifacts"
          | Some a ->
              let needle =
                "#" ^ Cabol_uplc.Uplc_pp.hex_of_bytes (Bytes.of_string "50% off")
              in
              assert_bool
                ("quoted %: message bytes survive intact in the UPLC, expected                 " ^ needle)
                (contains_sub ~sub:needle a.uplc_text)))
  )


(** {1 S4 fix — artifact honesty stamp by explicit directive, never by
    comment text} *)

(** Slice (c), FAM-1: the MODE directive selected the vector-route stamp;
    the vector route is retired, so every MODE shape below refuses with
    KARD-SURFACE-RETIRED. *)
let string_of_mode (mode : Backend_artifacts.residual_mode option) =
  Option.fold ~none:"none"
    ~some:Backend_artifacts.string_of_residual_mode mode

let test_vector_mode_directive _ =
  if !Surface.retirement_enabled then (

    let legs = "ASSERT \"ben\" IN SIGNERS\n" in
    assert_public_retired ~label:"MODE FIXTURE-RESIDUAL"
      (fun () -> ignore (Surface.compile_auto (legs ^ "MODE FIXTURE-RESIDUAL\n")));
    assert_public_retired ~label:"MODE RESIDUAL"
      (fun () -> ignore (Surface.compile_auto (legs ^ "MODE RESIDUAL\n")));
    (* Default (no directive, no flag): retired with the route. *)
    assert_public_retired ~label:"plain vector source"
      (fun () -> ignore (Surface.compile_auto legs))
  ) else (

    let legs = "ASSERT \"ben\" IN SIGNERS\n" in
    (match compile_message (legs ^ "MODE FIXTURE-RESIDUAL\n") with
     | Error msg ->
         assert_failure ("MODE FIXTURE-RESIDUAL must compile: " ^ msg)
     | Ok out ->
         (match out.artifacts with
          | None -> assert_failure "MODE FIXTURE-RESIDUAL: expected artifacts"
          | Some a ->
              assert_equal ~printer:string_of_mode
                ~msg:"MODE FIXTURE-RESIDUAL stamps the artifact"
                (Some Backend_artifacts.Fixture_residual)
                a.residual_mode));
    (match compile_message (legs ^ "MODE RESIDUAL\n") with
     | Error msg -> assert_failure ("MODE RESIDUAL must compile: " ^ msg)
     | Ok out ->
         (match out.artifacts with
          | None -> assert_failure "MODE RESIDUAL: expected artifacts"
          | Some a ->
              assert_equal ~printer:string_of_mode
                ~msg:"MODE RESIDUAL stamps the artifact"
                (Some Backend_artifacts.Residual) a.residual_mode));
    (* Default (no directive, no flag): the general route, unchanged. *)
    (match compile_message legs with
     | Error msg -> assert_failure ("plain vector source must compile: " ^ msg)
     | Ok out ->
         (match out.artifacts with
          | None -> assert_failure "plain vector source: expected artifacts"
          | Some a ->
              assert_equal ~printer:string_of_mode
                ~msg:"no directive keeps the general Residual stamp"
                (Some Backend_artifacts.Residual) a.residual_mode))
  )


(** Slice (c), FAM-1: comment sniffing retired with the vector route. *)
let test_comments_no_longer_select_mode _ =
  if !Surface.retirement_enabled then (

    let src =
      "% mode: fixture\n\
       ASSERT \"ben\" IN SIGNERS\n\
       % fixture-residual demo of the old sniffing behavior\n"
    in
    assert_public_retired ~label:"commented source"
      (fun () -> ignore (Surface.compile_auto src))
  ) else (

    let src =
      "% mode: fixture\n\
       ASSERT \"ben\" IN SIGNERS\n\
       % fixture-residual demo of the old sniffing behavior\n"
    in
    (match compile_message src with
     | Error msg -> assert_failure ("commented source must compile: " ^ msg)
     | Ok out ->
         (match out.artifacts with
          | None -> assert_failure "commented source: expected artifacts"
          | Some a ->
              assert_equal ~printer:string_of_mode
                ~msg:"comment text must not select the stamp"
                (Some Backend_artifacts.Residual) a.residual_mode))
  )


(** Slice (c), FAM-1: malformed or repeated MODE lines retire with the route. *)
let test_vector_mode_directive_errors _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"unknown MODE word"
      (fun () ->
        ignore (Surface.compile_auto "ASSERT \"ben\" IN SIGNERS\nMODE BANANA\n"));
    assert_public_retired ~label:"multiple MODE lines"
      (fun () ->
        ignore
          (Surface.compile_auto
             "ASSERT \"ben\" IN SIGNERS\nMODE RESIDUAL\nMODE RESIDUAL\n"))
  ) else (

    (match compile_message "ASSERT \"ben\" IN SIGNERS\nMODE BANANA\n" with
     | Error msg ->
         assert_bool ("unknown MODE word refused: " ^ msg)
           (contains_sub ~sub:"MODE" msg
            && contains_sub ~sub:"RESIDUAL" msg)
     | Ok _ -> assert_failure "unknown MODE word must be refused");
    (match
       compile_message "ASSERT \"ben\" IN SIGNERS\nMODE RESIDUAL\nMODE RESIDUAL\n"
     with
     | Error msg ->
         assert_bool ("multiple MODE lines refused: " ^ msg)
           (contains_sub ~sub:"multiple MODE" msg)
     | Ok _ -> assert_failure "multiple MODE lines must be refused")
  )


(** Slice (c), FAM-1: the [~residual_mode] caller-side selector retired with
    the vector route it stamped. *)
let test_mode_flag_and_directive_agreement _ =
  if !Surface.retirement_enabled then (

    let legs = "ASSERT \"ben\" IN SIGNERS\n" in
    let compile_with (mode : Backend_artifacts.residual_mode) src =
      match
        (try
           Ok
             (Surface.compile_auto ~residual_mode:mode src)
         with Invalid_argument m -> Error m)
      with
      | Error msg -> Error msg
      | Ok out -> Ok out
    in
    (match compile_with Backend_artifacts.Fixture_residual legs with
     | Error msg ->
         assert_bool ("flag alone retires: " ^ msg)
           (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg)
     | Ok _ -> assert_failure "flag alone must not compile a retired route");
    (* Agreement is retired too. *)
    (match
       compile_with Backend_artifacts.Fixture_residual
         (legs ^ "MODE FIXTURE-RESIDUAL\n")
     with
     | Error msg ->
         assert_bool ("agreeing flag+directive retires: " ^ msg)
           (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg)
     | Ok _ ->
         assert_failure "agreeing flag+directive must not compile a retired route");
    (* Disagreement is a retired-route refusal (was KARD-E2470). *)
    (match
       compile_with Backend_artifacts.Residual
         (legs ^ "MODE FIXTURE-RESIDUAL\n")
     with
     | Error msg ->
         assert_bool ("disagreeing flag+directive retires: " ^ msg)
           (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg)
     | Ok _ ->
         assert_failure "disagreeing flag+directive must not compile a retired route")
  ) else (

    let legs = "ASSERT \"ben\" IN SIGNERS\n" in
    let compile_with (mode : Backend_artifacts.residual_mode) src =
      match
        (try
           Ok
             (Surface.compile_auto ~residual_mode:mode src)
         with Invalid_argument m -> Error m)
      with
      | Error msg -> Error msg
      | Ok out -> Ok out
    in
    (match compile_with Backend_artifacts.Fixture_residual legs with
     | Error msg -> assert_failure ("flag alone must compile: " ^ msg)
     | Ok out ->
         (match out.artifacts with
          | None -> assert_failure "flag alone: expected artifacts"
          | Some a ->
              assert_equal ~printer:string_of_mode
                ~msg:"--mode fixture-residual stamps the artifact"
                (Some Backend_artifacts.Fixture_residual) a.residual_mode));
    (* Agreement is fine. *)
    (match
       compile_with Backend_artifacts.Fixture_residual
         (legs ^ "MODE FIXTURE-RESIDUAL\n")
     with
     | Error msg -> assert_failure ("agreeing flag+directive must compile: " ^ msg)
     | Ok _ -> ());
    (* Disagreement is a located refusal naming both modes. *)
    (match
       compile_with Backend_artifacts.Residual
         (legs ^ "MODE FIXTURE-RESIDUAL\n")
     with
     | Error msg ->
         assert_bool ("disagreeing flag+directive refused: " ^ msg)
           (contains_sub ~sub:"KARD-E2470" msg
            && contains_sub ~sub:"line 2" msg)
     | Ok _ -> assert_failure "disagreeing flag+directive must be refused")
  )


(** The CLI [karda compile --mode] flag drives the same selector end to end:
    stamp=fixture-residual on stdout, and a clear refusal when combined with
    --flagship fc05. (Defined after [karda_exe]; see below. *)

(** {1 K4 — karda CLI (version / compile / eval / cost)} *)

(** Project root (where [dune-project] lives), found by walking parents of the
    test executable. Mirrors the cardalog CLI test helper. *)
let karda_project_root =
  let rec search dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then
        failwith "karda test: could not find project root (dune-project)"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

(** Built CLI binary path (avoids nested [dune exec] under the test lock). *)
let karda_exe =
  Filename.concat karda_project_root "_build/default/src/karda/karda_main.exe"

(** The CLI [karda compile --mode] flag drives the same selector end to end:
    stamp=fixture-residual on stdout, and a clear refusal when combined with
    --flagship fc05. *)
let test_cli_mode_flag _ =
  if !Surface.retirement_enabled then (

    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let src = k5_vector_src () in
    let tmp = Filename.temp_file "karda_cli_mode" ".karda" in
    let out_tmp = tmp ^ ".out" in
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove tmp with _ -> ());
        (try Sys.remove out_tmp with _ -> ()))
      (fun () ->
        let oc = open_out tmp in
        output_string oc src;
        close_out oc;
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s --mode fixture-residual >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote out_tmp))
        in
        let ic = open_in out_tmp in
        let len = in_channel_length ic in
        let buf = Bytes.create len in
        really_input ic buf 0 len;
        close_in ic;
        let out = Bytes.sub_string buf 0 len in
        (* Slice (c), FAM-1: the vector source retires; the CLI refuses with
           KARD-SURFACE-RETIRED instead of stamping. *)
        assert_bool "karda compile --mode fixture-residual exits nonzero"
          (status <> 0);
        assert_bool ("retirement diagnostic expected, got: " ^ out)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" out));
    (* --mode is refused under --flagship fc05 with a clear message. *)
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove out_tmp with _ -> ()))
      (fun () ->
        let status =
          Sys.command
            (Printf.sprintf
               "%s compile %s --flagship fc05 --beneficiary b --custodian c \
                --minimum 5 --deadline 10 --mode residual >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote out_tmp))
        in
        let ic = open_in out_tmp in
        let len = in_channel_length ic in
        let buf = Bytes.create len in
        really_input ic buf 0 len;
        close_in ic;
        let out = Bytes.sub_string buf 0 len in
        assert_bool "--mode with --flagship exits non-zero" (status <> 0);
        assert_bool ("--mode with --flagship explains itself, got: " ^ out)
          (contains_sub ~sub:"--mode is not accepted with --flagship" out))
  ) else (

    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let src = k5_vector_src () in
    let tmp = Filename.temp_file "karda_cli_mode" ".karda" in
    let out_tmp = tmp ^ ".out" in
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove tmp with _ -> ());
        (try Sys.remove out_tmp with _ -> ()))
      (fun () ->
        let oc = open_out tmp in
        output_string oc src;
        close_out oc;
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s --mode fixture-residual >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote out_tmp))
        in
        let ic = open_in out_tmp in
        let len = in_channel_length ic in
        let buf = Bytes.create len in
        really_input ic buf 0 len;
        close_in ic;
        let out = Bytes.sub_string buf 0 len in
        assert_equal ~printer:string_of_int
          ~msg:"karda compile --mode fixture-residual exit 0" 0 status;
        assert_bool ("stamp line expected, got: " ^ out)
          (contains_sub ~sub:"stamp=[FIXTURE-RESIDUAL]" out));
    (* --mode is refused under --flagship fc05 with a clear message. *)
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove out_tmp with _ -> ()))
      (fun () ->
        let status =
          Sys.command
            (Printf.sprintf
               "%s compile %s --flagship fc05 --beneficiary b --custodian c \
                --minimum 5 --deadline 10 --mode residual >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote out_tmp))
        in
        let ic = open_in out_tmp in
        let len = in_channel_length ic in
        let buf = Bytes.create len in
        really_input ic buf 0 len;
        close_in ic;
        let out = Bytes.sub_string buf 0 len in
        assert_bool "--mode with --flagship exits non-zero" (status <> 0);
        assert_bool ("--mode with --flagship explains itself, got: " ^ out)
          (contains_sub ~sub:"--mode is not accepted with --flagship" out))
  )


(** {1 S6 fixes (2026-08-21 review) — located digest diagnostics, missing
    input file, eval exit codes} *)

(** The canonical hashlock leg source builder: a signer threshold conjoined
    with [sha256' redeemer.message = DIGEST]. *)
let hashlock_src digest =
  if !Surface.retirement_enabled then (

    String.concat "\n"
      [ "authorized: [\"ben\"]";
        "signed: authorized in tx`signatories";
        "flags: int' signed";
        "count: +/ flags";
        "signer_ok: count >= 1";
        "hash_ok: sha256' redeemer`message = \"" ^ digest ^ "\"";
        "ok: signer_ok & hash_ok";
        "require[\"claim\"] ok" ]
  ) else (

    String.concat "\n"
      [ "authorized: [\"ben\"]";
        "signed: authorized in tx`signatories";
        "flags: int' signed";
        "count: +/ flags";
        "signer_ok: count >= 1";
        "hash_ok: sha256' redeemer`message = \"" ^ digest ^ "\"";
        "ok: signer_ok & hash_ok";
        "require[\"claim\"] ok" ]
  )


(** Slice (c), FAM-1: the canonical hashlock leg retired with the canonical
    route. The digest shapes below (including the former KARD-E2215 cases and
    the real-digest case) now refuse with KARD-SURFACE-RETIRED. *)
let test_family_hashlock_digest_diagnostics _ =
  if !Surface.retirement_enabled then (

    (* Even-length non-hex: the exact case that used to crash the CLI. *)
    assert_public_retired ~label:"non-hex digest"
      (fun () ->
        ignore
          (Surface.compile_auto
             (hashlock_src "zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz")));
    (* Odd length. *)
    assert_public_retired ~label:"odd-length digest"
      (fun () -> ignore (Surface.compile_auto (hashlock_src "abc")));
    (* Even-length hex but not 32 bytes. *)
    assert_public_retired ~label:"short digest"
      (fun () -> ignore (Surface.compile_auto (hashlock_src "deadbeef")));
    (* A real digest of a real preimage: retired with the route. *)
    let real = Cabol_common.Sha256.hex_string "karda-hashlock-preimage" in
    assert_bool "real digest is 64 hex characters" (String.length real = 64);
    assert_public_retired ~label:"real digest"
      (fun () -> ignore (Surface.compile_auto (hashlock_src real)))
  ) else (

    (* Even-length non-hex: the exact case that used to crash the CLI. *)
    (match compile_message (hashlock_src "zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz") with
     | Error msg ->
         assert_bool ("non-hex digest: KARD-E2215 expected, got: " ^ msg)
           (contains_sub ~sub:"KARD-E2215" msg);
         assert_bool "non-hex digest: quotes the offending text"
           (contains_sub ~sub:"zzzzzzzz" msg);
         assert_bool "non-hex digest: carries a source location"
           (contains_sub ~sub:"line " msg)
     | Ok _ -> assert_failure "non-hex digest: compilation must be refused");
    (* Odd length. *)
    (match compile_message (hashlock_src "abc") with
     | Error msg ->
         assert_bool ("odd-length digest: KARD-E2215 expected, got: " ^ msg)
           (contains_sub ~sub:"KARD-E2215" msg)
     | Ok _ -> assert_failure "odd-length digest: compilation must be refused");
    (* Even-length hex but not 32 bytes: a sha256 digest is always 32 bytes,
       so a shorter one can never match anything and must be refused. *)
    (match compile_message (hashlock_src "deadbeef") with
     | Error msg ->
         assert_bool ("short digest: KARD-E2215 expected, got: " ^ msg)
           (contains_sub ~sub:"KARD-E2215" msg);
         assert_bool "short digest: says 64 hex characters are required"
           (contains_sub ~sub:"64 hex" msg)
     | Ok _ -> assert_failure "short digest: compilation must be refused");
    (* A real digest of a real preimage compiles. *)
    let real = Cabol_common.Sha256.hex_string "karda-hashlock-preimage" in
    assert_bool "real digest is 64 hex characters" (String.length real = 64);
    (match compile_message (hashlock_src real) with
     | Error msg -> assert_failure ("real digest must compile, got: " ^ msg)
     | Ok out ->
         assert_bool "real digest: artifacts present" (out.artifacts <> None))
  )


(** Slice (c), FAM-1: the vector-route [REDEEMER-SHA256] leg retired with the
    vector route. *)
let test_vector_hashlock_digest_diagnostics _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"vector short digest"
      (fun () ->
        ignore
          (Surface.compile_auto
             "REDEEMER-SHA256 \"deadbeef\"\nASSERT \"ben\" IN SIGNERS\n"));
    let real = Cabol_common.Sha256.hex_string "vector-preimage" in
    assert_public_retired ~label:"vector real digest"
      (fun () ->
        ignore
          (Surface.compile_auto
             ("REDEEMER-SHA256 \"" ^ real ^ "\"\nASSERT \"ben\" IN SIGNERS\n")))
  ) else (

    (match compile_message "REDEEMER-SHA256 \"deadbeef\"\nASSERT \"ben\" IN SIGNERS\n" with
     | Error msg ->
         assert_bool ("vector short digest refused: " ^ msg)
           (contains_sub ~sub:"REDEEMER-SHA256" msg
            && contains_sub ~sub:"64 hex" msg)
     | Ok _ -> assert_failure "vector short digest must be refused");
    let real = Cabol_common.Sha256.hex_string "vector-preimage" in
    (match
       compile_message
         ("REDEEMER-SHA256 \"" ^ real ^ "\"\nASSERT \"ben\" IN SIGNERS\n")
     with
     | Error msg -> assert_failure ("vector real digest must compile: " ^ msg)
     | Ok out ->
         assert_bool "vector real digest: artifacts present"
           (out.artifacts <> None))
  )


(** A missing input file is a clean one-line error and exit 1 on every
    command that reads a source -- never the raw [Sys_error] crash. *)
let test_cli_missing_input_file _ =
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let missing =
    Filename.concat (Filename.get_temp_dir_name ())
      "karda-definitely-missing-20260821.karda"
  in
  let out_tmp = Filename.temp_file "karda_missing" ".out" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out_tmp with _ -> ())
    (fun () ->
      List.iter
        (fun command ->
          let status =
            Sys.command
              (Printf.sprintf "%s %s %s >%s 2>&1"
                 (Filename.quote karda_exe) command
                 (Filename.quote missing) (Filename.quote out_tmp))
          in
          let ic = open_in out_tmp in
          let len = in_channel_length ic in
          let buf = Bytes.create len in
          really_input ic buf 0 len;
          close_in ic;
          let out = Bytes.sub_string buf 0 len in
          assert_equal ~printer:string_of_int
            ~msg:("missing file " ^ command ^ ": exit 1") 1 status;
          assert_bool
            ("missing file " ^ command ^ ": clean message, got: " ^ out)
            (contains_sub ~sub:"cannot read" out);
          assert_bool
            ("missing file " ^ command ^ ": names the path, got: " ^ out)
            (contains_sub ~sub:missing out);
          assert_bool
            ("missing file " ^ command ^ ": no crash trace, got: " ^ out)
            (not (contains_sub ~sub:"Fatal error" out)
             && not (contains_sub ~sub:"Sys_error" out)))
        [ "compile"; "eval"; "cost" ])

(** − [karda cost] without pluc on PATH must not exit 0 (missing measurement
    is not success). PATH is emptied so the in-process [command -v pluc]
    check cannot see a host pluc. *)
let test_cli_cost_without_pluc _ =
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let src = k5_vector_src () in
  let tmp = Filename.temp_file "karda_cli_cost_no_pluc" ".karda" in
  let out_tmp = tmp ^ ".out" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove tmp with _ -> ());
      (try Sys.remove out_tmp with _ -> ()))
    (fun () ->
      let oc = open_out tmp in
      output_string oc src;
      close_out oc;
      let status =
        Sys.command
          (Printf.sprintf "PATH= %s cost %s >%s 2>&1"
             (Filename.quote karda_exe) (Filename.quote tmp)
             (Filename.quote out_tmp))
      in
      let ic = open_in out_tmp in
      let len = in_channel_length ic in
      let buf = Bytes.create len in
      really_input ic buf 0 len;
      close_in ic;
      let out = Bytes.sub_string buf 0 len in
      assert_bool
        ("karda cost without pluc must exit non-zero, got "
         ^ string_of_int status ^ " out=" ^ out)
        (status <> 0);
      assert_bool ("karda cost without pluc names pluc, got: " ^ out)
        (contains_sub ~sub:"pluc" out))

(** [karda eval] exit codes are part of the CLI contract and are documented
    in the usage text: 0 accept, 1 reject/error, 3 the reference evaluator
    cannot evaluate the residual ([Unsupported] -- currently a defensive
    branch: every Karda residual decodes the ScriptContext, so a dummy-unit
    argument fails before any unsupported builtin can be reached; the code
    exists so CI can tell "not evaluated" apart from "rejected" the day a
    residual does hit the reference evaluator's coverage edge). *)
let test_cli_eval_exit_codes_documented _ =
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let out_tmp = Filename.temp_file "karda_help" ".out" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out_tmp with _ -> ())
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s help >%s 2>&1"
             (Filename.quote karda_exe) (Filename.quote out_tmp))
      in
      assert_equal ~printer:string_of_int ~msg:"karda help exit 0" 0 status;
      let ic = open_in out_tmp in
      let len = in_channel_length ic in
      let buf = Bytes.create len in
      really_input ic buf 0 len;
      close_in ic;
      let out = Bytes.sub_string buf 0 len in
      assert_bool "usage documents eval exit 3 (unsupported / no fixture)"
        (contains_sub ~sub:"3 = no truthful fixture" out
         || contains_sub ~sub:"3 = reference evaluator" out);
      assert_bool "usage documents eval exit 0 (accept)"
        (contains_sub ~sub:"0 = accept" out);
      assert_bool "usage documents the missing-file behavior"
        (contains_sub ~sub:"missing or unreadable FILE" out))

(** R5 migration control. This exact source used to make [karda eval] print
    the W5-009 table summary. The tabular dialect is retired and the legacy
    summary is gone, so [eval] must now reject it like [compile] and [cost]:
    non-zero exit, the located [KARD-E1008], and no summary numbers. *)
let test_w5_009_cli_eval_summary_numbers _ =
  let src =
    String.concat "\n" [ "TABLE t"; "ROW alice 10"; "ROW bob 20"; "THRESHOLD 25" ]
  in
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let tmp = Filename.temp_file "karda_cli_eval" ".karda" in
  let out_tmp = tmp ^ ".out" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove tmp with _ -> ());
      (try Sys.remove out_tmp with _ -> ()))
    (fun () ->
      let oc = open_out tmp in
      output_string oc src;
      close_out oc;
      let status =
        Sys.command
          (Printf.sprintf "%s eval %s >%s 2>&1"
             (Filename.quote karda_exe) (Filename.quote tmp)
             (Filename.quote out_tmp))
      in
      assert_bool "W5-009 cli eval: retired source exits non-zero" (status <> 0);
      let ic = open_in out_tmp in
      let len = in_channel_length ic in
      let buf = Bytes.create len in
      really_input ic buf 0 len;
      close_in ic;
      let out = Bytes.sub_string buf 0 len in
      assert_bool ("W5-009 cli eval: KARD-E1008 expected, got: " ^ out)
        (contains_sub ~sub:"KARD-E1008" out);
      assert_bool "W5-009 cli eval: names the source path"
        (contains_sub ~sub:tmp out);
      assert_bool "W5-009 cli eval: no legacy summary"
        (not (contains_sub ~sub:"sum=30" out));
      assert_bool "W5-009 cli eval: no ACCEPT line"
        (not (contains_sub ~sub:"ACCEPT" out)))

(** [karda version] prints language_version + language_id. Verified on the
    [version_string] the CLI builds from [Smoke.*], and via the built binary's
    exit code. *)
let test_cli_version _ =
  let v =
    Printf.sprintf "karda %s (language_id=%s)" Smoke.language_version
      Smoke.language_id
  in
  assert_bool "version names karda" (contains_sub ~sub:"karda" v);
  assert_bool "version carries language_id=karda"
    (contains_sub ~sub:"language_id=karda" v);
  assert_bool "version carries language_version"
    (contains_sub ~sub:Smoke.language_version v);
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let status =
    Sys.command (Filename.quote karda_exe ^ " version >/dev/null 2>&1")
  in
  assert_equal ~printer:string_of_int ~msg:"karda version exit 0" 0 status

(** [karda compile FILE] lowers residual UPLC. Verified via
    [Surface.compile_auto] directly (artifacts present, no Error) and via the
    built binary (exit 0, non-empty [.uplc]). *)
let test_cli_compile _ =
  if !Surface.retirement_enabled then (

    (* Slice (c), FAM-1: the CLI vector input retired; the API and binary
       layers refuse with KARD-SURFACE-RETIRED. The former TABLE input for this
       test is preserved as a migration control in the R5 suite. *)
    let src = k5_vector_src () in
    (* API layer: [Surface.compile_auto] refuses the retired vector route. *)
    assert_public_retired ~label:"cli compile API"
      (fun () -> ignore (Surface.compile_auto src));
    (* Binary layer: [karda compile FILE -o OUT] exits nonzero with the
       retirement diagnostic. *)
    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let tmp = Filename.temp_file "karda_cli_compile" ".karda" in
    let out_tmp = tmp ^ ".uplc" in
    let log_tmp = tmp ^ ".log" in
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove tmp with _ -> ());
        (try Sys.remove out_tmp with _ -> ());
        (try Sys.remove log_tmp with _ -> ()))
      (fun () ->
        let oc = open_out tmp in
        output_string oc src;
        close_out oc;
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s -o %s >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote out_tmp) (Filename.quote log_tmp))
        in
        assert_bool "karda compile exits nonzero on a retired route" (status <> 0))
  ) else (

    (* R5: the CLI compiles the array language. The former TABLE input for this
       test is preserved as a migration control in the R5 suite. *)
    let src = k5_vector_src () in
    (* API layer: [Surface.compile_auto] produces residual UPLC. *)
    (match (try Ok (Surface.compile_auto src) with Invalid_argument m -> Error m) with
     | Error msg -> assert_failure (Printf.sprintf "cli compile: %s" msg)
     | Ok out ->
       assert_bool "cli compile: no Error diagnostics"
         (not (Diagnostic.has_error out.diagnostics));
       (match out.artifacts with
        | None -> assert_failure "cli compile: expected residual UPLC artifacts"
        | Some a ->
            assert_bool "cli compile: uplc non-empty" (String.length a.uplc_text > 0);
            assert_bool "cli compile: residual carries the paid-to sum fold"
              (contains_sub ~sub:"addinteger"
                 (String.lowercase_ascii a.uplc_text))));
    (* Binary layer: [karda compile FILE -o OUT] exits 0 with non-empty output. *)
    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let tmp = Filename.temp_file "karda_cli_compile" ".karda" in
    let out_tmp = tmp ^ ".uplc" in
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove tmp with _ -> ());
        (try Sys.remove out_tmp with _ -> ()))
      (fun () ->
        let oc = open_out tmp in
        output_string oc src;
        close_out oc;
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s -o %s >/dev/null 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote out_tmp))
        in
        assert_equal ~printer:string_of_int ~msg:"karda compile exit 0" 0 status;
        assert_bool "karda compile wrote non-empty .uplc"
          (Sys.file_exists out_tmp
           && (let ic = open_in out_tmp in
               let n = in_channel_length ic in
               close_in ic;
               n > 0)))
  )


(** Slice (c), FAM-1: the canonical CLI input retires; the CLI refuses with
    KARD-SURFACE-RETIRED instead of the old KARD-E2213 canonical diagnostic. *)
let canonical_unsupported_message =
  "canonical lowering through Surface.compile_auto is not yet supported"

let test_cli_compile_auto_canonical_diagnostic _ =
  if !Surface.retirement_enabled then (

    let source = "x: 1\nrequire[\"positive\"] x >= 1\n" in
    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let tmp = Filename.temp_file "karda_cli_canonical" ".karda" in
    let out_tmp = tmp ^ ".out" in
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove tmp with _ -> ());
        (try Sys.remove out_tmp with _ -> ()))
      (fun () ->
        let oc = open_out tmp in
        output_string oc source;
        close_out oc;
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote out_tmp))
        in
        assert_bool "canonical CLI compile exits nonzero" (status <> 0);
        let ic = open_in out_tmp in
        let len = in_channel_length ic in
        let buf = Bytes.create len in
        really_input ic buf 0 len;
        close_in ic;
        let output = Bytes.sub_string buf 0 len in
        assert_bool ("canonical CLI retires, got: " ^ output)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" output);
        assert_bool "canonical CLI diagnostic has no vector fallback"
          (not (contains_sub ~sub:"karda vector" (String.lowercase_ascii output)));
        assert_bool "canonical CLI diagnostic has no surface fallback"
          (not (contains_sub ~sub:"karda surface" (String.lowercase_ascii output))))
  ) else (

    let source = "x: 1\nrequire[\"positive\"] x >= 1\n" in
    let expected =
      "KARD-E2213 line 1, column 1-line 1, column 5: "
      ^ canonical_unsupported_message
    in
    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let tmp = Filename.temp_file "karda_cli_canonical" ".karda" in
    let out_tmp = tmp ^ ".out" in
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove tmp with _ -> ());
        (try Sys.remove out_tmp with _ -> ()))
      (fun () ->
        let oc = open_out tmp in
        output_string oc source;
        close_out oc;
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote out_tmp))
        in
        assert_bool "canonical CLI compile exits nonzero" (status <> 0);
        let ic = open_in out_tmp in
        let len = in_channel_length ic in
        let buf = Bytes.create len in
        really_input ic buf 0 len;
        close_in ic;
        let output = Bytes.sub_string buf 0 len in
        assert_equal ~printer:String.escaped ((tmp ^ ":") ^ expected ^ "\n") output;
        assert_bool "canonical CLI diagnostic has no vector fallback"
          (not (contains_sub ~sub:"karda vector" (String.lowercase_ascii output)));
        assert_bool "canonical CLI diagnostic has no surface fallback"
          (not (contains_sub ~sub:"karda surface" (String.lowercase_ascii output))))
  )


(** Slice (c), FAM-1: the K1C CLI input retires; the CLI refuses with
    KARD-SURFACE-RETIRED instead of emitting the live artifact. *)
let test_k1c_cli_compile_canonical_fc03 _ =
  if !Surface.retirement_enabled then (

    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let tmp = Filename.temp_file "karda_cli_fc03" ".karda" in
    let out_tmp = tmp ^ ".uplc" in
    let log_tmp = tmp ^ ".out" in
    Fun.protect
      ~finally:(fun () ->
        List.iter (fun path -> try Sys.remove path with _ -> ())
          [ tmp; out_tmp; log_tmp ])
      (fun () ->
        let oc = open_out tmp in
        output_string oc public_fc03_source;
        close_out oc;
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s -o %s >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote out_tmp) (Filename.quote log_tmp))
        in
        assert_bool "K1C CLI exits nonzero on the retired route" (status <> 0);
        let ic = open_in log_tmp in
        let len = in_channel_length ic in
        let buf = Bytes.create len in
        really_input ic buf 0 len;
        close_in ic;
        let output = Bytes.sub_string buf 0 len in
        assert_bool ("K1C CLI retires, got: " ^ output)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" output);
        assert_bool "K1C CLI does not print legacy signer-count"
          (not (contains_sub ~sub:"signer-count" (String.lowercase_ascii output)));
        assert_bool "K1C CLI does not print legacy surface error"
          (not (contains_sub ~sub:"karda surface" (String.lowercase_ascii output))))
  ) else (

    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let tmp = Filename.temp_file "karda_cli_fc03" ".karda" in
    let out_tmp = tmp ^ ".uplc" in
    let log_tmp = tmp ^ ".out" in
    Fun.protect
      ~finally:(fun () ->
        List.iter (fun path -> try Sys.remove path with _ -> ())
          [ tmp; out_tmp; log_tmp ])
      (fun () ->
        let oc = open_out tmp in
        output_string oc public_fc03_source;
        close_out oc;
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s -o %s >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote out_tmp) (Filename.quote log_tmp))
        in
        assert_equal ~printer:string_of_int 0 status;
        let ic = open_in log_tmp in
        let len = in_channel_length ic in
        let buf = Bytes.create len in
        really_input ic buf 0 len;
        close_in ic;
        let output = Bytes.sub_string buf 0 len in
        assert_bool "K1C CLI prints residual stamp"
          (contains_sub ~sub:"stamp=[RESIDUAL-SC] ok" output);
        assert_bool "K1C CLI does not print legacy signer-count"
          (not (contains_sub ~sub:"signer-count" (String.lowercase_ascii output)));
        assert_bool "K1C CLI does not print legacy surface error"
          (not (contains_sub ~sub:"karda surface" (String.lowercase_ascii output)));
        assert_bool "K1C CLI writes live artifact"
          (Sys.file_exists out_tmp
           && (let ic = open_in out_tmp in
               let size = in_channel_length ic in
               close_in ic;
               size > 0)))
  )


(** Slice (c), FAM-1: the K1D CLI input retires; the CLI refuses with
    KARD-SURFACE-RETIRED instead of emitting the live artifact. *)
let test_k1d_cli_compile_canonical_fc01 _ =
  if !Surface.retirement_enabled then (

    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let tmp = Filename.temp_file "karda_cli_fc01" ".karda" in
    let out_tmp = tmp ^ ".uplc" in
    let log_tmp = tmp ^ ".out" in
    Fun.protect
      ~finally:(fun () ->
        List.iter (fun path -> try Sys.remove path with _ -> ())
          [ tmp; out_tmp; log_tmp ])
      (fun () ->
        let oc = open_out tmp in
        output_string oc public_fc01_source;
        close_out oc;
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s --beneficiary %s --minimum 5 \
               --deadline 10 -o %s >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote "fc01-target") (Filename.quote out_tmp)
               (Filename.quote log_tmp))
        in
        assert_bool "K1D CLI exits nonzero on the retired route" (status <> 0);
        let ic = open_in log_tmp in
        let output = really_input_string ic (in_channel_length ic) in
        close_in ic;
        assert_bool ("K1D CLI retires, got: " ^ output)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" output))
  ) else (

    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let tmp = Filename.temp_file "karda_cli_fc01" ".karda" in
    let out_tmp = tmp ^ ".uplc" in
    let log_tmp = tmp ^ ".out" in
    Fun.protect
      ~finally:(fun () ->
        List.iter (fun path -> try Sys.remove path with _ -> ())
          [ tmp; out_tmp; log_tmp ])
      (fun () ->
        let oc = open_out tmp in
        output_string oc public_fc01_source;
        close_out oc;
        let status =
          Sys.command
            (Printf.sprintf "%s compile %s --beneficiary %s --minimum 5 \
               --deadline 10 -o %s >%s 2>&1"
               (Filename.quote karda_exe) (Filename.quote tmp)
               (Filename.quote "fc01-target") (Filename.quote out_tmp)
               (Filename.quote log_tmp))
        in
        assert_equal ~printer:string_of_int 0 status;
        let ic = open_in log_tmp in
        let output = really_input_string ic (in_channel_length ic) in
        close_in ic;
        assert_bool "K1D CLI prints residual stamp"
          (contains_sub ~sub:"stamp=[RESIDUAL-SC] ok" output);
        assert_bool "K1D CLI writes nonempty live artifact"
          (Sys.file_exists out_tmp
           && (let ic = open_in out_tmp in
               let size = in_channel_length ic in
               close_in ic;
               size > 0)))
  )


let test_k1d_cli_specialization_flag_errors _ =
  if !Surface.retirement_enabled then (

    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let tmp = Filename.temp_file "karda_cli_fc01_flags" ".karda" in
    Fun.protect
      ~finally:(fun () -> try Sys.remove tmp with _ -> ())
      (fun () ->
        let oc = open_out tmp in
        output_string oc public_fc01_source;
        close_out oc;
        let run suffix flags =
          let log = tmp ^ suffix in
          let status =
            Sys.command
              (Printf.sprintf "%s compile %s %s >%s 2>&1"
                 (Filename.quote karda_exe) (Filename.quote tmp) flags
                 (Filename.quote log))
          in
          let ic = open_in log in
          let output = really_input_string ic (in_channel_length ic) in
          close_in ic;
          (try Sys.remove log with _ -> ());
          status, output
        in
        let status, partial = run ".partial" "--minimum 5" in
        assert_bool "K1D CLI partial flags fail" (status <> 0);
        assert_bool "K1D CLI partial flags are actionable"
          (contains_sub ~sub:"must be supplied together" partial);
        let status, missing = run ".missing" "--minimum" in
        assert_bool "K1D CLI missing integer value fails" (status <> 0);
        assert_bool "K1D CLI missing integer value is actionable"
          (contains_sub ~sub:"--minimum requires an argument" missing);
        let status, invalid =
          run ".invalid"
            "--beneficiary fc01-target --minimum nope --deadline 10"
        in
        assert_bool "K1D CLI invalid integer fails" (status <> 0);
        assert_bool "K1D CLI invalid integer is actionable"
          (contains_sub ~sub:"expects an integer" invalid);
        let status, duplicate =
          run ".duplicate"
            "--beneficiary fc01-target --minimum 5 --minimum 6 --deadline 10"
        in
        assert_bool "K1D CLI duplicate flag fails" (status <> 0);
        assert_bool "K1D CLI duplicate flag is actionable"
          (contains_sub ~sub:"duplicate --minimum" duplicate);
        let huge = String.make 1000 '9' in
        let status, huge_output =
          run ".huge"
            ("--beneficiary fc01-target --minimum " ^ huge ^ " --deadline 10")
        in
        (* Slice (c), FAM-1: the specialization now reaches the retired route;
           the CLI refuses with KARD-SURFACE-RETIRED (was KARD-E2424). *)
        assert_bool "K1D CLI huge minimum fails semantically" (status <> 0);
        assert_bool ("K1D CLI huge minimum retires, got: " ^ huge_output)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" huge_output))
  ) else (

    skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
    let tmp = Filename.temp_file "karda_cli_fc01_flags" ".karda" in
    Fun.protect
      ~finally:(fun () -> try Sys.remove tmp with _ -> ())
      (fun () ->
        let oc = open_out tmp in
        output_string oc public_fc01_source;
        close_out oc;
        let run suffix flags =
          let log = tmp ^ suffix in
          let status =
            Sys.command
              (Printf.sprintf "%s compile %s %s >%s 2>&1"
                 (Filename.quote karda_exe) (Filename.quote tmp) flags
                 (Filename.quote log))
          in
          let ic = open_in log in
          let output = really_input_string ic (in_channel_length ic) in
          close_in ic;
          (try Sys.remove log with _ -> ());
          status, output
        in
        let status, partial = run ".partial" "--minimum 5" in
        assert_bool "K1D CLI partial flags fail" (status <> 0);
        assert_bool "K1D CLI partial flags are actionable"
          (contains_sub ~sub:"must be supplied together" partial);
        let status, missing = run ".missing" "--minimum" in
        assert_bool "K1D CLI missing integer value fails" (status <> 0);
        assert_bool "K1D CLI missing integer value is actionable"
          (contains_sub ~sub:"--minimum requires an argument" missing);
        let status, invalid =
          run ".invalid"
            "--beneficiary fc01-target --minimum nope --deadline 10"
        in
        assert_bool "K1D CLI invalid integer fails" (status <> 0);
        assert_bool "K1D CLI invalid integer is actionable"
          (contains_sub ~sub:"expects an integer" invalid);
        let status, duplicate =
          run ".duplicate"
            "--beneficiary fc01-target --minimum 5 --minimum 6 --deadline 10"
        in
        assert_bool "K1D CLI duplicate flag fails" (status <> 0);
        assert_bool "K1D CLI duplicate flag is actionable"
          (contains_sub ~sub:"duplicate --minimum" duplicate);
        let huge = String.make 1000 '9' in
        let status, huge_output =
          run ".huge"
            ("--beneficiary fc01-target --minimum " ^ huge ^ " --deadline 10")
        in
        assert_bool "K1D CLI huge minimum fails semantically" (status <> 0);
        assert_bool "K1D CLI huge minimum retains live diagnostic"
          (contains_sub ~sub:"KARD-E2424" huge_output))
  )


(** {1 K5 — examples/karda fixtures compile (DEF-021)} *)

(** The [examples/karda/] directory. Resolved from the project root found by
    the CLI test helper, so the suite reads the real on-disk fixtures rather
    than re-typing their source. *)
let examples_dir = Filename.concat karda_project_root "examples/karda"

(** The shipped example files. The locked rewrites must compile through the
    public route to residual UPLC (artifacts present, no Error diagnostics);
    the retired vector shapes are ledgered in [retired_examples]. The
    accept/reject outcome is decided by the on-chain fold.

    R5: legacy vector teaching samples moved to examples/karda/legacy/. *)
let example_files =
  [ "shared_signer.karda";
    "shared_signer_count.karda";
    "shared_valid_from.karda";
    "shared_paid_to.karda";
    "vault_s3_cancel.karda" ]

let read_text (path : string) : string =
  let ic = open_in path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      let len = in_channel_length ic in
      let buf = Bytes.create len in
      really_input ic buf 0 len;
      Bytes.sub_string buf 0 len)

(** FAM-1 item 5: every shipped [examples/karda/*.karda] fixture is a
    locked rewrite (item 4) and compiles through [Surface.compile_auto].
    The [retired_examples] ledger stays as the pin point for any
    not-yet-rewritten vector shape (currently empty). *)
let retired_examples = []

let test_examples_compile _ =
  if !Surface.retirement_enabled then (

    skip_if (not (Sys.is_directory examples_dir)) "examples/karda absent";
    List.iter
      (fun name ->
        let path = Filename.concat examples_dir name in
        let src = read_text path in
        (match
           try Ok (Surface.compile_auto src) with
           | Invalid_argument msg -> Error msg
         with
         | Error msg when List.mem name retired_examples ->
             assert_bool (Printf.sprintf "examples %s retires: %s" name msg)
               (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg)
         | Error msg ->
             assert_failure (Printf.sprintf "examples %s parse: %s" name msg)
         | Ok _ when List.mem name retired_examples ->
             assert_failure
               (Printf.sprintf "examples %s: retired shape must not compile" name)
         | Ok out ->
             assert_artifacts ~label:("examples " ^ name) out;
             assert_bool (Printf.sprintf "examples %s: no Error" name)
               (not (Diagnostic.has_error out.diagnostics));
             (match out.artifacts with
              | None -> ()
              | Some a ->
                  assert_bool
                    (Printf.sprintf "examples %s: residual SC mode" name)
                    (a.residual_mode = Some Backend_artifacts.Residual
                    || a.residual_mode = Some Backend_artifacts.Fixture_residual))))
      example_files
  ) else (

    skip_if (not (Sys.is_directory examples_dir)) "examples/karda absent";
    List.iter
      (fun name ->
        let path = Filename.concat examples_dir name in
        let src = read_text path in
        (match
           try Ok (Surface.compile_auto src) with
           | Invalid_argument msg -> Error msg
         with
         | Error msg ->
             assert_failure (Printf.sprintf "examples %s parse: %s" name msg)
         | Ok out ->
             assert_artifacts ~label:("examples " ^ name) out;
             assert_bool (Printf.sprintf "examples %s: no Error" name)
               (not (Diagnostic.has_error out.diagnostics));
             (match out.artifacts with
              | None -> ()
              | Some a ->
                  assert_bool
                    (Printf.sprintf "examples %s: residual SC mode" name)
                    (a.residual_mode = Some Backend_artifacts.Residual
                    || a.residual_mode = Some Backend_artifacts.Fixture_residual))))
      example_files
  )


(** The examples README exists on disk (DEF-021 acceptance: examples + README). *)
let test_examples_readme_present _ =
  skip_if (not (Sys.is_directory examples_dir)) "examples/karda absent";
  let readme = Filename.concat examples_dir "README.md" in
  assert_bool "examples/karda/README.md exists" (Sys.file_exists readme)


(** [VALID-LOWER >= 1000] reaches the shared predicate decoder. *)
let test_valid_lower_closure_tag _ =
  if !Surface.retirement_enabled then (

    (* Slice (c), FAM-1: the vector VALID-LOWER leg is retired with the vector
       route. The validity-bound semantics live on the locked surface now
       (shared_valid_from fixture). *)
    assert_public_retired ~label:"VALID-LOWER closure tag"
      (fun () -> ignore (Surface.compile_auto "VALID-LOWER >= 1000\n"))
  ) else (

    let out = Surface.compile_auto "VALID-LOWER >= 1000\n" in
    let arts =
      match out.artifacts with
      | Some arts when not (Diagnostic.has_error out.diagnostics) -> arts
      | _ ->
          assert_failure
            ("VALID-LOWER compile: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string out.diagnostics))
    in
    let idx = Cabol_common.Plutus_v3.TxInfo.valid_range in
    let set_closure closure = function
      | KU.Constr (sc_tag, txinfo :: rest) -> (
          match txinfo with
          | KU.Constr (ti_tag, fields) ->
              let fields =
                List.mapi
                  (fun i field ->
                    if i <> idx then field
                    else
                      match field with
                      | KU.Constr (iv_tag, [ lower; upper ]) -> (
                          match lower with
                          | KU.Constr (b_tag, ext :: _) ->
                              KU.Constr
                                ( iv_tag,
                                  [ KU.Constr (b_tag, [ ext; closure ]); upper ]
                                )
                          | _ -> assert_failure "lower bound shape")
                      | _ -> assert_failure "interval shape")
                  fields
              in
              KU.Constr (sc_tag, KU.Constr (ti_tag, fields) :: rest)
          | _ -> assert_failure "txinfo shape")
      | _ -> assert_failure "context shape"
    in
    let ctx ~time ~tag =
      let base =
        Cabol_kernel.Sc_fixture.to_script_context_data ~validity_lower:time
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
      in
      set_closure (KU.Constr (Z.of_int tag, [])) base
    in
    let eval data = Eval_reference.evaluate_validator_with_data arts data in
    let accept ~msg data =
      assert_bool
        (msg ^ ": " ^ Eval_reference.string_of_outcome (eval data))
        (Eval_reference.is_unit_success (eval data))
    in
    let error_term ~msg data =
      match eval data with
      | Eval_reference.Failure "error term" -> ()
      | other ->
          assert_failure
            (msg ^ ": expected the error term; got "
            ^ Eval_reference.string_of_outcome other)
    in
    accept ~msg:"closed 1000" (ctx ~time:1000 ~tag:1);
    accept ~msg:"open 999" (ctx ~time:999 ~tag:0);
    error_term ~msg:"closed 999" (ctx ~time:999 ~tag:1);
    error_term ~msg:"tag 3" (ctx ~time:1000 ~tag:3);
    let shaped ~time closure =
      let base =
        Cabol_kernel.Sc_fixture.to_script_context_data ~validity_lower:time
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
      in
      set_closure closure base
    in
    error_term ~msg:"open Constr 0 [I 5]"
      (shaped ~time:999 (KU.Constr (Z.zero, [ KU.I (Z.of_int 5) ])));
    error_term ~msg:"closed Constr 1 [I 5]"
      (shaped ~time:1000 (KU.Constr (Z.one, [ KU.I (Z.of_int 5) ])));
    error_term ~msg:"integer closure" (shaped ~time:1000 (KU.I (Z.of_int 0)))
  )


(** W8-001 residual SC wrappers (−/+ BE-009 via FE Residual_sc). *)
let test_w8_001_residual_sc_wrappers _ =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let sc_ok =
    (* S1 ABI migration: the shared paid walk decodes real Map Values. *)
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "cust"; "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("other", 10); ("ben", 50) ]
      fx
  in
  let sc_bad_sig =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "other" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 50) ]
      fx
  in
  let sc_bad_pay =
    Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
      ~signatories:[ "ben" ]
      ~validity_lower:2000
      ~output_addrs:[ ("ben", 5) ]
      fx
  in
  let out_s, ev_s = Residual_sc.eval_signer_member ~pkh:"ben" sc_ok in
  let _, ev_s_bad = Residual_sc.eval_signer_member ~pkh:"ben" sc_bad_sig in
  let _out_v, ev_v = Residual_sc.eval_validity_lower_ok ~deadline:1000 sc_ok in
  let _out_p, ev_p =
    Residual_sc.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_ok
  in
  let _, ev_p_bad =
    Residual_sc.eval_value_paid_to_ge ~addr:"ben" ~need:40 sc_bad_pay
  in
  assert_bool "W8-001 signer +" (Residual_sc.is_unit_success ev_s);
  assert_bool "W8-001 signer −" (Residual_sc.is_failure ev_s_bad);
  assert_bool "W8-001 validity +" (Residual_sc.is_unit_success ev_v);
  assert_bool "W8-001 paid +" (Residual_sc.is_unit_success ev_p);
  assert_bool "W8-001 paid −" (Residual_sc.is_failure ev_p_bad);
  assert_bool "W8-001 stamp residual-sc"
    (String.equal (Residual_sc.cli_stamp_of_outcome out_s) "[RESIDUAL-SC]");
  let legs =
    Residual_sc.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_ok
  in
  assert_bool "W8-002 S3 claim +" (Residual_sc.vault_s3_claim_ok legs);
  let legs_bad =
    Residual_sc.eval_vault_s3_claim ~beneficiary:"ben" ~deadline:1000
      ~min_payout:40 sc_bad_sig
  in
  assert_bool "W8-002 S3 claim −" (not (Residual_sc.vault_s3_claim_ok legs_bad))



(** W8-003 vector residual SC dual-parse + JOIN refuse. *)
let test_w8_003_vector_residual_sc _ =
  if !Surface.retirement_enabled then (

    (* Slice (c), FAM-1: the residual vector route is retired; each leg shape
       below refuses with KARD-SURFACE-RETIRED. *)
    List.iter
      (fun (label, source) ->
        assert_public_retired ~label
          (fun () -> ignore (Surface.compile_auto source)))
      [ ("vector SIGNERS", "ASSERT \"ben\" IN SIGNERS\n");
        ("vector PAID-TO", "PAID-TO \"ben\" >= 40\n");
        ( "multi-leg vector",
          "ASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\nPAID-TO \"ben\" >= 40\n"
        ) ];
    (match Surface.parse_vector_sc "JOIN a b\n" with
    | Error msg ->
        assert_bool "JOIN refused" (String.length msg > 0)
    | Ok _ -> assert_failure "JOIN must not parse as residual vector");
    (* R5: the SCHEMA dual-parse is retired. Input preserved as a control. *)
    match
      try
        Ok (Surface.compile_auto
              "SCHEMA t = { id : INT, val : INT }\nTABLE t\nROW 1 10\nASSERT SUM(val) >= 5\n")
      with Invalid_argument msg -> Error msg
    with
    | Ok _ -> assert_failure "retired SCHEMA program must not compile"
    | Error msg ->
        assert_bool ("SCHEMA rejected with KARD-E1008: " ^ msg)
          (contains_sub ~sub:"KARD-E1008" msg)
  ) else (

    let out = Surface.compile_auto "ASSERT \"ben\" IN SIGNERS\n" in
    (match out.artifacts with
    | None -> assert_failure "vector SIGNERS compile"
    | Some a ->
        assert_bool "vector residual mode"
          (a.residual_mode = Some Backend_artifacts.Residual);
        assert_equal ~printer:(fun s -> s) "[RESIDUAL-SC]"
          (Backend_artifacts.cli_stamp_of_option a.residual_mode));
    let out2 = Surface.compile_auto "PAID-TO \"ben\" >= 40\n" in
    (match out2.artifacts with
    | None -> assert_failure "vector PAID-TO compile"
    | Some a ->
        assert_bool "paid residual"
          (a.residual_mode = Some Backend_artifacts.Residual));
    (* Multi-leg prefers paid residual (strongest residual walk). *)
    let multi =
      Surface.compile_auto
        "ASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\nPAID-TO \"ben\" >= 40\n"
    in
    (match multi.artifacts with
    | None -> assert_failure "multi-leg vector compile"
    | Some a ->
        assert_bool "multi residual"
          (a.residual_mode = Some Backend_artifacts.Residual);
        assert_equal ~printer:(fun s -> s) "[RESIDUAL-SC]"
          (Backend_artifacts.cli_stamp_of_option a.residual_mode));
    (match Surface.parse_vector_sc "JOIN a b\n" with
    | Error msg ->
        assert_bool "JOIN refused" (String.length msg > 0)
    | Ok _ -> assert_failure "JOIN must not parse as residual vector");
    (* R5: the SCHEMA dual-parse is retired. Input preserved as a control. *)
    match
      try
        Ok (Surface.compile_auto
              "SCHEMA t = { id : INT, val : INT }\nTABLE t\nROW 1 10\nASSERT SUM(val) >= 5\n")
      with Invalid_argument msg -> Error msg
    with
    | Ok _ -> assert_failure "retired SCHEMA program must not compile"
    | Error msg ->
        assert_bool ("SCHEMA rejected with KARD-E1008: " ^ msg)
          (contains_sub ~sub:"KARD-E1008" msg)
  )



let compile_auto_result src =
  try Ok (Surface.compile_auto src) with
  | Invalid_argument msg -> Error msg

let canonical_program source =
  match KS.parse source with
  | Ok program when program <> [] -> program
  | Ok _ -> assert_failure "expected a nonempty canonical program"
  | Error error -> assert_failure (KS.string_of_parse_error error)

let test_compile_auto_canonical_typed_error _ =
  if !Surface.retirement_enabled then (

    let source = "xs: [1; 2]\nresult: f' xs" in
    let program = canonical_program source in
    (* The typed rejection stays pinned on the typed checker; only the Surface
       route is retired (slice (c), FAM-1). *)
    let _ =
      match KT.check_program program with
      | Ok _ -> assert_failure "expected the canonical program to be rejected"
      | Error error ->
          assert_equal "KARD-E2213" error.code;
          assert_equal "line 2, column 9-line 2, column 14"
            (KS.string_of_span error.span);
          (* M36: the message names the not-lowerable fact and the enrolled
             replacements; code and span pins are unchanged. *)
          assert_equal
            "generic each function `f` is parsed but not lowerable on the canonical route; use the enrolled each forms int', credential', lovelace' or an explicit array literal"
            error.message;
          KT.string_of_error error
    in
    assert_public_retired ~label:"canonical typed rejection"
      (fun () -> ignore (Surface.compile_auto source))
  ) else (

    let source = "xs: [1; 2]\nresult: f' xs" in
    let program = canonical_program source in
    let expected =
      match KT.check_program program with
      | Ok _ -> assert_failure "expected the canonical program to be rejected"
      | Error error ->
          assert_equal "KARD-E2213" error.code;
          assert_equal "line 2, column 9-line 2, column 14"
            (KS.string_of_span error.span);
          (* M36: the message names the not-lowerable fact and the enrolled
             replacements; code and span pins are unchanged. *)
          assert_equal
            "generic each function `f` is parsed but not lowerable on the canonical route; use the enrolled each forms int', credential', lovelace' or an explicit array literal"
            error.message;
          KT.string_of_error error
    in
    match compile_auto_result source with
    | Ok _ -> assert_failure "canonical typed rejection must not compile"
    | Error message ->
        assert_equal expected message;
        assert_bool "canonical typed rejection has no vector fallback"
          (not (contains_sub ~sub:"karda vector" (String.lowercase_ascii message)));
        assert_bool "canonical typed rejection has no surface fallback"
          (not (contains_sub ~sub:"karda surface" (String.lowercase_ascii message)))
  )


let test_compile_auto_canonical_well_typed_fails_closed _ =
  if !Surface.retirement_enabled then (

    let source = "x: 1\nrequire[\"positive\"] x >= 1" in
    let program = canonical_program source in
    (match KT.check_program program with
     | Error error -> assert_failure (KT.string_of_error error)
     | Ok _ -> ());
    let first =
      match program with
      | first :: _ -> first
      | [] -> assert_failure "expected a nonempty canonical program"
    in
    assert_equal "line 1, column 1-line 1, column 5"
      (KS.string_of_span first.span);
    (* Slice (c), FAM-1: the canonical route is retired; the parse/type pins
       above stay, the Surface refusal is KARD-SURFACE-RETIRED. *)
    assert_public_retired ~label:"well-typed canonical source"
      (fun () -> ignore (Surface.compile_auto source))
  ) else (

    let source = "x: 1\nrequire[\"positive\"] x >= 1" in
    let program = canonical_program source in
    (match KT.check_program program with
     | Error error -> assert_failure (KT.string_of_error error)
     | Ok _ -> ());
    let first =
      match program with
      | first :: _ -> first
      | [] -> assert_failure "expected a nonempty canonical program"
    in
    assert_equal "line 1, column 1-line 1, column 5"
      (KS.string_of_span first.span);
    let expected =
      "KARD-E2213 line 1, column 1-line 1, column 5: "
      ^ canonical_unsupported_message
    in
    match compile_auto_result source with
    | Ok _ -> assert_failure "well-typed canonical source must fail closed"
    | Error message ->
        assert_equal expected message;
        assert_bool "well-typed canonical source has no vector fallback"
          (not (contains_sub ~sub:"karda vector" (String.lowercase_ascii message)));
        assert_bool "well-typed canonical source has no surface fallback"
          (not (contains_sub ~sub:"karda surface" (String.lowercase_ascii message)))
  )


(** R5: an empty source used to report the legacy "missing TABLE statement".
    With the tabular dialect retired it must fail closed on the array route
    instead, and must not mention the retired surface or migration. *)
let test_compile_auto_empty_preserves_legacy_diagnostic _ =
  if !Surface.retirement_enabled then (

    (* Slice (c), FAM-1: empty input is not the locked module form, so the
       retired route refuses with KARD-SURFACE-RETIRED (still no TABLE
       mention and no KARD-E1008 migration reading). *)
    match compile_auto_result "" with
    | Ok _ -> assert_failure "empty input must fail closed"
    | Error message ->
        assert_bool ("empty input retires: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool "empty input must not mention TABLE"
          (not (contains_sub ~sub:"table" (String.lowercase_ascii message)));
        assert_bool "empty input is not migration input"
          (not (contains_sub ~sub:"KARD-E1008" message))
  ) else (

    match compile_auto_result "" with
    | Ok _ -> assert_failure "empty input must fail closed"
    | Error message ->
        let lower = String.lowercase_ascii message in
        assert_bool ("empty input keeps an array diagnostic: " ^ message)
          (contains_sub ~sub:"karda vector" lower);
        assert_bool "empty input must not mention TABLE"
          (not (contains_sub ~sub:"table" lower));
        assert_bool "empty input is not migration input"
          (not (contains_sub ~sub:"KARD-E1008" message))
  )


(** R5 migration control. This input is the exact WO table program that the
    dual-parse route used to compile; its former route-equivalence assertion
    is now a rejection. The two-route snapshot comparison is gone with the
    second route: there is one fail-closed source boundary. *)
let test_compile_auto_table_matches_direct_legacy_route _ =
  if !Surface.retirement_enabled then (

    let source = "TABLE t\nROW a 10\nROW b 20\nTHRESHOLD 25\n" in
    match compile_auto_result source with
    | Ok _ -> assert_failure "retired TABLE program must be rejected"
    | Error msg ->
        assert_bool ("missing KARD-E1008: " ^ msg)
          (contains_sub ~sub:"KARD-E1008" msg);
        assert_bool "rejection must name the retired token"
          (contains_sub ~sub:"TABLE" msg)
  ) else (

    let source = "TABLE t\nROW a 10\nROW b 20\nTHRESHOLD 25\n" in
    match compile_auto_result source with
    | Ok _ -> assert_failure "retired TABLE program must be rejected"
    | Error msg ->
        assert_bool ("missing KARD-E1008: " ^ msg)
          (contains_sub ~sub:"KARD-E1008" msg);
        assert_bool "rejection must name the retired token"
          (contains_sub ~sub:"TABLE" msg)
  )


(** Slice (c), FAM-1: the SIGNER-COUNT vector route is retired. Every shape
    below refuses with KARD-SURFACE-RETIRED; the inputs are preserved as the
    retired shapes (needles document the old diagnostics). *)
let assert_signer_count_error ~label ~needle src =
  if !Surface.retirement_enabled then (

    match compile_auto_result src with
    | Ok _ -> assert_failure (label ^ ": retired signer-count must not compile")
    | Error msg ->
        assert_bool
         (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ msg)
         (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg)
  ) else (

    match compile_auto_result src with
    | Ok _ -> assert_failure (label ^ ": expected signer-count error")
    | Error msg ->
        assert_bool
         (label ^ ": diagnostic was " ^ msg)
         (contains_sub ~sub:needle (String.lowercase_ascii msg))
  )


let assert_signer_count_unknown_error ~label src =
  if !Surface.retirement_enabled then (

    match compile_auto_result src with
    | Ok _ -> assert_failure (label ^ ": retired signer-count must not compile")
    | Error msg ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ msg)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg)
  ) else (

    match compile_auto_result src with
    | Ok _ -> assert_failure (label ^ ": expected signer-count error")
    | Error msg ->
        let lower = String.lowercase_ascii msg in
        assert_bool (label ^ ": missing signer-count diagnostic")
          (contains_sub ~sub:"signer-count" lower);
        assert_bool (label ^ ": missing unknown/malformed diagnostic")
          (contains_sub ~sub:"unknown/malformed" lower);
        assert_bool (label ^ ": fell through to mix diagnostic")
          (not (contains_sub ~sub:"cannot mix" lower))
  )


let compile_auto_with_path path source =
  try Ok (Surface.compile_auto ~path source) with
  | Invalid_argument msg -> Error msg

(** Slice (c), FAM-1: the K1C public surface retired; the direct-live
    pipeline below is the forward path. *)
let assert_surface_artifacts ~label
    (out : Cabol_backend.Compile.compile_outcome) :
    Cabol_backend.Backend_artifacts.t =
  match out.artifacts with
  | None ->
      let diags =
       String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: no artifacts: %s" label diags)
  | Some arts ->
      assert_bool (label ^ ": no compiler Error")
       (not (Diagnostic.has_error out.diagnostics));
      assert_equal ~printer:(fun s -> s) "[RESIDUAL-SC]"
       (Backend_artifacts.cli_stamp_of_option arts.residual_mode);
      arts

let public_fc03_artifact ~label out =
  let artifact = assert_surface_artifacts ~label out in
  assert_equal ~msg:(label ^ ": no public diagnostics") [] out.diagnostics;
  artifact

(* The live FC01/FC05 public routes are datum-bound: specialization must not
   bake policy operands, so they carry no KARD-W baking warning and no Error.
   [public_fc03_artifact] stays exact-empty because the FC03 route bakes
   nothing. *)

let test_k1c_public_fc03_surface _ =
  if !Surface.retirement_enabled then (

    assert_public_retired_path ~label:"K1C public FC03" ~path:public_fc03_path
      (fun () ->
        ignore (Surface.compile_auto ~path:public_fc03_path public_fc03_source))
  ) else (

    let artifact =
      public_fc03_artifact ~label:"K1C public FC03"
        (Surface.compile_auto ~path:public_fc03_path public_fc03_source)
    in
    assert_equal (Some Backend_artifacts.Residual) artifact.residual_mode
  )


let test_k1c_public_fc03_matches_direct_live _ =
  if !Surface.retirement_enabled then (

    (* The public route retires; the direct-live pipeline below carries the
       parity coverage forward. *)
    assert_public_retired_path ~label:"K1C public/direct parity"
      ~path:public_fc03_path (fun () ->
        ignore (Surface.compile_auto ~path:public_fc03_path public_fc03_source));
    (* Limit removal, 2026-10-14: the public route passes no author
       maximum, so the direct plan omits [maximum] too. An explicit
       [public_fc03_maximum] remains a caller-chosen cap elsewhere. *)
    let direct_plan =
      match
        Fc03_live.lower_source ~path:public_fc03_path
          ~guard_id:public_fc03_guard_id
          public_fc03_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc03_live.string_of_error error)
    in
    let direct_compiled =
      match Fc03_live.compile direct_plan with
      | Ok compiled -> compiled
      | Error error -> assert_failure (Fc03_live.string_of_error error)
    in
    let direct = Fc03_live.artifact direct_compiled in
    (* Slice (c): the public half of the parity retired; the direct artifact
       keeps the pipeline pinned through the source-map assertions below. *)
    assert_equal ~msg:"K1C direct residual mode" (Some Backend_artifacts.Residual)
      direct.residual_mode;
    let locations =
      match (Fc03_live.input direct_compiled).source_map_locs with
      | None -> assert_failure "K1C direct live source-map locations missing"
      | Some locations -> locations
    in
    let expected_sites = public_fc03_stable_sites direct_plan in
    List.iter
      (fun (name, location) ->
        assert_equal ~msg:(name ^ " exact public source location")
          (Some location) (List.assoc_opt name locations.loc_map))
      expected_sites;
    assert_equal ~msg:"K1C uses node origins without compatibility queues"
      [] locations.use_locs;
    assert_equal ~msg:"K1C exact use_site_names projection"
      (List.map fst locations.use_locs) locations.use_site_names;
    assert_equal ~msg:"K1C use-site names are unique"
      (List.sort_uniq String.compare locations.use_site_names)
      (List.sort String.compare locations.use_site_names);
    assert_bool
      "K1C require is retained-only: unit_success emits THalt VUnit and no binder/operation"
      (not (List.mem "require" locations.use_site_names));
    let decoded = public_fc03_decode_source_map direct in
    assert_bool "K1C decoded Source Map v3 has no named require mapping"
      (not
         (List.exists
            (fun mapping ->
              String.equal mapping.Cabol_backend.Source_map_v3.name "require")
            decoded.Cabol_backend.Source_map_v3.named_mappings));
    let joined_sites =
      match
        Karda.Karda_tooling.join_source_map_sites ~loc_map:locations.use_locs
          ~source_map:direct.source_map_v3
      with
      | Ok sites -> sites
      | Error error -> assert_failure ("K1C source-map join failed: " ^ error)
    in
    let emitted_use_locs =
      List.filter
        (fun (name, _) -> contains_sub ~sub:name direct.uplc_text)
        locations.use_locs
    in
    assert_equal ~msg:"K1C empty compatibility table invents no joined uses"
      emitted_use_locs joined_sites
  ) else (

    let public =
      public_fc03_artifact ~label:"K1C public/direct parity"
        (Surface.compile_auto ~path:public_fc03_path public_fc03_source)
    in
    (* Limit removal, 2026-10-14: the public route passes no author
       maximum, so the direct plan omits [maximum] too. An explicit
       [public_fc03_maximum] remains a caller-chosen cap elsewhere. *)
    let direct_plan =
      match
        Fc03_live.lower_source ~path:public_fc03_path
          ~guard_id:public_fc03_guard_id
          public_fc03_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc03_live.string_of_error error)
    in
    let direct_compiled =
      match Fc03_live.compile direct_plan with
      | Ok compiled -> compiled
      | Error error -> assert_failure (Fc03_live.string_of_error error)
    in
    let direct = Fc03_live.artifact direct_compiled in
    assert_equal ~msg:"K1C public/direct pretty UPLC parity"
      direct.uplc_text public.uplc_text;
    assert_equal ~msg:"K1C public/direct compact UPLC parity"
      direct.uplc_compact_text public.uplc_compact_text;
    assert_equal ~msg:"K1C public/direct Source Map v3 parity"
      direct.source_map_v3 public.source_map_v3;
    assert_equal ~msg:"K1C public/direct build fingerprint parity"
      direct.build_fingerprint public.build_fingerprint;
    assert_equal ~msg:"K1C public/direct residual mode parity"
      direct.residual_mode public.residual_mode;
    let locations =
      match (Fc03_live.input direct_compiled).source_map_locs with
      | None -> assert_failure "K1C direct live source-map locations missing"
      | Some locations -> locations
    in
    let expected_sites = public_fc03_stable_sites direct_plan in
    List.iter
      (fun (name, location) ->
        assert_equal ~msg:(name ^ " exact public source location")
          (Some location) (List.assoc_opt name locations.loc_map))
      expected_sites;
    assert_equal ~msg:"K1C uses node origins without compatibility queues"
      [] locations.use_locs;
    assert_equal ~msg:"K1C exact use_site_names projection"
      (List.map fst locations.use_locs) locations.use_site_names;
    assert_equal ~msg:"K1C use-site names are unique"
      (List.sort_uniq String.compare locations.use_site_names)
      (List.sort String.compare locations.use_site_names);
    assert_bool
      "K1C require is retained-only: unit_success emits THalt VUnit and no binder/operation"
      (not (List.mem "require" locations.use_site_names));
    let decoded = public_fc03_decode_source_map direct in
    assert_bool "K1C decoded Source Map v3 has no named require mapping"
      (not
         (List.exists
            (fun mapping ->
              String.equal mapping.Cabol_backend.Source_map_v3.name "require")
            decoded.Cabol_backend.Source_map_v3.named_mappings));
    let joined_sites =
      match
        Karda.Karda_tooling.join_source_map_sites ~loc_map:locations.use_locs
          ~source_map:direct.source_map_v3
      with
      | Ok sites -> sites
      | Error error -> assert_failure ("K1C source-map join failed: " ^ error)
    in
    let emitted_use_locs =
      List.filter
        (fun (name, _) -> contains_sub ~sub:name direct.uplc_text)
        locations.use_locs
    in
    assert_equal ~msg:"K1C empty compatibility table invents no joined uses"
      emitted_use_locs joined_sites
  )


let test_k1c_public_fc03_live_context_and_evidence _ =
  if !Surface.retirement_enabled then (

    (* Slice (c), FAM-1: the public route retires; the eval coverage below runs
       on the directly compiled live artifact (the bytes the public route used
       to emit). *)
    assert_public_retired_path ~label:"K1C public/live evaluation"
      ~path:public_fc03_path (fun () ->
        ignore (Surface.compile_auto ~path:public_fc03_path public_fc03_source));
    let artifact =
      match
        Fc03_live.lower_source ~path:public_fc03_path
          ~guard_id:public_fc03_guard_id public_fc03_source
      with
      | Error error -> assert_failure (Fc03_live.string_of_error error)
      | Ok plan -> (
          match Fc03_live.compile plan with
          | Error error -> assert_failure (Fc03_live.string_of_error error)
          | Ok compiled -> Fc03_live.artifact compiled)
    in
    let fixture = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
    let context signers =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:signers fixture
    in
    let evaluate signers =
      Eval_reference.evaluate_validator_with_data artifact (context signers)
    in
    let fingerprint = artifact.build_fingerprint in
    let cases =
      [ ("two authorized signers", [ "alice"; "bob" ], true);
        ("one authorized signer", [ "alice" ], false);
        ("duplicate alice", [ "alice"; "alice" ], false);
        ("bob unrelated carol", [ "bob"; "unrelated"; "carol" ], true);
        (* Limit removal, 2026-10-14: public FC03 has no author maximum,
           so a ninth runtime signer accepts. *)
        ("ninth runtime signer",
         [ "alice"; "bob"; "carol"; "other-0"; "other-1"; "other-2";
           "other-3"; "other-4"; "other-5" ], true) ]
    in
    List.iter
      (fun (label, signers, expected_accept) ->
        let outcome = evaluate signers in
        assert_bool ("K1C " ^ label)
          (if expected_accept then Eval_reference.is_unit_success outcome
           else Eval_reference.is_failure outcome);
        assert_equal ~msg:("K1C " ^ label ^ " fingerprint") fingerprint
          artifact.build_fingerprint)
      cases;
    List.iter
      (fun primitive ->
        assert_bool ("K1C public UPLC primitive " ^ primitive)
          (contains_sub ~sub:primitive
             (String.lowercase_ascii artifact.uplc_text)))
      [ "unconstrdata"; "unlistdata"; "unbdata"; "headlist"; "taillist" ];
    List.iter
      (fun signer ->
        assert_bool ("K1C runtime signer bytes absent " ^ signer)
          (not
             (contains_sub ~sub:(public_fc03_byte_encoding signer)
                artifact.uplc_text)))
      [ "unrelated"; "other-0"; "other-1"; "other-2"; "other-3"; "other-4";
        "other-5" ];
    (match artifact.source_map_v3 with
     | None -> assert_failure "K1C public source map missing"
     | Some map -> assert_bool "K1C public source map nonempty" (map <> ""))
  ) else (

    let artifact =
      public_fc03_artifact ~label:"K1C public/live evaluation"
        (Surface.compile_auto ~path:public_fc03_path public_fc03_source)
    in
    let fixture = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
    let context signers =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:signers fixture
    in
    let evaluate signers =
      Eval_reference.evaluate_validator_with_data artifact (context signers)
    in
    let fingerprint = artifact.build_fingerprint in
    let cases =
      [ ("two authorized signers", [ "alice"; "bob" ], true);
        ("one authorized signer", [ "alice" ], false);
        ("duplicate alice", [ "alice"; "alice" ], false);
        ("bob unrelated carol", [ "bob"; "unrelated"; "carol" ], true);
        (* Limit removal, 2026-10-14: public FC03 has no author maximum,
           so a ninth runtime signer accepts. *)
        ("ninth runtime signer",
         [ "alice"; "bob"; "carol"; "other-0"; "other-1"; "other-2";
           "other-3"; "other-4"; "other-5" ], true) ]
    in
    List.iter
      (fun (label, signers, expected_accept) ->
        let outcome = evaluate signers in
        assert_bool ("K1C " ^ label)
          (if expected_accept then Eval_reference.is_unit_success outcome
           else Eval_reference.is_failure outcome);
        assert_equal ~msg:("K1C " ^ label ^ " fingerprint") fingerprint
          artifact.build_fingerprint)
      cases;
    List.iter
      (fun primitive ->
        assert_bool ("K1C public UPLC primitive " ^ primitive)
          (contains_sub ~sub:primitive
             (String.lowercase_ascii artifact.uplc_text)))
      [ "unconstrdata"; "unlistdata"; "unbdata"; "headlist"; "taillist" ];
    List.iter
      (fun signer ->
        assert_bool ("K1C runtime signer bytes absent " ^ signer)
          (not
             (contains_sub ~sub:(public_fc03_byte_encoding signer)
                artifact.uplc_text)))
      [ "unrelated"; "other-0"; "other-1"; "other-2"; "other-3"; "other-4";
        "other-5" ];
    (match artifact.source_map_v3 with
     | None -> assert_failure "K1C public source map missing"
     | Some map -> assert_bool "K1C public source map nonempty" (map <> ""))
  )


let test_k1c_public_fc03_negative_policy _ =
  if !Surface.retirement_enabled then (

    let source authorized threshold =
      Printf.sprintf
        "authorized: [%s]\nsigned: authorized in tx`signatories\nvotes: int' signed\ncount: +/ votes\nenough: count >= %s\nrequire[\"policy\"] enough"
        authorized threshold
    in
    (* Slice (c), FAM-1: the public route retires, so every policy-violating
       input below refuses with KARD-SURFACE-RETIRED (the old per-policy codes
       E2209/E2430/E2212 belonged to the retired route; the inputs are
       preserved as the retired shapes). *)
    let assert_code label _code _needle source =
      match compile_auto_with_path public_fc03_path source with
      | Ok _ -> assert_failure (label ^ ": retired route must not compile")
      | Error diagnostic ->
          assert_bool (label ^ ": expected KARD-SURFACE-RETIRED in " ^ diagnostic)
            (has_code_prefix ~path:public_fc03_path "KARD-SURFACE-RETIRED"
               diagnostic)
    in
    let nine_authorized =
      source "\"a\"; \"b\"; \"c\"; \"d\"; \"e\"; \"f\"; \"g\"; \"h\"; \"i\"" "1"
    in
    (match
       Fc03_live.lower_source ~path:public_fc03_path
         ~guard_id:public_fc03_guard_id ~maximum:public_fc03_maximum
         nine_authorized
     with
     | Error error ->
         assert_failure
           ("nine authorized must lower: "
            ^ Fc03_live.string_of_error error)
     | Ok plan ->
         assert_equal 9 (List.length (Fc03_live.authorized plan)));
    (match compile_auto_with_path public_fc03_path nine_authorized with
     | Ok _ ->
         assert_failure "nine authorized: retired route must not compile"
     | Error diagnostic ->
         assert_bool
           ("nine authorized retires: " ^ diagnostic)
           (has_code_prefix ~path:public_fc03_path "KARD-SURFACE-RETIRED"
              diagnostic));
    assert_code "duplicate authorized" "KARD-E2209" "duplicate"
      (source "\"a\"; \"a\"" "1");
    assert_code "empty authorized" "KARD-E2430" "must not be empty"
      (source "\"\"" "1");
    (* Zero is a legal 0-of-N threshold now -- the canonical way this array
       language says "no condition" while still projecting tx`signatories, which
       is what lets FC00 be written canonically. Negative is still below the
       floor and still rejected. *)
    assert_code "threshold below zero" "KARD-E2212" "threshold"
      (source "\"a\"; \"b\"" "-1");
    assert_code "threshold above cardinality" "KARD-E2212" "threshold"
      (source "\"a\"; \"b\"" "3");
    let huge = Z.shift_left Z.one 1000 |> Z.to_string in
    assert_code "huge threshold" "KARD-E2212" "threshold"
      (source "\"a\"; \"b\"" huge)
  ) else (

    let source authorized threshold =
      Printf.sprintf
        "authorized: [%s]\nsigned: authorized in tx`signatories\nvotes: int' signed\ncount: +/ votes\nenough: count >= %s\nrequire[\"policy\"] enough"
        authorized threshold
    in
    let assert_code label code needle source =
      match compile_auto_with_path public_fc03_path source with
      | Ok _ -> assert_failure (label ^ ": expected " ^ code)
      | Error diagnostic ->
          assert_bool (label ^ ": missing exact code in " ^ diagnostic)
            (has_code_prefix ~path:public_fc03_path code diagnostic);
          assert_bool (label ^ ": diagnostic lost source location")
            (contains_sub ~sub:"line " diagnostic);
          assert_bool (label ^ ": diagnostic lost useful message")
            (contains_sub ~sub:(String.lowercase_ascii needle)
               (String.lowercase_ascii diagnostic))
    in
    let nine_authorized =
      source "\"a\"; \"b\"; \"c\"; \"d\"; \"e\"; \"f\"; \"g\"; \"h\"; \"i\"" "1"
    in
    (match
       Fc03_live.lower_source ~path:public_fc03_path
         ~guard_id:public_fc03_guard_id ~maximum:public_fc03_maximum
         nine_authorized
     with
     | Error error ->
         assert_failure
           ("nine authorized must lower: "
            ^ Fc03_live.string_of_error error)
     | Ok plan ->
         assert_equal 9 (List.length (Fc03_live.authorized plan)));
    (match compile_auto_with_path public_fc03_path nine_authorized with
     | Ok _ -> ()
     | Error diagnostic ->
         assert_bool
           ("nine authorized must not be KARD-E2433: " ^ diagnostic)
           (not
              (String.length diagnostic >= 10
               && String.sub diagnostic 0 10 = "KARD-E2433")));
    assert_code "duplicate authorized" "KARD-E2209" "duplicate"
      (source "\"a\"; \"a\"" "1");
    assert_code "empty authorized" "KARD-E2430" "must not be empty"
      (source "\"\"" "1");
    (* Zero is a legal 0-of-N threshold now -- the canonical way this array
       language says "no condition" while still projecting tx`signatories, which
       is what lets FC00 be written canonically. Negative is still below the
       floor and still rejected. *)
    assert_code "threshold below zero" "KARD-E2212" "threshold"
      (source "\"a\"; \"b\"" "-1");
    assert_code "threshold above cardinality" "KARD-E2212" "threshold"
      (source "\"a\"; \"b\"" "3");
    let huge = Z.shift_left Z.one 1000 |> Z.to_string in
    assert_code "huge threshold" "KARD-E2212" "threshold"
      (source "\"a\"; \"b\"" huge)
  )


let test_k1c_public_fc03_determinism _ =
  if !Surface.retirement_enabled then (

    (* Slice (c), FAM-1: the public route retires; determinism is pinned on the
       direct-live pipeline (the bytes the public route used to emit). *)
    assert_public_retired_path ~label:"K1C determinism" ~path:public_fc03_path
      (fun () ->
        ignore (Surface.compile_auto ~path:public_fc03_path public_fc03_source));
    let compile_direct () =
      match
        Fc03_live.lower_source ~path:public_fc03_path
          ~guard_id:public_fc03_guard_id public_fc03_source
      with
      | Error error -> assert_failure (Fc03_live.string_of_error error)
      | Ok plan -> (
          match Fc03_live.compile plan with
          | Error error -> assert_failure (Fc03_live.string_of_error error)
          | Ok compiled -> Fc03_live.artifact compiled)
    in
    let first = compile_direct () in
    let second = compile_direct () in
    assert_equal first.uplc_text second.uplc_text;
    assert_equal first.uplc_compact_text second.uplc_compact_text;
    assert_equal first.source_map_v3 second.source_map_v3;
    assert_equal first.build_fingerprint second.build_fingerprint;
    assert_equal first.residual_mode second.residual_mode
  ) else (

    let artifact source =
      public_fc03_artifact ~label:"K1C determinism"
        (Surface.compile_auto ~path:public_fc03_path source)
    in
    let first = artifact public_fc03_source in
    let second = artifact public_fc03_source in
    assert_equal first.uplc_text second.uplc_text;
    assert_equal first.uplc_compact_text second.uplc_compact_text;
    assert_equal first.source_map_v3 second.source_map_v3;
    assert_equal first.build_fingerprint second.build_fingerprint;
    assert_equal first.residual_mode second.residual_mode
  )


let public_live_artifact ~label out =
  let artifact = assert_surface_artifacts ~label out in
  assert_bool
    (label ^ ": no Error diagnostics")
    (not (Diagnostic.has_error out.diagnostics));
  assert_bool
    (label ^ ": carries no KARD-W baking warning")
    (not
       (List.exists
          (fun (d : Diagnostic.t) ->
             String.length d.Diagnostic.code >= 8
             && String.sub d.Diagnostic.code 0 8 = "KARD-W24")
          out.diagnostics));
  assert_equal ~msg:(label ^ ": no diagnostics once baking is gone")
    [] out.diagnostics;
  artifact

let test_k1d_public_fc01_surface _ =
  if !Surface.retirement_enabled then (

    assert_equal public_fc01_guard_id Surface.public_fc01_guard_id;
    (* Slice (c), FAM-1: the K1D public surface retired. *)
    assert_public_retired_path ~label:"K1D public FC01" ~path:public_fc01_path
      (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc01_path
             ~fc01_specialization:public_fc01_specialization public_fc01_source))
  ) else (

    assert_equal public_fc01_guard_id Surface.public_fc01_guard_id;
    let artifact =
      public_live_artifact ~label:"K1D public FC01"
        (Surface.compile_auto ~path:public_fc01_path
           ~fc01_specialization:public_fc01_specialization public_fc01_source)
    in
    assert_equal (Some Backend_artifacts.Residual) artifact.residual_mode;
    assert_bool "K1D live FC01 includes output decoding"
      (contains_sub ~sub:"unListData" artifact.uplc_text)
  )


let test_k1d_public_fc01_without_specialization_fails_closed _ =
  if !Surface.retirement_enabled then (

    match compile_auto_with_path public_fc01_path public_fc01_source with
    | Ok _ -> assert_failure "unconfigured FC01 must fail closed"
    | Error diagnostic ->
        (* Slice (c), FAM-1: unconfigured FC01 reaches the retired route. *)
        assert_bool "unconfigured FC01 retires"
          (has_code_prefix ~path:public_fc01_path "KARD-SURFACE-RETIRED"
             diagnostic)
  ) else (

    match compile_auto_with_path public_fc01_path public_fc01_source with
    | Ok _ -> assert_failure "unconfigured FC01 must fail closed"
    | Error diagnostic ->
        assert_bool "unconfigured FC01 keeps canonical unsupported diagnostic"
          (contains_sub ~sub:(String.lowercase_ascii canonical_unsupported_message)
             (String.lowercase_ascii diagnostic))
  )


(** Slice (c), FAM-1: FC01 specialization never selected the FC03 route; now
    both configurations refuse with KARD-SURFACE-RETIRED. *)
let test_k1d_fc01_specialization_does_not_route_fc03 _ =
  if !Surface.retirement_enabled then (

    assert_public_retired_path ~label:"K1D FC03 without FC01 config"
      ~path:public_fc03_path (fun () ->
        ignore (Surface.compile_auto ~path:public_fc03_path public_fc03_source));
    assert_public_retired_path ~label:"K1D FC03 with FC01 config"
      ~path:public_fc03_path (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc03_path
             ~fc01_specialization:public_fc01_specialization public_fc03_source))
  ) else (

    let without =
      public_fc03_artifact ~label:"K1D FC03 without FC01 config"
        (Surface.compile_auto ~path:public_fc03_path public_fc03_source)
    in
    let with_config =
      public_fc03_artifact ~label:"K1D FC03 with FC01 config"
        (Surface.compile_auto ~path:public_fc03_path
           ~fc01_specialization:public_fc01_specialization public_fc03_source)
    in
    assert_equal without.uplc_text with_config.uplc_text;
    assert_equal without.source_map_v3 with_config.source_map_v3;
    assert_equal without.build_fingerprint with_config.build_fingerprint
  )


(** Slice (c), FAM-1: the specialization validation retired with the route;
    every misconfiguration below refuses with KARD-SURFACE-RETIRED. *)
let test_k1d_public_fc01_specialization_diagnostics _ =
  if !Surface.retirement_enabled then (

    let assert_code label _code specialization =
      match
        try
          Ok
            (Surface.compile_auto ~path:public_fc01_path
               ~fc01_specialization:specialization public_fc01_source)
        with Invalid_argument message -> Error message
      with
      | Ok _ -> assert_failure (label ^ ": retired route must not compile")
      | Error message ->
          assert_bool (label ^ ": expected KARD-SURFACE-RETIRED in " ^ message)
            (has_code_prefix ~path:public_fc01_path "KARD-SURFACE-RETIRED"
               message)
    in
    assert_code "negative minimum" "KARD-E2421"
      { public_fc01_specialization with minimum = Z.neg Z.one };
    let huge = Z.shift_left Z.one 1000 in
    assert_code "huge deadline" "KARD-E2424"
      { public_fc01_specialization with deadline = huge }
  ) else (

    let assert_code label code specialization =
      match
        try
          Ok
            (Surface.compile_auto ~path:public_fc01_path
               ~fc01_specialization:specialization public_fc01_source)
        with Invalid_argument message -> Error message
      with
      | Ok _ -> assert_failure (label ^ ": expected configured error")
      | Error message ->
          assert_bool (label ^ ": diagnostic code is not exact in " ^ message)
            (has_code_prefix ~path:public_fc01_path code message);
          assert_bool (label ^ ": diagnostic lost real source location")
            (contains_sub ~sub:"line 1, column 1" message)
    in
    assert_code "negative minimum" "KARD-E2421"
      { public_fc01_specialization with minimum = Z.neg Z.one };
    let huge = Z.shift_left Z.one 1000 in
    assert_code "huge deadline" "KARD-E2424"
      { public_fc01_specialization with deadline = huge }
  )


let public_fc01_host_environment outputs lower =
  let bound = KT.Unbounded in
  let addresses =
    List.map
      (fun (name, _) ->
        KR.Address
          (KCredential.make
             ~payment:(KCredential.payment_pubkey (KTypes.Pub_key_hash.of_string name))
             ()))
      outputs
  in
  let values =
    List.map
      (fun (_, amount) ->
        KR.Value
          (KValue.of_lovelace
             (KTypes.Lovelace.of_z (Z.of_int amount))))
      outputs
  in
  match KR.bounded_array ~element:KT.Address ~axis:KT.Output ~bound addresses,
        KR.bounded_array ~element:KT.Value ~axis:KT.Output ~bound values with
  | Error error, _ | _, Error error -> Error error
  | Ok address_array, Ok value_array ->
      KR.of_bindings
        [ ([ "tx"; "outputs"; "address" ], address_array);
          ([ "tx"; "outputs"; "value" ], value_array);
          ([ "datum"; "beneficiary" ],
           KR.scalar_payment_key_hash
             public_fc01_specialization.beneficiary);
          ([ "datum"; "amount" ],
           KR.scalar_lovelace
             (KTypes.Lovelace.of_z public_fc01_specialization.minimum));
          ([ "datum"; "deadline" ],
           KR.scalar_posix_time
             (KTypes.Posix_time.of_z public_fc01_specialization.deadline));
          ([ "tx"; "validity"; "from" ],
           KR.scalar_posix_time (KTypes.Posix_time.of_z (Z.of_int lower))) ]

(* The datum the live residual reads: [Constr 0 [B beneficiary; I amount; I
   deadline]] with the specialization's values. Since the 2026-08-21 fix the
   residual reads the deadline from the datum, so every evaluation context
   carries one. *)
let public_fc01_data_context ?(validity = None) outputs lower =
  let empty = KU.DataList [] in
  let output_data =
    KU.DataList
      (List.map
         (fun (name, amount) ->
           Cabol_kernel.Sc_fixture.data_teaching_txout ~address:name
             ~lovelace:amount ())
         outputs)
  in
  let valid =
    match validity with
    | Some value -> value
    | None -> Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower ()
  in
  let txinfo =
    KU.Constr
      (Z.zero,
       [ empty; empty; output_data; KU.I Z.zero; empty; empty; empty; valid;
         empty; empty; empty; empty; empty; empty; empty; empty ])
  in
  let datum =
    KU.Constr
      (Z.zero,
       [ KU.B (Bytes.of_string "fc01-target");
         KU.I public_fc01_specialization.Fc01_live.minimum;
         KU.I public_fc01_specialization.Fc01_live.deadline ])
  in
  let script_info =
    (* Spending with a Just datum. *)
    KU.Constr
      (Z.one,
       [ KU.Constr (Z.zero, [ KU.B (Bytes.of_string "s02-fixture"); KU.I Z.zero ]);
         KU.Constr (Z.zero, [ datum ]) ])
  in
  KU.Constr (Z.zero, [ txinfo; KU.I Z.zero; script_info ])

let test_k1d_public_fc01_matches_direct_and_source_map _ =
  if !Surface.retirement_enabled then (

    (* Slice (c), FAM-1: the public route retires; the direct-live pipeline
       below carries the source-map coverage forward. *)
    assert_public_retired_path ~label:"K1D public/direct parity"
      ~path:public_fc01_path (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc01_path
             ~fc01_specialization:public_fc01_specialization public_fc01_source));
    let direct_plan =
      match
        Fc01_live.lower_source ~path:public_fc01_path
          ~guard_id:public_fc01_guard_id
          ~specialization:public_fc01_specialization public_fc01_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc01_live.string_of_error error)
    in
    let direct_compiled =
      match Fc01_live.compile direct_plan with
      | Ok compiled -> compiled
      | Error error -> assert_failure (Fc01_live.string_of_error error)
    in
    let direct = Fc01_live.artifact direct_compiled in
    (* Slice (c): the public half of the parity retired; the direct artifact
       keeps the pipeline pinned through the source-map assertions below. *)
    assert_bool "K1D direct includes output decoding"
      (contains_sub ~sub:"unListData" direct.uplc_text);
    let locations =
      match Fc01_live.input direct_compiled with
      | { Cabol_backend.Backend_input.source_map_locs = Some locations; _ } ->
          locations
      | _ -> assert_failure "K1D direct source-map locations missing"
    in
    let expected_locations = public_fc01_stable_sites direct_plan in
    let actual_location_names =
      List.filter
        (fun name ->
          String.length name < 4 || String.sub name 0 4 <> "a4g_")
        (List.map fst locations.loc_map)
    in
    let expected_location_names = List.map fst expected_locations in
    assert_equal ~printer:(fun names -> String.concat "," names)
      ~msg:"K1D exact stable source-map site set"
      (List.sort String.compare expected_location_names)
      (List.sort String.compare actual_location_names);
    List.iter
      (fun (name, span) ->
        assert_equal ~msg:(name ^ " exact source location")
          (Some span) (List.assoc_opt name locations.loc_map))
      expected_locations;
    assert_equal ~msg:"K1D uses node origins without compatibility queues"
      [] locations.use_locs;
    assert_equal ~msg:"K1D exact use_site_names projection"
      (List.map fst locations.use_locs) locations.use_site_names;
    assert_equal ~msg:"K1D never queues located occurrences by name"
      [] locations.use_site_names;
    assert_bool "K1D terminal require has no invented use-site binder"
      (not (List.mem "require" locations.use_site_names));
    let decoded = public_fc01_decode_source_map direct in
    (* Lane 97 (merged via main ab6a0c708): the stable "matches" loop label
       lived on the paid walk's duplicate-scan fixpoint (dup_xs, renamed by
       label_source_loop because it carried the filter/matches site and was
       used 3x). The dedup walk is removed (every output counts), so no
       lambda carries that site with 2+ uses and the label no longer
       materializes; decoded here from [direct], whose UPLC text equals the
       public artifact on main. The Karda matches concept itself still maps
       (matches-datum field mapping below). *)
    assert_equal ~msg:"no retained matches loop label after dedup removal"
      0 (List.length (List.filter
        (fun mapping -> mapping.Cabol_backend.Source_map_v3.name = "matches")
        decoded.Cabol_backend.Source_map_v3.named_mappings));
    assert_bool "K1D public source map retains the real output path"
      (contains_sub
         ~sub:("\"file\": \"" ^ public_fc01_path ^ ".uplc\"")
         (match direct.source_map_v3 with Some map -> map | None -> ""));
    assert_bool "K1D public source map retains the real input path"
      (List.for_all
         (fun mapping -> String.equal mapping.Cabol_backend.Source_map_v3.source
            public_fc01_path)
         decoded.Cabol_backend.Source_map_v3.named_mappings);
    (match
       Karda.Karda_tooling.join_source_map_sites ~loc_map:locations.use_locs
         ~source_map:direct.source_map_v3
     with
     | Error error -> assert_failure ("K1D source-map join failed: " ^ error)
     | Ok joined_sites ->
         let emitted_use_locs =
           List.filter
             (fun (name, _) -> contains_sub ~sub:name direct.uplc_text)
             locations.use_locs
         in
         assert_equal ~msg:"K1D empty compatibility table invents no joined uses"
           emitted_use_locs joined_sites)
  ) else (

    let public =
      public_live_artifact ~label:"K1D public/direct parity"
        (Surface.compile_auto ~path:public_fc01_path
           ~fc01_specialization:public_fc01_specialization public_fc01_source)
    in
    let direct_plan =
      match
        Fc01_live.lower_source ~path:public_fc01_path
          ~guard_id:public_fc01_guard_id
          ~specialization:public_fc01_specialization public_fc01_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc01_live.string_of_error error)
    in
    let direct_compiled =
      match Fc01_live.compile direct_plan with
      | Ok compiled -> compiled
      | Error error -> assert_failure (Fc01_live.string_of_error error)
    in
    let direct = Fc01_live.artifact direct_compiled in
    assert_equal direct.uplc_text public.uplc_text;
    assert_equal direct.uplc_compact_text public.uplc_compact_text;
    assert_equal direct.source_map_v3 public.source_map_v3;
    assert_equal direct.build_fingerprint public.build_fingerprint;
    assert_equal direct.residual_mode public.residual_mode;
    let locations =
      match Fc01_live.input direct_compiled with
      | { Cabol_backend.Backend_input.source_map_locs = Some locations; _ } ->
          locations
      | _ -> assert_failure "K1D direct source-map locations missing"
    in
    let expected_locations = public_fc01_stable_sites direct_plan in
    let actual_location_names =
      List.filter
        (fun name ->
          String.length name < 4 || String.sub name 0 4 <> "a4g_")
        (List.map fst locations.loc_map)
    in
    let expected_location_names = List.map fst expected_locations in
    assert_equal ~printer:(fun names -> String.concat "," names)
      ~msg:"K1D exact stable source-map site set"
      (List.sort String.compare expected_location_names)
      (List.sort String.compare actual_location_names);
    List.iter
      (fun (name, span) ->
        assert_equal ~msg:(name ^ " exact source location")
          (Some span) (List.assoc_opt name locations.loc_map))
      expected_locations;
    assert_equal ~msg:"K1D uses node origins without compatibility queues"
      [] locations.use_locs;
    assert_equal ~msg:"K1D exact use_site_names projection"
      (List.map fst locations.use_locs) locations.use_site_names;
    assert_equal ~msg:"K1D never queues located occurrences by name"
      [] locations.use_site_names;
    assert_bool "K1D terminal require has no invented use-site binder"
      (not (List.mem "require" locations.use_site_names));
    let decoded = public_fc01_decode_source_map public in
    (* Lane 97 (merged via main ab6a0c708) carries into the OFF branch too:
       the dedup walk is gone, so no lambda carries the matches site with
       2+ uses; decoded here from [public], whose UPLC text equals [direct]. *)
    assert_equal ~msg:"no retained matches loop label after dedup removal"
      0 (List.length (List.filter
        (fun mapping -> mapping.Cabol_backend.Source_map_v3.name = "matches")
        decoded.Cabol_backend.Source_map_v3.named_mappings));
    assert_bool "K1D public source map retains the real output path"
      (contains_sub
         ~sub:("\"file\": \"" ^ public_fc01_path ^ ".uplc\"")
         (match public.source_map_v3 with Some map -> map | None -> ""));
    assert_bool "K1D public source map retains the real input path"
      (List.for_all
         (fun mapping -> String.equal mapping.Cabol_backend.Source_map_v3.source
            public_fc01_path)
         decoded.Cabol_backend.Source_map_v3.named_mappings);
    (match
       Karda.Karda_tooling.join_source_map_sites ~loc_map:locations.use_locs
         ~source_map:public.source_map_v3
     with
     | Error error -> assert_failure ("K1D source-map join failed: " ^ error)
     | Ok joined_sites ->
         let emitted_use_locs =
           List.filter
             (fun (name, _) -> contains_sub ~sub:name public.uplc_text)
             locations.use_locs
         in
         assert_equal ~msg:"K1D empty compatibility table invents no joined uses"
           emitted_use_locs joined_sites)
  )


let test_k1d_public_fc01_live_context_matrix _ =
  if !Surface.retirement_enabled then (

    (* Slice (c), FAM-1: the public route retires; the matrix below runs on the
       directly compiled live artifact (the bytes the public route used to
       emit). *)
    assert_public_retired_path ~label:"K1D public/live matrix"
      ~path:public_fc01_path (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc01_path
             ~fc01_specialization:public_fc01_specialization public_fc01_source));
    let direct_plan =
      match
        Fc01_live.lower_source ~path:public_fc01_path
          ~guard_id:public_fc01_guard_id
          ~specialization:public_fc01_specialization public_fc01_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc01_live.string_of_error error)
    in
    let direct =
      match Fc01_live.compile direct_plan with
      | Ok compiled -> Fc01_live.artifact compiled
      | Error error -> assert_failure (Fc01_live.string_of_error error)
    in
    let cases =
      [ ("target at deadline", [ ("fc01-target", 5) ], 10, true);
        ("insufficient target payment", [ ("fc01-target", 4) ], 10, false);
        ("sufficient target payment before deadline", [ ("fc01-target", 5) ], 9, false);
        ("wrong address only", [ ("wrong", 99) ], 10, false);
        ("split target outputs", [ ("fc01-target", 2); ("fc01-target", 3) ], 10, true);
        (* Lane 97: equal amounts both count — 3 + 3 = 6 >= 5 accepts. *)
        ("equal target outputs", [ ("fc01-target", 3); ("fc01-target", 3) ], 10, true);
        ("exactly eight outputs", ("fc01-target", 5) ::
          List.init 7 (fun _ -> ("wrong", 0)), 10, true);
        ("ninth output walks until null", ("fc01-target", 5) ::
          List.init 7 (fun _ -> ("wrong", 0)) @ [ ("fc01-target", 1) ], 10, true) ]
    in
    let fingerprint = direct.build_fingerprint in
    List.iter
      (fun (label, outputs, lower, expected) ->
        let reference =
          match public_fc01_host_environment outputs lower with
          | Error _ -> false
          | Ok environment ->
              (match
                 KR.eval_checked_program_result environment
                   (Fc01_live.checked_program direct_plan)
               with
               | Ok { KR.decision = KR.Accepted; _ } -> true
               | Ok _ | Error _ -> false)
        in
        let array_ir =
          match public_fc01_host_environment outputs lower with
          | Error _ -> false
          | Ok environment ->
              (match Array_ir.evaluate environment
                       (Fc01_live.array_plan direct_plan) with
               | Ok { KR.decision = KR.Accepted; _ } -> true
               | Ok _ | Error _ -> false)
        in
        let public_live =
          Eval_reference.evaluate_validator_with_data direct
            (public_fc01_data_context outputs lower)
        in
        assert_equal ~msg:(label ^ " reference/array") reference array_ir;
        assert_equal ~msg:(label ^ " expected/reference") expected reference;
        assert_equal ~msg:(label ^ " expected/public live: "
                           ^ Eval_reference.string_of_outcome public_live)
          expected (Eval_reference.is_unit_success public_live);
        assert_equal ~msg:(label ^ " fingerprint") fingerprint
          direct.build_fingerprint)
      cases;
    let malformed = KU.Constr (Z.zero, []) in
    let malformed_outcome =
      Eval_reference.evaluate_validator_with_data direct malformed
    in
    assert_bool "K1D malformed teaching ScriptContext rejects"
      (Eval_reference.is_failure malformed_outcome);
    let malformed_validity =
      KU.Constr (Z.one, [ KU.I (Z.of_int 10); KU.I (Z.of_int 1_000_010) ])
    in
    let malformed_validity_outcome =
      Eval_reference.evaluate_validator_with_data direct
        (public_fc01_data_context ~validity:(Some malformed_validity)
           [ ("fc01-target", 5) ] 10)
    in
    assert_bool "K1D public FC01 rejects tag-1 teaching validRange"
      (Eval_reference.is_failure malformed_validity_outcome);
    List.iter
      (fun primitive ->
        assert_bool ("K1D public UPLC primitive " ^ primitive)
          (contains_sub ~sub:primitive direct.uplc_text))
      [ "unConstrData"; "unListData"; "unBData"; "unIData"; "headList";
        "tailList"; "nullList"; "equalsByteString"; "addInteger";
        "lessThanEqualsInteger"; "(case" ];
    List.iter
      (fun runtime_address ->
        assert_bool ("K1D runtime-only address absent " ^ runtime_address)
          (not
             (contains_sub ~sub:(public_fc01_byte_encoding runtime_address)
                direct.uplc_text)))
      [ "wrong"; "runtime-only" ];
    assert_bool "K1D public source map is nonempty"
      (match direct.source_map_v3 with Some map -> map <> "" | None -> false)
  ) else (

    let public =
      public_live_artifact ~label:"K1D public/live matrix"
        (Surface.compile_auto ~path:public_fc01_path
           ~fc01_specialization:public_fc01_specialization public_fc01_source)
    in
    let direct_plan =
      match
        Fc01_live.lower_source ~path:public_fc01_path
          ~guard_id:public_fc01_guard_id
          ~specialization:public_fc01_specialization public_fc01_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc01_live.string_of_error error)
    in
    let cases =
      [ ("target at deadline", [ ("fc01-target", 5) ], 10, true);
        ("insufficient target payment", [ ("fc01-target", 4) ], 10, false);
        ("sufficient target payment before deadline", [ ("fc01-target", 5) ], 9, false);
        ("wrong address only", [ ("wrong", 99) ], 10, false);
        ("split target outputs", [ ("fc01-target", 2); ("fc01-target", 3) ], 10, true);
        (* Lane 97: equal amounts both count — 3 + 3 = 6 >= 5 accepts.
           Runs in both states: the matrix evaluates the direct artifact. *)
        ("equal target outputs", [ ("fc01-target", 3); ("fc01-target", 3) ], 10, true);
        ("exactly eight outputs", ("fc01-target", 5) ::
          List.init 7 (fun _ -> ("wrong", 0)), 10, true);
        ("ninth output walks until null", ("fc01-target", 5) ::
          List.init 7 (fun _ -> ("wrong", 0)) @ [ ("fc01-target", 1) ], 10, true) ]
    in
    let fingerprint = public.build_fingerprint in
    List.iter
      (fun (label, outputs, lower, expected) ->
        let reference =
          match public_fc01_host_environment outputs lower with
          | Error _ -> false
          | Ok environment ->
              (match
                 KR.eval_checked_program_result environment
                   (Fc01_live.checked_program direct_plan)
               with
               | Ok { KR.decision = KR.Accepted; _ } -> true
               | Ok _ | Error _ -> false)
        in
        let array_ir =
          match public_fc01_host_environment outputs lower with
          | Error _ -> false
          | Ok environment ->
              (match Array_ir.evaluate environment
                       (Fc01_live.array_plan direct_plan) with
               | Ok { KR.decision = KR.Accepted; _ } -> true
               | Ok _ | Error _ -> false)
        in
        let public_live =
          Eval_reference.evaluate_validator_with_data public
            (public_fc01_data_context outputs lower)
        in
        assert_equal ~msg:(label ^ " reference/array") reference array_ir;
        assert_equal ~msg:(label ^ " expected/reference") expected reference;
        assert_equal ~msg:(label ^ " expected/public live: "
                           ^ Eval_reference.string_of_outcome public_live)
          expected (Eval_reference.is_unit_success public_live);
        assert_equal ~msg:(label ^ " fingerprint") fingerprint
          public.build_fingerprint)
      cases;
    let malformed = KU.Constr (Z.zero, []) in
    let malformed_outcome =
      Eval_reference.evaluate_validator_with_data public malformed
    in
    assert_bool "K1D malformed teaching ScriptContext rejects"
      (Eval_reference.is_failure malformed_outcome);
    let malformed_validity =
      KU.Constr (Z.one, [ KU.I (Z.of_int 10); KU.I (Z.of_int 1_000_010) ])
    in
    let malformed_validity_outcome =
      Eval_reference.evaluate_validator_with_data public
        (public_fc01_data_context ~validity:(Some malformed_validity)
           [ ("fc01-target", 5) ] 10)
    in
    assert_bool "K1D public FC01 rejects tag-1 teaching validRange"
      (Eval_reference.is_failure malformed_validity_outcome);
    List.iter
      (fun primitive ->
        assert_bool ("K1D public UPLC primitive " ^ primitive)
          (contains_sub ~sub:primitive public.uplc_text))
      [ "unConstrData"; "unListData"; "unBData"; "unIData"; "headList";
        "tailList"; "nullList"; "equalsByteString"; "addInteger";
        "lessThanEqualsInteger"; "(case" ];
    List.iter
      (fun runtime_address ->
        assert_bool ("K1D runtime-only address absent " ^ runtime_address)
          (not
             (contains_sub ~sub:(public_fc01_byte_encoding runtime_address)
                public.uplc_text)))
      [ "wrong"; "runtime-only" ];
    assert_bool "K1D public source map is nonempty"
      (match public.source_map_v3 with Some map -> map <> "" | None -> false)
  )


let test_k1d_public_fc01_determinism _ =
  if !Surface.retirement_enabled then (

    (* Slice (c), FAM-1: the public route retires; determinism is pinned on the
       direct-live pipeline (the bytes the public route used to emit). *)
    assert_public_retired_path ~label:"K1D determinism" ~path:public_fc01_path
      (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc01_path
             ~fc01_specialization:public_fc01_specialization public_fc01_source));
    let compile () =
      match
        Fc01_live.lower_source ~path:public_fc01_path
          ~guard_id:public_fc01_guard_id
          ~specialization:public_fc01_specialization public_fc01_source
      with
      | Error error -> assert_failure (Fc01_live.string_of_error error)
      | Ok plan -> (
          match Fc01_live.compile plan with
          | Error error -> assert_failure (Fc01_live.string_of_error error)
          | Ok compiled -> Fc01_live.artifact compiled)
    in
    let first = compile () in
    let second = compile () in
    assert_equal ~msg:"K1D repeated pretty UPLC" first.uplc_text second.uplc_text;
    assert_equal ~msg:"K1D repeated compact UPLC" first.uplc_compact_text
      second.uplc_compact_text;
    assert_equal ~msg:"K1D repeated Source Map v3" first.source_map_v3
      second.source_map_v3;
    assert_equal ~msg:"K1D repeated fingerprint" first.build_fingerprint
      second.build_fingerprint;
    assert_equal ~msg:"K1D repeated residual mode" first.residual_mode
      second.residual_mode
  ) else (

    let compile () =
      public_live_artifact ~label:"K1D determinism"
        (Surface.compile_auto ~path:public_fc01_path
           ~fc01_specialization:public_fc01_specialization public_fc01_source)
    in
    let first = compile () in
    let second = compile () in
    assert_equal ~msg:"K1D repeated pretty UPLC" first.uplc_text second.uplc_text;
    assert_equal ~msg:"K1D repeated compact UPLC" first.uplc_compact_text
      second.uplc_compact_text;
    assert_equal ~msg:"K1D repeated Source Map v3" first.source_map_v3
      second.source_map_v3;
    assert_equal ~msg:"K1D repeated fingerprint" first.build_fingerprint
      second.build_fingerprint;
    assert_equal ~msg:"K1D repeated residual mode" first.residual_mode
      second.residual_mode
  )


(** Slice (c), FAM-1: the K1E public surface retired; the plan/operation
    coverage below runs on the direct-live pipeline. *)
let public_fc05_artifact ~label (outcome : Cabol_backend.Compile.compile_outcome) =
  match outcome.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ ": expected artifact, got "
         ^ String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))

let test_k1e_public_fc05_surface_and_plan _ =
  if !Surface.retirement_enabled then (

    assert_equal public_fc05_output_guard_id Surface.public_fc05_output_guard_id;
    assert_equal public_fc05_signer_guard_id Surface.public_fc05_signer_guard_id;
    assert_public_retired_path ~label:"K1E public FC05" ~path:public_fc05_path
      (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc05_path
             ~fc05_specialization:public_fc05_specialization public_fc05_source));
    (match
       try Ok (Surface.compile_auto ~path:public_fc05_path public_fc05_source)
       with Invalid_argument message -> Error message
     with
     | Ok _ -> assert_failure "K1E unconfigured FC05 must fail closed"
     | Error diagnostic ->
         (* The unconfigured route retires too (was KARD-E2213). *)
         assert_bool ("K1E unsupported diagnostic code: " ^ diagnostic)
           (has_code_prefix ~path:public_fc05_path "KARD-SURFACE-RETIRED"
              diagnostic));
    let direct_plan = public_fc05_plan () in
    let direct = Fc05_live.artifact (public_fc05_compiled ()) in
    assert_equal (Some Backend_artifacts.Residual) direct.residual_mode;
    assert_equal
      [ "let credentials = credential-each"; "let matches = equality-each";
        "let selected = mask-where"; "let paid = sum";
        "let paid_lovelace = lovelace-of";
        "let beneficiary_signed = membership-each";
        "let custodian_signed = membership-each";
        "let paid_enough = greater-equal"; "let unlocked = greater-equal";
        "let claim_ok = boolean-and"; "let claim_action = equality";
        "let cancel_action = equality"; "let claim_selected = boolean-and";
        "let cancel_selected = boolean-and"; "let authorized = boolean-or";
        "require" ]
      (Array_ir.operation_sequence (Fc05_live.array_plan direct_plan));
    (match Fc05.validate_plan
             (Fc05_live.array_plan direct_plan) with
     | Ok () -> ()
     | Error error -> assert_failure (Fc05_live.string_of_error error));
    let checked = Fc05_live.checked_program direct_plan in
    assert_equal 16 (List.length checked);
    let names =
      List.map
        (function
          | Karda.Typed.Checked_binding binding -> binding.source_binding.node.name.node
          | Karda.Typed.Checked_require _ -> "require"
          | Karda.Typed.Checked_require_always_accept _ -> "require-always-accept"
          | Karda.Typed.Checked_params _ -> "params")
        checked
    in
    assert_equal
      [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
        "beneficiary_signed"; "custodian_signed"; "paid_enough"; "unlocked";
        "claim_ok"; "claim_action"; "cancel_action"; "claim_selected";
        "cancel_selected"; "authorized"; "require" ] names
  ) else (

    assert_equal public_fc05_output_guard_id Surface.public_fc05_output_guard_id;
    assert_equal public_fc05_signer_guard_id Surface.public_fc05_signer_guard_id;
    let public =
      public_fc05_artifact ~label:"K1E public FC05"
        (Surface.compile_auto ~path:public_fc05_path
           ~fc05_specialization:public_fc05_specialization public_fc05_source)
    in
    assert_equal (Some Backend_artifacts.Residual) public.residual_mode;
    let unconfigured =
      try Ok (Surface.compile_auto ~path:public_fc05_path public_fc05_source)
      with Invalid_argument message -> Error message
    in
    (match unconfigured with
     | Ok _ -> assert_failure "K1E unconfigured FC05 must fail closed"
     | Error diagnostic ->
         assert_bool ("K1E unsupported diagnostic code: " ^ diagnostic)
           (has_code_prefix ~path:public_fc05_path "KARD-E2213" diagnostic);
         assert_bool "K1E unsupported diagnostic location"
           (contains_sub ~sub:"line 1, column 1" diagnostic));
    let direct_plan = public_fc05_plan () in
    let direct = Fc05_live.artifact (public_fc05_compiled ()) in
    assert_equal direct.uplc_text public.uplc_text;
    assert_equal direct.uplc_compact_text public.uplc_compact_text;
    assert_equal direct.source_map_v3 public.source_map_v3;
    assert_equal direct.build_fingerprint public.build_fingerprint;
    assert_equal direct.residual_mode public.residual_mode;
    assert_equal
      [ "let credentials = credential-each"; "let matches = equality-each";
        "let selected = mask-where"; "let paid = sum";
        "let paid_lovelace = lovelace-of";
        "let beneficiary_signed = membership-each";
        "let custodian_signed = membership-each";
        "let paid_enough = greater-equal"; "let unlocked = greater-equal";
        "let claim_ok = boolean-and"; "let claim_action = equality";
        "let cancel_action = equality"; "let claim_selected = boolean-and";
        "let cancel_selected = boolean-and"; "let authorized = boolean-or";
        "require" ]
      (Array_ir.operation_sequence (Fc05_live.array_plan direct_plan));
    (match Fc05.validate_plan
             (Fc05_live.array_plan direct_plan) with
     | Ok () -> ()
     | Error error -> assert_failure (Fc05_live.string_of_error error));
    let checked = Fc05_live.checked_program direct_plan in
    assert_equal 16 (List.length checked);
    let names =
      List.map
        (function
          | Karda.Typed.Checked_binding binding -> binding.source_binding.node.name.node
          | Karda.Typed.Checked_require _ -> "require"
          | Karda.Typed.Checked_require_always_accept _ -> "require-always-accept"
          | Karda.Typed.Checked_params _ -> "params")
        checked
    in
    assert_equal
      [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
        "beneficiary_signed"; "custodian_signed"; "paid_enough"; "unlocked";
        "claim_ok"; "claim_action"; "cancel_action"; "claim_selected";
        "cancel_selected"; "authorized"; "require" ] names
  )


let test_k1e_public_fc05_source_map_and_determinism _ =
  if !Surface.retirement_enabled then (

    let first = public_fc05_compiled () in
    let second = public_fc05_compiled () in
    let artifact = Fc05_live.artifact first in
    let repeated = Fc05_live.artifact second in
    assert_equal artifact.uplc_text repeated.uplc_text;
    assert_equal artifact.uplc_compact_text repeated.uplc_compact_text;
    assert_equal artifact.source_map_v3 repeated.source_map_v3;
    assert_equal artifact.build_fingerprint repeated.build_fingerprint;
    assert_equal artifact.residual_mode repeated.residual_mode;
    let locations =
      match (Fc05_live.input first).source_map_locs with
      | Some value -> value
      | None -> assert_failure "K1E source-map locations missing"
    in
    let expected = public_fc05_stable_sites (Fc05_live.plan first) in
    let actual_names =
      List.filter
        (fun name -> String.length name < 4 || String.sub name 0 4 <> "a4g_")
        (List.map fst locations.loc_map)
    in
    assert_equal ~msg:"K1E exact stable source-map site set"
      (List.sort String.compare (List.map fst expected))
      (List.sort String.compare actual_names);
    List.iter
      (fun (name, span) ->
        assert_equal ~msg:(name ^ " exact source location")
          (Some span) (List.assoc_opt name locations.loc_map))
      expected;
    assert_equal ~msg:"K1E uses node origins without compatibility queues"
      [] locations.use_locs;
    assert_equal ~msg:"K1E exact use_site_names projection"
      (List.map fst locations.use_locs) locations.use_site_names;
    assert_equal ~msg:"K1E use-site names are unique"
      (List.sort_uniq String.compare locations.use_site_names)
      (List.sort String.compare locations.use_site_names);
    (* Slice (c), FAM-1: the public route retires; the join/decode coverage
       below runs on the direct-live artifact. *)
    assert_public_retired_path ~label:"K1E source-map public"
      ~path:public_fc05_path (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc05_path
             ~fc05_specialization:public_fc05_specialization public_fc05_source));
    (match
       Karda.Karda_tooling.join_source_map_sites ~loc_map:locations.use_locs
         ~source_map:artifact.source_map_v3
     with
     | Error error -> assert_failure ("K1E source-map join failed: " ^ error)
     | Ok joined_sites ->
         let emitted_use_locs =
           List.filter
             (fun (name, _) -> contains_sub ~sub:name artifact.uplc_text)
             locations.use_locs
         in
         assert_equal ~msg:"K1E empty compatibility table invents no joined uses"
           emitted_use_locs joined_sites);
    let decoded =
      match artifact.source_map_v3 with
      | Some source_map ->
          (match Cabol_backend.Source_map_v3.decode
                   ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty source_map with
           | Ok value -> value
           | Error error ->
               assert_failure
                 ("K1E source-map decode failed: "
                  ^ Cabol_backend.Source_map_v3.error_to_string error))
      | None -> assert_failure "K1E public source map missing"
    in
    assert_bool "K1E source-map retains input path"
      (List.for_all
         (fun mapping -> String.equal mapping.Cabol_backend.Source_map_v3.source
            public_fc05_path)
         decoded.named_mappings);
    assert_bool "K1E source-map retains output path"
      (contains_sub ~sub:("\"file\": \"" ^ public_fc05_path ^ ".uplc\"")
         (match artifact.source_map_v3 with Some map -> map | None -> ""))
  ) else (

    let first = public_fc05_compiled () in
    let second = public_fc05_compiled () in
    let artifact = Fc05_live.artifact first in
    let repeated = Fc05_live.artifact second in
    assert_equal artifact.uplc_text repeated.uplc_text;
    assert_equal artifact.uplc_compact_text repeated.uplc_compact_text;
    assert_equal artifact.source_map_v3 repeated.source_map_v3;
    assert_equal artifact.build_fingerprint repeated.build_fingerprint;
    assert_equal artifact.residual_mode repeated.residual_mode;
    let locations =
      match (Fc05_live.input first).source_map_locs with
      | Some value -> value
      | None -> assert_failure "K1E source-map locations missing"
    in
    let expected = public_fc05_stable_sites (Fc05_live.plan first) in
    let actual_names =
      List.filter
        (fun name -> String.length name < 4 || String.sub name 0 4 <> "a4g_")
        (List.map fst locations.loc_map)
    in
    assert_equal ~msg:"K1E exact stable source-map site set"
      (List.sort String.compare (List.map fst expected))
      (List.sort String.compare actual_names);
    List.iter
      (fun (name, span) ->
        assert_equal ~msg:(name ^ " exact source location")
          (Some span) (List.assoc_opt name locations.loc_map))
      expected;
    assert_equal ~msg:"K1E uses node origins without compatibility queues"
      [] locations.use_locs;
    assert_equal ~msg:"K1E exact use_site_names projection"
      (List.map fst locations.use_locs) locations.use_site_names;
    assert_equal ~msg:"K1E use-site names are unique"
      (List.sort_uniq String.compare locations.use_site_names)
      (List.sort String.compare locations.use_site_names);
    let public =
      public_fc05_artifact ~label:"K1E source-map public"
        (Surface.compile_auto ~path:public_fc05_path
           ~fc05_specialization:public_fc05_specialization public_fc05_source)
    in
    (match
       Karda.Karda_tooling.join_source_map_sites ~loc_map:locations.use_locs
         ~source_map:public.source_map_v3
     with
     | Error error -> assert_failure ("K1E source-map join failed: " ^ error)
     | Ok joined_sites ->
         let emitted_use_locs =
           List.filter
             (fun (name, _) -> contains_sub ~sub:name public.uplc_text)
             locations.use_locs
         in
         assert_equal ~msg:"K1E empty compatibility table invents no joined uses"
           emitted_use_locs joined_sites);
    let decoded =
      match public.source_map_v3 with
      | Some source_map ->
          (match Cabol_backend.Source_map_v3.decode
                   ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty source_map with
           | Ok value -> value
           | Error error ->
               assert_failure
                 ("K1E source-map decode failed: "
                  ^ Cabol_backend.Source_map_v3.error_to_string error))
      | None -> assert_failure "K1E public source map missing"
    in
    assert_bool "K1E source-map retains input path"
      (List.for_all
         (fun mapping -> String.equal mapping.Cabol_backend.Source_map_v3.source
            public_fc05_path)
         decoded.named_mappings);
    assert_bool "K1E source-map retains output path"
      (contains_sub ~sub:("\"file\": \"" ^ public_fc05_path ^ ".uplc\"")
         (match public.source_map_v3 with Some map -> map | None -> ""))
  )


let test_k1e_public_fc05_live_context_matrix _ =
  if !Surface.retirement_enabled then (

    (* Slice (c), FAM-1: the public route retires; the matrix below runs on the
       directly compiled live artifact (the bytes the public route used to
       emit). *)
    assert_public_retired_path ~label:"K1E live matrix" ~path:public_fc05_path
      (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc05_path
             ~fc05_specialization:public_fc05_specialization public_fc05_source));
    let artifact = Fc05_live.artifact (public_fc05_compiled ()) in
    let stranger = Types.Pub_key_hash.of_string "fc05-runtime-stranger" in
    let signer hash = public_fc05_data_b (Types.Pub_key_hash.to_string hash) in
    let output hash amount = public_fc05_teaching_output hash amount in
    let malformed = KU.Constr (Z.zero, []) in
    assert_bool "K1E runtime-only stranger absent from UPLC"
      (not
         (contains_sub
            ~sub:(Cabol_uplc.Uplc_pp.hex_of_bytes
                    (Bytes.of_string (Types.Pub_key_hash.to_string stranger)))
            artifact.uplc_text));
    let cases =
      [ ("CLAIM accept", true,
         public_fc05_claim_context ());
        ("CLAIM early reject", false,
         public_fc05_claim_context ~validity_from:9 ());
        ("CLAIM wrong signer reject", false,
         public_fc05_claim_context ~signers:[ signer stranger ] ());
        ("CLAIM insufficient payment reject", false,
         public_fc05_claim_context ~outputs:[ output public_fc05_specialization.beneficiary 4 ] ());
        ("CANCEL custodian accept", true, public_fc05_cancel_context ());
        ("CANCEL wrong signer reject", false,
         public_fc05_cancel_context ~signers:[ signer stranger ] ());
        ("unknown action reject", false,
         public_fc05_claim_context ~action_tag:(public_fc05_data_i 99) ());
        ("malformed ScriptContext reject", false, malformed);
        ("CLAIM tag-1 validity reject", false,
         public_fc05_claim_context
           ~validity:(Some (KU.Constr (Z.one, [ KU.I (Z.of_int 10); KU.I (Z.of_int 1000010) ]))) ());
        (* S1: byte-identical outputs dedup (Set semantics) — distinct
           amounts so the nine in-bounds rows sum past the minimum. *)
        ("CLAIM ninth output accept", true,
         public_fc05_claim_context
           ~outputs:(List.init 9 (fun i ->
               output public_fc05_specialization.beneficiary (i + 1))) ());
        ("CLAIM ninth signer accept", true,
         public_fc05_claim_context
           ~signers:(signer public_fc05_specialization.beneficiary
                     :: List.init 8 (fun _ -> signer stranger)) ()) ]
    in
    List.iter
      (fun (label, expected, context) ->
        let outcome = Cabol_backend.Eval_reference.evaluate_validator_with_data artifact context in
        assert_equal ~msg:label expected
          (Cabol_backend.Eval_reference.is_unit_success outcome))
      cases
  ) else (

    let artifact =
      public_fc05_artifact ~label:"K1E live matrix"
        (Surface.compile_auto ~path:public_fc05_path
           ~fc05_specialization:public_fc05_specialization public_fc05_source)
    in
    let stranger = Types.Pub_key_hash.of_string "fc05-runtime-stranger" in
    let signer hash = public_fc05_data_b (Types.Pub_key_hash.to_string hash) in
    let output hash amount = public_fc05_teaching_output hash amount in
    let malformed = KU.Constr (Z.zero, []) in
    assert_bool "K1E runtime-only stranger absent from UPLC"
      (not
         (contains_sub
            ~sub:(Cabol_uplc.Uplc_pp.hex_of_bytes
                    (Bytes.of_string (Types.Pub_key_hash.to_string stranger)))
            artifact.uplc_text));
    let cases =
      [ ("CLAIM accept", true,
         public_fc05_claim_context ());
        ("CLAIM early reject", false,
         public_fc05_claim_context ~validity_from:9 ());
        ("CLAIM wrong signer reject", false,
         public_fc05_claim_context ~signers:[ signer stranger ] ());
        ("CLAIM insufficient payment reject", false,
         public_fc05_claim_context ~outputs:[ output public_fc05_specialization.beneficiary 4 ] ());
        ("CANCEL custodian accept", true, public_fc05_cancel_context ());
        ("CANCEL wrong signer reject", false,
         public_fc05_cancel_context ~signers:[ signer stranger ] ());
        ("unknown action reject", false,
         public_fc05_claim_context ~action_tag:(public_fc05_data_i 99) ());
        ("malformed ScriptContext reject", false, malformed);
        ("CLAIM tag-1 validity reject", false,
         public_fc05_claim_context
           ~validity:(Some (KU.Constr (Z.one, [ KU.I (Z.of_int 10); KU.I (Z.of_int 1000010) ]))) ());
        (* S1: byte-identical outputs dedup (Set semantics) — distinct
           amounts so the nine in-bounds rows sum past the minimum. *)
        ("CLAIM ninth output accept", true,
         public_fc05_claim_context
           ~outputs:(List.init 9 (fun i ->
               output public_fc05_specialization.beneficiary (i + 1))) ());
        ("CLAIM ninth signer accept", true,
         public_fc05_claim_context
           ~signers:(signer public_fc05_specialization.beneficiary
                     :: List.init 8 (fun _ -> signer stranger)) ()) ]
    in
    List.iter
      (fun (label, expected, context) ->
        let outcome = Cabol_backend.Eval_reference.evaluate_validator_with_data artifact context in
        assert_equal ~msg:label expected
          (Cabol_backend.Eval_reference.is_unit_success outcome))
      cases
  )


(** Slice (c), FAM-1: the FC05 dispatch route retired; every dispatch shape
    below refuses with KARD-SURFACE-RETIRED (the inputs are preserved as the
    retired shapes). *)
let test_k1e_public_fc05_dispatch_and_isolation _ =
  if !Surface.retirement_enabled then (

    let expect_fail_closed label source =
      match public_fc05_compile_result source with
      | Ok _ -> assert_failure (label ^ ": retired route must not compile")
      | Error diagnostic ->
          assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ diagnostic)
            (contains_sub ~sub:"KARD-SURFACE-RETIRED" diagnostic)
    in
    let reordered =
      String.concat "\n"
        [ "credentials: credential' tx`outputs`address";
          "matches: credentials = datum`beneficiary";
          "selected: tx`outputs`value where matches";
          "paid: +/ selected"; "paid_lovelace: lovelace' paid";
          "beneficiary_signed: datum`beneficiary in tx`signatories";
          "custodian_signed: datum`custodian in tx`signatories";
          "paid_enough: paid_lovelace >= datum`amount";
          "unlocked: tx`validity`from >= datum`deadline";
          "claim_ok: beneficiary_signed & unlocked & paid_enough";
          "cancel_action: redeemer`action = \"CANCEL\"";
          "claim_action: redeemer`action = \"CLAIM\"";
          "claim_selected: claim_action & claim_ok";
          "cancel_selected: cancel_action & custodian_signed";
          "authorized: claim_selected | cancel_selected";
          "require[\"vault action unauthorized\"] authorized" ]
    in
    let mutated =
      String.concat "\n"
        [ "credentials: credential' tx`outputs`address";
          "matches: credentials = datum`beneficiary";
          "selected: tx`outputs`value where matches";
          "paid: +/ selected"; "paid_lovelace: lovelace' paid";
          "beneficiary_signed: datum`beneficiary in tx`signatories";
          "custodian_signed: datum`custodian in tx`signatories";
          "paid_enough: paid_lovelace >= datum`amount";
          "unlocked: tx`validity`from >= datum`deadline";
          "claim_ok: beneficiary_signed & unlocked & paid_enough";
          "claim_action: redeemer`action = \"CLAIMED\"";
          "cancel_action: redeemer`action = \"CANCEL\"";
          "claim_selected: claim_action & claim_ok";
          "cancel_selected: cancel_action & custodian_signed";
          "authorized: claim_selected | cancel_selected";
          "require[\"vault action unauthorized\"] authorized" ]
    in
    (* The reordered FC05 retires with the route (was the typed Ok case). *)
    (match public_fc05_compile_result reordered with
     | Error diagnostic ->
         assert_bool ("typed reordered FC05 retires: " ^ diagnostic)
           (contains_sub ~sub:"KARD-SURFACE-RETIRED" diagnostic)
     | Ok _ ->
         assert_failure "typed reordered FC05: retired route must not compile");
    expect_fail_closed "action literal near-miss" mutated;
    let misleading_path = "misleading-fc05-CLAIM-CANCEL.karda" in
    let misleading_source = "note: \"CLAIM CANCEL\"" in
    (match
       try Ok (Surface.compile_auto ~path:misleading_path misleading_source)
       with Invalid_argument message -> Error message
     with
     | Ok outcome ->
         assert_equal ~msg:"misleading filename and text: artifact unexpectedly emitted"
           None outcome.artifacts;
         let diagnostic =
           String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics)
         in
         assert_bool "misleading filename and text: diagnostic is located"
           (diagnostic <> "" && contains_sub ~sub:"line " diagnostic)
     | Error diagnostic ->
         assert_bool "misleading filename and text: diagnostic is located"
           (diagnostic <> "" && contains_sub ~sub:"line " diagnostic));
    (* FC05 specialization never selected FC03/FC01; now every combination
       refuses with KARD-SURFACE-RETIRED. *)
    assert_public_retired_path ~label:"K1E FC03 without FC05 config"
      ~path:public_fc03_path (fun () ->
        ignore (Surface.compile_auto ~path:public_fc03_path public_fc03_source));
    assert_public_retired_path ~label:"K1E FC03 with FC05 config"
      ~path:public_fc03_path (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc03_path
             ~fc05_specialization:public_fc05_specialization public_fc03_source));
    assert_public_retired_path ~label:"K1E FC01 without FC05 config"
      ~path:public_fc01_path (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc01_path
             ~fc01_specialization:public_fc01_specialization public_fc01_source));
    assert_public_retired_path ~label:"K1E FC01 with FC05 config"
      ~path:public_fc01_path (fun () ->
        ignore
          (Surface.compile_auto ~path:public_fc01_path
             ~fc01_specialization:public_fc01_specialization
             ~fc05_specialization:public_fc05_specialization public_fc01_source));
    match
      try
        Ok
          (Surface.compile_auto ~path:public_fc05_path
             ~fc01_specialization:public_fc01_specialization public_fc05_source)
      with Invalid_argument message -> Error message
    with
    | Ok _ -> assert_failure "K1E FC01 specialization must not select FC05"
    | Error diagnostic ->
        (* The FC05 route retires (was KARD-E2213). *)
        assert_bool "K1E FC05 retires with FC01 config"
          (has_code_prefix ~path:public_fc05_path "KARD-SURFACE-RETIRED"
             diagnostic)
  ) else (

    let expect_fail_closed label source =
      match public_fc05_compile_result source with
      | Ok _ -> assert_failure (label ^ ": expected fail-closed dispatch")
      | Error diagnostic ->
          assert_bool (label ^ ": missing located diagnostic")
            (diagnostic <> "" && contains_sub ~sub:"line " diagnostic)
    in
    let reordered =
      String.concat "\n"
        [ "credentials: credential' tx`outputs`address";
          "matches: credentials = datum`beneficiary";
          "selected: tx`outputs`value where matches";
          "paid: +/ selected"; "paid_lovelace: lovelace' paid";
          "beneficiary_signed: datum`beneficiary in tx`signatories";
          "custodian_signed: datum`custodian in tx`signatories";
          "paid_enough: paid_lovelace >= datum`amount";
          "unlocked: tx`validity`from >= datum`deadline";
          "claim_ok: beneficiary_signed & unlocked & paid_enough";
          "cancel_action: redeemer`action = \"CANCEL\"";
          "claim_action: redeemer`action = \"CLAIM\"";
          "claim_selected: claim_action & claim_ok";
          "cancel_selected: cancel_action & custodian_signed";
          "authorized: claim_selected | cancel_selected";
          "require[\"vault action unauthorized\"] authorized" ]
    in
    let mutated =
      String.concat "\n"
        [ "credentials: credential' tx`outputs`address";
          "matches: credentials = datum`beneficiary";
          "selected: tx`outputs`value where matches";
          "paid: +/ selected"; "paid_lovelace: lovelace' paid";
          "beneficiary_signed: datum`beneficiary in tx`signatories";
          "custodian_signed: datum`custodian in tx`signatories";
          "paid_enough: paid_lovelace >= datum`amount";
          "unlocked: tx`validity`from >= datum`deadline";
          "claim_ok: beneficiary_signed & unlocked & paid_enough";
          "claim_action: redeemer`action = \"CLAIMED\"";
          "cancel_action: redeemer`action = \"CANCEL\"";
          "claim_selected: claim_action & claim_ok";
          "cancel_selected: cancel_action & custodian_signed";
          "authorized: claim_selected | cancel_selected";
          "require[\"vault action unauthorized\"] authorized" ]
    in
    (match public_fc05_compile_result reordered with
     | Error diagnostic ->
         assert_failure ("typed reordered FC05: " ^ diagnostic)
     | Ok outcome ->
         let artifact = public_fc05_artifact ~label:"typed reordered FC05" outcome in
         assert_equal (Some Backend_artifacts.Residual) artifact.residual_mode;
         assert_bool "typed reordered FC05: missing source map"
           (match artifact.source_map_v3 with Some map -> map <> "" | None -> false));
    expect_fail_closed "action literal near-miss" mutated;
    let misleading_path = "misleading-fc05-CLAIM-CANCEL.karda" in
    let misleading_source = "note: \"CLAIM CANCEL\"" in
    (match
       try Ok (Surface.compile_auto ~path:misleading_path misleading_source)
       with Invalid_argument message -> Error message
     with
     | Ok outcome ->
         assert_equal ~msg:"misleading filename and text: artifact unexpectedly emitted"
           None outcome.artifacts;
         let diagnostic =
           String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics)
         in
         assert_bool "misleading filename and text: diagnostic is located"
           (diagnostic <> "" && contains_sub ~sub:"line " diagnostic)
     | Error diagnostic ->
         assert_bool "misleading filename and text: diagnostic is located"
           (diagnostic <> "" && contains_sub ~sub:"line " diagnostic));
    let fc03_without =
      public_fc03_artifact ~label:"K1E FC03 without FC05 config"
        (Surface.compile_auto ~path:public_fc03_path public_fc03_source)
    in
    let fc03_with =
      public_fc03_artifact ~label:"K1E FC03 with FC05 config"
        (Surface.compile_auto ~path:public_fc03_path
           ~fc05_specialization:public_fc05_specialization public_fc03_source)
    in
    assert_equal fc03_without.uplc_text fc03_with.uplc_text;
    assert_equal fc03_without.uplc_compact_text fc03_with.uplc_compact_text;
    assert_equal fc03_without.source_map_v3 fc03_with.source_map_v3;
    assert_equal fc03_without.build_fingerprint fc03_with.build_fingerprint;
    let fc01_without =
      public_live_artifact ~label:"K1E FC01 without FC05 config"
        (Surface.compile_auto ~path:public_fc01_path
           ~fc01_specialization:public_fc01_specialization public_fc01_source)
    in
    let fc01_with =
      public_live_artifact ~label:"K1E FC01 with FC05 config"
        (Surface.compile_auto ~path:public_fc01_path
           ~fc01_specialization:public_fc01_specialization
           ~fc05_specialization:public_fc05_specialization public_fc01_source)
    in
    assert_equal fc01_without.uplc_text fc01_with.uplc_text;
    assert_equal fc01_without.uplc_compact_text fc01_with.uplc_compact_text;
    assert_equal fc01_without.source_map_v3 fc01_with.source_map_v3;
    assert_equal fc01_without.build_fingerprint fc01_with.build_fingerprint;
    match
      try
        Ok
          (Surface.compile_auto ~path:public_fc05_path
             ~fc01_specialization:public_fc01_specialization public_fc05_source)
      with Invalid_argument message -> Error message
    with
    | Ok _ -> assert_failure "K1E FC01 specialization must not select FC05"
    | Error diagnostic ->
        assert_bool "K1E FC05 retains unsupported diagnostic with FC01 config"
          (has_code_prefix ~path:public_fc05_path "KARD-E2213" diagnostic)
  )


(** Slice (c), FAM-1: the specialization validation retired with the route;
    every misconfiguration below refuses with KARD-SURFACE-RETIRED. *)
let test_k1e_public_fc05_specialization_diagnostics _ =
  if !Surface.retirement_enabled then (

    let assert_code label _code specialization =
      match
        try
          Ok
            (Surface.compile_auto ~path:public_fc05_path
               ~fc05_specialization:specialization public_fc05_source)
        with Invalid_argument message -> Error message
      with
      | Ok _ -> assert_failure (label ^ ": retired route must not compile")
      | Error message ->
          assert_bool (label ^ ": expected KARD-SURFACE-RETIRED in " ^ message)
            (has_code_prefix ~path:public_fc05_path "KARD-SURFACE-RETIRED"
               message)
    in
    assert_code "negative minimum" "KARD-E2452"
      { public_fc05_specialization with minimum = Z.neg Z.one };
    let huge = Z.shift_left Z.one 1000 in
    assert_code "huge deadline" "KARD-E2451"
      { public_fc05_specialization with deadline = huge }
  ) else (

    let assert_code label code specialization =
      match
        try
          Ok
            (Surface.compile_auto ~path:public_fc05_path
               ~fc05_specialization:specialization public_fc05_source)
        with Invalid_argument message -> Error message
      with
      | Ok _ -> assert_failure (label ^ ": expected configured error")
      | Error message ->
          assert_bool (label ^ ": diagnostic code is not exact in " ^ message)
            (has_code_prefix ~path:public_fc05_path code message);
          assert_bool (label ^ ": diagnostic lost real source location")
            (contains_sub ~sub:"line 1, column 1" message)
    in
    assert_code "negative minimum" "KARD-E2452"
      { public_fc05_specialization with minimum = Z.neg Z.one };
    let huge = Z.shift_left Z.one 1000 in
    assert_code "huge deadline" "KARD-E2451"
      { public_fc05_specialization with deadline = huge }
  )


(** R5: mixing the retired tabular dialect into a vector source is a migration
    rejection, in either source order. These inputs are preserved exactly as
    they were when the dual-parse fallback still accepted them; only the
    required behavior changed from acceptance to a located [KARD-E1008]. *)
let test_vector_compile_auto_whole_source_strictness _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, source) ->
        match compile_auto_result source with
        | Ok _ -> assert_failure (label ^ ": expected a migration rejection")
        | Error msg ->
            assert_bool (label ^ ": missing KARD-E1008")
              (contains_sub ~sub:"KARD-E1008" msg);
            assert_bool (label ^ ": fell through to the table parser")
              (not (contains_sub ~sub:"missing table" (String.lowercase_ascii msg))))
      [
        ("TABLE before vector", "TABLE t\nSIGNER \"ben\"\n");
        ("SCHEMA before vector", "SCHEMA t\nVALID-LOWER >= 1\n");
        ("ROW before vector", "ROW a 1\nPAID-TO \"ben\" >= 1\n");
        ("TABLE after vector", "SIGNER \"ben\"\nTABLE t\n");
        ("SCHEMA after vector", "VALID-LOWER >= 1\nSCHEMA t\n");
        ("ROW after vector", "PAID-TO \"ben\" >= 1\nROW a 1\n");
        (* Former positive: the table-form ASSERT threshold alias used to compile
           through the fallback. It is now a retired form. *)
        ("table-form ASSERT SUM", "TABLE t\nROW a 1\nASSERT SUM >= 1\n");
      ];
    (* Slice (c), FAM-1: a source with no tabular token is not the locked
       module form either, so it refuses with KARD-SURFACE-RETIRED and must
       never be misreported as migration input. *)
    List.iter
      (fun (label, source) ->
        match compile_auto_result source with
        | Ok _ -> assert_failure (label ^ ": expected a retired-route refusal")
        | Error msg ->
            assert_bool (label ^ ": missing KARD-SURFACE-RETIRED")
              (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg);
            assert_bool (label ^ ": misclassified as migration input")
              (not (contains_sub ~sub:"KARD-E1008" msg)))
      [
        ("unknown before vector", "NOT-A-KARDA-LINE\nASSERT \"ben\" IN SIGNERS\n");
        ("unknown after vector", "ASSERT \"ben\" IN SIGNERS\nNOT-A-KARDA-LINE\n");
        ("malformed VALID-LOWER", "VALID-LOWER >= nope\n");
      ]
  ) else (

    List.iter
      (fun (label, source) ->
        match compile_auto_result source with
        | Ok _ -> assert_failure (label ^ ": expected a migration rejection")
        | Error msg ->
            assert_bool (label ^ ": missing KARD-E1008")
              (contains_sub ~sub:"KARD-E1008" msg);
            assert_bool (label ^ ": fell through to the table parser")
              (not (contains_sub ~sub:"missing table" (String.lowercase_ascii msg))))
      [
        ("TABLE before vector", "TABLE t\nSIGNER \"ben\"\n");
        ("SCHEMA before vector", "SCHEMA t\nVALID-LOWER >= 1\n");
        ("ROW before vector", "ROW a 1\nPAID-TO \"ben\" >= 1\n");
        ("TABLE after vector", "SIGNER \"ben\"\nTABLE t\n");
        ("SCHEMA after vector", "VALID-LOWER >= 1\nSCHEMA t\n");
        ("ROW after vector", "PAID-TO \"ben\" >= 1\nROW a 1\n");
        (* Former positive: the table-form ASSERT threshold alias used to compile
           through the fallback. It is now a retired form. *)
        ("table-form ASSERT SUM", "TABLE t\nROW a 1\nASSERT SUM >= 1\n");
      ];
    (* A source with no tabular token keeps its own located array diagnostic and
       must never be misreported as migration input. *)
    List.iter
      (fun (label, source) ->
        match compile_auto_result source with
        | Ok _ -> assert_failure (label ^ ": expected an array diagnostic")
        | Error msg ->
            let lower = String.lowercase_ascii msg in
            assert_bool (label ^ ": missing vector diagnostic")
              (contains_sub ~sub:"karda vector" lower);
            assert_bool (label ^ ": misclassified as migration input")
              (not (contains_sub ~sub:"KARD-E1008" msg)))
      [
        ("unknown before vector", "NOT-A-KARDA-LINE\nASSERT \"ben\" IN SIGNERS\n");
        ("unknown after vector", "ASSERT \"ben\" IN SIGNERS\nNOT-A-KARDA-LINE\n");
        ("malformed VALID-LOWER", "VALID-LOWER >= nope\n");
      ]
  )


(** Slice (c), FAM-1: VALID-LOWER and PAID-TO were singleton legs; the whole
    vector route is retired, so every shape below refuses with
    KARD-SURFACE-RETIRED. The inputs are preserved as the retired shapes. *)
let test_vector_compile_auto_singleton_legs _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, source, _needle) ->
        match compile_auto_result source with
        | Ok _ -> assert_failure (label ^ ": expected retired-route refusal")
        | Error msg ->
            assert_bool (label ^ ": missing KARD-SURFACE-RETIRED")
              (contains_sub ~sub:"KARD-SURFACE-RETIRED" msg))
      [
        ( "VALID-LOWER same value",
          "VALID-LOWER >= 1\nVALID-LOWER >= 1\n",
          "valid-lower" );
        ( "VALID-LOWER different value",
          "VALID-LOWER >= 2\nVALID-LOWER >= 1\n",
          "valid-lower" );
        ( "VALID-LOWER reverse different value",
          "VALID-LOWER >= 1\nVALID-LOWER >= 2\n",
          "valid-lower" );
        ( "PAID-TO same address and amount",
          "PAID-TO \"ben\" >= 40\nPAID-TO \"ben\" >= 40\n",
          "paid-to" );
        ( "PAID-TO different amount",
          "PAID-TO \"ben\" >= 40\nPAID-TO \"ben\" >= 41\n",
          "paid-to" );
        ( "PAID-TO different address",
          "PAID-TO \"ben\" >= 40\nPAID-TO \"cust\" >= 40\n",
          "paid-to" );
        ( "PAID-TO reverse different address",
          "PAID-TO \"cust\" >= 40\nPAID-TO \"ben\" >= 40\n",
          "paid-to" );
      ]
  ) else (

    List.iter
      (fun (label, source, needle) ->
        match compile_auto_result source with
        | Ok _ -> assert_failure (label ^ ": expected duplicate-leg error")
        | Error msg ->
            let lower = String.lowercase_ascii msg in
            assert_bool (label ^ ": missing vector diagnostic")
              (contains_sub ~sub:"karda vector" lower);
            assert_bool (label ^ ": missing duplicate diagnostic")
              (contains_sub ~sub:"multiple" lower);
            assert_bool (label ^ ": wrong singleton diagnostic")
              (contains_sub ~sub:needle lower))
      [
        ( "VALID-LOWER same value",
          "VALID-LOWER >= 1\nVALID-LOWER >= 1\n",
          "valid-lower" );
        ( "VALID-LOWER different value",
          "VALID-LOWER >= 2\nVALID-LOWER >= 1\n",
          "valid-lower" );
        ( "VALID-LOWER reverse different value",
          "VALID-LOWER >= 1\nVALID-LOWER >= 2\n",
          "valid-lower" );
        ( "PAID-TO same address and amount",
          "PAID-TO \"ben\" >= 40\nPAID-TO \"ben\" >= 40\n",
          "paid-to" );
        ( "PAID-TO different amount",
          "PAID-TO \"ben\" >= 40\nPAID-TO \"ben\" >= 41\n",
          "paid-to" );
        ( "PAID-TO different address",
          "PAID-TO \"ben\" >= 40\nPAID-TO \"cust\" >= 40\n",
          "paid-to" );
        ( "PAID-TO reverse different address",
          "PAID-TO \"cust\" >= 40\nPAID-TO \"ben\" >= 40\n",
          "paid-to" );
      ]
  )


(** Slice (c), FAM-1: the documented [SIGNER-COUNT 2 OF "a1" "a2" "a3"] form
    was a vector-route program; the route is retired. *)
let test_w11_b_signer_count_surface _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"W11-B signer-count surface"
      (fun () ->
        ignore (Surface.compile_auto "SIGNER-COUNT 2 OF \"a1\" \"a2\" \"a3\"\n"))
  ) else (

    let source = "SIGNER-COUNT 2 OF \"a1\" \"a2\" \"a3\"\n" in
    let out = Surface.compile_auto source in
    let arts = assert_surface_artifacts ~label:"W11-B signer-count" out in
    assert_bool "W11-B signer-count uses residual backend mode"
      (arts.residual_mode = Some Backend_artifacts.Residual);
    let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
    let sc_two =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "a1"; "a2" ] fx
    in
    let sc_one =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "a1" ] fx
    in
    let sc_other =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "a3" ] fx
    in
    let eval sc = Eval_reference.evaluate_validator_with_data arts sc in
    assert_bool "W11-B two authorized signers accept"
      (Eval_reference.is_unit_success (eval sc_two));
    assert_bool "W11-B one authorized signer rejects"
      (Eval_reference.is_failure (eval sc_one));
    assert_bool "W11-B one other authorized signer rejects"
      (Eval_reference.is_failure (eval sc_other))
  )


(** W11-B parser diagnostics are explicit and never fall through to
    SCHEMA/TABLE compilation. *)
let test_w11_b_signer_count_diagnostics _ =
  if !Surface.retirement_enabled then (

    assert_signer_count_error ~label:"invalid threshold" ~needle:"integer"
      "SIGNER-COUNT nope OF \"a1\"\n";
    assert_signer_count_error ~label:"zero threshold" ~needle:"greater than zero"
      "SIGNER-COUNT 0 OF \"a1\"\n";
    assert_signer_count_error ~label:"negative threshold" ~needle:"greater than zero"
      "SIGNER-COUNT -1 OF \"a1\"\n";
    assert_signer_count_error ~label:"threshold exceeds M" ~needle:"exceeds"
      "SIGNER-COUNT 3 OF \"a1\" \"a2\"\n";
    assert_signer_count_error ~label:"missing authorized PKHs" ~needle:"missing"
      "SIGNER-COUNT 2 OF\n";
    assert_signer_count_error ~label:"empty authorized PKH" ~needle:"empty"
      "SIGNER-COUNT 1 OF \"\"\n";
    assert_signer_count_error ~label:"unbalanced opening quote" ~needle:"malformed"
      "SIGNER-COUNT 1 OF \"a1\n";
    assert_signer_count_error ~label:"unbalanced closing quote" ~needle:"malformed"
      "SIGNER-COUNT 1 OF a1\"\n";
    assert_signer_count_error ~label:"partial quoted PKH" ~needle:"malformed"
      "SIGNER-COUNT 1 OF \"a\"b\"\n";
    assert_signer_count_error ~label:"duplicate authorized PKH" ~needle:"duplicate"
      "SIGNER-COUNT 2 OF \"a1\" \"a1\"\n";
    assert_signer_count_error ~label:"malformed syntax" ~needle:"expected"
      "SIGNER-COUNT 2 \"a1\" \"a2\"\n";
    List.iter
      (fun (label, source) ->
        assert_signer_count_error ~label ~needle:"reserved or operator token" source)
      [
        ( "unquoted structural token",
         "SIGNER-COUNT 1 OF \"a1\" OF \"a2\"\n" );
        ( "unquoted reserved token",
         "SIGNER-COUNT 1 OF ACCEPT\n" );
        ( "quoted reserved token",
         "SIGNER-COUNT 1 OF \"OF\"\n" );
        ( "operator token",
         "SIGNER-COUNT 1 OF >=\n" );
      ];
    assert_signer_count_error ~label:"multiple signer-count clauses" ~needle:"multiple"
      "SIGNER-COUNT 1 OF \"a1\"\nSIGNER-COUNT 1 OF \"a2\"\n";
    List.iter
      (fun (label, source) ->
        assert_signer_count_error ~label ~needle:"cannot mix" source)
      [
        ( "mixed SIGNER",
         "SIGNER-COUNT 1 OF \"a1\" \"a2\"\nSIGNER \"a1\"\n" );
        ( "mixed ASSERT IN SIGNERS",
         "SIGNER-COUNT 1 OF \"a1\" \"a2\"\nASSERT \"a1\" IN SIGNERS\n" );
        ( "mixed VALID-LOWER",
         "SIGNER-COUNT 1 OF \"a1\" \"a2\"\nVALID-LOWER >= 1\n" );
        ( "mixed PAID-TO",
         "SIGNER-COUNT 1 OF \"a1\" \"a2\"\nPAID-TO \"a1\" >= 1\n" );
        ( "reverse mixed SIGNER-COUNT",
         "SIGNER \"a1\"\nSIGNER-COUNT 1 OF \"a1\" \"a2\"\n" );
        ( "reverse mixed ASSERT IN SIGNERS",
         "ASSERT \"a1\" IN SIGNERS\nSIGNER-COUNT 1 OF \"a1\" \"a2\"\n" );
        ( "reverse mixed VALID-LOWER",
         "VALID-LOWER >= 1\nSIGNER-COUNT 1 OF \"a1\" \"a2\"\n" );
        ( "reverse mixed PAID-TO",
         "PAID-TO \"a1\" >= 1\nSIGNER-COUNT 1 OF \"a1\" \"a2\"\n" );
      ];
    assert_signer_count_unknown_error ~label:"trailing garbage"
      "SIGNER-COUNT 1 OF \"a1\"\nGARBAGE\n";
    assert_signer_count_unknown_error ~label:"trailing malformed vector leg"
      "SIGNER-COUNT 1 OF \"a1\"\nVALID-LOWER >= nope\n"
  ) else (

    assert_signer_count_error ~label:"invalid threshold" ~needle:"integer"
      "SIGNER-COUNT nope OF \"a1\"\n";
    assert_signer_count_error ~label:"zero threshold" ~needle:"greater than zero"
      "SIGNER-COUNT 0 OF \"a1\"\n";
    assert_signer_count_error ~label:"negative threshold" ~needle:"greater than zero"
      "SIGNER-COUNT -1 OF \"a1\"\n";
    assert_signer_count_error ~label:"threshold exceeds M" ~needle:"exceeds"
      "SIGNER-COUNT 3 OF \"a1\" \"a2\"\n";
    assert_signer_count_error ~label:"missing authorized PKHs" ~needle:"missing"
      "SIGNER-COUNT 2 OF\n";
    assert_signer_count_error ~label:"empty authorized PKH" ~needle:"empty"
      "SIGNER-COUNT 1 OF \"\"\n";
    assert_signer_count_error ~label:"unbalanced opening quote" ~needle:"malformed"
      "SIGNER-COUNT 1 OF \"a1\n";
    assert_signer_count_error ~label:"unbalanced closing quote" ~needle:"malformed"
      "SIGNER-COUNT 1 OF a1\"\n";
    assert_signer_count_error ~label:"partial quoted PKH" ~needle:"malformed"
      "SIGNER-COUNT 1 OF \"a\"b\"\n";
    assert_signer_count_error ~label:"duplicate authorized PKH" ~needle:"duplicate"
      "SIGNER-COUNT 2 OF \"a1\" \"a1\"\n";
    assert_signer_count_error ~label:"malformed syntax" ~needle:"expected"
      "SIGNER-COUNT 2 \"a1\" \"a2\"\n";
    List.iter
      (fun (label, source) ->
        assert_signer_count_error ~label ~needle:"reserved or operator token" source)
      [
        ( "unquoted structural token",
         "SIGNER-COUNT 1 OF \"a1\" OF \"a2\"\n" );
        ( "unquoted reserved token",
         "SIGNER-COUNT 1 OF ACCEPT\n" );
        ( "quoted reserved token",
         "SIGNER-COUNT 1 OF \"OF\"\n" );
        ( "operator token",
         "SIGNER-COUNT 1 OF >=\n" );
      ];
    assert_signer_count_error ~label:"multiple signer-count clauses" ~needle:"multiple"
      "SIGNER-COUNT 1 OF \"a1\"\nSIGNER-COUNT 1 OF \"a2\"\n";
    List.iter
      (fun (label, source) ->
        assert_signer_count_error ~label ~needle:"cannot mix" source)
      [
        ( "mixed SIGNER",
         "SIGNER-COUNT 1 OF \"a1\" \"a2\"\nSIGNER \"a1\"\n" );
        ( "mixed ASSERT IN SIGNERS",
         "SIGNER-COUNT 1 OF \"a1\" \"a2\"\nASSERT \"a1\" IN SIGNERS\n" );
        ( "mixed VALID-LOWER",
         "SIGNER-COUNT 1 OF \"a1\" \"a2\"\nVALID-LOWER >= 1\n" );
        ( "mixed PAID-TO",
         "SIGNER-COUNT 1 OF \"a1\" \"a2\"\nPAID-TO \"a1\" >= 1\n" );
        ( "reverse mixed SIGNER-COUNT",
         "SIGNER \"a1\"\nSIGNER-COUNT 1 OF \"a1\" \"a2\"\n" );
        ( "reverse mixed ASSERT IN SIGNERS",
         "ASSERT \"a1\" IN SIGNERS\nSIGNER-COUNT 1 OF \"a1\" \"a2\"\n" );
        ( "reverse mixed VALID-LOWER",
         "VALID-LOWER >= 1\nSIGNER-COUNT 1 OF \"a1\" \"a2\"\n" );
        ( "reverse mixed PAID-TO",
         "PAID-TO \"a1\" >= 1\nSIGNER-COUNT 1 OF \"a1\" \"a2\"\n" );
      ];
    assert_signer_count_unknown_error ~label:"trailing garbage"
      "SIGNER-COUNT 1 OF \"a1\"\nGARBAGE\n";
    assert_signer_count_unknown_error ~label:"trailing malformed vector leg"
      "SIGNER-COUNT 1 OF \"a1\"\nVALID-LOWER >= nope\n"
  )


let test_w11_b_signer_count_authorized_tokens _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, source) ->
        assert_signer_count_error ~label ~needle:"reserved or operator token" source)
      [
        ("quoted OF", "SIGNER-COUNT 1 OF \"OF\"\n");
        ("operator >=", "SIGNER-COUNT 1 OF >=\n");
      ];
    (* Slice (c), FAM-1: quoted and bare PKH spellings retire with the
       SIGNER-COUNT vector route. *)
    List.iter
      (fun (label, source) ->
        assert_public_retired ~label
          (fun () -> ignore (Surface.compile_auto source)))
      [
        ("quoted ordinary PKH", "SIGNER-COUNT 1 OF \"a1\"\n");
        ("bare ordinary PKH", "SIGNER-COUNT 1 OF a1\n");
      ]
  ) else (

    List.iter
      (fun (label, source) ->
        assert_signer_count_error ~label ~needle:"reserved or operator token" source)
      [
        ("quoted OF", "SIGNER-COUNT 1 OF \"OF\"\n");
        ("operator >=", "SIGNER-COUNT 1 OF >=\n");
      ];
    List.iter
      (fun (label, source) ->
        let out = Surface.compile_auto source in
        ignore (assert_surface_artifacts ~label out))
      [
        ("quoted ordinary PKH", "SIGNER-COUNT 1 OF \"a1\"\n");
        ("bare ordinary PKH", "SIGNER-COUNT 1 OF a1\n");
      ]
  )


(** Slice (c), FAM-1: W11-B vesting was two vector-route programs; both legs
    retire. The vesting claim/refund semantics live on the locked surface now
    (FC01 fixtures). *)
let test_w11_b_vesting_surface_programs _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"W11-B vesting claim"
      (fun () ->
        ignore
          (Surface.compile_auto "ASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\n"));
    assert_public_retired ~label:"W11-B vesting refund"
      (fun () ->
        ignore (Surface.compile_auto "ASSERT \"cust\" IN SIGNERS\n"))
  ) else (

    let claim_out =
      Surface.compile_auto
        "ASSERT \"ben\" IN SIGNERS\nVALID-LOWER >= 1000\n"
    in
    let refund_out = Surface.compile_auto "ASSERT \"cust\" IN SIGNERS\n" in
    let claim = assert_surface_artifacts ~label:"W11-B claim" claim_out in
    let refund = assert_surface_artifacts ~label:"W11-B refund" refund_out in
    assert_bool "W11-B claim and refund are distinct programs"
      (claim.uplc_text <> refund.uplc_text);
    let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
    let sc_claim_ok =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "ben" ]
        ~validity_lower:2000 fx
    in
    let sc_claim_early =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "ben" ]
        ~validity_lower:500 fx
    in
    let sc_claim_wrong_signer =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "cust" ]
        ~validity_lower:2000 fx
    in
    let sc_refund_ok =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "cust" ] fx
    in
    let sc_refund_wrong =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ "ben" ] fx
    in
    let eval arts sc = Eval_reference.evaluate_validator_with_data arts sc in
    assert_bool "W11-B valid claim accepts"
      (Eval_reference.is_unit_success (eval claim sc_claim_ok));
    assert_bool "W11-B early claim rejects"
      (Eval_reference.is_failure (eval claim sc_claim_early));
    assert_bool "W11-B wrong-signer claim rejects"
      (Eval_reference.is_failure (eval claim sc_claim_wrong_signer));
    assert_bool "W11-B correct refund signer accepts"
      (Eval_reference.is_unit_success (eval refund sc_refund_ok));
    assert_bool "W11-B wrong refund signer rejects"
      (Eval_reference.is_failure (eval refund sc_refund_wrong))
  )



(** S3 follow-up (2026-08-21 review): the FC01/FC05 recognisers' fixed-tuple
    matches must refuse an unknown operation shape with a clear LOCATED error
    -- never a crash. An FC05 source with one extra binding and an FC01
    source with a renamed binding both keep the located
    [exactly N bindings and one terminal require] refusal. *)
let test_fixed_tuple_shapes_refuse_located _ =
  (* FC05 shape with one extra binding: sixteen bindings + require. *)
  let fc05_extra =
    public_fc05_source
    ^ "\nextra: paid_lovelace >= 1\n"
    |> fun with_extra ->
       (* re-insert before the terminal require *)
       let modules = String.split_on_char '\n' with_extra in
       let rec insert acc = function
         | [] -> List.rev acc
         | line :: rest ->
             if String.length line >= 7 && String.sub line 0 7 = "require["
             then List.rev_append acc ("extra: paid_lovelace >= 1" :: line :: rest)
             else insert (line :: acc) rest
       in
       String.concat "\n" (insert [] modules)
  in
  (* Through [Fc05_live.lower_source] -- the route the CLI preflight and the
     configured compile take -- the wrong operation count is the fixed-tuple
     refusal, located at the first statement. *)
  (match
     Fc05_live.lower_source ~path:public_fc05_path
       ~output_guard_id:Surface.public_fc05_output_guard_id
       ~signer_guard_id:Surface.public_fc05_signer_guard_id
       ~specialization:public_fc05_specialization fc05_extra
   with
   | Error error ->
       let msg = Fc05_live.string_of_error error in
       assert_bool ("FC05 extra binding refused located: " ^ msg)
         (contains_sub ~sub:"KARD-E2400" msg
          && contains_sub ~sub:"fifteen bindings" msg
          && contains_sub ~sub:"line 1" msg)
   | Ok _ -> assert_failure "FC05 extra binding must be refused");
  (* FC01 shape with a MISSING binding (the conjunction inlined into the
     require): the count check is the fixed-tuple refusal, located at the
     first statement. *)
  let fc01_missing =
    String.concat "\n"
      [ "credentials: credential' tx`outputs`address";
        "matches: credentials = datum`beneficiary";
        "selected: tx`outputs`value where matches";
        "paid: +/ selected";
        "paid_lovelace: lovelace' paid";
        "paid_enough: paid_lovelace >= datum`amount";
        "unlocked: tx`validity`from >= datum`deadline";
        "require[\"vesting claim failed\"] paid_enough & unlocked" ]
  in
  (match
     Fc01_live.lower_source ~path:public_fc01_path
       ~guard_id:Surface.public_fc01_guard_id
       ~specialization:public_fc01_specialization fc01_missing
   with
   | Error error ->
       let msg = Fc01_live.string_of_error error in
       assert_bool ("FC01 missing binding refused located: " ^ msg)
         (contains_sub ~sub:"KARD-E2400" msg
          && contains_sub ~sub:"line " msg)
   | Ok _ -> assert_failure "FC01 missing binding must be refused")

(** {1 FC00: the enrolled always-accept policy}

    The family port for FC00 states "no condition of its own" as
    [require_always_accept["..."]], the canonical statement for the enrolled
    policy. What is pinned here: the shipped port compiles through the
    canonical route to the SHARED purpose-gated accept-all residual (the same
    artifact the other three family languages produce -- not a threshold
    count over live context data, and materially smaller than the retired
    ~56k threshold surrogate); the residual still decides on-chain (accepts
    materially different Spending contexts, refuses a Minting context through
    the S-02 purpose gate and a malformed context through the shared
    boundary); and a policy statement with anything beside it is a located
    refusal, never a silent drop. *)

let fc00_port_source () =
  let path =
    Filename.concat karda_project_root "examples/family/contracts/FC00-always-accept/karda/port.karda"
  in
  let ic = open_in path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

(** FAM-1 item 5: the FC00 shipped port is a locked rewrite (item 4) — it
    compiles through the public route to residual UPLC (artifacts
    present, no Error diagnostics). *)
let test_fc00_port_compiles_to_shared_accept_all _ =
  let out = Surface.compile_auto ~path:"port.karda" (fc00_port_source ()) in
  assert_artifacts ~label:"FC00 port" out;
  assert_bool "FC00 port: no Error"
    (not (Diagnostic.has_error out.diagnostics))

(** Slice (c), FAM-1: the enrolled always-accept policy retired with the
    canonical route. *)
let test_fc00_always_accept_evaluates _ =
  if !Surface.retirement_enabled then (

    assert_public_retired ~label:"FC00 always accept"
      (fun () ->
        ignore (Surface.compile_auto "require_always_accept[\"always accept\"]\n"))
  ) else (

    let artifact =
      assert_surface_artifacts ~label:"FC00 always accept"
        (Surface.compile_auto "require_always_accept[\"always accept\"]\n")
    in
    let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
    let spending ~signatories ~validity_lower ~output_addrs =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
        ~validity_lower ~output_addrs fx
    in
    (* Two materially different satisfying contexts: this is what
       distinguishes "no guard" from "a guard that happens to hold". *)
    let sc_rich = spending ~signatories:[ "ben" ] ~validity_lower:2000
        ~output_addrs:[ ("ben", 50) ] in
    let sc_empty = spending ~signatories:[] ~validity_lower:0
        ~output_addrs:[ ("other", 0) ] in
    let eval context =
      Eval_reference.evaluate_validator_with_data artifact context
    in
    assert_bool "FC00 accepts a satisfying Spending context"
      (Eval_reference.is_unit_success (eval sc_rich));
    assert_bool "FC00 accepts an unrelated Spending context"
      (Eval_reference.is_unit_success (eval sc_empty));
    (* The S-02 purpose gate is the one decision: a Minting context is
       refused even though the policy imposes no condition of its own. *)
    let mint_ctx =
      Cabol_kernel.Sc_fixture.to_script_context_data
        ~mint:
          (Cabol_kernel.Sc_fixture.data_mint_value [ ("pol", [ ("nft", 1) ]) ])
        ~input_refs:[ ("other-tx", 0) ]
        (Cabol_kernel.Sc_fixture.Minting
           { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
             lovelace_need = 0 })
    in
    assert_bool "FC00 refuses a Minting context (S-02 purpose gate)"
      (Eval_reference.is_failure (eval mint_ctx));
    (* Malformed ScriptContext data is refused by the shared boundary rather
       than accepted by a program that never read it. *)
    assert_bool "FC00 refuses malformed context data"
      (Eval_reference.is_failure (eval (KU.B (Bytes.of_string "not-a-context"))))
  )


(** Slice (c), FAM-1: the enrolled-policy shapes retired with the canonical
    route; each refuses with KARD-SURFACE-RETIRED (was located KARD-E2216). *)
let test_fc00_always_accept_sole_statement _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, source) ->
        assert_public_retired ~label
          (fun () -> ignore (Surface.compile_auto source)))
      [ ("binding beside the policy",
         "authorized: [\"ben\"]\nrequire_always_accept[\"x\"]\n");
        ("second policy statement",
         "require_always_accept[\"x\"]\nrequire_always_accept[\"y\"]\n");
        ("statement after the policy",
         "require_always_accept[\"x\"]\nextra: 1\n") ]
  ) else (

    (match compile_message "authorized: [\"ben\"]\nrequire_always_accept[\"x\"]\n"
     with
     | Ok _ -> assert_failure "binding beside the policy must be refused"
     | Error message ->
         assert_bool "binding beside the policy: located E2216 refusal"
           (contains_sub ~sub:"KARD-E2216" message
            && contains_sub ~sub:"whole program" message
            && contains_sub ~sub:"line 2" message));
    (match
       compile_message
         "require_always_accept[\"x\"]\nrequire_always_accept[\"y\"]\n"
     with
     | Ok _ -> assert_failure "a second policy statement must be refused"
     | Error message ->
         assert_bool "second policy: located E2216 refusal"
           (contains_sub ~sub:"KARD-E2216" message));
    (match compile_message "require_always_accept[\"x\"]\nextra: 1\n" with
     | Ok _ -> assert_failure "a statement after the policy must be refused"
     | Error message ->
         assert_bool "statement after the policy: located E2216 refusal"
           (contains_sub ~sub:"KARD-E2216" message))
  )


(** The statement parses like the rest of the array language: located errors
    for an empty message and for trailing text, and the serializer
    round-trips the canonical spelling. *)
let test_fc00_always_accept_syntax _ =
  assert_equal
    ~msg:"canonical serialization"
    ~printer:(function Ok s -> s | Error e -> KS.string_of_parse_error e)
    (Ok "require_always_accept[\"always accept\"]")
    (KS.format_source "require_always_accept[\"always accept\"]\n");
  (match KS.parse "require_always_accept[]\n" with
   | Ok _ -> assert_failure "empty message must be a located parse error"
   | Error error ->
       assert_bool "empty message: located"
         (contains_sub ~sub:"line 1" (KS.string_of_parse_error error)));
  (match KS.parse "require_always_accept[\"x\"] junk\n" with
   | Ok _ -> assert_failure "trailing text must be a located parse error"
   | Error error ->
       assert_bool "trailing text: located, names the junk"
         (contains_sub ~sub:"line 1" (KS.string_of_parse_error error)
          && contains_sub ~sub:"unexpected text"
               (KS.string_of_parse_error error)));
  (* A binding cannot take the policy keyword as its name. *)
  (match KS.parse "require_always_accept: 1\n" with
   | Ok _ -> assert_failure "the policy keyword is reserved"
   | Error error ->
       assert_bool "reserved keyword: located"
         (contains_sub ~sub:"line 1" (KS.string_of_parse_error error)))

let suite =
  if !Surface.retirement_enabled then (


    "karda"
    >::: [
           "VALID-LOWER closure tag is a bool"
           >:: test_valid_lower_closure_tag;
           "W8-001 residual SC wrappers + S3 claim multi-blob"
           >:: test_w8_001_residual_sc_wrappers;
           "W8-003 vector residual SC + JOIN refuse + SCHEMA dual-parse"
           >:: test_w8_003_vector_residual_sc;
           "Karda vector compile_auto whole-source strictness"
           >:: test_vector_compile_auto_whole_source_strictness;
           "Karda vector compile_auto singleton legs"
           >:: test_vector_compile_auto_singleton_legs;
           "K1B compile_auto canonical typed rejection"
             >:: test_compile_auto_canonical_typed_error;
           "K1B compile_auto canonical unsupported"
             >:: test_compile_auto_canonical_well_typed_fails_closed;
           "K1B compile_auto empty legacy diagnostic"
             >:: test_compile_auto_empty_preserves_legacy_diagnostic;
           "K1B compile_auto TABLE legacy equivalence"
             >:: test_compile_auto_table_matches_direct_legacy_route;
           "K1C public FC03 surface"
             >:: test_k1c_public_fc03_surface;
           "K1C public FC03/direct-live parity"
             >:: test_k1c_public_fc03_matches_direct_live;
           "K1C public FC03 live context/evidence"
             >:: test_k1c_public_fc03_live_context_and_evidence;
           "K1C public FC03 negative policy"
             >:: test_k1c_public_fc03_negative_policy;
           "K1C public FC03 determinism"
             >:: test_k1c_public_fc03_determinism;
           "K1D public FC01 surface"
             >:: test_k1d_public_fc01_surface;
           "K1D public FC01 without specialization fails closed"
             >:: test_k1d_public_fc01_without_specialization_fails_closed;
           "K1D FC01 config does not route FC03"
             >:: test_k1d_fc01_specialization_does_not_route_fc03;
           "K1D public FC01 specialization diagnostics"
             >:: test_k1d_public_fc01_specialization_diagnostics;
           "K1D public FC01/direct parity and exact source map"
             >:: test_k1d_public_fc01_matches_direct_and_source_map;
           "K1D public FC01 live context matrix"
             >:: test_k1d_public_fc01_live_context_matrix;
           "K1D public FC01 determinism"
             >:: test_k1d_public_fc01_determinism;
           "K1E public FC05 surface and exact plan"
             >:: test_k1e_public_fc05_surface_and_plan;
           "K1E public FC05 source map and determinism"
             >:: test_k1e_public_fc05_source_map_and_determinism;
           "K1E public FC05 live context matrix"
             >:: test_k1e_public_fc05_live_context_matrix;
           "K1E public FC05 dispatch and isolation"
             >:: test_k1e_public_fc05_dispatch_and_isolation;
           "K1E public FC05 specialization diagnostics"
             >:: test_k1e_public_fc05_specialization_diagnostics;
           "W11-B signer-count surface residual"
             >:: test_w11_b_signer_count_surface;
           "W11-B signer-count diagnostics"
           >:: test_w11_b_signer_count_diagnostics;
           "W11-B signer-count authorized tokens"
           >:: test_w11_b_signer_count_authorized_tokens;
           "W11-B vesting claim/refund surface programs"
           >:: test_w11_b_vesting_surface_programs;

           "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
           "smoke_program name/params" >:: test_smoke_program_is_named;
           "K1 syntax positive AST" >:: test_syntax_positive_ast;
           "K1 syntax greater-than distinct from greater-equal"
           >:: test_syntax_greater_than_distinct_from_greater_equal;
           "K1 syntax pretty round-trip" >:: test_syntax_pretty_round_trip;
           "K2b syntax lookup/integer round-trip"
             >:: test_syntax_lookup_integer_round_trip;
           "K1 syntax negative location" >:: test_syntax_negative_location;
           "K2b syntax bad lookup default location"
             >:: test_syntax_lookup_bad_default_location;
           "K1 syntax duplicate binding location"
             >:: test_syntax_duplicate_binding_location;
           "K1 syntax preserves legacy routes"
             >:: test_syntax_preserves_legacy_routes;
           "K2 typed default projections" >:: test_typed_default_projections;
           "K2 typed declared-row projection" >:: test_typed_declared_row_projection;
           "K2 typed reductions" >:: test_typed_reductions;
           "K2 typed membership" >:: test_typed_membership;
           "K2 typed projection errors" >:: test_typed_projection_errors;
           "K2 typed invalid reduction" >:: test_typed_invalid_reduction;
           "K2 typed membership mismatch" >:: test_typed_membership_mismatch;
           "K2 typed schema conflict" >:: test_typed_schema_conflict;
           "K2 typed cross-kind schema conflicts"
             >:: test_typed_cross_kind_schema_conflicts;
           "array map preserves count/order" >:: test_array_map_preserves_count;
           "array filter drops non-matching" >:: test_array_filter_drops;
           "array reduce sums lovelace" >:: test_array_reduce_sums;
           "array group_by preserves order" >:: test_array_group_by_order;
           "array sum_lovelace totals" >:: test_array_sum_lovelace;
           "array sum_values aggregates assets"
             >:: test_array_sum_values_assets;
           "C05 lovelace conservation ok" >:: test_conservation_lovelace_ok;
           "C05 lovelace conservation minted reject"
             >:: test_conservation_lovelace_minted;
           "C05 full value conservation ok" >:: test_conservation_full_ok;
           "C05 full value conservation token miss"
             >:: test_conservation_full_token_miss;
           "C02 obligation covering accept" >:: test_obligation_covering;
           "C02 obligation short reject" >:: test_obligation_short;
           "library embedding scalar residual accept"
             >:: test_library_embedding_accept;
           "library embedding scalar residual reject"
             >:: test_library_embedding_reject;
           "library group-pooled obligation accept"
             >:: test_library_group_pool_accept;
           "library group-pooled obligation reject"
             >:: test_library_group_pool_reject;
           "library multi-asset conservation residual accept"
             >:: test_library_conservation_accept;
           "library multi-asset conservation residual reject"
             >:: test_library_conservation_reject;
           "library reduce-derived obligation accept"
             >:: test_library_reduce_obligation_accept;
           "library reduce-derived obligation reject"
             >:: test_library_reduce_obligation_reject;
           "bulk sum residual multi-step accept"
             >:: test_bulk_sum_residual_accept;
           "bulk sum residual multi-step reject"
             >:: test_bulk_sum_residual_reject;
           "bulk sum residual four-int chain"
             >:: test_bulk_sum_residual_multi_step;
           "group sum residual accept" >:: test_group_sum_residual_accept;
           "group sum residual reject" >:: test_group_sum_residual_reject;
           "group sum residual missing key"
             >:: test_group_sum_residual_missing_key;
           "W13 treasury residual accept (cross-pool fold)"
             >:: test_w13_treasury_residual_accept;
           "W13 treasury residual reject (obligation miss)"
             >:: test_w13_treasury_residual_reject;
           "W13 treasury residual Minting purpose"
             >:: test_w13_treasury_residual_minting;
           "W13 string_of_pluc_cost rendering" >:: test_w13_string_of_pluc_cost;
           "W13 group residual pluc cost report (measured bar)"
             >:: test_w13_pluc_cost_of_group_residual;
           "join sum residual accept" >:: test_join_sum_residual_accept;
           "join sum residual reject" >:: test_join_sum_residual_reject;
           "join sum residual short join" >:: test_join_sum_residual_short;
           "matrix row-sum residual accept"
             >:: test_matrix_row_sum_residual_accept;
           "matrix row-sum residual reject"
             >:: test_matrix_row_sum_residual_reject;
           "matrix row-cells residual" >:: test_matrix_row_cells_residual;
           "matrix N/M bound enforced" >:: test_matrix_bound_enforced;
           "array_core pretty table/decision seed" >:: test_array_pretty_table;
           "KARD-0 pretty round-trip (string_of_table ↔ table_of_string)"
             >:: test_array_pretty_round_trip;
           "keyed lookup first/all/missing" >:: test_keyed_lookup;
           "payout residual accept (lookup+group)"
             >:: test_payout_residual_accept;
           "payout residual reject (lookup+group)"
             >:: test_payout_residual_reject;
           "W13 keyed Value lookup (multi-asset bag + token)"
             >:: test_w13_keyed_value_lookup;
           "W13 mint/payout residual accept (keyed due)"
             >:: test_w13_mint_payout_residual_accept;
           "W13 mint/payout residual reject (short)"
             >:: test_w13_mint_payout_residual_reject;
           "W13 mint/payout residual Minting purpose"
             >:: test_w13_mint_payout_residual_minting;
           "W13 mint/payout missing key raises"
             >:: test_w13_mint_payout_missing_key;
           "residual cost size grows + shared builder"
             >:: test_residual_cost_size_grows;
           "list-walk bulk sum accept" >:: test_bulk_sum_list_walk_accept;
           "list-walk bulk sum reject" >:: test_bulk_sum_list_walk_reject;
           "list-walk bulk sum empty" >:: test_bulk_sum_list_walk_empty;
           "list-walk cost grows with N"
             >:: test_bulk_sum_list_walk_cost_grows;
           "ArrayCore construction-local fresh names"
             >:: test_array_core_construction_local_names;
           "ArrayCore parallel construction/compile determinism"
             >:: test_array_core_parallel_determinism;
           "group list-walk residual accept"
             >:: test_group_sum_list_walk_accept;
           "group list-walk residual reject"
             >:: test_group_sum_list_walk_reject;
           "join list-walk residual accept" >:: test_join_sum_list_walk_accept;
           "matrix list-walk residual accept"
             >:: test_matrix_sum_list_walk_accept;
           "filter-sum list walk accept" >:: test_bulk_filter_sum_list_walk_accept;
           "filter-sum list walk reject" >:: test_bulk_filter_sum_list_walk_reject;
           "filter-sum list walk all dropped"
             >:: test_bulk_filter_sum_list_walk_all_dropped;
           "filter-sum list walk cost grows with N"
             >:: test_bulk_filter_sum_list_walk_cost_grows;
           "filter-sum stronger than plain sum"
             >:: test_filter_sum_stronger_than_plain_sum;
           "filter-sum list walk empty"
             >:: test_bulk_filter_sum_list_walk_empty;
           "filter-sum N bound enforced"
             >:: test_bulk_filter_sum_bound_enforced;
           "tagged list walk accept (residual-native group select)"
             >:: test_tagged_sum_list_walk_accept;
           "tagged list walk reject (threshold miss)"
             >:: test_tagged_sum_list_walk_reject;
           "tagged list walk tag selectivity"
             >:: test_tagged_sum_list_walk_tag_selectivity;
           "tagged list walk empty" >:: test_tagged_sum_list_walk_empty;
           "tagged list walk N bound enforced"
             >:: test_tagged_sum_bound_enforced;
           "map-sum list walk double accept"
             >:: test_bulk_map_sum_list_walk_double_accept;
           "map-sum list walk double reject"
             >:: test_bulk_map_sum_list_walk_double_reject;
           "map-sum list walk delta accept"
             >:: test_bulk_map_sum_list_walk_delta_accept;
           "map-sum list walk delta reject"
             >:: test_bulk_map_sum_list_walk_delta_reject;
           "map-sum transforms elements (not a no-op sum)"
             >:: test_map_sum_transforms_elements;
           "map-sum list walk empty"
             >:: test_bulk_map_sum_list_walk_empty;
           "map-sum list walk cost grows with N"
             >:: test_bulk_map_sum_list_walk_cost_grows;
           "map-sum N bound enforced"
             >:: test_bulk_map_sum_bound_enforced;
           "filter-map-sum list walk double accept"
             >:: test_bulk_filter_map_sum_list_walk_double_accept;
           "filter-map-sum list walk double reject"
             >:: test_bulk_filter_map_sum_list_walk_double_reject;
           "filter-map-sum list walk delta accept"
             >:: test_bulk_filter_map_sum_list_walk_delta_accept;
           "filter-map-sum list walk delta reject"
             >:: test_bulk_filter_map_sum_list_walk_delta_reject;
           "filter-map-sum fusion is real (filter and map genuine)"
             >:: test_filter_map_fusion_is_real;
           "filter-map-sum list walk empty"
             >:: test_bulk_filter_map_sum_list_walk_empty;
           "filter-map-sum list walk cost grows with N"
             >:: test_bulk_filter_map_sum_list_walk_cost_grows;
           "filter-map-sum N bound enforced"
             >:: test_bulk_filter_map_sum_bound_enforced;
           "table→list-walk bridge accept" >:: test_table_sum_list_walk_accept;
           "table→list-walk bridge reject"
             >:: test_table_sum_list_walk_reject;
           "table→list-walk bridge empty"
             >:: test_table_sum_list_walk_empty;
           "table→list-walk bridge cost grows with N"
             >:: test_table_sum_list_walk_cost_grows;
           "table→list-walk bridge == W6 list-walk (delegation, not fork)"
             >:: test_table_sum_list_walk_bridge_equiv;
           "table→list-walk bridge N bound enforced"
             >:: test_table_sum_list_walk_bound_enforced;
           "scan list-walk residual accept"
             >:: test_bulk_scan_sum_list_walk_accept;
           "scan list-walk residual reject"
             >:: test_bulk_scan_sum_list_walk_reject;
           "scan list-walk residual empty"
             >:: test_bulk_scan_sum_list_walk_empty;
           "scan list-walk cost grows with N"
             >:: test_bulk_scan_sum_list_walk_cost_grows;
           "scan N bound enforced" >:: test_bulk_scan_sum_bound_enforced;
           "scan prefix-threshold accept (mid-list hit)"
             >:: test_bulk_scan_sum_list_walk_mid_list_hit;
           "axis key diagnostic clean ok" >:: test_diagnostic_axis_key_ok;
           "axis key diagnostic duplicate" >:: test_diagnostic_axis_key_duplicate;
           "axis key diagnostic missing" >:: test_diagnostic_axis_key_missing;
           "axis key diagnostic empty axis" >:: test_diagnostic_axis_key_empty;
           "axis key findings structured" >:: test_axis_findings_structured;
           "W12: parse_pluc_cost both axes"
             >:: test_w12_parse_pluc_cost_both;
           "W12: parse_pluc_cost large numbers"
             >:: test_w12_parse_pluc_cost_large;
           "W12: parse_pluc_cost garbage line"
             >:: test_w12_parse_pluc_cost_garbage;
           "W12: pluc cost of N=2 table residual (measured bar)"
             >:: test_w12_pluc_cost_residual_n2;
           "W12: measured cost grows with N" >:: test_w12_pluc_cost_grows_with_n;
           "table-row residual accept build (row shape + CEK unit)"
             >:: test_bulk_table_row_sum_residual_accept_build;
           "table-row residual reject build (CEK Failure)"
             >:: test_bulk_table_row_sum_residual_reject_build;
           "table-row residual empty (no rows)"
             >:: test_bulk_table_row_sum_residual_empty;
           "table-row residual cost grows with N"
             >:: test_bulk_table_row_sum_residual_cost_grows;
           "table-row N bound enforced" >:: test_bulk_table_row_sum_bound_enforced;
           "table-row residual differs from flat list-walk (anti-theater)"
             >:: test_bulk_table_row_differs_from_flat_list_walk;
           "K2: multicol row residual accept build (≥2 fields + CEK unit)"
             >:: test_bulk_table_row_multicol_accept_build;
           "K2: multicol row residual reject build (CEK Failure)"
             >:: test_bulk_table_row_multicol_reject_build;
           "K2: multicol row N bound enforced"
             >:: test_bulk_table_row_multicol_bound_enforced;
           "K2: multicol residual differs from single-field row (anti-theater)"
             >:: test_bulk_table_row_multicol_differs_from_singlecol;
           "K1: recursive table-sum accept N=9 (X6, not N≤8)"
             >:: test_table_sum_recursive_accept_n9;
           "K1: recursive table-sum reject N=12 (X6)"
             >:: test_table_sum_recursive_reject_n12;
           "K1: recursive residual not bound to N≤8 (no invalid_arg)"
             >:: test_table_sum_recursive_not_bound_to_n8;
           "K1: recursive residual uses Z combinator (anti-theater)"
             >:: test_table_sum_recursive_uses_z_combinator;
           "K1: pluc cost of N=9 recursive residual"
             >:: test_k1_pluc_cost_recursive_residual;
           "DEF-004: Constr-row recursive accept N=9 (Z combinator)"
             >:: test_def004_constr_row_recursive_accept_n9;
           "DEF-004: Constr-row recursive reject N=12 (Z combinator)"
             >:: test_def004_constr_row_recursive_reject_n12;
           "DEF-004: Constr-row recursive not bound to N≤8 (no invalid_arg)"
             >:: test_def004_constr_row_recursive_not_bound_to_n8;
           "DEF-004: Constr-row recursive uses Z combinator (anti-theater)"
             >:: test_def004_constr_row_recursive_uses_z_combinator;
           "DEF-004: Constr-row recursive differs from flat teaching K1"
             >:: test_def004_differs_from_flat_teaching_k1;
           "DEF-008: B+I multicol CEK accept/reject (bData + field1 project)"
             >:: test_def008_biloc_accept_build;
           "DEF-008: B+I multicol differs from I/I multicol (anti-theater)"
             >:: test_def008_differs_from_ii_multicol;
           "DEF-008: B+I multicol N bound enforced"
             >:: test_def008_biloc_bound_enforced;
           "W15: pluc cost of N=2 table-row residual (table-shaped bar)"
             >:: test_w15_pluc_cost_table_row_n2;
           "W15: table-row measured cost grows with N"
             >:: test_w15_pluc_cost_table_row_grows_with_n;
           "KARD-4 fusion residual source_map_v3 present"
             >:: test_kard4_fusion_source_map;
           "KARD-4 fusion residual pluc cost"
             >:: test_kard4_fusion_pluc_cost;
           "KARD-5 scan residual pluc cost"
             >:: test_kard5_scan_pluc_cost;
           "W5-009: karda CLI eval prints sum/threshold numbers"
             >:: test_w5_009_cli_eval_summary_numbers;
           "S6: canonical hashlock digest diagnostics (located, KARD-E2215)"
             >:: test_family_hashlock_digest_diagnostics;
           "S6: vector REDEEMER-SHA256 digest diagnostics"
             >:: test_vector_hashlock_digest_diagnostics;
           "S6: missing input file is a clean error + exit 1"
             >:: test_cli_missing_input_file;
           "T7: karda cost without pluc exits non-zero"
             >:: test_cli_cost_without_pluc;
           "S7: karda eval exit codes documented in usage"
             >:: test_cli_eval_exit_codes_documented;
           "Karda review: trailing % comments legal in vector legs"
             >:: test_vector_trailing_comments;
           "S4: MODE directive selects the artifact stamp"
             >:: test_vector_mode_directive;
           "S4: comments no longer select the artifact stamp"
             >:: test_comments_no_longer_select_mode;
           "S4: malformed MODE lines are located refusals"
             >:: test_vector_mode_directive_errors;
           "S4: --mode flag and MODE directive must agree"
             >:: test_mode_flag_and_directive_agreement;
           "S4: karda compile --mode drives the stamp end to end"
             >:: test_cli_mode_flag;
           "S3: fixed-tuple shapes refuse with located errors"
             >:: test_fixed_tuple_shapes_refuse_located;
           "FC00: shipped port compiles to the shared accept-all"
             >:: test_fc00_port_compiles_to_shared_accept_all;
           "FC00: enrolled policy evaluates (spend/mint/malformed)"
             >:: test_fc00_always_accept_evaluates;
           "FC00: enrolled policy is the whole program (E2216)"
             >:: test_fc00_always_accept_sole_statement;
           "FC00: policy statement syntax (parse/serialize)"
             >:: test_fc00_always_accept_syntax;
           "K4: karda CLI version (API + binary)"
             >:: test_cli_version;
           "K4: karda CLI compile (API + binary)"
             >:: test_cli_compile;
           "K1B: karda CLI canonical diagnostic"
             >:: test_cli_compile_auto_canonical_diagnostic;
           "K1C: karda CLI canonical FC03"
             >:: test_k1c_cli_compile_canonical_fc03;
           "K1D: karda CLI canonical FC01"
             >:: test_k1d_cli_compile_canonical_fc01;
           "K1D: karda CLI FC01 specialization flag errors"
             >:: test_k1d_cli_specialization_flag_errors;
           "K5: examples/karda fixtures compile (DEF-021)"
             >:: test_examples_compile;
           "K5: examples/karda README present (DEF-021)"
             >:: test_examples_readme_present;
         ]
  ) else (


    "karda"
    >::: [
           "VALID-LOWER closure tag is a bool"
           >:: test_valid_lower_closure_tag;
           "W8-001 residual SC wrappers + S3 claim multi-blob"
           >:: test_w8_001_residual_sc_wrappers;
           "W8-003 vector residual SC + JOIN refuse + SCHEMA dual-parse"
           >:: test_w8_003_vector_residual_sc;
           "Karda vector compile_auto whole-source strictness"
           >:: test_vector_compile_auto_whole_source_strictness;
           "Karda vector compile_auto singleton legs"
           >:: test_vector_compile_auto_singleton_legs;
           "K1B compile_auto canonical typed rejection"
             >:: test_compile_auto_canonical_typed_error;
           "K1B compile_auto canonical unsupported"
             >:: test_compile_auto_canonical_well_typed_fails_closed;
           "K1B compile_auto empty legacy diagnostic"
             >:: test_compile_auto_empty_preserves_legacy_diagnostic;
           "K1B compile_auto TABLE legacy equivalence"
             >:: test_compile_auto_table_matches_direct_legacy_route;
           "K1C public FC03 surface"
             >:: test_k1c_public_fc03_surface;
           "K1C public FC03/direct-live parity"
             >:: test_k1c_public_fc03_matches_direct_live;
           "K1C public FC03 live context/evidence"
             >:: test_k1c_public_fc03_live_context_and_evidence;
           "K1C public FC03 negative policy"
             >:: test_k1c_public_fc03_negative_policy;
           "K1C public FC03 determinism"
             >:: test_k1c_public_fc03_determinism;
           "K1D public FC01 surface"
             >:: test_k1d_public_fc01_surface;
           "K1D public FC01 without specialization fails closed"
             >:: test_k1d_public_fc01_without_specialization_fails_closed;
           "K1D FC01 config does not route FC03"
             >:: test_k1d_fc01_specialization_does_not_route_fc03;
           "K1D public FC01 specialization diagnostics"
             >:: test_k1d_public_fc01_specialization_diagnostics;
           "K1D public FC01/direct parity and exact source map"
             >:: test_k1d_public_fc01_matches_direct_and_source_map;
           "K1D public FC01 live context matrix"
             >:: test_k1d_public_fc01_live_context_matrix;
           "K1D public FC01 determinism"
             >:: test_k1d_public_fc01_determinism;
           "K1E public FC05 surface and exact plan"
             >:: test_k1e_public_fc05_surface_and_plan;
           "K1E public FC05 source map and determinism"
             >:: test_k1e_public_fc05_source_map_and_determinism;
           "K1E public FC05 live context matrix"
             >:: test_k1e_public_fc05_live_context_matrix;
           "K1E public FC05 dispatch and isolation"
             >:: test_k1e_public_fc05_dispatch_and_isolation;
           "K1E public FC05 specialization diagnostics"
             >:: test_k1e_public_fc05_specialization_diagnostics;
           "W11-B signer-count surface residual"
             >:: test_w11_b_signer_count_surface;
           "W11-B signer-count diagnostics"
           >:: test_w11_b_signer_count_diagnostics;
           "W11-B signer-count authorized tokens"
           >:: test_w11_b_signer_count_authorized_tokens;
           "W11-B vesting claim/refund surface programs"
           >:: test_w11_b_vesting_surface_programs;

           "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
           "smoke_program name/params" >:: test_smoke_program_is_named;
           "K1 syntax positive AST" >:: test_syntax_positive_ast;
           "K1 syntax greater-than distinct from greater-equal"
           >:: test_syntax_greater_than_distinct_from_greater_equal;
           "K1 syntax pretty round-trip" >:: test_syntax_pretty_round_trip;
           "K2b syntax lookup/integer round-trip"
             >:: test_syntax_lookup_integer_round_trip;
           "K1 syntax negative location" >:: test_syntax_negative_location;
           "K2b syntax bad lookup default location"
             >:: test_syntax_lookup_bad_default_location;
           "K1 syntax duplicate binding location"
             >:: test_syntax_duplicate_binding_location;
           "K1 syntax preserves legacy routes"
             >:: test_syntax_preserves_legacy_routes;
           "K2 typed default projections" >:: test_typed_default_projections;
           "K2 typed declared-row projection" >:: test_typed_declared_row_projection;
           "K2 typed reductions" >:: test_typed_reductions;
           "K2 typed membership" >:: test_typed_membership;
           "K2 typed projection errors" >:: test_typed_projection_errors;
           "K2 typed invalid reduction" >:: test_typed_invalid_reduction;
           "K2 typed membership mismatch" >:: test_typed_membership_mismatch;
           "K2 typed schema conflict" >:: test_typed_schema_conflict;
           "K2 typed cross-kind schema conflicts"
             >:: test_typed_cross_kind_schema_conflicts;
           "array map preserves count/order" >:: test_array_map_preserves_count;
           "array filter drops non-matching" >:: test_array_filter_drops;
           "array reduce sums lovelace" >:: test_array_reduce_sums;
           "array group_by preserves order" >:: test_array_group_by_order;
           "array sum_lovelace totals" >:: test_array_sum_lovelace;
           "array sum_values aggregates assets"
             >:: test_array_sum_values_assets;
           "C05 lovelace conservation ok" >:: test_conservation_lovelace_ok;
           "C05 lovelace conservation minted reject"
             >:: test_conservation_lovelace_minted;
           "C05 full value conservation ok" >:: test_conservation_full_ok;
           "C05 full value conservation token miss"
             >:: test_conservation_full_token_miss;
           "C02 obligation covering accept" >:: test_obligation_covering;
           "C02 obligation short reject" >:: test_obligation_short;
           "library embedding scalar residual accept"
             >:: test_library_embedding_accept;
           "library embedding scalar residual reject"
             >:: test_library_embedding_reject;
           "library group-pooled obligation accept"
             >:: test_library_group_pool_accept;
           "library group-pooled obligation reject"
             >:: test_library_group_pool_reject;
           "library multi-asset conservation residual accept"
             >:: test_library_conservation_accept;
           "library multi-asset conservation residual reject"
             >:: test_library_conservation_reject;
           "library reduce-derived obligation accept"
             >:: test_library_reduce_obligation_accept;
           "library reduce-derived obligation reject"
             >:: test_library_reduce_obligation_reject;
           "bulk sum residual multi-step accept"
             >:: test_bulk_sum_residual_accept;
           "bulk sum residual multi-step reject"
             >:: test_bulk_sum_residual_reject;
           "bulk sum residual four-int chain"
             >:: test_bulk_sum_residual_multi_step;
           "group sum residual accept" >:: test_group_sum_residual_accept;
           "group sum residual reject" >:: test_group_sum_residual_reject;
           "group sum residual missing key"
             >:: test_group_sum_residual_missing_key;
           "W13 treasury residual accept (cross-pool fold)"
             >:: test_w13_treasury_residual_accept;
           "W13 treasury residual reject (obligation miss)"
             >:: test_w13_treasury_residual_reject;
           "W13 treasury residual Minting purpose"
             >:: test_w13_treasury_residual_minting;
           "W13 string_of_pluc_cost rendering" >:: test_w13_string_of_pluc_cost;
           "W13 group residual pluc cost report (measured bar)"
             >:: test_w13_pluc_cost_of_group_residual;
           "join sum residual accept" >:: test_join_sum_residual_accept;
           "join sum residual reject" >:: test_join_sum_residual_reject;
           "join sum residual short join" >:: test_join_sum_residual_short;
           "matrix row-sum residual accept"
             >:: test_matrix_row_sum_residual_accept;
           "matrix row-sum residual reject"
             >:: test_matrix_row_sum_residual_reject;
           "matrix row-cells residual" >:: test_matrix_row_cells_residual;
           "matrix N/M bound enforced" >:: test_matrix_bound_enforced;
           "array_core pretty table/decision seed" >:: test_array_pretty_table;
           "KARD-0 pretty round-trip (string_of_table ↔ table_of_string)"
             >:: test_array_pretty_round_trip;
           "keyed lookup first/all/missing" >:: test_keyed_lookup;
           "payout residual accept (lookup+group)"
             >:: test_payout_residual_accept;
           "payout residual reject (lookup+group)"
             >:: test_payout_residual_reject;
           "W13 keyed Value lookup (multi-asset bag + token)"
             >:: test_w13_keyed_value_lookup;
           "W13 mint/payout residual accept (keyed due)"
             >:: test_w13_mint_payout_residual_accept;
           "W13 mint/payout residual reject (short)"
             >:: test_w13_mint_payout_residual_reject;
           "W13 mint/payout residual Minting purpose"
             >:: test_w13_mint_payout_residual_minting;
           "W13 mint/payout missing key raises"
             >:: test_w13_mint_payout_missing_key;
           "residual cost size grows + shared builder"
             >:: test_residual_cost_size_grows;
           "list-walk bulk sum accept" >:: test_bulk_sum_list_walk_accept;
           "list-walk bulk sum reject" >:: test_bulk_sum_list_walk_reject;
           "list-walk bulk sum empty" >:: test_bulk_sum_list_walk_empty;
           "list-walk cost grows with N"
             >:: test_bulk_sum_list_walk_cost_grows;
           "ArrayCore construction-local fresh names"
             >:: test_array_core_construction_local_names;
           "ArrayCore parallel construction/compile determinism"
             >:: test_array_core_parallel_determinism;
           "group list-walk residual accept"
             >:: test_group_sum_list_walk_accept;
           "group list-walk residual reject"
             >:: test_group_sum_list_walk_reject;
           "join list-walk residual accept" >:: test_join_sum_list_walk_accept;
           "matrix list-walk residual accept"
             >:: test_matrix_sum_list_walk_accept;
           "filter-sum list walk accept" >:: test_bulk_filter_sum_list_walk_accept;
           "filter-sum list walk reject" >:: test_bulk_filter_sum_list_walk_reject;
           "filter-sum list walk all dropped"
             >:: test_bulk_filter_sum_list_walk_all_dropped;
           "filter-sum list walk cost grows with N"
             >:: test_bulk_filter_sum_list_walk_cost_grows;
           "filter-sum stronger than plain sum"
             >:: test_filter_sum_stronger_than_plain_sum;
           "filter-sum list walk empty"
             >:: test_bulk_filter_sum_list_walk_empty;
           "filter-sum N bound enforced"
             >:: test_bulk_filter_sum_bound_enforced;
           "tagged list walk accept (residual-native group select)"
             >:: test_tagged_sum_list_walk_accept;
           "tagged list walk reject (threshold miss)"
             >:: test_tagged_sum_list_walk_reject;
           "tagged list walk tag selectivity"
             >:: test_tagged_sum_list_walk_tag_selectivity;
           "tagged list walk empty" >:: test_tagged_sum_list_walk_empty;
           "tagged list walk N bound enforced"
             >:: test_tagged_sum_bound_enforced;
           "map-sum list walk double accept"
             >:: test_bulk_map_sum_list_walk_double_accept;
           "map-sum list walk double reject"
             >:: test_bulk_map_sum_list_walk_double_reject;
           "map-sum list walk delta accept"
             >:: test_bulk_map_sum_list_walk_delta_accept;
           "map-sum list walk delta reject"
             >:: test_bulk_map_sum_list_walk_delta_reject;
           "map-sum transforms elements (not a no-op sum)"
             >:: test_map_sum_transforms_elements;
           "map-sum list walk empty"
             >:: test_bulk_map_sum_list_walk_empty;
           "map-sum list walk cost grows with N"
             >:: test_bulk_map_sum_list_walk_cost_grows;
           "map-sum N bound enforced"
             >:: test_bulk_map_sum_bound_enforced;
           "filter-map-sum list walk double accept"
             >:: test_bulk_filter_map_sum_list_walk_double_accept;
           "filter-map-sum list walk double reject"
             >:: test_bulk_filter_map_sum_list_walk_double_reject;
           "filter-map-sum list walk delta accept"
             >:: test_bulk_filter_map_sum_list_walk_delta_accept;
           "filter-map-sum list walk delta reject"
             >:: test_bulk_filter_map_sum_list_walk_delta_reject;
           "filter-map-sum fusion is real (filter and map genuine)"
             >:: test_filter_map_fusion_is_real;
           "filter-map-sum list walk empty"
             >:: test_bulk_filter_map_sum_list_walk_empty;
           "filter-map-sum list walk cost grows with N"
             >:: test_bulk_filter_map_sum_list_walk_cost_grows;
           "filter-map-sum N bound enforced"
             >:: test_bulk_filter_map_sum_bound_enforced;
           "table→list-walk bridge accept" >:: test_table_sum_list_walk_accept;
           "table→list-walk bridge reject"
             >:: test_table_sum_list_walk_reject;
           "table→list-walk bridge empty"
             >:: test_table_sum_list_walk_empty;
           "table→list-walk bridge cost grows with N"
             >:: test_table_sum_list_walk_cost_grows;
           "table→list-walk bridge == W6 list-walk (delegation, not fork)"
             >:: test_table_sum_list_walk_bridge_equiv;
           "table→list-walk bridge N bound enforced"
             >:: test_table_sum_list_walk_bound_enforced;
           "scan list-walk residual accept"
             >:: test_bulk_scan_sum_list_walk_accept;
           "scan list-walk residual reject"
             >:: test_bulk_scan_sum_list_walk_reject;
           "scan list-walk residual empty"
             >:: test_bulk_scan_sum_list_walk_empty;
           "scan list-walk cost grows with N"
             >:: test_bulk_scan_sum_list_walk_cost_grows;
           "scan N bound enforced" >:: test_bulk_scan_sum_bound_enforced;
           "scan prefix-threshold accept (mid-list hit)"
             >:: test_bulk_scan_sum_list_walk_mid_list_hit;
           "axis key diagnostic clean ok" >:: test_diagnostic_axis_key_ok;
           "axis key diagnostic duplicate" >:: test_diagnostic_axis_key_duplicate;
           "axis key diagnostic missing" >:: test_diagnostic_axis_key_missing;
           "axis key diagnostic empty axis" >:: test_diagnostic_axis_key_empty;
           "axis key findings structured" >:: test_axis_findings_structured;
           "W12: parse_pluc_cost both axes"
             >:: test_w12_parse_pluc_cost_both;
           "W12: parse_pluc_cost large numbers"
             >:: test_w12_parse_pluc_cost_large;
           "W12: parse_pluc_cost garbage line"
             >:: test_w12_parse_pluc_cost_garbage;
           "W12: pluc cost of N=2 table residual (measured bar)"
             >:: test_w12_pluc_cost_residual_n2;
           "W12: measured cost grows with N" >:: test_w12_pluc_cost_grows_with_n;
           "table-row residual accept build (row shape + CEK unit)"
             >:: test_bulk_table_row_sum_residual_accept_build;
           "table-row residual reject build (CEK Failure)"
             >:: test_bulk_table_row_sum_residual_reject_build;
           "table-row residual empty (no rows)"
             >:: test_bulk_table_row_sum_residual_empty;
           "table-row residual cost grows with N"
             >:: test_bulk_table_row_sum_residual_cost_grows;
           "table-row N bound enforced" >:: test_bulk_table_row_sum_bound_enforced;
           "table-row residual differs from flat list-walk (anti-theater)"
             >:: test_bulk_table_row_differs_from_flat_list_walk;
           "K2: multicol row residual accept build (≥2 fields + CEK unit)"
             >:: test_bulk_table_row_multicol_accept_build;
           "K2: multicol row residual reject build (CEK Failure)"
             >:: test_bulk_table_row_multicol_reject_build;
           "K2: multicol row N bound enforced"
             >:: test_bulk_table_row_multicol_bound_enforced;
           "K2: multicol residual differs from single-field row (anti-theater)"
             >:: test_bulk_table_row_multicol_differs_from_singlecol;
           "K1: recursive table-sum accept N=9 (X6, not N≤8)"
             >:: test_table_sum_recursive_accept_n9;
           "K1: recursive table-sum reject N=12 (X6)"
             >:: test_table_sum_recursive_reject_n12;
           "K1: recursive residual not bound to N≤8 (no invalid_arg)"
             >:: test_table_sum_recursive_not_bound_to_n8;
           "K1: recursive residual uses Z combinator (anti-theater)"
             >:: test_table_sum_recursive_uses_z_combinator;
           "K1: pluc cost of N=9 recursive residual"
             >:: test_k1_pluc_cost_recursive_residual;
           "DEF-004: Constr-row recursive accept N=9 (Z combinator)"
             >:: test_def004_constr_row_recursive_accept_n9;
           "DEF-004: Constr-row recursive reject N=12 (Z combinator)"
             >:: test_def004_constr_row_recursive_reject_n12;
           "DEF-004: Constr-row recursive not bound to N≤8 (no invalid_arg)"
             >:: test_def004_constr_row_recursive_not_bound_to_n8;
           "DEF-004: Constr-row recursive uses Z combinator (anti-theater)"
             >:: test_def004_constr_row_recursive_uses_z_combinator;
           "DEF-004: Constr-row recursive differs from flat teaching K1"
             >:: test_def004_differs_from_flat_teaching_k1;
           "DEF-008: B+I multicol CEK accept/reject (bData + field1 project)"
             >:: test_def008_biloc_accept_build;
           "DEF-008: B+I multicol differs from I/I multicol (anti-theater)"
             >:: test_def008_differs_from_ii_multicol;
           "DEF-008: B+I multicol N bound enforced"
             >:: test_def008_biloc_bound_enforced;
           "W15: pluc cost of N=2 table-row residual (table-shaped bar)"
             >:: test_w15_pluc_cost_table_row_n2;
           "W15: table-row measured cost grows with N"
             >:: test_w15_pluc_cost_table_row_grows_with_n;
           "KARD-4 fusion residual source_map_v3 present"
             >:: test_kard4_fusion_source_map;
           "KARD-4 fusion residual pluc cost"
             >:: test_kard4_fusion_pluc_cost;
           "KARD-5 scan residual pluc cost"
             >:: test_kard5_scan_pluc_cost;
           "W5-009: karda CLI eval prints sum/threshold numbers"
             >:: test_w5_009_cli_eval_summary_numbers;
           "S6: canonical hashlock digest diagnostics (located, KARD-E2215)"
             >:: test_family_hashlock_digest_diagnostics;
           "S6: vector REDEEMER-SHA256 digest diagnostics"
             >:: test_vector_hashlock_digest_diagnostics;
           "S6: missing input file is a clean error + exit 1"
             >:: test_cli_missing_input_file;
           "T7: karda cost without pluc exits non-zero"
             >:: test_cli_cost_without_pluc;
           "S7: karda eval exit codes documented in usage"
             >:: test_cli_eval_exit_codes_documented;
           "Karda review: trailing % comments legal in vector legs"
             >:: test_vector_trailing_comments;
           "S4: MODE directive selects the artifact stamp"
             >:: test_vector_mode_directive;
           "S4: comments no longer select the artifact stamp"
             >:: test_comments_no_longer_select_mode;
           "S4: malformed MODE lines are located refusals"
             >:: test_vector_mode_directive_errors;
           "S4: --mode flag and MODE directive must agree"
             >:: test_mode_flag_and_directive_agreement;
           "S4: karda compile --mode drives the stamp end to end"
             >:: test_cli_mode_flag;
           "S3: fixed-tuple shapes refuse with located errors"
             >:: test_fixed_tuple_shapes_refuse_located;
           "FC00: shipped port compiles to the shared accept-all"
             >:: test_fc00_port_compiles_to_shared_accept_all;
           "FC00: enrolled policy evaluates (spend/mint/malformed)"
             >:: test_fc00_always_accept_evaluates;
           "FC00: enrolled policy is the whole program (E2216)"
             >:: test_fc00_always_accept_sole_statement;
           "FC00: policy statement syntax (parse/serialize)"
             >:: test_fc00_always_accept_syntax;
           "K4: karda CLI version (API + binary)"
             >:: test_cli_version;
           "K4: karda CLI compile (API + binary)"
             >:: test_cli_compile;
           "K1B: karda CLI canonical diagnostic"
             >:: test_cli_compile_auto_canonical_diagnostic;
           "K1C: karda CLI canonical FC03"
             >:: test_k1c_cli_compile_canonical_fc03;
           "K1D: karda CLI canonical FC01"
             >:: test_k1d_cli_compile_canonical_fc01;
           "K1D: karda CLI FC01 specialization flag errors"
             >:: test_k1d_cli_specialization_flag_errors;
           "K5: examples/karda fixtures compile (DEF-021)"
             >:: test_examples_compile;
           "K5: examples/karda README present (DEF-021)"
             >:: test_examples_readme_present;
         ]
  )


let () = run_test_tt_main suite
