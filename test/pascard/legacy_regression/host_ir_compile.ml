(** Test-only retired host-IR compile entries (lane 88 r26).

    Moved verbatim from src/pascard/product_compile.ml when the retired
    host-IR surface left the installed cabol.pascard library
    (ADDENDUM 12(3)(7) dedicated deletion lane): host-AST schema helpers,
    [compile_program*], the [compile_cardano_plan] residual dispatch,
    purpose stamping, fixture builders/evaluators and the recursive-sum
    surface path. In-tree tests link this module; nothing installed
    depends on it. *)

open Cabol_backend

let language_id = Cabol_pascard.Pascard.language_id

let language_version = Cabol_pascard.Pascard.language_version

let default_config () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id;
    language_version;
    compiler_version = "pascard-dev";
    deterministic_seed = "pascard-smoke";
    emit_source_map = true;
  }

(** Surface schema → kernel [Schema.t] (field order preserved). *)
let schema_to_kernel (s : Ast.schema_decl) : Cabol_kernel.Schema.t =
  Cabol_kernel.Schema.make ~name:s.schema_name ~version:s.schema_version
    ~fields:
      (List.map
         (fun (name, typ) -> { Cabol_kernel.Schema.name; typ })
         s.fields)

let schema_fingerprint (p : Ast.program) : string option =
  match p.schema with
  | None -> None
  | Some s ->
      Some
        (Cabol_kernel.Schema.content_fingerprint (schema_to_kernel s))

(** Host fingerprint of a [Record] or [Subrange] type decl (same KERN-007a
    encoding as schema). Exact public shape — no optional [types]. *)
let record_type_fingerprint (td : Ast.type_decl) : string option =
  match td with
  | Ast.Enum _ | Ast.Variant _ -> None
  | Ast.Subrange { name; lower; upper; _ } ->
      let s =
        {
          Ast.schema_name = name;
          schema_version = 1;
          fields =
            [ ("_subrange", Z.to_string lower ^ ".." ^ Z.to_string upper) ];
        }
      in
      Some
        (Cabol_kernel.Schema.content_fingerprint (schema_to_kernel s))
  | Ast.Record { name; fields } ->
      let s =
        {
          Ast.schema_name = name;
          schema_version = 1;
          fields;
        }
      in
      Some
        (Cabol_kernel.Schema.content_fingerprint (schema_to_kernel s))

(** Like [record_type_fingerprint], but resolves nominal field types through
    [types] (Subrange bounds fold into the fingerprint). Additive. *)
let record_type_fingerprint_in_program ~types (td : Ast.type_decl) :
    string option =
  let resolve_field_typ tname =
    let rec find = function
      | [] -> tname
      | Ast.Subrange { name; lower; upper; _ } :: _
        when String.equal name tname ->
          Printf.sprintf "%s[%s..%s]" name (Z.to_string lower)
            (Z.to_string upper)
      | _ :: rest -> find rest
    in
    find types
  in
  match td with
  | Ast.Enum _ | Ast.Variant _ -> None
  | Ast.Subrange _ as td -> record_type_fingerprint td
  | Ast.Record { name; fields } ->
      let fields =
        List.map (fun (n, t) -> (n, resolve_field_typ t)) fields
      in
      let s =
        {
          Ast.schema_name = name;
          schema_version = 1;
          fields;
        }
      in
      Some
        (Cabol_kernel.Schema.content_fingerprint (schema_to_kernel s))

(** Tag list for enum/variant type decls (None for records / subranges). *)
let type_tags (td : Ast.type_decl) : string list option =
  match td with
  | Ast.Enum { tags; _ } | Ast.Variant { tags; _ } -> Some tags
  | Ast.Record _ | Ast.Subrange _ -> None

(** Attach default stub spending view on program metadata (not CPS). *)
let with_default_spending_view (prog : Ast.program) : Ast.program =
  { prog with spending_view = Some (default_spending_view ()) }

(** Accessor for [prog.spending_view]. *)
let program_spending_view (prog : Ast.program) :
    Cabol_kernel.Spending.spending_view option =
  prog.spending_view

(** Attach host redeemer tag metadata (not CPS / not Plutus Data). *)
let with_redeemer (tag : Ast.redeemer_tag) (prog : Ast.program) : Ast.program =
  { prog with redeemer = Some tag }

(** Accessor for [prog.redeemer]. *)
let program_redeemer (prog : Ast.program) : Ast.redeemer_tag option =
  prog.redeemer

(** DEF-H-07: source-wins purpose precedence, matching the v2 convention
    ([V2_teaching_core.effective_purpose] / [Canonical_v2]): a program that
    declares a purpose keeps it regardless of any [~purpose] override; the
    override applies only when the program declares none. Omitting [~purpose]
    on a purpose-less program still defaults to [Some Spending], and an
    explicit [~purpose:None] still means "no purpose". *)

let effective_purpose ?purpose (prog : Ast.program) :
    Cabol_kernel.Script_context.purpose option =
  match prog.purpose with
  | Some declared -> Some declared
  | None -> (
      match purpose with
      | None -> Some Cabol_kernel.Script_context.Spending
      (* Match [Some] explicitly so the optional keeps its declared
         [?purpose : purpose option] shape (passed [~purpose:None] must
         stay distinguishable from an omitted override). *)
      | Some override -> override)

(* EP-PASCARD M2: the one old-route fix. A written purpose is enforced
   on a ledger-targeted program: the gate prefix proves the stated
   ScriptInfo shape, so the artifact checks it instead of ignoring its
   argument. The [plutus …] line is part of the WO's state; teaching
   scalars without it (and undeclared programs) keep prior behavior.
   Lane 63: one fused gate proves tag, arity and payload in a single
   walk (instead of the tag gate composed with the shared payload
   gate). Param-less programs stay unchanged; otherwise the gate runs on
   the first program parameter, so a wrong-tagged ScriptInfo never
   reaches the payload projection. Every malformed ScriptInfo ends in
   the error term. The menhir route refuses [--unchecked], so the
   wrapper is unconditional. *)
let gate_written_purpose prog cps =
  match (prog.Ast.purpose, prog.Ast.target) with
  | Some declared, Some _ ->
      let purpose = Purpose_gate.of_kernel_purpose declared in
      (match cps.Cabol_cps.Cps_ast.params with
      | [] -> cps
      | context_var :: _ ->
          let sp =
            Cps_builder.synthetic_span ~filename:"purpose-gate" ()
          in
          {
            cps with
            Cabol_cps.Cps_ast.body =
              Purpose_gate.gate_term_core ~sp ~context_var
                ~reject:
                  (Printf.sprintf "pascard: malformed %s ScriptInfo payload"
                     (Cabol_kernel.Script_context.purpose_to_string declared))
                ~reject_tag:
                  (Printf.sprintf
                     "pascard: the ScriptContext purpose does not match the \
                      declared %s gate"
                     (Cabol_kernel.Script_context.purpose_to_string declared))
                ~purpose ~payload:true ~spent_ref:None
                  ?reject_term_opt:None
                  ~body:cps.Cabol_cps.Cps_ast.body;
          })
  | Some _, None | None, _ -> cps

let compile_cardano_plan_with ?requested_optimization ?config ?filename ?output_file ?source ?plutus_primary
    (plan : Lower.cardano_plan) : Compile.compile_outcome =
  match plan with
  | Lower.Scalar { signers; deadline; paid } ->
      Cabol_backend.Residual_sc_pred.compile_residual_sc_legs_with ?requested_optimization ~signers
        ?deadline ?paid ()
  | Lower.Threshold { threshold; authorized } ->
      Cabol_backend.Residual_sc_pred.compile_signer_count_ge_with ?requested_optimization ~authorized
        ~threshold ()
  | Lower.Always_accept ->
      (* Still a residual, and still gated: compile_accept_all goes through
         compile_program, so the program reads the ScriptContext and refuses a
         non-Spending purpose. It imposes no condition of its own. *)
      Cabol_backend.Residual_sc_pred.compile_accept_all_with ?requested_optimization ()
  | Lower.Redeemer { message; sha256; signers } -> (
      (* Hex is validated here rather than in the grammar so the error names
         the policy, not the token. adv0821 S6: validation returns a located
         diagnostic instead of raising — the public [compile_program] must
         never raise on bad input, and the old route escaped as raw
         [Invalid_argument]/[Failure("int_of_string")] on odd-length and
         non-hex digests alike. *)
      match Option.bind sha256 (fun hex -> Residual_line_dsl.decode_hex hex) with
      | None when sha256 <> None ->
          {
            artifacts = None;
            diagnostics =
              [
                Diagnostic.error ~code:"PC-LOWER"
                  ~message:
                    (Printf.sprintf
                       "PasCard lower: require-tx-redeemer-sha256 digest %S is \
                        not valid hex (expected an even number of hexadecimal \
                        digits)"
                       (Option.value sha256 ~default:""))
                  ~language_id ~origin:Diagnostic.Lowering ();
              ];
          }
      | digest ->
          (* Same names the line-scanner route used, so the structured route
             emits a byte-identical artifact. The lowering IS the same -- both
             build the same Fragment legs -- so a differing artifact here
             would be a naming artefact masquerading as independent lowering,
             and would pollute the one signal that tracks real frontend
             independence. *)
          Cabol_backend.Residual_sc_pred.compile_redeemer_legs_with ?requested_optimization
            ~scope_name:"pascard-fc02-redeemer" ~accept_site:"fc02-accept"
            ~signer_site:"fc02-signer"
            ~message_site:"fc02-redeemer" ~digest_site:"fc06-hashlock"
            ?message ?digest ~signers ())
  | Lower.Minting { authority; mints_one } ->
      (* Same names the line-scanner route used, for the same reason as the
         redeemer legs: the lowering is identical, so the artifact must be. *)
      Cabol_backend.Residual_sc_pred.compile_minting_legs_with ?requested_optimization
        ~scope_name:"pascard-fc04-mint" ~accept_site:"fc04-accept"
        ~mint_site:"fc04-mint-one" ~authority_site:"fc04-authority"
        ~mint_one:mints_one ?authority ()
  | Lower.Datum_bound { beneficiary; deadline } ->
      Datum_bound.compile_with ?requested_optimization ~beneficiary ~deadline ()
  | Lower.Script_record { purpose; target; redeemer; signer; validity; gated } ->
      (* The declared purpose/target are facts about the program, not
         overrides: [compile_program] routes here before the legacy
         Spending-only check, because a minting record-surface program
         (redeemer + signer legs) is exactly the composition the backend's
         outermost-purpose rule exists for. [gated] says the m8 narrowing
         surface compiled this plan — there the narrowed variant, stated
         by [with ctx.script as … do], is the gate. *)
      (match (filename, source) with
      | Some filename, Some source ->
          Script_record.compile_with_source_config ?requested_optimization ?config ~purpose ~target
            ~redeemer ~gated ~signer ~validity ~filename
            ~output_file:(Option.value output_file ~default:"out.uplc") ~source
            ~plutus_primary:(Option.value plutus_primary
              ~default:(Script_record.default_plutus_primary ~filename)) ()
      | _ ->
          Script_record.compile_with_source_config ?requested_optimization ?config ~purpose ~target
            ~redeemer ~gated ~signer ~validity
            ~filename:"pascard-script-record.pascard" ~output_file:"out.uplc" ~source:""
            ~plutus_primary:(Script_record.default_plutus_primary ~filename:"pascard-script-record.pascard") ())

(* adv0821 S3: the typed-surface FC01/FC03 fast-path dispatch used to live
   here — [extract_typed_fc01]/[extract_typed_fc03] (admission of the exact
   fixture literals ben/1000/40 and 2-of-a1,a2,a3), [wirth_lexer_envelope],
   the candidate predicates, and [compile_typed_fc01]/[compile_typed_fc03].
   It was a recognizer keyed on literal fixture VALUES tried BEFORE the
   general compiler. The general route provably compiles the same shapes to
   byte-identical artifacts (same [Lower] plan, same [compile_cardano_plan]
   tail), so the dispatch — and with it this fixture-value matching — is
   deleted; the typed surface itself remains tested in
   [test_p3_surface_core] and drives the V2 route via [Canonical_v2]. *)

(** Map the source-declared target onto the backend's spelling. *)
let compile_cardano_plan ?config ?filename ?output_file ?source ?plutus_primary __p1 =
  compile_cardano_plan_with ?config ?filename ?output_file ?source ?plutus_primary __p1

let backend_target_of (t : Ast.target_version) : Backend_config.target =
  match t with
  | Ast.Cardano_uplc_v1 -> Backend_config.Cardano_uplc_v1
  | Ast.Cardano_uplc_v2 -> Backend_config.Cardano_uplc_v2
  | Ast.Cardano_uplc_v3 -> Backend_config.Cardano_uplc_v3

(** R3 mint wave: the purpose law for a [Lower.Minting] plan. A Minting plan
    IS a minting validator — its fragments read ScriptInfo's own policy id
    (identity from context, FAM-2) and TxInfo's mint Value, and the emitted
    S-02 guard is the Minting shape — so a DECLARED [purpose minting]
    program compiles, and a declared non-minting purpose refuses with the
    minting law named (previously the generic Spending-only gate refused
    the declared-minting spelling while the undeclared one compiled, the
    wrong way round). A program with NO declared purpose keeps the legacy
    teaching posture pinned by test_adv0821_s2 (the undeclared
    fixture-residual route stamps Minting at runtime and stays fail-closed
    under any other ScriptInfo). *)
let minting_plan_purpose_ok ?purpose (prog : Ast.program) :
    (unit, string) result =
  let effective = effective_purpose ?purpose prog in
  match (prog.Ast.purpose, effective) with
  | Some Cabol_kernel.Script_context.Minting, _ -> Ok ()
  | None, (Some Cabol_kernel.Script_context.Spending | Some Cabol_kernel.Script_context.Minting)
    ->
      Ok ()
  | _ ->
      Error
        (Printf.sprintf
           "PasCard lower: minting legs state a minting policy, but the \
            effective purpose is %s; mint views are minting-only (declare \
            'purpose minting' — PAS-11)"
           (match effective with
            | Some p -> Cabol_kernel.Script_context.purpose_to_string p
            | None -> "undeclared"))

(** The refusal a declared V1/V2 target earns on routes that cannot thread
    a [Backend_config] (the shared residual builders compile V3 themselves).
    Same code, message, and help the backend itself emits from
    [compile_from_cps], so a source sees one refusal, not two. *)
let unsupported_target_outcome (t : Ast.target_version) :
    Compile.compile_outcome =
  {
    artifacts = None;
    diagnostics =
      [
        Diagnostic.error ~code:"BE-E011"
          ~message:
            (Printf.sprintf
               "%s is not supported; this backend compiles Plutus V3 only"
               (Backend_config.string_of_target (backend_target_of t)))
          ~notes:
            [
              "V3 passes a single ScriptContext argument, with the datum \
               inside the Spending variant of ScriptInfo; V1 and V2 pass the \
               datum and redeemer as separate arguments.";
            ]
          ~help:"declare Plutus V3 in the source, or target a V3 ledger"
          ~origin:Diagnostic.Backend ~language_id ();
      ];
  }

(** Compile a host [Ast.program] through [Lower.lower_program]. Ordinary plans
    continue through [Compile.compile_from_cps] under [No_fields]; canonical
    Cardano plans route to the shared residual predicate builders.

    On lower failure, returns [artifacts = None] with a single Error
    diagnostic (code [PC-LOWER]). Purpose stamp: program field (default
    [Spending]) unless [~purpose] overrides. A declared [plutus v1|v2]
    target is threaded into the config on the CPS route and refused with
    [BE-E011] everywhere else — the seam has to be observable, or the
    declaration would be decorative.

    Like [compile_program], but threads source path / text for residual
    source-map sites (OX-E10 script-record). *)
let compile_program_with_source_located_with ?requested_optimization ?config ?purpose ~filename ?output_file
    ~source ~(plutus_primary : Diagnostic.loc) (prog : Ast.program) :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  match Lower.lower_program prog with
  | Error msg ->
      {
        artifacts = None;
        diagnostics =
          [
            Diagnostic.error ~code:"PC-LOWER" ~message:msg ~language_id
              ~origin:Diagnostic.Lowering ();
          ];
      }
  | Ok (Lower.Cps cps) ->
      let purpose = effective_purpose ?purpose prog in
      let cps = gate_written_purpose prog cps in
      let input = make_input ~purpose cps in
      let config =
        match prog.target with
        | Some t ->
            { config with Backend_config.target = backend_target_of t }
        | None -> config
      in
      Compile.compile_from_cps ?requested_optimization config input
  | Ok (Lower.Cardano plan) -> (
      match plan with
      | Lower.Script_record _ ->
          compile_cardano_plan_with ~config ?requested_optimization ~filename ?output_file ~source
            ~plutus_primary plan
      | _ -> (
          match prog.target with
          | Some ((Ast.Cardano_uplc_v1 | Ast.Cardano_uplc_v2) as t) ->
              unsupported_target_outcome t
          | _ -> (
              match plan with
              | Lower.Minting _ -> (
                  (* R3 mint wave: the minting legs carry their own purpose
                     law ([minting_plan_purpose_ok]) — a declared minting
                     purpose compiles, a declared foreign one refuses
                     naming the law, and the undeclared legacy posture is
                     unchanged. *)
                  match minting_plan_purpose_ok ?purpose prog with
                  | Ok () ->
                      compile_cardano_plan_with ~config ?requested_optimization ~filename ?output_file
                        ~source plan
                  | Error msg ->
                      {
                        artifacts = None;
                        diagnostics =
                          [
                            Diagnostic.error ~code:"PC-LOWER" ~message:msg
                              ~language_id ~origin:Diagnostic.Lowering ();
                          ];
                      })
              | _ ->
                  if
                    effective_purpose ?purpose prog
                    <> Some Cabol_kernel.Script_context.Spending
                  then
                    {
                      artifacts = None;
                      diagnostics =
                        [
                          Diagnostic.error ~code:"PC-LOWER"
                            ~message:
                              "PasCard lower: canonical residual Cardano \
                               predicates require effective purpose Some Spending"
                            ~language_id ~origin:Diagnostic.Lowering ();
                        ];
                    }
                  else
                    compile_cardano_plan_with ~config ?requested_optimization ~filename ?output_file ~source
                      plan)))

(** Like [compile_program], but threads source path / text for residual
    source-map sites (OX-E10 script-record). Pre-review public signature. *)
let compile_program_with_source_located ?config ?purpose ~filename ?output_file ~source ~plutus_primary __p1 =
  compile_program_with_source_located_with ?config ?purpose ~filename ?output_file ~source ~plutus_primary __p1

let compile_program_with_source_with ?requested_optimization ?config ?purpose ~filename ?output_file ~source
    (prog : Ast.program) : Compile.compile_outcome =
  compile_program_with_source_located_with ?requested_optimization ?config ?purpose ~filename ?output_file
    ~source
    ~plutus_primary:
      {
        Diagnostic.filename;
        line_start = 1;
        line_end = 1;
        col_start = 1;
        col_end = 2;
      }
    prog

let compile_program_with_source ?config ?purpose ~filename ?output_file ~source __p1 =
  compile_program_with_source_with ?config ?purpose ~filename ?output_file ~source __p1

let compile_program_with ?requested_optimization ?config ?purpose (prog : Ast.program) :
    Compile.compile_outcome =
  (* Bare compile keeps HEAD behavior: no source path / text threaded. *)
  let config = Option.value config ~default:(default_config ()) in
  match Lower.lower_program prog with
  | Error msg ->
      {
        artifacts = None;
        diagnostics =
          [
            Diagnostic.error ~code:"PC-LOWER" ~message:msg
              ~language_id ~origin:Diagnostic.Lowering ();
          ];
      }
  | Ok (Lower.Cps cps) ->
      let purpose = effective_purpose ?purpose prog in
      let cps = gate_written_purpose prog cps in
      let input = make_input ~purpose cps in
      let config =
        match prog.target with
        | Some t ->
            { config with Backend_config.target = backend_target_of t }
        | None -> config
      in
      Compile.compile_from_cps ?requested_optimization config input
  | Ok (Lower.Cardano plan) -> (
      match plan with
      | Lower.Script_record _ -> compile_cardano_plan_with ~config ?requested_optimization plan
      | _ -> (
          match prog.target with
          | Some ((Ast.Cardano_uplc_v1 | Ast.Cardano_uplc_v2) as t) ->
              unsupported_target_outcome t
          | _ -> (
              match plan with
              | Lower.Minting _ -> (
                  (* R3 mint wave: same minting purpose law as the
                     source-threaded route above. *)
                  match minting_plan_purpose_ok ?purpose prog with
                  | Ok () -> compile_cardano_plan_with ~config ?requested_optimization plan
                  | Error msg ->
                      {
                        artifacts = None;
                        diagnostics =
                          [
                            Diagnostic.error ~code:"PC-LOWER" ~message:msg
                              ~language_id ~origin:Diagnostic.Lowering ();
                          ];
                      })
              | _ ->
                  if
                    effective_purpose ?purpose prog
                    <> Some Cabol_kernel.Script_context.Spending
                  then
                    {
                      artifacts = None;
                      diagnostics =
                        [
                          Diagnostic.error ~code:"PC-LOWER"
                            ~message:
                              "PasCard lower: canonical residual Cardano \
                               predicates require effective purpose Some Spending"
                            ~language_id ~origin:Diagnostic.Lowering ();
                        ];
                    }
                  else compile_cardano_plan_with ~config ?requested_optimization plan)))

let compile_program ?config ?purpose __p1 =
  compile_program_with ?config ?purpose __p1

let program_backend_input ?purpose (prog : Ast.program) :
    (Backend_input.t, string) result =
  match Lower.to_cps prog with
  | Error msg -> Error msg
  | Ok cps -> Ok (make_input ~purpose:(effective_purpose ?purpose prog) cps)

(** Stable code for the fixture-residual warning (W5-016 / PASC-FIXTURE-RESIDUAL).

    [with_sc_fixture] / [eval_with_sc_fixture] inject fixture scalars as flat
    host [Let] int bindings — the host injects flat ints directly, this is
    {e not} pure surface [Data] residual alone (use [eval_with_sc_data_project]
    for the SC-Data-projected path). The warning makes that residual-honesty
    distinction observable on the compile outcome diagnostics. *)
let fixture_residual_warning_code = "PASC-FIXTURE-RESIDUAL"

(** Human-readable fixture-residual warning message (W5-016). Mentions
    [with_sc_fixture] / fixture-residual mode by name. *)
let fixture_residual_warning_message : string =
  "fixture-residual mode: with_sc_fixture injects flat host int bindings; \
   this is not pure surface ScriptContext Data residual alone \
   (use eval_with_sc_data_project for the SC-Data-projected path)"

(** Build the stable [PASC-FIXTURE-RESIDUAL] Warning diagnostic emitted by
    the [with_sc_fixture] / [eval_with_sc_fixture*] paths. *)
let fixture_residual_warning : Diagnostic.t =
  Diagnostic.warning ~code:fixture_residual_warning_code
    ~message:fixture_residual_warning_message
    ~help:
      "remove with_sc_fixture for a pure surface program, or accept this \
       residual-injection mode for host-bound scalars"
    ~origin:Diagnostic.Lowering ~language_id ()

(** [true] iff [diags] carries the fixture-residual Warning (W5-016).
    Queryable from tests after [eval_with_sc_fixture] /
    [eval_with_sc_fixture_data]. *)
let has_fixture_residual_warning (diags : Diagnostic.t list) : bool =
  List.exists
    (fun d ->
      d.Diagnostic.severity = Diagnostic.Warning
      && String.equal d.Diagnostic.code fixture_residual_warning_code)
    diags

(** Append the fixture-residual warning to a compile outcome's diagnostics
    (W5-016). Warnings never change [artifacts]; they only annotate the
    outcome so callers/tests can observe fixture-residual mode. *)
let with_fixture_residual_warning (out : Compile.compile_outcome) :
    Compile.compile_outcome =
  { out with diagnostics = out.diagnostics @ [ fixture_residual_warning ] }

(** Inject [Sc_fixture.flat_int_params] as nested [Let] bindings (outermost
    last param first) so residual Require can see fixture scalars. Also
    attaches spending_view when fixture is Spending. *)
let with_sc_fixture (fx : Cabol_kernel.Sc_fixture.t) (prog : Ast.program) :
    Ast.program =
  let params = Cabol_kernel.Sc_fixture.flat_int_params fx in
  let body =
    List.fold_left
      (fun body (name, n) -> Ast.Let (name, Ast.Int n, body))
      prog.body params
  in
  let purpose = Some (Cabol_kernel.Sc_fixture.purpose fx) in
  let spending_view =
    match fx with
    | Cabol_kernel.Sc_fixture.Spending s ->
        Some (Cabol_kernel.Sc_fixture.to_spending_view s)
    | Cabol_kernel.Sc_fixture.Minting _ -> prog.spending_view
  in
  let redeemer =
    match fx with
    | Cabol_kernel.Sc_fixture.Spending s -> Some (Ast.Int s.redeemer_int)
    | Cabol_kernel.Sc_fixture.Minting m -> Some (Ast.Int m.redeemer_int)
  in
  { prog with body; purpose; spending_view; redeemer }

(** Project residual ints from a ScriptContext [Data] blob via
    [Data_project] (PASC-3 — uses the blob, not [flat_int_params] alone).

    Paths (Plutus V3 skeleton from [Sc_fixture.to_script_context_data]):
    - [redeemer_tag] ← SC.field1 (Integer redeemer)
    - Spending: [own_ref_index] ← ScriptInfo.TxOutRef.index ([2;0;1])
    - Spending: [deadline_ms]/[deadline] ← Just VestingDatum.deadline
      ([2;1;0;1])
    Lovelace need/have are **not** encoded in the minimal SC Data skeleton
    (teaching flat inject only); callers that need them must still use
    [with_sc_fixture] or host-side flat binds. *)
let project_sc_data_int_bindings (ctx : Cabol_uplc.Uplc_ast.data) :
    ((string * int) list, string) result =
  match Cabol_kernel.Data_project.field_int ctx ~index:1 with
  | Error e -> Error ("project_sc_data redeemer: " ^ e)
  | Ok redeemer_tag -> (
      match Cabol_kernel.Data_project.field_at ctx ~index:2 with
      | Error e -> Error ("project_sc_data script_info: " ^ e)
      | Ok script_info -> (
          match Cabol_kernel.Data_project.tag_of script_info with
          | Error e -> Error ("project_sc_data script_info tag: " ^ e)
          | Ok tag
            when tag = Cabol_common.Plutus_v3.ScriptInfo.spending_tag -> (
              (* ScriptInfo Spending = Constr 1 [TxOutRef, Maybe Datum] *)
              match
                Host_codec.project_path_int script_info ~path:[ 0; 1 ]
              with
              | Error e -> Error ("project_sc_data own_ref_index: " ^ e)
              | Ok own_ref_index -> (
                  match
                    Host_codec.project_path_int script_info
                      ~path:[ 1; 0; 1 ]
                  with
                  | Error e -> Error ("project_sc_data deadline: " ^ e)
                  | Ok deadline_ms ->
                      Ok
                        [
                          ("redeemer_tag", redeemer_tag);
                          ("own_ref_index", own_ref_index);
                          ("deadline_ms", deadline_ms);
                          ("deadline", deadline_ms);
                        ]))
          | Ok tag
            when tag = Cabol_common.Plutus_v3.ScriptInfo.minting_tag ->
              Ok [ ("redeemer_tag", redeemer_tag) ]
          | Ok tag ->
              Error
                (Printf.sprintf
                   "project_sc_data: unsupported ScriptInfo tag %d" tag)))

let c01_from_sc_fixture (fx : Cabol_kernel.Sc_fixture.t) : Ast.program =
  let body =
    Ast.Seq
      ( Ast.Require
          (Ast.Eq (Ast.Var "redeemer_tag", Ast.Int 0), "bad redeemer"),
        Ast.Seq
          ( Ast.Require
              (Ast.Lt (Ast.Int 500, Ast.Var "deadline_ms"), "deadline"),
            Ast.Seq
              ( Ast.Require
                  ( Ast.Le (Ast.Var "lovelace_need", Ast.Var "lovelace_have"),
                    "lovelace" ),
                Ast.Accept ) ) )
  in
  let base : Ast.program =
    {
      name = "PasCard-c01-sc";
      params = [ "ctx" ];
      body;
      purpose = None;
      spending_view = None;
      script_argument = None;
      target = None;
      redeemer = None;
      schema = None;
    types = [];
    functions = [];
    }
  in
  with_sc_fixture fx base

(** Compile + BE-009 observational outcome for a fixture-backed program.

    Emits the stable [PASC-FIXTURE-RESIDUAL] Warning (W5-016) on the returned
    outcome's diagnostics — [with_sc_fixture] injects flat host int bindings,
    this is not pure surface ScriptContext Data residual alone. *)
let eval_with_sc_fixture (fx : Cabol_kernel.Sc_fixture.t) (prog : Ast.program)
    : Compile.compile_outcome * Eval_reference.t =
  let prog = with_sc_fixture fx prog in
  let out = compile_program prog in
  let out = with_fixture_residual_warning out in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "compile failed"
    | Some arts -> Eval_reference.evaluate_validator arts
  in
  (out, ev)

let compile_surface_recursive_sum
    ?(name = "PasCard-surface-recursive-sum")
    ?(reject_message = "surface-recursive-sum: below threshold") ~(threshold : int)
    ~(items : int list) () : Compile.compile_outcome =
  let max_len = max (List.length items) 1 in
  match Bound_coll.make ~name ~max_len items with
  | Error msg ->
      ({
         artifacts = None;
         diagnostics =
           [
             Diagnostic.error ~code:"PC-SURFACE-RECURSIVE-SUM"
               ~message:msg
               ~language_id ~origin:Diagnostic.Lowering ();
           ];
       }
        : Compile.compile_outcome)
  | Ok c ->
      Bound_coll.compile_recursive_sum ~name ~reject_message ~threshold c

(** Tier-12 / DEF-007 product-hard P1: compile + BE-009 evaluate the public
    recursive sum residual on the shipped compile artifacts.

    Compiles via {!compile_surface_recursive_sum} (no [Bound_coll] internals)
    and evaluates the resulting validator with [Eval_reference.evaluate_validator]
    (the validator closes over the list constant, so no Data argument is
    applied). Accepts iff [threshold ≤ sum items]; otherwise [Failure].

    Asserting on the returned [Eval_reference.t] — not a hardcoded constant —
    is the anti-theater bar: the same compiled residual applied to accept vs
    reject thresholds yields opposite outcomes. *)
let eval_surface_recursive_sum
    ?(reject_message = "surface-recursive-sum: below threshold")
    ~(threshold : int) ~(items : int list) () :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_surface_recursive_sum ~reject_message ~threshold ~items () in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure "compile surface_recursive_sum failed"
    | Some arts -> Eval_reference.evaluate_validator arts
  in
  (out, ev)
