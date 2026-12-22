(** Midnight ZKIR admission for the seven frontier languages (Batch 2):
    CardaQL, uplC, SPADA, Forthano, LamAda, LinAda, AdaTalk. Each language
    supplies claims_source + check_source producing a Checked_input.checked;
    preparation through Product_service must yield IR/ABI and offline
    Compact/ZKIR renders without any native toolchain. *)

let assert_true cond msg = if not cond then failwith msg

let replace_once text old replacement =
  let old_length = String.length old in
  let rec find index =
    if index + old_length > String.length text then None
    else if String.sub text index old_length = old then Some index
    else find (index + 1)
  in
  match find 0 with
  | None -> failwith ("fixture fragment not found: " ^ old)
  | Some index ->
      String.sub text 0 index ^ replacement
      ^ String.sub text (index + old_length)
          (String.length text - index - old_length)

type lang = {
  label : string;
  filename : string;
  frontend : string;
  valid : string;
  bad_ref : string * string;
  bad_init : string * string;
  bad_target : string * string;
  claims : filename:string -> source:string -> bool;
  check_source :
    filename:string -> source:string ->
    (Cabol_midnight.Checked_input.checked,
     Cabol_midnight.Checked_input.diagnostic list) result;
}

let langs = [
  { label = "cardaql"; filename = "counter.upql"; frontend = "cardaql";
    valid = "-- TARGET MIDNIGHT-ZKIR-V1\nCREATE VALIDATOR Counter AS\n  LEDGER enabled : BOOLEAN := false;\n  ARGUMENT flag : BOOLEAN;\n  ASSERT flag;\n  WRITE enabled := flag;\n  RETURN;\n";
    bad_ref = ("ASSERT flag;", "ASSERT missing;");
    bad_init = (":= false;", ":= 0;");
    bad_target = ("MIDNIGHT-ZKIR-V1", "CARDANO-UPLC-V3");
    claims = Cabol_cardaql_midnight.Midnight_syntax.claims_source;
    check_source = Cabol_cardaql_midnight.Midnight_check.check_source };
  { label = "uplcc"; filename = "counter.upc"; frontend = "uplcc";
    valid = "#pragma target midnight-zkir-v1\nledger bool enabled = false;\nparameter bool flag;\ncircuit void counter(void) {\n  require(flag);\n  write(enabled, flag);\n  return;\n}\n";
    bad_ref = ("require(flag);", "require(missing);");
    bad_init = ("= false;", "= 0;");
    bad_target = ("midnight-zkir-v1", "cardano-uplc-v3");
    claims = Cabol_uplc_c_midnight.Midnight_syntax.claims_source;
    check_source = Cabol_uplc_c_midnight.Midnight_check.check_source };
  { label = "spada"; filename = "counter.ada"; frontend = "spada";
    valid = "pragma Target (Midnight_ZKIR_V1);\nvalidator Counter is\n  Ledger Enabled : Boolean := False;\n  Argument Flag : Boolean;\nbegin\n  Require (Flag);\n  Write (Enabled, Flag);\n  return;\nend Counter;\n";
    bad_ref = ("Require (Flag);", "Require (Missing);");
    bad_init = (":= False;", ":= 0;");
    bad_target = ("Midnight_ZKIR_V1", "Cardano_UPLC_V3");
    claims = Cabol_spada_midnight.Midnight_syntax.claims_source;
    check_source = Cabol_spada_midnight.Midnight_check.check_source };
  { label = "forthano"; filename = "counter.4th"; frontend = "forthano";
    valid = "TARGET MIDNIGHT-ZKIR-V1\nLEDGER enabled BOOLEAN FALSE\nARGUMENT flag BOOLEAN\n: COUNTER ( -- ) flag REQUIRE flag enabled WRITE EXIT ;\n";
    bad_ref = ("flag REQUIRE", "missing REQUIRE");
    bad_init = ("BOOLEAN FALSE", "BOOLEAN 0");
    bad_target = ("MIDNIGHT-ZKIR-V1", "CARDANO-UPLC-V3");
    claims = Cabol_forthano_midnight.Midnight_syntax.claims_source;
    check_source = Cabol_forthano_midnight.Midnight_check.check_source };
  { label = "lamada"; filename = "counter.lama"; frontend = "lamada";
    valid = "(target midnight-zkir-v1)\n(module counter\n  (ledger enabled boolean #f)\n  (argument flag boolean)\n  (circuit counter\n    (require flag)\n    (write enabled flag)\n    (return)))\n";
    bad_ref = ("(require flag)", "(require missing)");
    bad_init = ("#f", "0");
    bad_target = ("midnight-zkir-v1", "cardano-uplc-v3");
    claims = Cabol_lamada_midnight.Midnight_syntax.claims_source;
    check_source = Cabol_lamada_midnight.Midnight_check.check_source };
  { label = "linada"; filename = "counter.lina"; frontend = "linada";
    valid = "target midnight_zkir_v1;\nvalidator Counter {\n  ledger enabled: Bool := false;\n  argument flag: Bool;\n  circuit counter() -> Bool {\n    require(flag);\n    write(enabled, flag);\n    return true;\n  }\n}\n";
    bad_ref = ("require(flag);", "require(missing);");
    bad_init = (":= false;", ":= 0;");
    bad_target = ("midnight_zkir_v1", "cardano_uplc_v3");
    claims = Cabol_linada_midnight.Midnight_syntax.claims_source;
    check_source = Cabol_linada_midnight.Midnight_check.check_source };
  { label = "adatalk"; filename = "counter.atalk"; frontend = "adatalk";
    valid = "Validator subclass: Counter [\n    target: #MidnightZkirV1.\n    ledger enabled: Boolean := false.\n    argument flag: Boolean.\n    circuit counter [\n        self require: flag.\n        self write: enabled value: flag.\n        ^ true.\n    ]\n]\n";
    bad_ref = ("self require: flag.", "self require: missing.");
    bad_init = (":= false.", ":= 0.");
    bad_target = ("#MidnightZkirV1", "#CardanoUplcV3");
    claims = Cabol_adatalk_midnight.Midnight_syntax.claims_source;
    check_source = Cabol_adatalk_midnight.Midnight_check.check_source };
  { label = "objuplc"; filename = "counter.m"; frontend = "obj-uplc";
    valid =
      "@target(midnight-zkir-v1)\n@ledger Bool enabled = false;\n"
      ^ "@argument Bool flag;\n@validator(midnight) Counter\n"
      ^ "@implementation Counter\n- (void)counter {\n"
      ^ "  require(flag);\n  [self write:enabled value:flag];\n"
      ^ "  return;\n}\n@end\n";
    bad_ref = ("require(flag);", "require(missing);");
    bad_init = ("= false;", "= 0;");
    bad_target = ("midnight-zkir-v1", "cardano-uplc-v3");
    claims = Cabol_obj_uplc_midnight.Midnight_syntax.claims_source;
    check_source = Cabol_obj_uplc_midnight.Midnight_check.check_source };
]

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i =
    if i + m > n then false
    else if String.sub hay i m = needle then true
    else go (i + 1)
  in
  go 0

let test_language (l : lang) =
  let check text =
    match l.check_source ~filename:l.filename ~source:text with
    | Ok checked -> checked
    | Error ds ->
        failwith
          (l.label ^ " valid source rejected: "
           ^ String.concat "; "
               (List.map (fun d -> d.Cabol_midnight.Checked_input.code) ds))
  in
  assert_true (l.claims ~filename:l.filename ~source:l.valid)
    (l.label ^ " did not claim its Midnight source");
  assert_true (not (l.claims ~filename:l.filename ~source:"plain source\n"))
    (l.label ^ " claimed an ordinary source without a target selector");
  let checked = check l.valid in
  let contract = Cabol_midnight.Checked_input.contract checked in
  assert_true (contract.frontend = l.frontend)
    (l.label ^ " frontend provenance changed: " ^ contract.frontend);
  assert_true
    (contract.target = Cabol_midnight.Checked_input.Midnight_zkir_v1)
    (l.label ^ " target changed");
  assert_true (List.length contract.declarations = 2)
    (l.label ^ " declaration count changed");
  assert_true (contract.span.filename = l.filename)
    (l.label ^ " span filename not preserved");
  (match Cabol_midnight.Product_service.prepare_checked checked with
  | Error ds ->
      failwith
        (l.label ^ " prepare_checked rejected: "
         ^ String.concat "; "
             (List.map (fun d -> d.Cabol_midnight.Checked_input.code) ds))
  | Ok prepared ->
      let abi = Cabol_midnight.Product_service.abi_text prepared in
      assert_true (String.length abi > 0) (l.label ^ " empty ABI text");
      let compact =
        Cabol_midnight.Compact_gen.render
          (Cabol_midnight.Product_service.ir prepared)
      in
      assert_true (contains compact "circuit")
        (l.label ^ " Compact render lacks a circuit");
      let zkir =
        Cabol_midnight.Exec_ir_emit.render
          (Cabol_midnight.Product_service.ir prepared)
      in
      assert_true (String.length zkir > 100)
        (l.label ^ " ZKIR exec render too small: " ^ string_of_int (String.length zkir)));
  let must_reject label_text text =
    match l.check_source ~filename:l.filename ~source:text with
    | Ok _ -> failwith (l.label ^ " invalid source accepted: " ^ label_text)
    | Error ds ->
        assert_true (ds <> []) (l.label ^ " rejection without diagnostics");
        List.iter
          (fun d ->
            assert_true
              (d.Cabol_midnight.Checked_input.span.filename = l.filename)
              (l.label ^ " diagnostic lost source filename");
            assert_true
              (d.Cabol_midnight.Checked_input.span.line_start >= 1)
              (l.label ^ " diagnostic lost source line"))
          ds
  in
  must_reject "unknown reference"
    (replace_once l.valid (fst l.bad_ref) (snd l.bad_ref));
  must_reject "integer initializer"
    (replace_once l.valid (fst l.bad_init) (snd l.bad_init));
  must_reject "wrong target"
    (replace_once l.valid (fst l.bad_target) (snd l.bad_target))

let () =
  List.iter test_language langs;
  assert_true (List.length langs = 8) "frontier language count changed";
  print_endline "test_midnight_frontier: 8/8 languages admitted"
