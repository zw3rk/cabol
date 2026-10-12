(* EP-PASCARD — units (M1).

   [uses X] resolves to a source unit. M1: the embedded library holds
   [VestingDatumV1] (one Pascal type section in the form of LD-P2,
   embedded from [src/pascard/lib/VestingDatumV1.pasunit]; a committed
   test pins the embedded bytes equal to that file). [PlutusV3] stays an
   OCaml table in this milestone. M3 adds unit files beside the source.

   The unit wrapper ([unit …; interface … implementation end.]) is
   PROVISIONAL: the design gives no unit text. *)

open Ep_syntax

(* Byte copy of [src/pascard/lib/VestingDatumV1.pasunit]. *)
let vesting_datum_v1_source =
  "unit VestingDatumV1;\n\
   interface\n\
   type\n\
  \  VestingDatum = record\n\
  \    beneficiary: PaymentKeyHash;\n\
  \    deadline: PosixTime;\n\
  \  end;\n\
  \  AttemptCount = 0 .. 100;\n\
  \  AuthorizerIndex = 0 .. 2;\n\
  \  Authorizers = record\n\
  \    count: 0 .. 3;\n\
  \    items: array[AuthorizerIndex] of PaymentKeyHash;\n\
  \  end;\n\
   implementation\n\
   end.\n"

let vesting_datum_v1_filename = "src/pascard/lib/VestingDatumV1.pasunit"

(* --- PlutusV3 as an OCaml table (M1; M4 ships it as a unit). --- *)

type purpose =
  | Spending | Minting | Rewarding | Certifying | Voting | Proposing

let purpose_of_type_name name =
  match String.lowercase_ascii name with
  | "spendingscript" -> Some Spending
  | "mintingscript" -> Some Minting
  | "rewardingscript" -> Some Rewarding
  | "certifyingscript" -> Some Certifying
  | "votingscript" -> Some Voting
  | "proposingscript" -> Some Proposing
  | _ -> None

let purpose_type_name = function
  | Spending -> "SpendingScript"
  | Minting -> "MintingScript"
  | Rewarding -> "RewardingScript"
  | Certifying -> "CertifyingScript"
  | Voting -> "VotingScript"
  | Proposing -> "ProposingScript"

let kernel_purpose = function
  | Spending -> Cabol_kernel.Script_context.Spending
  | Minting -> Cabol_kernel.Script_context.Minting
  | Rewarding -> Cabol_kernel.Script_context.Rewarding
  | Certifying -> Cabol_kernel.Script_context.Certifying
  | Voting -> Cabol_kernel.Script_context.Voting
  | Proposing -> Cabol_kernel.Script_context.Proposing

let is_script_context name =
  String.equal (String.lowercase_ascii name) "scriptcontext"

let is_plutus_v3 unit_name =
  String.equal (String.lowercase_ascii unit_name) "plutusv3"

(* Ledger shapes, from [Cabol_common.Plutus_v3] (single source of truth
   for tags and arities). *)
let script_info_shape purpose =
  let module P = Cabol_common.Plutus_v3.ScriptInfo in
  match purpose with
  | Spending -> (P.spending_tag, 2)
  | Minting -> (P.minting_tag, 1)
  | Rewarding -> (P.rewarding_tag, 1)
  | Certifying -> (P.certifying_tag, 2)
  | Voting -> (P.voting_tag, 1)
  | Proposing -> (P.proposing_tag, 2)

(* The two locked predicates with their arities. *)
let predicate_arity name =
  match String.lowercase_ascii name with
  | "signedby" -> Some 2
  | "startsatorafter" | "startsafter" -> Some 2
  | _ -> None

(* --- Unit type environments. --- *)

type scalar = Bytes28 | Int

type field_type =
  | F_scalar of scalar
  | F_subrange of { lower : Z.t; upper : Z.t }
  | F_array of { index : string; element : field_type }
  | F_record of record_shape

and record_shape = { record_name : string; fields : (string * field_type) list }

type array_shape = {
  array_name : string;
  index_type : string;
  element : field_type;
}

type unit_env = {
  unit_name : string;
  records : record_shape list;
  subranges : (string * (Z.t * Z.t)) list;
  arrays : array_shape list;
}

type error = { message : string; at : span }

let scalar_of_nominal (d : dotted) : (scalar, error) result =
  match List.rev d.segments with
  | [ name ] -> (
      match String.lowercase_ascii name with
      | "paymentkeyhash" -> Ok Bytes28
      | "posixtime" -> Ok Int
      | _ ->
          Error
            {
              message =
                Printf.sprintf
                  "unknown type '%s': the locked surface knows \
                   PaymentKeyHash and PosixTime"
                  name;
              at = d.at;
            })
  | _ ->
      Error
        {
          message =
            Printf.sprintf "unknown type '%s'"
              (String.concat "." d.segments);
          at = d.at;
        }

(* A bare field type may name a subrange declared earlier in the same
   section ([tries: AttemptCount]); anything else scalar resolves
   through [scalar_of_nominal]. *)
let rec field_type_of_expr ~subranges (t : type_expr) :
    (field_type, error) result =
  match t with
  | Nominal d -> (
      match d.segments with
      | [ name ] -> (
          match
            List.find_opt
              (fun (n, _) ->
                String.equal (String.lowercase_ascii n)
                  (String.lowercase_ascii name))
              subranges
          with
          | Some (_, (lower, upper)) ->
              Ok (F_subrange { lower; upper })
          | None ->
              Result.map (fun s -> F_scalar s) (scalar_of_nominal d))
      | _ -> Result.map (fun s -> F_scalar s) (scalar_of_nominal d))
  | Inline_subrange { lower; upper; at = _ } ->
      Ok (F_subrange { lower; upper })
  | T_array { index; element; at = _ } -> (
      match field_type_of_expr ~subranges element with
      | Error _ as e -> e
      | Ok element_type ->
          Ok
            (F_array { index = index.text; element = element_type }))

let env_of_unit_source (u : unit_source) : (unit_env, error) result =
  let records = ref [] in
  let subranges = ref [] in
  let arrays = ref [] in
  let result =
    List.fold_left
      (fun acc decl ->
        match acc with
        | Error _ as e -> e
        | Ok () -> (
            match decl with
            | Record { name; fields } ->
                let seen = ref [] in
                let conv (fname, ftype) =
                  let key = String.lowercase_ascii fname.text in
                  if List.mem key !seen then
                    Error
                      {
                        message =
                          Printf.sprintf "duplicate field '%s'" fname.text;
                        at = fname.at;
                      }
                  else (
                    seen := key :: !seen;
                    Result.map
                      (fun ft -> (fname.text, ft))
                      (field_type_of_expr ~subranges:!subranges ftype))
                in
                let rec collect xs fields_acc =
                  match xs with
                  | [] -> Ok (List.rev fields_acc)
                  | x :: rest -> (
                      match conv x with
                      | Error _ as e -> e
                      | Ok f -> collect rest (f :: fields_acc))
                in
                (match collect fields [] with
                | Error _ as e -> e
                | Ok fs ->
                    records :=
                      !records
                      @ [ { record_name = name.text; fields = fs } ];
                    Ok ())
            | Subrange { name; lower; upper; at = _ } ->
                subranges := !subranges @ [ (name.text, (lower, upper)) ];
                Ok ()
            | Array { name; index_type; element_type; at = _ } -> (
                (* Arrays are recorded, not lowered, in M1 (M4 opens
                   traversals for the library). *)
                match field_type_of_expr ~subranges:!subranges element_type with
                | Error _ as e -> e
                | Ok element ->
                    arrays :=
                      !arrays
                      @ [
                          {
                            array_name = name.text;
                            index_type = index_type.text;
                            element;
                          };
                        ];
                    Ok ())))
      (Ok ()) u.type_decls
  in
  match result with
  | Error _ as e -> e
  | Ok () ->
      Ok
        {
          unit_name = u.unit_name.text;
          records = !records;
          subranges = !subranges;
          arrays = !arrays;
        }

let load_embedded_vesting_datum () : (unit_env, error) result =
  match
    Ep_parse.parse_unit ~file:"<embedded-VestingDatumV1>"
      vesting_datum_v1_source
  with
  | Error e -> Error { message = e.message; at = e.at }
  | Ok u -> env_of_unit_source u

let find_record (env : unit_env) name =
  List.find_opt
    (fun r -> String.equal (String.lowercase_ascii r.record_name)
        (String.lowercase_ascii name))
    env.records

let find_field (record : record_shape) name =
  let rec go index = function
    | [] -> None
    | (fname, ftype) :: rest ->
        if String.equal (String.lowercase_ascii fname)
             (String.lowercase_ascii name) then
          Some (index, ftype)
        else go (index + 1) rest
  in
  go 0 record.fields

(* --- M3 uses resolution: file beside the source, then embedded. --- *)

type resolved = Plutus_v3 | Datum_unit of unit_env

type resolve_error =
  | Unknown of { name : string; at : span }
  | Duplicate of { name : string; at : span }
  | Broken of { name : string; message : string; at : span }

let try_read_file path =
  try
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> Some (really_input_string ic (in_channel_length ic)))
  with Sys_error _ -> None

(* [None] when no file sits beside the source; [Some] carries the
   parsed environment or the breakage. *)
let load_file_unit ~dir (u : ident) : (unit_env, error) result option =
  let path = Filename.concat dir (u.text ^ ".pasunit") in
  match try_read_file path with
  | None -> None
  | Some src -> (
      match Ep_parse.parse_unit ~file:path src with
      | Error e -> Some (Error { message = e.message; at = e.at })
      | Ok unit_source ->
          if
            not
              (String.equal
                 (String.lowercase_ascii unit_source.unit_name.text)
                 (String.lowercase_ascii u.text))
          then
            Some
              (Error
                 {
                   message =
                     Printf.sprintf "unit file declares unit '%s', expected '%s'"
                       unit_source.unit_name.text u.text;
                   at = unit_source.unit_name.at;
                 })
          else Some (env_of_unit_source unit_source))

let resolve_uses ?unit_dir (uses : ident list) :
    ((string * resolved) list, resolve_error) result =
  let seen = ref [] in
  let envs = ref [] in
  let rec go = function
    | [] -> Ok (List.rev !envs)
    | (u : ident) :: rest ->
        let key = String.lowercase_ascii u.text in
        if List.mem key !seen then Error (Duplicate { name = u.text; at = u.at })
        else (
          seen := key :: !seen;
          if is_plutus_v3 u.text then (
            envs := (u.text, Plutus_v3) :: !envs;
            go rest)
          else
            let from_file =
              match unit_dir with
              | None -> None
              | Some dir -> load_file_unit ~dir u
            in
            (match from_file with
            | Some (Ok env) ->
                envs := (u.text, Datum_unit env) :: !envs;
                go rest
            | Some (Error e) ->
                Error
                  (Broken { name = u.text; message = e.message; at = e.at })
            | None ->
                if String.equal key "vestingdatumv1" then
                  match load_embedded_vesting_datum () with
                  | Error e ->
                      Error
                        (Broken
                           {
                             name = u.text;
                             message = e.message;
                             at = e.at;
                           })
                  | Ok env ->
                      envs := (u.text, Datum_unit env) :: !envs;
                      go rest
                else Error (Unknown { name = u.text; at = u.at })))
  in
  go uses
