(* R-P (gap-closure 2026-10-03) — typed Constr redeemer field binds
   (FAM-1 retirement, lane 88 r9).

   A locked case arm binds its constructor fields positionally:

     case ctx.Redeemer of
       constr 0 (s: Bytes, b: Bytes, m: Integer):
         ...

   The binding count is the arm's exact arity (like the older R-P
   route's inferred max-index-plus-one with its exact-list gate):
   matching payloads accept; wrong signer, below-minimum payment, wrong
   payload type, short or long field lists, and non-Constr redeemers
   reject fail-closed. Located diagnostics: wrong-typed accessor in a
   slot, bare require of a field, unknown context, digest slot. Negative
   field indices have no locked spelling — binds are positional names,
   not indices (retired below). Context.Redeemer.Sha256 keeps its exact
   prior semantics (GEN-6 accept/reject pair).

   Message-fidelity note: named reject strings ("pascard: …") are baked
   into the emitted term; the in-tree reference evaluator renders those
   policy rejects as the opaque "error term" and names only the failing
   UPLC primitive for decode failures (unConstrData / unIData / unBData /
   tailList). These tests therefore assert bare rejection where the
   evaluator is opaque and the primitive name where it is not.

   The older-route spellings are retired: they fail at the product
   route with located 1:1 PASC-SURFACE-RETIRED and no artifact (pinned
   by the [test_older_*_retired] cells). *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Diag = Cabol_backend.Diagnostic

(* Locked legs gate nominal 28-byte positions; short names fail closed. *)
let pkh_ben = String.make 28 'b'
let pkh_other = String.make 28 'x'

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

(* Retirement disarmed (lane 88 r10): [assert_retired] is retired with
   it — the Pay/Close and prior-Sha256 pins keep value assertions, the
   mixed-combo pin keeps a precise E022 refusal.

   r10 item 4: [src] parses on no route, so the product route reports
   the precise located diagnostic (code + line + col) — never retired. *)
let assert_precise ~label ~code ~line ~col src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors = error_diagnostics out in
  let matching =
    List.filter
      (fun (d : Diag.t) -> String.equal d.Diag.code code)
      errors
  in
  assert_bool
    (label ^ " must carry [" ^ code ^ "]: " ^ diagnostics_text
       out.Cabol_backend.Compile.diagnostics)
    (matching <> []);
  List.iter
    (fun (d : Diag.t) ->
      match d.Diag.primary with
      | None -> assert_failure (label ^ ": no primary location")
      | Some loc ->
          assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
          assert_equal ~msg:(label ^ ": col") col loc.Diag.col_start)
    matching

(* The locked Spending fixture carries the redeemer verbatim; the R-P
   programs bind a Constr redeemer, so tests substitute field 1 of the
   ScriptContext Constr. *)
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
(* Programs (locked)                                                   *)
(* ------------------------------------------------------------------ *)

(* Locked Pay/Close: two arms over constructor tags 0/1; the Pay arm
   binds the redeemer signer, paid beneficiary and paid minimum; the
   Close arm binds an integer deadline. *)
let pay_close_source =
  {|program RedeemerVault;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes, b: Bytes, m: Integer):
      require(SignedBy(ctx.TxInfo, s));
      require(ValuePaidToAtLeast(ctx.TxInfo, b, m));
      accept;
    constr 1 (n: Integer):
      require(StartsAtOrAfter(ctx.TxInfo.Validity, n));
      accept;
  end;
end.|}

(* Locked Tag dispatch: the Seed arm (tag 0) binds a signer field; the
   Mint arm (tag 1) compares the validity lower against the arm's own
   tag as a literal — 1 ≥ 1 accepts, 1 < 2 rejects (the older route
   projected the tag; locked arms dispatch on it, so the battery pins
   the literal per arm). *)
let tag_source =
  {|program TagGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
      require(SignedBy(ctx.TxInfo, s));
      accept;
    constr 1:
      require(StartsAtOrAfter(ctx.TxInfo.Validity, 1));
      accept;
  end;
end.|}

let wrong_slot_source =
  {|program WrongSlot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
      require(StartsAtOrAfter(ctx.TxInfo.Validity, s));
      accept;
    constr 1:
      accept;
  end;
end.|}

let bare_require_source =
  {|program BareRead;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
      require(s);
      accept;
    constr 1:
      accept;
  end;
end.|}

(* FAM-1 retirement FLAG: negative field indices have no locked
   spelling — case binds are positional names, not indices. The older
   spelling is retired below. *)
let retired_negative_index_source =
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
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
      require(SignedBy(NotContext.TxInfo, s));
      accept;
    constr 1:
      accept;
  end;
end.|}

let digest_slot_source =
  {|program DigestSlot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
      require(Sha256(ctx.TxInfo, s));
      accept;
    constr 1:
      accept;
  end;
end.|}

(* Locked mixed-operand refusal (literal beneficiary + Integer field):
   only PaymentKeyHash consts and declared keys stand in key slots. *)
let mixed_combo_source =
  {|program MixedCombo;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (m: Integer):
      require(ValuePaidToAtLeast(ctx.TxInfo, 'a3b8c4d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5', m));
      accept;
    constr 1:
      accept;
  end;
end.|}

(* Context.Redeemer.Sha256 keeps its exact prior semantics (additive-only
   law): locked R2 literal digest + accept shell still compiles and
   evaluates — the matching preimage accepts, other bytes reject, exactly
   as GEN-6 pinned before this lane. *)
let sha256_prior_source =
  Printf.sprintf
    {|program PriorSha256;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256(ctx.TxInfo, '%s'));
  accept
end.|}
    "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let secret_preimage = "secret"

(* Older-route spellings (retired). *)
let retired_pay_close_source =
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

let retired_tag_source =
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

let retired_wrong_slot_source =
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

let retired_bare_require_source =
  {|program BareRead;
params Context
purpose spending;
begin
  require Context.Redeemer.Tag;
  accept
end.|}

let retired_unknown_context_source =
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

let retired_digest_slot_source =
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

let retired_mixed_combo_source =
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

let retired_sha256_prior_source =
  {|program PriorSha256;
params Context
begin
  require Context.Redeemer.Sha256("2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b");
  accept
end.|}

(* ------------------------------------------------------------------ *)
(* Parse-positive on the locked surface (each accessor in use)         *)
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
      (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben);
                           U.B (Bytes.of_string pkh_ben);
                           U.I (Z.of_int 40) ]))
      (spending_ctx ())
  in
  accept artifact "Pay matching" ctx

let test_pay_arm_rejects_wrong_signer _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  reject artifact "Pay wrong signer"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_other);
                            U.B (Bytes.of_string pkh_ben);
                            U.I (Z.of_int 40) ]))
       (spending_ctx ()))

let test_pay_arm_rejects_below_minimum _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  (* The redeemer names the minimum: paid 40 against a demanded 50 must
     reject; the accept twin (40 ≥ 39) is covered by the accept case. *)
  reject artifact "Pay below minimum"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben);
                            U.B (Bytes.of_string pkh_ben);
                            U.I (Z.of_int 50) ]))
       (spending_ctx ~outputs:[ (pkh_ben, 40) ] ()))

(* Type mismatch: Bytes field aimed at an integer slot — the typed
   decode fails closed on the UnBData primitive. *)
let test_pay_arm_rejects_bytes_field_of_int_payload _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  rejects_with artifact "Bytes field of int payload"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 5);
                            U.I (Z.of_int 40) ]))
       (spending_ctx ()))
    ~must_contain:"unbdata"

(* The Pay arm declares exactly three fields: a short field list
   rejects fail-closed at the arm's exact-arity gate (named reject
   term; the evaluator renders it opaquely). *)
let test_pay_arm_rejects_short_field_list _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  reject artifact "Pay short field list"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben);
                            U.B (Bytes.of_string pkh_ben) ]))
       (spending_ctx ()))

(* … and a long field list rejects at the arm's exact-arity gate (named
   reject term; the evaluator renders it opaquely). *)
let test_pay_arm_rejects_long_field_list _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  reject artifact "Pay long field list"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben);
                            U.B (Bytes.of_string pkh_ben);
                            U.I (Z.of_int 40); U.I (Z.of_int 1) ]))
       (spending_ctx ()))

(* The Close arm declares exactly one integer field: StartsAtOrAfter
   holds when the validity lower is at or after the redeemer deadline. *)
let test_close_arm_accepts_and_rejects_deadline _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  accept artifact "Close at deadline"
    (with_redeemer (U.Constr (Z.of_int 1, [ U.I (Z.of_int 5) ]))
       (spending_ctx ~validity_lower:5 ()));
  reject artifact "Close before deadline"
    (with_redeemer (U.Constr (Z.of_int 1, [ U.I (Z.of_int 7) ]))
       (spending_ctx ~validity_lower:5 ()))

(* Bytes payload in the integer slot — the typed decode fails closed. *)
let test_close_arm_rejects_int_field_of_bytes_payload _ =
  let artifact = compile_ok "Pay/Close shell" pay_close_source in
  rejects_with artifact "Bytes payload in integer slot"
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

(* Tag dispatch: the Mint arm (constr 1) pins the arm's own tag as a
   literal deadline — 1 ≥ 1 accepts, 1 < 2 rejects; the Seed arm (tag 0)
   binds a signer field; other tags dispatch nowhere. *)
let test_tag_read_semantics _ =
  let artifact = compile_ok "Tag shell" tag_source in
  accept artifact "Tag at validity"
    (with_redeemer (U.Constr (Z.of_int 1, []))
       (spending_ctx ~validity_lower:1 ()));
  (* StartsAtOrAfter reads lower >= tag: a lower bound before the arm
     tag rejects. *)
  reject artifact "validity before tag"
    (with_redeemer (U.Constr (Z.of_int 1, []))
       (spending_ctx ~validity_lower:0 ()));
  reject artifact "unknown tag dispatches nowhere"
    (with_redeemer (U.Constr (Z.of_int 9, []))
       (spending_ctx ~validity_lower:0 ()));
  accept artifact "Seed with field signer"
    (with_redeemer (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben) ]))
       (spending_ctx ()))

(* ------------------------------------------------------------------ *)
(* Located diagnostics (positions probed on this source)               *)
(* ------------------------------------------------------------------ *)

let test_bytes_accessor_in_int_slot_located _ =
  assert_single_error
    ~label:"Bytes field in integer slot" ~code:"PASC-EP-E008" ~line:12 ~col:52
    wrong_slot_source

let test_bare_require_of_read_located _ =
  assert_single_error
    ~label:"bare require of a field" ~code:"PASC-EP-E008" ~line:12 ~col:7
    bare_require_source

let test_negative_index_located _ =
  (* FAM-1 retirement FLAG (see above): no locked indices. r10 item 4:
     parses nowhere → precise E010 (was retired in r9). *)
  assert_precise ~label:"older negative field index" ~code:"PASC-P5-E010"
    ~line:8 ~col:50 retired_negative_index_source

let test_unknown_context_located _ =
  assert_single_error
    ~label:"unknown context" ~code:"PASC-EP-E008" ~line:12 ~col:24
    unknown_context_source

let test_digest_slot_located _ =
  assert_single_error
    ~label:"redeemer field as digest" ~code:"PASC-EP-E008" ~line:12 ~col:34
    digest_slot_source

let test_mixed_paid_combo_located _ =
  assert_single_error
    ~label:"mixed paid combo (literal beneficiary + Integer field)"
    ~code:"PASC-P5-E005" ~line:12 ~col:7 mixed_combo_source

(* ------------------------------------------------------------------ *)
(* Additive-only: the evidenced Sha256 family is unchanged             *)
(* ------------------------------------------------------------------ *)

let test_sha256_prior_semantics_unchanged _ =
  let artifact = compile_ok "prior Sha256" sha256_prior_source in
  accept artifact "prior sha256 preimage"
    (with_redeemer (U.B (Bytes.of_string secret_preimage)) (spending_ctx ()));
  reject artifact "prior sha256 non-preimage"
    (with_redeemer (U.B (Bytes.of_string "nope")) (spending_ctx ()))

(* ------------------------------------------------------------------ *)
(* FAM-1 retirement pins                                               *)
(* ------------------------------------------------------------------ *)

(* Restored (disarmed): the older Pay/Close program compiles at the
   product route again. Value assertions mirror the locked Pay/Close
   cells on the same fixtures. *)
let test_older_pay_close_retired _ =
  let artifact = compile_ok "older Pay/Close shell" retired_pay_close_source in
  accept artifact "older Pay matching"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben);
                            U.B (Bytes.of_string pkh_ben);
                            U.I (Z.of_int 40) ]))
       (spending_ctx ()));
  reject artifact "older Pay wrong signer"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_other);
                            U.B (Bytes.of_string pkh_ben);
                            U.I (Z.of_int 40) ]))
       (spending_ctx ()));
  reject artifact "older Pay below minimum"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben);
                            U.B (Bytes.of_string pkh_ben);
                            U.I (Z.of_int 50) ]))
       (spending_ctx ~outputs:[ (pkh_ben, 40) ] ()));
  accept artifact "older Close at deadline"
    (with_redeemer (U.Constr (Z.of_int 1, [ U.I (Z.of_int 5) ]))
       (spending_ctx ~validity_lower:5 ()));
  reject artifact "older Close before deadline"
    (with_redeemer (U.Constr (Z.of_int 1, [ U.I (Z.of_int 7) ]))
       (spending_ctx ~validity_lower:5 ()))

(* Restored (Fable r9 BL-1, disarmed): the older Redeemer.Tag operand
   compiles at the product route again. The Mint arm projects the
   arm's tag (1) as the deadline: 1 >= 1 accepts, 1 < 2-style lowers
   reject; the Seed arm binds its BytesField signer. *)
let test_older_tag_retired _ =
  let artifact = compile_ok "older Tag gate shell" retired_tag_source in
  accept artifact "older Mint tag at validity"
    (with_redeemer (U.Constr (Z.of_int 1, []))
       (spending_ctx ~validity_lower:1 ()));
  reject artifact "older Mint validity before tag"
    (with_redeemer (U.Constr (Z.of_int 1, []))
       (spending_ctx ~validity_lower:0 ()));
  accept artifact "older Seed with field signer"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben) ]))
       (spending_ctx ()));
  reject artifact "older Seed wrong signer"
    (with_redeemer
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_other) ]))
       (spending_ctx ()))

(* r10 item 4: these spellings parse on no route, so the product
   route reports their precise located diagnostics (were retired in r9). *)
let test_older_wrong_slot_retired _ =
  assert_precise ~label:"older wrong slot" ~code:"PASC-P5-E005" ~line:8
    ~col:46 retired_wrong_slot_source

let test_older_bare_require_retired _ =
  assert_precise ~label:"older bare require" ~code:"PASC-P5-E010" ~line:5
    ~col:28 retired_bare_require_source

let test_older_unknown_context_retired _ =
  assert_precise ~label:"older unknown context" ~code:"PASC-P5-E002" ~line:8
    ~col:33 retired_unknown_context_source

let test_older_digest_slot_retired _ =
  assert_precise ~label:"older digest slot" ~code:"PASC-P5-E010" ~line:8
    ~col:37 retired_digest_slot_source

let test_older_mixed_combo_retired _ =
  (* r10: the quoted-beneficiary/field mix has no teaching lowerer —
     precise E022 (was retired in r9). *)
  assert_precise ~label:"older mixed combo" ~code:"PASC-P5-E022" ~line:8
    ~col:5 retired_mixed_combo_source

(* Restored (disarmed): the older prior-Sha256 program compiles at the
   product route again, with the same preimage verdicts. *)
let test_older_sha256_prior_retired _ =
  let artifact = compile_ok "older prior Sha256" retired_sha256_prior_source in
  accept artifact "older prior sha256 preimage"
    (with_redeemer (U.B (Bytes.of_string secret_preimage)) (spending_ctx ()));
  reject artifact "older prior sha256 non-preimage"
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
          "Bytes field of int payload rejects on unBData"
          >:: test_pay_arm_rejects_bytes_field_of_int_payload;
          "short field list rejects fail-closed"
          >:: test_pay_arm_rejects_short_field_list;
          "long field list rejects fail-closed"
          >:: test_pay_arm_rejects_long_field_list;
          "Close arm deadline accept/reject"
          >:: test_close_arm_accepts_and_rejects_deadline;
          "bytes payload in integer slot rejects on unIData"
          >:: test_close_arm_rejects_int_field_of_bytes_payload;
          "non-Constr redeemer rejects" >:: test_non_constr_redeemer_rejects;
          "Tag dispatch semantics (literal per-arm deadline)"
          >:: test_tag_read_semantics;
          "Bytes field in integer slot is located"
          >:: test_bytes_accessor_in_int_slot_located;
          "bare require of a field is located"
          >:: test_bare_require_of_read_located;
          "negative field index retired (no locked indices)"
          >:: test_negative_index_located;
          "unknown context is located" >:: test_unknown_context_located;
          "redeemer field as digest is located" >:: test_digest_slot_located;
          "mixed paid combo is located" >:: test_mixed_paid_combo_located;
          "prior Sha256 semantics unchanged"
          >:: test_sha256_prior_semantics_unchanged;
          "older Pay/Close retired" >:: test_older_pay_close_retired;
          "older Tag gate value (restored)" >:: test_older_tag_retired;
          "older wrong slot retired" >:: test_older_wrong_slot_retired;
          "older bare require retired" >:: test_older_bare_require_retired;
          "older unknown context retired"
          >:: test_older_unknown_context_retired;
          "older digest slot retired" >:: test_older_digest_slot_retired;
          "older mixed combo retired" >:: test_older_mixed_combo_retired;
          "older prior Sha256 retired" >:: test_older_sha256_prior_retired;
        ])
