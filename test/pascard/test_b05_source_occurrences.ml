open OUnit2
module P = Cabol_pascard.Pascard
module L = Cabol_common.Optimization_level

let artifact outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some a -> a
  | None -> assert_failure (String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))
(* Lane 88 r22 pass-2: the canonical-route occurrence cells, the
   derived-map/explicit-override cells, and the source-free route cells
   pinned the retired internal route (V.compile_source source-map pins,
   V2_teaching/Script_record lowers) and were removed with it — exact
   ctx-use source positions have no locked spelling (GAP: the locked EP
   lowering threads no source occurrences). The product-route record
   tests below run on the locked surface. The Menhir script-record
   spelling (plutus v3 / params Context: ScriptContext of ... /
   redeemer _) is retired — the test_older_* cells pin its single located
   retirement diagnostic and no artifact. *)
let record_source = String.concat "\n" [
  "program RecordOccurrences;";
  "uses PlutusV3;";
  "plutus v3;";
  "params ctx: PlutusV3.ScriptContext;";
  "type";
  "  VestingDatum = record";
  "    beneficiary: PaymentKeyHash;";
  "    deadline: PosixTime;";
  "  end;";
  "var";
  "  Spend: PlutusV3.SpendingScript;";
  "  R: VestingDatum;";
  "begin";
  "  Spend :=";
  "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
  "  R :=";
  "    Spend.Datum as VestingDatum;";
  "  require(SignedBy(ctx.TxInfo, R.beneficiary));";
  "  require(StartsAtOrAfter(ctx.TxInfo.Validity, R.deadline));";
  "  accept";
  "end."; ""]

(* Retired Menhir script-record spelling of the record program. *)
let retired_record_source = String.concat "\n" [
  "program RecordOccurrences;";
  "plutus v3";
  "purpose spending";
  "type VestingDatum record beneficiary:PubKeyHash deadline:Integer";
  "params Context: ScriptContext of VestingDatum";
  "redeemer _";
  "begin";
  "  require Context.Tx.SignedBy(Context.Datum.beneficiary);";
  "    require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
  "  accept"; "end."; ""]

(* Retired narrowing spelling (with...as...do + let-bound predicates). *)
let retired_narrow_source = String.concat "\n" [
  "program NarrowOccurrences;"; "plutus v3";
  "type VestingDatum record beneficiary:PubKeyHash deadline:Integer";
  "params ctx: ScriptContext"; "begin";
  "  with ctx.script as Spending do"; "    with datum as VestingDatum do"; "    begin";
  "      let unused := ctx.tx.SignedBy(beneficiary);";
  "      let chosen := ctx.tx.SignedBy(beneficiary);";
  "      if not chosen then reject;";
  "      require ctx.tx.Validity.StartsAtOrAfter(deadline);";
  "      accept"; "    end"; "end."; ""]

(* Retired record spelling with a declared redeemer key. *)
let retired_redeemer_source selected = String.concat "\n" [
  "program RedeemerOccurrences;"; "plutus v3"; "purpose spending";
  "params Context: ScriptContext"; "redeemer key: bytes"; "begin";
  "  let first := Context.Tx.SignedBy(key);";
  "    let second := Context.Tx.SignedBy(key);";
  "  if not " ^ selected ^ " then reject;"; "  accept"; "end."; ""]

(* Lane 88 r22: [src] is an older-route program. It must refuse at the
   product route with exactly the single located retirement diagnostic
   and no artifact — at every optimization level. *)
let retired_code = "PASC-SURFACE-RETIRED"

let retired_message =
  "older PasCard surface is not supported; write the locked surface \
   instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry \
   casts - see examples/pascard/README.md for the supported shape"

let check_retired ~label out =
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) retired_code
    d.Cabol_backend.Diagnostic.code;
  assert_equal ~msg:(label ^ ": message") ~printer:(fun s -> s)
    retired_message d.Cabol_backend.Diagnostic.message;
  (match d.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": retirement unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line_start") 1
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": line_end") 1
        loc.Cabol_backend.Diagnostic.line_end;
      assert_equal ~msg:(label ^ ": col_start") 1
        loc.Cabol_backend.Diagnostic.col_start;
      assert_equal ~msg:(label ^ ": col_end") 2
        loc.Cabol_backend.Diagnostic.col_end)

let assert_retired_with ~label ?config src =
  check_retired ~label (P.compile_source_with ?config src)

let assert_retired ~label src = assert_retired_with ~label src

let with_record ?(source = record_source) level f =
  let path = Filename.temp_file "b05-record_" ".pascard" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    Out_channel.with_open_text path (fun channel -> output_string channel source);
    let config = { (Cabol_backend.Backend_config.default ()) with optimization = level } in
    f path (artifact (P.compile_file ~config ~output_file:"b05/record.uplc" path)))
let test_record_config _ =
  List.iter (fun level -> with_record level (fun _ a ->
    assert_equal ~msg:"record route honors requested optimizer" ~printer:L.to_string level a.effective_optimization
  )) [L.O0;O1;O2;O3]
(* Lane 88 r22 FLAG: exact ctx-use source positions have no locked
   spelling. Measured on the locked route at every level (O0/O1/O2 two
   uses, O3 one use): every [ctx] use in the locked UPLC carries the
   dummy 1:0-0 span — the EP lowering threads no source occurrences
   (contrast the V-route cells above, which keep pinning the internal
   canonical positions). The older spelling retires at every level. *)
let test_older_record_occurrences_retired _ =
  List.iter
    (fun level ->
      let config =
        { (Cabol_backend.Backend_config.default ()) with optimization = level }
      in
      assert_retired_with
        ~label:("older record occurrences at " ^ L.to_string level)
        ~config retired_record_source)
    [ L.O0; L.O1; L.O2; L.O3 ]

let test_older_record_moved_retired _ =
  let config =
    { (Cabol_backend.Backend_config.default ()) with optimization = L.O2 }
  in
  assert_retired_with ~label:"older moved record" ~config
    ("\n\n" ^ retired_record_source)
(* Lane 88 r22 FLAG: let-bound predicate occurrence ownership
   (with...as...do narrowing) and declared-redeemer-key membership
   have no locked spelling — locked main blocks admit no let-bound
   predicates and no [redeemer key: bytes] params (selection moves into
   routine/case form, a different construct). The older spellings
   retire. *)
let test_older_narrowing_retired _ =
  assert_retired ~label:"older narrowing" retired_narrow_source

let test_older_redeemer_membership_retired _ =
  List.iter
    (fun selected ->
      assert_retired
        ~label:("older redeemer membership (" ^ selected ^ ")")
        (retired_redeemer_source selected))
    [ "first"; "second" ]

let test_older_record_retired _ =
  assert_retired ~label:"older record route" retired_record_source

let () = run_test_tt_main ("b05-source-occurrences" >::: [
  "record route forwards optional config" >:: test_record_config;
  "older record occurrences retired (no locked positions)" >:: test_older_record_occurrences_retired;
  "older record movement retired (no locked positions)" >:: test_older_record_moved_retired;
  "older narrowing membership retired" >:: test_older_narrowing_retired;
  "older redeemer membership retired" >:: test_older_redeemer_membership_retired;
  "older record route retired" >:: test_older_record_retired])
