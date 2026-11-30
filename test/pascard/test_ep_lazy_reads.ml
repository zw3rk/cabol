(* EP-PASCARD lane 88 r33 (A) — lazy (branch-local) context reads.

   Release-blocking wrong reject (ADDENDUM 12(1)): reads of optional /
   possibly-absent ledger fields must be evaluated only on the path that
   uses them. A transaction with no validity start (NegInf lower bound)
   is a VALID ledger shape: StartsAtOrAfter/StartsAfter against it is
   simply leg-false (effective -inf never reaches the deadline), so
   `A or StartsAtOrAfter(...)` with A true accepts and
   `not StartsAtOrAfter(...)` accepts. Dually, no validity end (PosInf
   upper, the default open-ended transaction) is leg-false for
   EndsBefore/EndsAtOrBefore. Genuinely malformed shapes (a non-interval
   range, a degenerate NegInf UPPER bound, unknown extended tags) and
   the datum/ScriptInfo cast gates stay whole-program rejects.

   Audit (hoisted-read classes, value-proven here at default and -O1):
   + TxInfo tag/arity, ScriptInfo tag/arity+payload, script-context
     envelope, datum envelope (Nothing) + record tag/arity: EAGER gates
     before policy_term (ep_lower with_txinfo_stage / with_datum_stage /
     with_named_stage; D.with_scriptcontext). Kept: a missing datum or a
     misshapen envelope rejects on every path (cast semantics, like the
     purpose gate; cf. AdaBasic C1 keeping envelope+payload gates eager).
   + Datum FIELD type decodes, redeemer whole/field/tag views,
     output-datum reads, signatory walks, validity-leg interval decodes:
     LAZY — they run only inside the leg that uses them (in-leg
     proj_field_held / expect_* / with_redeemer_* / with_output_datum /
     with_effective_lower / ends_upper_core). Proved by the or/not rows
     below: the untaken path's mistyped datum field, non-Constr
     redeemer, or absent bound never aborts the deciding branch.
   + Validity lower NegInf: was whole-program "malformed interval"
     reject; now leg-false (ep_decode if_neg_inf_else_reject +
     ~infinite:fail_early at the E_starts_after site).
   + Validity upper PosInf: was whole-program reject in
     ends_upper_core; now leg_false. NegInf upper stays reject
     (degenerate, not absent).

   Cells (all through the pinned pluc, default and -O1):
   + lower_* — bare NegInf/malformed/finite controls; or-left / or-right
     with a present signer; not NegInf (accepts) and not of a satisfied
     bound (rejects); malformed range still rejects even with a true
     deciding branch.
   + upper_* — bare PosInf/NegInf/finite controls; or + not PosInf
     (accept with signer / accepts); not NegInf upper still rejects.
   + datum_lazy_* — signer-decided `or` with a wrong-typed datum field
     (deadline as bytes), a short owner, and a correct datum under
     NegInf: all accept (no field decode on the untaken path, no
     interval decode on the deciding path).
   + redeemer_lazy_* — signer-decided `or` over a redeemer-tag read with
     a non-Constr (bytes) redeemer accepts; tag-match / tag-mismatch
     controls without signer.
*)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None -> failwith "PASCARD_PUBLIC_CLI unset — run via @test/pascard/runtest"

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i =
    if i + n > m then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

type verdict = Accept | Reject

let compile_cli ~label ~opt src =
  let src_path = Filename.temp_file "ep_lazy_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_lazy_uplc" ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let cmd =
        Printf.sprintf "%s compile %s %s -o %s 2>&1" (Filename.quote cli_path)
          (if opt = "" then "" else "-O " ^ opt)
          (Filename.quote src_path) (Filename.quote uplc_path)
      in
      let ic = Unix.open_process_in cmd in
      let log =
        Fun.protect
          ~finally:(fun () -> try ignore (Unix.close_process_in ic) with _ -> ())
          (fun () ->
            let buf = Buffer.create 256 in
            (try
               while true do
                 Buffer.add_channel buf ic 4096
               done
             with End_of_file -> ());
            Buffer.contents buf)
      in
      if Sys.file_exists uplc_path then (
        let uplc = read_file uplc_path in
        if String.trim uplc = "" then
          assert_failure (label ^ " compiled empty: " ^ log)
        else uplc)
      else assert_failure (label ^ " did not compile: " ^ log))

let pluc = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let run_pluc uplc_path arg =
  let out_path = Filename.temp_file "ep_lazy_pluc" ".out" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove out_path with Sys_error _ -> ()))
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s --timeout 25 %s --arg %s >%s 2>&1" pluc
             (Filename.quote uplc_path) (Filename.quote arg)
             (Filename.quote out_path))
      in
      (status, read_file out_path))

let classify label (status, blob) =
  if status = 0 then
    if contains blob "(con unit ())" then Accept
    else if contains blob "error term" || contains blob "Encountered error" then
      Reject
    else assert_failure (label ^ ": pluc exit 0 without unit or error: " ^ blob)
  else if contains blob "error term" || contains blob "Encountered error" then
    Reject
  else if
    contains blob "Type mismatch:" || contains blob "Evaluation error:"
  then Reject
  else assert_failure (label ^ ": pluc error: " ^ blob)

let evaluate label uplc arg =
  let uplc_path = Filename.temp_file "ep-lazy-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject -> "reject" in
  assert_equal ~msg:label ~printer:show expected actual

(* ------------------------------------------------------------------ *)
(* Context battery.                                                   *)
(* ------------------------------------------------------------------ *)

(* Render Data the way pluc parses an applied constant (old syntax:
   Constr/I/B/List/Map). *)
let rec render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]"
        (String.concat ", " (List.map render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (render_data k) (render_data v))
              pairs))

let arg_of_data d = Printf.sprintf "(con data (%s))" (render_data d)

(* REAL Plutus V3 intervals. Extended = NegInf (Constr 0 []) |
   Finite (Constr 1 [I t]) | PosInf (Constr 2 []); Closure False =
   Constr 0 (open), True = Constr 1 (closed). *)
let finite_ext t = U.Constr (Z.one, [ U.I (Z.of_int t) ])
let closure c = U.Constr (Z.of_int (if c then 1 else 0), [])
let bound ext cl = U.Constr (Z.zero, [ ext; cl ])
let neginf_ext = U.Constr (Z.zero, [])
let posinf_ext = U.Constr (Z.of_int 2, [])

let finite_interval ~lower ~closed =
  let upper = bound (finite_ext (lower + 1_000_000)) (closure false) in
  U.Constr (Z.zero, [ bound (finite_ext lower) (closure closed); upper ])

(* Interval with an explicit finite UPPER bound (the lower endpoint is a
   valid finite shape; only the upper drives the fence legs). *)
let finite_upper_interval ~upper ~closed =
  U.Constr
    (Z.zero, [ bound (finite_ext 1000) (closure true); bound (finite_ext upper) (closure closed) ])

let neginf_interval =
  U.Constr
    (Z.zero,
     [
       bound neginf_ext (closure true);
       bound (finite_ext 2_000_000) (closure false);
     ])

(* Interval with an infinite (PosInf) UPPER bound: the default
   open-ended transaction shape. *)
let posinf_upper_interval =
  U.Constr
    (Z.zero,
     [ bound (finite_ext 1000) (closure true); bound posinf_ext (closure false) ])

(* Degenerate interval: NegInf UPPER bound (empty range). *)
let neginf_upper_interval =
  U.Constr
    (Z.zero,
     [ bound (finite_ext 1000) (closure true); bound neginf_ext (closure false) ])

let malformed_range = U.B (Bytes.of_string "bad-range")

(* Replace TxInfo field 7 (valid range) wholesale. *)
let set_valid_range (iv : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) -> (
          let rec replace_at index value = function
            | [] -> None
            | _ :: rest when index = 0 -> Some (value :: rest)
            | head :: rest -> (
                match replace_at (index - 1) value rest with
                | None -> None
                | Some rest -> Some (head :: rest))
          in
          match replace_at 7 iv fields with
          | None -> assert_failure "TxInfo has no field 7"
          | Some fields ->
              U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest))
      | _ -> assert_failure "txinfo is not a Constr")
  | _ -> assert_failure "context is not a Constr"

let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let ben28 =
  match Cabol_backend.Residual_line_dsl.decode_hex ben_hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> failwith "ben is not hex"

let spending_ctx ?(range = finite_interval ~lower:1001 ~closed:true)
    ?(redeemer = U.I Z.zero) ?(signatories = []) () =
  let base =
    Fx.to_script_context_data ~signatories
      (Fx.Spending
         {
           Fx.tx_id = "lazy-reads";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 100;
           lovelace_need = 0;
           datum_beneficiary = "ben";
         })
  in
  match set_valid_range range base with
  | U.Constr (sc_tag, [ txinfo; _; si ]) ->
      U.Constr (sc_tag, [ txinfo; redeemer; si ])
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

(* Replace the script-info datum (Spending ScriptInfo = Constr 1
   [outref; datum]) while leaving every input alone: the locked legs
   read the datum only through the script-info cast. *)
let set_spent_datum (datum : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, [ txinfo; redeemer; si ]) -> (
      match si with
      | U.Constr (si_tag, [ outref; _old ]) ->
          U.Constr (sc_tag, [ txinfo; redeemer; U.Constr (si_tag, [ outref; datum ]) ])
      | _ -> assert_failure "scriptinfo is not Constr [outref; datum]")
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

let just d = U.Constr (Z.zero, [ d ])

(* ------------------------------------------------------------------ *)
(* Subjects (all Spending-cast, PlutusV3.ScriptContext).               *)
(* ------------------------------------------------------------------ *)

let prelude name =
  Printf.sprintf
    {|program %s;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
|}
    name ben_hex

let lower_bare_src =
  prelude "LazyLower" ^ {|  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  accept
end.|}

let lower_orr_src =
  prelude "LazyLowerOrR"
  ^ {|  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000) or SignedBy(ctx.TxInfo, ben));
  accept
end.|}

let lower_orl_src =
  prelude "LazyLowerOrL"
  ^ {|  require(SignedBy(ctx.TxInfo, ben) or StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  accept
end.|}

let lower_not_src =
  prelude "LazyLowerNot" ^ {|  require(not StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  accept
end.|}

let upper_bare_src =
  prelude "LazyUpper" ^ {|  require(EndsBefore(ctx.TxInfo, 5000));
  accept
end.|}

let upper_or_src =
  prelude "LazyUpperOr"
  ^ {|  require(EndsBefore(ctx.TxInfo, 5000) or SignedBy(ctx.TxInfo, ben));
  accept
end.|}

let upper_not_src =
  prelude "LazyUpperNot" ^ {|  require(not EndsBefore(ctx.TxInfo, 5000));
  accept
end.|}

let upper_aob_not_src =
  prelude "LazyUpperAobNot" ^ {|  require(not EndsAtOrBefore(ctx.TxInfo, 5000));
  accept
end.|}

let datum_src =
  Printf.sprintf
    {|program LazyDatum;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = PaymentKeyHash('%s');
type
  D = record
    owner: PaymentKeyHash;
    deadline: PosixTime;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as D;
  require(SignedBy(ctx.TxInfo, ben) or StartsAfter(ctx.TxInfo.Validity, R.deadline));
  accept
end.|} ben_hex

let redeemer_src =
  prelude "LazyRedeemer"
  ^ {|  require(SignedBy(ctx.TxInfo, ben) or ctx.Redeemer.Tag = 7);
  accept
end.|}

(* Lane 88 r34 (B1): the deadline operand of StartsAtOrAfter is decoded
   before the bound test, so a malformed read field rejects on every
   path — including the NegInf leg-false path under `not`/`or`. *)
let b10_src =
  Printf.sprintf
    {|program LazyB10;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = PaymentKeyHash('%s');
type
  D = record
    owner: PaymentKeyHash;
    deadline: PosixTime;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as D;
  require(not StartsAtOrAfter(ctx.TxInfo.Validity, R.deadline));
  accept
end.|} ben_hex

(* Lane 88 r34 (B1): a redeemer integer payload read by a validity leg is
   shape-checked before the NegInf leg-false applies. *)
let c06_src =
  Printf.sprintf
    {|program LazyC06;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (t: Integer):
      require(not StartsAtOrAfter(ctx.TxInfo.Validity, t));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, ben));
      accept;
  end;
end.|} ben_hex

let c07_src =
  Printf.sprintf
    {|program LazyC07;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (t: Integer):
      require(StartsAtOrAfter(ctx.TxInfo.Validity, t) or SignedBy(ctx.TxInfo, ben));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, ben));
      accept;
  end;
end.|} ben_hex

(* ------------------------------------------------------------------ *)
(* Cells.                                                             *)
(* ------------------------------------------------------------------ *)

let run_matrix ~label uplc uplc1 rows =
  List.iter
    (fun (name, ctx, want) ->
      let arg = arg_of_data ctx in
      assert_verdict (label ^ "/" ^ name) want (evaluate (label ^ "/" ^ name) uplc arg);
      assert_verdict
        (label ^ "-O1/" ^ name)
        want
        (evaluate (label ^ "-O1/" ^ name) uplc1 arg))
    rows

let compile_pair ~label src =
  (compile_cli ~label ~opt:"" src, compile_cli ~label:(label ^ " -O1") ~opt:"1" src)

let finite_below = finite_interval ~lower:999 ~closed:true
let finite_above = finite_interval ~lower:1001 ~closed:true

(* EndsBefore(bound 5000): closed upper 4999 accepts (eff 4999 < 5000),
   closed upper 5000 rejects (eff 5000). EndsAtOrBefore(5000): upper 5000
   accepts, upper 5001 rejects. *)
let upper_eff_below = finite_upper_interval ~upper:4999 ~closed:true
let upper_eff_at = finite_upper_interval ~upper:5000 ~closed:true
let upper_eff_above = finite_upper_interval ~upper:5001 ~closed:true

(* Lower-bound rows: the deciding branch never reads the validity start. *)
let test_lower _ =
  let uplc, uplc1 = compile_pair ~label:"lazy lower" lower_bare_src in
  run_matrix ~label:"lower-bare" uplc uplc1
    [
      ("neginf-reject", spending_ctx ~range:neginf_interval (), Reject);
      ("malformed-reject", spending_ctx ~range:malformed_range (), Reject);
      ("finite-below-reject", spending_ctx ~range:finite_below (), Reject);
      ("finite-above-accept", spending_ctx ~range:finite_above (), Accept);
    ];
  let uplc_or, uplc_or1 = compile_pair ~label:"lazy lower orR" lower_orr_src in
  run_matrix ~label:"lower-orR" uplc_or uplc_or1
    [
      ( "neginf+signer-accept",
        spending_ctx ~range:neginf_interval ~signatories:[ ben28 ] (),
        Accept );
      ("neginf+nosigner-reject", spending_ctx ~range:neginf_interval (), Reject);
      ( "malformed+signer-reject",
        spending_ctx ~range:malformed_range ~signatories:[ ben28 ] (),
        Reject );
    ];
  let uplc_ol, uplc_ol1 = compile_pair ~label:"lazy lower orL" lower_orl_src in
  run_matrix ~label:"lower-orL" uplc_ol uplc_ol1
    [
      ( "signer+neginf-accept",
        spending_ctx ~range:neginf_interval ~signatories:[ ben28 ] (),
        Accept );
      ("nosigner+neginf-reject", spending_ctx ~range:neginf_interval (), Reject);
    ];
  let uplc_not, uplc_not1 = compile_pair ~label:"lazy lower not" lower_not_src in
  run_matrix ~label:"lower-not" uplc_not uplc_not1
    [
      ("neginf-accept", spending_ctx ~range:neginf_interval (), Accept);
      ("finite-above-reject", spending_ctx ~range:finite_above (), Reject);
      ("finite-below-accept", spending_ctx ~range:finite_below (), Accept);
    ]

(* Upper-bound rows: no validity end (PosInf) is leg-false. *)
let test_upper _ =
  let uplc, uplc1 = compile_pair ~label:"lazy upper" upper_bare_src in
  run_matrix ~label:"upper-bare" uplc uplc1
    [
      ( "posinf-reject",
        spending_ctx ~range:posinf_upper_interval ~signatories:[ ben28 ] (),
        Reject );
      ( "neginf-degenerate-reject",
        spending_ctx ~range:neginf_upper_interval (),
        Reject );
      ("finite-below-accept", spending_ctx ~range:upper_eff_below (), Accept);
      ("finite-at-reject", spending_ctx ~range:upper_eff_at (), Reject);
    ];
  let uplc_or, uplc_or1 = compile_pair ~label:"lazy upper or" upper_or_src in
  run_matrix ~label:"upper-or" uplc_or uplc_or1
    [
      ( "posinf+signer-accept",
        spending_ctx ~range:posinf_upper_interval ~signatories:[ ben28 ] (),
        Accept );
      ( "posinf+nosigner-reject",
        spending_ctx ~range:posinf_upper_interval (),
        Reject );
    ];
  let uplc_not, uplc_not1 = compile_pair ~label:"lazy upper not" upper_not_src in
  run_matrix ~label:"upper-not" uplc_not uplc_not1
    [
      ("posinf-accept", spending_ctx ~range:posinf_upper_interval (), Accept);
      ( "neginf-degenerate-reject",
        spending_ctx ~range:neginf_upper_interval (),
        Reject );
      ("finite-below-reject", spending_ctx ~range:upper_eff_below (), Reject);
    ];
  let uplc_aob, uplc_aob1 =
    compile_pair ~label:"lazy upper aob-not" upper_aob_not_src
  in
  run_matrix ~label:"upper-aob-not" uplc_aob uplc_aob1
    [
      ("posinf-accept", spending_ctx ~range:posinf_upper_interval (), Accept);
      ("finite-above-accept", spending_ctx ~range:upper_eff_above (), Accept);
    ]

(* Datum-field rows: the untaken branch's field decodes never run. *)
let test_datum_lazy _ =
  let uplc, uplc1 = compile_pair ~label:"lazy datum" datum_src in
  let mistyped =
    just (U.Constr (Z.zero, [ U.B (Bytes.of_string ben28); U.B (Bytes.of_string "oops") ]))
  in
  let short_owner =
    just (U.Constr (Z.zero, [ U.B (Bytes.of_string "ben"); U.I Z.zero ]))
  in
  let correct =
    just (U.Constr (Z.zero, [ U.B (Bytes.of_string ben28); U.I (Z.of_int 1000) ]))
  in
  run_matrix ~label:"datum-lazy" uplc uplc1
    [
      ( "mistyped-deadline+signer-accept",
        spending_ctx ~signatories:[ ben28 ] () |> set_spent_datum mistyped,
        Accept );
      ( "short-owner+signer-accept",
        spending_ctx ~signatories:[ ben28 ] () |> set_spent_datum short_owner,
        Accept );
      ( "correct+neginf+signer-accept",
        spending_ctx ~range:neginf_interval ~signatories:[ ben28 ] ()
        |> set_spent_datum correct,
        Accept );
    ]

(* Lane 88 r34 (B1): a malformed deadline operand rejects even where the
   bound is absent (NegInf lower, the leg-false path). *)
let test_b10_neginf_operand _ =
  let uplc, uplc1 = compile_pair ~label:"lazy b10" b10_src in
  let mistyped =
    just (U.Constr (Z.zero, [ U.B (Bytes.of_string ben28); U.B (Bytes.of_string "oops") ]))
  in
  let correct =
    just (U.Constr (Z.zero, [ U.B (Bytes.of_string ben28); U.I (Z.of_int 1000) ]))
  in
  run_matrix ~label:"b10-neginf-operand" uplc uplc1
    [
      ( "mistyped+neginf-reject",
        spending_ctx ~range:neginf_interval () |> set_spent_datum mistyped,
        Reject );
      ( "mistyped+neginf+signer-reject",
        spending_ctx ~range:neginf_interval ~signatories:[ ben28 ] ()
        |> set_spent_datum mistyped,
        Reject );
      ( "mistyped+finite+signer-reject",
        spending_ctx ~range:finite_above ~signatories:[ ben28 ] ()
        |> set_spent_datum mistyped,
        Reject );
      ( "correct+neginf+signer-accept",
        spending_ctx ~range:neginf_interval ~signatories:[ ben28 ] ()
        |> set_spent_datum correct,
        Accept );
      ( "correct+finite-below-accept",
        spending_ctx ~range:finite_below () |> set_spent_datum correct,
        Accept );
      ( "correct+finite-above-reject",
        spending_ctx ~range:finite_above () |> set_spent_datum correct,
        Reject );
    ]

(* Lane 88 r34 (B1): a non-integer redeemer payload read by a validity leg
   rejects even where the bound is absent (NegInf lower, leg-false). *)
let test_c06_neginf_operand _ =
  let uplc, uplc1 = compile_pair ~label:"lazy c06" c06_src in
  let bad_t = U.Constr (Z.zero, [ U.B (Bytes.of_string ben28) ]) in
  let good_t = U.Constr (Z.zero, [ U.I (Z.of_int 1000) ]) in
  let arm1 = U.Constr (Z.one, []) in
  run_matrix ~label:"c06-neginf-operand" uplc uplc1
    [
      ( "bad-payload+neginf-reject",
        spending_ctx ~range:neginf_interval ~redeemer:bad_t (),
        Reject );
      ( "bad-payload+neginf+signer-reject",
        spending_ctx ~range:neginf_interval ~redeemer:bad_t
          ~signatories:[ ben28 ] (),
        Reject );
      ( "good-payload+neginf-accept",
        spending_ctx ~range:neginf_interval ~redeemer:good_t (),
        Accept );
      ( "arm1+signer-accept",
        spending_ctx ~range:neginf_interval ~redeemer:arm1
          ~signatories:[ ben28 ] (),
        Accept );
      ( "arm1+nosigner-reject",
        spending_ctx ~range:neginf_interval ~redeemer:arm1 (),
        Reject );
      ( "empty-payload-reject",
        spending_ctx ~range:neginf_interval ~redeemer:(U.Constr (Z.zero, [])) (),
        Reject );
    ]

let test_c07_neginf_operand _ =
  let uplc, uplc1 = compile_pair ~label:"lazy c07" c07_src in
  let bad_t = U.Constr (Z.zero, [ U.B (Bytes.of_string ben28) ]) in
  let good_t = U.Constr (Z.zero, [ U.I (Z.of_int 1000) ]) in
  let arm1 = U.Constr (Z.one, []) in
  run_matrix ~label:"c07-neginf-operand" uplc uplc1
    [
      ( "bad-payload+neginf+signer-reject",
        spending_ctx ~range:neginf_interval ~redeemer:bad_t
          ~signatories:[ ben28 ] (),
        Reject );
      ( "bad-payload+neginf-reject",
        spending_ctx ~range:neginf_interval ~redeemer:bad_t (),
        Reject );
      ( "good-payload+neginf+signer-accept",
        spending_ctx ~range:neginf_interval ~redeemer:good_t
          ~signatories:[ ben28 ] (),
        Accept );
      ( "good-payload+neginf-reject",
        spending_ctx ~range:neginf_interval ~redeemer:good_t (),
        Reject );
      ( "arm1+signer-accept",
        spending_ctx ~range:neginf_interval ~redeemer:arm1
          ~signatories:[ ben28 ] (),
        Accept );
    ]

(* Redeemer-view rows: the untaken tag read never runs the unConstr. *)
let test_redeemer_lazy _ =
  let uplc, uplc1 = compile_pair ~label:"lazy redeemer" redeemer_src in
  run_matrix ~label:"redeemer-lazy" uplc uplc1
    [
      ( "bytes-redeemer+signer-accept",
        spending_ctx ~signatories:[ ben28 ]
          ~redeemer:(U.B (Bytes.of_string "secret")) (),
        Accept );
      ( "tag7+nosigner-accept",
        spending_ctx ~redeemer:(U.Constr (Z.of_int 7, [])) (),
        Accept );
      ( "tag3+nosigner-reject",
        spending_ctx ~redeemer:(U.Constr (Z.of_int 3, [])) (),
        Reject );
    ]

let suite =
  "ep_lazy_reads"
  >::: [
        "lower" >:: test_lower;
        "upper" >:: test_upper;
        "datum_lazy" >:: test_datum_lazy;
        "redeemer_lazy" >:: test_redeemer_lazy;
        "b10_neginf_operand" >:: test_b10_neginf_operand;
        "c06_neginf_operand" >:: test_c06_neginf_operand;
        "c07_neginf_operand" >:: test_c07_neginf_operand;
      ]

let _ = run_test_tt_main suite
