(** Cost-exp run 4 a4g-validity-one-compare regression: the validity-range
    check shared by AdaBasic, CardaLog, Karda and PasCard emits one deadline
    compare whose bound the closure flag chooses, instead of one compare per
    closure branch. Exercised through the real AdaBasic compiler (lower
    non-strict/strict via the shared fragment, upper non-strict/strict via
    the AdaBasic end route) with pluc verdicts: closed and open finite
    bounds, deadline equal to the bound, infinities, and a non-0/1 closure
    tag — all reject exactly as before. The one-compare shape assertions
    fail at baseline r8 (two compares). *)

open OUnit2

module Surface = Cabol_adabasic.Adabasic.Surface
module Arts = Cabol_backend.Backend_artifacts
module Pluc = Cabol_backend.Pluc_process
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let count_occurrences ~needle text =
  let n = String.length needle in
  if n = 0 then 0
  else
    let count = ref 0 in
    let limit = String.length text - n in
    let i = ref 0 in
    while !i <= limit do
      if String.sub text !i n = needle then (incr count; i := !i + n)
      else incr i
    done;
    !count

let must_compile ~label source =
  let out = Surface.parse_and_compile source in
  match out.Cabol_backend.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": compile failed: "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string out.Cabol_backend.Compile.diagnostics))

let wrap_validator body =
  "CONTRACT ValidityProbe\n"
  ^ "TARGET Cardano.PlutusV3\n"
  ^ "VALIDATOR Check SPENDING\n"
  ^ body
  ^ "ACCEPT\n"
  ^ "END VALIDATOR\n"
  ^ "END CONTRACT\n"

let lower_nonstrict_src =
  wrap_validator "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(100)\n"

(* Strict lower is not expressible with a literal deadline (the residual
   needs a visible binding, ABAS-E2401), so it goes through the CONTEXT
   route with a datum-bound deadline, like the FC06 htlc port. *)
let lower_strict_src =
  "CONTRACT ValidityProbe\n"
  ^ "TARGET Cardano.PlutusV3\n"
  ^ "TYPE D AS RECORD\n"
  ^ "  deadline AS PosixTime\n"
  ^ "END TYPE\n"
  ^ "VALIDATOR Check SPENDING\n"
  ^ "CONTEXT Ctx AS SCRIPTCONTEXT\n"
  ^ "WITH Ctx.SCRIPT AS SPENDING\n"
  ^ "  WITH DATUM AS D\n"
  ^ "    REQUIRE TRANSACTION_VALIDITY_STARTS_AFTER(deadline)\n"
  ^ "    ACCEPT\n"
  ^ "  END WITH\n"
  ^ "END WITH\n"
  ^ "END VALIDATOR\n"
  ^ "END CONTRACT\n"

(* The upper fence only lowers through the CONTEXT route with a datum-bound
   Close (the T-A validity-end residual). *)
let upper_datum nonstrict =
  "CONTRACT ValidityProbe\n"
  ^ "TARGET Cardano.PlutusV3\n"
  ^ "TYPE VEDatum AS RECORD\n"
  ^ "  Owner AS PaymentKeyHash\n"
  ^ "  Close AS PosixTime\n"
  ^ "END TYPE\n"
  ^ "VALIDATOR Check SPENDING\n"
  ^ "CONTEXT Ctx AS SCRIPTCONTEXT\n"
  ^ "WITH Ctx.SCRIPT AS SPENDING\n"
  ^ "  WITH DATUM AS VEDatum\n"
  ^ "    REQUIRE Ctx.ValidityEnd "
  ^ (if nonstrict then "<= Close\n" else "< Close\n")
  ^ "    ACCEPT\n"
  ^ "  END WITH\n"
  ^ "END WITH\n"
  ^ "END VALIDATOR\n"
  ^ "END CONTRACT\n"

let upper_nonstrict_src = upper_datum true

let upper_strict_src = upper_datum false

let z n = Z.of_int n
let i n = U.I (z n)
let constr tag fields = U.Constr (z tag, fields)
let finite t = constr 1 [ i t ]
let neg_inf = constr 0 []
let pos_inf = constr 2 []
let opened = constr 0 []
let closed = constr 1 []
let bound extended closure = constr 0 [ extended; closure ]
let interval lower upper = constr 0 [ lower; upper ]

let base_ctx =
  Fixture.to_script_context_data
    ~input_refs:[ ("probe", 0) ]
    (Fixture.Spending
       {
         tx_id = "probe";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "";
       })

let with_validity_range range =
  match base_ctx with
  | U.Constr (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; info ])
    ->
      let fields =
        List.mapi (fun index field -> if index = 7 then range else field) fields
      in
      U.Constr (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; info ])
  | _ -> assert_failure "script context shape"

let lower_range lower_bound =
  with_validity_range (interval lower_bound (bound (finite 9_000_000) closed))

let upper_range upper_bound =
  with_validity_range (interval (bound neg_inf opened) upper_bound)

let b s = U.B (Bytes.of_string s)
let owner = String.make 28 'O'
let tx_id = String.make 32 't'

(* VEDatum record: Constr 0 [pkh bytes; I close]. *)
let ve_datum ~close = constr 0 [ b owner; i close ]

(* Single-field deadline datum: Constr 0 [I deadline]. *)
let deadline_datum ~deadline = constr 0 [ i deadline ]

(* Patch ScriptInfo's Just-datum, mirroring test_ta_validity_end. *)
let with_datum d ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      let script_info =
        constr P.ScriptInfo.spending_tag
          [ constr 0 [ b tx_id; i 0 ]; constr 0 [ d ] ]
      in
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let pluc_require _ =
  match Sys.getenv_opt "CABOL_REQUIRE_PLUC" with
  | Some ("1" | "true" | "yes") -> ()
  | _ -> skip_if true "CABOL_REQUIRE_PLUC is not set"

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"validity_one_compare_" (fun input _output ->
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
            | Error failure ->
                Error (Pluc.contained_failure_message failure)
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
    (result.Pluc.status = Pluc.Exited 0 && includes output "(con unit ())")

let assert_pluc_reject ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && includes output "Encountered error term"
    && not (includes output "Type mismatch:"))

(* One validity compare for the bound. The lower route keeps the unchanged
   range-arity guard (lessThanInteger against 2), so lower non-strict is
   (lte 1, lt 1) and lower strict is (lte 0, lt 2); the upper end route has
   no arity guard, so upper non-strict is (lte 1, lt 0) and upper strict is
   (lte 0, lt 1). Non-strict uses lessThanEqualsInteger for the bound,
   strict uses lessThanInteger. At baseline r8 the validity check emits two
   bound compares, so the bound count is doubled there. *)
let assert_compare_shape ~label uplc ~lte ~lt =
  assert_equal
    ~msg:("validity lessThanEqualsInteger count " ^ label)
    ~printer:string_of_int lte
    (count_occurrences ~needle:"lessThanEqualsInteger" uplc);
  assert_equal
    ~msg:("lessThanInteger count " ^ label)
    ~printer:string_of_int lt
    (count_occurrences ~needle:"lessThanInteger" uplc)

let test_lower_nonstrict _ =
  pluc_require ();
  let uplc = (must_compile ~label:"lower non-strict" lower_nonstrict_src).Arts.uplc_text in
  assert_compare_shape ~label:"lower non-strict" uplc ~lte:1 ~lt:1;
  assert_pluc_accept ~label:"closed lower 100, deadline 100" uplc
    (lower_range (bound (finite 100) closed));
  assert_pluc_accept ~label:"open lower 100, deadline 100" uplc
    (lower_range (bound (finite 100) opened));
  assert_pluc_accept ~label:"open lower 99, deadline 100" uplc
    (lower_range (bound (finite 99) opened));
  assert_pluc_reject ~label:"closed lower 99, deadline 100" uplc
    (lower_range (bound (finite 99) closed));
  assert_pluc_reject ~label:"neginf lower" uplc
    (lower_range (bound neg_inf closed));
  assert_pluc_reject ~label:"posinf lower" uplc
    (lower_range (bound pos_inf closed));
  assert_pluc_reject ~label:"closure tag 2" uplc
    (lower_range (bound (finite 100) (constr 2 [])))

let test_lower_strict _ =
  pluc_require ();
  let uplc = (must_compile ~label:"lower strict" lower_strict_src).Arts.uplc_text in
  assert_compare_shape ~label:"lower strict" uplc ~lte:0 ~lt:2;
  let with_deadline range = with_datum (deadline_datum ~deadline:100) range in
  assert_pluc_accept ~label:"closed lower 101, deadline 100" uplc
    (with_deadline (lower_range (bound (finite 101) closed)));
  assert_pluc_accept ~label:"open lower 100, deadline 100" uplc
    (with_deadline (lower_range (bound (finite 100) opened)));
  assert_pluc_reject ~label:"closed lower 100, deadline 100" uplc
    (with_deadline (lower_range (bound (finite 100) closed)));
  assert_pluc_reject ~label:"open lower 99, deadline 100" uplc
    (with_deadline (lower_range (bound (finite 99) opened)));
  assert_pluc_reject ~label:"neginf lower" uplc
    (with_deadline (lower_range (bound neg_inf closed)));
  assert_pluc_reject ~label:"posinf lower" uplc
    (with_deadline (lower_range (bound pos_inf closed)));
  assert_pluc_reject ~label:"closure tag 2" uplc
    (with_deadline (lower_range (bound (finite 100) (constr 2 []))))

let test_upper_nonstrict _ =
  pluc_require ();
  let uplc = (must_compile ~label:"upper non-strict" upper_nonstrict_src).Arts.uplc_text in
  assert_compare_shape ~label:"upper non-strict" uplc ~lte:1 ~lt:0;
  let with_close range = with_datum (ve_datum ~close:9000) range in
  assert_pluc_accept ~label:"closed upper 9000, bound 9000" uplc
    (with_close (upper_range (bound (finite 9000) closed)));
  assert_pluc_accept ~label:"open upper 9000, bound 9000" uplc
    (with_close (upper_range (bound (finite 9000) opened)));
  assert_pluc_accept ~label:"open upper 9001, bound 9000" uplc
    (with_close (upper_range (bound (finite 9001) opened)));
  assert_pluc_reject ~label:"closed upper 9001, bound 9000" uplc
    (with_close (upper_range (bound (finite 9001) closed)));
  assert_pluc_reject ~label:"neginf upper" uplc
    (with_close (upper_range (bound neg_inf closed)));
  assert_pluc_reject ~label:"posinf upper" uplc
    (with_close (upper_range (bound pos_inf closed)));
  assert_pluc_reject ~label:"closure tag 2" uplc
    (with_close (upper_range (bound (finite 9000) (constr 2 []))))

let test_upper_strict _ =
  pluc_require ();
  let uplc = (must_compile ~label:"upper strict" upper_strict_src).Arts.uplc_text in
  assert_compare_shape ~label:"upper strict" uplc ~lte:0 ~lt:1;
  let with_close range = with_datum (ve_datum ~close:9000) range in
  assert_pluc_accept ~label:"closed upper 8999, bound 9000" uplc
    (with_close (upper_range (bound (finite 8999) closed)));
  assert_pluc_reject ~label:"closed upper 9000, bound 9000" uplc
    (with_close (upper_range (bound (finite 9000) closed)));
  assert_pluc_accept ~label:"open upper 9000, bound 9000" uplc
    (with_close (upper_range (bound (finite 9000) opened)));
  assert_pluc_reject ~label:"open upper 9001, bound 9000" uplc
    (with_close (upper_range (bound (finite 9001) opened)));
  assert_pluc_reject ~label:"neginf upper" uplc
    (with_close (upper_range (bound neg_inf closed)));
  assert_pluc_reject ~label:"posinf upper" uplc
    (with_close (upper_range (bound pos_inf closed)));
  assert_pluc_reject ~label:"closure tag 2" uplc
    (with_close (upper_range (bound (finite 9000) (constr 2 []))))

let suite =
  "validity-one-compare"
  >::: [
         "lower non-strict range" >:: test_lower_nonstrict;
         "lower strict range" >:: test_lower_strict;
         "upper non-strict range" >:: test_upper_nonstrict;
         "upper strict range" >:: test_upper_strict;
       ]

let () = run_test_tt_main suite
