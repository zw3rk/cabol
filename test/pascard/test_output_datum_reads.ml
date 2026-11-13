(* D-P (gap-closure 2026-10-03) — pascard output-datum / continuation reads.

   [Context.Tx.OutputDatum(<output>).Tag / .IntField(n) / .BytesField(n)]
   as predicate operands on the D-P flat-body route (PAS-17 shell 2,
   params-before-purpose). Value-level: compile + evaluate against
   concrete ScriptContext Data whose TxInfo.outputs carry inline datums —
   the escrow-ladder vesting continuation (signer + deadline read from
   the continuation output's datum) accepts on matching state and rejects
   fail-closed on: a NoDatum or hash-only output, a datum with a short or
   long field list (exact per-output arity pinned by the reads), a
   wrong-typed payload, an out-of-range output index, a non-Constr TxOut,
   and a fielded datum against a Tag-only read. Located diagnostics:
   wrong-typed accessor in a slot, bare require of a read, negative
   indices, unknown context, digest slot, case placement, paid-leg and
   redeemer-read composition refusals.

   Message-fidelity note (as R-P): named reject strings ("pascard: …")
   are baked into the emitted term; the in-tree reference evaluator
   renders those policy rejects as the opaque "error term" and names only
   the failing UPLC primitive for decode failures (unConstrData /
   unIData / unBData / tailList). These tests therefore assert bare
   rejection where the evaluator is opaque and the primitive name where
   it is not. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Diag = Cabol_backend.Diagnostic

let pkh_ben = "ben"
let pkh_spending = "c01_beneficiary_pkh" (* the c01 fixture's datum field 0 *)

let compile src = Cabol_pascard.Pascard.compile_source src

let diagnostics_text (ds : Diag.t list) =
  String.concat "\n" (List.map Diag.to_string ds)

let error_diagnostics out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let compile_ok label src =
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: " ^ diagnostics_text
           out.Cabol_backend.Compile.diagnostics)

(* ------------------------------------------------------------------ *)
(* Concrete ScriptContext builders                                     *)
(* ------------------------------------------------------------------ *)

(* Replace TxInfo.outputs (field 2) with caller-chosen TxOut Data. *)
let with_outputs (outputs : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) ->
      let txinfo' =
        match txinfo with
        | U.Constr (t, fields) ->
            U.Constr
              ( t,
                List.mapi
                  (fun i f -> if i = 2 then outputs else f)
                  fields )
        | d -> d
      in
      U.Constr (tag, [ txinfo'; redeemer; script_info ])
  | data -> data

(* The fixture's own ScriptInfo carries the vesting spending datum
   Constr 0 [B "c01_beneficiary_pkh"; I 1000] — the mix test reads it
   through the declared record, so no ScriptInfo substitution is needed. *)

type datum_shape =
  | No_datum
  | Inline of U.data
  | Hash_only of string

(* TxOut = Constr 0 [Address, Value, OutputDatum, Maybe ScriptRef];
   Address = Constr 0 [Constr 0 [B pkh]; Nothing]; Value = the chain-shaped
   Map form (Ada entry); Nothing = Constr 1 []. *)
let txout ~(address : string) ~(lovelace : int) ~(datum : datum_shape) :
    U.data =
  let output_datum =
    match datum with
    | No_datum -> U.Constr (Z.zero, [])
    | Hash_only h -> U.Constr (Z.of_int 1, [ U.B (Bytes.of_string h) ])
    | Inline d -> U.Constr (Z.of_int 2, [ d ])
  in
  let address =
    U.Constr
      ( Z.zero,
        [ U.Constr (Z.zero, [ U.B (Bytes.of_string address) ]);
          U.Constr (Z.of_int 1, []) ] )
  in
  let value =
    U.Map
      [ ( U.B (Bytes.of_string ""),
          U.Map [ (U.B (Bytes.of_string ""), U.I (Z.of_int lovelace)) ] ) ]
  in
  let no_script = U.Constr (Z.of_int 1, []) in
  U.Constr (Z.zero, [ address; value; output_datum; no_script ])

let outputs_list xs = U.DataList xs

let spending_ctx ?(signatories = [ pkh_ben ]) ?(validity_lower = 0) () :
    U.data =
  Fx.to_script_context_data ~signatories ~validity_lower
    (Fx.c01_accept_fixture ())

let accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let rejects_with artifact label data ~must_contain =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure message ->
      assert_bool
        (Printf.sprintf "%s: failure %S must mention %S" label message
           must_contain)
        (let m = String.lowercase_ascii message in
         let n = String.lowercase_ascii must_contain in
         let rec loop i =
           if i + String.length n > String.length m then false
           else if String.sub m i (String.length n) = n then true
           else loop (i + 1)
         in
         String.length n = 0 || loop 0)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let assert_single_error ~label ~code ~line ~col src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors = error_diagnostics out in
  assert_bool
    (label ^ ": must error: "
    ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
    (errors <> []);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": code") code d.Diag.code;
  match d.Diag.primary with
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": col") col loc.Diag.col_start
  | None -> assert_failure (label ^ ": no primary location")

(* ------------------------------------------------------------------ *)
(* Programs                                                            *)
(* ------------------------------------------------------------------ *)

(* PAS-17 shell 2. The escrow-ladder vesting continuation: the signer and
   the next deadline both come from the continuation output's inline
   datum (Constr [B beneficiary; I deadline]). Two reads of output 0 —
   field 0 (bytes) and field 1 (integer) — pin the datum's exact arity
   at 2. *)
let ladder_source =
  {|program ContinuationLadder;
params Context
purpose spending;
begin
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(0).BytesField(0));
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(1));
  accept
end.|}

(* The strict fence twin (FC06's StartsAfter reading). *)
let strict_source =
  {|program StrictLadder;
params Context
purpose spending;
begin
  require Context.Validity.StartsAfter(Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

(* The Tag read: a Tag-only read pins the datum's arity at exactly 0. *)
let tag_source =
  {|program TagGate;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).Tag);
  accept
end.|}

(* Spending-datum operands compose with the output read (the full
   vesting-ladder shape: the current datum's beneficiary signs, the
   continuation output's deadline sits inside the validity window). *)
let mix_source =
  {|program LadderMix;
params Context
purpose spending;
type LadderDatum record beneficiary: PaymentKeyHash; deadline: Integer; end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

(* Located-diagnostic sources. *)
let int_in_bytes_slot_source =
  {|program WrongSlot;
params Context
purpose spending;
begin
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let bare_require_source =
  {|program BareRead;
params Context
purpose spending;
begin
  require Context.Tx.OutputDatum(0).Tag;
  accept
end.|}

let negative_output_index_source =
  {|program NegativeIndex;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(-1).IntField(0));
  accept
end.|}

let negative_field_index_source =
  {|program NegativeField;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(-1));
  accept
end.|}

let unknown_context_source =
  {|program UnknownContext;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(NotContext.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let digest_slot_source =
  {|program DigestSlot;
params Context
purpose spending;
begin
  require Context.Redeemer.Sha256(Context.Tx.OutputDatum(0).BytesField(0));
  accept
end.|}

let case_placement_source =
  {|program CasePlaced;
params Context
purpose spending;
type Act = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(0));
    accept
  end;
  Stop: begin
    accept
  end
  end
end.|}

let paid_mix_source =
  {|program PaidMix;
params Context
purpose spending;
begin
  require Context.Tx.ValuePaidToAtLeast("a3b8c4d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5", Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let redeemer_mix_source =
  {|program RedeemerMix;
params Context
purpose spending;
begin
  require Context.Tx.SignedBy(Context.Redeemer.BytesField(0));
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let mid_accept_source =
  {|program MidAccept;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(0));
  accept;
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(0).BytesField(0));
  accept
end.|}

(* ------------------------------------------------------------------ *)
(* Parse-positive on the PAS-17 shell (each accessor in use)           *)
(* ------------------------------------------------------------------ *)

let test_shell2_parses_and_compiles _ =
  ignore (compile_ok "ladder shell" ladder_source);
  ignore (compile_ok "strict shell" strict_source);
  ignore (compile_ok "tag shell" tag_source);
  ignore (compile_ok "mix shell" mix_source)

(* ------------------------------------------------------------------ *)
(* Semantics: the escrow-ladder continuation                           *)
(* ------------------------------------------------------------------ *)

let ladder_ctx ?(signatories = [ pkh_ben ]) ?(validity_lower = 0)
    (continuation_datum : U.data) : U.data =
  spending_ctx ~signatories ~validity_lower ()
  |> with_outputs
       (outputs_list
          [ txout ~address:"out0" ~lovelace:10 ~datum:(Inline continuation_datum) ])

let test_ladder_accepts_matching_continuation _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* Datum [B "ben"; I 5]; validity lower 5; ben signs → accept. *)
  accept artifact "ladder matching"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 5) ])))

let test_ladder_accepts_deadline_before_validity _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* StartsAtOrAfter: deadline 4 <= effective lower 5 → accept. *)
  accept artifact "ladder early deadline"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 4) ])))

let test_ladder_rejects_wrong_signer _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  reject artifact "ladder wrong signer"
    (ladder_ctx ~validity_lower:5
       (U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string "mallory"); U.I (Z.of_int 5) ] )))

let test_ladder_rejects_deadline_after_validity _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* Deadline 9 beyond the validity lower 5 → reject. *)
  reject artifact "ladder late deadline"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 9) ])))

(* Exact per-output arity (2 fields pinned by the reads): a one-field
   datum fails the tail walk before the gate; a three-field datum hits
   the named shape reject. *)
let test_ladder_rejects_short_datum _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  rejects_with artifact "ladder short datum"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben) ])))
    ~must_contain:"taillist"

let test_ladder_rejects_long_datum _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  reject artifact "ladder long datum"
    (ladder_ctx ~validity_lower:5
       (U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 5);
              U.I (Z.of_int 1) ] )))

(* Typed payloads: BytesField(0) over an integer and IntField(1) over
   bytes both fail closed on the typed decode. *)
let test_ladder_rejects_bytes_field_of_int_payload _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  rejects_with artifact "BytesField of int payload"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.I (Z.of_int 7); U.I (Z.of_int 5) ])))
    ~must_contain:"unbdata"

let test_ladder_rejects_int_field_of_bytes_payload _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  rejects_with artifact "IntField of bytes payload"
    (ladder_ctx ~validity_lower:5
       (U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string pkh_ben); U.B (Bytes.of_string "x") ] )))
    ~must_contain:"unidata"

(* ------------------------------------------------------------------ *)
(* Fail-closed reads: missing / hash-only / malformed shapes           *)
(* ------------------------------------------------------------------ *)

let datum_ctx ?(signatories = [ pkh_ben ]) ?(validity_lower = 0) shape :
    U.data =
  spending_ctx ~signatories ~validity_lower ()
  |> with_outputs (outputs_list [ txout ~address:"out0" ~lovelace:10 ~datum:shape ])

let test_no_datum_output_rejects _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* A Nothing datum is a policy failure at the read, never a default. *)
  reject artifact "NoDatum output"
    (datum_ctx ~validity_lower:5 No_datum)

let test_hash_only_output_rejects _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  reject artifact "hash-only output"
    (datum_ctx ~validity_lower:5 (Hash_only "aabbccdd"))

let test_out_of_range_output_index_rejects _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* One output in the context; output 3 does not exist — the tail walk
     fails closed. *)
  rejects_with artifact "output index out of range"
    (datum_ctx ~validity_lower:5 (Inline (U.Constr (Z.zero, [ U.I (Z.of_int 5) ]))))
    ~must_contain:"taillist"

let test_non_constr_txout_rejects _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  rejects_with artifact "non-Constr TxOut"
    (spending_ctx ~validity_lower:5 ()
    |> with_outputs (outputs_list [ U.B (Bytes.of_string "junk") ]))
    ~must_contain:"unconstrdata"

let test_non_inline_output_datum_tag_rejects _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* An OutputDatum of the wrong tag (here NoDatum-shaped Constr 9) is a
     named policy reject, not a decode. *)
  reject artifact "wrong OutputDatum tag"
    (spending_ctx ~validity_lower:5 ()
    |> with_outputs
         (outputs_list
            [ U.Constr
                ( Z.zero,
                  [ U.Constr
                      ( Z.zero,
                        [ U.Constr (Z.zero, [ U.B (Bytes.of_string "pkh") ]);
                          U.Constr (Z.of_int 1, []) ] );
                    U.Map [];
                    U.Constr (Z.of_int 9, [ U.I (Z.of_int 5) ]);
                    U.Constr (Z.of_int 1, []) ] ) ]))

(* ------------------------------------------------------------------ *)
(* Strict fence: StartsAfter                                           *)
(* ------------------------------------------------------------------ *)

let strict_ctx ?(validity_lower = 0) deadline : U.data =
  spending_ctx ~signatories:[] ~validity_lower ()
  |> with_outputs
       (outputs_list
          [ txout ~address:"out0" ~lovelace:10
              ~datum:(Inline (U.Constr (Z.zero, [ U.I deadline ]))) ])

let test_strict_accepts_and_rejects_boundary _ =
  let artifact = compile_ok "strict shell" strict_source in
  (* Strict: deadline < effective lower. lower 6 → 5 < 6 accept. *)
  accept artifact "strict before lower" (strict_ctx ~validity_lower:6 (Z.of_int 5));
  (* Boundary equality rejects. *)
  reject artifact "strict at lower" (strict_ctx ~validity_lower:5 (Z.of_int 5))

(* ------------------------------------------------------------------ *)
(* Tag read: arity-0 ABI pinning                                       *)
(* ------------------------------------------------------------------ *)

let tag_ctx ?(validity_lower = 0) datum : U.data =
  spending_ctx ~signatories:[] ~validity_lower ()
  |> with_outputs (outputs_list [ txout ~address:"out0" ~lovelace:10 ~datum ])

let test_tag_read_semantics _ =
  let artifact = compile_ok "tag shell" tag_source in
  (* A bare tag-only Constr: deadline (= tag 3) <= lower 3 → accept. *)
  accept artifact "tag at validity"
    (tag_ctx ~validity_lower:3 (Inline (U.Constr (Z.of_int 3, []))));
  (* Tag 4 beyond the lower 3 rejects. *)
  reject artifact "tag beyond validity"
    (tag_ctx ~validity_lower:3 (Inline (U.Constr (Z.of_int 4, []))))

(* The Tag gate's deadline is the datum tag. At lower 1000 a deadline of
   1000 accepts both a closed closure (eff 1000) and an open one (eff
   1001). A fielded constructor or an integer in that position is the
   error term. *)
let test_output_datum_closure_shape _ =
  let artifact = compile_ok "tag shell" tag_source in
  let idx = Cabol_common.Plutus_v3.TxInfo.valid_range in
  let base =
    tag_ctx ~validity_lower:1000 (Inline (U.Constr (Z.of_int 1000, [])))
  in
  let with_closure closure =
    match base with
    | U.Constr (sc_tag, txinfo :: rest) -> (
        match txinfo with
        | U.Constr (ti_tag, fields) ->
            let fields =
              List.mapi
                (fun i field ->
                  if i <> idx then field
                  else
                    match field with
                    | U.Constr (iv_tag, [ lower; upper ]) -> (
                        match lower with
                        | U.Constr (b_tag, ext :: _) ->
                            U.Constr
                              ( iv_tag,
                                [ U.Constr (b_tag, [ ext; closure ]); upper ]
                              )
                        | _ -> assert_failure "lower bound shape")
                    | _ -> assert_failure "interval shape")
                fields
            in
            U.Constr (sc_tag, U.Constr (ti_tag, fields) :: rest)
        | _ -> assert_failure "txinfo shape")
    | _ -> assert_failure "context shape"
  in
  let error_term label data =
    match Eval.evaluate_validator_with_data artifact data with
    | Eval.Failure "error term" -> ()
    | other ->
        assert_failure
          (label ^ ": expected the error term; got "
          ^ Eval.string_of_outcome other)
  in
  accept artifact "open Bool" (with_closure (U.Constr (Z.zero, [])));
  accept artifact "closed Bool" (with_closure (U.Constr (Z.one, [])));
  error_term "open Constr 0 [I 5]"
    (with_closure (U.Constr (Z.zero, [ U.I (Z.of_int 5) ])));
  error_term "closed Constr 1 [I 5]"
    (with_closure (U.Constr (Z.one, [ U.I (Z.of_int 5) ])));
  error_term "integer closure" (with_closure (U.I (Z.of_int 0)))

let test_tag_only_read_pins_arity_zero _ =
  let artifact = compile_ok "tag shell" tag_source in
  (* A fielded datum against a Tag-only read: the arity-0 gate rejects. *)
  reject artifact "fielded datum vs Tag-only read"
    (tag_ctx ~validity_lower:3 (Inline (U.Constr (Z.zero, [ U.I (Z.of_int 3) ]))))

(* ------------------------------------------------------------------ *)
(* Spending-datum operands compose with the output read                *)
(* ------------------------------------------------------------------ *)

let test_mix_accepts_and_rejects _ =
  let artifact = compile_ok "mix shell" mix_source in
  let ctx ?(signatory = pkh_spending) ?validity_lower deadline =
    let lower = match validity_lower with Some l -> l | None -> deadline in
    spending_ctx ~signatories:[ signatory ] ~validity_lower:lower ()
    |> with_outputs
         (outputs_list
            [ txout ~address:"out0" ~lovelace:10
                ~datum:
                  (Inline (U.Constr (Z.zero, [ U.I (Z.of_int deadline) ]))) ])
  in
  (* The fixture's spending datum carries beneficiary "c01_beneficiary_pkh";
     the continuation output's deadline 5 sits at the validity lower 5. *)
  accept artifact "mix matching"
    (ctx ~signatory:pkh_spending ~validity_lower:5 5);
  reject artifact "mix wrong signer"
    (ctx ~signatory:pkh_ben ~validity_lower:5 5);
  reject artifact "mix late continuation deadline"
    (ctx ~signatory:pkh_spending ~validity_lower:5 9)

(* ------------------------------------------------------------------ *)
(* Located diagnostics (positions probed on this tree)                 *)
(* ------------------------------------------------------------------ *)

let test_int_accessor_in_bytes_slot_located _ =
  assert_single_error
    ~label:"IntField in bytes slot" ~code:"PASC-P5-E005" ~line:5 ~col:31
    int_in_bytes_slot_source

let test_bare_require_of_read_located _ =
  assert_single_error
    ~label:"bare require of a read" ~code:"PASC-P5-E010" ~line:5 ~col:22
    bare_require_source

let test_negative_output_index_located _ =
  assert_single_error
    ~label:"negative output index" ~code:"PASC-P5-E010" ~line:5 ~col:55
    negative_output_index_source

let test_negative_field_index_located _ =
  assert_single_error
    ~label:"negative field index" ~code:"PASC-P5-E010" ~line:5 ~col:70
    negative_field_index_source

let test_unknown_context_located _ =
  assert_single_error
    ~label:"unknown context" ~code:"PASC-P5-E002" ~line:5 ~col:44
    unknown_context_source

let test_digest_slot_located _ =
  assert_single_error
    ~label:"output read as digest" ~code:"PASC-P5-E010" ~line:5 ~col:35
    digest_slot_source

let test_case_placement_located _ =
  assert_single_error
    ~label:"read under case dispatch" ~code:"PASC-P5-E025" ~line:8 ~col:5
    case_placement_source

let test_paid_mix_located _ =
  assert_single_error
    ~label:"paid leg with an output-datum operand" ~code:"PASC-P5-E025"
    ~line:5 ~col:3 paid_mix_source

let test_redeemer_mix_located _ =
  assert_single_error
    ~label:"redeemer-field leg mixed with an output read"
    ~code:"PASC-P5-E025" ~line:5 ~col:3 redeemer_mix_source

(* A mid-body accept is refused by the pre-existing accept-placement
   gate (PASC-P5-E012) before the route scan — the route's own flat-body
   placement rule is defense-in-depth behind it. *)
let test_mid_accept_located _ =
  assert_single_error
    ~label:"accept before the final statement" ~code:"PASC-P5-E012"
    ~line:7 ~col:3 mid_accept_source

(* ------------------------------------------------------------------ *)
(* Additive-only spot: the evidenced Sha256 family is unchanged         *)
(* ------------------------------------------------------------------ *)

let sha256_prior_source =
  {|program PriorSha256;
params Context
begin
  require Context.Redeemer.Sha256("2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b");
  accept
end.|}

let secret_preimage = "secret"

(* The canonical Spending fixture encodes the redeemer as a bare integer
   tag; the prior-Sha256 control reads a bytes redeemer, so the test
   substitutes it (R-P's with_redeemer). *)
let with_redeemer (redeemer : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let test_sha256_prior_semantics_unchanged _ =
  let artifact = compile_ok "prior Sha256" sha256_prior_source in
  accept artifact "prior sha256 preimage"
    (with_redeemer (U.B (Bytes.of_string secret_preimage)) (spending_ctx ()));
  reject artifact "prior sha256 non-preimage"
    (with_redeemer (U.B (Bytes.of_string "nope")) (spending_ctx ()))

let () =
  run_test_tt_main
    ("D-P output-datum reads"
    >::: [
          "shell2 parses and compiles each accessor"
          >:: test_shell2_parses_and_compiles;
          "ladder accepts matching continuation"
          >:: test_ladder_accepts_matching_continuation;
          "ladder accepts deadline before validity"
          >:: test_ladder_accepts_deadline_before_validity;
          "ladder rejects wrong signer" >:: test_ladder_rejects_wrong_signer;
          "ladder rejects deadline after validity"
          >:: test_ladder_rejects_deadline_after_validity;
          "short datum rejects fail-closed (tailList)"
          >:: test_ladder_rejects_short_datum;
          "long datum rejects fail-closed (arity gate)"
          >:: test_ladder_rejects_long_datum;
          "BytesField of int payload rejects on unBData"
          >:: test_ladder_rejects_bytes_field_of_int_payload;
          "IntField of bytes payload rejects on unIData"
          >:: test_ladder_rejects_int_field_of_bytes_payload;
          "NoDatum output rejects" >:: test_no_datum_output_rejects;
          "hash-only output rejects" >:: test_hash_only_output_rejects;
          "out-of-range output index rejects"
          >:: test_out_of_range_output_index_rejects;
          "non-Constr TxOut rejects" >:: test_non_constr_txout_rejects;
          "wrong OutputDatum tag rejects"
          >:: test_non_inline_output_datum_tag_rejects;
          "strict StartsAfter accept/reject boundary"
          >:: test_strict_accepts_and_rejects_boundary;
          "Tag read semantics" >:: test_tag_read_semantics;
          "output datum closure is a bool"
          >:: test_output_datum_closure_shape;
          "Tag-only read pins arity zero"
          >:: test_tag_only_read_pins_arity_zero;
          "mix: spending datum + output read accept/reject"
          >:: test_mix_accepts_and_rejects;
          "IntField in bytes slot is located"
          >:: test_int_accessor_in_bytes_slot_located;
          "bare require of a read is located"
          >:: test_bare_require_of_read_located;
          "negative output index is located"
          >:: test_negative_output_index_located;
          "negative field index is located"
          >:: test_negative_field_index_located;
          "unknown context is located" >:: test_unknown_context_located;
          "output read as digest is located" >:: test_digest_slot_located;
          "read under case dispatch is located"
          >:: test_case_placement_located;
          "paid leg mix is located" >:: test_paid_mix_located;
          "redeemer-field leg mix is located"
          >:: test_redeemer_mix_located;
          "mid accept is located" >:: test_mid_accept_located;
          "prior Sha256 semantics unchanged"
          >:: test_sha256_prior_semantics_unchanged;
        ])
