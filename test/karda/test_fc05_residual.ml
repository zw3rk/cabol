open OUnit2
open Cabol_karda

module M = Fc05_residual
module S = Karda.Syntax
module T = Karda.Typed

(** ADDENDUM 12(3)(7) (lane 90 r30 B3): the older canonical surface is
    deleted. [Fc05_residual.lower_source] never produces a checked plan:
    every source refuses with the located KARD-SURFACE-RETIRED diagnostic
    naming the locked forward surface, so no older-surface artifact ships
    through any entry. The behavioural coverage (vault residual
    evaluation, bounds) lives on the locked surface (locked route tests,
    test-karda-purpose-evidence). *)

let retired_span = "line 1, column 1-line 1, column 1"

let retired_needle = "retired FC05 canonical surface"

let contains_sub ~sub text =
  let n = String.length sub in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = sub || loop (i + 1))
  in
  loop 0

let assert_retired ~label f =
  match f () with
  | Ok _ -> assert_failure (label ^ ": retired route must refuse")
  | Error error ->
      assert_equal ~msg:(label ^ ": code") "KARD-SURFACE-RETIRED"
        error.T.code;
      assert_equal ~msg:(label ^ ": span") retired_span
        (S.string_of_span error.T.span);
      assert_bool (label ^ ": message names the retired surface")
        (contains_sub ~sub:retired_needle error.T.message)

let source =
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

let lower_source () =
  M.lower_source ~output_guard_id:"fc05-outputs"
    ~signer_guard_id:"fc05-signers" ~output_source:"tx.outputs length"
    ~signer_source:"tx.signatories length" ~output_maximum:(Z.of_int 8)
    ~signer_maximum:(Z.of_int 8) source

let test_lower_source_refused _ =
  assert_retired ~label:"FC05 residual lower_source" lower_source

let test_bound_refused _ =
  assert_retired ~label:"FC05 residual negative maximum" (fun () ->
      M.lower_source ~output_guard_id:"fc05-outputs"
        ~signer_guard_id:"fc05-signers" ~output_source:"tx.outputs length"
        ~signer_source:"tx.signatories length" ~output_maximum:(Z.of_int (-1))
        ~signer_maximum:(Z.of_int 8) source)

let test_parse_pretty_and_precedence _ =
  match S.parse source with
  | Error error -> assert_failure (S.string_of_parse_error error)
  | Ok program ->
      assert_equal source (S.pretty program);
      assert_equal source (S.pretty (match S.parse (S.pretty program) with
        | Ok value -> value
        | Error error -> assert_failure (S.string_of_parse_error error)));
      (match List.find_opt (fun statement ->
               match statement.S.node with
               | S.Binding binding -> binding.name.node = "authorized"
               | S.Purpose _ | S.Params _ | S.Require _
               | S.Require_always_accept _ -> false) program with
       | Some { S.node = S.Binding { value = { S.node = S.Boolean_or _; _ }; _ }; _ } -> ()
       | _ -> assert_failure "FC05 authorized binding must be scalar OR")

let suite =
  "fc05-residual" >::: [
    "parse-pretty-precedence" >:: test_parse_pretty_and_precedence;
    "lower_source refuses the retired canonical surface"
    >:: test_lower_source_refused;
    "bounds refuse on the retired route" >:: test_bound_refused;
  ]

let () = run_test_tt_main suite
