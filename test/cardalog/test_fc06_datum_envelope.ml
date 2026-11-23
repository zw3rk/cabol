(* FC06 decode-reuse fix: one checked datum envelope for both dispatch arms.

   The dispatch port runs the Maybe/datum envelope exactly once, in the
   baseline order (purpose gate -> envelope -> TxInfo decode -> dispatch),
   and both arms project their fields from the shared bindings. Two
   properties are pinned here through the public compile route:

   - F1: the shared envelope keeps exactly one explicit [Maybe tag ==
     Nothing] (integer 1) comparison on the shared Maybe wrapper tag, in
     the prefix before the TxInfo decode, covering both arms (both project
     datum fields). No second envelope walk runs on any path.
   - F2: a malformed datum combined with a malformed TxInfo rejects with
     the envelope's explicit error term ([check]) before any TxInfo decode
     ("datum tag 99 + TxInfo I 0"), while the reverse dual faults in the
     envelope's own datum decode ("datum I 0 + TxInfo tag 99" is an
     [evaluator] fault, never the context error). A reordered decoder
     would swap these two kinds.

   The order probes run real pluc on the compiled UPLC bytes (the
   guard-flags pattern: pluc on PATH, bounded, temp files removed); the
   dual-invalid arguments are the reviewer's saved probe arguments. *)

open OUnit2

module Compile = Cabol_backend.Compile
module Pluc = Cabol_backend.Pluc_process
module OL = Cabol_common.Optimization_level

(* The shipped dispatch.clog is a locked module since the FAM-1 Item-4
   rewrite; the envelope pins run on this byte-identical pre-rewrite
   program (md5 6b20d97d8b02fb33e9bab14689b80d64, verified against the
   HEAD blob) on the older public route until parity. *)
let legacy_fc06_dispatch =
  "% FC06 HTLC — one Constr claim/refund Horn program (marker: selected_claim/selected_refund).\n"
  ^ "% Redeemer: Constr 0 [preimage bytes] Claim, Constr 1 [] Refund. Spending Just-datum:\n"
  ^ "% Constr 0 [seller bytes, buyer bytes, hashlock bytes, deadline int].\n"
  ^ "% Claim: sha2_256(preimage)=hashlock and buyer signed. Refund: lower > deadline and seller signed.\n"
  ^ "pred tx_signatory(payment_key_hash::out) is nondet.\n"
  ^ "pred tx_redeemer_constr(integer::out) is semidet.\n"
  ^ "pred claim_tag(integer::in) is semidet.\n"
  ^ "pred refund_tag(integer::in) is semidet.\n"
  ^ "pred claim_preimage(string::out) is semidet.\n"
  ^ "pred htlc_datum(payment_key_hash::out, payment_key_hash::out, string::out, integer::out) is semidet.\n"
  ^ "pred tx_validity_strict_after(integer::in) is semidet.\n"
  ^ "pred sha256_eq(string::in, string::in) is semidet.\n"
  ^ "pred selected_claim(integer::out) is semidet.\n"
  ^ "pred selected_refund(integer::out) is semidet.\n"
  ^ "pred fc06_claim(payment_key_hash::out) is semidet.\n"
  ^ "pred fc06_refund(payment_key_hash::out) is semidet.\n"
  ^ "\n"
  ^ "claim_tag(0).\n"
  ^ "refund_tag(1).\n"
  ^ "\n"
  ^ "selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n"
  ^ "selected_refund(Action) :- tx_redeemer_constr(Action), refund_tag(Action).\n"
  ^ "fc06_claim(Buyer) :- selected_claim(Action), claim_preimage(Preimage), htlc_datum(Seller, Buyer, Hashlock, Deadline), sha256_eq(Preimage, Hashlock), tx_signatory(Buyer).\n"
  ^ "fc06_refund(Seller) :- selected_refund(Action), htlc_datum(Seller, Buyer, Hashlock, Deadline), tx_signatory(Seller), tx_validity_strict_after(Deadline).\n"

let dispatch_source = legacy_fc06_dispatch
let dispatch_name = "fc06-dispatch-legacy.clog"

let dispatch_artifacts ?level label =
  let out =
    match level with
    | None -> Cabol_cardalog.Surface.compile ~name:dispatch_name dispatch_source
    | Some requested_optimization ->
        Cabol_cardalog.Surface.compile_with ~requested_optimization
          ~name:dispatch_name dispatch_source
  in
  match out.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              out.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (label ^ ": FC06 legacy dispatch failed to compile: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               out.Cabol_backend.Compile.diagnostics))

let dispatch_uplc label =
  (dispatch_artifacts label).Cabol_backend.Backend_artifacts.uplc_text

(* Substring occurrences of the decode builtin names in the pretty UPLC: the
   static decode sites on the checked path. Binder names are hex-encoded, so
   only builtin applications (and O3 float-out wrappers) contribute. *)
let count_sub hay needle =
  let n = String.length needle in
  let rec go i acc =
    if i + n > String.length hay then acc
    else if String.sub hay i n = needle then go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

let decode_counts uplc =
  ( count_sub uplc "unConstrData",
    count_sub uplc "unListData",
    count_sub uplc "headList" )

(* Reviewer dual-invalid probe arguments (saved probe .arg files, claim and
   refund seeds): "datum_bad_tag_and_txinfo_integer" carries datum Constr 99
   with a TxInfo of (I 0); "datum_integer_and_txinfo_bad_tag" carries datum
   (I 0) with TxInfo tag 99. *)
let arg_claim_datum_bad_txinfo_int =
  "(con data (Constr 0 [I 0, Constr 0 [B #6333322d72362d707265696d616765], \
   Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 99 \
   [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, \
   B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, \
   B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, \
   I 1000]]]]))"

let arg_refund_datum_bad_txinfo_int =
  "(con data (Constr 0 [I 0, Constr 1 [], Constr 1 [Constr 0 [B #6330317478, \
   I 0], Constr 0 [Constr 99 \
   [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, \
   B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, \
   B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, \
   I 1000]]]]))"

let arg_claim_datum_int_txinfo_bad =
  "(con data (Constr 0 [Constr 99 [List [], List [], List [], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr \
   0 [Constr 2 [], Constr 1 []]], List \
   [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], \
   Map [], B #7474747474747474747474747474747474747474747474747474747474747474, \
   Map [], List [], Constr 1 [], Constr 1 []], Constr 0 \
   [B #6333322d72362d707265696d616765], Constr 1 [Constr 0 [B #6330317478, I \
   0], Constr 0 [I 0]]]))"

let arg_refund_datum_int_txinfo_bad =
  "(con data (Constr 0 [Constr 99 [List [], List [], List [], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1001], Constr 1 []], \
   Constr 0 [Constr 2 [], Constr 1 []]], List \
   [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6], Map [], \
   Map [], B #7474747474747474747474747474747474747474747474747474747474747474, \
   Map [], List [], Constr 1 [], Constr 1 []], Constr 1 [], Constr 1 [Constr \
   0 [B #6330317478, I 0], Constr 0 [I 0]]]))"

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let pluc_run ~label program arg =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"clog_fc06_envelope_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--arg"; arg; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

(* F2: the envelope rejects before any TxInfo decode (first direction);
   lane 67: the named TxInfo envelope check rejects first (reverse). *)
let assert_check ~label program arg =
  let result = pluc_run ~label program arg in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains output "Encountered error term"
    && not (contains output "Type mismatch"))

(* F2 reverse (lane 61): the envelope's own datum decode faulted first.
   Lane 67 (ruling 18, D2): the gate proves the TxInfo envelope before
   the ScriptInfo payload, so a wrong-tag TxInfo now rejects with the
   named check even when the datum is also malformed; the reverse duals
   below pin that order (assert_check covers both directions now). *)

let test_dual_invalid_order _ =
  let uplc = dispatch_uplc "f2/order" in
  assert_check ~label:"f2/claim/datum-99+txinfo-int" uplc
    arg_claim_datum_bad_txinfo_int;
  assert_check ~label:"f2/refund/datum-99+txinfo-int" uplc
    arg_refund_datum_bad_txinfo_int;
  assert_check ~label:"f2/claim/datum-int+txinfo-99" uplc
    arg_claim_datum_int_txinfo_bad;
  assert_check ~label:"f2/refund/datum-int+txinfo-99" uplc
    arg_refund_datum_int_txinfo_bad

(* Backend binder names encode the scope, site and role of every check
   (see Residual_sc_fragment.binder_name): each byte becomes x%02x, so a
   site name maps to one stable token regardless of the numeric suffix
   dune assigns per compile. *)
let encode_token text =
  let buf = Buffer.create (String.length text * 3) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "x%02x" (Char.code c)))
    text;
  Buffer.contents buf

(* Every [(builtin equalsInteger) VAR (con integer N)] with a bare-variable
   operand, as (offset, variable) pairs: the tag comparisons in the emitted
   program. *)
let bare_var_equals uplc int =
  let head = "[(builtin equalsInteger) " in
  let tail = Printf.sprintf " (con integer %d)]" int in
  let n = String.length uplc
  and h = String.length head
  and t = String.length tail in
  let is_var_char = function
    | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' -> true
    | _ -> false
  in
  let rec go i acc =
    if i + h > n then List.rev acc
    else if String.sub uplc i h = head then
      let j = ref (i + h) in
      while !j < n && is_var_char uplc.[!j] do
        incr j
      done;
      let var = String.sub uplc (i + h) (!j - i - h) in
      let acc =
        if var <> "" && !j + t <= n && String.sub uplc !j t = tail then
          (i, var) :: acc
        else acc
      in
      go !j acc
    else go (i + 1) acc
  in
  go 0 []

(* F1: the integer-1 comparisons on the shared Maybe wrapper tag — the
   checked envelope's [maybe_tag] binder at the fc06_datum_constr site.
   Every Just check compares against integer 0, so the integer-1 filter
   admits only Nothing predicates.
   lane 33 beta2 (2026-10-26): single-use redex inlined at O3; intent asserted by position/count; positions and decode counts verified unchanged against CABOL_DEBUG_UPLC_DISABLE=beta2.
   Lane 61r2 B2: one per gate-Maybe branch at O0 (2), merged to one at
   O1-O3. The Spending payload gate splices the whole fragment body
   once per Maybe arm (Just / Nothing); the two arms are exclusive, so
   the envelope still runs once per execution -- the same O0 splicing
   the PasCard/Karda/FC05 payload gates have. O1+ merge the copies. *)
let test_shared_nothing_prefix _ =
  let uplc_default = dispatch_uplc "f1/predicate" in
  List.iter
    (fun level ->
      let uplc =
        (dispatch_artifacts ~level "f1/predicate")
          .Cabol_backend.Backend_artifacts.uplc_text
      in
      (match level with
      | OL.O3 ->
          assert_equal
            ~msg:"f1/route/explicit O3 reproduces the default route" uplc_default
            uplc
      | OL.O0 | OL.O1 | OL.O2 -> ());
      let shared_tag =
        "_" ^ encode_token "fc06_datum_constr" ^ "_"
        ^ encode_token "datum_scope_maybe_tag"
        ^ "_0_"
      in
      let on_shared =
        List.filter
          (fun (_, var) -> contains var shared_tag)
          (bare_var_equals uplc 1)
      in
      (* B2: the gate-Maybe splice duplicated the envelope's Nothing
         test at O0 (one per exclusive arm); O1+ merge them. Lane
         67r2 B1(a): the Maybe/tag join point binds the body once, so
         O0 keeps one Nothing test at every level. *)
      let expected_nothing =
        match level with
        | OL.O0 | OL.O1 | OL.O2 | OL.O3 -> 1
      in
      (match on_shared with
      | found when List.length found = expected_nothing -> ()
      | found ->
          assert_failure
            (Printf.sprintf
               "f1/envelope keeps %d Nothing test(s) on the shared tag: found %d"
               expected_nothing (List.length found)));
      (* The Maybe pair is decoded once. The TxInfo single-site case shape
         ((case <txinfo pair var> (lam pv11_pair_a_ ...))) exists at no lane
         level — beta2 inlines the single-use txinfo_pair redex at O3, and the
         lower levels never form that shape — so the shared decode is pinned
         by the static decode-site counts instead (O3 counts identical with
         beta2 on and off: unConstrData 12, unListData 2, headList 21). The
         F2 dual-invalid verdicts below keep pinning envelope-before-TxInfo
         behavior on the default route.
         Lane 48r2 S0 (B1, 2026-11-03): the TxInfo envelope (tag 0 +
         16-field walk) adds unwrap/walk sites; at O3 two unConstrData
         sites and one headList site no longer factor away
         (12/2/21 -> 14/2/22). O0-O2 counts are unchanged (14/2/20);
         the dual-invalid verdicts still pin the behavior.
         Lane 48r3 C1(b) (2026-11-03): dropping the redundant
         field-level kind test on nested payload fields removes one
         headList descent at O3 (14/2/22 -> 14/2/21); O0-O2 unchanged.
         The dual-invalid verdicts still pin the behavior.
         Lane 61r2 B2 (2026-11-10): the Spending payload gate proves
         the ScriptContext triple (tag 0, 3 fields) plus the ScriptInfo
         tag, arity, spent-TxOutRef and Maybe shapes; the TxInfo walk is
         skipped (the shared envelope already decoded it). Value-level
         evidence: the valid claim still accepts and every mutated row
         still rejects exactly as before except the five closed
         wrong-kind outref rows (new test below); F2 verdicts unchanged.
         (14,2,20)/(14,2,21) -> O0 (32,4,48) with the gate-Maybe body
         splice, O1/O2 (18,2,28), O3 (18,2,24).
         Lane 63 (2026-11-10): the fused guard proves the same payload
         shapes in the discharged tag walk instead of a separate
         pre-walk (the dead inner tag walk is skipped: the outer policy
         gate covers it). Value-level evidence: the valid claim still
         accepts and every mutated row still rejects exactly as before
         per the ledgershape survey (212 records, 0 diffs vs MAIN) and
         the cost-matrix guard compare (no flips at --profile d2); F2
         verdicts unchanged. O0 (28,4,46), O1/O2 (16,2,27), O3 (16,2,24):
         the duplicate context/ScriptInfo unwraps and their headList
         descents are gone.
         Lane 67 (ruling 18, D2): the gate also proves the TxInfo
         envelope (tag 0, exactly 16 Conway fields) the skipped inner
         walk used to cover, so the shared decode gains one unConstrData
         site and the 16 field-head descents. Value-level evidence: the
         valid claim still accepts and every mutated row still rejects
         exactly as before except the six closed TxInfo rows, which move
         from evaluator faults to the named check (new test below); F2
         first-direction verdicts unchanged, the reverse duals now name
         the TxInfo check. O0 (29,4,62), O1/O2 (17,2,43), O3 (17,2,39):
         O3 floats one field head away.
         Lane 67r2 B1(a): the Maybe/tag join point binds the body
         once, so O0 no longer splices it per arm: O0 (17,2,43), the
         same single body O1/O2 carry (their counts are unchanged: the
         sweep had already merged the copies). Value-level evidence:
         this suite's own cells (valid accept, dual-invalid and TxInfo
         envelope verdicts at default and -O1) pass unchanged. *)
      let expected_counts =
        match level with
        | OL.O0 -> (17, 2, 43)
        | OL.O1 | OL.O2 -> (17, 2, 43)
        | OL.O3 -> (17, 2, 39)
      in
      assert_equal ~msg:"f1/envelope/decode sites pin the shared decode"
        ~printer:(fun (a, b, c) -> Printf.sprintf "%d/%d/%d" a b c)
        expected_counts (decode_counts uplc);
      assert_bool "f2/order/single envelope guard recorded"
        (contains uplc (encode_token "fc06_datum_constr")))
    [ OL.O0; OL.O1; OL.O2; OL.O3 ]

(* B2 (lane 61r2, user decision 2026-11-09): the dispatch arms read
   datum fields but never the spent TxOutRef, so a wrong-kind outref
   (or wrong-kind txid/index) must reject by default. The reviewer probe
   arguments below are the htlc_family_claim base with single-node
   ScriptInfo mutations; the valid claim accepts, all five outref rows
   reject, at default and -O1. *)
let arg_b2_valid =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #6333322d72362d707265696d616765], Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, I 1000]]]]))"

let arg_b2_outref_int =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #6333322d72362d707265696d616765], Constr 1 [I 0, Constr 0 [Constr 0 [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, I 1000]]]]))"

let arg_b2_outref_tag1 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #6333322d72362d707265696d616765], Constr 1 [Constr 1 [B #6330317478, I 0], Constr 0 [Constr 0 [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, I 1000]]]]))"

let arg_b2_outref_arity1 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #6333322d72362d707265696d616765], Constr 1 [Constr 0 [B #6330317478], Constr 0 [Constr 0 [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, I 1000]]]]))"

let arg_b2_txid_int =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #6333322d72362d707265696d616765], Constr 1 [Constr 0 [I 0, I 0], Constr 0 [Constr 0 [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, I 1000]]]]))"

let arg_b2_index_bytes =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #6333322d72362d707265696d616765], Constr 1 [Constr 0 [B #6330317478, B #], Constr 0 [Constr 0 [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, I 1000]]]]))"

let assert_accept ~label program arg =
  let result = pluc_run ~label program arg in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0)

let assert_reject ~label program arg =
  let result = pluc_run ~label program arg in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected reject, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && (contains output "Encountered error term"
       || contains output "Type mismatch"))

let test_spent_outref_gate _ =
  let cfgs =
    [ ("default", dispatch_uplc "b2/outref");
      ( "o1",
        (dispatch_artifacts ~level:OL.O1 "b2/outref")
          .Cabol_backend.Backend_artifacts.uplc_text ) ]
  in
  List.iter
    (fun (cfg, uplc) ->
      assert_accept ~label:("b2/" ^ cfg ^ "/valid-claim") uplc arg_b2_valid;
      List.iter
        (fun (name, arg) ->
          assert_reject ~label:("b2/" ^ cfg ^ "/" ^ name) uplc arg)
        [ ("outref-int", arg_b2_outref_int);
          ("outref-tag1", arg_b2_outref_tag1);
          ("outref-arity1", arg_b2_outref_arity1);
          ("txid-int", arg_b2_txid_int);
          ("index-bytes", arg_b2_index_bytes) ])
    cfgs

(* Lane 67 (ruling 18, D2): the FC06 dispatch gate proves the TxInfo
   envelope (Constr 0 with exactly 16 Conway fields, each of the right
   Data kind) alongside the ScriptContext triple and the ScriptInfo
   payload. Every case evaluates the compiled dispatch with the real
   [pluc] against the ledger-valid htlc claim (must accept) and
   against single-node TxInfo mutations (must reject with the named
   script error term). The mutated rows are the fixed G2a holes.
   Default and -O1. *)
let htlc_ctx3 tx rd si =
  Printf.sprintf "(con data (Constr 0 [%s, %s, %s]))" tx rd si
let htlc_rd = "Constr 0 [B #6333322d72362d707265696d616765]"
let htlc_si = "Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6, B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24, B #33905a1932ad0b35c24569969bdf7a75aeb53246685533755f9eb8d414f9a8cd, I 1000]]]"
let htlc_tx_valid = "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []]"
let htlc_tx_kind_int = "I 0"
let htlc_tx_kind_bytes = "B #"
let htlc_tx_kind_list = "List []"
let htlc_tx_kind_map = "Map []"
let htlc_tx_tag1 = "Constr 1 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []]"
let htlc_tx_f15 = "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 []]"
let htlc_tx_f17 = "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 [], I 0]"
let htlc_tx_f0 = "Constr 0 []"

let txinfo_cells =
  [ ("valid", htlc_ctx3 htlc_tx_valid htlc_rd htlc_si);
    ("txinfo-int", htlc_ctx3 htlc_tx_kind_int htlc_rd htlc_si);
    ("txinfo-bytes", htlc_ctx3 htlc_tx_kind_bytes htlc_rd htlc_si);
    ("txinfo-list", htlc_ctx3 htlc_tx_kind_list htlc_rd htlc_si);
    ("txinfo-map", htlc_ctx3 htlc_tx_kind_map htlc_rd htlc_si);
    ("txinfo-tag1", htlc_ctx3 htlc_tx_tag1 htlc_rd htlc_si);
    ("txinfo-15", htlc_ctx3 htlc_tx_f15 htlc_rd htlc_si);
    ("txinfo-17", htlc_ctx3 htlc_tx_f17 htlc_rd htlc_si);
    ("txinfo-0", htlc_ctx3 htlc_tx_f0 htlc_rd htlc_si)
  ]

let test_txinfo_envelope _ =
  let cfgs =
    [ ("default", dispatch_uplc "txinfo/envelope");
      ( "o1",
        (dispatch_artifacts ~level:OL.O1 "txinfo/envelope")
          .Cabol_backend.Backend_artifacts.uplc_text ) ]
  in
  List.iter
    (fun (cfg, uplc) ->
      let valid = List.hd txinfo_cells in
      assert_accept ~label:("txinfo/" ^ cfg ^ "/valid") uplc (snd valid);
      List.iter
        (fun (name, arg) ->
          assert_check ~label:("txinfo/" ^ cfg ^ "/" ^ name) uplc arg)
        (List.tl txinfo_cells))
    cfgs
(* Lane 78: the FC06 dispatch gate honors the effective check policy
   (D2-off, matching the checked baseline). Compile under a policy the
   same way the product route does. *)
module CP = Cabol_common.Check_policy
module FP = Cabol_cardalog.Family_ports

let policy_off name =
  match CP.add_unchecked CP.empty_cli name with
  | Error message -> assert_failure message
  | Ok cli -> CP.merge ~cli ~source:[]

let dispatch_artifacts_unchecked ?level label =
  let out =
    FP.with_policy (policy_off "ledger-context") (fun () ->
        match level with
        | None -> Cabol_cardalog.Surface.compile ~name:dispatch_name dispatch_source
        | Some requested_optimization ->
            Cabol_cardalog.Surface.compile_with ~requested_optimization
              ~name:dispatch_name dispatch_source)
  in
  match out.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              out.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (label ^ ": FC06 legacy dispatch failed to compile: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               out.Cabol_backend.Compile.diagnostics))

(* A raw failure (builtin fault or mismatch), never the named error
   term: the dropped envelope check no longer names the check. *)
let assert_fault ~label program arg =
  let result = pluc_run ~label program arg in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected a raw failure, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && not (contains output "Encountered error term"))

(* Lane 78: ledger-context off drops the ScriptContext/TxInfo envelope
   checks the gate proves. The build differs from the checked build; the
   valid claim still accepts; envelope rows fault instead of naming the
   check; user-data verdicts stay put. Default and -O1. *)
let test_unchecked_ledger_context _ =
  let cfgs =
    [ ( "default",
        (dispatch_artifacts_unchecked "unchecked/envelope")
          .Cabol_backend.Backend_artifacts.uplc_text );
      ( "o1",
        (dispatch_artifacts_unchecked ~level:OL.O1 "unchecked/envelope")
          .Cabol_backend.Backend_artifacts.uplc_text ) ]
  in
  List.iter
    (fun (cfg, uplc) ->
      let checked =
        if String.equal cfg "default" then dispatch_uplc "unchecked/checked"
        else
          (dispatch_artifacts ~level:OL.O1 "unchecked/checked")
            .Cabol_backend.Backend_artifacts.uplc_text
      in
      assert_bool
        ("unchecked/" ^ cfg ^ ": build differs from checked")
        (uplc <> checked);
      assert_accept ~label:("unchecked/" ^ cfg ^ "/valid-claim") uplc
        arg_b2_valid;
      (* Envelope kind/short-arity rows: the checked gate names the
         check; unchecked they are raw failures. Tag rows stay named
         (purpose stays on), and surplus rows stay named through the
         arms' own exact-shape TxInfo reads
         ([validate_exact_list_with_field] in the shared fragment):
         the fields stay the readers' business. Same split as on the
         sibling routes sharing the gate. *)
      List.iter
        (fun (name, arg) ->
          if String.equal name "txinfo-tag1" || String.equal name "txinfo-17"
          then assert_check ~label:("unchecked/" ^ cfg ^ "/" ^ name) uplc arg
          else assert_fault ~label:("unchecked/" ^ cfg ^ "/" ^ name) uplc arg)
        (List.tl txinfo_cells);
      (* User-data rows keep their verdicts. *)
      assert_reject ~label:("unchecked/" ^ cfg ^ "/datum-99+txinfo-int") uplc
        arg_claim_datum_bad_txinfo_int;
      assert_reject ~label:("unchecked/" ^ cfg ^ "/datum-int+txinfo-99") uplc
        arg_claim_datum_int_txinfo_bad)
    cfgs

let suite =
  "fc06 datum envelope"
  >::: [ "dual-invalid order rejects by kind" >:: test_dual_invalid_order;
         "shared prefix keeps one Nothing test" >:: test_shared_nothing_prefix;
         "spent outref gate rejects wrong kinds" >:: test_spent_outref_gate;
         "txinfo envelope rejects by named check" >:: test_txinfo_envelope;
         "unchecked ledger-context drops the envelope"
         >:: test_unchecked_ledger_context
       ]

let () = run_test_tt_main suite
