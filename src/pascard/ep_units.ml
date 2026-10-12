(* EP-PASCARD — units (M4).

   [uses X] resolves to a source unit: a file beside the source, then
   the embedded library. The embedded library holds [VestingDatumV1]
   (one Pascal type section in the form of LD-P2) and [PlutusV3] (the
   M4 context schema); a committed test pins each embedded byte copy
   equal to its file under [src/pascard/lib/]. The M1 OCaml table is
   gone: every Plutus V3 name, tag, arity and index resolves from the
   unit text ([Ep_schema]).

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

(* Byte copy of [src/pascard/lib/PlutusV3.pasunit]. *)
let plutus_v3_source =
  "unit PlutusV3;\n\
  interface\n\
  type\n\
  \  TxOutRef = record constr 0\n\
  \    id: Bytes;\n\
  \    idx: Integer;\n\
  \  end;\n\
  \  DatumOption = variant\n\
  \    case Nothing: constr 1 ();\n\
  \    case Just: constr 0 (payload: Data);\n\
  \  end;\n\
  \  Closure = variant\n\
  \    case Open: constr 0 ();\n\
  \    case Closed: constr 1 ();\n\
  \  end;\n\
  \  Extended = variant\n\
  \    case NegInf: constr 0 ();\n\
  \    case Finite: constr 1 (t: PosixTime);\n\
  \    case PosInf: constr 2 ();\n\
  \  end;\n\
  \  Bound = record constr 0\n\
  \    point: Extended;\n\
  \    closure: Closure;\n\
  \  end;\n\
  \  ValidityRange = record constr 0\n\
  \    lower: Bound;\n\
  \    upper: Bound;\n\
  \  end;\n\
  \  TxInfo = record constr 0\n\
  \    inputs: Data;\n\
  \    referenceInputs: Data;\n\
  \    outputs: Data;\n\
  \    fee: Data;\n\
  \    mint: Data;\n\
  \    certificates: Data;\n\
  \    withdrawals: Data;\n\
  \    validity: ValidityRange;\n\
  \    signatories: list of PaymentKeyHash;\n\
  \    redeemers: Data;\n\
  \    datums: Data;\n\
  \    txId: Data;\n\
  \    votes: Data;\n\
  \    proposalProcedures: Data;\n\
  \    currentTreasuryAmount: Data;\n\
  \    treasuryDonation: Data;\n\
  \  end;\n\
  \  ScriptInfo = variant\n\
  \    case MintingScript: constr 0 (policy: Bytes);\n\
  \    case SpendingScript: constr 1 (outRef: TxOutRef; datum: DatumOption);\n\
  \    case RewardingScript: constr 2 (credential: Data);\n\
  \    case CertifyingScript: constr 3 (index: Data; certificate: Data);\n\
  \    case VotingScript: constr 4 (voter: Data);\n\
  \    case ProposingScript: constr 5 (index: Data; proposal: Data);\n\
  \  end;\n\
  \  ScriptContext = record constr 0\n\
  \    txInfo: TxInfo;\n\
  \    redeemer: Data;\n\
  \    scriptInfo: ScriptInfo;\n\
  \  end;\n\
  function SignedBy(tx: TxInfo; key: PaymentKeyHash): Boolean; primitive signatories_member(signatories);\n\
  function StartsAtOrAfter(range: ValidityRange; t: PosixTime): Boolean; primitive interval_lower(validity, Closed);\n\
  function StartsAfter(range: ValidityRange; t: PosixTime): Boolean; primitive interval_lower(validity, Closed);\n\
  implementation\n\
  end.\n"

let plutus_v3_filename = "src/pascard/lib/PlutusV3.pasunit"

(* --- The kernel-ontology bridge (the only purpose names in OCaml).

   A cast's case name maps to the kernel purpose for the envelope;
   every tag, arity, index and member name resolves from the unit
   ([Ep_schema]). The six spellings are the design's vocabulary (WO
   M2), shared with the kernel's purpose ontology. *)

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

(* --- Unit type environments. --- *)

(* M4 provisional scalars for unit field types: [Data] is any Plutus
   Data (opaque), [Bytes] any byte string, [Integer] any integer.
   Programs still know PaymentKeyHash and PosixTime only. *)
type scalar = Bytes28 | Int | Data | Bytes | Integer

type field_type =
  | F_scalar of scalar
  | F_subrange of { lower : Z.t; upper : Z.t }
  | F_array of { index : string; element : field_type }
  | F_record of record_shape
  | F_variant of variant_shape
  | F_list of field_type

and record_shape = {
  record_name : string;
  constr_tag : int;
  fields : (string * field_type) list;
}

and variant_shape = {
  variant_name : string;
  cases : variant_case_shape list;
}

and variant_case_shape = {
  case_name : string;
  case_tag : int;
  case_fields : (string * field_type) list;
  at : span;
}

type array_shape = {
  array_name : string;
  index_type : string;
  element : field_type;
}

(* M4 provisional: a unit routine signature with its prim linkage. The
   checker resolves the linkage against the unit's types. *)
type unit_routine_env = {
  routine_name : string;
  routine_params : (string * string list) list;
  routine_return : string list;
  prim_name : string;
  prim_args : (string * span) list;
  at : span;
}

type unit_env = {
  unit_name : string;
  records : record_shape list;
  variants : variant_shape list;
  subranges : (string * (Z.t * Z.t)) list;
  arrays : array_shape list;
  routines : unit_routine_env list;
}

type error = { message : string; at : span }

let scalar_of_nominal (d : dotted) : (scalar, error) result =
  match List.rev d.segments with
  | [ name ] -> (
      match String.lowercase_ascii name with
      | "paymentkeyhash" -> Ok Bytes28
      | "posixtime" -> Ok Int
      | "data" -> Ok Data
      | "bytes" -> Ok Bytes
      | "integer" -> Ok Integer
      | _ ->
          Error
            {
              message =
                Printf.sprintf
                  "unknown type '%s': the locked surface knows \
                   PaymentKeyHash, PosixTime, Data, Bytes and Integer"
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

(* A bare field type may name a subrange, record or variant declared
   earlier in the same section ([tries: AttemptCount],
   [validity: ValidityRange]); records and variants expand by value,
   so declarations read leaves first and forward references are
   refused. Anything else scalar resolves through [scalar_of_nominal]. *)
let rec field_type_of_expr ~subranges ~records ~variants (t : type_expr) :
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
          | None -> (
              match
                List.find_opt
                  (fun (r : record_shape) ->
                    String.equal
                      (String.lowercase_ascii r.record_name)
                      (String.lowercase_ascii name))
                  records
              with
              | Some record -> Ok (F_record record)
              | None -> (
                  match
                    List.find_opt
                      (fun (v : variant_shape) ->
                        String.equal
                          (String.lowercase_ascii v.variant_name)
                          (String.lowercase_ascii name))
                      variants
                  with
                  | Some variant -> Ok (F_variant variant)
                  | None ->
                      Result.map
                        (fun s -> F_scalar s)
                        (scalar_of_nominal d))))
      | _ -> Result.map (fun s -> F_scalar s) (scalar_of_nominal d))
  | Inline_subrange { lower; upper; at = _ } ->
      Ok (F_subrange { lower; upper })
  | T_array { index; element; at = _ } -> (
      match field_type_of_expr ~subranges ~records ~variants element with
      | Error _ as e -> e
      | Ok element_type ->
          Ok
            (F_array { index = index.text; element = element_type }))
  | T_list { element; at = _ } -> (
      match field_type_of_expr ~subranges ~records ~variants element with
      | Error _ as e -> e
      | Ok element_type -> Ok (F_list element_type))

let convert_routines (routines : unit_routine list) :
    (unit_routine_env list, error) result =
  let seen = ref [] in
  let rec go xs acc =
    match xs with
    | [] -> Ok (List.rev acc)
    | (r : unit_routine) :: rest ->
        let key = String.lowercase_ascii r.routine_name.text in
        if List.mem key !seen then
          Error
            {
              message =
                Printf.sprintf "duplicate routine '%s'" r.routine_name.text;
              at = r.routine_name.at;
            }
        else (
          seen := key :: !seen;
          let seen_params = ref [] in
          let rec convert_params ps params_acc =
            match ps with
            | [] -> Ok (List.rev params_acc)
            | ((p : ident), t) :: rest_ps ->
                let pkey = String.lowercase_ascii p.text in
                if List.mem pkey !seen_params then
                  Error
                    {
                      message =
                        Printf.sprintf "duplicate parameter '%s'" p.text;
                      at = p.at;
                    }
                else (
                  seen_params := pkey :: !seen_params;
                  convert_params rest_ps ((p.text, t.segments) :: params_acc))
          in
          (match convert_params r.routine_params [] with
          | Error _ as e -> e
          | Ok params -> (
              match r.routine_return.segments with
              | [ ret ]
                when String.equal (String.lowercase_ascii ret) "boolean" ->
                  go rest
                    (( {
                         routine_name = r.routine_name.text;
                         routine_params = params;
                         routine_return = r.routine_return.segments;
                         prim_name = r.prim_name.text;
                         prim_args =
                           List.map
                             (fun (a : ident) -> (a.text, a.at))
                             r.prim_args;
                         at = r.at;
                       }
                       : unit_routine_env )
                    :: acc)
              | _ ->
                  Error
                    {
                      message =
                        Printf.sprintf "routine '%s' returns Boolean"
                          r.routine_name.text;
                      at = r.routine_return.at;
                    })))
  in
  go routines []

let env_of_unit_source (u : unit_source) : (unit_env, error) result =
  let records = ref [] in
  let variants = ref [] in
  let subranges = ref [] in
  let arrays = ref [] in
  let convert_fields fields =
    let seen = ref [] in
    let conv (fname, ftype) =
      let key = String.lowercase_ascii fname.text in
      if List.mem key !seen then
        Error
          {
            message = Printf.sprintf "duplicate field '%s'" fname.text;
            at = fname.at;
          }
      else (
        seen := key :: !seen;
        Result.map
          (fun ft -> (fname.text, ft))
          (field_type_of_expr ~subranges:!subranges ~records:!records
             ~variants:!variants ftype))
    in
    let rec collect xs fields_acc =
      match xs with
      | [] -> Ok (List.rev fields_acc)
      | x :: rest -> (
          match conv x with
          | Error _ as e -> e
          | Ok f -> collect rest (f :: fields_acc))
    in
    collect fields []
  in
  let result =
    List.fold_left
      (fun acc decl ->
        match acc with
        | Error _ as e -> e
        | Ok () -> (
            match decl with
            | Record { name; constr_tag; fields } -> (
                match convert_fields fields with
                | Error _ as e -> e
                | Ok fs ->
                    records :=
                      !records
                      @ [
                          {
                            record_name = name.text;
                            constr_tag;
                            fields = fs;
                          };
                        ];
                    Ok ())
            | Variant { name; cases; at = _ } ->
                let seen_cases = ref [] in
                let seen_tags = ref [] in
                let rec collect_cases xs cases_acc =
                  match xs with
                  | [] -> Ok (List.rev cases_acc)
                  | (case : variant_case) :: rest -> (
                      let key = String.lowercase_ascii case.case_name.text in
                      if List.mem key !seen_cases then
                        Error
                          {
                            message =
                              Printf.sprintf "duplicate case '%s'"
                                case.case_name.text;
                            at = case.case_name.at;
                          }
                      else if List.mem case.constr_tag !seen_tags then
                        Error
                          {
                            message =
                              Printf.sprintf
                                "duplicate constructor tag %d in variant \
                                 '%s'"
                                case.constr_tag name.text;
                            at = case.case_name.at;
                          }
                      else (
                        seen_cases := key :: !seen_cases;
                        seen_tags := case.constr_tag :: !seen_tags;
                        (match convert_fields case.payload with
                        | Error _ as e -> e
                        | Ok fs ->
                            collect_cases rest
                              (( {
                                   case_name = case.case_name.text;
                                   case_tag = case.constr_tag;
                                   case_fields = fs;
                                   at = case.at;
                                 }
                                 : variant_case_shape )
                              :: cases_acc))))
                in
                (match collect_cases cases [] with
                | Error _ as e -> e
                | Ok shapes ->
                    variants :=
                      !variants
                      @ [
                          {
                            variant_name = name.text;
                            cases = shapes;
                          };
                        ];
                    Ok ())
            | Subrange { name; lower; upper; at = _ } ->
                subranges := !subranges @ [ (name.text, (lower, upper)) ];
                Ok ()
            | Array { name; index_type; element_type; at = _ } -> (
                (* Arrays are recorded, not lowered. *)
                match
                  field_type_of_expr ~subranges:!subranges ~records:!records
                    ~variants:!variants element_type
                with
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
  | Ok () -> (
      match convert_routines u.routines with
      | Error _ as e -> e
      | Ok routines ->
          Ok
            {
              unit_name = u.unit_name.text;
              records = !records;
              variants = !variants;
              subranges = !subranges;
              arrays = !arrays;
              routines;
            })

let load_embedded_vesting_datum () : (unit_env, error) result =
  match
    Ep_parse.parse_unit ~file:"<embedded-VestingDatumV1>"
      vesting_datum_v1_source
  with
  | Error e -> Error { message = e.message; at = e.at }
  | Ok u -> env_of_unit_source u

let load_embedded_plutus_v3 () : (unit_env, error) result =
  match Ep_parse.parse_unit ~file:"<embedded-PlutusV3>" plutus_v3_source with
  | Error e -> Error { message = e.message; at = e.at }
  | Ok u -> env_of_unit_source u

let find_record (env : unit_env) name =
  List.find_opt
    (fun r -> String.equal (String.lowercase_ascii r.record_name)
        (String.lowercase_ascii name))
    env.records

let find_variant (env : unit_env) name =
  List.find_opt
    (fun (v : variant_shape) ->
      String.equal (String.lowercase_ascii v.variant_name)
        (String.lowercase_ascii name))
    env.variants

let find_routine (env : unit_env) name =
  List.find_opt
    (fun (r : unit_routine_env) ->
      String.equal (String.lowercase_ascii r.routine_name)
        (String.lowercase_ascii name))
    env.routines

let find_case (variant : variant_shape) name =
  List.find_opt
    (fun (c : variant_case_shape) ->
      String.equal (String.lowercase_ascii c.case_name)
        (String.lowercase_ascii name))
    variant.cases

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

(* --- M4 uses resolution: file beside the source, then embedded. --- *)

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

let load_embedded key : (unit_env, error) result option =
  if String.equal key "vestingdatumv1" then Some (load_embedded_vesting_datum ())
  else if String.equal key "plutusv3" then Some (load_embedded_plutus_v3 ())
  else None

let resolve_uses ?unit_dir (uses : ident list) :
    ((string * unit_env) list, resolve_error) result =
  let seen = ref [] in
  let envs = ref [] in
  let rec go = function
    | [] -> Ok (List.rev !envs)
    | (u : ident) :: rest ->
        let key = String.lowercase_ascii u.text in
        if List.mem key !seen then Error (Duplicate { name = u.text; at = u.at })
        else (
          seen := key :: !seen;
          let from_file =
            match unit_dir with
            | None -> None
            | Some dir -> load_file_unit ~dir u
          in
          (match from_file with
          | Some (Ok env) ->
              envs := (u.text, env) :: !envs;
              go rest
          | Some (Error e) ->
              Error (Broken { name = u.text; message = e.message; at = e.at })
          | None -> (
              match load_embedded key with
              | Some (Ok env) ->
                  envs := (u.text, env) :: !envs;
                  go rest
              | Some (Error e) ->
                  Error
                    (Broken { name = u.text; message = e.message; at = e.at })
              | None -> Error (Unknown { name = u.text; at = u.at }))))
  in
  go uses

(* Routine names declared by a unit, for predicate resolution. *)
let routine_names (env : unit_env) : string list =
  List.map (fun (r : unit_routine_env) -> r.routine_name) env.routines

(* The embedded context record name and script-info case names, for
   dispatch (which reads the embedded schema; see [Ep_compile]). *)
let embedded_context_names () : (string * string list) option =
  match load_embedded_plutus_v3 () with
  | Error _ -> None
  | Ok env -> (
      let is_context (r : record_shape) =
        match r.fields with
        | [ (_, F_record _); _; (_, F_variant _) ] -> true
        | _ -> false
      in
      match List.find_opt is_context env.records with
      | None -> None
      | Some ctx -> (
          match ctx.fields with
          | [ _; _; (_, F_variant si) ] ->
              Some
                ( ctx.record_name,
                  List.map
                    (fun (c : variant_case_shape) -> c.case_name)
                    si.cases )
          | _ -> None))
