(* Lane 61: ledger-shape payload regressions for the CardaLog FC05
   dispatch route. Lane 94 r25 (ADDENDUM 12(3)(7)): the public
   [cardalog compile] older route is retired — the shipped dispatch is a
   locked module again, and the cells below pin the pre-rewrite Horn
   program (inlined) through Surface.compile as an internal library
   helper (ADDENDUM 15), evaluating the compiled dispatch with the real
   [pluc].

   The claim arm reads datum fields but never the spent TxOutRef; every
   case evaluates the compiled dispatch with the real [pluc] against the
   ledger-valid vault claim (must accept) and against single-node
   ScriptInfo payload mutations (must reject). The mutated rows are the
   fixed holes: the spent TxOutRef of the wrong kind, of the wrong tag,
   the TxId of the wrong kind, and the out-point index of the wrong
   kind. Datum contents inside Just stay readers' business and are not
   pinned here.
   Env: CARDALOG_FC05_DISPATCH. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    i + n <= String.length hay
    && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let run_pluc uplc_path arg =
  assert_bool "pluc is required for ledger-shape value tests"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ledgershape-pluc" ".stdout" in
  let err_path = Filename.temp_file "ledgershape-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr out_fd;
      close_noerr err_fd;
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let argv =
        [| "pluc"; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg";
           arg |]
      in
      let pid = Unix.create_process "pluc" argv Unix.stdin out_fd err_fd in
      close_noerr out_fd;
      close_noerr err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file out_path, read_file err_path))

type verdict = Accept | Reject

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label
           blob)
  else if
    contains blob "Encountered error term" || contains blob "Type mismatch:"
    || contains blob "Evaluation error:"
  then Reject
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let show = function Accept -> "accept" | Reject -> "reject"

(* Lane 67r2 N5: at -O1 every gap reject must come from a named check
   (the script error term), not an evaluator fault. Mirrors the FC06
   [assert_check]: the error term fires and no [Type mismatch] does. *)
let assert_named_check label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  assert_bool
    (Printf.sprintf "%s: expected the named script-error check, output %s"
       label
       (String.escaped blob))
    (code <> 0
    && contains blob "Encountered error term"
    && not (contains blob "Type mismatch"))

(** Pre-rewrite FC05 dispatch (one Constr claim/cancel Horn program). The
    shipped dispatch.clog is a locked module since the FAM-1 rewrite; this
    older-route program is byte-identical to the pre-rewrite source (verified
    against d76427e0d^). Lane 94 r25 (ADDENDUM 12(3)(7)): the public
    [cardalog compile] older route is retired — the shipped dispatch is a
    locked module again, and the cells keep the pre-rewrite program on
    Surface.compile as an internal library helper (ADDENDUM 15).
    CARDALOG_FC05_DISPATCH still overrides the source for ad-hoc runs. *)
let legacy_dispatch_source =
  "% FC05 vault \xe2\x80\x94 one Constr claim/cancel Horn program (marker: selected_claim/selected_cancel).\n"
  ^ "% Redeemer: Constr 0 [] Claim, Constr 1 [] Cancel. Spending Just-datum:\n"
  ^ "% Constr 0 [beneficiary bytes, custodian bytes, deadline int, minimum int].\n"
  ^ "% Claim reads beneficiary/deadline/minimum; Cancel reads custodian only.\n"
  ^ "pred tx_signatory(payment_key_hash::out) is nondet.\n"
  ^ "pred tx_redeemer_constr(integer::out) is semidet.\n"
  ^ "pred claim_tag(integer::in) is semidet.\n"
  ^ "pred cancel_tag(integer::in) is semidet.\n"
  ^ "pred vault_datum(payment_key_hash::out, payment_key_hash::out, integer::out, integer::out) is semidet.\n"
  ^ "pred tx_validity_lower(integer::out) is semidet.\n"
  ^ "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n"
  ^ "pred selected_claim(integer::out) is semidet.\n"
  ^ "pred selected_cancel(integer::out) is semidet.\n"
  ^ "pred fc05_claim(integer::out, integer::out) is semidet.\n"
  ^ "pred fc05_cancel(payment_key_hash::out) is semidet.\n"
  ^ "\n"
  ^ "claim_tag(0).\n"
  ^ "cancel_tag(1).\n"
  ^ "\n"
  ^ "selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n"
  ^ "selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n"
  ^ "fc05_claim(Paid, Lower) :- selected_claim(Action), vault_datum(Ben, Cust, Deadline, Minimum), tx_signatory(Ben), sum(tx_output(Ben, Amount), Amount, Paid), Paid >= Minimum, tx_validity_lower(Lower), Lower >= Deadline.\n"
  ^ "fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Ben, Pkh, Deadline, Minimum), tx_signatory(Pkh).\n"

let dispatch_source =
  match Sys.getenv_opt "CARDALOG_FC05_DISPATCH" with
  | Some path when Sys.file_exists path -> read_file path
  | _ -> legacy_dispatch_source

let compile_dispatch () =
  let source = dispatch_source in
  let out = Surface.compile ~name:"ledgershape-fc05" source in
  match out.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error out.diagnostics) ->
      arts.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (Printf.sprintf "dispatch legacy: compile failed: %s"
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))

let eval_arg_raw uplc arg =
  let uplc_path = Filename.temp_file "ledgershape-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> run_pluc uplc_path arg)

let eval_arg uplc label arg = classify label (eval_arg_raw uplc arg)

let vault_claim =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let vault_outref_int =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 1 [I 0, Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let vault_outref_tag =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 2 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let vault_txid_int =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 1 [Constr 0 [I 0, I 0], Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let vault_index_bytes =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 1 [Constr 0 [B #6330317478, B #79797979797979797979797979797979797979797979797979797979], Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let cases =
  [
    ("valid", vault_claim, Accept);
    ("outref-int", vault_outref_int, Reject);
    ("outref-tag", vault_outref_tag, Reject);
    ("txid-int", vault_txid_int, Reject);
    ("index-bytes", vault_index_bytes, Reject);
  ]

(* Lane 67 (ruling 18, D2): the locked unused routes prove the TxInfo
   envelope (Constr 0 with exactly 16 Conway fields, each of the right
   Data kind) by default, even though no clause reads the transaction.
   Every case compiles the locked route in-process and evaluates the
   UPLC with the real [pluc] against the ledger-valid context for its
   purpose (must accept) and against single-node TxInfo mutations
   (must reject). The mutated rows are the fixed G1 holes. Default
   and -O1. *)
let unused_path purpose =
  let rel = "test/family/ledgershape/cardalog-unused-" ^ purpose ^ ".clog" in
  let from_cwd = Filename.concat (Sys.getcwd ()) rel in
  if Sys.file_exists from_cwd then from_cwd
  else
    Filename.concat
      (Filename.dirname Sys.argv.(0))
      (Filename.concat "../../../../" rel)

let compile_unused ?opt purpose =
  let filename = unused_path purpose in
  let source = read_file filename in
  let out =
    match opt with
    | None -> Cabol_cardalog.Locked_lower.compile ~filename source
    | Some requested_optimization ->
        Cabol_cardalog.Locked_lower.compile_with ~requested_optimization
          ~filename source
  in
  (match out with
  | Ok compiled -> (
      match
        compiled.Cabol_cardalog.Locked_lower.outcome
          .Cabol_backend.Compile.artifacts
      with
      | Some arts
        when not
               (Cabol_backend.Diagnostic.has_error
                  compiled.Cabol_cardalog.Locked_lower.outcome
                    .Cabol_backend.Compile.diagnostics) ->
          arts.Cabol_backend.Backend_artifacts.uplc_text
      | _ ->
          assert_failure
            (Printf.sprintf "unused %s: compile failed" purpose))
  | Error error ->
      assert_failure
        (Printf.sprintf "unused %s: %s: %s" purpose
           error.Cabol_cardalog.Locked_lower.code
           error.Cabol_cardalog.Locked_lower.message))

let ctx3 tx si =
  Printf.sprintf "(con data (Constr 0 [%s, I 0, %s]))" tx si
let unused_tx_valid = "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []]"
let unused_tx_kind_int = "I 0"
let unused_tx_kind_bytes = "B #"
let unused_tx_kind_list = "List []"
let unused_tx_kind_map = "Map []"
let unused_tx_tag1 = "Constr 1 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []]"
let unused_tx_f15 = "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 []]"
let unused_tx_f17 = "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 [], I 0]"
let unused_tx_f0 = "Constr 0 []"
let unused_si_spending = "Constr 1 [Constr 0 [B #7474747474747474747474747474747474747474747474747474747474747474, I 0], Constr 1 []]"
let unused_si_minting = "Constr 0 [B #70707070707070707070707070707070707070707070707070707070]"
let unused_si_rewarding = "Constr 2 [Constr 0 [B #72727272727272727272727272727272727272727272727272727272]]"
let unused_si_certifying = "Constr 3 [I 0, Constr 0 [Constr 0 [B #63636363636363636363636363636363636363636363636363636363], Constr 1 []]]"
let unused_si_voting = "Constr 4 [Constr 0 [Constr 0 [B #76767676767676767676767676767676767676767676767676767676]]]"
let unused_si_proposing = "Constr 5 [I 0, Constr 0 [I 0, Constr 0 [B #67676767676767676767676767676767676767676767676767676767], Constr 6 []]]"

let unused_cells si =
  [ ("valid", ctx3 unused_tx_valid si, Accept);
    ("txinfo-int", ctx3 unused_tx_kind_int si, Reject);
    ("txinfo-bytes", ctx3 unused_tx_kind_bytes si, Reject);
    ("txinfo-list", ctx3 unused_tx_kind_list si, Reject);
    ("txinfo-map", ctx3 unused_tx_kind_map si, Reject);
    ("txinfo-tag1", ctx3 unused_tx_tag1 si, Reject);
    ("txinfo-15", ctx3 unused_tx_f15 si, Reject);
    ("txinfo-17", ctx3 unused_tx_f17 si, Reject);
    ("txinfo-0", ctx3 unused_tx_f0 si, Reject) ]

let unused_purposes = [ "spending"; "minting"; "rewarding"; "certifying"; "voting"; "proposing" ]

let unused_cache : (string, string) Hashtbl.t = Hashtbl.create 16
let uplc_for opt_label opt purpose =
  let key = opt_label ^ "/" ^ purpose in
  match Hashtbl.find_opt unused_cache key with
  | Some uplc -> uplc
  | None ->
      let uplc = compile_unused ?opt purpose in
      Hashtbl.add unused_cache key uplc;
      uplc

let si_of_purpose = function
  | "spending" -> unused_si_spending
  | "minting" -> unused_si_minting
  | "rewarding" -> unused_si_rewarding
  | "certifying" -> unused_si_certifying
  | "voting" -> unused_si_voting
  | "proposing" -> unused_si_proposing
  | purpose -> assert_failure ("unknown purpose " ^ purpose)

let unused_suite =
  "cardalog locked-unused TxInfo envelope"
  >::: List.concat_map
         (fun (opt_label, opt) ->
           List.map
             (fun purpose ->
               (opt_label ^ "/" ^ purpose) >:: (fun _ ->
                 let uplc = uplc_for opt_label opt purpose in
                 let si = si_of_purpose purpose in
                 List.iter
                   (fun (name, arg, expected) ->
                     let label =
                       "cardalog-unused/" ^ opt_label ^ "/" ^ purpose ^ "/"
                       ^ name
                     in
                     let raw = eval_arg_raw uplc arg in
                     let actual = classify label raw in
                     assert_equal ~msg:label ~printer:show expected actual;
                     (* Lane 67r2 N5: -O1 gap rejects pin the named check. *)
                     (match (opt_label, expected) with
                     | ("o1", Reject) -> assert_named_check label raw
                     | _ -> ()))
                   (unused_cells si)))
             unused_purposes)
         [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]
let suite =
  "cardalog fc05-dispatch ledger-shape payload"
  >::: List.map
         (fun (name, arg, expected) ->
           name >:: fun _ ->
           let uplc = compile_dispatch () in
           let actual = eval_arg uplc ("cardalog/" ^ name) arg in
           assert_equal ~msg:("cardalog/" ^ name) ~printer:show
             expected actual)
         cases

(* Lane 71r2 sources: the review r1 probes byte for byte (p1..p5) and
   their twins with the negation/aggregate removed (_pos). *)
let txd_src_p1_not =
{|:- module(p1_not, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% accept when the beneficiary did NOT sign (a cancel-style path)
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, _D))))) :-
    not(tx_signer(TxInfo, B)).
|}

let txd_src_p1_pos =
{|:- module(p1_pos, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% twin of p1 with the negation removed: accept when the beneficiary signed
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, _D))))) :-
    tx_signer(TxInfo, B).
|}

let txd_src_p2_nothelper =
{|:- module(p2_nothelper, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

:- predicate(signed/2).
:- argument(signed/2, 1, tx_info, in).
:- argument(signed/2, 2, payment_key_hash, in).
:- determinism(signed/2, semidet).
signed(Tx, K) :- tx_signer(Tx, K).
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, _D))))) :-
    not(signed(TxInfo, B)).
|}

let txd_src_p2_pos =
{|:- module(p2_pos, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

:- predicate(signed/2).
:- argument(signed/2, 1, tx_info, in).
:- argument(signed/2, 2, payment_key_hash, in).
:- determinism(signed/2, semidet).
signed(Tx, K) :- tx_signer(Tx, K).
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, _D))))) :-
    signed(TxInfo, B).
|}

let txd_src_p3_twoclause =
{|:- module(p3_twoclause, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

:- predicate(ok/2).
:- argument(ok/2, 1, tx_info, in).
:- argument(ok/2, 2, payment_key_hash, in).
:- determinism(ok/2, semidet).
ok(Tx, K) :- tx_signer(Tx, K).
ok(Tx, K) :- not(tx_signer(Tx, K)).
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, _D))))) :-
    ok(TxInfo, B).
|}

let txd_src_p3_pos =
{|:- module(p3_pos, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

:- predicate(ok/2).
:- argument(ok/2, 1, tx_info, in).
:- argument(ok/2, 2, payment_key_hash, in).
:- determinism(ok/2, semidet).
ok(Tx, K) :- tx_signer(Tx, K).
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, _D))))) :-
    ok(TxInfo, B).
|}

let txd_src_p4_not_then_bool =
{|:- module(p4_not_then_bool, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    not(tx_signer(TxInfo, B)),
    tx_validity_start(TxInfo, From),
    From >= D.
|}

let txd_src_p4_pos =
{|:- module(p4_pos, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).

claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    tx_validity_start(TxInfo, From),
    From >= D.
|}

let txd_src_p5_count_callee =
{|:- module(p5_count_callee, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

:- predicate(present/2).
:- argument(present/2, 1, tx_info, in).
:- argument(present/2, 2, payment_key_hash, out).
:- determinism(present/2, nondet).
:- predicate(checks/3).
:- argument(checks/3, 1, tx_info, in).
:- argument(checks/3, 2, payment_key_hash, in).
:- argument(checks/3, 3, integer, in).
:- determinism(checks/3, semidet).
present(Tx, K) :- tx_signer(Tx, K).
checks(Tx, B, D) :-
    count(present(Tx, _), N),
    N >= 1,
    tx_signer(Tx, B),
    tx_validity_start(Tx, From),
    From >= D.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    checks(TxInfo, B, D).
|}

let txd_src_p5_pos =
{|:- module(p5_pos, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

:- predicate(present/2).
:- argument(present/2, 1, tx_info, in).
:- argument(present/2, 2, payment_key_hash, out).
:- determinism(present/2, nondet).
:- predicate(checks/3).
:- argument(checks/3, 1, tx_info, in).
:- argument(checks/3, 2, payment_key_hash, in).
:- argument(checks/3, 3, integer, in).
:- determinism(checks/3, semidet).
present(Tx, K) :- tx_signer(Tx, K).
checks(Tx, B, D) :-
    tx_signer(Tx, B),
    tx_validity_start(Tx, From),
    From >= D.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    checks(TxInfo, B, D).
|}

(* Lane 71r3 sources: the review r2 B3 probes byte for byte (q1_sibling,
   q2_alias, q3_chain, q5_count_sibling), the q4 accept control, and
   their twins with the negation/count removed (_pos). *)
let txd_src_q1_sibling =
{|:- module(q1_sibling, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% a/1 consumes Tx under not (Count mode) and is not the credited decoder;
% b/2 decodes in Bool mode. The sibling call keeps the walk.
:- predicate(a/2).
:- argument(a/2, 1, tx_info, in).
:- argument(a/2, 2, payment_key_hash, in).
:- determinism(a/2, semidet).
:- predicate(b/3).
:- argument(b/3, 1, tx_info, in).
:- argument(b/3, 2, payment_key_hash, in).
:- argument(b/3, 3, integer, in).
:- determinism(b/3, semidet).
a(Tx, K) :- not(tx_signer(Tx, K)).
b(Tx, _K, D) :- tx_validity_start(Tx, From), From >= D.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    a(TxInfo, B),
    b(TxInfo, B, D).
|}

let txd_src_q1_pos =
{|:- module(q1_pos, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% twin of q1 with the negation removed: a decodes in Bool mode.
:- predicate(a/2).
:- argument(a/2, 1, tx_info, in).
:- argument(a/2, 2, payment_key_hash, in).
:- determinism(a/2, semidet).
:- predicate(b/3).
:- argument(b/3, 1, tx_info, in).
:- argument(b/3, 2, payment_key_hash, in).
:- argument(b/3, 3, integer, in).
:- determinism(b/3, semidet).
a(Tx, K) :- tx_signer(Tx, K).
b(Tx, _K, D) :- tx_validity_start(Tx, From), From >= D.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    a(TxInfo, B),
    b(TxInfo, B, D).
|}

let txd_src_q2_alias =
{|:- module(q2_alias, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% the same actual passed to two formals: position 0 is consumed under not,
% position 1 is decoded in Bool mode. The alias keeps the walk.
:- predicate(h/4).
:- argument(h/4, 1, tx_info, in).
:- argument(h/4, 2, tx_info, in).
:- argument(h/4, 3, payment_key_hash, in).
:- argument(h/4, 4, integer, in).
:- determinism(h/4, semidet).
h(A, B, K, D) :- not(tx_signer(A, K)), tx_validity_start(B, From), From >= D.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    h(TxInfo, TxInfo, B, D).
|}

let txd_src_q2_pos =
{|:- module(q2_pos, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% twin of q2 with the negation removed: both formals decode in Bool mode.
:- predicate(h/4).
:- argument(h/4, 1, tx_info, in).
:- argument(h/4, 2, tx_info, in).
:- argument(h/4, 3, payment_key_hash, in).
:- argument(h/4, 4, integer, in).
:- determinism(h/4, semidet).
h(A, B, K, D) :- tx_signer(A, K), tx_validity_start(B, From), From >= D.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    h(TxInfo, TxInfo, B, D).
|}

let txd_src_q3_chain =
{|:- module(q3_chain, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% depth-2: the credited decoder a/3 calls b/2 (plain call) which negates.
% The nested consumer keeps the walk.
:- predicate(a/3).
:- argument(a/3, 1, tx_info, in).
:- argument(a/3, 2, payment_key_hash, in).
:- argument(a/3, 3, integer, in).
:- determinism(a/3, semidet).
:- predicate(b/2).
:- argument(b/2, 1, tx_info, in).
:- argument(b/2, 2, payment_key_hash, in).
:- determinism(b/2, semidet).
b(Tx, K) :- not(tx_signer(Tx, K)).
a(Tx, K, D) :- b(Tx, K), tx_validity_start(Tx, From), From >= D.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    a(TxInfo, B, D).
|}

let txd_src_q3_pos =
{|:- module(q3_pos, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% twin of q3 with the negation removed: depth-2 pure decode chain.
:- predicate(a/3).
:- argument(a/3, 1, tx_info, in).
:- argument(a/3, 2, payment_key_hash, in).
:- argument(a/3, 3, integer, in).
:- determinism(a/3, semidet).
:- predicate(b/2).
:- argument(b/2, 1, tx_info, in).
:- argument(b/2, 2, payment_key_hash, in).
:- determinism(b/2, semidet).
b(Tx, K) :- tx_signer(Tx, K).
a(Tx, K, D) :- b(Tx, K), tx_validity_start(Tx, From), From >= D.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    a(TxInfo, B, D).
|}

let txd_src_q4_cmp_callee =
{|:- module(q4_cmp_callee, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% a user predicate whose body is only a comparison, next to a real decode.
% The comparison call never mentions the transaction, so the skip stands.
:- predicate(pos/1).
:- argument(pos/1, 1, integer, in).
:- determinism(pos/1, semidet).
pos(D) :- D >= 0.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    pos(D),
    tx_signer(TxInfo, B).
|}

let txd_src_q5_count_sibling =
{|:- module(q5_count_sibling, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% count in a sibling callee (never the credited decoder), Bool decode in
% another. The sibling consumer keeps the walk.
:- predicate(present/2).
:- argument(present/2, 1, tx_info, in).
:- argument(present/2, 2, payment_key_hash, out).
:- determinism(present/2, nondet).
:- predicate(enough/1).
:- argument(enough/1, 1, tx_info, in).
:- determinism(enough/1, semidet).
present(Tx, K) :- tx_signer(Tx, K).
enough(Tx) :- count(present(Tx, _), N), N >= 1.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    enough(TxInfo),
    tx_signer(TxInfo, B),
    tx_validity_start(TxInfo, From),
    From >= D.
|}

let txd_src_q5_pos =
{|:- module(q5_pos, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).
:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).

% twin of q5 with the count removed: sibling helper decodes in Bool mode.
:- predicate(enough/1).
:- argument(enough/1, 1, tx_info, in).
:- determinism(enough/1, semidet).
enough(Tx) :- tx_validity_start(Tx, From), From >= 0.
claim(script_context(TxInfo, _R, spending_script(_O, just(vesting_datum(B, D))))) :-
    enough(TxInfo),
    tx_signer(TxInfo, B),
    tx_validity_start(TxInfo, From),
    From >= D.
|}

(* Lane 71r2 contexts: scripts/cost/contexts.py vesting_context() (signed)
   and vesting_context(signatories=()) (unsigned), rendered for pluc --arg,
   with the eight TxInfo envelope mutations on each. *)
let txd_arg_signed_valid =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_unsigned_valid =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_signed_tag1 =
  "(con data (Constr 0 [Constr 1 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_unsigned_tag1 =
  "(con data (Constr 0 [Constr 1 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_signed_15 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_unsigned_15 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_signed_17 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 [], I 0], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_unsigned_17 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 [], I 0], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_signed_0 =
  "(con data (Constr 0 [Constr 0 [], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_unsigned_0 =
  "(con data (Constr 0 [Constr 0 [], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_signed_int =
  "(con data (Constr 0 [I 7, I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_unsigned_int =
  "(con data (Constr 0 [I 7, I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_signed_list =
  "(con data (Constr 0 [List [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_unsigned_list =
  "(con data (Constr 0 [List [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_signed_map =
  "(con data (Constr 0 [Map [], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_unsigned_map =
  "(con data (Constr 0 [Map [], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_signed_bytes =
  "(con data (Constr 0 [B #78, I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let txd_arg_unsigned_bytes =
  "(con data (Constr 0 [B #78, I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

(* Lane 71r2/r3 driver: each program compiles in-process at default, -O0
   and -O1 and evaluates with the real [pluc]. TxAccept pins accept;
   TxRejectCheck pins a named-check reject (the script error term fires
   and no [Type mismatch] does); TxReject pins the reject verdict only
   (the default-level non-Constr/short-TxInfo rows die in the evaluator
   on both sides). *)
type txd_exp = TxAccept | TxRejectCheck | TxReject

type txd_got = TxGotAccept | TxGotCheck | TxGotEvaluator

let txd_classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then TxGotAccept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label
           blob)
  else if contains blob "Encountered error term" then
    if contains blob "Type mismatch" then TxGotEvaluator else TxGotCheck
  else if
    contains blob "Type mismatch:" || contains blob "Evaluation error:"
  then TxGotEvaluator
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let txd_show_exp = function
  | TxAccept -> "accept"
  | TxRejectCheck -> "reject/check"
  | TxReject -> "reject"

let txd_show_got = function
  | TxGotAccept -> "accept"
  | TxGotCheck -> "reject/check"
  | TxGotEvaluator -> "reject/evaluator"

let txd_assert label expected actual =
  match (expected, actual) with
  | (TxAccept, TxGotAccept)
  | (TxRejectCheck, TxGotCheck)
  | (TxReject, (TxGotCheck | TxGotEvaluator)) ->
      ()
  | _ ->
      assert_failure
        (Printf.sprintf "%s: expected %s, got %s" label
           (txd_show_exp expected) (txd_show_got actual))

let txd_uplc_cache : (string, string) Hashtbl.t = Hashtbl.create 32

let txd_compile label ?opt source =
  match Hashtbl.find_opt txd_uplc_cache label with
  | Some uplc -> uplc
  | None ->
      let filename = label ^ ".clog" in
      let out =
        match opt with
        | None -> Cabol_cardalog.Locked_lower.compile ~filename source
        | Some requested_optimization ->
            Cabol_cardalog.Locked_lower.compile_with ~requested_optimization
              ~filename source
      in
      let uplc =
        match out with
        | Ok compiled -> (
            match
              compiled.Cabol_cardalog.Locked_lower.outcome
                .Cabol_backend.Compile.artifacts
            with
            | Some arts
              when not
                     (Cabol_backend.Diagnostic.has_error
                        compiled.Cabol_cardalog.Locked_lower.outcome
                          .Cabol_backend.Compile.diagnostics) ->
                arts.Cabol_backend.Backend_artifacts.uplc_text
            | _ ->
                assert_failure
                  (Printf.sprintf "%s: compile failed" label))
        | Error error ->
            assert_failure
              (Printf.sprintf "%s: %s: %s" label
                 error.Cabol_cardalog.Locked_lower.code
                 error.Cabol_cardalog.Locked_lower.message)
      in
      Hashtbl.add txd_uplc_cache label uplc;
      uplc

let txd_levels =
  [ ("default", None);
    ("o0", Some Cabol_common.Optimization_level.O0);
    ("o1", Some Cabol_common.Optimization_level.O1) ]

(* (program, source, signed-valid expectation, unsigned-valid expectation).
   Malformed rows are uniform across programs: at default tag1/17 pin the
   named check and the rest pin the verdict; at -O0/-O1 every malformed
   row pins the named check. *)
let txd_programs =
  [ ("p1_not", txd_src_p1_not, TxRejectCheck, TxAccept);
    ("p1_pos", txd_src_p1_pos, TxAccept, TxRejectCheck);
    ("p2_nothelper", txd_src_p2_nothelper, TxRejectCheck, TxAccept);
    ("p2_pos", txd_src_p2_pos, TxAccept, TxRejectCheck);
    ("p3_twoclause", txd_src_p3_twoclause, TxAccept, TxAccept);
    ("p3_pos", txd_src_p3_pos, TxAccept, TxRejectCheck);
    ("p4_not_then_bool", txd_src_p4_not_then_bool, TxRejectCheck, TxAccept);
    ("p4_pos", txd_src_p4_pos, TxAccept, TxAccept);
    ("p5_count_callee", txd_src_p5_count_callee, TxAccept, TxRejectCheck);
    ("p5_pos", txd_src_p5_pos, TxAccept, TxRejectCheck);
    ("q1_sibling", txd_src_q1_sibling, TxRejectCheck, TxAccept);
    ("q1_pos", txd_src_q1_pos, TxAccept, TxRejectCheck);
    ("q2_alias", txd_src_q2_alias, TxRejectCheck, TxAccept);
    ("q2_pos", txd_src_q2_pos, TxAccept, TxRejectCheck);
    ("q3_chain", txd_src_q3_chain, TxRejectCheck, TxAccept);
    ("q3_pos", txd_src_q3_pos, TxAccept, TxRejectCheck);
    ("q4_cmp_callee", txd_src_q4_cmp_callee, TxAccept, TxRejectCheck);
    ("q5_count_sibling", txd_src_q5_count_sibling, TxAccept, TxRejectCheck);
    ("q5_pos", txd_src_q5_pos, TxAccept, TxRejectCheck) ]

let txd_mutations =
  [ ("tag1", txd_arg_signed_tag1, txd_arg_unsigned_tag1, TxRejectCheck);
    ("15", txd_arg_signed_15, txd_arg_unsigned_15, TxReject);
    ("17", txd_arg_signed_17, txd_arg_unsigned_17, TxRejectCheck);
    ("0", txd_arg_signed_0, txd_arg_unsigned_0, TxReject);
    ("int", txd_arg_signed_int, txd_arg_unsigned_int, TxReject);
    ("list", txd_arg_signed_list, txd_arg_unsigned_list, TxReject);
    ("map", txd_arg_signed_map, txd_arg_unsigned_map, TxReject);
    ("bytes", txd_arg_signed_bytes, txd_arg_unsigned_bytes, TxReject) ]

let txdedup_suite =
  "cardalog txinfo-dedup negation/aggregate regressions"
  >::: List.concat_map
         (fun (prog, source, signed_exp, unsigned_exp) ->
           List.map
             (fun (opt_label, opt) ->
               (prog ^ "/" ^ opt_label) >:: (fun _ ->
                 let label = prog ^ "/" ^ opt_label in
                 let uplc = txd_compile label ?opt source in
                 let check row arg expected =
                   let cell = "txdedup/" ^ label ^ "/" ^ row in
                   let actual =
                     txd_classify cell (eval_arg_raw uplc arg)
                   in
                   txd_assert cell expected actual
                 in
                 check "signed-valid" txd_arg_signed_valid signed_exp;
                 check "unsigned-valid" txd_arg_unsigned_valid unsigned_exp;
                 List.iter
                   (fun (mutation, signed_arg, unsigned_arg, default_exp) ->
                     let expected =
                       if String.equal opt_label "default" then default_exp
                       else TxRejectCheck
                     in
                     check ("signed-" ^ mutation) signed_arg expected;
                     check ("unsigned-" ^ mutation) unsigned_arg expected)
                   txd_mutations))
             txd_levels)
         txd_programs

let () =
  run_test_tt_main ("all" >::: [ suite; unused_suite; txdedup_suite ])
