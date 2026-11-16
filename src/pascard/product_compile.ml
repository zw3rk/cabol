(* PasCard product compiler: host AST and singular v2 source route →
    [Compile.compile_from_cps].

    Gate 3 + C01 steps 1–5+: product track produces UPLC without the CABOL
    surface frontend. Source compilation has one v2 route; no v1/RD fallback. *)

open Cabol_backend

let language_id = "pascard"

(* W5 / PASC-6 freeze stamp (matches examples/pascard/AUDIT-FREEZE.md). *)
let language_version = "0.1.0-rc1"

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

(** Minimal always-accept CPS via [Cps_builder] (safe under [No_fields]). *)
let smoke_program () : Cabol_cps.Cps_ast.program =
  Cps_builder.c00_accept ~name:"PasCard-smoke" ()

(** Build [Backend_input.t] for a PasCard program.

    Purpose is the typed kernel ADT ([Script_context.Spending] by default).
    C01 step 1: spending-purpose metadata stamp on the compile path. *)
let make_input
    ?(purpose = Some Cabol_kernel.Script_context.Spending)
    (program : Cabol_cps.Cps_ast.program) : Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy = No_fields;
    language_id;
    language_version;
    purpose;
    source_map_locs = None;
  }

(** Host-side spending view stub (KERN-002a) for docs/tests.

    [Spending.of_purpose Spending] — [is_stub = true], empty out-ref
    placeholders. Not yet attached to CPS; metadata only for C01 fixtures. *)
let default_spending_view () : Cabol_kernel.Spending.spending_view =
  match
    Cabol_kernel.Spending.of_purpose Cabol_kernel.Script_context.Spending
  with
  | Ok view -> view
  | Error _ ->
      (* [of_purpose Spending] is total by construction (see kernel tests). *)
      failwith "PasCard.default_spending_view: of_purpose Spending failed"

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

let default_config () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id;
    language_version;
    compiler_version = "pascard-dev";
    deterministic_seed = "pascard-smoke";
    (* PASC-5: emit source-map v3 skeleton (empty locs tables ok). *)
    emit_source_map = true;
  }

(** Compile the C00-style smoke program through the pure backend.

    Returns the full [Compile.compile_outcome]. Callers (tests) assert
    [artifacts = Some _] and no [Error]-severity diagnostics. *)
let compile_smoke_with ?requested_optimization ?config () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let input = make_input (smoke_program ()) in
  Compile.compile_from_cps ?requested_optimization config input

(* -------------------------------------------------------------------------- *)
(* Host-AST fixtures (Gate 3 deepen)                                          *)
(* -------------------------------------------------------------------------- *)

(** DEF-H-07: source-wins purpose precedence, matching the v2 convention
    ([V2_teaching_core.effective_purpose] / [Canonical_v2]): a program that
    declares a purpose keeps it regardless of any [~purpose] override; the
    override applies only when the program declares none. Omitting [~purpose]
    on a purpose-less program still defaults to [Some Spending], and an
    explicit [~purpose:None] still means "no purpose". *)
let compile_smoke ?config __p1 =
  compile_smoke_with ?config __p1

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
          Script_record_core.compile_with_source_config ?requested_optimization ?config ~purpose ~target
            ~redeemer ~gated ~signer ~validity ~filename
            ~output_file:(Option.value output_file ~default:"out.uplc") ~source
            ~plutus_primary:(Option.value plutus_primary
              ~default:(Script_record_core.default_plutus_primary ~filename)) ()
      | _ ->
          Script_record_core.compile_with_source_config ?requested_optimization ?config ~purpose ~target
            ~redeemer ~gated ~signer ~validity
            ~filename:"pascard-script-record.pascard" ~output_file:"out.uplc" ~source:""
            ~plutus_primary:(Script_record_core.default_plutus_primary ~filename:"pascard-script-record.pascard") ())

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

let compile_parsed_source_with ?requested_optimization ?config ?purpose ?(filename = "<input>") ?output_file
    ?detailed (src : string) (prog : Ast.program) : Compile.compile_outcome =
  let diags =
    match detailed with
    | Some d -> Parse_checked.validate_detailed ~filename d
    | None ->
        (* No locked meta available on this path (e.g. pre-parsed program). *)
        Subrange_typing.validate ~filename prog
  in
  match diags with
  | diags when Diagnostic.has_error diags ->
      { artifacts = None; diagnostics = diags }
  | _ ->
  (* Script-record owner: Menhir-checked program lowers once. Refusal is
     final — no recovery-vault, canonical-v2, or residual fallback. *)
  match detailed with
  | Some d ->
      compile_program_with_source_located_with ?requested_optimization ?config ?purpose ~filename
        ?output_file ~source:src
        ~plutus_primary:
          (Parse_checked.plutus_primary_of_detailed ~filename d)
        prog
  | None ->
      compile_program_with_source_with ?requested_optimization ?config ?purpose ~filename ?output_file
        ~source:src prog

let compile_parsed_source ?config ?purpose ?filename ?output_file ?detailed __p1 __p2 =
  compile_parsed_source_with ?config ?purpose ?filename ?output_file ?detailed __p1 __p2

let nongoal_outcome (hit : Nongoal.hit) : Compile.compile_outcome =
  let span = hit.Nongoal.span in
  {
    artifacts = None;
    diagnostics =
      [
        Diagnostic.error ~code:hit.Nongoal.code ~message:hit.Nongoal.message
          ~primary:
            {
              Diagnostic.filename = span.Surface_ast.filename;
              line_start = span.Surface_ast.start_pos.line;
              line_end = span.Surface_ast.end_pos.line;
              col_start = span.Surface_ast.start_pos.column;
              col_end = span.Surface_ast.end_pos.column;
            }
          ~language_id ~origin:Diagnostic.Parser ();
      ];
  }

(** Token-fold over comment-aware lexer tokens (strings/comments skipped by
    the lexer). Used for route ownership — never scan raw source text.

    M24: the only intended scan failure is [Lexer.Error], which terminates
    the fold with the tokens seen so far. Any other exception propagates to
    the caller — the blanket catch that used to reset the whole fold
    (silently degrading route selection to the canonical family) is gone on
    purpose. Tokens accumulate by cons + [List.rev], never by appending to
    the accumulated tail. *)
let fold_surface_tokens (src : string) ~(f : 'a -> Parser.token -> 'a)
    (init : 'a) : 'a =
  let lexbuf = Lexing.from_string src in
  let rec loop acc =
    match Lexer.token lexbuf with
    | exception Lexer.Error _ -> acc
    | Parser.EOF -> acc
    | tok -> loop (f acc tok)
  in
  loop init

(** Script-argument / narrowing surface: real [plutus], [with…as…do], or
    [params … : ScriptContext] tokens — not comment/string text. *)
let looks_like_script_argument_surface (src : string) : bool =
  let state =
    List.rev (fold_surface_tokens src ~f:(fun st tok -> tok :: st) [])
  in
  let rec has_plutus = function
    | [] -> false
    | Parser.PLUTUS :: Parser.IDENT v :: _
      when let n = String.lowercase_ascii v in
           String.equal n "v1" || String.equal n "v2" || String.equal n "v3" ->
        true
    | _ :: rest -> has_plutus rest
  in
  let rec has_with_as_do = function
    | [] | [ _ ] | [ _; _ ] -> false
    | Parser.WITH :: rest ->
        let rec after_with = function
          | [] -> false
          | Parser.AS :: rest ->
              let rec after_as = function
                | [] -> false
                | Parser.DO :: _ -> true
                | _ :: t -> after_as t
              in
              after_as rest
          | _ :: t -> after_with t
        in
        after_with rest || has_with_as_do rest
    | _ :: rest -> has_with_as_do rest
  in
  let rec has_params_scriptcontext = function
    | [] -> false
    | Parser.PARAMS :: rest ->
        let rec scan = function
          | [] -> false
          | Parser.COLON :: Parser.IDENT typ :: _
            when String.equal (String.lowercase_ascii typ) "scriptcontext" ->
              true
          | Parser.PARAMS :: _ as next -> has_params_scriptcontext next
          | _ :: t -> scan t
        in
        scan rest || has_params_scriptcontext rest
    | _ :: rest -> has_params_scriptcontext rest
  in
  has_plutus state || has_with_as_do state || has_params_scriptcontext state

(* ------------------------------------------------------------------ *)
(* RT-P1 / L31 (2026-09-12 defect campaign): retired legacy surface.    *)
(* ------------------------------------------------------------------ *)

(** Stable retirement diagnostic for the legacy line-oriented PROGRAM
    surface (contrast AdaBasic's ABAS-CLI-LEGACY-RETIRE). *)
let legacy_retire_code = "PASC-CLI-LEGACY-RETIRE"

(** Migration guidance carried by the retirement diagnostic. The final
    clause keeps honest guidance for an author who is writing {e current}
    v2 syntax and merely dropped the [;] after the program name. *)
let legacy_retire_message : string =
  "legacy line-oriented PROGRAM surface is retired (v2-only product \
   default); migrate to the current v2 syntax — see \
   examples/pascard/README.md for the supported shape and \
   examples/pascard/legacy/ for archived samples — or, if you are writing \
   current v2 syntax, check the ';' after the program name and the \
   params/const/begin headers"

let legacy_retire_diagnostics ~filename : Diagnostic.t list =
  [
    Diagnostic.error ~code:legacy_retire_code ~message:legacy_retire_message
      ~primary:
        { filename; line_start = 1; line_end = 1; col_start = 1; col_end = 2 }
      ~origin:Diagnostic.Parser ~language_id ();
  ]

(** FAM-1 (lane 88 r9): retirement of the older routes. The locked surface
    is the one forward form; every other v2 route (the Menhir
    script-record owner and the canonical v2 surface) retires at the
    product route with a located diagnostic naming the locked forward
    form, and never produces an artifact. Nongoal sources keep their
    nongoal diagnostics (they belong to no route); legacy sources keep
    the legacy retirement above. *)
let surface_retire_code = "PASC-SURFACE-RETIRED"

let surface_retire_message ~route : string =
  Printf.sprintf
    "%s surface is retired (FAM-1); migrate to the locked surface - see \
     examples/pascard/README.md for the supported shape (uses PlutusV3;, \
     typed params, entry casts) - or, if you are writing locked syntax, \
     add the locked header the dispatch expects"
    route

let surface_retire_diagnostics ~filename ~route : Diagnostic.t list =
  [
    Diagnostic.error ~code:surface_retire_code
      ~message:(surface_retire_message ~route)
      ~primary:
        { filename; line_start = 1; line_end = 1; col_start = 1; col_end = 2 }
      ~origin:Diagnostic.Parser ~language_id ();
  ]


let legacy_surface_tokens (src : string) : Parser.token list =
  List.rev (fold_surface_tokens src ~f:(fun st tok -> tok :: st) [])

(** Positive, token-shaped discriminator for the retired surface: the first
    meaningful token is [PROGRAM] and the header does not match the current
    shape [program <name>; <params|plutus|const …>] — either the [';']
    after the program name is missing, or [begin] follows it directly with
    no params/plutus header. Every source classified legacy is one the
    current grammar would refuse anyway, so this diagnostic can never
    shadow a compilable current source (RT-P1). *)
let looks_like_legacy_surface (src : string) : bool =
  let rec significant = function
    | [] -> []
    | Parser.NEWLINE :: rest -> significant rest
    | tok :: rest -> tok :: significant rest
  in
  let rec skip_newlines = function
    | Parser.NEWLINE :: rest -> skip_newlines rest
    | toks -> toks
  in
  match significant (legacy_surface_tokens src) with
  | Parser.PROGRAM :: Parser.IDENT _ :: rest -> (
      (* After the program name: the current shape requires [';'] and then
         a params/plutus/const header — [begin] directly after (even across
         newlines) is the retired Wirth form; no [';'] at all is the retired
         line-oriented form. *)
      match rest with
      | Parser.SEMI :: rest2 -> (
          match skip_newlines rest2 with
          | Parser.BEGIN_KW :: _ -> true
          | _ -> false)
      | _ -> true)
  | _ -> false

(** The two supported current v2 syntax families and the one deterministic
    rule that picks between them (R1 parse-route repair). Shared by
    [compile_source_v2], [check_source], and the shipped CLI parse via the
    private [parse_source] below — the selector lives here so the entry
    points cannot drift apart. *)
type current_route =
  | Route_script_record  (** Script-argument / narrowing tokens → Menhir owner. *)
  | Route_canonical_current  (** Every other current v2 source → Canonical V2. *)

(** Nongoal preflight, then the token-fold route owner. The selected owner's
    result or diagnostic is final; callers never fall back to the other
    family. *)
let select_current_route ~(filename : string) (src : string) :
    (current_route, Nongoal.hit) result =
  match Nongoal.detect ~filename src with
  | Some hit -> Error hit
  | None ->
      Ok
        (if looks_like_script_argument_surface src
            || Ep_compile.is_locked_shape_missing_plutus src
         then Route_script_record
         else Route_canonical_current)

(** A route other than the locked surface. [None] means the locked
    compiler owns [src] and may apply unchecked classes. *)
let non_locked_route ~filename src =
  if looks_like_legacy_surface src then Some "legacy"
  else if Ep_compile.is_locked_surface src then None
  else
    match select_current_route ~filename src with
    | Error _ -> Some "nongoal"
    | Ok Route_script_record -> Some "menhir"
    | Ok Route_canonical_current -> Some "canonical"

(** Older-route classifier for retirement (ADDENDUM 4(1), r10 item 4):
    [Some route] for a non-locked, non-legacy source that PARSES on a
    retired older route — probed with the route's own parse entry (the
    same notion of "parse" as [parse_source]/[pascard parse]: Menhir
    [menhir_of_string_detailed] for the script-record family,
    [Canonical_v2.parse] (bridge + resolve) for the canonical v2
    surface). [None] for legacy (retired above), the locked forward
    surface, and every source that parses nowhere (unlexable bytes,
    nongoal exclusions, lex/parse/resolve failures): those keep their
    precise located diagnostics through the normal path. Matches the
    USAGE.md per-route contract. *)
let retired_route ~filename src : string option =
  if looks_like_legacy_surface src then None
  else if Ep_compile.is_locked_surface src then None
  else
    match select_current_route ~filename src with
    | Error _ -> None
    | Ok Route_script_record -> (
        match Parse_checked.menhir_of_string_detailed ~filename src with
        | Ok _ -> Some "menhir script-record"
        | Error _ -> None)
    | Ok Route_canonical_current -> (
        match Canonical_v2.parse ~filename src with
        | Ok _ -> Some "canonical v2"
        | Error _ -> None)

let switch_diagnostic (err : Ep_lex.error) =
  Diagnostic.error ~code:"PASC-CHECK-CLASS" ~message:err.message
    ~origin:Diagnostic.Parser ~language_id
    ~primary:(Ep_syntax.to_loc err.at) ()

(** The route refusal points at the source directive that suppresses a
    class, or at the input file point for a command-line-only
    suppression. *)
let refusal_diagnostic ~filename policy message =
  let open Cabol_common.Check_policy in
  let primary =
    match
      List.find_map
        (fun (_, origin) ->
          match origin with
          | Source directive ->
              (* D4 (lane 36 R3): the stored column is 0-based;
                 Diagnostic locs are 1-based. *)
              Some
                {
                  Diagnostic.filename = directive.file;
                  line_start = directive.line;
                  line_end = directive.line;
                  col_start = directive.column + 1;
                  col_end = directive.column + 2;
                }
          | Command_line -> None)
        policy.suppressed
    with
    | Some primary -> primary
    | None ->
        {
          Diagnostic.filename;
          line_start = 1;
          line_end = 1;
          col_start = 1;
          col_end = 2;
        }
  in
  Diagnostic.error ~code:"PASC-CHECK-ROUTE" ~message ~origin:Diagnostic.Lowering
    ~language_id ~primary ()

let resolve_check_policy ~filename src cli =
  match Ep_lex.compiler_switches ~file:filename src with
  | Error lex -> Error (switch_diagnostic lex)
  | Ok source ->
      let policy = Cabol_common.Check_policy.merge ~cli ~source in
      let refusal =
        match non_locked_route ~filename src with
        | None -> None
        | Some route -> Cabol_common.Check_policy.refusal ~route policy
      in
      Ok (policy, refusal)

let compile_source_v2_with ?requested_optimization ?config ?purpose ?(filename = "<input>") ?output_file
    ?(params_sidecar : (string * string) option) ?check_policy
    (src : string) : Compile.compile_outcome =
  let stop_or_policy =
    match check_policy with
    | Some policy -> (
        match non_locked_route ~filename src with
        | None -> Ok policy
        | Some route -> (
            match Cabol_common.Check_policy.refusal ~route policy with
            | None -> Ok policy
            | Some message -> Error (refusal_diagnostic ~filename policy message)))
    | None -> (
        match
          resolve_check_policy ~filename src Cabol_common.Check_policy.empty_cli
        with
        | Error diag -> Error diag
        | Ok (policy, Some message) ->
            Cabol_common.Check_policy.report policy;
            Error (refusal_diagnostic ~filename policy message)
        | Ok (policy, None) ->
            Cabol_common.Check_policy.report policy;
            Ok policy)
  in
  match stop_or_policy with
  | Error diag -> { artifacts = None; diagnostics = [ diag ] }
  | Ok policy ->
  (* Singular v2 owner continues below. [policy] is the merged check
     policy. The locked compiler is the only route that lowers it.
     D2 (user decision 2026-11-05) keys off the effective level
     (requested, else the config the backend compiles with, else the
     O3 backend default): at default/O3 the D2-eligible kind probes
     drop, at -O0/-O1/-O2 every named check stays. *)
  let level =
    match requested_optimization with
    | Some level -> level
    | None -> (
        match config with
        | Some c -> c.Cabol_backend.Backend_config.optimization
        | None -> Cabol_common.Optimization_level.default)
  in
  let policy = Cabol_common.Check_policy.with_d2_for_level level policy in
  (* Singular v2 owner (OX-E03/E09): [select_current_route], then exactly
     one parser. The chosen owner's error is final — no residual, RD,
     recovery-vault, or Menhir-after-canonical fallback. RT-P1: retired
     legacy-surface sources are refused up front with the named retirement
     diagnostic instead of a generic [PASC-P5-E010] from the v2 parser. *)
  (* A route whose surface declares no script parameters: a sidecar
     carrying any entry is an arity mismatch, refused before compiling;
     an explicitly empty sidecar changes nothing. *)
  let with_no_declared_params ~surface (compile : unit -> Compile.compile_outcome)
      : Compile.compile_outcome =
    match params_sidecar with
    | None -> compile ()
    | Some (path, text) -> (
        match Apply_params.parse_sidecar ~path ~text with
        | Error diags -> { artifacts = None; diagnostics = diags }
        | Ok sidecar ->
            if sidecar.Apply_params.sc_entries <> [] then
              {
                artifacts = None;
                diagnostics =
                  [
                    Diagnostic.error ~code:"BE-PARAM-ARITY"
                      ~message:
                        (Printf.sprintf
                           "the sidecar supplies %d script parameter(s), \
                            but this program declares none (%s)"
                           (List.length sidecar.Apply_params.sc_entries)
                           surface)
                      ~origin:Diagnostic.Backend ~language_id ();
                  ];
              }
            else compile ())
  in
  if looks_like_legacy_surface src then
    {
      artifacts = None;
      diagnostics = legacy_retire_diagnostics ~filename;
    }
  else
    match retired_route ~filename src with
    | Some route ->
        {
          artifacts = None;
          diagnostics = surface_retire_diagnostics ~filename ~route;
        }
    | None -> (
    match select_current_route ~filename src with
  | Error hit -> nongoal_outcome hit
  | Ok Route_script_record -> (
      (* EP-PASCARD M1: the locked surface (uses + typed params + entry
         casts) compiles with the new Ep compiler; every other
         script-record source keeps the Menhir owner. The Ep compiler
         binds the program's own PAS-26 script parameters from the
         sidecar; a sidecar entry for a program that declares none is a
         BE-PARAM-ARITY refusal. *)
      if Ep_compile.is_locked_surface src then
        Ep_compile.compile_source_with ?requested_optimization ?config ?purpose ?params_sidecar ~filename
          ?output_file ~check_policy:policy src
      else
        (* No Menhir-route surface declares script parameters. *)
        with_no_declared_params
          ~surface:
            "this surface declares no script parameters: typed script \
             parameters belong to the locked surface (add 'uses PlutusV3;')"
          (fun () ->
            match Parse_checked.menhir_of_string_detailed ~filename src with
            | Ok d ->
                compile_parsed_source_with ?requested_optimization ?config ?purpose ~filename ?output_file
                  ~detailed:d src (Parse_checked.program_of_detailed d)
            | Error err ->
                {
                  artifacts = None;
                  diagnostics = [ Parse_checked.diagnostic_of_parse_error err ];
                }))
  | Ok Route_canonical_current ->
      with_no_declared_params
        ~surface:"the canonical v2 surface has no params line"
        (fun () ->
          Canonical_v2.compile_source_with ?requested_optimization ?config ?purpose ~filename ?output_file
            src))

let compile_source_v2 ?config ?purpose ?filename ?output_file ?params_sidecar
    ?check_policy __p1 =
  compile_source_v2_with ?config ?purpose ?filename ?output_file ?params_sidecar
    ?check_policy __p1

let compile_source_with ?requested_optimization ?config ?purpose ?params_sidecar
    ?check_policy (src : string) =
  compile_source_v2_with ?requested_optimization ?config ?purpose ?params_sidecar
    ?check_policy src

(** Static admission check — no backend compile / no UPLC emit.

    Script-argument: structured Menhir [Parse_diag] + Typing + (when applicable)
    [Script_record.check_with_source]. Non-script: [Canonical_v2.check_source]
    admit seam (not bare parse→[]). Never scans formatted parse-exception text. *)
let compile_source ?config ?purpose ?params_sidecar ?check_policy __p1 =
  compile_source_with ?config ?purpose ?params_sidecar ?check_policy __p1

let diagnostics_of_bridge_error ~(filename : string)
    (error : Surface_bridge.error) : Diagnostic.t list =
  match error with
  | Surface_bridge.Diagnostics diagnostics ->
      List.map
        (fun (diagnostic : Surface_ast.diagnostic) ->
          let notes =
            match diagnostic.Surface_ast.related with
            | None -> []
            | Some span ->
                let s = span.Surface_ast.start_pos in
                let e = span.Surface_ast.end_pos in
                [
                  Printf.sprintf "related %s:%d:%d-%d:%d" span.Surface_ast.filename
                    s.line s.column e.line e.column;
                ]
          in
          let p = diagnostic.Surface_ast.primary.Surface_ast.start_pos in
          let q = diagnostic.Surface_ast.primary.Surface_ast.end_pos in
          Diagnostic.error ~code:diagnostic.Surface_ast.code
            ~message:diagnostic.Surface_ast.message
            ~primary:
              {
                Diagnostic.filename =
                  diagnostic.Surface_ast.primary.Surface_ast.filename;
                line_start = p.line;
                line_end = q.line;
                col_start = p.column;
                col_end = q.column;
              }
            ~notes ~origin:Diagnostic.Typing ~language_id ())
        diagnostics
  | Surface_bridge.Parse_error { filename = fn; message } ->
      (* Prefer not reconstructing spans from obsolete formatted text. *)
      let file = if String.trim fn = "" then filename else fn in
      [
        Diagnostic.error ~code:"PC-PARSE" ~message ~language_id
          ~origin:Diagnostic.Parser
          ~primary:
            {
              Diagnostic.filename = file;
              line_start = 1;
              line_end = 1;
              col_start = 1;
              col_end = 2;
            }
          ();
      ]

let script_argument_lowering_check ~filename (src : string) (prog : Ast.program)
    ~(plutus_primary : Diagnostic.loc) () : Diagnostic.t list =
  match Lower.lower_program prog with
  | Error msg ->
      [
        Diagnostic.error ~code:"PC-LOWER" ~message:msg ~language_id
          ~origin:Diagnostic.Lowering ();
      ]
  | Ok (Lower.Cps _) -> []
  | Ok (Lower.Cardano plan) -> (
      match plan with
      | Lower.Script_record
          { purpose; target; redeemer; signer; validity; gated } ->
          Script_record.check_with_source_located ~purpose ~target ~redeemer
            ~gated ~signer ~validity ~filename ~output_file:"out.uplc"
            ~source:src ~plutus_primary ()
      | _ -> [])

(** Script-record owner's check: Menhir [Parse_diag] + Typing + lowering.
    Reached only on the [Route_script_record] leg of [select_current_route],
    so no second token-fold selection here. EP-PASCARD M1: the locked
    surface checks with the new Ep compiler instead. *)
let menhir_check_source ~filename src =
  if Ep_compile.is_locked_surface src then
    Ep_compile.check_source ~filename src
  else
    match Parse_checked.menhir_of_string_detailed ~filename src with
  | Error err -> [ Parse_checked.diagnostic_of_parse_error err ]
  | Ok d -> (
      let typing = Parse_checked.validate_detailed ~filename d in
      if Diagnostic.has_error typing then typing
      else
        typing
        @ script_argument_lowering_check ~filename src
            (Parse_checked.program_of_detailed d)
            ~plutus_primary:
              (Parse_checked.plutus_primary_of_detailed ~filename d)
            ())

let check_source ?(filename = "<input>") (src : string) : Diagnostic.t list =
  match
    resolve_check_policy ~filename src Cabol_common.Check_policy.empty_cli
  with
  | Error diag -> [ diag ]
  | Ok (policy, Some message) ->
      [ refusal_diagnostic ~filename policy message ]
  | Ok _ -> (
      if looks_like_legacy_surface src then legacy_retire_diagnostics ~filename
      else
        match retired_route ~filename src with
        | Some route -> surface_retire_diagnostics ~filename ~route
        | None -> (
          match select_current_route ~filename src with
          | Error hit -> (nongoal_outcome hit).diagnostics
          | Ok Route_script_record -> menhir_check_source ~filename src
          | Ok Route_canonical_current ->
              Canonical_v2.check_source ~filename src))

(** Syntax-only parse result for either supported current family. Private to
    the product unit: the public facade ([Pascard]) does not re-export it, and
    the shipped executable binds it locally against this unit's private CMI. *)
type parsed_current =
  | Parsed_script_record of Ast.program
        (** Menhir script-argument program (no typing/lowering ran). *)
  | Parsed_canonical_current of Canonical_v2.parsed
        (** Canonical current v2 program (surface + typed). *)
  | Parsed_locked of Ep_syntax.program
        (** Locked-surface program ([Ep_parse], syntax only). *)

(** Parse [src] syntax-only under the same [select_current_route] owner as
    [check_source] / [compile_source_v2]. The selected owner's parse result
    or located parse diagnostic is final: no fallback to the other family,
    and no typing, lowering, or backend compile runs here. *)
let parse_source ?(filename = "<input>") (src : string) :
    (parsed_current, Diagnostic.t list) result =
  match
    resolve_check_policy ~filename src Cabol_common.Check_policy.empty_cli
  with
  | Error diag -> Error [ diag ]
  | Ok (policy, Some message) ->
      Error [ refusal_diagnostic ~filename policy message ]
  | Ok _ -> (
  if looks_like_legacy_surface src then
    Error (legacy_retire_diagnostics ~filename)
  else
    match retired_route ~filename src with
    | Some route -> Error (surface_retire_diagnostics ~filename ~route)
    | None -> (
    match select_current_route ~filename src with
    | Error hit -> Error (nongoal_outcome hit).diagnostics
    | Ok Route_script_record when Ep_compile.is_locked_surface src ->
        (* Same dispatch as check/compile: locked sources parse with
           [Ep_parse], not the Menhir state machine. *)
        Result.map
          (fun p -> Parsed_locked p)
          (Ep_compile.parse_source ~filename src)
    | Ok Route_script_record -> (
        match Parse_checked.menhir_of_string_detailed ~filename src with
        | Ok d ->
            Ok (Parsed_script_record (Parse_checked.program_of_detailed d))
        | Error err -> Error [ Parse_checked.diagnostic_of_parse_error err ])
    | Ok Route_canonical_current -> (
        match Canonical_v2.parse ~filename src with
        | Ok parsed -> Ok (Parsed_canonical_current parsed)
        | Error err -> Error (diagnostics_of_bridge_error ~filename err))))

let check_file (path : string) : Diagnostic.t list =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error msg
  with
  | Error msg ->
      [
        Diagnostic.error ~code:"PC-PARSE" ~message:msg ~language_id
          ~origin:Diagnostic.Parser ();
      ]
  | Ok src -> check_source ~filename:path src

let compile_file_with ?requested_optimization ?config ?purpose ?output_file
    ?(params_sidecar : (string * string) option) ?check_policy
    (path : string) : Compile.compile_outcome =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error msg
  with
  | Error msg ->
      {
        artifacts = None;
        diagnostics =
          [
            Diagnostic.error ~code:"PC-PARSE" ~message:msg
              ~language_id ~origin:Diagnostic.Parser
              ~primary:
                {
                  Diagnostic.filename = path;
                  line_start = 1;
                  line_end = 1;
                  col_start = 1;
                  col_end = 2;
                }
              ();
          ];
      }
  | Ok src ->
      compile_source_v2_with ?requested_optimization ?config ?purpose ~filename:path ?output_file
        ?params_sidecar ?check_policy src

let compile_file ?config ?purpose ?output_file ?params_sidecar ?check_policy __p1 =
  compile_file_with ?config ?purpose ?output_file ?params_sidecar ?check_policy __p1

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

let json_escape (s : string) : string =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let residual_project_three_axes_cps
    ?(name = "PasCard-project-three-axes")
    ?(deadline_lower_bound = 500) ?(lovelace_need = 5) () :
    Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  (* Lovelace descent: a fresh continuation chain (names prefixed [k_lv_…],
     disjoint from the redeemer and deadline chains) that re-projects [ctx]
     into the TxInfo fee field and accepts iff [lovelace_need ≤ have]. This
     whole chain becomes the success branch of the deadline [TIf]. *)
  let lovelace_descent =
    Cps_builder.letcont sp "k_lv_ctx_uc" [ "pair" ]
      (Cps_builder.letcont sp "k_lv_sc_snd" [ "fields" ]
         (Cps_builder.letcont sp "k_lv_head_txinfo" [ "txinfo" ]
            (Cps_builder.letcont sp "k_lv_ti_uc" [ "ti_pair" ]
               (Cps_builder.letcont sp "k_lv_ti_snd" [ "ti_fields" ]
                  (Cps_builder.letcont sp "k_lv_tail1" [ "after_inputs" ]
                     (Cps_builder.letcont sp "k_lv_tail2"
                        [ "after_refinputs" ]
                        (Cps_builder.letcont sp "k_lv_tail3"
                           [ "after_outputs" ]
                           (Cps_builder.letcont sp "k_lv_fee_data"
                              [ "fee_data" ]
                              (Cps_builder.letcont sp "k_lv_have" [ "have" ]
                                 (Cps_builder.letcont sp "k_lv_le" [ "ok" ]
                                    (Cps_builder.if_ sp
                                       (Cps_builder.var sp "ok")
                                       (Cps_builder.halt sp
                                          (Cps_builder.unit sp))
                                       (Cps_builder.error sp "lovelace"))
                                    (Cps_builder.prim sp Cps_ast.PLte
                                       [
                                         Cps_builder.int sp lovelace_need;
                                         Cps_builder.var sp "have";
                                       ]
                                       "k_lv_le"))
                                 (Cps_builder.prim sp Cps_ast.PUnIData
                                    [ Cps_builder.var sp "fee_data" ]
                                    "k_lv_have"))
                              (Cps_builder.prim sp Cps_ast.PHeadList
                                 [ Cps_builder.var sp "after_outputs" ]
                                 "k_lv_fee_data"))
                           (Cps_builder.prim sp Cps_ast.PTailList
                              [ Cps_builder.var sp "after_refinputs" ]
                              "k_lv_tail3"))
                        (Cps_builder.prim sp Cps_ast.PTailList
                           [ Cps_builder.var sp "after_inputs" ] "k_lv_tail2"))
                     (Cps_builder.prim sp Cps_ast.PTailList
                        [ Cps_builder.var sp "ti_fields" ] "k_lv_tail1"))
                  (Cps_builder.prim sp Cps_ast.PSndPair
                     [ Cps_builder.var sp "ti_pair" ] "k_lv_ti_snd"))
               (Cps_builder.prim sp Cps_ast.PUnConstrData
                  [ Cps_builder.var sp "txinfo" ] "k_lv_ti_uc"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "fields" ] "k_lv_head_txinfo"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "pair" ] "k_lv_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_lv_ctx_uc")
  in
  (* Deadline descent: a fresh continuation chain that re-projects [ctx] into
     the vesting deadline integer; on [deadline_lower_bound < deadline] it
     descends into the lovelace axis above, otherwise rejects. *)
  let deadline_descent =
    Cps_builder.letcont sp "k_ctx_uc" [ "sc_pair" ]
      (Cps_builder.letcont sp "k_sc_snd" [ "sc_fields" ]
         (Cps_builder.letcont sp "k_skip_txinfo" [ "after_txinfo" ]
            (Cps_builder.letcont sp "k_skip_redeemer" [ "just_script_info" ]
               (Cps_builder.letcont sp "k_script_info" [ "script_info" ]
                  (Cps_builder.letcont sp "k_si_uc" [ "si_pair" ]
                     (Cps_builder.letcont sp "k_si_snd" [ "si_fields" ]
                        (Cps_builder.letcont sp "k_skip_outref"
                           [ "after_outref" ]
                           (Cps_builder.letcont sp "k_maybe" [ "maybe_datum" ]
                              (Cps_builder.letcont sp "k_mb_uc" [ "mb_pair" ]
                                 (Cps_builder.letcont sp "k_mb_snd"
                                    [ "mb_fields" ]
                                    (Cps_builder.letcont sp "k_datum"
                                       [ "datum" ]
                                       (Cps_builder.letcont sp "k_vd_uc"
                                          [ "vd_pair" ]
                                          (Cps_builder.letcont sp "k_vd_snd"
                                             [ "vd_fields" ]
                                             (Cps_builder.letcont sp
                                                "k_skip_beneficiary"
                                                [ "after_ben" ]
                                                (Cps_builder.letcont sp
                                                   "k_ddl_data" [ "ddl_data" ]
                                                   (Cps_builder.letcont sp
                                                      "k_ddl_int"
                                                      [ "ddl_int" ]
                                                      (Cps_builder.letcont sp
                                                         "k_lt" [ "ok" ]
                                                         (Cps_builder.if_ sp
                                                            (Cps_builder.var sp
                                                               "ok")
                                                            (* deadline ok →
                                                               require the
                                                               lovelace axis
                                                               too *)
                                                            lovelace_descent
                                                            (Cps_builder.error
                                                               sp "deadline"))
                                                         (Cps_builder.prim sp
                                                            Cps_ast.PLt
                                                            [
                                                              Cps_builder.int sp
                                                                deadline_lower_bound;
                                                              Cps_builder.var sp
                                                                "ddl_int";
                                                            ]
                                                            "k_lt"))
                                                      (Cps_builder.prim sp
                                                         Cps_ast.PUnIData
                                                         [
                                                           Cps_builder.var sp
                                                             "ddl_data";
                                                         ]
                                                         "k_ddl_int"))
                                                   (Cps_builder.prim sp
                                                      Cps_ast.PHeadList
                                                      [
                                                        Cps_builder.var sp
                                                          "after_ben";
                                                      ]
                                                      "k_ddl_data"))
                                                (Cps_builder.prim sp
                                                   Cps_ast.PTailList
                                                   [
                                                     Cps_builder.var sp
                                                       "vd_fields";
                                                   ]
                                                   "k_skip_beneficiary"))
                                          (Cps_builder.prim sp Cps_ast.PSndPair
                                             [ Cps_builder.var sp "vd_pair" ]
                                             "k_vd_snd"))
                                       (Cps_builder.prim sp
                                          Cps_ast.PUnConstrData
                                          [ Cps_builder.var sp "datum" ]
                                          "k_vd_uc"))
                                    (Cps_builder.prim sp Cps_ast.PHeadList
                                       [ Cps_builder.var sp "mb_fields" ]
                                       "k_datum"))
                                 (Cps_builder.prim sp Cps_ast.PSndPair
                                    [ Cps_builder.var sp "mb_pair" ] "k_mb_snd"))
                              (Cps_builder.prim sp Cps_ast.PUnConstrData
                                 [ Cps_builder.var sp "maybe_datum" ] "k_mb_uc"))
                           (Cps_builder.prim sp Cps_ast.PHeadList
                              [ Cps_builder.var sp "after_outref" ] "k_maybe"))
                        (Cps_builder.prim sp Cps_ast.PTailList
                           [ Cps_builder.var sp "si_fields" ] "k_skip_outref"))
                     (Cps_builder.prim sp Cps_ast.PSndPair
                        [ Cps_builder.var sp "si_pair" ] "k_si_snd"))
                  (Cps_builder.prim sp Cps_ast.PUnConstrData
                     [ Cps_builder.var sp "script_info" ] "k_si_uc"))
               (Cps_builder.prim sp Cps_ast.PHeadList
                  [ Cps_builder.var sp "just_script_info" ] "k_script_info"))
            (Cps_builder.prim sp Cps_ast.PTailList
               [ Cps_builder.var sp "after_txinfo" ] "k_skip_redeemer"))
         (Cps_builder.prim sp Cps_ast.PTailList
            [ Cps_builder.var sp "sc_fields" ] "k_skip_txinfo"))
      (Cps_builder.prim sp Cps_ast.PSndPair
         [ Cps_builder.var sp "sc_pair" ] "k_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_ctx_uc")
  in
  (* Redeemer walk: project the redeemer integer and, iff it is 0, descend
     into the deadline axis (which in turn gates the lovelace axis);
     otherwise reject. Continuation/variable names ([k_uc]/[pair]/…) are
     disjoint from the deadline and lovelace chains above. *)
  let body =
    Cps_builder.letcont sp "k_uc" [ "pair" ]
      (Cps_builder.letcont sp "k_snd" [ "fields" ]
         (Cps_builder.letcont sp "k_tail" [ "rest" ]
            (Cps_builder.letcont sp "k_head" [ "rdata" ]
               (Cps_builder.letcont sp "k_uni" [ "rint" ]
                  (Cps_builder.letcont sp "k_eq" [ "is_zero" ]
                     (Cps_builder.if_ sp
                        (Cps_builder.var sp "is_zero")
                        (* redeemer ok → require the deadline axis too *)
                        deadline_descent
                        (Cps_builder.error sp "redeemer"))
                     (Cps_builder.prim sp Cps_ast.PEq
                        [ Cps_builder.var sp "rint"; Cps_builder.int sp 0 ]
                        "k_eq"))
                  (Cps_builder.prim sp Cps_ast.PUnIData
                     [ Cps_builder.var sp "rdata" ] "k_uni"))
               (Cps_builder.prim sp Cps_ast.PHeadList
                  [ Cps_builder.var sp "rest" ] "k_head"))
            (Cps_builder.prim sp Cps_ast.PTailList
               [ Cps_builder.var sp "fields" ] "k_tail"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "pair" ] "k_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_uc")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_residual_project_three_axes_with ?requested_optimization ?config () :
    Compile.compile_outcome =
  let config =
    Option.value config
      ~default:
        (let c = Backend_config.default () in
         {
           c with
           language_id;
           language_version;
           (* DEF-012: hand residual locs=None — no empty map *) emit_source_map = false;
         })
  in
  let program = residual_project_three_axes_cps () in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id;
      language_version;
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

let compile_residual_project_three_axes ?config __p1 =
  compile_residual_project_three_axes_with ?config __p1

let eval_residual_project_three_axes (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_project_three_axes () in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "compile residual_project_three_axes failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** W11 / NR-SC-DATA-CEK (product rung): surface C01 that evaluates via the
    **residual three-axis** path on ScriptContext [Data] —
    [redeemer == 0 ∧ deadline_lower_bound < deadline ∧ lovelace_need ≤ have] —
    not the flat [Host_eval] scalar inject. This compiles the same residual as
    [eval_residual_project_three_axes] (a CPS program whose [ctx] parameter is
    walked with [UnConstrData]/[SndPair]/[TailList]/[HeadList]/[UnIData] and
    gated with [PEq]/[PLt]/[PLte] over the BE-009 CEK fragment) and evaluates
    it against the fixture's ScriptContext [Data] blob via
    [Eval_reference.evaluate_validator_with_data]. The four-way accept /
    reject-redeemer / reject-deadline / reject-lovelace anti-theater bar holds.

    This is the **residual product path**: the C01 requirement set is lowered
    directly to residual CEK primops on SC Data. The full
    surface-multi-require lowering (where arbitrary surface [require] chains
    lower from the high-level AST rather than a hand-written residual CPS) is
    still partial — do not read this as the completed
    lower-from-surface path. *)
let eval_c01_residual_sc_data (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  eval_residual_project_three_axes fx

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

(** W11 / PASC-5: ledger-era execution cost via [pluc --costs-stdout].

    Writes the program's UPLC text to a temp file and runs
    [pluc --costs-stdout] with an applied argument. Scalar residuals force
    under [(con unit ())]; ScriptContext validators need a [con data …]
    fixture (same spelling as [Flagship_envelope.pluc_data_argument]). When
    pluc is absent or neither argument yields a cost line, returns [None] —
    callers then fall back to the honest non-ledger text-size unit.

    M25: the invocation runs through the bounded [Flagship_process] runner
    (wall-clock timeout, live output policing, captured stderr, terminate +
    reap) instead of an unbounded [Sys.command] shell redirect that
    discarded stderr, and the cost line is parsed by the shared strict
    backend grammar ([Pluc_process.cost_line_of_output]) instead of a
    PasCard-private copy. The OX-I03 contract is preserved: measured units
    are accepted only on a clean, non-timed-out exit 0; a nonzero pluc that
    still prints a cost line must not become [pluc-exunits]. *)
let pluc_costs (uplc_text : string) : (int * int) option =
  (* Same bounded budget as [Measurement_tools] (raised from 5.0 on
     2026-08-17 for parallel-load flakiness). *)
  let timeout_seconds = 20.0 in
  let run_cost_attempt arg =
    let input_path = ref None in
    let cleanup () =
      Option.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        !input_path
    in
    Fun.protect ~finally:cleanup (fun () ->
        try
          input_path := Some (Filename.temp_file "pascard_cost_" ".uplc");
          Option.iter
            (fun path -> try Unix.chmod path 0o600 with Unix.Unix_error _ -> ())
            !input_path;
          match !input_path with
          | None -> None
          | Some input_path -> (
              Out_channel.with_open_bin input_path (fun channel ->
                  Out_channel.output_string channel uplc_text);
              let result =
                Flagship_process.run ~timeout_seconds ~command:"pluc"
                  (Array.of_list
                     ("pluc"
                     :: Pluc_process.argv_costs_stdout ~arg ~input:input_path))
              in
              match result.status with
              | Flagship_process.Process_exited 0
                when not result.timed_out -> (
                  match result.stdout with
                  | Error _ -> None
                  | Ok stdout -> (
                      match
                        Measurement_tools.parse_cost_line (Bytes.to_string stdout)
                      with
                      | Some cost -> Some cost
                      | None -> None))
              | _ -> None)
        with Sys_error _ -> None)
  in
  match run_cost_attempt "(con unit ())" with
  | Some _ as ok -> ok
  | None ->
      (* ScriptContext validators reject [unit]; apply a C01-shaped
         ScriptContext Data constant so pluc still emits exunits.
         FAM-2 (user decision 2026-11-03): v2 key-hash slots carry
         28-byte keys, so the probe carries the family frozen ben
         credential, not the retired "ben" teaching atom, to match
         current v2 programs. *)
      let probe_keyhash =
        match
          Residual_line_dsl.decode_hex
            "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
        with
        | Some bytes -> Bytes.to_string bytes
        | None -> "ben"
      in
      let data =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ probe_keyhash ] ~validity_lower:1000
          ~output_addrs:[ (probe_keyhash, 40) ]
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
      in
      let printed =
        Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
      in
      let replace_all ~needle ~replacement text =
        let n = String.length needle in
        let buf = Buffer.create (String.length text) in
        let rec loop i =
          if i >= String.length text then Buffer.contents buf
          else if
            i + n <= String.length text
            && String.sub text i n = needle
          then (
            Buffer.add_string buf replacement;
            loop (i + n))
          else (
            Buffer.add_char buf text.[i];
            loop (i + 1))
        in
        loop 0
      in
      let arg =
        List.fold_left
          (fun text (lower, upper) ->
            replace_all ~needle:lower ~replacement:upper text)
          printed
          [
            ("(constr ", "(Constr ");
            ("(map ", "(Map ");
            ("(list ", "(List ");
            ("(i ", "(I ");
            ("(b ", "(B ");
          ]
      in
      run_cost_attempt arg

(** PASC-5 cost report from a compile outcome.

    Reports UPLC / source-map **character lengths** and build fingerprint, and
    — when [pluc] is on PATH — appends ledger-era execution units
    ([{"cpu":N,"mem":M,"unit":"pluc-exunits"}]) measured by
    [pluc --costs-stdout]. When pluc is absent or the program fails to
    evaluate, the report stays honest with
    [{"unit":"text-chars-not-ledger"}] and the character counts (no fake
    budget). Always returns a compact JSON object; [ok] is false when
    [artifacts = None]. *)
let cost_report_json (out : Compile.compile_outcome) : string =
  let diag_n = List.length out.diagnostics in
  let has_err = Diagnostic.has_error out.diagnostics in
  match out.artifacts with
  | None ->
      Printf.sprintf
        {|{"ok":false,"language_id":"%s","language_version":"%s","uplc_chars":0,"uplc_compact_chars":0,"source_map_chars":0,"has_source_map":false,"build_fingerprint":null,"diagnostic_count":%d,"has_error":%s,"unit":"text-chars-not-ledger"}|}
        language_id language_version diag_n
        (if has_err then "true" else "false")
  | Some arts ->
      let compact_n =
        match arts.uplc_compact_text with
        | None -> 0
        | Some t -> String.length t
      in
      let map_n, has_map =
        match arts.source_map_v3 with
        | None -> (0, false)
        | Some t -> (String.length t, true)
      in
      (match pluc_costs arts.uplc_text with
       | Some (cpu, mem) ->
           Printf.sprintf
             {|{"ok":true,"language_id":"%s","language_version":"%s","uplc_chars":%d,"uplc_compact_chars":%d,"source_map_chars":%d,"has_source_map":%s,"build_fingerprint":"%s","diagnostic_count":%d,"has_error":%s,"cpu":%d,"mem":%d,"unit":"pluc-exunits"}|}
             language_id language_version
             (String.length arts.uplc_text)
             compact_n map_n
             (if has_map then "true" else "false")
             (json_escape arts.build_fingerprint)
             diag_n
             (if has_err then "true" else "false")
             cpu mem
       | None ->
           Printf.sprintf
             {|{"ok":true,"language_id":"%s","language_version":"%s","uplc_chars":%d,"uplc_compact_chars":%d,"source_map_chars":%d,"has_source_map":%s,"build_fingerprint":"%s","diagnostic_count":%d,"has_error":%s,"unit":"text-chars-not-ledger"}|}
             language_id language_version
             (String.length arts.uplc_text)
             compact_n map_n
             (if has_map then "true" else "false")
             (json_escape arts.build_fingerprint)
             diag_n
             (if has_err then "true" else "false"))

(** Flat-encode UPLC text via [pluc] (same approach as [cabol.ml] blueprint).
    Returns [Error] when pluc is missing or conversion fails.

    M25: routed through the bounded [Measurement_tools] runner — the raw
    [Sys.command] shell redirect (no timeout, discarded stderr, duplicated
    temp-file plumbing) is gone; timeout, live output policing and stderr
    capture come from the shared harness instead. Accept/refuse behavior is
    unchanged: only a clean exit 0 with nonempty flat output is [Ok]. *)
let pluc_flat_encode (uplc_text : string) : (bytes, string) result =
  Measurement_tools.flat_encode uplc_text

(** PASC-5 CIP-57-shaped blueprint with **real** double-CBOR [compiledCode]
    when [pluc] is available; otherwise reports failure (no silent empty
    compiledCode). [pascardStub] is [false] when hex is present. *)
let blueprint_stub_json ~(title : string) (out : Compile.compile_outcome) :
    string option =
  match out.artifacts with
  | None -> None
  | Some arts ->
      let uplc_chars = String.length arts.uplc_text in
      let compiled_code, is_stub, note =
        match pluc_flat_encode arts.uplc_text with
        | Ok flat ->
            let hex = Cabol_common.Cip57.double_cbor_wrap_hex flat in
            (hex, false, "double-CBOR hex via pluc flat encode")
        | Error msg ->
            ("", true, "compiledCode unavailable: " ^ msg)
      in
      let body =
        Printf.sprintf
          {|{"preamble":{"title":"%s","description":"PasCard CIP-57 blueprint (%s)","version":"%s","plutusVersion":"v3","license":"Apache-2.0","language":"%s"},"validators":[{"title":"%s","compiledCode":"%s","compiledCodeNote":"%s","sourceMapPresent":%s,"uplcTextChars":%d}],"definitions":{},"pascardStub":%s,"buildFingerprint":"%s"}|}
          (json_escape title) (json_escape note) language_version language_id
          (json_escape title) (json_escape compiled_code) (json_escape note)
          (match arts.source_map_v3 with
          | Some _ -> "true"
          | None -> "false")
          uplc_chars
          (if is_stub then "true" else "false")
          (json_escape arts.build_fingerprint)
      in
      Some body

(** W11: alias for [blueprint_stub_json]. Same implementation; the
    [pascardStub] flag is [false] when [pluc] produces a real
    [compiledCode]. Exposed so callers can use the non-stub spelling now that
    pluc ledger costs and flat-encode are wired. *)
let blueprint_json ~(title : string) (out : Compile.compile_outcome) :
    string option =
  blueprint_stub_json ~title out
