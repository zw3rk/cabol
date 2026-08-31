(** PasCard vertical smoke: hand CPS / host AST / line surface →
    [Compile.compile_from_cps].

    Gate 3 + C01 steps 1–5+: product track produces UPLC without the CABOL
    surface frontend. Line-oriented [Parse] only; no field access. *)

open Cabol_backend

let language_id = "pascard"

(* W5 / PASC-6 freeze stamp (matches examples/pascard/AUDIT-FREEZE.md). *)
let language_version = "0.1.0-rc1"

type surface_version = V1 | V2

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

(** Attach a filled (non-stub) spending view from fixture out-ref index.

    [Spending.make] → [is_stub = false]. Metadata is injected at lower as
    [own_ref_index] / [spending_is_stub] lets (see [Lower.inject_host_metadata]). *)
let with_spending_view_index ~(tx_id : string) ~(index : int)
    (prog : Ast.program) : Ast.program =
  let own_ref =
    Cabol_kernel.Spending.make_out_ref
      (Cabol_kernel.Types.Tx_id.of_string tx_id)
      ~index
  in
  let view = Cabol_kernel.Spending.make ~own_ref () in
  { prog with spending_view = Some view }

(** Fixture: redeemer [Int n] + [Require (Eq (Var "redeemer_tag", Int n))].

    Lower injects [Let redeemer_tag = n]; residual [PEq] when compared. *)
let require_redeemer_tag_ast ?(name = "PasCard-redeemer-req")
    ?(params = [ "ctx" ]) ~(tag : int) () : Ast.program =
  let body =
    Ast.Require
      (Ast.Eq (Ast.Var "redeemer_tag", Ast.Int tag), "bad redeemer tag")
  in
  ({
     name;
     params;
     body;
     purpose = Some Cabol_kernel.Script_context.Spending;
     spending_view = None;
     script_argument = None;
     target = None;
     redeemer = Some (Ast.Int tag);
     schema = None;
    types = [];
    functions = [];
   }
    : Ast.program)

(** Fixture: filled spending view at [index] + require [own_ref_index = index]. *)
let require_own_ref_index_ast ?(name = "PasCard-own-ref")
    ?(params = [ "ctx" ]) ~(tx_id : string) ~(index : int) () : Ast.program =
  let body =
    Ast.Require
      (Ast.Eq (Ast.Var "own_ref_index", Ast.Int index), "bad own_ref index")
  in
  let prog : Ast.program =
    {
      name;
      params;
      body;
      purpose = Some Cabol_kernel.Script_context.Spending;
      spending_view = None;
      script_argument = None;
      target = None;
      redeemer = None;
      schema = None;
    types = [];
    functions = [];
    }
  in
  with_spending_view_index ~tx_id ~index prog

(** Default-ish config for PasCard smoke (pretty O1, no optional emits). *)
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
let compile_smoke ?config () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let input = make_input (smoke_program ()) in
  Compile.compile_from_cps config input

(* -------------------------------------------------------------------------- *)
(* Host-AST fixtures (Gate 3 deepen)                                          *)
(* -------------------------------------------------------------------------- *)

(** Host-AST always-accept. Body stays bare [Accept]; when [params]
    contains ["ctx"], [Lower.to_cps] rewrites to
    [Let ("_", Var "ctx", Accept)] so the default fixture mentions [ctx]. *)
let always_accept_ast ?(name = "PasCard-accept") ?(params = [ "ctx" ])
    ?(purpose = None) () : Ast.program =
  {
    name;
    params;
    body = Ast.Accept;
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let always_reject_ast ?(name = "PasCard-reject") ?(params = [ "ctx" ])
    ?(purpose = None) ?(message = "pascard-reject") () : Ast.program =
  {
    name;
    params;
    body = Ast.Reject message;
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let if_true_accept_ast ?(name = "PasCard-if-true") ?(params = [ "ctx" ])
    ?(purpose = None) () : Ast.program =
  {
    name;
    params;
    body = Ast.If (Ast.Bool true, Ast.Accept, Ast.Reject "unreachable");
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let require_true_then_accept ?(name = "PasCard-require-true")
    ?(params = [ "ctx" ]) ?(purpose = None) () : Ast.program =
  {
    name;
    params;
    body =
      Ast.Seq (Ast.Require (Ast.Bool true, "should-not-fail"), Ast.Accept);
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let require_false_rejects ?(name = "PasCard-require-false")
    ?(params = [ "ctx" ]) ?(purpose = None) ?(message = "require-false") ()
    : Ast.program =
  {
    name;
    params;
    body = Ast.Seq (Ast.Require (Ast.Bool false, message), Ast.Accept);
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let lovelace_leq_ok ?(name = "PasCard-lovelace-ok") ?(params = [ "ctx" ])
    ?(purpose = None) () : Ast.program =
  {
    name;
    params;
    body =
      Ast.Seq
        ( Ast.RequireLovelaceLeq
            { need = 5; have = 10; message = "lovelace-insufficient" },
          Ast.Accept );
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let lovelace_leq_fail ?(name = "PasCard-lovelace-fail") ?(params = [ "ctx" ])
    ?(purpose = None) ?(message = "lovelace-insufficient") () : Ast.program =
  {
    name;
    params;
    body =
      Ast.Seq
        ( Ast.RequireLovelaceLeq { need = 10; have = 5; message },
          Ast.Accept );
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let require_eq_ok ?(name = "PasCard-require-eq-ok") ?(params = [ "ctx" ])
    ?(purpose = None) () : Ast.program =
  {
    name;
    params;
    body =
      Ast.Seq
        ( Ast.Require (Ast.Eq (Ast.Int 1, Ast.Int 1), "ne"),
          Ast.Accept );
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let require_eq_fail ?(name = "PasCard-require-eq-fail") ?(params = [ "ctx" ])
    ?(purpose = None) ?(message = "ne") () : Ast.program =
  {
    name;
    params;
    body =
      Ast.Seq
        ( Ast.Require (Ast.Eq (Ast.Int 1, Ast.Int 2), message),
          Ast.Accept );
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let require_lt_ok ?(name = "PasCard-require-lt-ok") ?(params = [ "ctx" ])
    ?(purpose = None) () : Ast.program =
  {
    name;
    params;
    body =
      Ast.Seq
        ( Ast.Require (Ast.Lt (Ast.Int 1, Ast.Int 2), "bad"),
          Ast.Accept );
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

(** Multi-asset: need 2 of policyA/tok + 5 lovelace; have 3 of same + 10. *)
let value_leq_ok ?(name = "PasCard-value-leq-ok") ?(params = [ "ctx" ])
    ?(purpose = None) () : Ast.program =
  {
    name;
    params;
    body =
      Ast.Seq
        ( Ast.RequireValueLeq
            {
              need_lovelace = 5;
              have_lovelace = 10;
              need_assets = [ ("policyA", "tok", 2) ];
              have_assets = [ ("policyA", "tok", 3) ];
              message = "value-insufficient";
            },
          Ast.Accept );
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

(** Multi-asset fail: need more of the token than have. *)
let value_leq_fail ?(name = "PasCard-value-leq-fail") ?(params = [ "ctx" ])
    ?(purpose = None) ?(message = "value-insufficient") () : Ast.program =
  {
    name;
    params;
    body =
      Ast.Seq
        ( Ast.RequireValueLeq
            {
              need_lovelace = 5;
              have_lovelace = 10;
              need_assets = [ ("policyA", "tok", 5) ];
              have_assets = [ ("policyA", "tok", 2) ];
              message;
            },
          Ast.Accept );
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

(** C01 step 4: mention program param [ctx] via opaque [Var] under [Let]
    (no [TSelect]; binds then accept). *)
let param_ctx_mentioned_ast ?(name = "PasCard-param-ctx")
    ?(params = [ "ctx" ]) ?(purpose = None) () : Ast.program =
  {
    name;
    params;
    body = Ast.Let ("x", Ast.Var "ctx", Ast.Accept);
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

(** Effective purpose stamp for [Backend_input].

    - Explicit [~purpose] on [compile_program] wins (including [None]).
    - Else [Option.value prog.purpose ~default:Spending] wrapped as
      [Some _]. *)
let effective_purpose ?purpose (prog : Ast.program) :
    Cabol_kernel.Script_context.purpose option =
  match purpose with
  | Some override -> override
  | None ->
      Some
        (Option.value prog.purpose
           ~default:Cabol_kernel.Script_context.Spending)

let compile_cardano_plan ?filename ?output_file ?source ?plutus_primary
    (plan : Lower.cardano_plan) : Compile.compile_outcome =
  match plan with
  | Lower.Scalar { signers; deadline; paid } ->
      Cabol_backend.Residual_sc_pred.compile_residual_sc_legs ~signers
        ?deadline ?paid ()
  | Lower.Threshold { threshold; authorized } ->
      Cabol_backend.Residual_sc_pred.compile_signer_count_ge ~authorized
        ~threshold ()
  | Lower.Always_accept ->
      (* Still a residual, and still gated: compile_accept_all goes through
         compile_program, so the program reads the ScriptContext and refuses a
         non-Spending purpose. It imposes no condition of its own. *)
      Cabol_backend.Residual_sc_pred.compile_accept_all ()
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
          Cabol_backend.Residual_sc_pred.compile_redeemer_legs
            ~scope_name:"pascard-fc02-redeemer" ~accept_site:"fc02-accept"
            ~signer_site:"fc02-signer"
            ~message_site:"fc02-redeemer" ~digest_site:"fc06-hashlock"
            ?message ?digest ~signers ())
  | Lower.Minting { authority; mints_one } ->
      (* Same names the line-scanner route used, for the same reason as the
         redeemer legs: the lowering is identical, so the artifact must be. *)
      Cabol_backend.Residual_sc_pred.compile_minting_legs
        ~scope_name:"pascard-fc04-mint" ~accept_site:"fc04-accept"
        ~mint_site:"fc04-mint-one" ~authority_site:"fc04-authority"
        ~mint_one:mints_one ?authority ()
  | Lower.Datum_bound { beneficiary; deadline } ->
      Datum_bound.compile ~beneficiary ~deadline ()
  | Lower.Script_record { purpose; target; redeemer; signer; validity; gated } ->
      (* The declared purpose/target are facts about the program, not
         overrides: [compile_program] routes here before the legacy
         Spending-only check, because a minting record-surface program
         (redeemer + signer legs) is exactly the composition the backend's
         outermost-purpose rule exists for. [gated] says the m8 narrowing
         surface compiled this plan — there the narrowed variant, stated
         by [with ctx.script as … do], is the gate. *)
      (match (filename, source) with
      | Some filename, Some source -> (
          match plutus_primary with
          | Some primary ->
              Script_record.compile_with_source_located ~purpose ~target
                ~redeemer ~gated ~signer ~validity ~filename
                ~output_file:(Option.value output_file ~default:"out.uplc")
                ~source ~plutus_primary:primary ()
          | None ->
              Script_record.compile_with_source ~purpose ~target ~redeemer
                ~gated ~signer ~validity ~filename
                ~output_file:(Option.value output_file ~default:"out.uplc")
                ~source ())
      | _ ->
          Script_record.compile ~purpose ~target ~redeemer ~gated ~signer
            ~validity ())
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
let backend_target_of (t : Ast.target_version) : Backend_config.target =
  match t with
  | Ast.Cardano_uplc_v1 -> Backend_config.Cardano_uplc_v1
  | Ast.Cardano_uplc_v2 -> Backend_config.Cardano_uplc_v2
  | Ast.Cardano_uplc_v3 -> Backend_config.Cardano_uplc_v3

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
let compile_program_with_source_located ?config ?purpose ~filename ?output_file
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
      let input = make_input ~purpose cps in
      let config =
        match prog.target with
        | Some t ->
            { config with Backend_config.target = backend_target_of t }
        | None -> config
      in
      Compile.compile_from_cps config input
  | Ok (Lower.Cardano plan) -> (
      match plan with
      | Lower.Script_record _ ->
          compile_cardano_plan ~filename ?output_file ~source
            ~plutus_primary plan
      | _ -> (
          match prog.target with
          | Some ((Ast.Cardano_uplc_v1 | Ast.Cardano_uplc_v2) as t) ->
              unsupported_target_outcome t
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
                compile_cardano_plan ~filename ?output_file ~source plan))

(** Like [compile_program], but threads source path / text for residual
    source-map sites (OX-E10 script-record). Pre-review public signature. *)
let compile_program_with_source ?config ?purpose ~filename ?output_file ~source
    (prog : Ast.program) : Compile.compile_outcome =
  compile_program_with_source_located ?config ?purpose ~filename ?output_file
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

let compile_program ?config ?purpose (prog : Ast.program) :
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
      let input = make_input ~purpose cps in
      let config =
        match prog.target with
        | Some t ->
            { config with Backend_config.target = backend_target_of t }
        | None -> config
      in
      Compile.compile_from_cps config input
  | Ok (Lower.Cardano plan) -> (
      match plan with
      | Lower.Script_record _ -> compile_cardano_plan plan
      | _ -> (
          match prog.target with
          | Some ((Ast.Cardano_uplc_v1 | Ast.Cardano_uplc_v2) as t) ->
              unsupported_target_outcome t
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
              else compile_cardano_plan plan))

let compile_parsed_source ?config ?purpose ?(filename = "<input>") ?output_file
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
  (* adv0821 S3 (dispatch honesty): the general compiler route gets FIRST
     refusal. [compile_program] is the arbiter of what PasCard accepts — it
     owns the grammar's lowering and its diagnostics — so it runs before the
     contract-specific routes below, and its diagnostics are never replaced
     by a fast-path's opinion.

     Equivalences that make the reorder behavior-preserving on the shapes the
     old fixture-first dispatch used to win:
     - the canonical FC01/FC03 shapes lower to exactly the [Lower.Scalar] /
       [Lower.Threshold] plans the old candidate predicates demanded, and
       the typed route and the general route finish in the same
       [compile_cardano_plan] call on the same plan, so the general route
       serves them directly with byte-identical artifacts (pinned by the
       PC-ID-02 canonical/legacy agreement tests). The typed fast-path
       dispatch on literal fixture values is deleted, not reordered.
     - the residual line-DSL shapes compile through the same
       [Residual_sc_pred] builders on both routes, and remain reachable
       through [compile_source]'s parse-error branch (the line DSL and its
       MODE directives are outside the Menhir grammar), so their established
       diagnostics and stamps survive unchanged there.
     - the FC05 recovery vault is a contract-specific route for a shape the
       general lower refuses ("canonical Cardano program permits only
       require predicates followed by accept"), so it still runs — but only
     after the general route has refused, never ahead of it. *)
  match
    (match detailed with
    | Some d ->
        compile_program_with_source_located ?config ?purpose ~filename
          ?output_file ~source:src
          ~plutus_primary:
            (Parse_checked.plutus_primary_of_detailed ~filename d)
          prog
    | None ->
        compile_program_with_source ?config ?purpose ~filename ?output_file
          ~source:src prog)
  with
  | { artifacts = Some _; _ } as out -> out
  | { artifacts = None; _ } as general_out -> (
      (* The general compiler refused; its diagnostics stay primary. The
         recovery vault may still compile the one exact FC05 shape it owns.
         When it also refuses, try Canonical V2 (exact flagship admission —
         near-misses stay rejected) before the residual scanner's opinion is
         appended as a SECONDARY diagnostic. *)
      match Recovery_vault.compile_checked_source src with
      | Ok compiled ->
          { artifacts = Some compiled.artifact.backend; diagnostics = [] }
      | Error _ -> (
          match Canonical_v2.compile_source ?config ?purpose src with
          | { artifacts = Some _; _ } as vault_out -> vault_out
          | _ -> (
              match Residual_sc_surface.classify ?purpose src with
              | Residual_sc_surface.Classified_error (msg, line) ->
                  let scanner = Residual_sc_surface.error_outcome ?line msg in
                  {
                    general_out with
                    diagnostics = general_out.diagnostics @ scanner.diagnostics;
                  }
              | _ -> general_out)))

(** Grammar/scanner fallback helpers. *)
let parse_error_outcome ?notes msg : Compile.compile_outcome =
  { artifacts = None; diagnostics = [ Diagnostic.error ~code:"PC-PARSE" ~message:msg ?notes ~language_id ~origin:Diagnostic.Parser () ] }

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
    the lexer). Used for route ownership — never scan raw source text. *)
let fold_surface_tokens (src : string) ~(f : 'a -> Parser.token -> 'a)
    (init : 'a) : 'a =
  let lexbuf = Lexing.from_string src in
  let rec loop acc =
    match Lexer.token lexbuf with
    | exception Lexer.Error _ -> acc
    | Parser.EOF -> acc
    | tok -> loop (f acc tok)
  in
  try loop init with _ -> init

(** Script-argument / narrowing surface: real [plutus], [with…as…do], or
    [params … : ScriptContext] tokens — not comment/string text. *)
let looks_like_script_argument_surface (src : string) : bool =
  let state = fold_surface_tokens src ~f:(fun st tok -> st @ [ tok ]) [] in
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

(** Legacy line-form [require-tx-*] without Wirth [begin] — public V2 keeps
    Canonical V2's refusal for every program name and every operand spelling.
    Explicit [~surface_version:V1] still accepts residual. *)
let line_form_require_tx_surface (src : string) : bool =
  if Parse_rd.source_has_begin_kw src then false
  else
    let has_require_tx = ref false in
    let () =
      fold_surface_tokens src
        ~f:(fun () tok ->
          match tok with
          | Parser.REQUIRE_TX_SIGNED_BY | Parser.REQUIRE_TX_SIGNER_COUNT
          | Parser.REQUIRE_TX_LOWER_BOUND | Parser.REQUIRE_TX_VALUE_PAID_TO
          | Parser.REQUIRE_TX_REDEEMER_MESSAGE | Parser.REQUIRE_TX_REDEEMER_SHA256
            ->
              has_require_tx := true
          | _ -> ())
        ()
    in
    !has_require_tx

(** Line-form scalar [require-eq]/[require-le]… without Wirth [begin] or
    case/when structure — public V2 keeps Canonical V2's refusal for every
    program name; explicit V1 still accepts residual. *)
let line_form_scalar_require_surface (src : string) : bool =
  if Parse_rd.source_has_begin_kw src then false
  else
    let has_scalar_req = ref false in
    let has_case_shape = ref false in
    let () =
      fold_surface_tokens src
        ~f:(fun () tok ->
          match tok with
          | Parser.REQUIRE_EQ | Parser.REQUIRE_NE | Parser.REQUIRE_LT
          | Parser.REQUIRE_LE | Parser.REQUIRE_GT | Parser.REQUIRE_GE
          | Parser.REQUIRE_BETWEEN | Parser.REQUIRE_TRUE | Parser.REQUIRE_FALSE
            ->
              has_scalar_req := true
          | Parser.WHEN | Parser.END_CASE | Parser.CASE | Parser.VARIANT
          | Parser.OTHERWISE ->
              has_case_shape := true
          | _ -> ())
        ()
    in
    !has_scalar_req && not !has_case_shape

(** Menhir AST surface (when-bind, typed variants, require-eq/le) — token
    ownership, not raw substring. *)
let looks_like_menhir_structured_surface (src : string) : bool =
  let seen_type = ref false in
  fold_surface_tokens src ~f:(fun acc tok ->
      match tok with
      | Parser.WHEN | Parser.END_CASE | Parser.REQUIRE_EQ | Parser.REQUIRE_LE ->
          true
      | Parser.TYPE ->
          seen_type := true;
          acc
      | Parser.VARIANT when !seen_type -> true
      | _ -> acc)
    false

(** Compatibility wrapper for the pre-OX-E10 public [Smoke] surface.
    The current router no longer needs this predicate, but installed clients
    can still depend on its structural program-header classification. *)
let public_v2_same_name_non_candidate (src : string) : bool =
  let header_name =
    try
      let lexbuf = Lexing.from_string src in
      let rec skip () =
        match Lexer.token lexbuf with
        | Parser.NEWLINE -> skip ()
        | token -> token
      in
      match skip () with
      | Parser.PROGRAM -> (
          match skip () with
          | Parser.IDENT spelling -> Some spelling
          | _ -> None)
      | _ -> None
    with _ -> None
  in
  match header_name with
  | None -> false
  | Some spelling ->
      let n = String.lowercase_ascii spelling in
      String.equal n "canonicalclaim"
      || String.equal n "canonicalthreshold"
      || String.equal n "legacyclaim"

let compile_source_grammar_miss_fallback ?purpose
    (grammar_err : Parse_checked.parse_error) src =
  (* Historical V1 public compile surface: generic Menhir [Parser.Error] is
     [PASC-E2001] at the structured seam (OX-E10 check keeps that code), but
     residual arbitration / goldens expect [PC-PARSE] with the same span.
     Owned [Parse_diag] codes (E21xx/E22xx/…) and lexer [PASC-E1001] stay. *)
  let grammar_diag =
    let d = Parse_checked.diagnostic_of_parse_error grammar_err in
    if String.equal d.Diagnostic.code "PASC-E2001" then
      (* Remap generic Menhir [Parser.Error] to historical [PC-PARSE] while
         keeping the structured primary span; embed [line N:] in the message
         so legacy goldens that scan [message] still see a location. *)
      {
        d with
        Diagnostic.code = "PC-PARSE";
        message =
          Printf.sprintf "line %d: %s" grammar_err.Parse_diag.line_start
            d.message;
      }
    else d
  in
  let grammar_line = grammar_err.Parse_diag.line_start in
  match Residual_sc_surface.try_compile ?purpose src with
  | Some ({ artifacts = Some _; _ } as out) -> out
  | Some ({ artifacts = None; diagnostics } as out) -> (
      let scanner_line =
        List.find_map
          (fun (d : Diagnostic.t) ->
             Option.map (fun loc -> loc.Diagnostic.line_start) d.primary)
          diagnostics
      in
      match (Some grammar_line, scanner_line) with
      | Some gl, Some sl when sl < gl ->
          (* Earlier scanner complaint than the grammar failure: grammar stays
             primary (adv0821). Append scanner diagnostics as secondary so
             PC-RESIDUAL-SC remains observable without a same-line primary swap. *)
          let grammar : Compile.compile_outcome =
            {
              artifacts = None;
              diagnostics =
                [
                  {
                    grammar_diag with
                    Diagnostic.notes =
                      grammar_diag.Diagnostic.notes
                      @ [
                          Printf.sprintf
                            "the residual line-scanner (line %d) also rejects \
                             this source: %s"
                            sl
                            (String.concat "; "
                               (List.map Diagnostic.to_string diagnostics));
                        ];
                  };
                ];
            }
          in
          {
            grammar with
            diagnostics = grammar.diagnostics @ diagnostics;
          }
      | Some gl, Some sl when sl = gl ->
          (* Same-line tie: scanner stays primary; append parse secondary so
             extra-params grammar refusals remain visible without swapping MODE
             ownership. *)
          {
            out with
            diagnostics = out.diagnostics @ [ grammar_diag ];
          }
      | _ -> out)
  | None ->
      ({ artifacts = None; diagnostics = [ grammar_diag ] }
        : Compile.compile_outcome)

let compile_source_v1 ?config ?purpose ?(filename = "<input>") (src : string) :
    Compile.compile_outcome =
  match Nongoal.detect ~filename src with
  | Some hit -> nongoal_outcome hit
  | None -> (
      match Parse_checked.of_string_detailed ~filename src with
      | Ok d ->
          compile_parsed_source ?config ?purpose ~filename ~detailed:d src
            (Parse_checked.program_of_detailed d)
      | Error err -> compile_source_grammar_miss_fallback ?purpose err src)

let compile_source_v2 ?config ?purpose ?(filename = "<input>") ?output_file
    (src : string) : Compile.compile_outcome =
  (* Mandatory OX-E11 preflight: before script-argument, Canonical V2, Menhir,
     or residual fallbacks so none can bypass a dedicated non-goal hit. *)
  match Nongoal.detect ~filename src with
  | Some hit -> nongoal_outcome hit
  | None ->
  if looks_like_script_argument_surface src then
    match Parse_checked.of_string_detailed ~filename src with
    | Ok d ->
        compile_parsed_source ?config ?purpose ~filename ?output_file
          ~detailed:d src (Parse_checked.program_of_detailed d)
    | Error err -> compile_source_grammar_miss_fallback ?purpose err src
  else
    match
      Canonical_v2.compile_source ?config ?purpose ~filename ?output_file src
    with
    | { artifacts = Some _; _ } as out -> out
    | v2_out -> (
        let grammar_line =
          match v2_out.diagnostics with
          | d :: _ ->
              Option.map
                (fun loc -> loc.Diagnostic.line_start)
                d.Diagnostic.primary
          | [] -> None
        in
        if looks_like_menhir_structured_surface src then
          (* Line-form scalar require-* (no begin / no when) stays fail-closed
             on public V2 after Canonical V2 refuses — every program name.
             When-bind without begin still falls through to residual via
             grammar-miss. Explicit [~surface_version:V1] accepts residual. *)
          if
            Diagnostic.has_error v2_out.diagnostics
            && line_form_scalar_require_surface src
          then v2_out
          else
            match Parse_checked.of_string_detailed ~filename src with
            | Ok d ->
                compile_parsed_source ?config ?purpose ~filename ?output_file
                  ~detailed:d src (Parse_checked.program_of_detailed d)
            | Error err ->
                compile_source_grammar_miss_fallback ?purpose err src
        else
          match Residual_sc_surface.try_compile ?purpose src with
          | Some ({ artifacts = Some _; _ } as out) ->
              if line_form_require_tx_surface src then v2_out else out
          | Some scanner_out -> (
              let scanner_line =
                List.find_map
                  (fun (d : Diagnostic.t) ->
                     Option.map (fun loc -> loc.Diagnostic.line_start) d.primary)
                  scanner_out.diagnostics
              in
              match (grammar_line, scanner_line) with
              | Some gl, Some sl when sl < gl -> (
                  (* Scanner complained earlier: keep full structured V2
                     diagnostics as primary ownership; annotate the first
                     canonical diagnostic and append scanner secondaries. *)
                  match v2_out.diagnostics with
                  | [] -> scanner_out
                  | first :: rest ->
                      let note =
                        Printf.sprintf
                          "the residual line-scanner (line %d) also rejects \
                           this source: %s"
                          sl
                          (String.concat "; "
                             (List.map Diagnostic.to_string
                                scanner_out.diagnostics))
                      in
                      let first =
                        {
                          first with
                          Diagnostic.notes = first.Diagnostic.notes @ [ note ];
                        }
                      in
                      {
                        artifacts = None;
                        diagnostics =
                          (first :: rest) @ scanner_out.diagnostics;
                      })
              | Some gl, Some sl when sl = gl ->
                  (* Same-line tie: scanner stays primary; append the full
                     structured canonical diagnostics (never rebuild PC-PARSE). *)
                  {
                    scanner_out with
                    diagnostics =
                      scanner_out.diagnostics @ v2_out.diagnostics;
                  }
              | _ -> scanner_out)
          | None ->
              if Diagnostic.has_error v2_out.diagnostics then v2_out
              else
                parse_error_outcome
                  "PasCard: canonical v2 did not accept this source")

let compile_source ?config ?purpose ?(surface_version = V2) (src : string) =
  match surface_version with
  | V2 -> compile_source_v2 ?config ?purpose src
  | V1 -> compile_source_v1 ?config ?purpose src

(** Static admission check — no backend compile / no UPLC emit.

    Script-argument: structured Menhir [Parse_diag] + Typing + (when applicable)
    [Script_record.check_with_source]. Non-script: [Canonical_v2.check_source]
    admit seam (not bare parse→[]). Never scans formatted parse-exception text. *)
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

let menhir_check_source ~filename src =
  match Parse_checked.of_string_detailed ~filename src with
  | Error err -> [ Parse_checked.diagnostic_of_parse_error err ]
  | Ok d -> (
      let typing = Parse_checked.validate_detailed ~filename d in
      if Diagnostic.has_error typing then typing
      else if looks_like_script_argument_surface src then
        typing
        @ script_argument_lowering_check ~filename src
            (Parse_checked.program_of_detailed d)
            ~plutus_primary:
              (Parse_checked.plutus_primary_of_detailed ~filename d)
            ()
      else typing)

let check_source ?(filename = "<input>") (src : string) : Diagnostic.t list =
  match Nongoal.detect ~filename src with
  | Some hit -> (nongoal_outcome hit).diagnostics
  | None ->
      if looks_like_script_argument_surface src then
        menhir_check_source ~filename src
      else (
        match Canonical_v2.parse ~filename src with
        | Ok _ -> Canonical_v2.check_source ~filename src
        | Error v2_err ->
            if looks_like_menhir_structured_surface src then (
              if line_form_scalar_require_surface src then
                diagnostics_of_bridge_error ~filename v2_err
              else
                match Parse_checked.of_string_detailed ~filename src with
                | Ok d -> Parse_checked.validate_detailed ~filename d
                | Error _ -> diagnostics_of_bridge_error ~filename v2_err)
            else if line_form_require_tx_surface src then
              diagnostics_of_bridge_error ~filename v2_err
            else (
              match Residual_sc_surface.classify src with
              | Residual_sc_surface.Classified_residual _ -> []
              | Residual_sc_surface.Classified_error (msg, line) ->
                  (Residual_sc_surface.error_outcome ?line msg).diagnostics
              | Residual_sc_surface.Classified_not_residual ->
                  menhir_check_source ~filename src))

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

(** Parse [path] then compile via grammar-first public route.

    I/O or parse failure → [artifacts = None] + [PC-PARSE] Error. *)
let compile_file ?config ?purpose ?(surface_version = V2) ?output_file (path : string) :
    Compile.compile_outcome =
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
              ~language_id ~origin:Diagnostic.Parser ();
          ];
      }
  | Ok src -> (
      match surface_version with
      | V2 ->
          compile_source_v2 ?config ?purpose ~filename:path ?output_file src
      | V1 ->
          compile_source_v1 ?config ?purpose ~filename:path src)

(** [Let ("x", Int n, Seq (Require (Eq (Var "x", Int n), …), Accept))].

    Residual [Eq] lowers to CPS [PEq] (not host-fold). *)
let require_eq_var_ok ?(name = "PasCard-require-eq-var-ok")
    ?(params = [ "ctx" ]) ?(purpose = None) ?(n = 1) () : Ast.program =
  {
    name;
    params;
    body =
      Ast.Let
        ( "x",
          Ast.Int n,
          Ast.Seq
            ( Ast.Require (Ast.Eq (Ast.Var "x", Ast.Int n), "ne"),
              Ast.Accept ) );
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

(** C01-shaped vesting/refund showcase.

    Models a vesting-style require chain with host-folded deadline and
    amount constants plus a redeemer-tag residual [PEq] — exercises the
    full M3 vertical ([No_fields]) without ScriptContext field access:
    - [redeemer = Some Unit] → [Lower.inject_host_metadata] emits
      [Let redeemer_tag = 0] around the body;
    - [Eq (Var "redeemer_tag", Int 0)] → residual [PEq] (redeemer in Require);
    - [Lt (500, 1000)] → host-folded true (deadline-shaped constant check);
    - [RequireLovelaceLeq {need=5; have=10}] → host-fold true (sufficient funds).
    Then [Accept]. Compiles green under [No_fields]. *)
let vesting_refund_ast ?(name = "PasCard-vesting-refund")
    ?(params = [ "ctx" ]) ?(purpose = None) () : Ast.program =
  let body =
    Ast.Seq
      ( Ast.Require
          (Ast.Eq (Ast.Var "redeemer_tag", Ast.Int 0), "bad redeemer tag"),
        Ast.Seq
          ( Ast.Require
              (Ast.Lt (Ast.Int 500, Ast.Int 1000), "deadline not reached"),
            Ast.Seq
              ( Ast.RequireLovelaceLeq
                  { need = 5; have = 10; message = "insufficient lovelace" },
                Ast.Accept ) ) )
  in
  {
    name;
    params;
    body;
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = Some Ast.Unit;
    schema = None;
    types = [];
    functions = [];
  }

(** C06-shaped minting policy showcase (non-Spending purpose).

    Same require-chain shape as [vesting_refund_ast] but stamped
    [purpose = Some Minting] — a non-Spending fixture that still compiles
    green under [No_fields]. Used to assert purpose Minting reaches the
    [Backend_input] path. *)
let minting_policy_c06_ast ?(name = "PasCard-minting-c06")
    ?(params = [ "ctx" ]) ?(purpose = Some Cabol_kernel.Script_context.Minting)
    () : Ast.program =
  let body =
    Ast.Seq
      ( Ast.Require
          (Ast.Eq (Ast.Var "redeemer_tag", Ast.Int 0), "bad redeemer tag"),
        Ast.Seq
          ( Ast.Require (Ast.Lt (Ast.Int 0, Ast.Int 1), "deadline not reached"),
            Ast.Seq
              ( Ast.RequireLovelaceLeq
                  { need = 5; have = 10; message = "insufficient lovelace" },
                Ast.Accept ) ) )
  in
  {
    name;
    params;
    body;
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = Some Ast.Unit;
    schema = None;
    types = [];
    functions = [];
  }

(** C02-shaped multi-sig threshold with **residual** comparison.

    Binds [n_signers = present] then [Require (Le (threshold, Var n_signers))]
    so lower emits CPS [PLte] (not host-fold of two constants). Still not
    ScriptContext signatory-list decode (SC-decode blocked). *)
let multi_sig_threshold_c02_ast ?(name = "PasCard-msig-c02")
    ?(params = [ "ctx" ]) ?(purpose = None) ~(threshold : int)
    ~(present : int) () : Ast.program =
  {
    name;
    params;
    body =
      Ast.Let
        ( "n_signers",
          Ast.Int present,
          Ast.Seq
            ( Ast.Require
                ( Ast.Le (Ast.Int threshold, Ast.Var "n_signers"),
                  "multi-sig threshold not met" ),
              Ast.Accept ) );
    purpose;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

(** C03-shaped schema + purpose lock (host fingerprint + residual purpose tag).

    Host-folds [Schema.content_fingerprint] equality for the declared layout;
    residual [Eq (Var "purpose_tag", Int 0)] for Spending tag injection
    (0 = Spending stand-in). Not full ADR-038 deploy lock. *)
let schema_purpose_lock_c03_ast ?(name = "PasCard-schema-c03")
    ?(params = [ "ctx" ]) () : Ast.program =
  let open Cabol_kernel in
  let expected =
    Schema.make ~name:"VestingDatum" ~version:1
      ~fields:
        [
          { Schema.name = "beneficiary"; typ = "PubKeyHash" };
          { Schema.name = "deadline"; typ = "PosixTime" };
        ]
  in
  let actual =
    Schema.make ~name:"VestingDatum" ~version:1
      ~fields:
        [
          { Schema.name = "beneficiary"; typ = "PubKeyHash" };
          { Schema.name = "deadline"; typ = "PosixTime" };
        ]
  in
  let fp_ok =
    String.equal
      (Schema.content_fingerprint expected)
      (Schema.content_fingerprint actual)
  in
  let body =
    Ast.Let
      ( "purpose_tag",
        Ast.Int 0,
        (* Spending stand-in *)
        Ast.Seq
          ( Ast.Require
              (Ast.Bool fp_ok, "schema fingerprint mismatch"),
            Ast.Seq
              ( Ast.Require
                  ( Ast.Eq (Ast.Var "purpose_tag", Ast.Int 0),
                    "purpose not Spending" ),
                Ast.Accept ) ) )
  in
  let surface_schema : Ast.schema_decl =
    {
      schema_name = "VestingDatum";
      schema_version = 1;
      fields = [ ("beneficiary", "PubKeyHash"); ("deadline", "PosixTime") ];
    }
  in
  {
    name;
    params;
    body;
    purpose = Some Script_context.Spending;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = Some surface_schema;
    types = [];
    functions = [];
  }

(** The [Backend_input.t] that [compile_program] feeds to
    [Compile.compile_from_cps]: lower via [Lower.to_cps], then [make_input]
    stamped with [effective_purpose]. Exposed so tests can assert the
    purpose stamp actually reaches the backend input on non-Spending
    fixtures (the real compile path, not just the parsed program field).
    Lower failure → [Error msg]. *)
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

(** Inject Lets from [to_script_context_data] via [Data_project] paths.
    Metadata (purpose / view / redeemer tag) still stamped from the host
    fixture record so lower inject stays consistent. *)
let with_sc_data_project (fx : Cabol_kernel.Sc_fixture.t) (prog : Ast.program)
    : (Ast.program, string) result =
  let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
  match project_sc_data_int_bindings ctx with
  | Error e -> Error e
  | Ok binds ->
      let body =
        List.fold_left
          (fun body (name, n) -> Ast.Let (name, Ast.Int n, body))
          prog.body binds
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
      Ok { prog with body; purpose; spending_view; redeemer }

(** C01-shaped residual that only uses SC-Data-projectable fields
    (redeemer + deadline; no lovelace — those are flat-only in the
    minimal skeleton). *)
let c01_sc_data_only_ast ?(name = "PasCard-c01-sc-data") () : Ast.program =
  {
    name;
    params = [ "ctx" ];
    body =
      Ast.Seq
        ( Ast.Require
            (Ast.Eq (Ast.Var "redeemer_tag", Ast.Int 0), "bad redeemer"),
          Ast.Seq
            ( Ast.Require
                (Ast.Lt (Ast.Int 500, Ast.Var "deadline_ms"), "deadline"),
              Ast.Accept ) );
    purpose = None;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

(** Compile + BE-009 with_data using SC Data_project inject (not flat). *)
let eval_with_sc_data_project (fx : Cabol_kernel.Sc_fixture.t)
    (prog : Ast.program) :
    Compile.compile_outcome * Eval_reference.t * (Ast.program, string) result =
  match with_sc_data_project fx prog with
  | Error e as err ->
      ( {
          Compile.artifacts = None;
          diagnostics =
            [
              Diagnostic.error ~code:"PC-SC-DATA" ~message:e
                ~origin:Diagnostic.Lowering ~language_id ();
            ];
        },
        Eval_reference.Failure e,
        err )
  | Ok prog' ->
      let out = compile_program prog' in
      let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
      let ev =
        match out.artifacts with
        | None -> Eval_reference.Failure "compile failed"
        | Some arts -> Eval_reference.evaluate_validator_with_data arts ctx
      in
      (out, ev, Ok prog')

(** C01 vesting-shaped body using fixture-bound names (no host redeemer
    inject conflict): requires redeemer_tag=0, deadline_ms>500, lovelace. *)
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

(** Like [eval_with_sc_fixture] but apply the fixture's ScriptContext
    [Data] blob via [evaluate_validator_with_data] (S1 / PASC-3 path).
    Residual FE programs that ignore the arg still evaluate to unit.

    Emits the stable [PASC-FIXTURE-RESIDUAL] Warning (W5-016) — the flat
    host [Let] inject from [with_sc_fixture] is still in effect alongside
    the SC-Data blob. *)
let eval_with_sc_fixture_data (fx : Cabol_kernel.Sc_fixture.t)
    (prog : Ast.program) : Compile.compile_outcome * Eval_reference.t =
  let prog = with_sc_fixture fx prog in
  let out = compile_program prog in
  let out = with_fixture_residual_warning out in
  let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "compile failed"
    | Some arts -> Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(* -------------------------------------------------------------------------- *)
(* PASC-5: cost report stub + CIP-57 blueprint stub (PasCard-native JSON)     *)
(* -------------------------------------------------------------------------- *)

(** Escape a string for JSON double-quoted contexts (minimal). *)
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

(** S1 residual: apply [UnConstrData] to the [ctx] parameter then halt unit.

    Proves the compiled validator **uses** the ScriptContext Data argument
    (not ignore). Requires BE-009 [unConstrData]. Pair result is discarded. *)
let residual_use_sc_data_cps ?(name = "PasCard-use-sc-data") () :
    Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  let body =
    Cps_builder.letcont sp "k_uc" [ "pair" ]
      (Cps_builder.halt sp (Cps_builder.unit sp))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_uc")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_residual_use_sc_data ?config () : Compile.compile_outcome =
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
  let program = residual_use_sc_data_cps () in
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
  Compile.compile_from_cps config input

let eval_residual_use_sc_data (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_use_sc_data () in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "compile residual_use_sc_data failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** W6 / NR-SC-DATA-CEK: residual that **projects the redeemer field** from a
    ScriptContext Data blob and accepts iff it equals [0].

    Unlike [residual_use_sc_data_cps] (which only proves the [ctx] arg is
    forced via a single [UnConstrData] then halts), this walks the
    ScriptContext product to the redeemer integer and branches on its value:

    - [PUnConstrData] ctx → pair [Pair(tag, fields)]
    - [PSndPair] → fields = [txInfo; redeemer; scriptInfo]
    - [PTailList] → rest, skipping txInfo
    - [PHeadList] → redeemer Data ([I redeemer_int])
    - [PUnIData] → redeemer_int
    - [PEq] vs [0] → bool
    - [TIf] → halt unit / [TError "redeemer"]

    Uses only primops already in the BE-009 CEK fragment
    ([UnConstrData]/[SndPair]/[TailList]/[HeadList]/[UnIData]/[equalsInteger]/
    [ifThenElse]); mirrors the field-access chains in
    [Transform_validate] ([ValidateTimeAfter]). Same compiled residual, two
    different SC Data blobs → opposite outcomes is the anti-theater bar for
    field-dependent CEK. *)
let residual_project_redeemer_cps ?(name = "PasCard-project-redeemer") () :
    Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  let body =
    Cps_builder.letcont sp "k_uc" [ "pair" ]
      (Cps_builder.letcont sp "k_snd" [ "fields" ]
         (Cps_builder.letcont sp "k_tail" [ "rest" ]
            (Cps_builder.letcont sp "k_head" [ "rdata" ]
               (Cps_builder.letcont sp "k_uni" [ "rint" ]
                  (Cps_builder.letcont sp "k_eq" [ "is_zero" ]
                     (Cps_builder.if_ sp (Cps_builder.var sp "is_zero")
                        (Cps_builder.halt sp (Cps_builder.unit sp))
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

let compile_residual_project_redeemer ?config () : Compile.compile_outcome =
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
  let program = residual_project_redeemer_cps () in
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
  Compile.compile_from_cps config input

let eval_residual_project_redeemer (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_project_redeemer () in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "compile residual_project_redeemer failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** W7 / NR-SC-DATA-CEK: residual that projects the vesting deadline integer
    from a ScriptContext Data blob (Spending) and accepts iff a teaching
    lower-bound [500] is strictly less than the deadline.

    The deadline lives deep inside the SC Data blob:

{v
ScriptContext = Constr 0 [ txInfo; redeemer; scriptInfo ]
scriptInfo (Spending) = Constr 1 [ txOutRef; maybeDatum ]
maybeDatum (Just) = Constr 0 [ VestingDatum ]
VestingDatum = Constr 0 [ B beneficiary; I deadline ]
v}

    Each [Constr] is opened with [UnConstrData] (yielding a
    [Pair(Integer, List Data)]) whose second component is the field list; the
    field list is then walked with [TailList]/[HeadList]. All tags and indices
    come from [Cabol_kernel.Plutus] ([Script_context]/[ScriptInfo]/[Maybe])
    and [Sc_fixture] — not guessed.

    Primop walk (the redeemer residual is the first two lines; the deadline
    residual continues past redeemer into [scriptInfo]):

{v
PUnConstrData ctx   → pair            -- Pair(0, [txInfo; redeemer; scriptInfo])
PSndPair            → fields          -- [txInfo; redeemer; scriptInfo]
PTailList           → [redeemer; scriptInfo]   (skip txInfo)
PTailList           → [scriptInfo]             (skip redeemer)
PHeadList           → scriptInfo       -- Constr 1 [txOutRef; maybeDatum]
PUnConstrData       → Pair(1, [txOutRef; maybeDatum])
PSndPair            → [txOutRef; maybeDatum]
PTailList           → [maybeDatum]     (skip txOutRef)
PHeadList           → maybeDatum       -- Constr 0 [VestingDatum]  (Just)
PUnConstrData       → Pair(0, [VestingDatum])
PSndPair            → [VestingDatum]
PHeadList           → VestingDatum     -- Constr 0 [B beneficiary; I deadline]
PUnConstrData       → Pair(0, [B beneficiary; I deadline])
PSndPair            → [B beneficiary; I deadline]
PTailList           → [I deadline]     (skip beneficiary)
PHeadList           → ddeadline        -- Data (I deadline)
PUnIData            → deadline         -- Integer
PLt [500; deadline] → ok               -- accept iff 500 < deadline
TIf ok (halt unit) (error "deadline")
v}

    Uses only primops already in the BE-009 CEK fragment
    ([UnConstrData]/[SndPair]/[TailList]/[HeadList]/[UnIData]/
    [lessThanInteger]/[ifThenElse]); the same fragment the redeemer residual
    relies on. Same compiled residual, two SC Data blobs with different
    deadline fields → opposite outcomes (anti-theater for field-dependent
    CEK). The teaching constant [500] sits between the accept fixture
    (deadline 1000) and the reject fixture (deadline 400). *)
let residual_project_deadline_cps
    ?(name = "PasCard-project-deadline")
    ?(lower_bound = 500) () : Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  (* Nested continuation chain mirroring [residual_project_redeemer_cps] but
     continued past the redeemer field into [scriptInfo], then down the
     Spending [Constr 1] → Maybe Just → [VestingDatum] constructors to reach
     the deadline integer. Every continuation binds a distinct variable so
     each primop reads the variable produced by the step immediately above. *)
  let body =
    (* ctx → Pair(tag, [txInfo; redeemer; scriptInfo]) *)
    Cps_builder.letcont sp "k_ctx_uc" [ "sc_pair" ]
      (* sc_pair → [txInfo; redeemer; scriptInfo] *)
      (Cps_builder.letcont sp "k_sc_snd" [ "sc_fields" ]
         (* skip txInfo → [redeemer; scriptInfo] *)
         (Cps_builder.letcont sp "k_skip_txinfo" [ "after_txinfo" ]
            (* skip redeemer → [scriptInfo] *)
            (Cps_builder.letcont sp "k_skip_redeemer" [ "just_script_info" ]
               (* scriptInfo = Constr 1 [txOutRef; maybeDatum] *)
               (Cps_builder.letcont sp "k_script_info" [ "script_info" ]
                  (* scriptInfo → Pair(1, [txOutRef; maybeDatum]) *)
                  (Cps_builder.letcont sp "k_si_uc" [ "si_pair" ]
                     (* si_pair → [txOutRef; maybeDatum] *)
                     (Cps_builder.letcont sp "k_si_snd" [ "si_fields" ]
                        (* skip txOutRef → [maybeDatum] *)
                        (Cps_builder.letcont sp "k_skip_outref" [ "after_outref" ]
                           (* maybeDatum = Constr 0 [VestingDatum]  (Just) *)
                           (Cps_builder.letcont sp "k_maybe" [ "maybe_datum" ]
                              (* maybeDatum → Pair(0, [VestingDatum]) *)
                              (Cps_builder.letcont sp "k_mb_uc" [ "mb_pair" ]
                                 (* mb_pair → [VestingDatum] *)
                                 (Cps_builder.letcont sp "k_mb_snd" [ "mb_fields" ]
                                    (* VestingDatum = Constr 0 [B ben; I deadline] *)
                                    (Cps_builder.letcont sp "k_datum" [ "datum" ]
                                       (* VestingDatum → Pair(0, [B ben; I deadline]) *)
                                       (Cps_builder.letcont sp "k_vd_uc" [ "vd_pair" ]
                                          (* vd_pair → [B ben; I deadline] *)
                                          (Cps_builder.letcont sp "k_vd_snd"
                                             [ "vd_fields" ]
                                             (* skip beneficiary → [I deadline] *)
                                             (Cps_builder.letcont sp
                                                "k_skip_beneficiary"
                                                [ "after_ben" ]
                                                (* deadline Data (I deadline) *)
                                                (Cps_builder.letcont sp
                                                   "k_ddl_data" [ "ddl_data" ]
                                                   (* deadline Data → Integer *)
                                                   (Cps_builder.letcont sp
                                                      "k_ddl_int" [ "ddl_int" ]
                                                      (* accept iff
                                                         lower_bound < deadline *)
                                                      (Cps_builder.letcont sp
                                                         "k_lt" [ "ok" ]
                                                         (Cps_builder.if_ sp
                                                            (Cps_builder.var sp
                                                               "ok")
                                                            (Cps_builder.halt sp
                                                               (Cps_builder.unit
                                                                  sp))
                                                            (Cps_builder.error sp
                                                               "deadline"))
                                                         (Cps_builder.prim sp
                                                            Cps_ast.PLt
                                                            [
                                                              Cps_builder.int sp
                                                                lower_bound;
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
                                       (Cps_builder.prim sp Cps_ast.PUnConstrData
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
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_residual_project_deadline ?config () : Compile.compile_outcome =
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
  let program = residual_project_deadline_cps () in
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
  Compile.compile_from_cps config input

let eval_residual_project_deadline (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_project_deadline () in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "compile residual_project_deadline failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** W8 / NR-SC-DATA-CEK: combined residual that projects **both** the
    redeemer integer and the vesting deadline integer from a single
    ScriptContext Data blob and accepts iff
    [redeemer == 0] **and** [teaching lower-bound 500 < deadline].

    Composition is a short-circuit conjunction over the BE-009 CEK
    fragment: the redeemer walk
    ([UnConstrData]→[SndPair]→[TailList]→[HeadList]→[UnIData]→[PEq]→[TIf])
    from [residual_project_redeemer_cps] gates the deadline descent from
    [residual_project_deadline_cps] in its success branch. Because [ctx]
    is the program parameter, the deadline chain re-projects from [ctx]
    (independent field axis) using its own disjoint continuation names
    ([k_ctx_uc]/[k_sc_snd]/…/vs [k_uc]/[k_snd]/…), so no shadowing
    occurs. The deadline descent itself walks past the redeemer into
    [scriptInfo] → Spending [Constr 1] → Maybe Just → [VestingDatum]
    and compares with [PLt].

    Same compiled residual, three SC Data blobs with different
    redeemer/deadline fields → the three-way anti-theater bar for
    field-dependent CEK: accept (0, 1000) → unit; reject redeemer
    (9, 1000) → Failure; reject deadline (0, 400) → Failure. *)
let residual_project_redeemer_and_deadline_cps
    ?(name = "PasCard-project-redeemer-and-deadline")
    ?(lower_bound = 500) () : Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  (* Deadline descent: a fresh continuation chain (names disjoint from the
     redeemer walk below) that re-projects [ctx] down into the vesting
     deadline integer, accepting iff [lower_bound < deadline]. This whole
     chain becomes the success branch of the redeemer [TIf] — a
     short-circuit conjunction over the CEK fragment. *)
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
                                                            (Cps_builder.halt
                                                               sp
                                                               (Cps_builder
                                                                .unit sp))
                                                            (Cps_builder.error
                                                               sp "deadline"))
                                                         (Cps_builder.prim sp
                                                            Cps_ast.PLt
                                                            [
                                                              Cps_builder.int sp
                                                                lower_bound;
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
     into the deadline axis above; otherwise reject. Continuation/variable
     names ([k_uc]/[pair]/…) are disjoint from the deadline chain so the
     nested [letcont] scopes do not shadow one another. *)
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

let compile_residual_project_redeemer_and_deadline ?config () :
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
  let program = residual_project_redeemer_and_deadline_cps () in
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
  Compile.compile_from_cps config input

let eval_residual_project_redeemer_and_deadline
    (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_project_redeemer_and_deadline () in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure
          "compile residual_project_redeemer_and_deadline failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** W9 / NR-SC-DATA-CEK: residual that projects the **lovelace_have** integer
    from the TxInfo [fee] field of a ScriptContext Data blob and accepts iff
    the teaching [need ≤ have] ([PLte]).

    Teaching fixture convention (S1, [Sc_fixture.data_txinfo_stub]): the
    TxInfo [fee] field is encoded as [I lovelace_have] so CEK residuals can
    project a lovelace axis without a full multi-asset Value map decode.
    Real chain fees are not this encoding — this is a fixture teaching
    convention only, documented here for honesty.

    Walk (depth-3 into the TxInfo field list):
    - [PUnConstrData] ctx → pair [Pair(tag, [txInfo; redeemer; scriptInfo])]
    - [PSndPair] → fields
    - [PHeadList] → txInfo (field 0)
    - [PUnConstrData] txInfo → [Pair(ti_tag, ti_fields)]
    - [PSndPair] → ti_fields = [inputs; refInputs; outputs; fee; …]
    - [PTailList] ×3 → skip inputs/refInputs/outputs, rest = [fee; …]
    - [PHeadList] → fee Data ([I lovelace_have])
    - [PUnIData] → have
    - [PLte] [need; have] → ok (teaching [need=5])
    - [TIf] → halt unit / [TError "lovelace"]

    Uses only primops already in the BE-009 CEK fragment
    ([UnConstrData]/[SndPair]/[HeadList]/[TailList]/[UnIData]/
    [lessThanEqualsInteger]/[ifThenElse]). Same compiled residual, two SC
    Data blobs with different fee fields (accept 10 / reject 3) → opposite
    outcomes is the anti-theater bar for field-dependent CEK. *)
let residual_project_lovelace_cps ?(name = "PasCard-project-lovelace")
    ?(need = 5) () : Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  let body =
    Cps_builder.letcont sp "k_ctx_uc" [ "pair" ]
      (Cps_builder.letcont sp "k_sc_snd" [ "fields" ]
         (Cps_builder.letcont sp "k_head_txinfo" [ "txinfo" ]
            (Cps_builder.letcont sp "k_ti_uc" [ "ti_pair" ]
               (Cps_builder.letcont sp "k_ti_snd" [ "ti_fields" ]
                  (Cps_builder.letcont sp "k_tail1" [ "after_inputs" ]
                     (Cps_builder.letcont sp "k_tail2" [ "after_refinputs" ]
                        (Cps_builder.letcont sp "k_tail3" [ "after_outputs" ]
                           (Cps_builder.letcont sp "k_fee_data" [ "fee_data" ]
                              (Cps_builder.letcont sp "k_have" [ "have" ]
                                 (Cps_builder.letcont sp "k_le" [ "ok" ]
                                    (Cps_builder.if_ sp
                                       (Cps_builder.var sp "ok")
                                       (Cps_builder.halt sp
                                          (Cps_builder.unit sp))
                                       (Cps_builder.error sp "lovelace"))
                                    (Cps_builder.prim sp Cps_ast.PLte
                                       [
                                         Cps_builder.int sp need;
                                         Cps_builder.var sp "have";
                                       ]
                                       "k_le"))
                                 (Cps_builder.prim sp Cps_ast.PUnIData
                                    [ Cps_builder.var sp "fee_data" ] "k_have"))
                              (Cps_builder.prim sp Cps_ast.PHeadList
                                 [ Cps_builder.var sp "after_outputs" ]
                                 "k_fee_data"))
                           (Cps_builder.prim sp Cps_ast.PTailList
                              [ Cps_builder.var sp "after_refinputs" ] "k_tail3"))
                        (Cps_builder.prim sp Cps_ast.PTailList
                           [ Cps_builder.var sp "after_inputs" ] "k_tail2"))
                     (Cps_builder.prim sp Cps_ast.PTailList
                        [ Cps_builder.var sp "ti_fields" ] "k_tail1"))
                  (Cps_builder.prim sp Cps_ast.PSndPair
                     [ Cps_builder.var sp "ti_pair" ] "k_ti_snd"))
               (Cps_builder.prim sp Cps_ast.PUnConstrData
                  [ Cps_builder.var sp "txinfo" ] "k_ti_uc"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "fields" ] "k_head_txinfo"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "pair" ] "k_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_ctx_uc")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_residual_project_lovelace ?config () :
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
  let program = residual_project_lovelace_cps () in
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
  Compile.compile_from_cps config input

let eval_residual_project_lovelace (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_project_lovelace () in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "compile residual_project_lovelace failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** OX-E05 / T12-W1: project Ada lovelace from a REAL Plutus V3 Value
    [Map CurrencySymbol (Map TokenName Integer)] into continuation [k_have].

    Nested Z-combinator walks (mirroring AdaBasic / shared-fragment Map decode):
    - outer: currency-symbol entries; non-empty [B ""] (Ada) symbols are skipped;
    - inner: Ada token map; non-empty token names are skipped; matching
      quantities are summed into [have].

    Non-Map Values fail closed at [PUnMapData] (legacy [Constr 0 [I lovelace]]
    teaching shape included). *)
let project_value_ada_into (sp : Cps_builder.span) ~(value_var : string)
    ~(k_have : string) (have_body : Cabol_cps.Cps_ast.term) :
    Cabol_cps.Cps_ast.term =
  let open Cabol_cps in
  let ada_symbol =
    Cps_builder.value sp (Cps_ast.VByteString (Bytes.of_string ""))
  in
  let inner_walk_body =
    Cps_builder.letcont sp "k_pcv_tn_nil" [ "pcv_tn_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "pcv_tn_nil")
         (Cps_builder.cont_app sp "k_pcv_resume"
            [ Cps_builder.var sp "pcv_tn_acc" ])
         (Cps_builder.letcont sp "k_pcv_tn_head" [ "pcv_tn_head" ]
            (Cps_builder.letcont sp "k_pcv_tn_tail" [ "pcv_tn_tail" ]
               (Cps_builder.letcont sp "k_pcv_tn_data" [ "pcv_tn_data" ]
                  (Cps_builder.letcont sp "k_pcv_tn" [ "pcv_tn" ]
                     (Cps_builder.letcont sp "k_pcv_tn_ok" [ "pcv_tn_ok" ]
                        (Cps_builder.if_ sp (Cps_builder.var sp "pcv_tn_ok")
                           (Cps_builder.letcont sp "k_pcv_qty_data"
                              [ "pcv_qty_data" ]
                              (Cps_builder.letcont sp "k_pcv_qty" [ "pcv_qty" ]
                                 (Cps_builder.letcont sp "k_pcv_tn_add"
                                    [ "pcv_tn_acc2" ]
                                    (Cps_ast.TApp
                                       ( Cps_ast.TVar "pcv_tn_self",
                                         [
                                           Cps_builder.var sp "pcv_tn_tail";
                                           Cps_builder.var sp "pcv_tn_acc2";
                                         ] ))
                                    (Cps_builder.prim sp Cps_ast.PAdd
                                       [
                                         Cps_builder.var sp "pcv_tn_acc";
                                         Cps_builder.var sp "pcv_qty";
                                       ]
                                       "k_pcv_tn_add"))
                                 (Cps_builder.prim sp Cps_ast.PUnIData
                                    [ Cps_builder.var sp "pcv_qty_data" ]
                                    "k_pcv_qty"))
                              (Cps_builder.prim sp Cps_ast.PSndPair
                                 [ Cps_builder.var sp "pcv_tn_head" ]
                                 "k_pcv_qty_data"))
                           (Cps_ast.TApp
                              ( Cps_ast.TVar "pcv_tn_self",
                                [
                                  Cps_builder.var sp "pcv_tn_tail";
                                  Cps_builder.var sp "pcv_tn_acc";
                                ] )))
                        (Cps_builder.prim sp Cps_ast.PEqualsByteString
                           [ ada_symbol; Cps_builder.var sp "pcv_tn" ]
                           "k_pcv_tn_ok"))
                     (Cps_builder.prim sp Cps_ast.PUnBData
                        [ Cps_builder.var sp "pcv_tn_data" ] "k_pcv_tn"))
                  (Cps_builder.prim sp Cps_ast.PFstPair
                     [ Cps_builder.var sp "pcv_tn_head" ] "k_pcv_tn_data"))
               (Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "pcv_tn_xs" ] "k_pcv_tn_tail"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "pcv_tn_xs" ] "k_pcv_tn_head")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "pcv_tn_xs" ] "k_pcv_tn_nil")
  in
  let inner_walk =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [
          Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [
                Cps_ast.TVar "pcv_tn_self";
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [
                      Cps_ast.TVar "pcv_tn_xs";
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [ Cps_ast.TVar "pcv_tn_acc"; inner_walk_body ] );
                    ] );
              ] );
        ] )
  in
  let outer_walk_body =
    Cps_builder.letcont sp "k_pcv_sym_nil" [ "pcv_sym_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "pcv_sym_nil")
         (Cps_builder.cont_app sp k_have [ Cps_builder.var sp "pcv_sym_acc" ])
         (Cps_builder.letcont sp "k_pcv_sym_head" [ "pcv_sym_head" ]
            (Cps_builder.letcont sp "k_pcv_sym_tail" [ "pcv_sym_tail" ]
               (Cps_builder.letcont sp "k_pcv_resume" [ "pcv_inner_total" ]
                  (Cps_builder.letcont sp "k_pcv_sym_add" [ "pcv_sym_acc2" ]
                     (Cps_ast.TApp
                        ( Cps_ast.TVar "pcv_sym_self",
                          [
                            Cps_builder.var sp "pcv_sym_tail";
                            Cps_builder.var sp "pcv_sym_acc2";
                          ] ))
                     (Cps_builder.prim sp Cps_ast.PAdd
                        [
                          Cps_builder.var sp "pcv_sym_acc";
                          Cps_builder.var sp "pcv_inner_total";
                        ]
                        "k_pcv_sym_add"))
                  (Cps_builder.letcont sp "k_pcv_sym_data" [ "pcv_sym_data" ]
                     (Cps_builder.letcont sp "k_pcv_sym" [ "pcv_sym" ]
                        (Cps_builder.letcont sp "k_pcv_inner_map"
                           [ "pcv_inner_map" ]
                           (Cps_builder.letcont sp "k_pcv_sym_ok" [ "pcv_sym_ok" ]
                              (Cps_builder.if_ sp
                                 (Cps_builder.var sp "pcv_sym_ok")
                                 (Cps_builder.letcont sp "k_pcv_inner"
                                    [ "pcv_inner" ]
                                    (Cps_ast.TLet
                                       ( "pcv_tn_loop",
                                         inner_walk,
                                         Cps_ast.TApp
                                           ( Cps_ast.TVar "pcv_tn_loop",
                                             [
                                               Cps_builder.var sp "pcv_inner";
                                               Cps_builder.int sp 0;
                                             ] ) ))
                                    (Cps_builder.prim sp Cps_ast.PUnMapData
                                       [ Cps_builder.var sp "pcv_inner_map" ]
                                       "k_pcv_inner"))
                                 (Cps_ast.TApp
                                    ( Cps_ast.TVar "pcv_sym_self",
                                      [
                                        Cps_builder.var sp "pcv_sym_tail";
                                        Cps_builder.var sp "pcv_sym_acc";
                                      ] )))
                              (Cps_builder.prim sp Cps_ast.PEqualsByteString
                                 [ ada_symbol; Cps_builder.var sp "pcv_sym" ]
                                 "k_pcv_sym_ok"))
                           (Cps_builder.prim sp Cps_ast.PSndPair
                              [ Cps_builder.var sp "pcv_sym_head" ]
                              "k_pcv_inner_map"))
                        (Cps_builder.prim sp Cps_ast.PUnBData
                           [ Cps_builder.var sp "pcv_sym_data" ] "k_pcv_sym"))
                     (Cps_builder.prim sp Cps_ast.PFstPair
                        [ Cps_builder.var sp "pcv_sym_head" ] "k_pcv_sym_data")))
               (Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "pcv_sym_xs" ] "k_pcv_sym_tail"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "pcv_sym_xs" ] "k_pcv_sym_head")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "pcv_sym_xs" ] "k_pcv_sym_nil")
  in
  let outer_walk =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [
          Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [
                Cps_ast.TVar "pcv_sym_self";
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [
                      Cps_ast.TVar "pcv_sym_xs";
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [ Cps_ast.TVar "pcv_sym_acc"; outer_walk_body ] );
                    ] );
              ] );
        ] )
  in
  Cps_builder.letcont sp k_have [ "have" ] have_body
    (Cps_builder.letcont sp "k_pcv_value_map" [ "pcv_value_map" ]
       (Cps_ast.TLet
          ( "pcv_sym_loop",
            outer_walk,
            Cps_ast.TApp
              ( Cps_ast.TVar "pcv_sym_loop",
                [
                  Cps_builder.var sp "pcv_value_map";
                  Cps_builder.int sp 0;
                ] ) ))
       (Cps_builder.prim sp Cps_ast.PUnMapData
          [ Cps_builder.var sp value_var ] "k_pcv_value_map"))

(** Tier-12 / W1 / X2 / OX-E05: residual that projects the **Ada lovelace of
    the first TxInfo output** from the outputs list (field 2 of TxInfo), rather
    than the legacy fee field (field 3) that {!residual_project_lovelace_cps}
    walks. Value is decoded as the real Plutus V3 nested Map
    [CurrencySymbol → TokenName → Integer]; legacy teaching
    [Constr 0 [I lovelace]] fails closed at [unMapData]. Accepts iff
    [need ≤ Ada-of-head-output] via [PLte].

    The honest outputs-list walk (depth-first over the BE-009 CEK fragment):

{v
ctx → PUnConstrData → pair           (* ScriptContext = Constr 0 [txInfo; …] *)
     → PSndPair       → sc_fields    (* [txInfo; redeemer; scriptInfo] *)
     → PHeadList      → txinfo       (* field 0 = txInfo *)
     → PUnConstrData  → ti_pair      (* TxInfo = Constr tag [inputs; …] *)
     → PSndPair       → ti_fields    (* [inputs; refInputs; outputs; fee; …] *)
     → PTailList      → after_inputs       (* skip inputs (0)   *)
     → PTailList      → after_refinputs    (* skip refInputs (1) *)
     → PHeadList      → outputs_data       (* outputs (2) = Data (DataList _) *)
     → PUnListData    → out_list           (* unwrap DataList → List Data *)
     → PHeadList      → txout_data         (* first TxOut = Data (Constr 0 [addr; Value; …]) *)
     → PUnConstrData  → txout_pair         (* TxOut Pair *)
     → PSndPair       → txout_fields       (* [addr; Value; …] *)
     → PTailList      → after_addr         (* skip addr (0) *)
     → PHeadList      → value_data         (* field 1 = Map CS (Map TN Integer) *)
     → PUnMapData + nested Ada walks → have
     → PLte [need; have] → ok
     → TIf ok (halt unit) (error "output-lovelace")
v}

    {b Full CEK anti-theater (BE-009 + UnListData + Map Value):} the same
    compiled residual yields unit / Failure on differently funded Map_ada
    ScriptContext blobs; teaching Constr Values and malformed Maps fail closed
    (see OX-E05 suite). *)
let residual_project_output_lovelace_cps
    ?(name = "PasCard-project-output-lovelace")
    ?(need = 5) () : Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  let after_have =
    Cps_builder.letcont sp "k_le" [ "ok" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "ok")
         (Cps_builder.halt sp (Cps_builder.unit sp))
         (Cps_builder.error sp "output-lovelace"))
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp need; Cps_builder.var sp "have" ]
         "k_le")
  in
  let body =
    (* ScriptContext → Pair(tag, [txInfo; …]) *)
    Cps_builder.letcont sp "k_ctx_uc" [ "pair" ]
      (* Snd → sc_fields = [txInfo; redeemer; scriptInfo] *)
      (Cps_builder.letcont sp "k_sc_snd" [ "sc_fields" ]
         (* Head → txInfo *)
         (Cps_builder.letcont sp "k_head_txinfo" [ "txinfo" ]
            (* txInfo → Pair(tag, [inputs; refInputs; outputs; fee; …]) *)
            (Cps_builder.letcont sp "k_ti_uc" [ "ti_pair" ]
               (* Snd → ti_fields *)
               (Cps_builder.letcont sp "k_ti_snd" [ "ti_fields" ]
                  (* Tail → after_inputs (skip field 0) *)
                  (Cps_builder.letcont sp "k_tail1" [ "after_inputs" ]
                     (* Tail → after_refinputs (skip field 1) *)
                     (Cps_builder.letcont sp "k_tail2" [ "after_refinputs" ]
                        (* Head → outputs (field 2) = Data (DataList _) *)
                        (Cps_builder.letcont sp "k_outputs_data" [ "outputs_data" ]
                           (* UnListData → out_list (unwrap DataList → List Data) *)
                           (Cps_builder.letcont sp "k_out_list" [ "out_list" ]
                              (* Head → first TxOut = Data (Constr 0 [addr; Value; …]) *)
                              (Cps_builder.letcont sp "k_txout_data" [ "txout_data" ]
                                 (* TxOut → Pair(tag, [addr; Value; …]) *)
                                 (Cps_builder.letcont sp "k_txout_uc" [ "txout_pair" ]
                                    (* Snd → txout_fields = [addr; Value; …] *)
                                    (Cps_builder.letcont sp "k_txout_snd"
                                       [ "txout_fields" ]
                                       (* Tail → after_addr (skip field 0 addr) *)
                                       (Cps_builder.letcont sp "k_txout_tail"
                                          [ "after_addr" ]
                                          (* Head → field 1 Value = Map CS (Map TN Int) *)
                                          (Cps_builder.letcont sp "k_value_data"
                                             [ "value_data" ]
                                             (project_value_ada_into sp
                                                ~value_var:"value_data"
                                                ~k_have:"k_have" after_have)
                                             (Cps_builder.prim sp
                                                Cps_ast.PHeadList
                                                [
                                                  Cps_builder.var sp "after_addr";
                                                ]
                                                "k_value_data"))
                                          (Cps_builder.prim sp Cps_ast.PTailList
                                             [
                                               Cps_builder.var sp "txout_fields";
                                             ]
                                             "k_txout_tail"))
                                       (Cps_builder.prim sp Cps_ast.PSndPair
                                          [
                                            Cps_builder.var sp "txout_pair";
                                          ]
                                          "k_txout_snd"))
                                    (Cps_builder.prim sp Cps_ast.PUnConstrData
                                       [ Cps_builder.var sp "txout_data" ]
                                       "k_txout_uc"))
                              (Cps_builder.prim sp Cps_ast.PHeadList
                                 [ Cps_builder.var sp "out_list" ] "k_txout_data"))
                           (Cps_builder.prim sp Cps_ast.PUnListData
                              [ Cps_builder.var sp "outputs_data" ] "k_out_list"))
                        (Cps_builder.prim sp Cps_ast.PHeadList
                           [ Cps_builder.var sp "after_refinputs" ]
                           "k_outputs_data"))
                     (Cps_builder.prim sp Cps_ast.PTailList
                        [ Cps_builder.var sp "after_inputs" ] "k_tail2"))
                  (Cps_builder.prim sp Cps_ast.PTailList
                     [ Cps_builder.var sp "ti_fields" ] "k_tail1"))
               (Cps_builder.prim sp Cps_ast.PSndPair
                  [ Cps_builder.var sp "ti_pair" ] "k_ti_snd"))
            (Cps_builder.prim sp Cps_ast.PUnConstrData
               [ Cps_builder.var sp "txinfo" ] "k_ti_uc"))
         (Cps_builder.prim sp Cps_ast.PHeadList
            [ Cps_builder.var sp "sc_fields" ] "k_head_txinfo"))
      (Cps_builder.prim sp Cps_ast.PSndPair
         [ Cps_builder.var sp "pair" ] "k_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_ctx_uc")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_residual_project_output_lovelace ?config () :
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
  let program = residual_project_output_lovelace_cps () in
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
  Compile.compile_from_cps config input

(** Apply the Tier-12/W1/OX-E05 outputs-list residual to a fixture ScriptContext
    [Data] blob via {!Eval_reference.evaluate_validator_with_data}.

    Default fixture encoding is chain-shaped [Map_ada]. Accept (have ≥ need) →
    unit; reject-lovelace (have < need) → Failure; teaching Constr Values fail
    closed. Callers also use the X2 host projector
    [Sc_fixture.project_output_lovelaces_from_ctx] as dual evidence that the
    outputs list carries the distinguishing lovelace. *)
let eval_residual_project_output_lovelace (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_project_output_lovelace () in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure
          "compile residual_project_output_lovelace failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** W9 / NR-SC-DATA-CEK: combined residual that projects **all three** residual
    axes — redeemer integer, vesting deadline integer, and lovelace_have
    integer (from the TxInfo fee field) — from a single ScriptContext Data
    blob and accepts iff [redeemer == 0] **and** [teaching lower-bound
    500 < deadline] **and** [teaching need ≤ have].

    Composition is a three-way short-circuit conjunction over the BE-009 CEK
    fragment: the redeemer walk gates the deadline descent (as in
    [residual_project_redeemer_and_deadline_cps]), and the deadline descent's
    success branch gates a fresh lovelace descent. Each axis re-projects from
    [ctx] (the program parameter, an independent field axis) using its own
    disjoint continuation names
    ([k_uc]/[k_snd]/… redeemer vs [k_ctx_uc]/[k_sc_snd]/… deadline vs
    [k_lv_ctx_uc]/[k_lv_sc_snd]/… lovelace), so no [letcont] scope shadows.

    The lovelace descent walks into the TxInfo field list (Head txInfo →
    UnConstr → Snd → Tail×3 → Head → UnIData) to reach the fee field, which
    carries [I lovelace_have] under the S1 teaching convention (not a real
    chain fee — see [Sc_fixture.data_txinfo_stub]).

    Same compiled residual, four SC Data blobs give the four-way anti-theater
    bar for combined field-dependent CEK: accept (0, 1000, have=10) → unit;
    reject redeemer (9, …) → Failure; reject deadline (0, 400, …) → Failure;
    reject lovelace (0, 1000, have=3) → Failure. *)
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

let compile_residual_project_three_axes ?config () :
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
  Compile.compile_from_cps config input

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

(** W12 / NR-SC-DATA-CEK (product rung, C06 minting): residual that projects
    the C06 minting-policy axes that the BE-009 CEK fragment can honestly
    decode — the **redeemer** integer and the **lovelace_have** integer (TxInfo
    fee field) — from a Minting-shaped ScriptContext Data blob and accepts iff
    [redeemer == 0] **and** [lovelace_need ≤ have].

    The minting ScriptContext is the same [Constr 0 [txInfo; redeemer;
    scriptInfo]] skeleton as Spending (only [scriptInfo] differs: minting is
    [Constr 0 [CurrencySymbol]] vs spending's [Constr 1 [TxOutRef; Maybe]]);
    the redeemer and TxInfo-fee axes live in the shared prefix, so the same
    BE-009 CEK primop walks decode them without descending into the
    purpose-specific [scriptInfo].

    Honest scope (not decoded): the currency-symbol field is a Plutus
    [ByteString], and the BE-009 CEK fragment in [Eval_reference] lacks
    [UnBData] / [equalsByteString], so a currency-symbol axis cannot be
    projected by a residual in that fragment. This residual therefore gates on
    the two integer axes only — the WO "and/or" lets the currency-symbol axis
    be deferred while the redeemer axis still proves field-dependent CEK on a
    minting fixture. Stamped [purpose = Some Minting].

    Same compiled residual, three SC Data blobs (accept / reject redeemer /
    reject lovelace) → opposite outcomes is the anti-theater bar for
    field-dependent CEK on the C06 minting fixture. *)
let residual_project_mint_axes_cps
    ?(name = "PasCard-project-mint-axes")
    ?(lovelace_need = 5) () : Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  (* Lovelace descent: a fresh continuation chain (names prefixed [k_lv_…],
     disjoint from the redeemer chain) that re-projects [ctx] into the TxInfo
     fee field and accepts iff [lovelace_need ≤ have]. This whole chain
     becomes the success branch of the redeemer [TIf]. Mirrors the lovelace
     descent in [residual_project_three_axes_cps]. *)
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
                              (Cps_builder.letcont sp "k_lv_have"
                                 [ "have" ]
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
                           [ Cps_builder.var sp "after_inputs" ]
                           "k_lv_tail2"))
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
  (* Redeemer walk: project the redeemer integer and, iff it is 0, descend
     into the lovelace axis above; otherwise reject. Continuation/variable
     names ([k_uc]/[pair]/…) are disjoint from the lovelace chain. Mirrors the
     redeemer walk in [residual_project_three_axes_cps] minus the deadline
     axis (which is Spending-specific). *)
  let body =
    Cps_builder.letcont sp "k_uc" [ "pair" ]
      (Cps_builder.letcont sp "k_snd" [ "fields" ]
         (Cps_builder.letcont sp "k_tail" [ "rest" ]
            (Cps_builder.letcont sp "k_head" [ "rdata" ]
               (Cps_builder.letcont sp "k_uni" [ "rint" ]
                  (Cps_builder.letcont sp "k_eq" [ "is_zero" ]
                     (Cps_builder.if_ sp
                        (Cps_builder.var sp "is_zero")
                        (* redeemer ok → require the lovelace axis too *)
                        lovelace_descent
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

let compile_residual_project_mint_axes ?config () :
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
  let program = residual_project_mint_axes_cps () in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id;
      language_version;
      purpose = Some Cabol_kernel.Script_context.Minting;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps config input

let eval_residual_project_mint_axes (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_project_mint_axes () in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure
          "compile residual_project_mint_axes failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(** W12 / NR-SC-DATA-CEK (product rung, C06 minting): surface C06 that
    evaluates via the **residual mint-axes** path on a Minting-shaped
    ScriptContext Data blob ([redeemer == 0 ∧ lovelace_need ≤ have]) rather
    than the flat [Host_eval] scalar inject. Compiles the same residual as
    {!eval_residual_project_mint_axes} (stamped [purpose = Minting]) and
    evaluates it against the fixture's SC [Data] blob via
    {!Eval_reference.evaluate_validator_with_data}. The three-way accept /
    reject-redeemer / reject-lovelace anti-theater bar holds.

    This is the **residual product path** for C06; the currency-symbol axis is
    not decoded (BE-009 CEK lacks ByteString equality) — see
    {!residual_project_mint_axes_cps}. *)
let eval_c06_residual_sc_data (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  eval_residual_project_mint_axes fx

(** W10 / NR-CONSTR-CEK: residual that takes a **Data** argument shaped like
    the VestingDatum product [Constr 0 [ B beneficiary; I deadline ]] and
    projects field 1 (the deadline integer) directly, accepting iff a
    teaching lower-bound (default [500]) is strictly less than the deadline.

    Unlike the W6–W9 residuals, the program parameter is the product [Data]
    itself — not a full ScriptContext blob — so the walk is the shallowest
    possible field projection:

{v
datum            = Constr 0 [ B beneficiary; I deadline ]   (program param)
PUnConstrData    → Pair(0, [B ben; I deadline])
PSndPair         → [B ben; I deadline]
PTailList        → [I deadline]        (skip field 0 = beneficiary)
PHeadList        → I deadline          (field 1 = deadline, as Data)
PUnIData         → deadline            (Integer)
PLt [lb; deadline]→ ok                 (accept iff lower_bound < deadline)
TIf ok (halt unit) (error "deadline-field")
v}

    Uses only primops already in the BE-009 CEK fragment
    ([UnConstrData]/[SndPair]/[TailList]/[HeadList]/[UnIData]/
    [lessThanInteger]/[ifThenElse]) — the same fragment the W7 deadline
    residual relies on, but applied to the bare product rather than the
    nested ScriptContext. Same compiled residual, two product Data blobs
    with different deadline fields (accept 1000 / reject 400) → opposite
    outcomes (anti-theater for field-dependent CEK at the Constr-product
    rung). *)
let residual_project_constr_field_cps
    ?(name = "PasCard-project-constr-field")
    ?(lower_bound = 500) () : Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  (* The program parameter is the product Data itself ([datum]), not a
     ScriptContext. Each continuation binds a distinct variable so each
     primop reads the variable produced by the step immediately above. *)
  let body =
    (* datum → Pair(0, [B ben; I deadline]) *)
    Cps_builder.letcont sp "k_uc" [ "pair" ]
      (* pair → [B ben; I deadline] *)
      (Cps_builder.letcont sp "k_snd" [ "fields" ]
         (* skip field 0 (beneficiary) → [I deadline] *)
         (Cps_builder.letcont sp "k_skip_ben" [ "after_ben" ]
            (* field 1 = deadline Data (I deadline) *)
            (Cps_builder.letcont sp "k_ddl_data" [ "ddl_data" ]
               (* deadline Data → Integer *)
               (Cps_builder.letcont sp "k_ddl_int" [ "ddl_int" ]
                  (* accept iff lower_bound < deadline *)
                  (Cps_builder.letcont sp "k_lt" [ "ok" ]
                     (Cps_builder.if_ sp
                        (Cps_builder.var sp "ok")
                        (Cps_builder.halt sp (Cps_builder.unit sp))
                        (Cps_builder.error sp "deadline-field"))
                     (Cps_builder.prim sp Cps_ast.PLt
                        [
                          Cps_builder.int sp lower_bound;
                          Cps_builder.var sp "ddl_int";
                        ]
                        "k_lt"))
                  (Cps_builder.prim sp Cps_ast.PUnIData
                     [ Cps_builder.var sp "ddl_data" ] "k_ddl_int"))
               (Cps_builder.prim sp Cps_ast.PHeadList
                  [ Cps_builder.var sp "after_ben" ] "k_ddl_data"))
            (Cps_builder.prim sp Cps_ast.PTailList
               [ Cps_builder.var sp "fields" ] "k_skip_ben"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "pair" ] "k_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "datum" ] "k_uc")
  in
  Cps_builder.program ~name ~params:[ "datum" ] ~body ()

let compile_residual_project_constr_field ?config () :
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
  let program = residual_project_constr_field_cps () in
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
  Compile.compile_from_cps config input

(** Apply the W10 Constr-field residual to a bare product [Data] blob
    (e.g. [Sc_fixture.data_vesting_datum]); [datum] is the program's sole
    argument. Returns the compile outcome plus the CEK reference result. *)
let eval_residual_project_constr_field (datum : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_project_constr_field () in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure "compile residual_project_constr_field failed"
    | Some arts -> Eval_reference.evaluate_validator_with_data arts datum
  in
  (out, ev)

(** W13 / PASC-1: residual [when Claim(amount)]-style Constr field bind.

    This is the **residual** counterpart to the host-only
    [Host_codec.inject_from_constr_fields] path used by the surface
    [when Claim(amount)] test. Rather than projecting the field on the host and
    injecting it as a [Let]-bound scalar, this residual takes a Claim-payload
    [Data] blob of the shape [Constr 0 [I amount]] (the surface [when
    Claim(amount)] binds field 0 of a Claim variant, tag 0) and projects field
    0 (the amount integer) **in CEK** via the BE-009 Data primop fragment, then
    accepts iff [amount ≤ max_amount] (default [100]).

    The walk is the same shallowest field projection as the W10
    [residual_project_constr_field_cps] deadline residual, but operating on a
    single-field Claim payload:

{v
claim            = Constr 0 [ I amount ]   (program param, variant payload)
PUnConstrData    → Pair(0, [I amount])
PSndPair         → [I amount]              (the payload field list)
PHeadList        → I amount                (field 0 = amount, as Data)
PUnIData         → amount                  (Integer)
PLte [amount; max_amount] → ok             (accept iff amount ≤ max_amount)
TIf ok (halt unit) (error "claim-amount")
v}

    Uses only primops in the BE-009 CEK fragment
    ([UnConstrData]/[SndPair]/[HeadList]/[UnIData]/[lessThanEqualsInteger]/
    [ifThenElse]). Same compiled residual, two payload Data blobs
    (amount 50 accept / amount 200 reject) → opposite outcomes (anti-theater
    for field-dependent CEK at the variant-payload rung).

    Honest scope: this proves the residual field-bind path (the field is
    projected on-chain, not host-injected). It is a hand-written residual CPS
    program — the full surface [when Claim(amount)] → residual lowering (where
    arbitrary surface variant payload binds lower from the high-level AST
    rather than a hand-written residual) is still partial. *)
let residual_project_claim_amount_cps
    ?(name = "PasCard-project-claim-amount")
    ?(max_amount = 100) () : Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  (* The program parameter is the Claim-payload Data itself ([claim]). Each
     continuation binds a distinct variable so each primop reads the variable
     produced by the step immediately above. *)
  let body =
    (* claim → Pair(0, [I amount]) *)
    Cps_builder.letcont sp "k_uc" [ "pair" ]
      (* pair → [I amount] *)
      (Cps_builder.letcont sp "k_snd" [ "fields" ]
         (* field 0 = amount Data (I amount) *)
         (Cps_builder.letcont sp "k_amt_data" [ "amt_data" ]
            (* amount Data → Integer *)
            (Cps_builder.letcont sp "k_amt_int" [ "amt_int" ]
               (* accept iff amount ≤ max_amount *)
               (Cps_builder.letcont sp "k_le" [ "ok" ]
                  (Cps_builder.if_ sp
                     (Cps_builder.var sp "ok")
                     (Cps_builder.halt sp (Cps_builder.unit sp))
                     (Cps_builder.error sp "claim-amount"))
                  (Cps_builder.prim sp Cps_ast.PLte
                     [
                       Cps_builder.var sp "amt_int";
                       Cps_builder.int sp max_amount;
                     ]
                     "k_le"))
               (Cps_builder.prim sp Cps_ast.PUnIData
                  [ Cps_builder.var sp "amt_data" ] "k_amt_int"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "fields" ] "k_amt_data"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "pair" ] "k_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "claim" ] "k_uc")
  in
  Cps_builder.program ~name ~params:[ "claim" ] ~body ()

let compile_residual_project_claim_amount ?config ?(max_amount = 100) () :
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
  let program = residual_project_claim_amount_cps ~max_amount () in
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
  Compile.compile_from_cps config input

(** Apply the W13 Claim-amount residual to a variant-payload [Data] blob
    ([claim] is the program's sole argument). Returns the compile outcome plus
    the CEK reference result. *)
let eval_residual_project_claim_amount (claim : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_project_claim_amount () in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure "compile residual_project_claim_amount failed"
    | Some arts -> Eval_reference.evaluate_validator_with_data arts claim
  in
  (out, ev)

(** {1 W15 / PASC-1: real surface when-bind residual path} *)

(** W15 / PASC-1: surface source for the [when Claim(amount)] residual shape.

    The scrutinee [claim] is the program's Data parameter; the surface
    [when Claim(amount)] arm binds field 0 of the Claim payload to [amount],
    and [require-le amount MAX] residual-lowers to an on-chain [PLte]. This
    is the source that [compile_surface_claim_when] parses and lowers — the
    residual is no longer a hand-built stand-in but the real
    parse → lower → compile path. [max_amount] is baked into the source so
    changing it changes the residual (anti-theater). *)
let surface_claim_when_source ?(max_amount = 100) () : string =
  Printf.sprintf
    "program PasCard-surface-claim-when\n\
     params claim\n\
     purpose spending\n\
     type VestingAction variant Claim Refund\n\
     case claim\n\
     when Claim(amount)\n\
     \  require-le amount %d\n\
     \  accept\n\
     when Refund\n\
     \  reject refund\n\
     end-case\n"
    max_amount

(** W15 / PASC-1: compile the real surface [when Claim(amount)] residual.

    Parses the surface source (built from [max_amount]) and lowers it through
    the product [Lower] path. The residual [UnConstrData]s the applied
    [claim] Constr, reads the tag via [PFstPair], and on tag 0 (Claim)
    projects field 0 amount via [PSndPair]→[PHeadList]→[PUnIData], then
    [PLte amount max] under [TIf]; tag 1 (Refund) rejects. Anti-theater:
    [max_amount] is in the source, so a different max yields a different
    compiled residual. *)
let compile_surface_claim_when ?(max_amount = 100) () : Compile.compile_outcome
    =
  compile_source (surface_claim_when_source ~max_amount ())

(** W15 / PASC-1: evaluate the real surface [when Claim(amount)] residual on a
    product [Data] blob ([claim] is the program's sole argument). Returns the
    compile outcome plus the CEK reference result. Accepts iff the blob is a
    Claim (tag 0) whose field-0 amount is ≤ [max_amount] (default [100]);
    rejects (Failure) otherwise. The optional [surface_source] is accepted
    for callers that want to override the default source (it is parsed and
    lowered the same way). *)
let eval_surface_claim_when
    ?(max_amount = 100) ?surface_source
    (claim : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out =
    match surface_source with
    | Some src -> compile_source src
    | None -> compile_surface_claim_when ~max_amount ()
  in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure "compile surface_claim_when residual failed"
    | Some arts -> Eval_reference.evaluate_validator_with_data arts claim
  in
  (out, ev)

(** {1 W14 / PASC-2: multi-path residual on projected Constr tag} *)

(** W14 / PASC-2: residual Claim/Refund multi-path on Constr tag + field.

    Goes one rung up from the W13 single-variant projection: the residual now
    [UnConstrData]s the applied [Data], reads the **tag** via [PFstPair],
    and dispatches:
      - tag 0 (Claim): project field 0 amount via [PSndPair]→[PHeadList]→
        [PUnIData], [PLte] vs max_amount, accept iff ≤;
      - tag 1 (Refund): always reject (error).

    Tag dispatch is a residual [PEq] ([equalsInteger]) under [TIf] — no host
    branch selection. The same compiled residual is applied to three
    different [Data] blobs (Claim 50 / Claim 200 / Refund) and must produce
    three different outcomes (anti-theater: the branch is selected on-chain
    from the tag, not folded to a host constant).

    Residual shape:
{v
claim → PUnConstrData → Pair(tag, fields)
       PFstPair   → tag
       PEq [tag; 0] → is_claim
       TIf is_claim
         (claim path: PSndPair → fields
                      PHeadList → I amount
                      PUnIData  → amount
                      PLte [amount; max] → ok
                      TIf ok (halt unit) (error "claim-amount"))
         (error "refund-rejected")    (* Refund branch: always reject *)
v}

    Honest scope: this is a hand-written residual CPS program (the full
    surface [case tag when Claim … when Refund …] → residual tag-dispatch
    lowering is still partial). It proves the residual tag-dispatch + field-
    projection rung in CEK. *)
let residual_claim_refund_multipath_cps
    ?(name = "PasCard-claim-refund-multipath")
    ?(max_amount = 100) () : Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  (* claim path: project field 0 amount, require-le max, accept/reject. *)
  let claim_path =
    (* Pair(tag, fields) — already in scope as [pair]; fields = snd. *)
    Cps_builder.letcont sp "k_fields" [ "fields" ]
      (* field 0 = amount Data (I amount) *)
      (Cps_builder.letcont sp "k_amt_data" [ "amt_data" ]
         (* amount Data → Integer *)
         (Cps_builder.letcont sp "k_amt_int" [ "amt_int" ]
            (* accept iff amount ≤ max_amount *)
            (Cps_builder.letcont sp "k_le" [ "ok" ]
               (Cps_builder.if_ sp
                  (Cps_builder.var sp "ok")
                  (Cps_builder.halt sp (Cps_builder.unit sp))
                  (Cps_builder.error sp "claim-amount"))
               (Cps_builder.prim sp Cps_ast.PLte
                  [
                    Cps_builder.var sp "amt_int";
                    Cps_builder.int sp max_amount;
                  ]
                  "k_le"))
            (Cps_builder.prim sp Cps_ast.PUnIData
               [ Cps_builder.var sp "amt_data" ] "k_amt_int"))
         (Cps_builder.prim sp Cps_ast.PHeadList
            [ Cps_builder.var sp "fields" ] "k_amt_data"))
      (Cps_builder.prim sp Cps_ast.PSndPair
         [ Cps_builder.var sp "pair" ] "k_fields")
  in
  (* Body: unConstrData → Pair(tag, fields); read tag via fstPair; eq 0;
     if claim → claim_path (needs [pair] in scope), else reject. *)
  let body =
    Cps_builder.letcont sp "k_uc" [ "pair" ]
      (* pair → tag *)
      (Cps_builder.letcont sp "k_tag" [ "tag" ]
         (* is_claim = (tag == 0) *)
         (Cps_builder.letcont sp "k_is_claim" [ "is_claim" ]
            (* if is_claim then claim_path else reject *)
            (Cps_builder.if_ sp
               (Cps_builder.var sp "is_claim")
               claim_path
               (Cps_builder.error sp "refund-rejected"))
            (Cps_builder.prim sp Cps_ast.PEq
               [ Cps_builder.var sp "tag"; Cps_builder.int sp 0 ]
               "k_is_claim"))
         (Cps_builder.prim sp Cps_ast.PFstPair
            [ Cps_builder.var sp "pair" ] "k_tag"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "claim" ] "k_uc")
  in
  Cps_builder.program ~name ~params:[ "claim" ] ~body ()

let compile_residual_claim_refund_multipath ?config ?(max_amount = 100) () :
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
  let program = residual_claim_refund_multipath_cps ~max_amount () in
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
  Compile.compile_from_cps config input

(** Apply the W14 Claim/Refund multipath residual to a variant [Data] blob
    ([claim] is the program's sole argument). Same compiled residual for any
    blob → the outcome depends only on the on-chain tag/field read. *)
let eval_residual_claim_refund_multipath (claim : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_claim_refund_multipath () in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure
          "compile residual_claim_refund_multipath failed"
    | Some arts -> Eval_reference.evaluate_validator_with_data arts claim
  in
  (out, ev)

(** {1 W14 / PASC-4: nullList termination residual} *)

(** W14 / PASC-4: residual [PNullList] termination residual.

    The W13 list-walk ([Bound_coll.to_list_walk_sum_cps]) and fixed-N sum
    ([to_sum_threshold_program]) are bounded by a compile-time [max_len],
    with no residual [PNullList] termination evidence. This small smoke
    residual proves BE-009 reduces [PNullList] and that a residual can branch
    on list-emptiness on-chain:
{v
xs → PNullList → is_empty
     TIf is_empty (halt unit)          (* accept if empty *)
              (error "list-nonempty")  (* reject if cons *)
v}

    Applied to two [Data] blobs — an empty list ([ListData []]) and a
    non-empty list ([ListData [I 1]]) — the same compiled residual produces
    opposite outcomes, proving [PNullList] is a live termination primop in
    the residual fragment, not just a declared CPS constructor.

    Honest scope: this proves the [PNullList] termination primop rung. It is
    a deliberately small smoke residual (accept-empty / reject-cons); the
    recursive/nullList-driven unbounded fold that would use this as its
    loop-test remains out of bar for dossier bounded collections — see
    {!Bound_coll.bounded_collections_full_bar_note}. *)
let residual_nulllist_termination_cps
    ?(name = "PasCard-nulllist-termination") () : Cabol_cps.Cps_ast.program =
  let open Cabol_cps in
  let sp = Cps_builder.synthetic_span ~filename:name () in
  let body =
    Cps_builder.letcont sp "k_null" [ "is_empty" ]
      (Cps_builder.if_ sp
         (Cps_builder.var sp "is_empty")
         (Cps_builder.halt sp (Cps_builder.unit sp))
         (Cps_builder.error sp "list-nonempty"))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "xs" ] "k_null")
  in
  Cps_builder.program ~name ~params:[ "xs" ] ~body ()

let compile_residual_nulllist_termination ?config () :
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
  let program = residual_nulllist_termination_cps () in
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
  Compile.compile_from_cps config input

(** Apply the W14 nullList-termination residual to a raw list constant
    ([xs] is the program's sole argument, applied as a [List] constant).

    Uses [Eval_reference.run_applied] with the [List] constant directly rather
    than [evaluate_validator_with_data] (which wraps in [Data …]): BE-009
    reduces [NullList] on a [List] constant but does not reduce [UnListData],
    so the residual's [PNullList] must receive a [List], not [Data (List)].
    This is the honest BE-009 fragment boundary — the residual proves the
    [PNullList] termination primop rung, not a [Data]-unwrap rung. *)
let eval_residual_nulllist_termination (xs : Cabol_uplc.Uplc_ast.constant) :
    Compile.compile_outcome * Eval_reference.t =
  let out = compile_residual_nulllist_termination () in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure
          "compile residual_nulllist_termination failed"
    | Some arts -> Eval_reference.run_applied arts.uplc_program [ xs ]
  in
  (out, ev)

(** {1 Tier-12 / DEF-007: product-hard public recursive sum path} *)

(** Tier-12 / DEF-007 product-hard P1: compile a recursive Z-combinator list-sum
    residual through the {e public} PasCard facade, without callers digging into
    the [Bound_coll] module internals.

    This is the first-class product surface for the recursive P1 path
    ([Bound_coll.compile_recursive_sum]): callers pass a raw [items] list and a
    [threshold], and get back a stamped ([language_id = "pascard"]) compiled
    validator whose residual folds the list with a recursive Z-combinator loop
    ([VBuiltin "fix"] + [PNullList]/[PHeadList]/[PTailList]/[PUnIData]/[PAdd]),
    then accepts iff [threshold ≤ sum items].

    The [max_len] for the internal [Bound_coll.make] is sized to the items
    length (at least 1) so any list is admissible — unlike the fixed-N unrolled
    teaching paths ([Bound_coll.to_sum_threshold_program] /
    [Bound_coll.to_list_walk_sum_cps]), the recursive residual has no N≤8 cap.

    Honest residual scope: this path lowers the recursive Z-combinator fold
    residual (the substrate X6 shape), {e not} the full surface [PERFORM
    VARYING] parse → recursive-residual lowering. The FE does not yet lower
    surface [PERFORM VARYING] / [FOR EACH] to this recursive residual — see
    {!Bound_coll.bounded_collections_full_bar_note}. This public path is the
    product-hard entry for the recursive P1 residual so callers no longer reach
    into [Bound_coll.compile_recursive_sum]. *)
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

    pluc's cost line looks like [({cpu: 64100 | mem: 500})]. We parse the two
    integers after the [cpu:] and [mem:] labels without depending on [Str].
    Uses the same [Sys.command] + temp-file redirection idiom as
    [pluc_flat_encode] (no [unix] library dependency). *)
let pluc_costs (uplc_text : string) : (int * int) option =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then None
  else
    let tmp_in = Filename.temp_file "pascard_cost_" ".uplc" in
    let tmp_out = Filename.temp_file "pascard_cost_" ".out" in
    let cleanup () =
      (try Sys.remove tmp_in with _ -> ());
      (try Sys.remove tmp_out with _ -> ())
    in
    Fun.protect ~finally:cleanup (fun () ->
        let oc = open_out tmp_in in
        output_string oc uplc_text;
        close_out oc;
        let parse_costs content =
          let int_after_key ~key line =
            match String.index_opt line (String.get key 0) with
            | None -> None
            | Some _ -> (
              let rec find_from i =
                if
                  i + String.length key > String.length line
                then None
                else if String.sub line i (String.length key) = key then
                  match line.[i + String.length key] with
                  | ':' -> Some (i + String.length key + 1)
                  | _ -> find_from (i + 1)
                else find_from (i + 1)
              in
              match find_from 0 with
              | None -> None
              | Some start ->
                  let rec skip i =
                    if i >= String.length line then None
                    else
                      match line.[i] with
                      | ' ' | '\t' -> skip (i + 1)
                      | _ -> (
                        let j = ref i in
                        while
                          !j < String.length line
                          && (let c = line.[!j] in c >= '0' && c <= '9')
                        do
                          incr j
                        done;
                        if !j > i then
                          Some (int_of_string (String.sub line i (!j - i)))
                        else None)
                  in
                  skip start)
          in
          let lines = String.split_on_char '\n' content in
          let find key =
            List.fold_left
              (fun acc line ->
                match acc with
                | Some _ -> acc
                | None -> int_after_key ~key line)
              None lines
          in
          match (find "cpu", find "mem") with
          | Some c, Some m -> Some (c, m)
          | _ -> None
        in
        let try_arg arg =
          let cmd =
            Printf.sprintf
              "pluc --costs-stdout --arg %s %s > %s 2>/dev/null"
              (Filename.quote arg) (Filename.quote tmp_in)
              (Filename.quote tmp_out)
          in
          let rc = Sys.command cmd in
          (* Accept measured costs only on exit 0. A nonzero pluc that still
             prints a cost line must not become [pluc-exunits]. *)
          if rc <> 0 || not (Sys.file_exists tmp_out) then None
          else
            let ic = open_in tmp_out in
            let content =
              Fun.protect
                ~finally:(fun () -> close_in_noerr ic)
                (fun () -> In_channel.input_all ic)
            in
            parse_costs content
        in
        match try_arg "(con unit ())" with
        | Some _ as ok -> ok
        | None ->
            (* ScriptContext validators reject [unit]; apply a C01-shaped
               ScriptContext Data constant so pluc still emits exunits. *)
            let data =
              Cabol_kernel.Sc_fixture.to_script_context_data
                ~signatories:[ "ben" ] ~validity_lower:1000
                ~output_addrs:[ ("ben", 40) ]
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
            try_arg arg)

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
    Returns [Error] when pluc is missing or conversion fails. *)
let pluc_flat_encode (uplc_text : string) : (bytes, string) result =
  let tmp_in = Filename.temp_file "pascard_bp_" ".uplc" in
  let tmp_out = Filename.temp_file "pascard_bp_" ".flat" in
  let oc = open_out tmp_in in
  output_string oc uplc_text;
  close_out oc;
  let cmd =
    Printf.sprintf "pluc --echo --output-format flat %s > %s 2>/dev/null"
      (Filename.quote tmp_in) (Filename.quote tmp_out)
  in
  let rc = Sys.command cmd in
  let bytes_opt =
    if rc = 0 && Sys.file_exists tmp_out then (
      let ic = open_in_bin tmp_out in
      let n = in_channel_length ic in
      let b = Bytes.create n in
      really_input ic b 0 n;
      close_in ic;
      Some b)
    else None
  in
  (try Sys.remove tmp_in with _ -> ());
  (try Sys.remove tmp_out with _ -> ());
  match (rc, bytes_opt) with
  | 0, Some b when Bytes.length b > 0 -> Ok b
  | 0, _ -> Error "pluc flat encode produced empty output"
  | rc, _ ->
      Error
        (Printf.sprintf
           "pluc --output-format flat failed (exit %d); ensure pluc on PATH" rc)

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
