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

(* Public compile remains the product surface. Parse is not installed.
   ?params_sidecar is the PAS-26 deployment sidecar (SUB-PARAM-1): values
   ride Backend_config.script_params; the applied instance is the only
   deployable artifact. ?check_policy is the guard-flags 2026-10-13 lane's
   run-time check selection. *)
let (_ :
      ?config:Cabol_backend.Backend_config.t ->
      ?purpose:Cabol_kernel.Script_context.purpose option ->
      ?params_sidecar:string * string ->
      ?check_policy:Cabol_common.Check_policy.t ->
      string ->
      Cabol_backend.Compile.compile_outcome) =
  Pascard.compile_source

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

(* Lane 88 r22: the public route serves the locked surface only, so the
   install client checks a locked source (twin of the retired v1
   bounded-vesting battery in test_ox_e10_subranges.ml). *)
let src =
  String.concat "\n"
    [ "program BoundedVesting;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "type";
      "  Deadline = 1 .. 16;";
      "  VestingDatum = record";
      "    deadline: Deadline;";
      "  end;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "  Claim: VestingDatum;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  Claim :=";
      "    SpendScript.Datum as VestingDatum;";
      "  require(StartsAtOrAfter(ctx.TxInfo.Validity, Claim.deadline));";
      "  accept";
      "end.";
      "" ]

let (_ : Pascard.Ast.type_decl) =
  Pascard.Ast.Subrange
    {
      name = "Deadline";
      lower = Z.of_int 1;
      upper = Z.of_int 16;
      filename = "client.pascard";
      line = 4;
      col_start = 16;
      col_end = 21;
      lower_col_start = 16;
      lower_col_end = 17;
      upper_col_start = 19;
      upper_col_end = 21;
    }

let () =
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
