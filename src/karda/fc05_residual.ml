(** FC05's bounded claim/cancel fixture residual bridge.

    FAM-1 retirement (ADDENDUM 12(3)(7), lane 90 r30 B3): the FC05
    canonical surface is deleted. Every entry refuses with the located
    KARD-SURFACE-RETIRED diagnostic naming the locked forward surface,
    so no older-surface artifact ships through any entry. Result-typed
    entries return [Error]; pure projections raise {!Typed.Refuse}.
    [artifact] stays abstract and unconstructible: the only former
    constructors, [lower_source] (via {!Fc05.lower_source}) and
    [compile], never produce a value. *)

module S = Syntax
module T = Typed

type output = {
  address : Cabol_kernel.Credential.address;
  value : Cabol_kernel.Value.t;
}

type fixture = {
  outputs : output list;
  signers : Cabol_kernel.Types.Pub_key_hash.t list;
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  custodian : Cabol_kernel.Types.Pub_key_hash.t;
  amount : Z.t;
  deadline : Z.t;
  validity_from : Z.t;
  action : string;
}

type checked_plan = Fc05.checked_plan
type error = Typed.error
type artifact

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let retired_message =
  "this source uses the retired FC05 canonical surface (a canonical \
   claim/cancel program for the flagship residual route). Karda's one \
   forward surface is the locked module form: an imports: header, a \
   policy lambda over checked values, the purpose combinator for the \
   script's purpose, and a PlutusV3.exportValidator entry. Rewrite \
   the policy on the locked surface, keeping the accept/reject \
   verdicts; a payment key hash spells 0x followed by 56 hex \
   characters (FAM-2)."

let retired_error =
  { T.code = "KARD-SURFACE-RETIRED"; span = point; message = retired_message }

let refuse () = raise (T.Refuse retired_error)

let string_of_error error =
  Printf.sprintf "%s %s: %s" error.T.code
    (S.string_of_span error.T.span) error.T.message

let lower_source ~output_guard_id ~signer_guard_id ~output_source ~signer_source
    ~output_maximum ~signer_maximum source =
  Fc05.lower_source ~output_guard_id ~signer_guard_id ~output_source ~signer_source
    ~output_maximum ~signer_maximum source

let checked _value = refuse ()
let array_plan _value = refuse ()
let source_span _value = refuse ()
let fixture _value = refuse ()
let output_pairs _value = refuse ()
let signer_pairs _value = refuse ()
let action_tag _value = refuse ()
let cps_program _value = refuse ()
let input _value = refuse ()
let outcome _value = refuse ()
let checked_bound _checked _name = refuse ()
let eval_reference _checked _fixture = Error retired_error
let eval_array_ir _checked _fixture = Error retired_error

let compile_with ?requested_optimization:_ ?config:_ ~path:_ ~checked:_
    _fixture =
  Error retired_error

let compile ?config:_ ~path:_ ~checked:_ _fixture = Error retired_error
let eval_residual _artifact = Error retired_error
