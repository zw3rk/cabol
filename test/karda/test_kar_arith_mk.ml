(* WO-M-K — karda integer arithmetic (star, slash, mod): value-level tests.

   Three kinds per the work order's definition of done:
   (a) positive semantic tests through the compiler, including the pinned
       SIGN behavior: `/` truncates toward zero (UPLC quotientInteger) and
       `mod` carries the dividend's sign (UPLC remainderInteger), so
       (a / b) * b + a mod b = a for every sign combination; negative
       operands are exercised through a mint BURN (minted quantity -7);
   (b) a divide-by-zero fail-closed runtime test (a divisor only known at
       execution — a count_at view reading 0) and the check-time refusal of
       every constant zero divisor (literal, alias, folded), plus the
       located KARD-E2030 unit refusals;
   (c) located diagnostics with exact source positions for malformed uses
       of each new form.

   Fixtures assemble the real Plutus V3 Data shapes the walks traverse
   (same builders as test_value_views.ml); lovelace is the ("", "") asset
   entry (DEF-002). `%` is NOT a modulo spelling — it is the canonical
   line comment — and one pin asserts a program using `%` keeps parsing
   exactly as it did before this lane (additive-only). Round-2 review
   adds the host-domain narrowing pins: a view bound outside the host
   `int` domain — a literal beyond it, a name bound to one, or a constant
   that only overflows by folding — refuses with KARD-E2704 exactly as at
   base, never a full-precision VInteger. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let cs = String.concat "" (List.init 28 (fun _ -> "cc"))
let tn = "cafe"

(** FAM-1 note: the V3 Data fixture builders that drove the retired
    eval vectors are gone; the sources below are what the refusal
    assertions pin. *)

(* ------------------------------------------------------------------ *)
(* Compile helpers                                                     *)
(* ------------------------------------------------------------------ *)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let contains_sub ~sub text =
  if !Surface.retirement_enabled then (

    let rec find idx =
      idx + String.length sub <= String.length text
      && (String.sub text idx (String.length sub) = sub || find (idx + 1))
    in
    find 0
  ) else (

    let rec find idx =
      idx + String.length sub <= String.length text
      && (String.sub text idx (String.length sub) = sub || find (idx + 1))
    in
    find 0
  )


(** FAM-1: every source in this suite drives the retired non-locked route
    (the `purpose:` header / canonical array surface), so each now refuses
    with KARD-SURFACE-RETIRED naming the purpose-header retirement. *)
let assert_retired ?(shape = "purpose: header is retired") ~label src =
  if !Surface.retirement_enabled then (

    match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected retired-shape phrase (" ^ shape ^ "), got: "
           ^ message)
          (contains_sub ~sub:shape message)
  ) else (

    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its own legacy diagnostic, but never retires. Callers
       with main counterparts pin the exact legacy behaviour in their own
       OFF branches; this generic pin covers the lane-new callers. *)
    (match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> ()
    | Error message ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
         ^ message)
          (not (contains_sub ~sub:"KARD-SURFACE-RETIRED" message))))

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let paid_party = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

let paid_source predicate =
  Printf.sprintf
    "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nrequire[\"short\"] %s\n"
    paid_party predicate

let mint_source predicate =
  Printf.sprintf
    "purpose: minting\nminted: tx[`mint;`asset(\"%s\";\"%s\")]\nrequire[\"wrong\"] %s\n"
    cs tn predicate

let count_source predicate =
  Printf.sprintf
    "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nmine: tx[`outputs;`count_at(\"%s\")]\nrequire[\"bad\"] %s\n"
    paid_party paid_party predicate

(* ------------------------------------------------------------------ *)
(* (a) Positive semantics, including pinned sign behavior              *)
(* ------------------------------------------------------------------ *)

(** Fee math: retired before any constant folding runs. *)
let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))

let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

let constr tag fields = U.Constr (Z.of_int tag, fields)

let b s = U.B (Bytes.of_string s)

module Dsl = Cabol_backend.Residual_line_dsl

let fb (s : string) : U.data =
  if s = "" then b ""
  else U.B (Option.get (Dsl.decode_hex s))

let i n = U.I (Z.of_int n)

let dlist xs = U.DataList xs

let nothing = constr P.Maybe.nothing_tag []

let no_output_datum = constr P.OutputDatum.no_datum_tag []

let ledger_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]

let value_map ?(tokens = []) lovelace =
  let ada = (fb "", U.Map [ (fb "", i lovelace) ]) in
  let token_entries =
    List.map (fun (policy, name, qty) -> (fb policy, U.Map [ (fb name, i qty) ]))
      tokens
  in
  U.Map (ada :: token_entries)

let txout address value =
  constr P.TxOut.constr_tag
    [ ledger_address address; value; no_output_datum; nothing ]

let teaching_txin ?(tx_id = "in_tx") ~(index : int) ~(address : string)
    ~(value : U.data) () =
  constr 0 [ constr 0 [ b tx_id; i index ]; txout address value ]

let txinfo ~(inputs : U.data) ~(outputs : U.data) ?(mint : U.data option) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ inputs; (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      outputs; (* 2 outputs *)
      i 0; (* 3 fee *)
      (match mint with Some m -> m | None -> empty_map); (* 4 mint *)
      empty_list; (* 5 certs *)
      empty_map; (* 6 wdrl *)
      constr 2 [ i 0; i 0 ]; (* 7 valid range (untraversed placeholder) *)
      dlist []; (* 8 signatories *)
      empty_map; (* 9 redeemers *)
      empty_map; (* 10 datums *)
      b "synthetic-current-tx"; (* 11 tx id *)
      empty_map; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

let script_context txinfo_data =
  let spending_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; nothing ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; spending_info ]

let spending_ctx ?(mint = None) ~(outputs : U.data list) () =
  script_context
    (txinfo
       ~inputs:(dlist [ teaching_txin ~index:0 ~address:pkh_b ~value:(value_map 10) () ])
       ~outputs:(dlist outputs) ?mint ())

(** data_mint_value spells map keys as raw bytes; hex spellings decode. *)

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

let test_constant_bound_mul _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"constant-bound-mul"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nprice: 1000\nqty: 2\nrequire[\"short\"] paid >= price * qty\n"
         paid_party)
  ) else (

    let label = "constant-bound-mul" in
    let src =
      Printf.sprintf
        "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nprice: 1000\nqty: 2\nrequire[\"short\"] paid >= price * qty\n"
        paid_party
    in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"mk.karda" src)
    in
    assert_accept ~label:(label ^ "-exact") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 2000) ] ());
    assert_accept ~label:(label ^ "-split") arts
      (spending_ctx ~outputs:[
         txout pkh_b (value_map 5);
         txout pkh_a (value_map 1500);
         txout pkh_a (value_map 500);
       ] ());
    assert_reject ~label:(label ^ "-short") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 1999) ] ());
    (* the folded bound leaves no multiplyInteger in the residual *)
    assert_bool (label ^ ": bound folded (no multiplyInteger)")
      (not (contains_sub ~sub:"multiplyInteger" arts.Backend_artifacts.uplc_text))
  )


(** Width math: retired before any division residual runs. *)
let test_lovelace_half_div _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"lovelace-half-div" (paid_source "paid / 2 >= 500")
  ) else (

    let label = "lovelace-half-div" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"mk.karda" (paid_source "paid / 2 >= 500"))
    in
    assert_accept ~label:(label ^ "-exact") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 1000) ] ());
    assert_accept ~label:(label ^ "-odd") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 1001) ] ());
    assert_reject ~label:(label ^ "-short") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 999) ] ());
    assert_bool (label ^ ": residual divides (quotientInteger)")
      (contains_sub ~sub:"quotientInteger" arts.Backend_artifacts.uplc_text)
  )


(** A runtime view on the arithmetic side: retired before any multiply. *)
let decoded_entries entries =
  let decoded (policy, names) =
    (Bytes.to_string (Option.get (Dsl.decode_hex policy)),
     List.map
       (fun (name, qty) ->
          (Bytes.to_string (Option.get (Dsl.decode_hex name)), qty))
       names)
  in
  List.map decoded entries

let mint_ctx entries =
  Fixture.to_script_context_data
    ~mint:(Fixture.data_mint_value (decoded_entries entries))
    (Fixture.Minting
       { currency_symbol = cs; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers                                              *)
(* ------------------------------------------------------------------ *)

let test_runtime_mul_left _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"runtime-mul-left" (mint_source "minted * 2 >= 10")
  ) else (

    let label = "runtime-mul-left" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"mk.karda" (mint_source "minted * 2 >= 10"))
    in
    assert_accept ~label:(label ^ "-exact") arts (mint_ctx [ (cs, [ (tn, 5) ]) ]);
    assert_reject ~label:(label ^ "-short") arts (mint_ctx [ (cs, [ (tn, 4) ]) ]);
    assert_bool (label ^ ": residual multiplies (multiplyInteger)")
      (contains_sub ~sub:"multiplyInteger" arts.Backend_artifacts.uplc_text)
  )


(** SIGN LAW, division: retired before any quotient law runs. *)
let test_sign_div_truncates_toward_zero _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"sign-div-truncates" (mint_source "minted / 2 >= -3");
    assert_retired ~label:"sign-div-past" (mint_source "minted / 2 >= -2");
    assert_retired ~label:"sign-div-pos" (mint_source "minted / 2 >= 3")
  ) else (

    let label = "sign-div-truncates" in
    let burn = [ (cs, [ (tn, -7) ]) ] in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"mk.karda" (mint_source "minted / 2 >= -3"))
    in
    assert_accept ~label:(label ^ "-neg-exact") arts (mint_ctx burn);
    (* a bound past the truncating quotient rejects: -3 >= -2 is false *)
    let arts_past =
      artifacts_of ~label:"-past-src"
        (compile_auto ~path:"mk2.karda" (mint_source "minted / 2 >= -2"))
    in
    assert_reject ~label:(label ^ "-neg-past") arts_past (mint_ctx burn);
    (* the mirror case stays ordinary: 7 / 2 = 3 *)
    let arts_pos =
      artifacts_of ~label:"-pos-src"
        (compile_auto ~path:"mk2.karda" (mint_source "minted / 2 >= 3"))
    in
    assert_accept ~label:(label ^ "-pos") arts_pos (mint_ctx [ (cs, [ (tn, 7) ]) ]);
    assert_bool (label ^ ": residual divides (quotientInteger)")
      (contains_sub ~sub:"quotientInteger" arts.Backend_artifacts.uplc_text)
  )


(** SIGN LAW, modulo: retired before any remainder law runs. *)
let test_sign_mod_dividend_sign _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"sign-mod-dividend" (mint_source "minted mod 2 >= 0");
    assert_retired ~label:"sign-mod-bounded" (mint_source "minted mod 2 >= -1")
  ) else (

    let label = "sign-mod-dividend" in
    let burn = [ (cs, [ (tn, -7) ]) ] in
    let arts_nonneg =
      artifacts_of ~label
        (compile_auto ~path:"mk.karda" (mint_source "minted mod 2 >= 0"))
    in
    assert_reject ~label:(label ^ "-neg") arts_nonneg (mint_ctx burn);
    let arts_bound =
      artifacts_of ~label:"-bound-src"
        (compile_auto ~path:"mk2.karda" (mint_source "minted mod 2 >= -1"))
    in
    assert_accept ~label:(label ^ "-bounded") arts_bound (mint_ctx burn);
    (* positive dividends keep the ordinary reading: 7 mod 2 = 1 *)
    assert_accept ~label:(label ^ "-pos") arts_nonneg
      (mint_ctx [ (cs, [ (tn, 7) ]) ]);
    assert_bool (label ^ ": residual reduces (remainderInteger)")
      (contains_sub ~sub:"remainderInteger" arts_bound.Backend_artifacts.uplc_text)
  )


(** Multiplicative precedence: retired before any folding runs. *)
let test_mul_mod_precedence _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"mul-mod-precedence"
      (Printf.sprintf
         "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nprice: 5\nqty: 5\nrequire[\"short\"] paid >= price * qty mod 10\n"
         paid_party)
  ) else (

    let label = "mul-mod-precedence" in
    let src =
      Printf.sprintf
        "purpose: spending\npaid: tx[`outputs;`lovelace_at(\"%s\")]\nprice: 5\nqty: 5\nrequire[\"short\"] paid >= price * qty mod 10\n"
        paid_party
    in
    let arts = artifacts_of ~label (compile_auto ~path:"mk.karda" src) in
    assert_accept ~label:(label ^ "-folded-eq") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 5) ] ());
    assert_reject ~label:(label ^ "-folded-short") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 4) ] ())
  )


(** RUNTIME DIVISION BY ZERO: retired at compile time, before any
    zero-guard could run. *)
let test_runtime_zero_divisor_fails_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"runtime-zero-divisor"
      (count_source "paid / mine >= 500")
  ) else (

    let label = "runtime-zero-divisor" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"mk.karda" (count_source "paid / mine >= 500"))
    in
    (* zero outputs at the party: mine = 0 -> the guard fires *)
    assert_reject ~label:(label ^ "-zero-count") arts
      (spending_ctx ~outputs:[ txout pkh_b (value_map 9000) ] ());
    (* two outputs at the party: mine = 2, paid = 2000 -> 1000 >= 500 *)
    assert_accept ~label:(label ^ "-nonzero") arts
      (spending_ctx ~outputs:[
         txout pkh_a (value_map 1000);
         txout pkh_b (value_map 1);
         txout pkh_a (value_map 1000);
       ] ());
    assert_bool (label ^ ": zero-guard present (equalsInteger)")
      (contains_sub ~sub:"equalsInteger" arts.Backend_artifacts.uplc_text)
  )


(** Runtime MODULO by zero: retired at compile time, before any
    zero-guard could run. *)
let test_runtime_zero_mod_fails_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"runtime-zero-mod" (count_source "paid mod mine >= 0")

  (* ------------------------------------------------------------------ *)
  (* (c) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "runtime-zero-mod" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"mk.karda" (count_source "paid mod mine >= 0"))
    in
    assert_reject ~label:(label ^ "-zero-count") arts
      (spending_ctx ~outputs:[ txout pkh_b (value_map 9000) ] ());
    assert_accept ~label:(label ^ "-nonzero") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 1001) ] ())

  (* ------------------------------------------------------------------ *)
  (* (c) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  )


(** Constant zero divisors: retired before any KARD-E2031 check runs. *)
let assert_refusal ~label ~code ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let test_check_time_zero_divisor _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"mk-zero-literal" (paid_source "paid >= 100 / 0");
    assert_retired ~label:"mk-zero-alias"
      ("purpose: spending\npaid: tx[`outputs;`lovelace_at(\""
      ^ paid_party
      ^ "\")]\nzero: 0\nrequire[\"x\"] paid >= 100 / zero\n");
    assert_retired ~label:"mk-zero-folded"
      (paid_source "paid >= 100 mod (2 mod 2)");
    assert_retired ~label:"mk-zero-mod-literal" (paid_source "paid >= 100 mod 0")
  ) else (

    assert_refusal ~label:"mk-zero-literal" ~code:"KARD-E2031"
      ~contains:
        "line 3, column 32-line 3, column 33: the divisor of `/` is the \
         constant 0; division by zero rejects the transaction at runtime \
         (fail-closed)"
      (paid_source "paid >= 100 / 0");
    assert_refusal ~label:"mk-zero-alias" ~code:"KARD-E2031"
      ~contains:
        "line 4, column 28-line 4, column 32: the divisor of `/` is the \
         constant 0"
      ("purpose: spending\npaid: tx[`outputs;`lovelace_at(\""
      ^ paid_party
      ^ "\")]\nzero: 0\nrequire[\"x\"] paid >= 100 / zero\n");
    assert_refusal ~label:"mk-zero-folded" ~code:"KARD-E2031"
      ~contains:"the divisor of `mod` is the constant 0"
      (paid_source "paid >= 100 mod (2 mod 2)");
    assert_refusal ~label:"mk-zero-mod-literal" ~code:"KARD-E2031"
      ~contains:"the divisor of `mod` is the constant 0"
      (paid_source "paid >= 100 mod 0")
  )


(** Unit refusals: retired before any KARD-E2030 check runs. *)
let test_unit_refusals _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"mk-lovelace-squared" (paid_source "paid >= paid * paid");
    assert_retired ~label:"mk-lovelace-ratio" (paid_source "paid >= paid / paid");
    assert_retired ~label:"mk-integer-over-lovelace"
      (count_source "mine mod paid >= 0");
    (* arithmetic needs integer-width scalars: strings refuse *)
    assert_retired ~label:"mk-string-operand" (paid_source "paid >= 2 * \"pair\"")
  ) else (

    assert_refusal ~label:"mk-lovelace-squared" ~code:"KARD-E2030"
      ~contains:
        "line 3, column 26-line 3, column 37: multiplying two Lovelace \
         amounts has no unit"
      (paid_source "paid >= paid * paid");
    assert_refusal ~label:"mk-lovelace-ratio" ~code:"KARD-E2030"
      ~contains:"dividing a Lovelace by a Lovelace is not sanctioned"
      (paid_source "paid >= paid / paid");
    assert_refusal ~label:"mk-integer-over-lovelace" ~code:"KARD-E2030"
      ~contains:"requires scalar Integer operands, or a Lovelace width \
                 combined with an Integer; got Integer and Lovelace"
      (count_source "mine mod paid >= 0");
    (* arithmetic needs integer-width scalars: strings refuse *)
    assert_refusal ~label:"mk-string-operand" ~code:"KARD-E2030"
      ~contains:"requires scalar Integer operands"
      (paid_source "paid >= 2 * \"pair\"")
  )


(** HOST-DOMAIN NARROWING PIN (additive-only, round-2): retired before
    any host-domain check runs — never a full-precision VInteger
    emission. The recorded base `ac04a625e` refusal shape is superseded
    by the retirement. *)
let test_host_domain_pins _ctx =
  if !Surface.retirement_enabled then (

    (* the reviewer's round-1 probe: a plain pre-arithmetic view comparison
       against a 10^32 bound was refused at base and must stay refused *)
    assert_retired ~label:"mk-literal-beyond-host-domain"
      ("purpose: spending\npaid: tx[`outputs;`lovelace_at(\""
      ^ paid_party
      ^ "\")]\nrequire[\"x\"] paid >= 99999999999999999999999999999999\n");
    (* a name bound to an out-of-domain literal resolves to the constant and
       refuses at the literal's own span, as at base *)
    assert_retired ~label:"mk-name-bound-beyond-host-domain"
      ("purpose: spending\npaid: tx[`outputs;`lovelace_at(\""
      ^ paid_party
      ^ "\")]\nbound: 99999999999999999999999999999999\nrequire[\"x\"] paid >= bound\n");
    (* folding can leave the domain on its own: two in-domain literals
       multiply to 2.5e25 — refused, never emitted at full precision *)
    assert_retired ~label:"mk-folded-product-beyond-host-domain"
      (paid_source "paid >= 5000000000000 * 5000000000000");
    (* the same guard covers the read side: a folded out-of-domain constant
       left of the view refuses too *)
    assert_retired ~label:"mk-folded-left-beyond-host-domain"
      (paid_source "5000000000000 * 5000000000000 * paid >= 0");
    (* control: an in-range folded bound is retired with the route too *)
    assert_retired ~label:"mk-folded-in-domain-control"
      (paid_source "paid >= 5000000000000 * 500")
  ) else (

    (* the reviewer's round-1 probe: a plain pre-arithmetic view comparison
       against a 10^32 bound was refused at base and must stay refused *)
    assert_refusal ~label:"mk-literal-beyond-host-domain" ~code:"KARD-E2704"
      ~contains:
        "line 3, column 22-line 3, column 54: a tx[...] view compares \
         against an integer literal (or a name bound to one); this bound is \
         neither"
      ("purpose: spending\npaid: tx[`outputs;`lovelace_at(\""
      ^ paid_party
      ^ "\")]\nrequire[\"x\"] paid >= 99999999999999999999999999999999\n");
    (* a name bound to an out-of-domain literal resolves to the constant and
       refuses at the literal's own span, as at base *)
    assert_refusal ~label:"mk-name-bound-beyond-host-domain" ~code:"KARD-E2704"
      ~contains:
        "line 3, column 8-line 3, column 40: a tx[...] view compares \
         against an integer literal (or a name bound to one); this bound is \
         neither"
      ("purpose: spending\npaid: tx[`outputs;`lovelace_at(\""
      ^ paid_party
      ^ "\")]\nbound: 99999999999999999999999999999999\nrequire[\"x\"] paid >= bound\n");
    (* folding can leave the domain on its own: two in-domain literals
       multiply to 2.5e25 — refused, never emitted at full precision *)
    assert_refusal ~label:"mk-folded-product-beyond-host-domain"
      ~code:"KARD-E2704"
      ~contains:
        "line 3, column 18-line 3, column 55: this bound folds to the \
         integer constant 25000000000000000000000000, which is outside the \
         host integer domain"
      (paid_source "paid >= 5000000000000 * 5000000000000");
    (* the same guard covers the read side: a folded out-of-domain constant
       left of the view refuses too *)
    assert_refusal ~label:"mk-folded-left-beyond-host-domain"
      ~code:"KARD-E2704"
      ~contains:
        "line 3, column 18-line 3, column 59: this bound folds to the \
         integer constant 25000000000000000000000000, which is outside the \
         host integer domain"
      (paid_source "5000000000000 * 5000000000000 * paid >= 0");
    (* control: an in-range folded bound still folds, compiles, and
       evaluates at the folded boundary (2.5e15) *)
    let label = "mk-folded-in-domain-control" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"mk.karda" (paid_source "paid >= 5000000000000 * 500"))
    in
    assert_accept ~label:(label ^ "-exact") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 2_500_000_000_000_000) ] ());
    assert_reject ~label:(label ^ "-short") arts
      (spending_ctx ~outputs:[ txout pkh_a (value_map 2_499_999_999_999_999) ] ())
  )


(** The view route is retired with the surface — a reduction refuses
    with KARD-SURFACE-RETIRED before any KARD-E2704 fold check runs.
    Malformed syntax refuses at its own span. *)
let test_route_and_parse_diagnostics _ctx =
  if !Surface.retirement_enabled then (

    (* an Integer view may sit in arithmetic, but a reduction (`+/`) is
       another route's fold and refuses at fusion with KARD-E2704 *)
    assert_retired ~label:"mk-sum-bound"
      ("purpose: spending\nmine: tx[`outputs;`count_at(\""
      ^ paid_party
      ^ "\")]\nbound: +/ tx`mint`quantity\nrequire[\"x\"] mine >= bound * 2\n");
    (* a dangling operator is a parse refusal at the operator's own span *)
    (match Syntax.parse "x: 6 /\n" with
     | Error e ->
         assert_bool "mk-dangling-div: located message"
           (contains_sub ~sub:"line 1, column 6"
              (Syntax.string_of_parse_error e))
     | Ok _ -> assert_failure "mk-dangling-div: expected a parse refusal");
    (match Syntax.parse "x: * 2\n" with
     | Error _ -> ()
     | Ok _ -> assert_failure "mk-leading-star: expected a parse refusal");
    (* ADDITIVE-ONLY PIN: a `/` that opens a line keeps the pre-arithmetic
       lex error byte-identically — the locked fixture's recorded baseline
       rejection (family_vesting_claim.karda:1, HARNESS.md) *)
    (match Syntax.parse "/ Pure business logic receives checked values.\n" with
     | Error e ->
         assert_bool "mk-line-opening-slash: baseline diagnostic"
           (String.equal
              (Syntax.string_of_parse_error e)
              "karda syntax line 1, column 1-line 1, column 1: unexpected \
               character")
     | Ok _ ->
         assert_failure
           "mk-line-opening-slash: a line-opening / must keep the baseline \
            lex error")
  ) else (

    (* an Integer view may sit in arithmetic, but a reduction (`+/`) is
       another route's fold and refuses at fusion with KARD-E2704 *)
    assert_refusal ~label:"mk-sum-bound" ~code:"KARD-E2704"
      ~contains:"this operand is none of those"
      ("purpose: spending\nmine: tx[`outputs;`count_at(\""
      ^ paid_party
      ^ "\")]\nbound: +/ tx`mint`quantity\nrequire[\"x\"] mine >= bound * 2\n");
    (* a dangling operator is a parse refusal at the operator's own span *)
    (match Syntax.parse "x: 6 /\n" with
     | Error e ->
         assert_bool "mk-dangling-div: located message"
           (contains_sub ~sub:"line 1, column 6"
              (Syntax.string_of_parse_error e))
     | Ok _ -> assert_failure "mk-dangling-div: expected a parse refusal");
    (match Syntax.parse "x: * 2\n" with
     | Error _ -> ()
     | Ok _ -> assert_failure "mk-leading-star: expected a parse refusal");
    (* ADDITIVE-ONLY PIN: a `/` that opens a line keeps the pre-arithmetic
       lex error byte-identically — the locked fixture's recorded baseline
       rejection (family_vesting_claim.karda:1, HARNESS.md) *)
    (match Syntax.parse "/ Pure business logic receives checked values.\n" with
     | Error e ->
         assert_bool "mk-line-opening-slash: baseline diagnostic"
           (String.equal
              (Syntax.string_of_parse_error e)
              "karda syntax line 1, column 1-line 1, column 1: unexpected \
               character")
     | Ok _ ->
         assert_failure
           "mk-line-opening-slash: a line-opening / must keep the baseline \
            lex error")
  )


(** Serializer: the multiplicative level renders without the parenthesization
    changing any pre-arithmetic program, `mod` spells back as `mod`, and
    `%` keeps its comment reading (the parse tree of `x: 6 % 2` is `x: 6`,
    exactly as before this lane). *)
let test_serializer_roundtrip _ctx =
  let roundtrip label src expected =
    match Syntax.format_source src with
    | Ok pretty ->
        assert_bool
          (Printf.sprintf "%s: expected %S, got %S" label expected pretty)
          (String.equal pretty expected)
    | Error e ->
        assert_failure
          (label ^ ": parse failed: " ^ Syntax.string_of_parse_error e)
  in
  roundtrip "mk-rt-left-assoc" "x: a * b * c\n" "x: (a * b) * c";
  roundtrip "mk-rt-right-parens" "x: a * (b * c)\n" "x: a * (b * c)";
  roundtrip "mk-rt-mixed" "x: price * 3 / 2 mod 2\n"
    "x: ((price * 3) / 2) mod 2";
  roundtrip "mk-rt-vs-equality" "x: a = b * c\n" "x: a = b * c";
  roundtrip "mk-rt-reduction" "x: +/ amounts * 2\n" "x: +/ amounts * 2";
  roundtrip "mk-rt-reduction-operand" "x: a * +/ amounts\n" "x: a * +/ amounts";
  roundtrip "mk-rt-percent-comment" "x: 6 % 2\n" "x: 6";
  roundtrip "mk-rt-slash-comment" "x: 6 // halves\n" "x: 6";
  (* the pre-arithmetic serializer output is unchanged: arithmetic never
     appears, and every existing form round-trips byte-identically *)
  roundtrip "mk-rt-no-arith" "total: +/ amounts\nenough: total >= 2\nrequire[\"q\"] enough\n"
    "total: +/ amounts\nenough: total >= 2\nrequire[\"q\"] enough"

let suite =
  "karda integer arithmetic (WO-M-K)" >::: [
    "constant bound folds (price * qty)" >:: test_constant_bound_mul;
    "lovelace width division (paid / 2)" >:: test_lovelace_half_div;
    "runtime multiply on the view side" >:: test_runtime_mul_left;
    "sign law: division truncates toward zero" >::
    test_sign_div_truncates_toward_zero;
    "sign law: modulo carries the dividend's sign" >::
    test_sign_mod_dividend_sign;
    "multiplicative precedence across * and mod" >:: test_mul_mod_precedence;
    "runtime division by zero fails closed" >::
    test_runtime_zero_divisor_fails_closed;
    "runtime modulo by zero fails closed" >::
    test_runtime_zero_mod_fails_closed;
    "check-time constant zero divisor refusals" >::
    test_check_time_zero_divisor;
    "unit refusals (KARD-E2030)" >:: test_unit_refusals;
    "route and parse diagnostics" >:: test_route_and_parse_diagnostics;
    "host-domain narrowing pins (additive-only)" >:: test_host_domain_pins;
    "serializer roundtrip (incl. % comment preservation)" >::
    test_serializer_roundtrip;
  ]

let () = run_test_tt_main suite
