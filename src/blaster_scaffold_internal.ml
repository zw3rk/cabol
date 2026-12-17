include Blaster_theorem_internal
open Cabol_common.Ast

let lean_toolchain = "leanprover/lean4:v4.24.0"

let plutus_core_blaster_rev =
  "0cc9b4604afc33eb3df9c1d44faeeadf63044869"

let cardano_ledger_api_blaster_rev =
  "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0"

let lean_blaster_rev =
  "402f6d22c1fc42e6e26255faac77e15b2450e4ab"

let lakefile =
  Printf.sprintf
    {|import Lake
open Lake DSL

package «cabol_blaster» where

require PlutusCore from git
  "https://github.com/input-output-hk/PlutusCoreBlaster" @ "%s"
require «CardanoLedgerApi» from git
  "https://github.com/input-output-hk/CardanoLedgerApiBlaster" @ "%s"
require Blaster from git
  "https://github.com/input-output-hk/Lean-blaster" @ "%s"

@[default_target]
lean_lib «CabolBlaster» where
|}
    plutus_core_blaster_rev
    cardano_ledger_api_blaster_rev
    lean_blaster_rev

let root_source =
  {|import CabolBlaster.Spec
import CabolBlaster.Prepared
import CabolBlaster.Obligations
import CabolBlaster.Theorems
import CabolBlaster.Diagnostics
import CabolBlaster.Optimize
|}

let prepared_source_with_prep_fuel_with_profile
      ~proof_profile
      ~prep_fuel
      ~program
      ~artifact_hex =
  validate_theorem_generation program;
  let contract_id = program.identification.node.contract_id in
  let contract_purpose = (named_contract_purpose program) in
  let validator_name = lower_lean_name contract_id ^ "ObligationValidator" in
  let applied_name = "applied_" ^ lower_lean_name contract_id in
  let input_constructor = lean_input_constructor contract_purpose in
  let prep_profile_comment =
    if proof_profile.recursive_list_walker then
      "\n-- CABOL proof-preparation profile: this validator contains an inlined\n\
       -- recursive list walker. Source obligations can still be inspected via\n\
       -- CabolBlaster.Obligations, but full SCRIPT ACCEPTS proofs may spend\n\
       -- most of their Lake build time in this Prepared module while Blaster\n\
       -- symbolically prepares the recursive UPLC.\n"
    else if proof_profile.recursive_uplc then
      "\n-- CABOL proof-preparation profile: this validator contains inlined\n\
       -- recursion. If full SCRIPT ACCEPTS proofs are slow, isolate the\n\
       -- Prepared phase before tuning theorem obligations.\n"
    else
      ""
  in
  Printf.sprintf
    {|import Blaster
import PlutusCore.Data
import PlutusCore.UPLC
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Spec

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

-- Large finite cap (not 0): deterministic elaboration failure beats unbounded
-- wall-clock hangs when outer `timeout` is missing (e.g. macOS without GNU coreutils).
set_option maxHeartbeats 80000000

#import_uplc %s PlutusV3 single_cbor_hex %S
%s

-- `#prep_uplc` fuel bounds the generated CEK evaluator. Too-low fuel can
-- make `SCRIPT ACCEPTS` obligations falsify by evaluator exhaustion even
-- when the script accepts under a larger budget. Prefer a fuel-sufficiency
-- witness in pattern/product proofs when expected outcome is Falsified.
#prep_uplc %s %s %s %d

def cabolBlasterPrepFuel : Nat := %d
%s|}
    validator_name
    artifact_hex
    prep_profile_comment
    applied_name
    validator_name
    input_constructor
    prep_fuel
    prep_fuel
    (let paired = List.exists (fun th -> Option.is_some (companion_attempt ~program th.node))
         program.verification.node.blaster_theorems in
     if paired || List.exists (fun th ->
          Option.is_some (continuation_attempt ~program th.node) ||
          Option.is_some (repeated_fields_attempt ~program th.node) ||
          Option.is_some (field_update_attempt ~program th.node) ||
          Option.is_some (indexed_scan_attempt ~program th.node) ||
          Option.is_some (signed_scan_attempt ~program th.node))
         program.verification.node.blaster_theorems
     then Blaster_indexed_scan_internal.replay ~list_residual:paired else "")

let prepared_source_with_prep_fuel ~prep_fuel ~program ~artifact_hex =
  prepared_source_with_prep_fuel_with_profile
    ~proof_profile:nonrecursive_proof_preparation_profile
    ~prep_fuel ~program ~artifact_hex

let prepared_source ~program ~artifact_hex =
  prepared_source_with_prep_fuel ~prep_fuel:10000 ~program ~artifact_hex

(** Extract binder names from a Lean binder string for theorem LHS apps.

    Handles simple forms like
      "(a b : Integer) (base : ScriptContext)"
    → "a b base"
    and already-bare argument lists ("a b base" → unchanged).
    Not a full Lean parser — good enough for generator-emitted binders. *)
let strip_binder_types (binders : string) : string =
  let s = String.trim binders in
  if s = "" then ""
  else if not (String.contains s ':') then s
  else
    (* Split on ") (" group boundaries, strip types after ':' *)
    let groups =
      s
      |> String.split_on_char ')'
      |> List.filter_map (fun g ->
           let g = String.trim g in
           let g =
             if String.length g > 0 && g.[0] = '(' then
               String.sub g 1 (String.length g - 1)
             else g
           in
           let g = String.trim g in
           if g = "" then None else Some g)
    in
    let names =
      List.concat_map
        (fun g ->
          match String.split_on_char ':' g with
          | [] -> []
          | names_part :: _ ->
              names_part
              |> String.split_on_char ' '
              |> List.filter (fun n -> String.trim n <> ""))
        groups
    in
    String.concat " " names

(** Single-prep pin composition (Opus A4 prep-bridge).

    Emits a Lean module that defines a *composed* residual as the product
    residual applied at a pin context — **no second `#prep_uplc`**.

    Given product `#prep_uplc applied_X … spendingInputs fuel` and a pin
    context builder `pinCtx : α₁ → … → αₙ → ScriptContext` such that
    `pinInputs … = spendingInputs (pinCtx …)` (O5.2-style, usually `rfl`),
    the generated defs satisfy definitionally:

      composed.prop args = product.prop (pinCtx args)
      composed.exec args = product.exec (pinCtx args)

    so the product↔pin residual bridge is `rfl` without co-hosting a second
    specialized prep (which hangs on full residual / productize PreProcess).

    [deep_binders] is the full binder string, e.g.
      "(balBefore balAfter withdrawn : Integer) (base : ScriptContext)".
    [pin_ctx_app] is the full pin-context application, e.g.
      "bank09DeepPinnedCtx balBefore balAfter withdrawn base".
    [composed_name] defaults to ["applied_" ^ id ^ "_composed"] when None.
*)
let prepared_composed_source
      ?(composed_name : string option)
      ~program
      ~deep_binders
      ~pin_ctx_app
      ~prep_fuel
      () =
  validate_theorem_generation program;
  let contract_id = program.identification.node.contract_id in
  let product_applied = "applied_" ^ lower_lean_name contract_id in
  let composed =
    match composed_name with
    | Some n -> n
    | None -> product_applied ^ "_composed"
  in
  let arg_names = strip_binder_types deep_binders in
  Printf.sprintf
    {|import Blaster
import PlutusCore.Data
import PlutusCore.UPLC
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

/-!
# Single-prep pin composition (no second `#prep_uplc`)

Product residual is prepared once in `Prepared.lean` via
`#prep_uplc %s … spendingInputs %d`.

This module defines a *composed* deep residual as the product residual
evaluated at a structure-concrete pin context. Definitional equalities:

  %s.prop args = %s.prop (pinCtx args)
  %s.exec args = %s.exec (pinCtx args)

so the product↔pin residual bridge is `rfl` (see O5.2: pin Term list =
`spendingInputs` pin ctx). Does **not** re-run specialized CEK prep under
the pin conversion fun — that second prep co-hosts poorly with productize
PreProcess (measured exit 134 / hang on full residual).

Pattern residualization (structure collapse at prep time for PropSpecDeep)
still uses a separate second-prep `PreparedDeep` in isolation workdirs.
Composition is the product-side lift/bridge path.
-/

set_option maxHeartbeats 80000000

namespace %s

/-- Composed deep residual: product `.prop` at pin context. -/
noncomputable def prop %s :=
  %s.prop (%s)

/-- Composed deep exec: product `.exec` at pin context. -/
noncomputable def exec %s :=
  %s.exec (%s)

end %s

/-- Same fuel budget as product prep (composition does not re-prepare). -/
def cabolBlasterPrepFuelComposed : Nat := %d

/-- Definitional bridge: composed prop = product prop at pin.

    Use `delta` (not bare `rfl`) so Lean does not reduce the huge product
    residual/exec body while proving the composition identity. -/
theorem %s_prop_eq_product_at_pin %s :
    %s.prop %s =
      %s.prop (%s) := by
  delta %s.prop
  exact Eq.refl _

/-- Definitional bridge: composed exec = product exec at pin. -/
theorem %s_exec_eq_product_at_pin %s :
    %s.exec %s =
      %s.exec (%s) := by
  delta %s.exec
  exact Eq.refl _
|}
    product_applied
    prep_fuel
    composed
    product_applied
    composed
    product_applied
    composed
    deep_binders
    product_applied
    pin_ctx_app
    deep_binders
    product_applied
    pin_ctx_app
    composed
    prep_fuel
    composed
    deep_binders
    composed
    arg_names
    product_applied
    pin_ctx_app
    composed
    composed
    deep_binders
    composed
    arg_names
    product_applied
    pin_ctx_app
    composed

let obligations_source_with_prep_fuel ~prep_fuel:_ ~program ~artifact_hex:_ =
  validate_theorem_generation program;
  let theorem_diagnostics =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem ->
         diagnostic_theorem_defs ~program theorem.node)
    |> String.concat "\n"
  in
  Printf.sprintf
    {|import PlutusCore.Data
import CardanoLedgerApi.V3
import CabolBlaster.Spec

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.ByteString (equalsByteString lessThanByteString lessThanEqualsByteString)

-- This module owns the named source-level theorem obligations shared by
-- `Theorems.lean` and `Diagnostics.lean`. It deliberately does not run
-- `#prep_uplc`; expensive UPLC preparation lives in `Prepared.lean`.

%s
|}
    theorem_diagnostics

let obligations_source ~program ~artifact_hex =
  obligations_source_with_prep_fuel ~prep_fuel:10000 ~program
    ~artifact_hex

let lean_source_with_prep_fuel ~prep_fuel:_ ~solver_timeout ~program ~artifact_hex:_ =
  validate_theorem_generation program;
  let contract_id = program.identification.node.contract_id in
  let applied_name = "applied_" ^ lower_lean_name contract_id in
  let theorem_text =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem ->
      theorem_source ~solver_timeout ~program applied_name theorem.node)
    |> String.concat "\n"
  in
  let paired = List.exists (fun th -> Option.is_some (companion_attempt ~program th.node))
      program.verification.node.blaster_theorems in
  let theorem_text =
    if paired then Blaster_output_proof_internal.companion_helpers ^ theorem_text
    else theorem_text
  in
  let continuing = paired || List.exists (fun th -> Option.is_some (continuation_attempt ~program th.node))
      program.verification.node.blaster_theorems in
  let theorem_text =
    if continuing then Blaster_output_proof_internal.continuation_helpers ^ theorem_text
    else theorem_text
  in
  let repeated = List.exists (fun th ->
      Option.is_some (repeated_fields_attempt ~program th.node))
      program.verification.node.blaster_theorems in
  let theorem_text =
    if repeated then Blaster_indexed_scan_internal.repeated_helpers ^ theorem_text
    else theorem_text
  in
  let theorem_text =
    if continuing || repeated || List.exists (fun th -> Option.is_some (field_update_attempt ~program th.node) ||
          Option.is_some (indexed_scan_attempt ~program th.node))
         program.verification.node.blaster_theorems
    then Blaster_indexed_scan_internal.helpers ^ theorem_text
    else theorem_text
  in
  let theorem_text =
    if List.exists (fun th -> Option.is_some (signed_scan_attempt ~program th.node))
         program.verification.node.blaster_theorems
    then "set_option maxRecDepth 12000\n"
         ^ Blaster_signed_scan_internal.helpers ^ theorem_text
    else theorem_text
  in
  let theorem_text =
    if continuing || List.exists (fun th -> Option.is_some (output_projection_attempt ~program th.node))
         program.verification.node.blaster_theorems
    then Blaster_output_proof_internal.helpers ^ theorem_text
    else theorem_text
  in
  Printf.sprintf
    {|import Blaster
import PlutusCore.Data
import PlutusCore.Data.Lemmas
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.Obligations

-- Large finite cap (not 0): bank-00-class residual elaborations can exceed
-- a fixed 2M heartbeats, but unlimited (0) hangs without a wall-clock watchdog.
set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.ByteString (equalsByteString lessThanByteString lessThanEqualsByteString)
open PlutusCore.UPLC.Utils

%s
|}
    theorem_text

let lean_source ~program ~artifact_hex =
  lean_source_with_prep_fuel ~prep_fuel:10000 ~solver_timeout:10
    ~program ~artifact_hex

let optimize_command_source ~program:_ applied_name theorem =
  let obligation_name =
    diagnostic_theorem_name theorem.theorem_name "obligation"
  in
  Printf.sprintf
    {|-- Optimized Blaster shape for CABOL theorem `%s`.
-- This command intentionally stops after Blaster's Lean optimization pass. It
-- is for inspecting the symbolic theorem shape when the full solver-backed
-- theorem does not close.
#blaster (only-optimize: 1)
  [ forall (ctx : ScriptContext),
      %s (isSuccessful (%s.prop ctx)) ctx ]
|}
    theorem.theorem_name
    obligation_name
    applied_name

let optimize_source_with_prep_fuel ~prep_fuel:_ ~program ~artifact_hex:_ =
  validate_theorem_generation program;
  let contract_id = program.identification.node.contract_id in
  let applied_name = "applied_" ^ lower_lean_name contract_id in
  let commands =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem ->
         optimize_command_source ~program applied_name theorem.node)
    |> String.concat "\n"
  in
  Printf.sprintf
    {|import Lean
import Blaster
import PlutusCore.Data
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.Obligations

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.UPLC.Utils

-- Build this module when `CabolBlaster.Theorems` fails and the optimized
-- Blaster proof shape is needed without requiring solver success.

%s
|}
    commands

let optimize_source ~program ~artifact_hex =
  optimize_source_with_prep_fuel ~prep_fuel:10000 ~program
    ~artifact_hex

let diagnostics_source_with_prep_fuel ~prep_fuel:_ ~program ~artifact_hex:_ =
  validate_theorem_generation program;
  let contract_id = program.identification.node.contract_id in
  let applied_name = "applied_" ^ lower_lean_name contract_id in
  Printf.sprintf
    {|import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.Obligations

open CardanoLedgerApi.V3
open PlutusCore.UPLC.Utils

-- This module intentionally declares no theorems. Build it with
-- `lake build CabolBlaster.Diagnostics`, then import it from a scratch
-- Lean file and evaluate `reprStr (cabolBlasterDiagnosticExecState ctx)`
-- for a concrete context when theorem proof search reports a
-- counterexample or appears fuel-bound.
--
-- `#prep_uplc` fuel bounds the generated CEK evaluator. If this module
-- returns `State.Error` for a context accepted by `pluc`, increase
-- `cabol compile --blaster-prep-fuel`. Compare the executable `.exec`
-- helpers below with `cabolBlasterDiagnosticPropSuccessful`, which uses
-- the same symbolic `.prop` evaluator that generated theorems target.

abbrev cabolBlasterDiagnosticPrepFuel : Nat := cabolBlasterPrepFuel

def cabolBlasterDiagnosticExecState (ctx : ScriptContext) :=
  %s.exec ctx

def cabolBlasterDiagnosticExecSuccessful (ctx : ScriptContext) : Prop :=
  isSuccessful (%s.exec ctx)

def cabolBlasterDiagnosticPropSuccessful (ctx : ScriptContext) : Prop :=
  isSuccessful (%s.prop ctx)
|}
    applied_name
    applied_name
    applied_name

let diagnostics_source ~program ~artifact_hex =
  diagnostics_source_with_prep_fuel ~prep_fuel:10000 ~program
    ~artifact_hex

let manifest_json_with_prep_fuel_with_profile
      ~proof_profile
      ~prep_fuel
      ~solver_timeout
      ~program
      ~uplc_file
      ~flat_file
      ~cbor_file =
  validate_theorem_generation program;
  let source_filename = program_source_filename program in
  let theorem_names =
    program.verification.node.blaster_theorems
    |> List.map (fun t -> t.node.theorem_name)
  in
  let theorem_declarations =
    program.verification.node.blaster_theorems
    |> List.map (fun t ->
         let theorem_name = t.node.theorem_name in
         let lean_name = lower_lean_name theorem_name in
         Printf.sprintf
           {|{
      "theorem": %s,
      "sourceLocation": %s,
      "module": "CabolBlaster.Theorems",
      "name": %s,
      "leanName": %s
    }|}
           (json_string theorem_name)
           (source_location_json t.loc)
           (json_string lean_name)
           (json_string lean_name))
    |> String.concat ",\n    "
  in
  let parameter_json parameter =
    Printf.sprintf
      {|{
        "name": %s,
        "usage": %s,
        "leanName": %s,
        "leanType": %s
      }|}
      (json_string parameter.blaster_parameter_name)
      (json_string
         (show_blaster_parameter_kind
            parameter.blaster_parameter_kind))
      (json_string (external_parameter_placeholder_name parameter))
      (json_string
         (lean_type_of_blaster_parameter_kind
            parameter.blaster_parameter_kind))
  in
  let source_theorems =
    program.verification.node.blaster_theorems
    |> List.map (fun t ->
         let theorem = t.node in
         let predicates =
           theorem.conclusion
           |> conclusion_predicates
           |> List.map (fun predicate ->
                json_string (show_predicate predicate))
           |> String.concat ", "
         in
         let parameters =
           theorem.theorem_parameters
           |> List.map parameter_json
           |> String.concat ", "
         in
         let for_purpose =
           match theorem.theorem_purpose with
           | Some purpose -> show_script_purpose purpose
           | None ->
               show_script_purpose
                 (named_contract_purpose program)
         in
         let purpose_source =
           match theorem.theorem_purpose with
           | Some _ -> "explicit"
           | None -> "contract-default"
         in
         Printf.sprintf
           {|{
      "theorem": %s,
      "leanName": %s,
      "leanTheorem": {
        "module": "CabolBlaster.Theorems",
        "name": %s
      },
      "diagnostics": {
        "module": "CabolBlaster.Obligations",
        "validContext": %s,
        "sourceHypotheses": %s,
        "hypotheses": %s,
        "goal": %s,
        "obligation": %s
      },
      "forPurpose": %s,
      "forPurposeSource": %s,
      "sourceLocation": %s,
      "assumeValidLedgerContext": %s,
      "assumptions": [%s],
      "parameters": [%s],
      "direction": %s,
      "conclusion": %s,
      "predicates": [%s]
    }|}
           (json_string theorem.theorem_name)
           (json_string (lower_lean_name theorem.theorem_name))
           (json_string (lower_lean_name theorem.theorem_name))
           (json_string
              (diagnostic_theorem_name theorem.theorem_name
                 "valid_context"))
           (json_string
              (diagnostic_theorem_name theorem.theorem_name
                 "source_hypotheses"))
           (json_string (diagnostic_theorem_name theorem.theorem_name "hypotheses"))
           (json_string (diagnostic_theorem_name theorem.theorem_name "goal"))
           (json_string (diagnostic_theorem_name theorem.theorem_name "obligation"))
           (json_string for_purpose)
           (json_string purpose_source)
           (source_location_json t.loc)
           (if theorem.assume_valid_context then "true" else "false")
           (if theorem.assume_valid_context then
              json_string "VALID LEDGER CONTEXT"
            else
              "")
           parameters
           (json_string (conclusion_direction theorem.conclusion))
           (json_string (show_conclusion theorem.conclusion))
           predicates)
    |> String.concat ",\n    "
  in
  let theorem_parameters =
    unique_blaster_theorem_parameters program
    |> List.map parameter_json
    |> String.concat ",\n    "
  in
  let theorem_diagnostics =
    program.verification.node.blaster_theorems
    |> List.map (fun t ->
         let theorem_name = t.node.theorem_name in
         Printf.sprintf
           {|{
      "theorem": %s,
      "sourceLocation": %s,
      "module": "CabolBlaster.Obligations",
      "validContext": %s,
      "sourceHypotheses": %s,
      "hypotheses": %s,
      "goal": %s,
      "obligation": %s
    }|}
           (json_string theorem_name)
           (source_location_json t.loc)
           (json_string (diagnostic_theorem_name theorem_name "valid_context"))
           (json_string
              (diagnostic_theorem_name theorem_name "source_hypotheses"))
           (json_string (diagnostic_theorem_name theorem_name "hypotheses"))
           (json_string (diagnostic_theorem_name theorem_name "goal"))
           (json_string (diagnostic_theorem_name theorem_name "obligation")))
    |> String.concat ",\n    "
  in
  let quoted xs =
    xs
    |> List.map json_string
    |> String.concat ", "
  in
  Printf.sprintf
    {|{
  "contract": %s,
  "purpose": %s,
  "source": %s,
  "artifacts": {
    "uplc": %s,
    "flat": %s,
    "singleCborHex": %s
  },
  "lean": {
    "toolchain": %s,
    "root": "CabolBlaster.lean",
    "rootTarget": "CabolBlaster",
    "spec": "CabolBlaster/Spec.lean",
    "prepared": "CabolBlaster/Prepared.lean",
    "obligations": "CabolBlaster/Obligations.lean",
    "theorems": "CabolBlaster/Theorems.lean",
    "diagnostics": "CabolBlaster/Diagnostics.lean",
    "optimize": "CabolBlaster/Optimize.lean",
    "buildTargets": [
      "CabolBlaster.Spec",
      "CabolBlaster.Prepared",
      "CabolBlaster.Obligations",
      "CabolBlaster.Theorems",
      "CabolBlaster.Diagnostics",
      "CabolBlaster.Optimize"
    ],
    "prepFuel": %d,
    "solverTimeoutSeconds": %d
  },
  "requirements": {
    "runner": "scripts/run_blaster_manifest.sh",
    "requiredCommands": ["lake", "git", "cvc5", "z3"],
    "nixFallback": "nix develop . --command lake",
    "wallClockTimeoutEnv": "BLASTER_LAKE_TIMEOUT_SECONDS"
  },
  "proofPreparation": {
    "recursiveUplc": %s,
    "recursiveListWalker": %s,
    "preparedPhase": %s,
    "uplcTextBytes": %d,
    "uplcTextLines": %d,
    "uplcBuiltinCount": %d
  },
  "blasterDependencies": {
    "PlutusCoreBlaster": {
      "url": "https://github.com/input-output-hk/PlutusCoreBlaster",
      "rev": %s
    },
    "CardanoLedgerApiBlaster": {
      "url": "https://github.com/input-output-hk/CardanoLedgerApiBlaster",
      "rev": %s
    },
    "Lean-blaster": {
      "url": "https://github.com/input-output-hk/Lean-blaster",
      "rev": %s
    }
  },
  "theorems": [%s],
  "theoremParameters": [%s],
  "sourceTheorems": [%s],
  "theoremDeclarations": [%s],
  "theoremDiagnostics": [%s]
}
|}
    (json_string program.identification.node.contract_id)
    (json_string (show_script_purpose (named_contract_purpose program)))
    (source_file_json source_filename)
    (json_string uplc_file)
    (json_string flat_file)
    (json_string cbor_file)
    (json_string lean_toolchain)
    prep_fuel
    solver_timeout
    (if proof_profile.recursive_uplc then "true" else "false")
    (if proof_profile.recursive_list_walker then "true" else "false")
    (json_string
       (if proof_profile.recursive_list_walker then
          "recursive-list-walker"
        else if proof_profile.recursive_uplc then
          "recursive-uplc"
        else
          "nonrecursive"))
    proof_profile.uplc_text_bytes
    proof_profile.uplc_text_lines
    proof_profile.uplc_builtin_count
    (json_string plutus_core_blaster_rev)
    (json_string cardano_ledger_api_blaster_rev)
    (json_string lean_blaster_rev)
    (quoted theorem_names)
    theorem_parameters
    source_theorems
    theorem_declarations
    theorem_diagnostics

let manifest_json_with_prep_fuel ~prep_fuel ~solver_timeout ~program
      ~uplc_file ~flat_file ~cbor_file =
  manifest_json_with_prep_fuel_with_profile
    ~proof_profile:nonrecursive_proof_preparation_profile
    ~prep_fuel ~solver_timeout ~program ~uplc_file ~flat_file ~cbor_file

let manifest_json ~program ~uplc_file ~flat_file ~cbor_file =
  manifest_json_with_prep_fuel ~prep_fuel:10000 ~solver_timeout:10
    ~program ~uplc_file ~flat_file ~cbor_file

let readme_source_with_prep_fuel_with_profile
      ~proof_profile
      ~prep_fuel
      ~solver_timeout
      ~program
      ~uplc_file
      ~flat_file
      ~cbor_file =
  validate_theorem_generation program;
  let purpose = (named_contract_purpose program) in
  let source_filename = program_source_filename program in
  let source_label =
    if source_filename = "" then "unknown source" else source_filename
  in
  let theorem_lines =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem ->
         let source = theorem.node in
         let theorem_purpose =
           Option.value source.theorem_purpose ~default:purpose
         in
         let purpose_source =
           match source.theorem_purpose with
           | Some _ -> "explicit"
           | None -> "contract default"
         in
         Printf.sprintf
           "- `%s` -> `%s` (`FOR %s`, %s, at `%s`)"
           source.theorem_name
           (lower_lean_name source.theorem_name)
           (show_script_purpose theorem_purpose)
           purpose_source
           (show_source_location theorem.loc))
    |> String.concat "\n"
  in
  let parameter_lines =
    program.verification.node.blaster_theorems
    |> List.concat_map (fun theorem ->
         let source = theorem.node in
         source.theorem_parameters
         |> List.map (fun parameter ->
              Printf.sprintf
                "- `%s` parameter `%s` (`USAGE %s`, Lean `%s : %s`)"
                source.theorem_name
                parameter.blaster_parameter_name
                (show_blaster_parameter_kind
                   parameter.blaster_parameter_kind)
                (external_parameter_placeholder_name parameter)
                (lean_type_of_blaster_parameter_kind
                   parameter.blaster_parameter_kind)))
    |> String.concat "\n"
  in
  let preparation_note =
    if proof_profile.recursive_list_walker then
      "This validator contains recursive CABOL list-walker UPLC; `CabolBlaster/Prepared.lean` records the preparation warning."
    else if proof_profile.recursive_uplc then
      "This validator contains recursive UPLC; `CabolBlaster/Prepared.lean` records the preparation warning."
    else
      "The prepared validator is nonrecursive under the current CABOL proof-preparation profile."
  in
  Printf.sprintf
    {|# CABOL Blaster Project

Contract: `%s`
Purpose: `%s`
Source: `%s`

This directory was generated from in-source CABOL `VERIFICATION DIVISION`
/ `BLASTER SECTION` theorem annotations.

## Source Theorems

%s

## Theorem Parameters

%s

## Generated Artifacts

- `%s`
- `%s`
- `%s`
- `manifest.json`
- `CabolBlaster/Spec.lean`
- `CabolBlaster/Prepared.lean`
- `CabolBlaster/Obligations.lean`
- `CabolBlaster/Theorems.lean`
- `CabolBlaster/Diagnostics.lean`
- `CabolBlaster/Optimize.lean`

## Commands

Required tools for proof builds: `lake`, `git`, `cvc5`, and `z3`.
From the CABOL repository root, `scripts/run_blaster_manifest.sh` can
fall back to `nix develop . --command lake` when ambient `lake` is
unavailable. Set `BLASTER_LAKE_TIMEOUT_SECONDS` to adjust the
per-command wall-clock timeout.

From the CABOL repository root, prefer the manifest-driven runner:

```sh
scripts/run_blaster_manifest.sh path/to/blaster-project
```

The runner reads `lean.buildTargets` from `manifest.json`, applies the
configured Lake timeout, and can fall back to the CABOL flake dev shell
when ambient `lake` is unavailable.

Inside this generated project, the equivalent raw Lake commands are:

```sh
lake update
lake build CabolBlaster.Spec
lake build CabolBlaster.Obligations
lake build CabolBlaster.Theorems
lake build CabolBlaster.Diagnostics
lake build CabolBlaster.Optimize
```

To build the package root that imports every generated module:

```sh
lake build CabolBlaster
```

Default `#prep_uplc` fuel: `%d`
Default `blaster` solver timeout: `%d` seconds

%s
UPLC text profile: `%d` bytes, `%d` lines, `%d` builtin occurrences.
|}
    program.identification.node.contract_id
    (show_script_purpose purpose)
    source_label
    (if theorem_lines = "" then "- No source theorems." else theorem_lines)
    (if parameter_lines = "" then
       "- No explicit theorem parameters."
     else
       parameter_lines)
    uplc_file
    flat_file
    cbor_file
    prep_fuel
    solver_timeout
    preparation_note
    proof_profile.uplc_text_bytes
    proof_profile.uplc_text_lines
    proof_profile.uplc_builtin_count

let readme_source_with_prep_fuel ~prep_fuel ~solver_timeout ~program
      ~uplc_file ~flat_file ~cbor_file =
  readme_source_with_prep_fuel_with_profile
    ~proof_profile:nonrecursive_proof_preparation_profile
    ~prep_fuel ~solver_timeout ~program ~uplc_file ~flat_file ~cbor_file

let readme_source ~program ~uplc_file ~flat_file ~cbor_file =
  readme_source_with_prep_fuel ~prep_fuel:10000 ~solver_timeout:10
    ~program ~uplc_file ~flat_file ~cbor_file

let hex_of_bytes bytes =
  let hex = Buffer.create (Bytes.length bytes * 2) in
  Bytes.iter
    (fun c -> Buffer.add_string hex (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents hex

let single_cbor_wrap_hex flat_bytes =
  let inner = Buffer.create (Bytes.length flat_bytes + 8) in
  Cabol_common.Cip57.cbor_bs_header inner (Bytes.length flat_bytes);
  Buffer.add_bytes inner flat_bytes;
  Buffer.to_bytes inner |> hex_of_bytes

let generate_with_prep_fuel
      ~prep_fuel
      ~solver_timeout
      ~program
      ~uplc_text
      ~flat_bytes
      ~output_dir =
  if program.verification.node.blaster_theorems = [] then
    ()
  else begin
    validate_theorem_generation program;
    ensure_dir output_dir;
    let artifacts_dir = Filename.concat output_dir "artifacts" in
    let lean_dir = Filename.concat output_dir "CabolBlaster" in
    ensure_dir artifacts_dir;
    ensure_dir lean_dir;

    let base = lower_lean_name program.identification.node.contract_id in
    let uplc_name = base ^ ".uplc" in
    let flat_name = base ^ ".flat" in
    let cbor_name = base ^ ".single-cbor.hex" in
    let uplc_path = Filename.concat artifacts_dir uplc_name in
    let flat_path = Filename.concat artifacts_dir flat_name in
    let cbor_path = Filename.concat artifacts_dir cbor_name in
    let cbor_hex = single_cbor_wrap_hex flat_bytes in
    let proof_profile = proof_preparation_profile_of_uplc_text uplc_text in

    write_text_file (Filename.concat output_dir "lakefile.lean") lakefile;
    write_text_file (Filename.concat output_dir "lean-toolchain")
      (lean_toolchain ^ "\n");
    write_text_file (Filename.concat output_dir "CabolBlaster.lean")
      root_source;
    write_text_file uplc_path uplc_text;
    write_binary_file flat_path flat_bytes;
    write_text_file cbor_path (cbor_hex ^ "\n");
    write_text_file
      (Filename.concat lean_dir "Spec.lean")
      (spec_source ~program);
    write_text_file
      (Filename.concat lean_dir "Prepared.lean")
      (prepared_source_with_prep_fuel_with_profile ~program
         ~proof_profile
         ~artifact_hex:("artifacts/" ^ cbor_name) ~prep_fuel);
    write_text_file
      (Filename.concat lean_dir "Obligations.lean")
      (obligations_source_with_prep_fuel ~program
         ~artifact_hex:("artifacts/" ^ cbor_name) ~prep_fuel);
    write_text_file
      (Filename.concat lean_dir "Theorems.lean")
      (lean_source_with_prep_fuel ~program
         ~artifact_hex:("artifacts/" ^ cbor_name) ~prep_fuel
         ~solver_timeout);
    write_text_file
      (Filename.concat lean_dir "Diagnostics.lean")
      (diagnostics_source_with_prep_fuel ~program
         ~artifact_hex:("artifacts/" ^ cbor_name) ~prep_fuel);
    write_text_file
      (Filename.concat lean_dir "Optimize.lean")
      (optimize_source_with_prep_fuel ~program
         ~artifact_hex:("artifacts/" ^ cbor_name) ~prep_fuel);
    write_text_file
      (Filename.concat output_dir "manifest.json")
      (manifest_json_with_prep_fuel_with_profile ~program
         ~proof_profile
         ~uplc_file:("artifacts/" ^ uplc_name)
         ~flat_file:("artifacts/" ^ flat_name)
         ~cbor_file:("artifacts/" ^ cbor_name)
         ~prep_fuel
         ~solver_timeout);
    write_text_file
      (Filename.concat output_dir "README.md")
      (readme_source_with_prep_fuel_with_profile ~program
         ~proof_profile
         ~uplc_file:("artifacts/" ^ uplc_name)
         ~flat_file:("artifacts/" ^ flat_name)
         ~cbor_file:("artifacts/" ^ cbor_name)
         ~prep_fuel
         ~solver_timeout)
  end

let generate ~program ~uplc_text ~flat_bytes ~output_dir =
  generate_with_prep_fuel ~prep_fuel:10000 ~solver_timeout:10
    ~program ~uplc_text ~flat_bytes ~output_dir
