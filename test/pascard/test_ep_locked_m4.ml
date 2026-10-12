(* EP-PASCARD M4 — PlutusV3 as a PasCard unit (tests first, s1).

   Schema-as-data: the shipped [src/pascard/lib/PlutusV3.pasunit] declares
   every V3 name, tag, arity, index, signature and prim linkage; OCaml
   keeps generic Data validators plus named prims fed from the unit.
   Shadow tests below derive their PlutusV3 text from the shipped file
   by string surgery, so the shipped spellings cannot drift from what
   the tests pin. Provisional spellings fixed here: [record constr N],
   [variant case C: constr N (...); end], [list of T], the [Data],
   [Bytes] and [Integer] field types, and unit routines with
   [primitive name(args)] linkage. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Ctx = Ep_test_context
module U = Cabol_uplc.Uplc_ast
module Purpose = Cabol_kernel.Script_context
module Ep_parse = Cabol_pascard.Ep_parse
module Ep_units = Cabol_pascard.Ep_units

let workspace_root =
  match Sys.getenv_opt "PASCARD_WORKSPACE_ROOT" with
  | Some r when r <> "" -> r
  | _ -> Sys.getcwd ()

let repo_path rel = Filename.concat workspace_root rel
let plutus_unit_path = repo_path "src/pascard/lib/PlutusV3.pasunit"
let locked_fixture_path =
  repo_path "test/family/locked_fc01/family_vesting_claim.pascard"

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let write_text path src =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc src)

let make_temp_dir () =
  let base = Filename.get_temp_dir_name () in
  let rec go i =
    let path =
      Filename.concat base (Printf.sprintf "ep_m4_%d_%d" (Unix.getpid ()) i)
    in
    if Sys.file_exists path then go (i + 1)
    else (Unix.mkdir path 0o700; path)
  in
  go 0

let with_tmpdir_plutus ~plutus_src ~prog_src f =
  let dir = make_temp_dir () in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "PlutusV3.pasunit") with _ -> ());
      (try Sys.remove (Filename.concat dir "prog.pascard") with _ -> ());
      (try Unix.rmdir dir with _ -> ()))
    (fun () ->
      write_text (Filename.concat dir "PlutusV3.pasunit") plutus_src;
      let prog = Filename.concat dir "prog.pascard" in
      write_text prog prog_src;
      f prog)

let errors_of out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let error_codes_of out =
  List.map (fun (d : Diag.t) -> d.Diag.code) (errors_of out)

let compile_file_artifact_or_fail ~label prog =
  let out = Cabol_pascard.Pascard.compile_file prog in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))

let accept artifact label data =
  try Ctx.require_accept artifact label data
  with Ctx.Verdict_mismatch msg -> assert_failure msg

let reject artifact label data =
  try Ctx.require_reject artifact label data
  with Ctx.Verdict_mismatch msg -> assert_failure msg

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    if i + m > n then false
    else if String.sub haystack i m = needle then true
    else go (i + 1)
  in
  go 0

let replace_all ~needle ~replacement haystack =
  let n = String.length haystack and m = String.length needle in
  let buf = Buffer.create n in
  let rec go i =
    if i + m > n then Buffer.add_substring buf haystack i (n - i)
    else if String.sub haystack i m = needle then (
      Buffer.add_string buf replacement;
      go (i + m))
    else (
      Buffer.add_char buf haystack.[i];
      go (i + 1))
  in
  go 0;
  Buffer.contents buf

(* ------------------------------------------------------------------ *)
(* s1: the unit ships, with the pinned provisional spellings.         *)
(* ------------------------------------------------------------------ *)

let test_m4_plutus_unit_ships _test_ctxt =
  assert_bool
    ("PlutusV3.pasunit ships at " ^ plutus_unit_path)
    (Sys.file_exists plutus_unit_path)

let shipped_plutus_or_fail () =
  if not (Sys.file_exists plutus_unit_path) then
    assert_failure "PlutusV3.pasunit ships in s3";
  read_text plutus_unit_path

let test_m4_plutus_unit_spellings _test_ctxt =
  let src = shipped_plutus_or_fail () in
  List.iter
    (fun needle ->
      assert_bool ("shipped unit contains: " ^ needle) (contains src needle))
    [
      "case SpendingScript: constr 1";
      "case MintingScript: constr 0";
      "validity: ValidityRange";
      "signatories: list of PaymentKeyHash";
      "primitive signatories_member(signatories)";
      "primitive interval_lower(validity, Closed)";
    ]

(* ------------------------------------------------------------------ *)
(* s1: provisional unit-grammar forms (accept + reject pairs).        *)
(* ------------------------------------------------------------------ *)

let parse_unit_ok label src =
  match Ep_parse.parse_unit ~file:"<m4>" src with
  | Ok _ -> ()
  | Error e -> assert_failure (label ^ " parses in s2: " ^ e.message)

let parse_unit_fails label src =
  match Ep_parse.parse_unit ~file:"<m4>" src with
  | Ok _ -> assert_failure (label ^ " is refused")
  | Error _ -> ()

let variant_unit =
  {|unit V;
interface
type
  DatumOption = variant
    case Nothing: constr 1 ();
    case Just: constr 0 (payload: Data);
  end;
implementation
end.
|}

let variant_missing_tag_unit =
  {|unit V;
interface
type
  DatumOption = variant
    case Nothing ();
    case Just: constr 0 (payload: Data);
  end;
implementation
end.
|}

let constr_record_unit =
  {|unit V;
interface
type
  TxOutRef = record constr 0
    id: Bytes;
    idx: Integer;
  end;
implementation
end.
|}

let list_field_unit =
  {|unit V;
interface
type
  T = record
    signatories: list of PaymentKeyHash;
    blob: Data;
  end;
implementation
end.
|}

let linkage_unit =
  {|unit V;
interface
type
  TxInfo = record
    signatories: list of PaymentKeyHash;
  end;
function SignedBy(tx: TxInfo; key: PaymentKeyHash): Boolean; primitive signatories_member(signatories);
implementation
end.
|}

let linkage_missing_unit =
  {|unit V;
interface
type
  TxInfo = record
    signatories: list of PaymentKeyHash;
  end;
function SignedBy(tx: TxInfo; key: PaymentKeyHash): Boolean;
implementation
end.
|}

let test_m4_variant_parses _test_ctxt =
  parse_unit_ok "variant with constr tags" variant_unit

let test_m4_variant_missing_tag_refused _test_ctxt =
  parse_unit_fails "variant case without a constr tag" variant_missing_tag_unit

let test_m4_constr_record_parses _test_ctxt =
  parse_unit_ok "record with constr tag" constr_record_unit

let test_m4_list_field_parses _test_ctxt =
  parse_unit_ok "list-of field" list_field_unit

let test_m4_new_scalars_in_env _test_ctxt =
  match Ep_parse.parse_unit ~file:"<m4>" list_field_unit with
  | Error e -> assert_failure ("parses in s2: " ^ e.message)
  | Ok u -> (
      match Ep_units.env_of_unit_source u with
      | Ok _ -> ()
      | Error e -> assert_failure ("Data/Bytes/Integer resolve: " ^ e.message))

let test_m4_linkage_parses _test_ctxt =
  parse_unit_ok "routine with primitive linkage" linkage_unit

let test_m4_linkage_missing_refused _test_ctxt =
  parse_unit_fails "routine without primitive linkage" linkage_missing_unit

(* In-file variants share the grammar: they parse (s2) but no cast
   targets them (E005). *)
let test_m4_infile_variant_cast_refused _test_ctxt =
  let src =
    {|program InfileVariant;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  MyOption = variant
    case Nothing: constr 1 ();
    case Just: constr 0 (payload: Data);
  end;
var
  S: PlutusV3.SpendingScript;
  X: MyOption;
begin
  S :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  X :=
    S.Datum as MyOption;
  accept
end.
|}
  in
  let out = Cabol_pascard.Pascard.compile_source src in
  assert_bool
    ("in-file variant cast refused with E005, got: "
    ^ String.concat "," (error_codes_of out))
    (List.mem "PASC-EP-E005" (error_codes_of out))

(* ------------------------------------------------------------------ *)
(* s1: fixture guard (green now, green after).                       *)
(* ------------------------------------------------------------------ *)

let test_m4_fixture_verdicts_hold _test_ctxt =
  let artifact =
    compile_file_artifact_or_fail ~label:"exact fixture"
      locked_fixture_path
  in
  accept artifact "signed timely" (Ctx.spending_data ());
  reject artifact "unsigned" (Ctx.spending_data ~signatories:[] ());
  List.iter
    (fun (_label, script_info) ->
      reject artifact "malformed script info"
        (Ctx.with_script_info script_info))
    Ctx.malformed_script_infos

(* ------------------------------------------------------------------ *)
(* s1: shadow proofs (red until the schema comes from the unit).      *)
(* ------------------------------------------------------------------ *)

let fixture_src () = read_text locked_fixture_path

(* A shadow PlutusV3 whose spending gate expects Constr 9: the program
   still checks (the unit is well-formed) but the real spending
   context no longer matches the gate. *)
let test_m4_shadow_tag_flips_gate _test_ctxt =
  let shipped = shipped_plutus_or_fail () in
  let shadow =
    replace_all ~needle:"SpendingScript: constr 1"
      ~replacement:"SpendingScript: constr 9" shipped
  in
  assert_bool "surgery rewrote the spending tag" (shadow <> shipped);
  with_tmpdir_plutus ~plutus_src:shadow ~prog_src:(fixture_src ())
    (fun prog ->
      let diags = Cabol_pascard.Pascard.check_file prog in
      let errors =
        List.filter
          (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
          diags
      in
      assert_equal ~msg:"shadow tag: check clean"
        [] (List.map Diag.to_string errors);
      let artifact =
        compile_file_artifact_or_fail ~label:"shadow tag" prog
      in
      reject artifact "spending context under constr-9 gate"
        (Ctx.spending_data ()))

(* A shadow PlutusV3 without the SignedBy routine: a located E012. *)
let test_m4_shadow_missing_routine_is_e012 _test_ctxt =
  let shipped = shipped_plutus_or_fail () in
  let lines = String.split_on_char '\n' shipped in
  let kept =
    List.filter (fun l -> not (contains l "function SignedBy")) lines
  in
  assert_bool "surgery dropped SignedBy" (List.length kept < List.length lines);
  let shadow = String.concat "\n" kept in
  with_tmpdir_plutus ~plutus_src:shadow ~prog_src:(fixture_src ())
    (fun prog ->
      let out = Cabol_pascard.Pascard.compile_file prog in
      assert_bool
        ("missing SignedBy is E012, got: "
        ^ String.concat "," (error_codes_of out))
        (List.mem "PASC-EP-E012" (error_codes_of out)))

(* A shadow PlutusV3 renaming the validity field end to end: the
   program follows the new spelling and keeps its verdicts. *)
let test_m4_shadow_renamed_validity _test_ctxt =
  let shipped = shipped_plutus_or_fail () in
  let shadow = replace_all ~needle:"validity" ~replacement:"valid" shipped in
  assert_bool "surgery renamed validity" (shadow <> shipped);
  let prog_src =
    replace_all ~needle:"ctx.TxInfo.Validity" ~replacement:"ctx.TxInfo.valid"
      (fixture_src ())
  in
  with_tmpdir_plutus ~plutus_src:shadow ~prog_src (fun prog ->
      let artifact =
        compile_file_artifact_or_fail ~label:"renamed validity" prog
      in
      accept artifact "signed timely" (Ctx.spending_data ());
      reject artifact "early"
        (Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ()))

let suite =
  "ep_locked_m4"
  >::: [
         "plutus_unit_ships" >:: test_m4_plutus_unit_ships;
         "plutus_unit_spellings" >:: test_m4_plutus_unit_spellings;
         "variant_parses" >:: test_m4_variant_parses;
         "variant_missing_tag_refused" >:: test_m4_variant_missing_tag_refused;
         "constr_record_parses" >:: test_m4_constr_record_parses;
         "list_field_parses" >:: test_m4_list_field_parses;
         "new_scalars_in_env" >:: test_m4_new_scalars_in_env;
         "linkage_parses" >:: test_m4_linkage_parses;
         "linkage_missing_refused" >:: test_m4_linkage_missing_refused;
         "infile_variant_cast_refused" >:: test_m4_infile_variant_cast_refused;
         "fixture_verdicts_hold" >:: test_m4_fixture_verdicts_hold;
         "shadow_tag_flips_gate" >:: test_m4_shadow_tag_flips_gate;
         "shadow_missing_routine_is_e012" >:: test_m4_shadow_missing_routine_is_e012;
         "shadow_renamed_validity" >:: test_m4_shadow_renamed_validity;
       ]

let () = run_test_tt_main suite
