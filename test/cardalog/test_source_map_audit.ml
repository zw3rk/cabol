(* CardaLog source-map audit (lane 87, item 2).

   Every CardaLog route's .uplc.map must name only resolvable sources and
   every mapped original position must exist in the file it names (the
   Karda locked-route class: library/template coordinates attributed to
   the user's file). The line-surface always-accept leg additionally pins
   its construct line: the leg's site is the statement's own source line,
   so a file whose [always_accept.] sits below leading comments must not
   map its code at file top. *)

open OUnit2

module Surface = Cabol_cardalog.Surface
module Lower = Cabol_cardalog.Locked_lower
module Tooling = Cabol_cardalog.Cardalog_tooling
module FP = Cabol_cardalog.Family_ports
module Reader = Cabol_backend.Source_map_v3_reader

let root =
  match Sys.getenv_opt "CARDALOG_WORKSPACE_ROOT" with
  | Some root -> root
  | None -> Sys.getcwd ()

let read path = In_channel.with_open_text path In_channel.input_all

let source_lines content = String.split_on_char '\n' content

let check_artifact ~label ~source_name ~source_content ~uplc_text map_text =
  let decoded =
    match Reader.decode ~empty_policy:Reader.Require_nonempty map_text with
    | Error error ->
        assert_failure
          (label ^ ": map decode: "
          ^ Reader.error_to_string error)
    | Ok decoded -> decoded
  in
  (match
     Reader.validate_generated_text ~generated_text:uplc_text map_text
   with
  | Error error ->
      assert_failure
        (label ^ ": generated text: " ^ Reader.error_to_string error)
  | Ok _ -> ());
  let lines = Array.of_list (source_lines source_content) in
  List.iter
    (fun (m : Reader.named_mapping) ->
      assert_equal ~msg:(label ^ ": source") ~printer:(fun s -> s) source_name
        m.Reader.source;
      assert_bool
        (label
        ^ Printf.sprintf ": line %d not in %s (%d lines)" m.Reader.original_line
            source_name (Array.length lines))
        (0 <= m.Reader.original_line && m.Reader.original_line < Array.length lines);
      let len = String.length lines.(m.Reader.original_line) in
      assert_bool
        (label
        ^ Printf.sprintf ": col %d past end of %s line %d (len %d)"
            m.Reader.original_column source_name
            (m.Reader.original_line + 1)
            len)
        (0 <= m.Reader.original_column && m.Reader.original_column <= len))
    decoded.Reader.named_mappings

let backend_artifact ~label outcome =
  let open Cabol_backend in
  match outcome.Compile.artifacts with
  | None ->
      assert_failure
        (label ^ ": no artifacts: "
        ^ String.concat "\n"
            (List.map Diagnostic.to_string outcome.Compile.diagnostics))
  | Some arts -> (
      match arts.Backend_artifacts.source_map_v3 with
      | None -> assert_failure (label ^ ": no source map emitted")
      | Some map -> (arts.Backend_artifacts.uplc_text, map))

let audit_locked () =
  let rel = "test/family/locked_fc01/family_vesting_claim.clog" in
  let source = read (Filename.concat root rel) in
  let uplc_text, map_text =
    match Lower.compile_with ~filename:rel source with
    | Error error ->
        assert_failure ("locked: " ^ error.code ^ ": " ^ error.message)
    | Ok compiled -> backend_artifact ~label:"locked" compiled.Lower.outcome
  in
  check_artifact ~label:"locked" ~source_name:rel ~source_content:source
    ~uplc_text map_text

(* Lane 94 r25 (ADDENDUM 12(3)(7)): the retired typed fixture becomes
   the locked bounded_auth.clog twin; the entry lowers locked modules,
   so all assertions are unchanged. *)
let audit_bounded () =
  let rel = "examples/cardalog/bounded_auth.clog" in
  let path = Filename.concat root rel in
  let source = read path in
  match
    Tooling.compile_bounded_auth_structured ~params_sidecar:None ~input_file:path
  with
  | Error failure ->
      assert_failure ("bounded: " ^ Tooling.format_compile_failure failure)
  | Ok artifact ->
      check_artifact ~label:"bounded" ~source_name:path ~source_content:source
        ~uplc_text:artifact.Tooling.uplc_text
        artifact.Tooling.source_map

let audit_typed_source ~label ~source_name source =
  match FP.try_typed_residual_with ~filename:source_name source with
  | None -> assert_failure (label ^ ": no route claimed " ^ source_name)
  | Some outcome ->
      let uplc_text, map_text = backend_artifact ~label outcome in
      check_artifact ~label ~source_name ~source_content:source ~uplc_text
        map_text

(** Pre-rewrite older-route programs. The shipped fc05-claim, fc05-dispatch
    and shared_valid_from files are locked modules since the FAM-1 rewrite;
    these inlines keep the typed-port position pins on the older canonical
    route until parity. The claim's key atom is spelled as the validated
    56-hex key (bare atoms in key slots are E2013); the sources are otherwise
    byte-identical to the pre-rewrite files (d76427e0d^, 4349fc7ea^). *)
let legacy_fc05_claim =
  "% FC05 claim \xe2\x80\x94 typed family port (marker: fc05_claim).\n"
  ^ "pred tx_signatory(payment_key_hash::out) is nondet.\n"
  ^ "pred beneficiary(payment_key_hash::in) is semidet.\n"
  ^ "pred tx_validity_lower(integer::out) is semidet.\n"
  ^ "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n"
  ^ "pred fc05_claim(integer::out, integer::out) is semidet.\n" ^ "\n"
  ^ "beneficiary(\"62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n"
  ^ "\n" ^ "fc05_claim(Paid, Lower) :-\n" ^ "  beneficiary(Ben),\n"
  ^ "  tx_signatory(Ben),\n"
  ^ "  sum(tx_output(Ben, Amount), Amount, Paid),\n"
  ^ "  Paid >= 40,\n" ^ "  tx_validity_lower(Lower),\n"
  ^ "  Lower >= 1000.\n"

let legacy_fc05_dispatch =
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
  ^ "pred fc05_cancel(payment_key_hash::out) is semidet.\n" ^ "\n"
  ^ "claim_tag(0).\n" ^ "cancel_tag(1).\n" ^ "\n"
  ^ "selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n"
  ^ "selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n"
  ^ "fc05_claim(Paid, Lower) :- selected_claim(Action), vault_datum(Ben, Cust, Deadline, Minimum), tx_signatory(Ben), sum(tx_output(Ben, Amount), Amount, Paid), Paid >= Minimum, tx_validity_lower(Lower), Lower >= Deadline.\n"
  ^ "fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Ben, Pkh, Deadline, Minimum), tx_signatory(Pkh).\n"

(** Pre-rewrite FC06 dispatch. The shipped dispatch.clog is a locked
    module since the FAM-1 Item-4 rewrite; this inline keeps the
    typed-port position pins on the older canonical route until parity.
    Byte-identical to the pre-rewrite file
    (md5 6b20d97d8b02fb33e9bab14689b80d64, verified against the
    HEAD blob). *)
let legacy_fc06_dispatch =
  "% FC06 HTLC \xe2\x80\x94 one Constr claim/refund Horn program (marker: selected_claim/selected_refund).\n"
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
  ^ "pred fc06_refund(payment_key_hash::out) is semidet.\n" ^ "\n"
  ^ "claim_tag(0).\n" ^ "refund_tag(1).\n" ^ "\n"
  ^ "selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n"
  ^ "selected_refund(Action) :- tx_redeemer_constr(Action), refund_tag(Action).\n"
  ^ "fc06_claim(Buyer) :- selected_claim(Action), claim_preimage(Preimage), htlc_datum(Seller, Buyer, Hashlock, Deadline), sha256_eq(Preimage, Hashlock), tx_signatory(Buyer).\n"
  ^ "fc06_refund(Seller) :- selected_refund(Action), htlc_datum(Seller, Buyer, Hashlock, Deadline), tx_signatory(Seller), tx_validity_strict_after(Deadline).\n"

let legacy_shared_valid_from =
  "% shared_valid_from.clog \xe2\x80\x94 typed family port (marker: shared_valid_from).\n"
  ^ "pred tx_validity_lower(integer::out) is semidet.\n"
  ^ "pred shared_valid_from() is semidet.\n" ^ "\n"
  ^ "shared_valid_from() :- tx_validity_lower(L), L >= 1000.\n"

let test_typed_ports _ =
  audit_typed_source ~label:"fc05-claim"
    ~source_name:"fc05-claim-legacy.clog" legacy_fc05_claim;
  audit_typed_source ~label:"fc05-dispatch"
    ~source_name:"fc05-dispatch-legacy.clog" legacy_fc05_dispatch;
  audit_typed_source ~label:"fc06-dispatch"
    ~source_name:"fc06-dispatch-legacy.clog" legacy_fc06_dispatch;
  audit_typed_source ~label:"validity-only"
    ~source_name:"shared_valid_from-legacy.clog" legacy_shared_valid_from

(* The line-surface always-accept leg's site is the statement's own source
   line. The construct sits on line 4 here, so every located segment must
   sit on line 4 (0-based 3): file top (line 1, the comments) would be the
   old hardcoded site. *)
let always_accept_source =
  "% audit probe: the construct sits below leading comments.\n\
   % second comment line.\n\
   % third comment line.\n\
   always_accept.\n"

let test_always_accept_construct_line _ =
  let name = "audit_always_accept.clog" in
  let outcome = Surface.compile_with ~name always_accept_source in
  let uplc_text, map_text = backend_artifact ~label:"always-accept" outcome in
  let decoded =
    match Reader.decode ~empty_policy:Reader.Require_nonempty map_text with
    | Error error ->
        assert_failure
          ("always-accept: map decode: " ^ Reader.error_to_string error)
    | Ok decoded -> decoded
  in
  assert_bool "always-accept: empty map" (decoded.Reader.named_mappings <> []);
  List.iter
    (fun (m : Reader.named_mapping) ->
      assert_equal ~msg:"always-accept: source" ~printer:(fun s -> s) name
        m.Reader.source;
      assert_equal ~msg:"always-accept: construct line" ~printer:string_of_int
        3 m.Reader.original_line)
    decoded.Reader.named_mappings;
  check_artifact ~label:"always-accept" ~source_name:name
    ~source_content:always_accept_source ~uplc_text map_text

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the residual cardano-policy shape
    is retired (history: ITEM 3, lane 91 r9, pinned it through the
    public router; now a located CLOG-SURFACE-RETIRED refusal, no
    artifact), so the "compiles through the public router with a map"
    pin moves to the locked FC04 mint twin (FAM-1 rewrite of the
    residual port — same authority-outref / exactly-once-mint policy).
    Strengthened to the suite's own [check_artifact] standard
    (structural map pins, not just "a map exists"). *)
let test_cardano_policy_positions _ =
  let path =
    Filename.concat root
      "examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog"
  in
  match
    Tooling.compile_bounded_auth_structured ~params_sidecar:None
      ~input_file:path
  with
  | Error failure ->
      assert_failure
        ("locked FC04 mint: router refused: "
        ^ Tooling.format_compile_failure failure)
  | Ok built ->
      assert_bool "locked FC04 mint serves a nonempty map"
        (String.length built.Tooling.source_map > 0);
      check_artifact ~label:"fc04-mint" ~source_name:path
        ~source_content:(read path) ~uplc_text:built.Tooling.uplc_text
        built.Tooling.source_map

let suite =
  "cardalog source map audit"
  >::: [
         "locked positions exist" >:: (fun _ -> audit_locked ());
         "bounded positions exist" >:: (fun _ -> audit_bounded ());
         "typed ports positions exist" >:: test_typed_ports;
         "always-accept maps its construct line"
         >:: test_always_accept_construct_line;
         "cardano-policy shapes compile with maps"
         >:: test_cardano_policy_positions;
       ]

let () = run_test_tt_main suite
