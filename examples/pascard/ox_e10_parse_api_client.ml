(* External installed-library client for OX-E10.
   Built against [cabol.pascard] after [dune build @install].
   Exercises public Ast.Subrange + Pascard.check_source / compile_file —
   never private parse_checked / Parse_type_meta.
   Also pins exact first-class public types from HEAD. *)

module Pascard = Cabol_pascard.Pascard

(* Exact public first-class types (additive helpers exist separately).
   Use [Pascard.Ast] / [Pascard.Lower] so annotations match the facade. *)
let (_ : Pascard.Ast.type_decl -> string option) =
  Pascard.record_type_fingerprint

let (_ :
      ?config:Cabol_backend.Backend_config.t ->
      ?purpose:Cabol_kernel.Script_context.purpose option ->
      Pascard.Ast.program ->
      Cabol_backend.Compile.compile_outcome) =
  Pascard.compile_program

let (_ : string -> (Pascard.Ast.program, string) result) =
  Pascard.Parse.of_string

let (_ :
      purpose:Cabol_kernel.Script_context.purpose ->
      target:Cabol_pascard.Ast.target_version ->
      redeemer:Cabol_pascard.Ast.script_redeemer ->
      gated:bool ->
      signer:Cabol_pascard.Lower.bound_operand ->
      validity:Cabol_pascard.Lower.bound_operand ->
      unit ->
      Cabol_backend.Compile.compile_outcome) =
  Cabol_pascard.Script_record.compile

(* Pre-review public Script_record / compile_program_with_source signatures. *)
let (_ :
      purpose:Cabol_kernel.Script_context.purpose ->
      target:Cabol_pascard.Ast.target_version ->
      redeemer:Cabol_pascard.Ast.script_redeemer ->
      gated:bool ->
      signer:Cabol_pascard.Lower.bound_operand ->
      validity:Cabol_pascard.Lower.bound_operand ->
      filename:string ->
      output_file:string ->
      source:string ->
      unit ->
      Cabol_backend.Compile.compile_outcome) =
  Cabol_pascard.Script_record.compile_with_source

let (_ :
      purpose:Cabol_kernel.Script_context.purpose ->
      target:Cabol_pascard.Ast.target_version ->
      redeemer:Cabol_pascard.Ast.script_redeemer ->
      gated:bool ->
      signer:Cabol_pascard.Lower.bound_operand ->
      validity:Cabol_pascard.Lower.bound_operand ->
      filename:string ->
      output_file:string ->
      source:string ->
      unit ->
      Cabol_backend.Diagnostic.t list) =
  Cabol_pascard.Script_record.check_with_source

let (_ :
      ?config:Cabol_backend.Backend_config.t ->
      ?purpose:Cabol_kernel.Script_context.purpose option ->
      filename:string ->
      ?output_file:string ->
      source:string ->
      Pascard.Ast.program ->
      Cabol_backend.Compile.compile_outcome) =
  Pascard.compile_program_with_source

(* Additive located seams (parsed plutus primary). *)
let (_ :
      purpose:Cabol_kernel.Script_context.purpose ->
      target:Cabol_pascard.Ast.target_version ->
      redeemer:Cabol_pascard.Ast.script_redeemer ->
      gated:bool ->
      signer:Cabol_pascard.Lower.bound_operand ->
      validity:Cabol_pascard.Lower.bound_operand ->
      filename:string ->
      output_file:string ->
      source:string ->
      plutus_primary:Cabol_backend.Diagnostic.loc ->
      unit ->
      Cabol_backend.Compile.compile_outcome) =
  Cabol_pascard.Script_record.compile_with_source_located

let (_ :
      purpose:Cabol_kernel.Script_context.purpose ->
      target:Cabol_pascard.Ast.target_version ->
      redeemer:Cabol_pascard.Ast.script_redeemer ->
      gated:bool ->
      signer:Cabol_pascard.Lower.bound_operand ->
      validity:Cabol_pascard.Lower.bound_operand ->
      filename:string ->
      output_file:string ->
      source:string ->
      plutus_primary:Cabol_backend.Diagnostic.loc ->
      unit ->
      Cabol_backend.Diagnostic.t list) =
  Cabol_pascard.Script_record.check_with_source_located

let (_ :
      ?config:Cabol_backend.Backend_config.t ->
      ?purpose:Cabol_kernel.Script_context.purpose option ->
      filename:string ->
      ?output_file:string ->
      source:string ->
      plutus_primary:Cabol_backend.Diagnostic.loc ->
      Pascard.Ast.program ->
      Cabol_backend.Compile.compile_outcome) =
  Pascard.compile_program_with_source_located

(* Installed Parse_rd keeps exact HEAD result types (no .mli narrowing). *)
let (_ : string -> (Cabol_pascard.Ast.program, string) result) =
  Cabol_pascard.Parse_rd.of_string

let (_ : string -> (Cabol_pascard.Ast.program, string) result) =
  Cabol_pascard.Parse_rd.of_file

let (_ : string -> bool) = Cabol_pascard.Parse_rd.source_has_begin_kw

let (_ : string -> bool) = Cabol_pascard.Parse_rd.looks_like_wirth

(* Pre-OX-E10 public source compatibility: exact Smoke signature and the
   structural program-header behavior it exposed. *)
let (_ : string -> bool) =
  Cabol_pascard.Smoke.public_v2_same_name_non_candidate

let () =
  let is_non_candidate =
    Cabol_pascard.Smoke.public_v2_same_name_non_candidate
  in
  let cases =
    [ ("program CanonicalClaim;\nbegin\nend.", true);
      ("\nprogram CANONICALTHRESHOLD;\nbegin\nend.", true);
      ("(* CanonicalClaimV2 *)\nprogram LegacyClaim;\nbegin\nend.", true);
      ("program CanonicalClaimV2;\nbegin\nend.", false);
      ("program Other;\nbegin\nend.", false);
      ("not a program", false) ]
  in
  List.iter
    (fun (source, expected) ->
      if Bool.equal (is_non_candidate source) expected |> not then (
        prerr_endline
          "ox_e10_installed: public_v2_same_name_non_candidate behavior drift";
        exit 1))
    cases

let (_ : string -> (Cabol_pascard.Ast.program, string) result) =
  Cabol_pascard.Parse_rd.wirth_of_string

let (_ : string -> (Cabol_pascard.Ast.program, string) result) =
  Cabol_pascard.Parse_rd.line_oriented_of_string

(* Historical err: optional line only — no filename/code/text labels. *)
let (_ : ?line:int -> string -> ('a, string) result) =
  Cabol_pascard.Parse_rd.err

let (_ : Cabol_pascard.Parse_rd.nline -> string option) =
  Cabol_pascard.Parse_rd.first_kw

let (_ :
      Cabol_pascard.Parse_rd.body_item list ->
      (Cabol_pascard.Ast.stmt, string) result) =
  Cabol_pascard.Parse_rd.assemble_body

let (_ : string list) = Cabol_pascard.Parse_rd.builtin_type_names

let (_ : (string * int) list ref) = Cabol_pascard.Parse_rd.current_bounds_rd

(* Exact HEAD AST constructors (line / tuple forms) plus located twins. *)
let (_ : Pascard.Ast.cardano_predicate) =
  Pascard.Ast.Cardano_signed_by_name ("beneficiary", 1)

let (_ : Pascard.Ast.cardano_predicate) =
  Pascard.Ast.Cardano_validity_name ("deadline", 2)

let (_ : Pascard.Ast.narrow_subject) =
  Pascard.Ast.Narrow_path { root = "ctx"; selector = "script"; line = 3 }

let (_ : Pascard.Ast.narrow_subject) =
  Pascard.Ast.Narrow_name { name = "datum"; line = 4 }

let () =
  match Pascard.Ast.Cardano_signed_by_name ("x", 9) with
  | Pascard.Ast.Cardano_signed_by_name (n, ln)
    when String.equal n "x" && ln = 9 ->
      ()
  | _ ->
      prerr_endline "ox_e10_installed: Cardano_signed_by_name shape drift";
      exit 1

let () =
  match Pascard.Ast.Cardano_validity_name ("y", 8) with
  | Pascard.Ast.Cardano_validity_name (n, ln)
    when String.equal n "y" && ln = 8 ->
      ()
  | _ ->
      prerr_endline "ox_e10_installed: Cardano_validity_name shape drift";
      exit 1

let () =
  match
    Pascard.Ast.Narrow_path { root = "c"; selector = "s"; line = 7 }
  with
  | Pascard.Ast.Narrow_path { root; selector; line }
    when String.equal root "c" && String.equal selector "s" && line = 7 ->
      ()
  | _ ->
      prerr_endline "ox_e10_installed: Narrow_path shape drift";
      exit 1

let () =
  match Pascard.Ast.Narrow_name { name = "d"; line = 6 } with
  | Pascard.Ast.Narrow_name { name; line }
    when String.equal name "d" && line = 6 ->
      ()
  | _ ->
      prerr_endline "ox_e10_installed: Narrow_name shape drift";
      exit 1

(* Located twins remain constructible for parser/lowering paths. *)
let (_ : Pascard.Ast.cardano_predicate) =
  Pascard.Ast.Cardano_signed_by_name_located
    { name = "z"; start_p = Lexing.dummy_pos; end_p = Lexing.dummy_pos }

let src =
  String.concat "\n"
    [ "program BoundedVesting;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 1..16;";
      "type VestingDatum record deadline:Deadline";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
      "  accept";
      "end.";
      "" ]

let () =
  match Pascard.Parse.of_string src with
  | Error msg ->
      prerr_endline ("ox_e10_installed: parse Error: " ^ msg);
      exit 1
  | Ok prog -> (
      match
        List.find_map
          (function
            | Pascard.Ast.Subrange { name = "Deadline"; lower; upper; _ } ->
                Some (lower, upper)
            | _ -> None)
          prog.types
      with
      | None ->
          prerr_endline "ox_e10_installed: Ast.Subrange Deadline missing";
          exit 1
      | Some (lo, hi) ->
          if not (Z.equal lo (Z.of_int 1) && Z.equal hi (Z.of_int 16)) then (
            prerr_endline "ox_e10_installed: Deadline bounds wrong";
            exit 1));
  let diags = Pascard.check_source ~filename:"client.pascard" src in
  if Cabol_backend.Diagnostic.has_error diags then (
    prerr_endline "ox_e10_installed: check_source reported errors";
    exit 1);
  let path = Filename.temp_file "ox_e10_inst_" ".pascard" in
  let oc = open_out_bin path in
  output_string oc src;
  close_out oc;
  let uplc = path ^ ".uplc" in
  let out = Pascard.compile_file ~output_file:uplc path in
  (try Sys.remove path with _ -> ());
  (try Sys.remove uplc with _ -> ());
  (try Sys.remove (uplc ^ ".map") with _ -> ());
  match out.artifacts with
  | None ->
      prerr_endline "ox_e10_installed: compile_file produced no artifact";
      exit 1
  | Some _ -> print_endline "ox_e10_subrange install client ok"
