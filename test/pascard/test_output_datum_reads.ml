(* D-P (gap-closure 2026-10-03) — pascard output-datum / continuation reads,
   retired with the canonical route (FAM-1 forward surface).

   [Context.Tx.OutputDatum(<output>).Tag / .IntField(n) / .BytesField(n)]
   accessors and the Sha256 / mint-era companion legs below have no locked
   equivalent: the locked surface reads the spending datum through checked
   casts, never continuation outputs. Every shell below pins the
   product-route retirement — exactly one PASC-SURFACE-RETIRED error at
   1:1 with no artifact. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic

let compile src = Cabol_pascard.Pascard.compile_source src

let error_diagnostics out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let retire_code = "PASC-SURFACE-RETIRED"

(** Retired-capability pin: the old shell is refused at the product route
    with exactly one PASC-SURFACE-RETIRED error at 1:1, no artifact. *)
let assert_retired ~label src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": retired artifacts=None") None
    out.Cabol_backend.Compile.artifacts;
  let errors = error_diagnostics out in
  assert_equal ~msg:(label ^ ": exactly one retire error") 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": retire code") retire_code
    diag.Cabol_backend.Diagnostic.code;
  match diag.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": retire diagnostic has no span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": retire line") 1
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": retire column") 1
        loc.Cabol_backend.Diagnostic.col_start

(* ------------------------------------------------------------------ *)
(* Retired programs (samples of the retired capability)                *)
(* ------------------------------------------------------------------ *)

let ladder_source =
  {|program ContinuationLadder;
params Context
purpose spending;
begin
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(0).BytesField(0));
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(1));
  accept
end.|}

let strict_source =
  {|program StrictLadder;
params Context
purpose spending;
begin
  require Context.Validity.StartsAfter(Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let tag_source =
  {|program TagGate;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).Tag);
  accept
end.|}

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

let sha256_prior_source =
  {|program PriorSha256;
params Context
begin
  require Context.Redeemer.Sha256("2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b");
  accept
end.|}

(* ------------------------------------------------------------------ *)
(* Retirement pins                                                   *)
(* ------------------------------------------------------------------ *)

let test_ladder_retires _ =
  assert_retired ~label:"ladder" ladder_source

let test_strict_retires _ =
  assert_retired ~label:"strict" strict_source

let test_tag_retires _ =
  assert_retired ~label:"tag" tag_source

let test_mix_retires _ =
  assert_retired ~label:"mix" mix_source

let test_int_in_bytes_slot_retires _ =
  assert_retired ~label:"int in bytes slot" int_in_bytes_slot_source

let test_bare_require_retires _ =
  assert_retired ~label:"bare require" bare_require_source

let test_negative_output_index_retires _ =
  assert_retired ~label:"negative output index" negative_output_index_source

let test_negative_field_index_retires _ =
  assert_retired ~label:"negative field index" negative_field_index_source

let test_unknown_context_retires _ =
  assert_retired ~label:"unknown context" unknown_context_source

let test_digest_slot_retires _ =
  assert_retired ~label:"digest slot" digest_slot_source

let test_case_placement_retires _ =
  assert_retired ~label:"case placement" case_placement_source

let test_paid_mix_retires _ =
  assert_retired ~label:"paid mix" paid_mix_source

let test_redeemer_mix_retires _ =
  assert_retired ~label:"redeemer mix" redeemer_mix_source

let test_mid_accept_retires _ =
  assert_retired ~label:"mid accept" mid_accept_source

let test_sha256_prior_retires _ =
  assert_retired ~label:"sha256 prior" sha256_prior_source

let () =
  run_test_tt_main
    ("D-P output-datum reads (retired)"
    >::: [
          "ladder shell retires"
          >:: test_ladder_retires;
          "strict shell retires"
          >:: test_strict_retires;
          "tag shell retires"
          >:: test_tag_retires;
          "mix shell retires"
          >:: test_mix_retires;
          "int in bytes slot shell retires"
          >:: test_int_in_bytes_slot_retires;
          "bare require shell retires"
          >:: test_bare_require_retires;
          "negative output index shell retires"
          >:: test_negative_output_index_retires;
          "negative field index shell retires"
          >:: test_negative_field_index_retires;
          "unknown context shell retires"
          >:: test_unknown_context_retires;
          "digest slot shell retires"
          >:: test_digest_slot_retires;
          "case placement shell retires"
          >:: test_case_placement_retires;
          "paid mix shell retires"
          >:: test_paid_mix_retires;
          "redeemer mix shell retires"
          >:: test_redeemer_mix_retires;
          "mid accept shell retires"
          >:: test_mid_accept_retires;
          "sha256 prior shell retires"
          >:: test_sha256_prior_retires;
      ])
