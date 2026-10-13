(* Residual-closure R4 census-class lane R4BS — the karda byte views:

     bytes[`len(x)]            byte length of x            → Integer
     bytes[`at(x;i)]           the byte at index i         → Integer
     bytes[`slice(x;from;to)]  x[from,to)                  → bytes
     bytes[`concat(x;y)]       x ++ y                      → bytes
     bytes[`int(x)]            big-endian unsigned decode  → Integer

   The locked surface's first computations over byte-valued operands: a
   declared bytes-shaped datum field (bytes / pub_key_hash / script_hash),
   a quoted-string byte operand (the sanctioned bytewise-equality operand
   class), or another byte view's byte result.  Byte results are consumed
   by bytewise equality / membership; integer results by the existing
   integer-width comparisons (KRD-09's unit law — PosixTime never indexes).

   The lane's definition of done, per test kind (the MK/XR exemplars):

   (a) value semantics — compiled residuals evaluated (BE-009 CEK) on
       concrete teaching V3 ScriptContexts whose declared AuctionDatum
       carries concrete byte fields: the accept/reject matrix per view,
       the big-endian ENDIANNESS pin (the little-endian reading of the
       same bytes is a different integer and rejects), the exclusive-end
       slice reading, the concat partition law, the nested-view
       composition, the slice→membership composition (the byte result's
       Data wrap), and the builtin's clamp corners (inverted range →
       empty; negative start clamps to 0 with the to−from length);
   (b) runtime fail-closed — an out-of-range `at index faults the CEK on
       every context (the transaction rejects);
   (c) located diagnostics — the exact KARD-E28xx code AND source line
       for a malformed use of each new form: an Integer operand in a byte
       slot, a PosixTime index, a byte-list operand, the unknown byte-view
       key, a wrong-arity / truncated argument list, the pre-existing
       bytes-vs-Integer comparison law (KARD-E2823), and the reserved
       domain word as a bare name (KARD-E2821);
   (d) inertness — a policy without byte views still checks and evaluates
       exactly as before the lane.

   V3 Data shapes (src/common/plutus_v3.ml): spending ScriptInfo =
   Constr 1 [TxOutRef; Maybe Datum]; the declared AuctionDatumV1.Auction
   datum is Constr 0 with exactly six fields [seller; highest_bidder;
   highest_bid; expiration; asset_policy; asset_name] — the runtime
   tag/arity law checks the context's datum against it. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

(* the teaching asset policy: 28 concrete bytes (56 hex) *)
let policy_hex = String.concat "" (List.init 27 (fun _ -> "cd")) ^ "ce"

(* the teaching asset name: 9 ASCII bytes *)
let name_ok = "nft-token"

(* ------------------------------------------------------------------ *)
(* V3 Data fixture builders (the XR/MK exemplars' shapes)              *)
(* ------------------------------------------------------------------ *)

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

let value_map lovelace = U.Map [ (b "", U.Map [ (b "", i lovelace) ]) ]
let no_output_datum = constr P.OutputDatum.no_datum_tag []
let ledger_address cred = constr 0 [ cred; nothing ]
let pubkey_address = ledger_address (constr 0 [ fb pkh_a ])

let txout address value =
  constr P.TxOut.constr_tag [ address; value; no_output_datum; nothing ]

let txinfo ~(signatories : U.data list) () =
  let empty_list = dlist [] in
  constr P.TxInfo.constr_tag
    [ dlist
        [ constr 0
            [ constr 0 [ b "own_tx"; i 0 ];
              txout pubkey_address (value_map 5) ] ];
      (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      dlist [ txout pubkey_address (value_map 5) ];
      (* 2 outputs *)
      i 0; (* 3 fee *)
      U.Map []; (* 4 mint *)
      empty_list; (* 5 certs *)
      U.Map []; (* 6 wdrl *)
      constr 2 [ i 0; i 0 ]; (* 7 valid range (untraversed placeholder) *)
      dlist signatories; (* 8 signatories *)
      U.Map []; (* 9 redeemers *)
      U.Map []; (* 10 datums *)
      b "byte-views-route-teaching-tx"; (* 11 tx id *)
      U.Map []; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

(** A spending ScriptContext whose declared AuctionDatum carries the given
    concrete fields: [seller; bidder; bid; expiration; policy; name]. *)
let spending_ctx ?(seller = pkh_a) ?(bidder = pkh_b) ?(bid = 500)
    ?(expiration = 2000) ?(policy = policy_hex) ?(name = name_ok)
    ~(signatories : U.data list) () =
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "own_tx"; i 0 ];
        just
          (constr 0
             [ fb seller; fb bidder; i bid; i expiration; fb policy;
               b name ]) ]
  in
  constr P.ScriptContext.constr_tag
    [ txinfo ~signatories (); i 0; script_info ]

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (the MK exemplar)                            *)
(* ------------------------------------------------------------------ *)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let assert_refusal_at ~label ~code ~line ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      let expect = Printf.sprintf "line %d," line in
      assert_bool
        (label ^ ": expected located span at " ^ expect ^ " in: " ^ message)
        (contains_sub ~sub:expect message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(* ------------------------------------------------------------------ *)
(* Sources (this lane's own minimal programs)                          *)
(* ------------------------------------------------------------------ *)

(** A spending four-part module over AuctionDatumV1.AuctionDatum whose
    policy body lines are [body] then the optional [more]; the lambda
    always ends with [1b] (KRD-03/KRD-07: a require sequence followed by
    the Boolean value).  The first body line lands on source line 4. *)
let byte_source ?(policy = "bytesPolicy") ~(body : string) ?more () =
  String.concat "\n"
    ([ "/ the byte views (R4BS): computations over byte-valued operands.";
       "imports:`PlutusV3`AuctionDatumV1;";
       policy ^ ":{[tx;datum]";
       body ]
    @ (match more with Some line -> [ line ] | None -> [])
    @ [ "  1b";
        " };";
        "/ The combinator fixes purpose, raw ABI, datum presence, and datum type.";
        "c:PlutusV3.spendingValidator[";
        "  AuctionDatumV1.AuctionDatum;";
        "  " ^ policy;
        " ];";
        "PlutusV3.exportValidator[`c;c];" ])

(* ------------------------------------------------------------------ *)
(* (a) Value semantics per view (BE-009 CEK, concrete bytes)           *)
(* ------------------------------------------------------------------ *)

let test_eval_len _ =
  let label = "eval-len" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"bv.karda"
         (byte_source
            ~body:"  require[\"named\"; bytes[`len(datum`asset_name)] = 9];"
            ()))
  in
  assert_accept ~label arts (spending_ctx ~signatories:[] ());
  assert_reject ~label:(label ^ "-short") arts
    (spending_ctx ~name:"nft-toke" ~signatories:[] ())

let test_eval_at _ =
  let label = "eval-at" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"bv.karda"
         (byte_source
            ~body:"  require[\"initial\"; bytes[`at(datum`asset_name; 0)] = 110];"
            ~more:
              "  require[\"third\"; bytes[`at(datum`asset_name; 2)] = 116];"
            ()))
  in
  (* 'n' = 0x6e = 110; name[2] = 't' = 0x74 = 116 *)
  assert_accept ~label arts (spending_ctx ~signatories:[] ());
  assert_reject ~label:(label ^ "-other-byte") arts
    (spending_ctx ~name:"oft-token" ~signatories:[] ());
  (* a one-byte name faults `at(_, 2) at runtime — the reject side of
     the same program (the out-of-range corner is (b)'s dedicated test) *)
  assert_reject ~label:(label ^ "-short-name") arts
    (spending_ctx ~name:"n" ~signatories:[] ())

let test_eval_slice_bytewise_eq _ =
  let label = "eval-slice-eq" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"bv.karda"
         (byte_source
            ~body:
              "  require[\"prefix\"; bytes[`slice(datum`asset_name; 0; 3)] = \
               \"nft\"];"
            ()))
  in
  (* the exclusive-end reading [from,to): 0..3 = "nft"; the quoted-string
     byte operand rides the bytewise equality *)
  assert_accept ~label arts (spending_ctx ~signatories:[] ());
  assert_reject ~label:(label ^ "-other") arts
    (spending_ctx ~name:"oft-token" ~signatories:[] ())

let test_eval_concat_partition _ =
  let label = "eval-concat-partition" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"bv.karda"
         (byte_source
            ~body:
              "  require[\"parts\"; \
               bytes[`concat(bytes[`slice(datum`asset_name; 0; 3)]; \
               bytes[`slice(datum`asset_name; 3; 9)])] = datum`asset_name];"
            ()))
  in
  assert_accept ~label arts (spending_ctx ~signatories:[] ());
  (* the misaligned split loses byte 3, so the concat is not the name *)
  let arts_off =
    artifacts_of ~label
      (compile_auto ~path:"bv-off.karda"
         (byte_source
            ~body:
              "  require[\"parts\"; \
               bytes[`concat(bytes[`slice(datum`asset_name; 0; 3)]; \
               bytes[`slice(datum`asset_name; 4; 9)])] = datum`asset_name];"
            ()))
  in
  assert_reject ~label:(label ^ "-off-by-one") arts_off
    (spending_ctx ~signatories:[] ())

let test_eval_int_big_endian _ =
  let label = "eval-int-be" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"bv.karda"
         (byte_source
            ~body:
              "  require[\"be\"; bytes[`int(datum`asset_name)] = \
               1633837924];"
            ()))
  in
  (* "abcd" = 0x61 0x62 0x63 0x64: big-endian = 1633837924; the
     little-endian reading of the same bytes is 1684234849 — the pin
     distinguishes the two readings by value *)
  assert_accept ~label arts (spending_ctx ~name:"abcd" ~signatories:[] ());
  assert_reject ~label:(label ^ "-little-endian-reading") arts
    (spending_ctx ~name:"dcba" ~signatories:[] ())

let test_eval_nested_views _ =
  let label = "eval-nested" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"bv.karda"
         (byte_source
            ~body:
              "  require[\"joined\"; \
               bytes[`len(bytes[`concat(datum`asset_policy; \
               datum`asset_name)])] = 37];"
            ()))
  in
  (* 28 policy bytes ++ 9 name bytes *)
  assert_accept ~label arts (spending_ctx ~signatories:[] ());
  assert_reject ~label:(label ^ "-count") arts
    (spending_ctx ~name:"nft-tokenx" ~signatories:[] ())

let test_eval_slice_membership _ =
  let label = "eval-slice-membership" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"bv.karda"
         (byte_source
            ~body:
              "  require[\"steward\"; bytes[`slice(datum`asset_policy; 0; \
               28)] in tx`signatories];"
            ()))
  in
  (* the whole policy payload rides as a signatory key: the computed byte
     value joins the signatory list through the Data wrap *)
  assert_accept ~label arts
    (spending_ctx ~signatories:[ fb policy_hex ] ());
  assert_reject ~label:(label ^ "-absent") arts
    (spending_ctx ~signatories:[ fb pkh_b ] ());
  assert_reject ~label:(label ^ "-empty") arts
    (spending_ctx ~signatories:[] ())

let test_eval_slice_clamp_corners _ =
  let label = "eval-slice-clamp" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"bv.karda"
         (byte_source
            ~body:
              "  require[\"empty\"; bytes[`slice(datum`asset_name; 5; 2)] = \
               \"\"];"
            ~more:
              "  require[\"clamped-start\"; \
               bytes[`slice(datum`asset_name; -1; 3)] = \"nft-\"];"
            ()))
  in
  (* the builtin's clamp law, pinned: an inverted range slices the length
     to−from clamped at 0 → the empty byte string; a negative start
     clamps to 0 but keeps the to−from length (3 − (−1) = 4 bytes) *)
  assert_accept ~label arts (spending_ctx ~signatories:[] ());
  assert_bool (label ^ ": residual slices (sliceByteString)")
    (contains_sub ~sub:"sliceByteString" arts.Backend_artifacts.uplc_text)

(* ------------------------------------------------------------------ *)
(* (b) Runtime fail-closed                                             *)
(* ------------------------------------------------------------------ *)

let test_eval_at_out_of_range_faults _ =
  let label = "eval-at-faults" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"bv.karda"
         (byte_source
            ~body:
              "  require[\"reachable\"; bytes[`at(datum`asset_name; 99)] >= \
               0];"
            ()))
  in
  (* the CEK's indexByteString step-fails on the out-of-range index on
     every context — the transaction rejects, fail-closed *)
  assert_reject ~label:(label ^ "-normal") arts
    (spending_ctx ~signatories:[] ());
  assert_reject ~label:(label ^ "-empty-name") arts
    (spending_ctx ~name:"" ~signatories:[] ())

(* ------------------------------------------------------------------ *)
(* (c) Located diagnostics (exact code AND line)                       *)
(* ------------------------------------------------------------------ *)

let test_diag_integer_operand _ =
  assert_refusal_at ~label:"diag-bv-int-operand" ~code:"KARD-E2833" ~line:4
    ~contains:"is Integer"
    (byte_source
       ~body:"  require[\"bad\"; bytes[`len(datum`highest_bid)] >= 1];"
       ())

let test_diag_posix_index _ =
  assert_refusal_at ~label:"diag-bv-posix-index" ~code:"KARD-E2833" ~line:4
    ~contains:"is PosixTime"
    (byte_source
       ~body:
         "  require[\"bad\"; bytes[`at(datum`asset_name; \
          datum`expiration)] >= 0];"
       ())

let test_diag_byte_list_operand _ =
  assert_refusal_at ~label:"diag-bv-list-operand" ~code:"KARD-E2833" ~line:4
    ~contains:"is a byte list"
    (byte_source
       ~body:"  require[\"bad\"; bytes[`len(tx`signatories)] >= 1];"
       ())

let test_diag_unknown_key _ =
  assert_refusal_at ~label:"diag-bv-unknown-key" ~code:"KARD-E2801" ~line:4
    ~contains:"unknown byte view bytes[`nosuch"
    (byte_source
       ~body:"  require[\"bad\"; bytes[`nosuch(datum`asset_name)] >= 1];"
       ())

let test_diag_arity _ =
  assert_refusal_at ~label:"diag-bv-arity" ~code:"KARD-E2801" ~line:4
    ~contains:"expected `)` closing bytes[`len("
    (byte_source
       ~body:"  require[\"bad\"; bytes[`len(datum`asset_name; 1)] >= 1];"
       ())

let test_diag_truncated _ =
  assert_refusal_at ~label:"diag-bv-truncated" ~code:"KARD-E2801" ~line:4
    ~contains:"expected `;` between the bytes[`slice(…)] arguments"
    (byte_source
       ~body:"  require[\"bad\"; bytes[`slice(datum`asset_name; 0)] = \"x\"];"
       ())

let test_diag_bytes_int_comparison _ =
  (* the pre-existing KRD-09 comparison law holds over computed bytes *)
  assert_refusal_at ~label:"diag-bv-cmp" ~code:"KARD-E2823" ~line:4
    ~contains:"joins bytes with Integer"
    (byte_source
       ~body:
         "  require[\"bad\"; bytes[`slice(datum`asset_name; 0; 1)] >= 1];"
       ())

let test_diag_reserved_bare_name _ =
  (* bare `bytes` (no bracket) is still an ordinary name: the reservation
     covers only the bytes[`key(args)] shape *)
  assert_refusal_at ~label:"diag-bv-bare-name" ~code:"KARD-E2821" ~line:4
    ~contains:"unknown name `bytes`"
    (byte_source ~body:"  require[\"bad\"; bytes = 1];" ())

(* ------------------------------------------------------------------ *)
(* (d) Inertness                                                       *)
(* ------------------------------------------------------------------ *)

let test_eval_inert_without_views _ =
  let label = "eval-inert" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"bv.karda"
         (byte_source ~body:"  require[\"bid\"; datum`highest_bid >= 100];"
            ()))
  in
  assert_accept ~label arts (spending_ctx ~bid:500 ~signatories:[] ());
  assert_reject ~label:(label ^ "-low") arts
    (spending_ctx ~bid:50 ~signatories:[] ())

(* ------------------------------------------------------------------ *)

let () =
  run_test_tt_main
    (TestList
       [ TestList
           [ "eval-len" >:: test_eval_len;
             "eval-at" >:: test_eval_at;
             "eval-slice-eq" >:: test_eval_slice_bytewise_eq;
             "eval-concat-partition" >:: test_eval_concat_partition;
             "eval-int-be" >:: test_eval_int_big_endian;
             "eval-nested" >:: test_eval_nested_views;
             "eval-slice-membership" >:: test_eval_slice_membership;
             "eval-slice-clamp" >:: test_eval_slice_clamp_corners;
             "eval-at-faults" >:: test_eval_at_out_of_range_faults ];
         TestList
           [ "diag-bv-int-operand" >:: test_diag_integer_operand;
             "diag-bv-posix-index" >:: test_diag_posix_index;
             "diag-bv-list-operand" >:: test_diag_byte_list_operand;
             "diag-bv-unknown-key" >:: test_diag_unknown_key;
             "diag-bv-arity" >:: test_diag_arity;
             "diag-bv-truncated" >:: test_diag_truncated;
             "diag-bv-cmp" >:: test_diag_bytes_int_comparison;
             "diag-bv-bare-name" >:: test_diag_reserved_bare_name ];
         TestList
           [ "eval-inert" >:: test_eval_inert_without_views ] ])
