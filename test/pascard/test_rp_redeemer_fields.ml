(* R-P (gap-closure 2026-10-03) — typed Constr redeemer field binds.

   [Context.Redeemer.Tag] / [Context.Redeemer.IntField(n)] /
   [Context.Redeemer.BytesField(n)] as predicate operands on the canonical
   v2 route (PAS-17 shell 2, params-before-purpose). Value-level: compile +
   evaluate against concrete Constr redeemers — matching payloads accept;
   wrong signer, below-minimum payment, wrong payload type, short or long
   field lists, and non-Constr redeemers reject fail-closed. Located
   diagnostics: wrong-typed accessor in a slot, bare require of a read,
   negative index, unknown context, digest slot. Context.Redeemer.Sha256
   keeps its exact prior semantics (GEN-6 accept/reject pair).

   Message-fidelity note: named reject strings ("pascard: …") are baked
   into the emitted term; the in-tree reference evaluator renders those
   policy rejects as the opaque "error term" and names only the failing
   UPLC primitive for decode failures (unConstrData / unIData / unBData /
   tailList). These tests therefore assert bare rejection where the
   evaluator is opaque and the primitive name where it is not. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Diag = Cabol_backend.Diagnostic

let pkh_ben = "ben"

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

(* The canonical Spending fixture encodes the redeemer as a bare integer
   tag; the R-P programs read a Constr redeemer, so tests substitute field
   1 of the ScriptContext Constr. *)
let with_redeemer (redeemer : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let spending_ctx ?(signatories = [ pkh_ben ]) ?(validity_lower = 0)
    ?(outputs = [ (pkh_ben, 40) ]) () =
  Fx.to_script_context_data ~signatories ~validity_lower ~output_addrs:outputs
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

(* PAS-17 shell 2: program / params Context / purpose spending / type
   declarations / begin. Two arms over the declared action enum; the Pay
   arm reads the redeemer's signer, paid beneficiary and paid minimum; the
   Close arm reads an integer deadline. *)
let pay_close_source =
  {|program RedeemerVault;
params Context
purpose spending;
type Act = (Pay, Close);
begin
  case Context.Redeemer of
  Pay: begin
    require Context.Tx.SignedBy(Context.Redeemer.BytesField(0));
    require Context.Tx.ValuePaidToAtLeast(Context.Redeemer.BytesField(1), Context.Redeemer.IntField(2));
    accept
  end;
  Close: begin
    require Context.Validity.StartsAtOrAfter(Context.Redeemer.IntField(0));
    accept
  end
  end
end.|}

(* The Tag read: the Mint arm is the SECOND constructor (tag 1) and
   compares the live validity lower bound against the redeemer Constr's
   tag itself — 1 ≥ 1 accepts, 1 < 2 rejects; the Seed arm (tag 0) reads a
   signer field. *)
let tag_source =
  {|program TagGate;
params Context
purpose spending;
type Act = (Seed, Mint);
begin
  case Context.Redeemer of
  Seed: begin
    require Context.Tx.SignedBy(Context.Redeemer.BytesField(0));
    accept
  end;
  Mint: begin
    require Context.Validity.StartsAtOrAfter(Context.Redeemer.Tag);
    accept
  end
  end
end.|}

let wrong_slot_source =
  {|program WrongSlot;
params Context
purpose spending;
type Act = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Validity.StartsAtOrAfter(Context.Redeemer.BytesField(0));
    accept
  end;
  Stop: begin
    accept
  end
  end
end.|}

let bare_require_source =
  {|program BareRead;
params Context
purpose spending;
begin
  require Context.Redeemer.Tag;
  accept
end.|}

let negative_index_source =
  {|program NegativeIndex;
params Context
purpose spending;
type Act = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(Context.Redeemer.BytesField(-1));
    accept
  end;
  Stop: begin
    accept
  end
  end
end.|}

let unknown_context_source =
  {|program UnknownContext;
params Context
purpose spending;
type Act = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(NotContext.Redeemer.BytesField(0));
    accept
  end;
  Stop: begin
    accept
  end
  end
end.|}

let digest_slot_source =
  {|program DigestSlot;
params Context
purpose spending;
type Act = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Redeemer.Sha256(Context.Redeemer.BytesField(0));
    accept
  end;
  Stop: begin
    accept
  end
  end
end.|}

(* Mixed operand combos for ValuePaidToAtLeast (literal beneficiary +
   IntField amount) refuse: only the three uniform combos lower
   (lit/lit, datum/datum, field/field) — R-P report §2 consumption
   matrix, pinned here per review finding 3. The refusal is located at
   the require statement (first unsupported span), PASC-P5-E022. *)
let mixed_combo_source =
  {|program MixedCombo;
params Context
purpose spending;
type Act = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.ValuePaidToAtLeast("a3b8c4d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5", Context.Redeemer.IntField(0));
    accept
  end;
  Stop: begin
    accept
  end
  end
end.|}

(* Context.Redeemer.Sha256 keeps its exact prior semantics (additive-only
   law): literal digest + accept shell still compiles and evaluates — the
   matching preimage accepts, other bytes reject, exactly as GEN-6 pinned
   before this lane. *)
let sha256_prior_source =
  {|program PriorSha256;
params Context
begin
  require Context.Redeemer.Sha256("2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b");
  accept
end.|}

let secret_preimage = "secret"

(* ------------------------------------------------------------------ *)
(* Parse-positive on the PAS-17 shell (each new accessor in use)       *)
(* ------------------------------------------------------------------ *)

let test_shell2_parses_and_compiles _ =
  ignore (compile_ok "Pay/Close shell" pay_close_source);
  ignore (compile_ok "Tag shell" tag_source)

(* ------------------------------------------------------------------ *)
(* Semantics: concrete Constr redeemers                                *)
(* ------------------------------------------------------------------ *)

let test_pay_arm_accepts_matching_redeemer _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  let ctx =
    with_redeemer
      (U.Constr (Z.zero, [ U.B (Bytes.of_string "ben");
                           U.B (Bytes.of_string "ben");
                           U.I (Z.of_int 40) ]))
      (spending_ctx ())
  in
  accept artifact "Pay matching" ctx

let test_pay_arm_rejects_wrong_signer _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  reject artifact "Pay wrong signer"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string "mallory");
                            U.B (Bytes.of_string "ben");
                            U.I (Z.of_int 40) ]))
       (spending_ctx ()))

let test_pay_arm_rejects_below_minimum _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  (* The redeemer names the minimum: paid 40 against a demanded 50 must
     reject; the accept twin (40 ≥ 39) is covered by the accept case. *)
  reject artifact "Pay below minimum"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string "ben");
                            U.B (Bytes.of_string "ben");
                            U.I (Z.of_int 50) ]))
       (spending_ctx ~outputs:[ (pkh_ben, 40) ] ()))

(* Type mismatch: BytesField(1) aimed at an integer payload — the typed
   decode fails closed on the UnBData primitive. *)
let test_pay_arm_rejects_bytes_field_of_int_payload _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  rejects_with artifact "BytesField of int payload"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string "ben"); U.I (Z.of_int 5);
                            U.I (Z.of_int 40) ]))
       (spending_ctx ()))
    ~must_contain:"unbdata"

(* The Pay arm declares exactly three fields (indices 0..2): a short field
   list rejects fail-closed inside the arm's exact-arity tail walk. *)
let test_pay_arm_rejects_short_field_list _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  rejects_with artifact "Pay short field list"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string "ben");
                            U.B (Bytes.of_string "ben") ]))
       (spending_ctx ()))
    ~must_contain:"taillist"

(* … and a long field list rejects at the arm's exact-arity gate (named
   reject term; the evaluator renders it opaquely). *)
let test_pay_arm_rejects_long_field_list _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  reject artifact "Pay long field list"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string "ben");
                            U.B (Bytes.of_string "ben");
                            U.I (Z.of_int 40); U.I (Z.of_int 1) ]))
       (spending_ctx ()))

(* The Close arm declares exactly one field (index 0): StartsAtOrAfter
   holds when the validity lower is at or after the redeemer deadline. *)
let test_close_arm_accepts_and_rejects_deadline _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  accept artifact "Close at deadline"
    (with_redeemer (U.Constr (Z.of_int 1, [ U.I (Z.of_int 5) ]))
       (spending_ctx ~validity_lower:5 ()));
  reject artifact "Close before deadline"
    (with_redeemer (U.Constr (Z.of_int 1, [ U.I (Z.of_int 7) ]))
       (spending_ctx ~validity_lower:5 ()))

(* IntField(0) aimed at a bytes payload — the typed decode fails closed. *)
let test_close_arm_rejects_int_field_of_bytes_payload _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  rejects_with artifact "IntField of bytes payload"
    (with_redeemer (U.Constr (Z.of_int 1, [ U.B (Bytes.of_string "x") ]))
       (spending_ctx ~validity_lower:0 ()))
    ~must_contain:"unidata"

(* A bare-bytes redeemer is not a Constr: the whole read fails closed. *)
let test_non_constr_redeemer_rejects _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  rejects_with artifact "bare bytes redeemer"
    (with_redeemer (U.B (Bytes.of_string "bare"))
       (spending_ctx ~validity_lower:9 ()))
    ~must_contain:"unconstrdata"

(* Tag: the Mint arm (tag 1) requires the validity lower to be at or after
   the live tag — 1 ≥ 1 accepts, 1 < 2 rejects; the Seed arm (tag 0)
   requires the field-0 signer; other tags dispatch nowhere. *)
let test_tag_read_semantics _ =
  let artifact = compile_ok "Tag shell" tag_source in
  accept artifact "Tag at validity"
    (with_redeemer (U.Constr (Z.of_int 1, []))
       (spending_ctx ~validity_lower:1 ()));
  (* StartsAtOrAfter reads lower >= tag: a lower bound before the tag
     rejects (the tag is the arm's own tag, so this is the reachable
     reject side of the comparison). *)
  reject artifact "validity before tag"
    (with_redeemer (U.Constr (Z.of_int 1, []))
       (spending_ctx ~validity_lower:0 ()));
  reject artifact "unknown tag dispatches nowhere"
    (with_redeemer (U.Constr (Z.of_int 9, []))
       (spending_ctx ~validity_lower:0 ()));
  accept artifact "Seed with field signer"
    (with_redeemer (U.Constr (Z.zero, [ U.B (Bytes.of_string "ben") ]))
       (spending_ctx ()))

(* ------------------------------------------------------------------ *)
(* Located diagnostics (positions pinned by rp-probe on this source)   *)
(* ------------------------------------------------------------------ *)

let test_bytes_accessor_in_int_slot_located _ =
  assert_single_error
    ~label:"BytesField in int slot" ~code:"PASC-P5-E005" ~line:8 ~col:46
    wrong_slot_source

let test_bare_require_of_read_located _ =
  assert_single_error
    ~label:"bare require of a read" ~code:"PASC-P5-E010" ~line:5 ~col:28
    bare_require_source

let test_negative_index_located _ =
  assert_single_error
    ~label:"negative field index" ~code:"PASC-P5-E010" ~line:8 ~col:50
    negative_index_source

let test_unknown_context_located _ =
  assert_single_error
    ~label:"unknown context" ~code:"PASC-P5-E002" ~line:8 ~col:33
    unknown_context_source

let test_digest_slot_located _ =
  assert_single_error
    ~label:"redeemer read as digest" ~code:"PASC-P5-E010" ~line:8 ~col:37
    digest_slot_source

let test_mixed_paid_combo_located _ =
  assert_single_error
    ~label:"mixed paid combo (literal beneficiary + IntField amount)"
    ~code:"PASC-P5-E022" ~line:8 ~col:5 mixed_combo_source

(* ------------------------------------------------------------------ *)
(* Additive-only: the evidenced Sha256 family is unchanged             *)
(* ------------------------------------------------------------------ *)

let test_sha256_prior_semantics_unchanged _ =
  let artifact = compile_ok "prior Sha256" sha256_prior_source in
  accept artifact "prior sha256 preimage"
    (with_redeemer (U.B (Bytes.of_string secret_preimage)) (spending_ctx ()));
  reject artifact "prior sha256 non-preimage"
    (with_redeemer (U.B (Bytes.of_string "nope")) (spending_ctx ()))

let () =
  run_test_tt_main
    ("R-P redeemer field binds"
    >::: [
          "shell2 parses and compiles each accessor"
          >:: test_shell2_parses_and_compiles;
          "Pay arm accepts matching redeemer"
          >:: test_pay_arm_accepts_matching_redeemer;
          "Pay arm rejects wrong signer" >:: test_pay_arm_rejects_wrong_signer;
          "Pay arm rejects below-minimum payment"
          >:: test_pay_arm_rejects_below_minimum;
          "BytesField of int payload rejects on unBData"
          >:: test_pay_arm_rejects_bytes_field_of_int_payload;
          "short field list rejects fail-closed"
          >:: test_pay_arm_rejects_short_field_list;
          "long field list rejects fail-closed"
          >:: test_pay_arm_rejects_long_field_list;
          "Close arm deadline accept/reject"
          >:: test_close_arm_accepts_and_rejects_deadline;
          "IntField of bytes payload rejects on unIData"
          >:: test_close_arm_rejects_int_field_of_bytes_payload;
          "non-Constr redeemer rejects" >:: test_non_constr_redeemer_rejects;
          "Tag read semantics" >:: test_tag_read_semantics;
          "BytesField in int slot is located"
          >:: test_bytes_accessor_in_int_slot_located;
          "bare require of a read is located"
          >:: test_bare_require_of_read_located;
          "negative field index is located"
          >:: test_negative_index_located;
          "unknown context is located" >:: test_unknown_context_located;
          "redeemer read as digest is located" >:: test_digest_slot_located;
          "mixed paid combo is located" >:: test_mixed_paid_combo_located;
          "prior Sha256 semantics unchanged"
          >:: test_sha256_prior_semantics_unchanged;
        ])
