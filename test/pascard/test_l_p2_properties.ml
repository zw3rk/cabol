open OUnit2

module P = Pascard_legacy_regression.Parse
module Smoke = Pascard_legacy_regression.Smoke
module Pretty = Pascard_legacy_regression.Pretty
module Host = Pascard_legacy_regression.Host_eval
module Eval = Cabol_backend.Eval_reference
module Diagnostic = Cabol_backend.Diagnostic

let compile_v1_source source = Pascard_legacy_regression.Pascard_legacy.compile_source_v1 source

let contains text needle =
  let needle_length = String.length needle in
  let rec loop index =
    if index + needle_length > String.length text then false
    else if String.sub text index needle_length = needle then true
    else loop (index + 1)
  in
  needle_length = 0 || loop 0

let project_root =
  let rec search directory =
    let dune_project = Filename.concat directory "dune-project" in
    let git = Filename.concat directory ".git" in
    if Sys.file_exists dune_project && Sys.file_exists git then directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then
        failwith "L-P2 test: could not find source root (dune-project + .git)"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let read_file path = In_channel.with_open_text path In_channel.input_all

let ok label = function
  | Ok value -> value
  | Error message -> assert_failure (label ^ ": " ^ message)

let kw style word =
  match style mod 3 with
  | 0 -> word
  | 1 -> String.uppercase_ascii word
  | _ -> String.capitalize_ascii word

type shape = If_shape | Case_shape

type specimen = {
  index : int;
  shape : shape;
  style : int;
  with_semicolons : bool;
  with_parentheses : bool;
  program_name : string;
  function_name : string;
  first_parameter : string;
  second_parameter : string;
  local_name : string;
  total_name : string;
  seed : int;
  addend : int;
  expected_total : int;
  threshold : int;
  accepts : bool;
}

let specimen index =
  let seed = 3 + (index mod 7) in
  let addend = 1 + (index / 3) in
  let total = seed + addend in
  let accepts = index mod 2 = 0 in
  {
    index;
    shape = if index mod 2 = 0 then If_shape else Case_shape;
    style = index;
    with_semicolons = index mod 3 <> 1;
    with_parentheses = index mod 3 = 0;
    program_name = Printf.sprintf "ArithmeticMatrix%d" index;
    function_name = Printf.sprintf "combine%d" index;
    first_parameter = Printf.sprintf "left%d" index;
    second_parameter = Printf.sprintf "right%d" index;
    local_name = Printf.sprintf "seed%d" index;
    total_name = Printf.sprintf "total%d" index;
    seed;
    addend;
    expected_total = if accepts then total else total + 1;
    threshold = total - 1;
    accepts;
  }

(* Wirth declaration punctuation is not globally optional.  In particular,
   the program separator selects the Wirth production over the legacy
   line-oriented production, and function declarations have a required
   trailing semicolon.  Only compound-body separators are varied here. *)
let compound_separator with_semicolons = if with_semicolons then ";\n" else "\n"

let make_source (case : specimen) =
  let k = kw case.style in
  let separator = compound_separator case.with_semicolons in
  let comparison left operator right =
    let expression = left ^ " " ^ operator ^ " " ^ right in
    if case.with_parentheses then "(" ^ expression ^ ")" else expression
  in
  let function_body =
    let expression =
      case.first_parameter ^ " + " ^ case.second_parameter
    in
    if case.with_parentheses then "(" ^ expression ^ ")" else expression
  in
  let branch =
    match case.shape with
    | If_shape ->
        String.concat "\n"
          [
            k "if" ^ " "
            ^ comparison case.total_name ">" (string_of_int case.threshold)
            ^ " " ^ k "then" ^ separator;
            "  " ^ k "begin";
            "    " ^ k "if" ^ " "
            ^ comparison case.total_name "="
                (string_of_int case.expected_total)
            ^ " " ^ k "then" ^ separator;
            "      " ^ k "accept" ^ separator;
            "    " ^ k "else";
            "      " ^ k "reject(\"inner_fail_"
            ^ string_of_int case.index ^ "\")" ^ separator;
            "  " ^ k "end" ^ separator;
            k "else";
            "  " ^ k "reject(\"outer_fail_" ^ string_of_int case.index
            ^ "\")" ^ separator;
          ]
    | Case_shape ->
        String.concat "\n"
          [
            k "case" ^ " "
            ^ (if case.with_parentheses then
               "(" ^ case.total_name ^ ")"
               else case.total_name)
            ^ " " ^ k "of" ^ separator;
            "  " ^ string_of_int case.expected_total ^ ": " ^ k "accept"
            ^ separator;
            k "else" ^ " " ^ k "reject(\"case_fail_"
            ^ string_of_int case.index ^ "\")" ^ separator;
            k "end";
          ]
  in
  String.concat ""
    [
      k "program";
      " ";
      case.program_name;
      ";\n";
      k "params";
      " ";
      "ctx" ^ string_of_int case.index;
      "\n";
      k "function";
      " ";
      case.function_name;
      "(";
      case.first_parameter;
      ", ";
      case.second_parameter;
      ") = ";
      function_body;
      ";\n";
      if case.index mod 4 = 0 then "(* independent generated gap *)\n\n" else "";
      k "begin";
      "\n  ";
      k "const";
      " ";
      case.local_name;
      " = ";
      string_of_int case.seed;
      ";\n";
      "  ";
      k "const";
      " ";
      case.total_name;
      " = ";
      case.function_name;
      "(";
      case.local_name;
      ", ";
      string_of_int case.addend;
      ")";
      ";\n";
      branch;
      "\n";
      k "end";
      ".\n";
    ]

module Uplc = Cabol_uplc.Uplc_ast

(* UPLC retains source names for readable output.  Erase only those spelling
   components while preserving binding uniques and every other AST node, so
   this is a structural comparison of alpha-equivalent artifacts rather than
   a byte/fingerprint comparison. *)
let normalized_uplc_program (program : Uplc.program) : Uplc.program =
  let normalize_name = function
    | Uplc.DeBruijn index -> Uplc.DeBruijn index
    | Uplc.Name (_, unique) -> Uplc.Name ("_", unique)
  in
  let rec normalize_data = function
    | Uplc.Constr (tag, fields) ->
        Uplc.Constr (tag, List.map normalize_data fields)
    | Uplc.Map pairs ->
        Uplc.Map
          (List.map
             (fun (key, value) -> (normalize_data key, normalize_data value))
             pairs)
    | Uplc.DataList values -> Uplc.DataList (List.map normalize_data values)
    | Uplc.I _ as value -> value
    | Uplc.B _ as value -> value
  and normalize_constant = function
    | ((Uplc.Integer _ | Uplc.ByteString _ | Uplc.String _ | Uplc.Unit
       | Uplc.Bool _) as value) -> value
    | Uplc.Data data -> Uplc.Data (normalize_data data)
    | Uplc.List (typ, values) ->
        Uplc.List (typ, List.map normalize_constant values)
    | Uplc.Pair (left_typ, right_typ, left, right) ->
        Uplc.Pair
          (left_typ, right_typ, normalize_constant left, normalize_constant right)
  and normalize_term = function
    | Uplc.TLocated (_, term) -> normalize_term term
    | Uplc.Var name -> Uplc.Var (normalize_name name)
    | Uplc.Delay term -> Uplc.Delay (normalize_term term)
    | Uplc.Lambda (name, body) ->
        Uplc.Lambda (normalize_name name, normalize_term body)
    | Uplc.Apply (function_term, argument) ->
        Uplc.Apply (normalize_term function_term, normalize_term argument)
    | Uplc.Constant constant -> Uplc.Constant (normalize_constant constant)
    | Uplc.Force term -> Uplc.Force (normalize_term term)
    | Uplc.Case (c, bs) ->
        Uplc.Case (normalize_term c, List.map normalize_term bs)
    | (Uplc.Error | Uplc.Builtin _) as term -> term
  in
  { program with term = normalize_term program.term }

let assert_artifact label outcome =
  assert_bool (label ^ ": no error diagnostics")
    (not (Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics));
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ ": no artifact: "
        ^ String.concat " | "
            (List.map Diagnostic.to_string outcome.Cabol_backend.Compile.diagnostics))

let assert_semantics label accepts program artifact =
  let host = Host.eval_program program in
  let host_accepts = Host.is_accept host in
  if accepts then
    assert_bool (label ^ ": host accepts") host_accepts
  else assert_bool (label ^ ": host rejects") (Host.is_reject host);
  let backend = Eval.evaluate_validator artifact in
  let backend_accepts = Eval.is_unit_success backend in
  if accepts then
    assert_bool (label ^ ": backend accepts") backend_accepts
  else assert_bool (label ^ ": backend rejects") (Eval.is_failure backend);
  assert_equal ~msg:(label ^ ": host/backend behavior parity") host_accepts
    backend_accepts

let assert_generated_case (case : specimen) =
  let source = make_source case in
  let menhir = ok (Printf.sprintf "case %d Menhir" case.index)
      (P.menhir_of_string source)
  in
  let public = ok (Printf.sprintf "case %d public parse" case.index)
      (P.of_string source)
  in
  assert_equal ~msg:(Printf.sprintf "case %d parser parity" case.index) menhir public;
  let formatted = ok (Printf.sprintf "case %d Wirth format" case.index)
      (Pretty.wirth_program public)
  in
  let reparsed = ok (Printf.sprintf "case %d formatted parse" case.index)
      (P.of_string formatted)
  in
  assert_equal ~msg:(Printf.sprintf "case %d format AST preservation" case.index)
    public reparsed;
  let formatted_again = ok (Printf.sprintf "case %d format idempotence" case.index)
      (Pretty.wirth_program reparsed)
  in
  assert_equal ~msg:(Printf.sprintf "case %d byte-idempotent format" case.index)
    formatted formatted_again;
  let artifact =
    assert_artifact (Printf.sprintf "case %d public compile" case.index)
      (compile_v1_source source)
  in
  assert_semantics (Printf.sprintf "case %d" case.index) case.accepts public artifact

let test_generated_matrix _ =
  let cases = List.init 16 specimen in
  List.iter assert_generated_case cases;
  assert_bool "generated cases are structurally distinct"
    (List.length (List.sort_uniq String.compare (List.map make_source cases))
    = List.length cases);
  assert_bool "generated matrix has accepting cases"
    (List.exists (fun case -> case.accepts) cases);
  assert_bool "generated matrix has rejecting cases"
    (List.exists (fun case -> not case.accepts) cases)

let alpha_source ~program_name ~function_name ~first_parameter ~second_parameter
    ~local_name ~total_name =
  make_source
    {
      (specimen 12) with
      program_name;
      function_name;
      first_parameter;
      second_parameter;
      local_name;
      total_name;
      style = 0;
      with_semicolons = true;
      with_parentheses = true;
      seed = 3;
      addend = 5;
      accepts = true;
      expected_total = 8;
      threshold = 7;
    }

let test_alpha_renaming_and_lexical_metamorphisms _ =
  let first =
    alpha_source ~program_name:"AlphaOriginal" ~function_name:"combineOriginal"
      ~first_parameter:"leftOriginal" ~second_parameter:"rightOriginal"
      ~local_name:"seedOriginal" ~total_name:"totalOriginal"
  in
  let renamed =
    alpha_source ~program_name:"AlphaRenamed" ~function_name:"sumRenamed"
      ~first_parameter:"firstRenamed" ~second_parameter:"secondRenamed"
      ~local_name:"baseRenamed" ~total_name:"resultRenamed"
  in
  let noisy =
    String.concat "\n"
      [
        "  (* leading comment *)";
        "PROGRAM AlphaRenamed;";
        "PARAMS ctx12";
        "FUNCTION sumRenamed(firstRenamed, secondRenamed) = (firstRenamed + secondRenamed);";
        "BEGIN";
        "  CONST baseRenamed = 3;  // local comment";
        "  CONST resultRenamed = sumRenamed(baseRenamed, 5);";
        "  IF (resultRenamed > 7) THEN BEGIN IF (resultRenamed = 8) THEN ACCEPT ELSE REJECT(\"inner_fail_12\") END ELSE REJECT(\"outer_fail_12\")";
        "END.";
        "";
      ]
  in
  let compile_observe label source =
    let program = ok (label ^ " parse") (P.of_string source) in
    let formatted = ok (label ^ " format") (Pretty.wirth_program program) in
    let reparsed = ok (label ^ " formatted parse") (P.of_string formatted) in
    assert_equal ~msg:(label ^ " format AST preservation") program reparsed;
    let artifact = assert_artifact (label ^ " compile")
        (compile_v1_source source) in
    assert_semantics label true program artifact;
    assert_bool (label ^ ": non-empty UPLC") (String.length artifact.uplc_text > 0);
    assert_bool (label ^ ": structural validation")
      (artifact.structural_report.pre_opt_ok
      && artifact.structural_report.post_opt_ok);
    assert_bool (label ^ ": compact UPLC")
      (match artifact.uplc_compact_text with
      | Some text -> String.length text > 0
      | None -> false);
    (program, artifact)
  in
  let first_program, first_artifact = compile_observe "alpha original" first in
  let renamed_program, renamed_artifact = compile_observe "alpha renamed" renamed in
  let _, noisy_artifact =
    compile_observe "keyword/whitespace/comment variant" noisy
  in
  assert_equal ~msg:"alpha-renamed host/backend behavior"
    (Host.is_accept (Host.eval_program first_program),
     Eval.is_unit_success (Eval.evaluate_validator first_artifact))
    (Host.is_accept (Host.eval_program renamed_program),
     Eval.is_unit_success (Eval.evaluate_validator renamed_artifact));
  assert_equal ~msg:"alpha-renamed identifier-insensitive UPLC structure"
    (normalized_uplc_program first_artifact.uplc_program)
    (normalized_uplc_program renamed_artifact.uplc_program);
  (* These sources retain every identifier spelling, so the compiler's
     lexical normalization contract still permits an exact artifact check. *)
  assert_equal ~msg:"keyword/whitespace/comment UPLC identity"
    renamed_artifact.uplc_text noisy_artifact.uplc_text;
  assert_equal ~msg:"keyword/whitespace/comment build identity"
    renamed_artifact.build_fingerprint noisy_artifact.build_fingerprint

let test_example_positive_negative_and_v2_boundary _ =
  let path = Filename.concat project_root
      "examples/pascard/legacy/wirth_arithmetic_gate.pascard"
  in
  let source = read_file path in
  assert_bool "example is not a canonical predicate spelling"
    (not (contains source "Context.Tx"));
  let program = ok "named example parse" (P.of_string source) in
  let artifact =
    assert_artifact "named example compile"
      (compile_v1_source source)
  in
  assert_semantics "named example positive" true program artifact;
  let negative_source =
    let needle = "combine(seed, 3)" in
    let replacement = "combine(seed, 2)" in
    let rec replace_at start =
      if start + String.length needle > String.length source then source
      else if String.sub source start (String.length needle) = needle then
        String.sub source 0 start ^ replacement
        ^ String.sub source (start + String.length needle)
            (String.length source - start - String.length needle)
      else replace_at (start + 1)
    in
    replace_at 0
  in
  let negative_program = ok "named example negative parse" (P.of_string negative_source) in
  let negative_artifact =
    assert_artifact "named example negative compile"
      (compile_v1_source negative_source)
  in
  assert_semantics "named example negative" false negative_program negative_artifact;
  let v2 = Cabol_pascard.Pascard.compile_source source in
  assert_equal None v2.Cabol_backend.Compile.artifacts;
  assert_bool "non-flagship source is rejected by default v2 route"
    (Diagnostic.has_error v2.Cabol_backend.Compile.diagnostics);
  let v2_minting =
    Cabol_pascard.Pascard.compile_source ~purpose:(Some Cabol_kernel.Script_context.Minting) source
  in
  assert_equal None v2_minting.Cabol_backend.Compile.artifacts;
  assert_bool "v2 remains closed for non-Spending/non-flagship input"
    (Diagnostic.has_error v2_minting.Cabol_backend.Compile.diagnostics)

let assert_located_parse_error label ~code source =
  let check parser =
    match parser source with
    | Ok _ -> assert_failure (label ^ " unexpectedly parsed")
    | Error message ->
        assert_bool (label ^ " stable code: " ^ message) (contains message code);
        assert_bool (label ^ " line: " ^ message) (contains message "line ");
        assert_bool (label ^ " column: " ^ message) (contains message "column")
  in
  check P.menhir_of_string;
  check P.of_string

let test_invalid_wirth_families_fail_closed _ =
  assert_located_parse_error "missing then" ~code:"PASC-E2001"
    "program MissingThen;\nparams ctx\nbegin\nif 1 > 0\naccept\nend.";
  assert_located_parse_error "missing end" ~code:"PASC-E2001"
    "program MissingEnd;\nparams ctx\nbegin\naccept\n";
  assert_located_parse_error "duplicate case label" ~code:"PASC-E2101"
    "program DuplicateCase;\nparams ctx\nbegin\ncase 1 of\n0: accept;\n0: reject(\"dup\")\nend\nend.";
  assert_located_parse_error "incomplete case labels" ~code:"PASC-E2103"
    "program EmptyCase;\nparams ctx\nbegin\ncase 1 of\nelse reject(\"empty\")\nend\nend.";
  assert_located_parse_error "invalid punctuation" ~code:"PASC-E1001"
    "program BadPunctuation;\nparams ctx\nbegin\naccept @\nend.";
  let arity_source =
    "program BadArity;\nparams ctx\nfunction combine(left, right) = left + right;\n\
     begin\nconst total = combine(1);\naccept\nend."
  in
  let arity_program = ok "arity parse" (P.of_string arity_source) in
  assert_bool "host arity rejection"
    (match Host.eval_program arity_program with
    | Error message -> String.equal message
        "PasCard host_eval: function \"combine\" arity mismatch"
    | Ok _ -> false);
  let arity_out = compile_v1_source arity_source in
  assert_equal None arity_out.Cabol_backend.Compile.artifacts;
  match arity_out.Cabol_backend.Compile.diagnostics with
  | [ diagnostic ] ->
      assert_equal "PC-LOWER" diagnostic.Diagnostic.code;
      assert_equal
        "PasCard lower: function \"combine\" expects 2 args, got 1"
        diagnostic.Diagnostic.message
  | diagnostics ->
      assert_failure
        ("arity diagnostic shape changed: "
        ^ String.concat " | " (List.map Diagnostic.to_string diagnostics))

let test_existing_v1_compatibility _ =
  let path = Filename.concat project_root
      "examples/pascard/legacy/always_accept.pascard"
  in
  let source = read_file path in
  let program = ok "existing V1 parse" (P.of_string source) in
  let artifact =
    assert_artifact "existing V1 compile"
      (compile_v1_source source)
  in
  assert_semantics "existing V1" true program artifact

let suite =
  "l-p2-properties"
  >::: [
         "generated Wirth matrix" >:: test_generated_matrix;
         "alpha and lexical metamorphisms" >:: test_alpha_renaming_and_lexical_metamorphisms;
         "named example and V2 boundary" >:: test_example_positive_negative_and_v2_boundary;
         "invalid Wirth families" >:: test_invalid_wirth_families_fail_closed;
         "existing V1 compatibility" >:: test_existing_v1_compatibility;
       ]

let () = run_test_tt_main suite
