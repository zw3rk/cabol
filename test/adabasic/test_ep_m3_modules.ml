(* EP-ADABASIC M3: modules as files.

   - The locked fixture takes VestingDatum from the shipped file and keeps
     its verdicts (shape, tag, arity and field order proved behaviorally;
     the M2 matrix re-runs against file resolution unchanged).
   - A datum module in a temporary directory that Family_datums does not
     hold works end to end; a wrong constructor index and a wrong arity
     reject.
   - CU-146 (SELECT CASE REDEEMER, no binds) compiles against a module
     written in a temporary directory, evaluated once per arm.
   - A sibling module beats the embedded library (order proved by a
     shadowed VestingDatumV1 with a different arity).
   - A USES name that resolves nowhere is a located check error.
   - A MODULE file carrying a VALIDATOR is refused at the line. *)

open OUnit2

module Ctx = Ep_purpose_context
module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Compile = Cabol_backend.Compile
module Check = Cabol_adabasic.Basic_check
module Syntax = Cabol_adabasic.Syntax
module U = Cabol_uplc.Uplc_ast
module Pv3 = Cabol_common.Plutus_v3
module Datums = Family_datums

let project_root =
  let rec search directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then
        failwith "ep m3 test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let fixture_path =
  Filename.concat project_root "test/family/locked_fc01/family_vesting_claim.abas"

let cu146_path =
  Filename.concat project_root
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.abas"

let read_file path = In_channel.with_open_text path In_channel.input_all

let make_temp_dir label =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "ep_m3_%s_%d" label (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

let write_file dir name content =
  let path = Filename.concat dir name in
  Out_channel.with_open_text path (fun out -> Out_channel.output_string out content);
  path

(* ------------------------------------------------------------------ *)
(* The shipped VestingDatumV1, proved behaviorally                      *)

let vesting_datum ~beneficiary ~deadline =
  U.Constr
    (Z.zero, [ U.B (Bytes.of_string beneficiary); U.I (Z.of_int deadline) ])

let base_ctx () =
  let beneficiary = String.make 28 'b' in
  let deadline = 1_000 in
  let ctx =
    Ctx.spending_data ~signatories:[ beneficiary ]
      ~outputs:[ (beneficiary, 40) ] ()
  in
  let with_signatories pkhs = function
    | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
        match txinfo with
        | U.Constr (tx_tag, fields) ->
            let signatories =
              U.DataList (List.map (fun pkh -> U.B (Bytes.of_string pkh)) pkhs)
            in
            let fields =
              List.mapi
                (fun i field ->
                  if i = Pv3.TxInfo.signatories then signatories else field)
                fields
            in
            U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; script_info ])
        | _ -> assert_failure "expected TxInfo Constr")
    | _ -> assert_failure "expected ScriptContext Constr"
  in
  let bound extended is_closed =
    U.Constr
      (Z.of_int Pv3.Interval.Bound.constr_tag,
       [ extended;
         U.Constr (Z.of_int (if is_closed then 1 else 0), []) ])
  in
  let finite t =
    U.Constr (Z.of_int Pv3.Interval.Extended.finite_tag, [ U.I (Z.of_int t) ])
  in
  let with_valid_range range = function
    | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
        match txinfo with
        | U.Constr (tx_tag, fields) ->
            let fields =
              List.mapi
                (fun i field ->
                  if i = Pv3.TxInfo.valid_range then range else field)
                fields
            in
            U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; script_info ])
        | _ -> assert_failure "expected TxInfo Constr")
    | _ -> assert_failure "expected ScriptContext Constr"
  in
  let with_maybe_datum maybe = function
    | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
        match script_info with
        | U.Constr (si_tag, [ outref; _ ]) ->
            let script_info = U.Constr (si_tag, [ outref; maybe ]) in
            U.Constr (tag, [ txinfo; redeemer; script_info ])
        | _ -> assert_failure "expected Spending ScriptInfo Constr")
    | _ -> assert_failure "expected ScriptContext Constr"
  in
  let interval lower upper =
    U.Constr (Z.of_int Pv3.Interval.constr_tag, [ lower; upper ])
  in
  let huge = bound (finite 9_999_999_999) true in
  ( beneficiary, deadline, ctx, with_signatories, with_valid_range,
    with_maybe_datum, interval, bound, finite, huge )

let just datum = U.Constr (Z.of_int Pv3.Maybe.just_tag, [ datum ])

let test_fixture_keeps_verdicts _ =
  let source = read_file fixture_path in
  let arts =
    Ctx.compile_ok "M3 fixture" ~filename:"family_vesting_claim.abas" source
  in
  let beneficiary, deadline, ctx, with_signatories, with_valid_range,
      with_maybe_datum, interval, bound, finite, huge =
    base_ctx ()
  in
  let good =
    ctx
    |> with_signatories [ beneficiary ]
    |> with_valid_range
         (interval (bound (finite deadline) true) huge)
    |> with_maybe_datum
         (just (vesting_datum ~beneficiary ~deadline))
  in
  Ctx.accept arts "M3 fixture accepts signed+after" good;
  Ctx.reject arts "M3 fixture rejects unsigned"
    (with_signatories [] good);
  Ctx.reject arts "M3 fixture rejects wrong constructor index"
    (with_maybe_datum
       (just
          (U.Constr
             (Z.one,
              [ U.B (Bytes.of_string beneficiary); U.I (Z.of_int deadline) ])))
       good);
  (* Field order is positional: a swapped datum rejects. *)
  Ctx.reject arts "M3 fixture rejects swapped fields"
    (with_maybe_datum
       (just
          (U.Constr
             (Z.zero,
              [ U.I (Z.of_int deadline); U.B (Bytes.of_string beneficiary) ])))
       good)

let test_vesting_field_types _ =
  (* beneficiary is PaymentKeyHash (the IN leg checks) and deadline is
     PosixTime (the fence checks): two probes with the roles swapped
     fail check, pinning both types behaviorally. *)
  let in_deadline =
    String.concat "\n"
      [ "CONTRACT T"; "TARGET PlutusV3"; "USES VestingDatumV1";
        "VALIDATOR V"; "    SPENDING CONTEXT Ctx";
        "    DIM D AS VestingDatum = Ctx.Datum";
        "    REQUIRE D.deadline IN Ctx.Signers"; "    ACCEPT";
        "END VALIDATOR"; "END CONTRACT" ]
  in
  (match Check.check_source ~filename:"m3.abas" in_deadline with
  | Ok _ -> assert_failure "deadline IN signers unexpectedly checked"
  | Error _ -> ());
  let compare_beneficiary =
    String.concat "\n"
      [ "CONTRACT T"; "TARGET PlutusV3"; "USES VestingDatumV1";
        "VALIDATOR V"; "    SPENDING CONTEXT Ctx";
        "    DIM D AS VestingDatum = Ctx.Datum";
        "    REQUIRE D.beneficiary > 3"; "    ACCEPT";
        "END VALIDATOR"; "END CONTRACT" ]
  in
  (match Check.check_source ~filename:"m3.abas" compare_beneficiary with
  | Ok _ -> assert_failure "beneficiary > 3 unexpectedly checked"
  | Error _ -> ())

(* ------------------------------------------------------------------ *)
(* A datum module Family_datums does not hold                           *)

let counter_module =
  String.concat "\n"
    [ "MODULE Counter"; "TYPE CountDatum AS RECORD";
      "  owner AS PaymentKeyHash"; "  threshold AS PosixTime"; "END TYPE";
      "END MODULE"; "" ]

let counter_use =
  String.concat "\n"
    [ "CONTRACT C"; "TARGET PlutusV3"; "USES Counter"; "VALIDATOR V";
      "    SPENDING CONTEXT Ctx"; "    DIM D AS CountDatum = Ctx.Datum";
      "    REQUIRE D.owner IN Ctx.Signers";
      "    REQUIRE Ctx.ValidityStart >= D.threshold"; "    ACCEPT";
      "END VALIDATOR"; "END CONTRACT"; "" ]

let test_tempdir_datum_module _ =
  assert_equal ~msg:"Counter is not mined" None
    (Datums.find "Counter")
    ~printer:(fun _ -> "some");
  let dir = make_temp_dir "counter" in
  ignore (write_file dir "Counter.abas" counter_module);
  let use_path = write_file dir "use.abas" counter_use in
  let arts = Ctx.compile_ok "tempdir Counter" ~filename:use_path counter_use in
  let beneficiary, deadline, ctx, with_signatories, with_valid_range,
      with_maybe_datum, interval, bound, finite, huge =
    base_ctx ()
  in
  let good =
    ctx
    |> with_signatories [ beneficiary ]
    |> with_valid_range (interval (bound (finite deadline) true) huge)
    |> with_maybe_datum
         (just (vesting_datum ~beneficiary ~deadline))
  in
  Ctx.accept arts "tempdir module accepts" good;
  Ctx.reject arts "tempdir module rejects unsigned"
    (with_signatories [] good);
  Ctx.reject arts "tempdir module rejects wrong constructor index"
    (with_maybe_datum
       (just
          (U.Constr
             (Z.one,
              [ U.B (Bytes.of_string beneficiary); U.I (Z.of_int deadline) ])))
       good);
  Ctx.reject arts "tempdir module rejects wrong arity"
    (with_maybe_datum
       (just
          (U.Constr (Z.zero, [ U.B (Bytes.of_string beneficiary) ])))
       good)

(* ------------------------------------------------------------------ *)
(* CU-146 against a module in a temporary directory                     *)

let pingpong_module =
  String.concat "\n"
    [ "MODULE PingPong"; "TYPE Ping AS CONSTR 0 ()";
      "TYPE Pong AS CONSTR 1 ()"; "TYPE Stop AS CONSTR 2 ()"; "END MODULE";
      "" ]

let with_uses source name =
  let lines = String.split_on_char '\n' source in
  let rec insert = function
    | [] -> assert_failure "no TARGET line for USES"
    | line :: rest
      when String.trim line = "TARGET PlutusV3"
           || String.trim line = "TARGET Cardano.PlutusV3" ->
        line :: Printf.sprintf "USES %s" name :: rest
    | line :: rest -> line :: insert rest
  in
  String.concat "\n" (insert lines)

(* W1 (lane 50 r2) re-spelled CU-146 with in-file Ping/Pong/Stop CONSTR
   declarations so the unit compiles standalone; the module-resolution
   path below needs the labels to come from the module (an in-file
   declaration plus the module one is E2213), so strip exactly those
   three in-file lines before adding USES. Arm behavior follows the
   unit's r4 A1 posture (all arms reject); only the resolution path
   is pinned here. *)
let strip_infile_pingpong_types source =
  let is_infile = function
    | "TYPE Ping AS CONSTR 0 ()" | "TYPE Pong AS CONSTR 1 ()"
    | "TYPE Stop AS CONSTR 2 ()" ->
        true
    | _ -> false
  in
  String.split_on_char '\n' source
  |> List.filter (fun line -> not (is_infile (String.trim line)))
  |> String.concat "\n"

let test_cu146_with_module _ =
  assert_equal ~msg:"PingPong is not mined" None
    (Datums.find "PingPong")
    ~printer:(fun _ -> "some");
  let dir = make_temp_dir "pingpong" in
  ignore (write_file dir "PingPong.abas" pingpong_module);
  let source =
    with_uses
      (strip_infile_pingpong_types (read_file cu146_path))
      "PingPong"
  in
  let use_path = write_file dir "cu146.abas" source in
  let arts = Ctx.compile_ok "CU-146 with module" ~filename:use_path source in
  let _, _, ctx, _, _, _, _, _, _, _ = base_ctx () in
  let with_redeemer redeemer = function
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr (tag, [ txinfo; redeemer; script_info ])
    | _ -> assert_failure "expected ScriptContext Constr"
  in
  let constr tag = U.Constr (Z.of_int tag, []) in
  Ctx.reject arts "CU-146 Ping arm rejects" (with_redeemer (constr 0) ctx);
  Ctx.reject arts "CU-146 Pong arm rejects" (with_redeemer (constr 1) ctx);
  (* Lane 50 (r4 A1): the Stop arm fails closed -- the source reaches
     its step table only through its typed datum decode (PingPong.hs),
     which no USES/DIM spells, so a bare tag-2 accept would authorize
     malformed-datum spends the source rejects. Module resolution
     (the subject of this test) is unchanged: labels still resolve
     from the module and the unit still compiles. *)
  Ctx.reject arts "CU-146 Stop arm rejects (r4 A1 fail-closed)"
    (with_redeemer (constr 2) ctx);
  Ctx.reject arts "CU-146 unknown tag hits ELSE"
    (with_redeemer (constr 9) ctx)

(* ------------------------------------------------------------------ *)
(* CU-136 Collect restoration (lane 50 r5 N1)                           *)

let cu136_path =
  Filename.concat project_root
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.abas"

let campaign_datum ~contributor ~deadline ~collection_deadline ~owner =
  U.Constr
    ( Z.zero,
      [
        U.B (Bytes.of_string contributor);
        U.I (Z.of_int deadline);
        U.I (Z.of_int collection_deadline);
        U.B (Bytes.of_string owner);
      ] )

let test_cu136_collect_restored _ =
  let source = read_file cu136_path in
  let arts = Ctx.compile_ok "CU-136 restored" ~filename:cu136_path source in
  let _, _, ctx, with_signatories, with_valid_range, with_maybe_datum,
      interval, bound, finite, huge =
    base_ctx ()
  in
  let contributor = String.make 28 'c' in
  let owner = String.make 28 'o' in
  let datum =
    just
      (campaign_datum ~contributor ~deadline:500 ~collection_deadline:1000
         ~owner)
  in
  let with_redeemer redeemer = function
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr (tag, [ txinfo; redeemer; script_info ])
    | _ -> assert_failure "expected ScriptContext Constr"
  in
  let constr tag = U.Constr (Z.of_int tag, []) in
  let collect range signers =
    ctx
    |> with_signatories signers |> with_valid_range range
    |> with_maybe_datum datum
    |> with_redeemer (constr 0)
  in
  (* Lane 50 (r5 N1) vectors: the restored Collect arm accepts the
     closed [500,999] and half-open [500,1000) windows under the
     owner signature and rejects the early lower bound, the closed
     upper bound at the collection deadline, and the missing
     signature. *)
  Ctx.accept arts "CU-136 Collect accepts closed [500,999]"
    (collect
       (interval (bound (finite 500) true) (bound (finite 999) true))
       [ owner ]);
  Ctx.accept arts "CU-136 Collect accepts half-open [500,1000)"
    (collect
       (interval (bound (finite 500) true) (bound (finite 1000) false))
       [ owner ]);
  Ctx.reject arts "CU-136 Collect rejects early lower 499"
    (collect
       (interval (bound (finite 499) true) (bound (finite 999) true))
       [ owner ]);
  Ctx.reject arts "CU-136 Collect rejects closed upper 1000"
    (collect
       (interval (bound (finite 500) true) (bound (finite 1000) true))
       [ owner ]);
  Ctx.reject arts "CU-136 Collect rejects missing signature"
    (collect
       (interval (bound (finite 500) true) (bound (finite 999) true))
       []);
  (* Control: the Refund arm keeps its established behavior. *)
  Ctx.accept arts "CU-136 Refund still accepts contributor past deadline"
    (ctx
    |> with_signatories [ contributor ]
    |> with_valid_range (interval (bound (finite 1000) true) huge)
    |> with_maybe_datum datum |> with_redeemer (constr 1))

(* ------------------------------------------------------------------ *)
(* Resolution order and located errors                                  *)

let shadow_vesting =
  String.concat "\n"
    [ "MODULE VestingDatumV1"; "TYPE VestingDatum AS RECORD";
      "  beneficiary AS PaymentKeyHash"; "  deadline AS PosixTime";
      "  extra AS Integer"; "END TYPE"; "END MODULE"; "" ]

let test_sibling_beats_embedded _ =
  (* The shadow has one more field: the M2-good two-field datum now
     rejects on arity, proving the sibling file won over the embedded
     library (and the mined set). *)
  let dir = make_temp_dir "shadow" in
  ignore (write_file dir "VestingDatumV1.abas" shadow_vesting);
  let source = read_file fixture_path in
  let use_path = write_file dir "shadow_use.abas" source in
  let arts =
    Ctx.compile_ok "shadowed fixture" ~filename:use_path source
  in
  let beneficiary, deadline, ctx, with_signatories, with_valid_range,
      with_maybe_datum, interval, bound, finite, huge =
    base_ctx ()
  in
  let good =
    ctx
    |> with_signatories [ beneficiary ]
    |> with_valid_range (interval (bound (finite deadline) true) huge)
    |> with_maybe_datum
         (just (vesting_datum ~beneficiary ~deadline))
  in
  Ctx.reject arts "shadowed VestingDatum rejects two-field datum" good;
  (* Control: the same source with no sibling keeps M2's accept. *)
  let plain = make_temp_dir "plain" in
  let plain_path = write_file plain "plain_use.abas" source in
  let arts2 = Ctx.compile_ok "plain fixture" ~filename:plain_path source in
  Ctx.accept arts2 "unshadowed VestingDatum accepts" good

let test_uses_nowhere_located _ =
  assert_equal ~msg:"NoSuchModuleXYZ is not mined" None
    (Datums.find "NoSuchModuleXYZ")
    ~printer:(fun _ -> "some");
  let dir = make_temp_dir "nowhere" in
  let source =
    String.concat "\n"
      [ "CONTRACT T"; "TARGET PlutusV3"; "USES NoSuchModuleXYZ";
        "VALIDATOR V"; "    SPENDING CONTEXT Ctx"; "    ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let path = write_file dir "use.abas" source in
  (match Check.check_source ~filename:path source with
  | Ok _ -> assert_failure "dangling USES unexpectedly checked"
  | Error error ->
      assert_equal ~msg:"nowhere code" ~printer:(fun s -> s) "ABAS-E2285"
        error.Syntax.code;
      assert_equal ~msg:"nowhere line" ~printer:string_of_int 3
        error.Syntax.span.start.line);
  let out = Canonical.compile_source ~filename:path source in
  assert_bool "dangling USES does not compile"
    (Option.is_none out.Compile.artifacts)

let bad_module =
  String.concat "\n"
    [ "MODULE Bad"; "TYPE T AS RECORD"; "  f AS Integer"; "END TYPE";
      "VALIDATOR V SPENDING"; "ACCEPT"; "END VALIDATOR"; "END MODULE"; "" ]

let bad_use =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "USES Bad"; "VALIDATOR V";
      "    SPENDING CONTEXT Ctx"; "    ACCEPT"; "END VALIDATOR";
      "END CONTRACT"; "" ]

let test_module_rejects_validator _ =
  let dir = make_temp_dir "badmod" in
  ignore (write_file dir "Bad.abas" bad_module);
  let path = write_file dir "use.abas" bad_use in
  (match Check.check_source ~filename:path bad_use with
  | Ok _ -> assert_failure "VALIDATOR in module unexpectedly checked"
  | Error error ->
      assert_equal ~msg:"module validator line" ~printer:string_of_int 5
        error.Syntax.span.start.line)

(* ------------------------------------------------------------------ *)

let suite =
  "EP-ADABASIC M3 (modules as files)"
  >::: [
         "fixture keeps M2 verdicts" >:: test_fixture_keeps_verdicts;
         "vesting field types" >:: test_vesting_field_types;
         "tempdir datum module" >:: test_tempdir_datum_module;
         "CU-146 with module" >:: test_cu146_with_module;
         "CU-136 Collect restored" >:: test_cu136_collect_restored;
         "sibling beats embedded" >:: test_sibling_beats_embedded;
         "USES nowhere is located" >:: test_uses_nowhere_located;
         "MODULE rejects VALIDATOR" >:: test_module_rejects_validator;
       ]

let () = run_test_tt_main suite
