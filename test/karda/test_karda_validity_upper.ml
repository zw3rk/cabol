(* Gap-closure T-K — karda validity upper bound + strict fences.

   The lane's definition of done, per test kind (mirrors the WO-VK
   test_value_views.ml exemplar):

   (a) check-positive — minimal module files using each new form
       (tx[`validity;`from] / tx[`validity;`to], strict and non-strict,
       both operand orders) check through [Surface.compile_auto] with
       artifacts;
   (b) semantic — compiled residuals evaluated (BE-009 CEK) on concrete
       teaching ScriptContexts carrying REAL Plutus V3 intervals:
       boundary-tick matrices (t-1 / t / t+1, strict vs non-strict
       discriminated on closed and open upper bounds), the mirror-image
       `from` fences with their pinned strictness, and the
       infinite-upper-bound fail-closed corner (FALSE for PosInf AND the
       degenerate NegInf — each proven to take the policy-false path, not
       a CEK crash, by disjunction reachability);
   (c) located diagnostics — exact KARD-E code and source position for a
       malformed use of each new form.

   Interval encoding (src/common/plutus_v3.ml, real on-chain shapes):
   Interval = Constr 0 [LowerBound; UpperBound];
   Bound = Constr 0 [Extended; Closure];
   Extended = NegInf Constr 0 [] | Finite Constr 1 [I t] | PosInf Constr 2 [];
   Closure = False Constr 0 [] | True Constr 1 []  (True = closed). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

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
    with KARD-SURFACE-RETIRED naming the retired shape (usually the
    purpose-header retirement). *)
let assert_retired ?(shape = "purpose: header is retired") ~label src =
  if !Surface.retirement_enabled then
    match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
        assert_bool
          (label ^ ": expected retired-shape phrase (" ^ shape ^ "), got: "
           ^ message)
          (contains_sub ~sub:shape message)
  else
    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its legacy diagnostic, but never retires. *)
    (match compile_auto ~path:(label ^ ".karda") src with
    | Ok _ -> ()
    | Error message ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
          ^ message)
          (not (contains_sub ~sub:"KARD-SURFACE-RETIRED" message)))

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

(** Non-strict upper fence: the interval expires at or before the
    deadline — `deadline >= tx[`validity;`to]` (inclusive through-t). *)
let expires_at_or_before_source deadline =
  Printf.sprintf
    "purpose: spending\ndeadline: %d\nrequire[\"expired\"] deadline >= tx[`validity;`to]\n"
    deadline

(** Strict upper fence — the vodka valid_before(t) mapping (KRD-16):
    `deadline > tx[`validity;`to]` on the effective upper bound. *)
let expires_strictly_before_source deadline =
  Printf.sprintf
    "purpose: spending\ndeadline: %d\nrequire[\"expired\"] deadline > tx[`validity;`to]\n"
    deadline

(** View-on-the-left upper fences: "valid through at least the bound". *)
let runs_through_source deadline =
  Printf.sprintf
    "purpose: spending\ndeadline: %d\nrequire[\"too short\"] tx[`validity;`to] >= deadline\n"
    deadline

let runs_strictly_past_source deadline =
  Printf.sprintf
    "purpose: spending\ndeadline: %d\nrequire[\"too short\"] tx[`validity;`to] > deadline\n"
    deadline

(** Lower-bound mirror fences (KRD-09/KRD-16: opshin-contains inclusive
    `>=`; vodka valid_after strict `>`). *)
let starts_at_or_after_source start =
  Printf.sprintf
    "purpose: spending\nstart: %d\nrequire[\"too early\"] tx[`validity;`from] >= start\n"
    start

let starts_strictly_after_source start =
  Printf.sprintf
    "purpose: spending\nstart: %d\nrequire[\"too early\"] tx[`validity;`from] > start\n"
    start

let composed_fences_source ~start ~deadline =
  Printf.sprintf
    "purpose: spending\nstart: %d\ndeadline: %d\nrequire[\"outside window\"] (tx[`validity;`from] >= start) & (deadline >= tx[`validity;`to])\n"
    start deadline

(** A literal (not a named binding) bound: the bare policy-floor spelling. *)
let literal_bound_source =
  "purpose: spending\nrequire[\"expired\"] 1700000000000 >= tx[`validity;`to]\n"

(* ------------------------------------------------------------------ *)
(* (b) Semantic tests — upper-fence boundary ticks                     *)
(* ------------------------------------------------------------------ *)

(** Non-strict upper fence: retired before any boundary tick runs. *)
let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))

let constr tag fields = U.Constr (Z.of_int tag, fields)

let b s = U.B (Bytes.of_string s)

(** Identity fields embed the DECODED bytes, not the hex spelling's ASCII
    (the view decodes its quoted 56-hex arguments to bytes; the fixture
    must match — test_value_views.ml's fb). *)

let fb (s : string) : U.data =
  if s = "" then b "" else U.B (Option.get (Cabol_backend.Residual_line_dsl.decode_hex s))

let i n = U.I (Z.of_int n)

let dlist xs = U.DataList xs

let nothing = constr P.Maybe.nothing_tag []

let no_output_datum = constr P.OutputDatum.no_datum_tag []

(** Closure = Bool as Data: False Constr 0, True Constr 1 (closed). *)

let closure_data closed = constr (if closed then 1 else 0) []

type extended = Finite of int | Neg_inf | Pos_inf

(** Bound = Constr 0 [Extended; Closure]. On-chain defaults are
    lower-closed / upper-open, but the closure flag decides here. *)

let bound_data ~closed (extended : extended) =
  let ext =
    match extended with
    | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
    | Neg_inf -> constr P.Interval.Extended.neg_inf_tag []
    | Pos_inf -> constr P.Interval.Extended.pos_inf_tag []
  in
  constr P.Interval.Bound.constr_tag [ ext; closure_data closed ]

let interval_data ~(lower_closed : bool) (lower : extended)
    ~(upper_closed : bool) (upper : extended) =
  constr P.Interval.constr_tag
    [ bound_data ~closed:lower_closed lower;
      bound_data ~closed:upper_closed upper ]

let ledger_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]

(** Plutus Map Value: ADA ("", "") entry only (validity fences never walk
    it, but the TxInfo shape wants a well-formed Value). *)

let value_map lovelace = U.Map [ (b "", U.Map [ (b "", i lovelace) ]) ]

(** TxOut = Constr [Address, Value, NoDatum, Nothing]. *)

let txout address value =
  constr P.TxOut.constr_tag
    [ ledger_address address; value; no_output_datum; nothing ]

let teaching_txin ~(address : string) ~(value : U.data) () =
  constr 0 [ constr 0 [ b "in_tx"; i 0 ]; txout address value ]

(** The 16-field TxInfo stub with a caller-built valid range (field 7). *)

let txinfo ~(valid_range : U.data) ~(outputs : U.data list) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ dlist [ teaching_txin ~address:pkh_a ~value:(value_map 10) () ];
      (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      dlist outputs; (* 2 outputs *)
      i 0; (* 3 fee *)
      empty_map; (* 4 mint *)
      empty_list; (* 5 certs *)
      empty_map; (* 6 wdrl *)
      valid_range; (* 7 valid range — the lane under test walks it *)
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

(** A spending context with a real validity interval and caller-built
    outputs. *)

let validity_ctx ~(lower_closed : bool) (lower : extended)
    ~(upper_closed : bool) (upper : extended)
    ~(outputs : U.data list) () =
  script_context
    (txinfo ~valid_range:(interval_data ~lower_closed lower ~upper_closed upper)
       ~outputs ())

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (test_value_views.ml exemplar)               *)
(* ------------------------------------------------------------------ *)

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

let closed_upper_ctx ~(upper : int) ~(outputs : U.data list) () =
  validity_ctx ~lower_closed:true Neg_inf ~upper_closed:true (Finite upper)
    ~outputs ()

(** ctx with an open upper bound t: "valid before t", effective upper
    endpoint t-1. *)

let no_outputs () : U.data list = [ txout pkh_b (value_map 5) ]

(** Non-strict upper fence against a closed upper bound t: accept iff
    deadline >= t. *)

let test_upper_nonstrict_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"upper-nonstrict-closed"
      (expires_at_or_before_source 1000)
  ) else (

    let label = "upper-nonstrict-closed" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (expires_at_or_before_source 1000))
    in
    (* deadline == effective upper: inclusive fence holds *)
    assert_accept ~label:(label ^ "-at-t") arts (closed_upper_ctx ~upper:1000 ~outputs:(no_outputs ()) ());
    assert_accept ~label:(label ^ "-after-t") arts (closed_upper_ctx ~upper:999 ~outputs:(no_outputs ()) ());
    (* one tick past the closed upper bound rejects *)
    assert_reject ~label:(label ^ "-t+1") arts (closed_upper_ctx ~upper:1001 ~outputs:(no_outputs ()) ())
  )


(** Non-strict upper fence, open bound: retired before any tick runs. *)
let open_upper_ctx ~(upper : int) ~(outputs : U.data list) () =
  validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false (Finite upper)
    ~outputs ()

let test_upper_nonstrict_open _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"upper-nonstrict-open"
      (expires_at_or_before_source 1000)
  ) else (

    let label = "upper-nonstrict-open" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (expires_at_or_before_source 1000))
    in
    assert_accept ~label:(label ^ "-at-t-1") arts (open_upper_ctx ~upper:1001 ~outputs:(no_outputs ()) ());
    assert_accept ~label:(label ^ "-above") arts (open_upper_ctx ~upper:1000 ~outputs:(no_outputs ()) ());
    assert_reject ~label:(label ^ "-t-2") arts (open_upper_ctx ~upper:1002 ~outputs:(no_outputs ()) ())
  )


(** Strict upper fence (vodka valid_before): retired before any tick runs. *)
let test_upper_strict_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"upper-strict-closed"
      (expires_strictly_before_source 1000)
  ) else (

    let label = "upper-strict-closed" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (expires_strictly_before_source 1000))
    in
    assert_accept ~label:(label ^ "-t+1") arts (closed_upper_ctx ~upper:999 ~outputs:(no_outputs ()) ());
    (* deadline == effective upper rejects: the strict tick discriminates *)
    assert_reject ~label:(label ^ "-at-t") arts (closed_upper_ctx ~upper:1000 ~outputs:(no_outputs ()) ());
    (* deadline one tick below the effective upper rejects too *)
    assert_reject ~label:(label ^ "-t-1") arts (closed_upper_ctx ~upper:1001 ~outputs:(no_outputs ()) ())
  )


(** Strict upper fence, open bound: retired before any tick runs. *)
let test_upper_strict_open _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"upper-strict-open"
      (expires_strictly_before_source 1000)
  ) else (

    let label = "upper-strict-open" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (expires_strictly_before_source 1000))
    in
    assert_accept ~label:(label ^ "-at-t") arts (open_upper_ctx ~upper:1000 ~outputs:(no_outputs ()) ());
    assert_accept ~label:(label ^ "-t+1") arts (open_upper_ctx ~upper:998 ~outputs:(no_outputs ()) ());
    assert_reject ~label:(label ^ "-t-1") arts (open_upper_ctx ~upper:1001 ~outputs:(no_outputs ()) ())
  )


(** View-on-the-left upper fences: retired before any bound runs. *)
let test_upper_view_on_left _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"upper-view-left" (runs_through_source 1000);
    assert_retired ~label:"upper-view-left-strict"
      (runs_strictly_past_source 1000)
  ) else (

    let label = "upper-view-left" in
    let nonstrict =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (runs_through_source 1000))
    in
    assert_accept ~label:(label ^ "-nonstrict-at-t") nonstrict
      (closed_upper_ctx ~upper:1000 ~outputs:(no_outputs ()) ());
    assert_reject ~label:(label ^ "-nonstrict-t-1") nonstrict
      (closed_upper_ctx ~upper:999 ~outputs:(no_outputs ()) ());
    let strict =
      artifacts_of ~label:"-strict-src" (compile_auto ~path:"tk2.karda" (runs_strictly_past_source 1000))
    in
    assert_accept ~label:(label ^ "-strict-t+1") strict
      (closed_upper_ctx ~upper:1001 ~outputs:(no_outputs ()) ());
    assert_reject ~label:(label ^ "-strict-at-t") strict
      (closed_upper_ctx ~upper:1000 ~outputs:(no_outputs ()) ())
  )


(** A bare integer literal bound: retired before the policy floor runs. *)
let test_upper_literal_bound _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"upper-literal-bound" literal_bound_source

  (* ------------------------------------------------------------------ *)
  (* (b) Semantic tests — the `from` mirror with pinned strictness       *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "upper-literal-bound" in
    let arts = artifacts_of ~label (compile_auto ~path:"tk.karda" literal_bound_source) in
    assert_accept ~label:(label ^ "-at-t") arts (closed_upper_ctx ~upper:1700000000000 ~outputs:(no_outputs ()) ());
    assert_reject ~label:(label ^ "-t+1") arts (closed_upper_ctx ~upper:1700000000001 ~outputs:(no_outputs ()) ())

  (* ------------------------------------------------------------------ *)
  (* (b) Semantic tests — the `from` mirror with pinned strictness       *)
  (* ------------------------------------------------------------------ *)
  )


(** opshin-contains inclusive mirror: retired before any tick runs. *)
let closed_lower_ctx ~(lower : int) ~(outputs : U.data list) () =
  validity_ctx ~lower_closed:true (Finite lower) ~upper_closed:false Pos_inf
    ~outputs ()

let open_lower_ctx ~(lower : int) ~(outputs : U.data list) () =
  validity_ctx ~lower_closed:false (Finite lower) ~upper_closed:false Pos_inf
    ~outputs ()

(** opshin-contains inclusive: closed t → accept iff start <= t;
    open t (effective t+1) → accept iff start <= t+1. *)

let test_lower_inclusive _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"lower-inclusive" (starts_at_or_after_source 1000)
  ) else (

    let label = "lower-inclusive" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (starts_at_or_after_source 1000))
    in
    assert_accept ~label:(label ^ "-closed-at-t") arts
      (closed_lower_ctx ~lower:1000 ~outputs:(no_outputs ()) ());
    assert_reject ~label:(label ^ "-closed-t-1") arts
      (closed_lower_ctx ~lower:999 ~outputs:(no_outputs ()) ());
    (* open t → effective t+1: effective 1000 accepts, effective 999 rejects *)
    assert_accept ~label:(label ^ "-open-at-t+1") arts
      (open_lower_ctx ~lower:999 ~outputs:(no_outputs ()) ());
    assert_reject ~label:(label ^ "-open-at-t-2") arts
      (open_lower_ctx ~lower:998 ~outputs:(no_outputs ()) ())
  )


(** vodka valid_after strict mirror: retired before any tick runs. *)
let test_lower_strict _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"lower-strict" (starts_strictly_after_source 1000)
  ) else (

    let label = "lower-strict" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (starts_strictly_after_source 1000))
    in
    assert_accept ~label:(label ^ "-closed-t-1") arts
      (closed_lower_ctx ~lower:1001 ~outputs:(no_outputs ()) ());
    assert_reject ~label:(label ^ "-closed-at-t") arts
      (closed_lower_ctx ~lower:1000 ~outputs:(no_outputs ()) ());
    (* open t → effective t+1: effective 1001 accepts, effective 1000 rejects *)
    assert_accept ~label:(label ^ "-open-at-t") arts
      (open_lower_ctx ~lower:1000 ~outputs:(no_outputs ()) ());
    assert_reject ~label:(label ^ "-open-at-t-1") arts
      (open_lower_ctx ~lower:999 ~outputs:(no_outputs ()) ())
  )


(** The composed window: retired before either fence runs. *)
let test_composed_window _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"composed-window"
      (composed_fences_source ~start:1000 ~deadline:2000)

  (* ------------------------------------------------------------------ *)
  (* (b) The infinite-upper-bound corner — fail-closed, never a sentinel *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "composed-window" in
    let arts =
      artifacts_of ~label
        (compile_auto ~path:"tk.karda" (composed_fences_source ~start:1000 ~deadline:2000))
    in
    (* closed interval [1000, 1500] fits the window *)
    assert_accept ~label:(label ^ "-inside") arts
      (validity_ctx ~lower_closed:true (Finite 1000) ~upper_closed:true (Finite 1500)
         ~outputs:(no_outputs ()) ());
    (* starting one tick early fails the lower leg *)
    assert_reject ~label:(label ^ "-early") arts
      (validity_ctx ~lower_closed:true (Finite 999) ~upper_closed:true (Finite 1500)
         ~outputs:(no_outputs ()) ());
    (* expiring one tick late fails the upper leg *)
    assert_reject ~label:(label ^ "-late") arts
      (validity_ctx ~lower_closed:true (Finite 1000) ~upper_closed:true (Finite 2001)
         ~outputs:(no_outputs ()) ())

  (* ------------------------------------------------------------------ *)
  (* (b) The infinite-upper-bound corner — fail-closed, never a sentinel *)
  (* ------------------------------------------------------------------ *)
  )


(** PosInf upper bound: every fence over tx[`validity;`to] is FALSE —
    strict and non-strict, both operand orders. *)
let test_infinite_upper_fail_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"infinite-upper" (expires_at_or_before_source 1000);
    assert_retired ~label:"infinite-upper-strict"
      (expires_strictly_before_source 1000)
  ) else (

    let label = "infinite-upper" in
    let nonstrict =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (expires_at_or_before_source 1000))
    in
    assert_reject ~label:(label ^ "-nonstrict") nonstrict
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false Pos_inf
         ~outputs:(no_outputs ()) ());
    let strict =
      artifacts_of ~label:"-strict-src" (compile_auto ~path:"tk2.karda" (expires_strictly_before_source 1000))
    in
    assert_reject ~label:(label ^ "-strict") strict
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false Pos_inf
         ~outputs:(no_outputs ()) ());
    (* the closed-PosInf shape (Closure True) is equally unbounded above *)
    assert_reject ~label:(label ^ "-nonstrict-closed-flag") nonstrict
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:true Pos_inf
         ~outputs:(no_outputs ()) ())
  )


(** Degenerate NegInf upper bound (an empty interval): also an infinite
    upper bound, so EVERY fence over tx[`validity;`to] is FALSE — strict
    and non-strict, both operand orders, same law as PosInf (review
    finding 2: the FALSE arm, never a TError). *)
let test_neginf_upper_fail_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"neginf-upper" (expires_at_or_before_source 1000);
    assert_retired ~label:"neginf-upper-strict"
      (expires_strictly_before_source 1000);
    assert_retired ~label:"neginf-upper-view-left" (runs_through_source 1000);
    assert_retired ~label:"neginf-upper-view-left-strict"
      (runs_strictly_past_source 1000)
  ) else (

    let label = "neginf-upper" in
    let nonstrict =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (expires_at_or_before_source 1000))
    in
    assert_reject ~label:(label ^ "-nonstrict") nonstrict
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false Neg_inf
         ~outputs:(no_outputs ()) ());
    let strict =
      artifacts_of ~label:"-strict-src" (compile_auto ~path:"tk2.karda" (expires_strictly_before_source 1000))
    in
    assert_reject ~label:(label ^ "-strict") strict
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false Neg_inf
         ~outputs:(no_outputs ()) ());
    let view_left =
      artifacts_of ~label:"-view-left-src"
        (compile_auto ~path:"tk3.karda" (runs_through_source 1000))
    in
    assert_reject ~label:(label ^ "-view-left") view_left
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false Neg_inf
         ~outputs:(no_outputs ()) ());
    let view_left_strict =
      artifacts_of ~label:"-view-left-strict-src"
        (compile_auto ~path:"tk4.karda" (runs_strictly_past_source 1000))
    in
    assert_reject ~label:(label ^ "-view-left-strict") view_left_strict
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false Neg_inf
         ~outputs:(no_outputs ()) ());
    (* the closed-flag shape (Closure True) is equally degenerate *)
    assert_reject ~label:(label ^ "-nonstrict-closed-flag") nonstrict
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:true Neg_inf
         ~outputs:(no_outputs ()) ())
  )


(** PROOF that the infinite upper took the FALSE path, not a CEK crash:
    in a disjunction with a true leg, the false corner short-circuits to
    the right arm and the program accepts. A CEK error on the left arm
    would have failed the whole evaluation. *)
let test_infinite_upper_is_false_not_error _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"infinite-upper-false-path"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] (1700000000000 >= tx[`validity;`to]) | (tx[`outputs;`count_at(\"%s\")] >= 1)\n"
         pkh_b)
  ) else (

    let label = "infinite-upper-false-path" in
    let src =
      Printf.sprintf
        "purpose: spending\nrequire[\"x\"] (1700000000000 >= tx[`validity;`to]) | (tx[`outputs;`count_at(\"%s\")] >= 1)\n"
        pkh_b
    in
    let arts = artifacts_of ~label (compile_auto ~path:"tk.karda" src) in
    (* infinite upper: left corner false, right leg true (one output at
       pkh_b) — accept *)
    assert_accept ~label:(label ^ "-shortcircuits") arts
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false Pos_inf
         ~outputs:[ txout pkh_b (value_map 1) ] ());
    (* right leg false too: the whole disjunction rejects *)
    assert_reject ~label:(label ^ "-both-false") arts
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false Pos_inf
         ~outputs:[ txout pkh_a (value_map 1) ] ())
  )


(** The NegInf discriminator (review finding 2): the degenerate NegInf
    upper bound must reach the same FALSE arm as PosInf — with the right
    leg true the disjunction ACCEPTS (Success), whereas a CEK error on
    the left arm would have failed the whole evaluation. Pairs with
    [test_infinite_lower_rejects_on_access] to pin the to/from asymmetry
    on BOTH infinite tags. *)
let test_neginf_upper_is_false_not_error _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"neginf-upper-false-path"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] (1700000000000 >= tx[`validity;`to]) | (tx[`outputs;`count_at(\"%s\")] >= 1)\n"
         pkh_b)
  ) else (

    let label = "neginf-upper-false-path" in
    let src =
      Printf.sprintf
        "purpose: spending\nrequire[\"x\"] (1700000000000 >= tx[`validity;`to]) | (tx[`outputs;`count_at(\"%s\")] >= 1)\n"
        pkh_b
    in
    let arts = artifacts_of ~label (compile_auto ~path:"tk.karda" src) in
    (* NegInf upper: left corner FALSE, right leg true (one output at
       pkh_b) — must ACCEPT like PosInf, not error *)
    assert_accept ~label:(label ^ "-shortcircuits") arts
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false Neg_inf
         ~outputs:[ txout pkh_b (value_map 1) ] ());
    (* right leg false too: the whole disjunction rejects *)
    assert_reject ~label:(label ^ "-both-false") arts
      (validity_ctx ~lower_closed:true Neg_inf ~upper_closed:false Neg_inf
         ~outputs:[ txout pkh_a (value_map 1) ] ())
  )


(** The documented asymmetry: `from` REJECTS an infinite bound on access
    (KRD-06/KRD-09), so even a disjunction whose left arm is an
    infinite-lower `from` fence fails the evaluation — error, not false. *)
let test_infinite_lower_rejects_on_access _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"infinite-lower-access"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] (tx[`validity;`from] >= 1000) | (tx[`outputs;`count_at(\"%s\")] >= 1)\n"
         pkh_b)
  ) else (

    let label = "infinite-lower-access" in
    let src =
      Printf.sprintf
        "purpose: spending\nrequire[\"x\"] (tx[`validity;`from] >= 1000) | (tx[`outputs;`count_at(\"%s\")] >= 1)\n"
        pkh_b
    in
    let arts = artifacts_of ~label (compile_auto ~path:"tk.karda" src) in
    assert_reject ~label:(label ^ "-neginf-unreachable-or") arts
      (validity_ctx ~lower_closed:false Neg_inf ~upper_closed:false Pos_inf
         ~outputs:[ txout pkh_b (value_map 1) ] ());
    assert_reject ~label:(label ^ "-posinf-degenerate") arts
      (validity_ctx ~lower_closed:true Pos_inf ~upper_closed:false Pos_inf
         ~outputs:[ txout pkh_b (value_map 1) ] ())
  )


(** Malformed interval structure: retired at compile time, before any
    CEK walk could run. *)
let test_malformed_interval_fails_closed _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"malformed-interval"
      (expires_at_or_before_source 1000)

  (* ------------------------------------------------------------------ *)
  (* Lowered structure                                                   *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "malformed-interval" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (expires_at_or_before_source 1000))
    in
    (* not an Interval at all: a bare integer in the valid-range field *)
    let broken_ctx_data =
      let txinfo_data = txinfo ~valid_range:(i 7) ~outputs:(no_outputs ()) () in
      script_context txinfo_data
    in
    assert_reject ~label arts broken_ctx_data;
    (* wrong arity: Interval Constr 0 with three fields *)
    let wide_ctx_data =
      let iv =
        constr P.Interval.constr_tag
          [ bound_data ~closed:true Neg_inf;
            bound_data ~closed:true Neg_inf;
            bound_data ~closed:true Neg_inf ]
      in
      script_context (txinfo ~valid_range:iv ~outputs:(no_outputs ()) ())
    in
    assert_reject ~label:(label ^ "-arity") arts wide_ctx_data;
    (* wrong Bound tag: Constr 1 [Extended; Closure] *)
    let bad_bound_ctx_data =
      let bound = constr 1 [ constr 1 [ i 5 ]; closure_data true ] in
      let iv = constr P.Interval.constr_tag [ bound; bound ] in
      script_context (txinfo ~valid_range:iv ~outputs:(no_outputs ()) ())
    in
    assert_reject ~label:(label ^ "-bound-tag") arts bad_bound_ctx_data

  (* ------------------------------------------------------------------ *)
  (* Lowered structure                                                   *)
  (* ------------------------------------------------------------------ *)
  )


(** The retired route produces no residual to inspect. *)
let test_lowered_structure _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"lowered-structure" (expires_at_or_before_source 1000)

  (* ------------------------------------------------------------------ *)
  (* (a) Check-positive matrix                                           *)
  (* ------------------------------------------------------------------ *)
  ) else (

    let label = "lowered-structure" in
    let arts =
      artifacts_of ~label (compile_auto ~path:"tk.karda" (expires_at_or_before_source 1000))
    in
    assert_bool (label ^ ": residual stamp")
      (arts.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
    assert_bool (label ^ ": unpacks the interval constr")
      (contains_sub ~sub:"unConstrData" arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": checks tags/endpoint with equalsInteger")
      (contains_sub ~sub:"equalsInteger" arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": open-upper t-1 adjustment present")
      (contains_sub ~sub:"subtractInteger" arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": field walk uses headList/tailList")
      (contains_sub ~sub:"headList" arts.Backend_artifacts.uplc_text
      && contains_sub ~sub:"tailList" arts.Backend_artifacts.uplc_text);
    assert_bool (label ^ ": source map present")
      (Option.is_some arts.Backend_artifacts.source_map_v3)

  (* ------------------------------------------------------------------ *)
  (* (a) Check-positive matrix                                           *)
  (* ------------------------------------------------------------------ *)
  )


let assert_check_positive ~label src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Error message ->
      assert_failure (label ^ ": expected check-positive, refused: " ^ message)
  | Ok outcome ->
      assert_bool (label ^ ": artifacts present")
        (Option.is_some outcome.Compile.artifacts)

let test_check_positive_matrix _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"tk-positive-to-nonstrict" (expires_at_or_before_source 1000);
    assert_retired ~label:"tk-positive-to-strict" (expires_strictly_before_source 1000);
    assert_retired ~label:"tk-positive-to-view-left" (runs_through_source 1000);
    assert_retired ~label:"tk-positive-to-view-left-strict"
      (runs_strictly_past_source 1000);
    assert_retired ~label:"tk-positive-from-inclusive" (starts_at_or_after_source 1000);
    assert_retired ~label:"tk-positive-from-strict" (starts_strictly_after_source 1000);
    assert_retired ~label:"tk-positive-composed"
      (composed_fences_source ~start:1000 ~deadline:2000);
    assert_retired ~label:"tk-positive-literal-bound" literal_bound_source

  (* ------------------------------------------------------------------ *)
  (* (c) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  ) else (

    assert_check_positive ~label:"tk-positive-to-nonstrict" (expires_at_or_before_source 1000);
    assert_check_positive ~label:"tk-positive-to-strict" (expires_strictly_before_source 1000);
    assert_check_positive ~label:"tk-positive-to-view-left" (runs_through_source 1000);
    assert_check_positive ~label:"tk-positive-to-view-left-strict"
      (runs_strictly_past_source 1000);
    assert_check_positive ~label:"tk-positive-from-inclusive" (starts_at_or_after_source 1000);
    assert_check_positive ~label:"tk-positive-from-strict" (starts_strictly_after_source 1000);
    assert_check_positive ~label:"tk-positive-composed"
      (composed_fences_source ~start:1000 ~deadline:2000);
    assert_check_positive ~label:"tk-positive-literal-bound" literal_bound_source

  (* ------------------------------------------------------------------ *)
  (* (c) Located diagnostics                                             *)
  (* ------------------------------------------------------------------ *)
  )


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

(** Non-strict upper fence: the interval expires at or before the
    deadline — `deadline >= tx[`validity;`to]` (inclusive through-t). *)

let test_located_diagnostics _ctx =
  if !Surface.retirement_enabled then (

    (* unknown key under the validity domain: retired before KARD-E2700 *)
    assert_retired ~label:"tk-unknown-key"
      "purpose: spending\nto: tx[`validity;`expiry]\nrequire[\"x\"] 1 >= to\n";
    (* the endpoints take no arguments: retired before KARD-E2701 *)
    assert_retired ~label:"tk-arity"
      "purpose: spending\nto: tx[`validity;`to(\"00\")]\nrequire[\"x\"] 1 >= to\n";
    assert_retired ~label:"tk-arity-from"
      "purpose: spending\nfrom: tx[`validity;`from(\"00\")]\nrequire[\"x\"] from >= 1\n";
    (* a bare view as predicate: retired before KARD-E2206 *)
    assert_retired ~label:"tk-bare-view"
      "purpose: spending\nrequire[\"x\"] tx[`validity;`to]\n";
    (* a view-vs-view fence: retired before the KARD-E2704 fuse refusal *)
    assert_retired ~label:"tk-view-vs-view"
      "purpose: spending\nrequire[\"x\"] tx[`validity;`from] >= tx[`validity;`to]\n";
    (* a value view against a PosixTime view: retired before KARD-E2013 *)
    assert_retired ~label:"tk-unit-mismatch"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] tx[`outputs;`count_at(\"%s\")] >= tx[`validity;`to]\n"
         pkh_b);
    (* unknown domains: retired before the KARD-E2700 sanctioned-domains
       refusal *)
    assert_retired ~label:"tk-unknown-domain"
      "purpose: spending\npaid: tx[`fees;`lovelace_at(\"00\")]\nrequire[\"x\"] paid >= 1\n";
    (* a bogus key on outputs: retired before the KARD-E2700 refusal *)
    assert_retired ~label:"tk-outputs-unknown-key-intact"
      "purpose: spending\npaid: tx[`outputs;`lovelace(\"00\")]\nrequire[\"x\"] paid >= 1\n";
    (* a value view with the literal on the left: retired before KARD-E2704 *)
    assert_retired ~label:"tk-value-view-literal-left"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] 1000 >= tx[`outputs;`count_at(\"%s\")]\n"
         pkh_b);
    (* datum-field bounds on this route: retired before KARD-E2001 *)
    assert_retired ~label:"tk-datum-bound-unavailable"
      "purpose: spending\nrequire[\"x\"] datum`deadline >= tx[`validity;`to]\n"

  (* ------------------------------------------------------------------ *)
  (* Additive-only guard                                                 *)
  (* ------------------------------------------------------------------ *)
  ) else (

    (* unknown key under the validity domain: sanctioned keys spelled, exact span *)
    assert_refusal ~label:"tk-unknown-key" ~code:"KARD-E2700"
      ~contains:
        "line 2, column 19-line 2, column 25: unknown checked-view key \
         `expiry` for `validity`; the sanctioned keys are `from`, `to`"
      "purpose: spending\nto: tx[`validity;`expiry]\nrequire[\"x\"] 1 >= to\n";
    (* the endpoints take no arguments *)
    assert_refusal ~label:"tk-arity" ~code:"KARD-E2701"
      ~contains:
        "line 2, column 19-line 2, column 21: checked view `validity;to \
         takes 0 arguments, got 1"
      "purpose: spending\nto: tx[`validity;`to(\"00\")]\nrequire[\"x\"] 1 >= to\n";
    assert_refusal ~label:"tk-arity-from" ~code:"KARD-E2701"
      ~contains:"checked view `validity;from takes 0 arguments, got 1"
      "purpose: spending\nfrom: tx[`validity;`from(\"00\")]\nrequire[\"x\"] from >= 1\n";
    (* a bare view is not a Boolean predicate *)
    assert_refusal ~label:"tk-bare-view" ~code:"KARD-E2206"
      ~contains:"require predicate must be scalar Boolean"
      "purpose: spending\nrequire[\"x\"] tx[`validity;`to]\n";
    (* a view-vs-view fence (same unit) has no literal bound: typing passes,
       the fuse refuses *)
    assert_refusal ~label:"tk-view-vs-view" ~code:"KARD-E2704"
      ~contains:"takes the view on one side and an integer literal on the other"
      "purpose: spending\nrequire[\"x\"] tx[`validity;`from] >= tx[`validity;`to]\n";
    (* a value view against a PosixTime view is a unit mismatch at typing *)
    assert_refusal ~label:"tk-unit-mismatch" ~code:"KARD-E2013"
      ~contains:"greater-equal requires matching scalar"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] tx[`outputs;`count_at(\"%s\")] >= tx[`validity;`to]\n"
         pkh_b);
    (* unknown domains still refuse, with `validity` and (R4RI)
       `reference_inputs` now among the sanctioned *)
    assert_refusal ~label:"tk-unknown-domain" ~code:"KARD-E2700"
      ~contains:
        "sanctioned domains are `outputs`, `inputs`, `reference_inputs`, `mint`, `validity`"
      "purpose: spending\npaid: tx[`fees;`lovelace_at(\"00\")]\nrequire[\"x\"] paid >= 1\n";
    (* the old KRD-06 refusal shape is intact for a bogus key on outputs *)
    assert_refusal ~label:"tk-outputs-unknown-key-intact" ~code:"KARD-E2700"
      ~contains:"sanctioned keys are `lovelace_at`, `asset_at`, `count_at`"
      "purpose: spending\npaid: tx[`outputs;`lovelace(\"00\")]\nrequire[\"x\"] paid >= 1\n";
    (* the value views keep their view-on-the-left comparison shape: a value
       view with the literal on the left stays refused (only the new validity
       endpoints admit the bound-first spelling) *)
    assert_refusal ~label:"tk-value-view-literal-left" ~code:"KARD-E2704"
      ~contains:"view on the left, integer literal on the right"
      (Printf.sprintf
         "purpose: spending\nrequire[\"x\"] 1000 >= tx[`outputs;`count_at(\"%s\")]\n"
         pkh_b);
    (* datum-field bounds are not readable on this route: the datum schema
       does not exist here (KARD-E2001), the datum-bound fences live on the
       datum-schema routes *)
    assert_refusal ~label:"tk-datum-bound-unavailable" ~code:"KARD-E2001"
      ~contains:"unknown projection `datum.deadline`"
      "purpose: spending\nrequire[\"x\"] datum`deadline >= tx[`validity;`to]\n"

  (* ------------------------------------------------------------------ *)
  (* Additive-only guard                                                 *)
  (* ------------------------------------------------------------------ *)
  )


(** The pre-existing Projection spelling tx`validity`from keeps its own
    route behavior untouched: a signer program using it still goes through
    the family-policy recognizer, and the bracketed form is what routes to
    the value-view route. A program that was rejected at base (bracketed
    validity) is the ONLY class whose outcome changed. *)
let test_projection_spelling_unchanged _ctx =
  (* tx`validity`from (Projection) is not a Value_view: it must NOT be
     claimed by the value-view route. Parse it and confirm the AST shape. *)
  match Syntax.parse "unlocked: tx`validity`from >= 1000\nrequire[\"x\"] unlocked\n" with
  | Error e ->
      assert_failure ("projection-spelling: parse failed: "
                     ^ Syntax.string_of_parse_error e)
  | Ok [ { Syntax.node = Syntax.Binding binding; _ }; _ ] -> (
      match binding.Syntax.value.Syntax.node with
      | Syntax.Greater_equal
          ({ node = Syntax.Projection [ "tx"; "validity"; "from" ]; _ },
           { node = Syntax.Integer_literal n; _ }) ->
          assert_equal (Z.of_int 1000) n
      | _ -> assert_failure "projection-spelling: unexpected AST")
  | Ok _ -> assert_failure "projection-spelling: unexpected statement count"

(** Strict Bool closure through the compiler and pluc: retired at
    compile time, before any closure-tag matrix could run. *)
module Pluc = Cabol_backend.Pluc_process

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"karda_closure_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--arg"; Pluc.data_constant data; input |]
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

let assert_pluc_accept ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0
    && contains_sub ~sub:"(con unit ())" output)

let assert_pluc_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output)

let finite_bound time closure =
  constr P.Interval.Bound.constr_tag
    [ constr P.Interval.Extended.finite_tag [ i time ]; closure ]

let range_ctx lower upper =
  script_context
    (txinfo
       ~valid_range:(constr P.Interval.constr_tag [ lower; upper ])
       ~outputs:(no_outputs ()) ())

let test_strict_closure_bool _ctx =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"closure-from" (starts_at_or_after_source 1000);
    assert_retired ~label:"closure-to" (expires_at_or_before_source 4999)
  ) else (

    let from_arts =
      artifacts_of ~label:"closure-from"
        (compile_auto ~path:"closure-from.karda" (starts_at_or_after_source 1000))
    in
    let to_arts =
      artifacts_of ~label:"closure-to"
        (compile_auto ~path:"closure-to.karda" (expires_at_or_before_source 4999))
    in
    let from_program = from_arts.Backend_artifacts.uplc_text in
    let to_program = to_arts.Backend_artifacts.uplc_text in
    let upper_ok = finite_bound 9000 (closure_data true) in
    let lower_ok = finite_bound 0 (closure_data true) in
    let accept_from label time closure =
      assert_pluc_accept ~label from_program
        (range_ctx (finite_bound time closure) upper_ok)
    in
    let check_from label time closure =
      assert_pluc_check ~label from_program
        (range_ctx (finite_bound time closure) upper_ok)
    in
    let accept_to label time closure =
      assert_pluc_accept ~label to_program
        (range_ctx lower_ok (finite_bound time closure))
    in
    let check_to label time closure =
      assert_pluc_check ~label to_program
        (range_ctx lower_ok (finite_bound time closure))
    in
    accept_from "from closed 1000" 1000 (closure_data true);
    accept_from "from open 999" 999 (closure_data false);
    check_from "from closed 999" 999 (closure_data true);
    check_from "from tag 3" 1000 (constr 3 []);
    check_from "from tag 127" 1000 (constr 127 []);
    check_from "from constr 0 with a field" 1000 (constr 0 [ i 5 ]);
    check_from "from constr 1 with a field" 1000 (constr 1 [ i 5 ]);
    check_from "from integer closure" 1000 (i 5);
    accept_to "to closed 4999" 4999 (closure_data true);
    accept_to "to open 5000" 5000 (closure_data false);
    check_to "to closed 5000" 5000 (closure_data true);
    check_to "to tag 3" 4999 (constr 3 []);
    check_to "to tag 127" 4999 (constr 127 []);
    check_to "to constr 0 with a field" 5000 (constr 0 [ i 5 ]);
    check_to "to constr 1 with a field" 4999 (constr 1 [ i 5 ]);
    check_to "to integer closure" 4999 (i 5)
  )


let suite =
  "karda validity upper bound + strict fences (gap-closure T-K)" >::: [
    "upper non-strict fence, closed bound (t-1/t/t+1)" >::
    test_upper_nonstrict_closed;
    "upper non-strict fence, open bound (t-2/t-1/above)" >::
    test_upper_nonstrict_open;
    "upper strict fence, closed bound (vodka valid_before)" >::
    test_upper_strict_closed;
    "upper strict fence, open bound" >:: test_upper_strict_open;
    "upper fences with the view on the left" >:: test_upper_view_on_left;
    "bare integer literal bound" >:: test_upper_literal_bound;
    "lower inclusive mirror (opshin contains)" >:: test_lower_inclusive;
    "lower strict mirror (vodka valid_after)" >:: test_lower_strict;
    "composed validity window" >:: test_composed_window;
    "infinite upper bound fails closed (PosInf)" >::
    test_infinite_upper_fail_closed;
    "NegInf upper bound fails closed (empty interval)" >::
    test_neginf_upper_fail_closed;
    "infinite upper is FALSE, not an error (disjunction proof)" >::
    test_infinite_upper_is_false_not_error;
    "NegInf upper is FALSE, not an error (disjunction proof)" >::
    test_neginf_upper_is_false_not_error;
    "infinite lower bound rejects on access (documented asymmetry)" >::
    test_infinite_lower_rejects_on_access;
    "malformed interval structure fails closed at the CEK" >::
    test_malformed_interval_fails_closed;
    "lowered residual structure" >:: test_lowered_structure;
    "check-positive matrix (all fence forms)" >:: test_check_positive_matrix;
    "located diagnostics for malformed uses" >:: test_located_diagnostics;
    "projection spelling tx`validity`from unchanged" >::
    test_projection_spelling_unchanged;
    "strict closure bool" >:: test_strict_closure_bool;
  ]

let () = run_test_tt_main suite
