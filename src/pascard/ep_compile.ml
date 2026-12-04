(* EP-PASCARD — locked-surface compiler entry.

   [is_locked_surface] is the dispatch predicate. The marker decision never
   depends on the whole file lexing: when the strict lexer fails, the
   predicate re-scans best-effort ([Ep_lex.tokenize_lenient]) and applies
   the same markers (R16), so a locked source with an unlexable
   character still routes to the locked compiler and refuses with the
   located lex error. The new compiler owns a
   source that has a locked spelling (a module-qualified binding
   [name : Module.Type ;], a cast to a qualified type, or a two-operand
   [require(Name(a.b, …]), whatever else the file holds: a retired
   spelling or a wrong header gets a located diagnostic here. It also
   owns [uses] plus a context [params] with no old-spelling marker (the
   R2 shape), and R1 ([plutus vN], no params, no uses, no casts, no
   old-spelling marker). PAS-26: a [uses] line plus a [params] line whose
   first item is a script-parameter type ([params fee: PaymentKeyHash;])
   also routes here, for a located refusal (the context is missing). A
   source with a [uses] line and none of these
   keeps its older route; Menhir parses and drops the [uses] names.
   [check_source]/[compile_source]/[parse_source] run the new lexer/
   parser/checker/lowering. *)

module Diag = Cabol_backend.Diagnostic
module B = Cabol_backend

let language_id = "pascard"
let language_version = "0.1.0-rc1"

(* --- Dispatch. --- *)

(* Dispatch kinds (R16): the strict token kinds, or — when the source
   fails the EP lexer — the best-effort [Ep_lex.tokenize_lenient] kinds,
   so a source that carries the locked-surface markers but has an
   unlexable character still routes to the locked compiler (controller
   ruling 2026-11-21, option B). Whitespace, comments, and string
   literals are skipped in both scans, so marker-like text inside them
   never counts. *)
let dispatch_kinds (src : string) : Ep_lex.kind list =
  let tokens =
    match Ep_lex.tokenize ~file:"<dispatch>" src with
    | Ok tokens -> tokens
    | Error _ -> Ep_lex.tokenize_lenient ~file:"<dispatch>" src
  in
  List.map (fun (t : Ep_lex.token) -> t.kind) tokens

(* The locked-surface markers over a token-kind list: [uses <Module>],
   a module-qualified binding [<name> : <Module> . <Type> ;], a cast to
   a qualified type [as <Module> .], the two-operand
   [require (<Name> (<a> . <b> …)], the [uses]+[params <name> :
   <Context>;] (locked/named and R2) shapes, the PAS-26 script-type
   params shape, and R1 ([plutus] with no params/uses/casts/legacy
   markers). *)
let locked_of_kinds (kinds : Ep_lex.kind list) : bool =
  (* [uses <Module>] *)
  let has_uses =
    let rec go = function
      | Ep_lex.K_uses :: Ep_lex.K_ident _ :: _ -> true
      | _ :: rest -> go rest
      | [] -> false
    in
    go kinds
  in
  (* The locked spellings, wherever they stand: a module-qualified
     binding [<name> : <Module> . <Type> ;] (the params line and the
     typed var section), a cast to a qualified type [as <Module> .
     <Type>], and the two-operand require
     [require ( <Name> ( <a> . <b> ... , ]. *)
  let has_locked_header =
    let rec go = function
      | Ep_lex.K_ident _ :: Ep_lex.K_colon :: Ep_lex.K_ident _
        :: Ep_lex.K_dot :: Ep_lex.K_ident _ :: Ep_lex.K_semi :: _ ->
          true
      | Ep_lex.K_as :: Ep_lex.K_ident _ :: Ep_lex.K_dot :: _ -> true
      | Ep_lex.K_require :: Ep_lex.K_lparen :: Ep_lex.K_ident _
        :: Ep_lex.K_lparen :: Ep_lex.K_ident _ :: Ep_lex.K_dot :: _ ->
          true
      | _ :: rest -> go rest
      | [] -> false
    in
    go kinds
  in
  (* [uses] plus [params <name> : <dotted>.<member> ;] naming the
     embedded context record, with no old-spelling marker: the
     locked/named and R2 programs. The checker re-validates against
     the resolved unit. *)
  let is_context_member seg =
    match Ep_units.embedded_context_names () with
    | None -> false
    | Some (ctx, _) ->
        String.equal (String.lowercase_ascii seg)
          (String.lowercase_ascii ctx)
  in
  let has_params_context =
    let rec go = function
      | Ep_lex.K_params :: Ep_lex.K_ident _ :: Ep_lex.K_colon :: rest ->
          let rec dotted = function
            | Ep_lex.K_ident _ :: Ep_lex.K_dot :: tail -> dotted tail
            | Ep_lex.K_ident seg :: Ep_lex.K_semi :: _ ->
                is_context_member seg
            | _ -> false
          in
          dotted rest || go rest
      | _ :: rest -> go rest
      | [] -> false
    in
    go kinds
  in
  (* R1 has no params, uses or casts and none of the old-spelling
     markers: a [type X] section without [=], a [purpose] line or
     [with…as…do] narrowing. *)
  let has_oldtype =
    let rec go = function
      | Ep_lex.K_type :: Ep_lex.K_ident _ :: Ep_lex.K_eq :: rest ->
          go rest
      | Ep_lex.K_type :: _ -> true
      | _ :: rest -> go rest
      | [] -> false
    in
    go kinds
  in
  (* PAS-26: a [params] line whose FIRST item is a script-parameter
     type ([params fee: PaymentKeyHash;]) lacks the context
     parameter. With a [uses] line it is the new compiler's located
     refusal, not an older-surface program. *)
  let has_params_script_type_first =
    let rec go = function
      | Ep_lex.K_params :: Ep_lex.K_ident _ :: Ep_lex.K_colon
        :: Ep_lex.K_ident ty :: Ep_lex.K_semi :: _
        when List.mem (String.lowercase_ascii ty)
               [ "paymentkeyhash"; "integer"; "data" ] ->
          true
      | _ :: rest -> go rest
      | [] -> false
    in
    go kinds
  in
  let legacy_markers =
    has_oldtype
    || List.mem Ep_lex.K_purpose kinds
    || List.mem Ep_lex.K_with kinds
  in
  let r1 =
    List.mem Ep_lex.K_plutus kinds
    && (not (List.mem Ep_lex.K_params kinds))
    && (not has_uses)
    && (not (List.mem Ep_lex.K_as kinds))
    && not legacy_markers
  in
  let locked_or_named =
    has_uses
    && (has_params_context || has_params_script_type_first)
    && not legacy_markers
  in
  has_locked_header || locked_or_named || r1

let is_locked_surface (src : string) : bool =
  locked_of_kinds (dispatch_kinds src)

(* A locked-shape header ([uses] and [params]) with no [plutus] token.
   The older-surface route selector sends a source without [plutus] to
   the canonical owner, whose refusal ("expected params") misdescribes
   it; the locked parser reports the missing line. Only the refusal of
   such sources moves: none compiles on the older route, which has no
   [params] line. *)
let is_locked_shape_missing_plutus (src : string) : bool =
  is_locked_surface src
  &&
  let kinds = dispatch_kinds src in
  List.mem Ep_lex.K_uses kinds
  && List.mem Ep_lex.K_params kinds
  && not (List.mem Ep_lex.K_plutus kinds)

(* --- Diagnostics. --- *)

let diagnostic_of_lex (e : Ep_lex.error) : Diag.t =
  Diag.error ~code:"PASC-EP-E001" ~message:e.message ~language_id
    ~origin:Diag.Parser ~primary:(Ep_syntax.to_loc e.at) ()

let diagnostic_of_parse (e : Ep_parse.error) : Diag.t =
  Diag.error ~code:"PASC-EP-E002" ~message:e.message ~language_id
    ~origin:Diag.Parser ~primary:(Ep_syntax.to_loc e.at) ()

let diagnostic_of_check (e : Ep_check.error) : Diag.t =
  Diag.error ~code:e.code ~message:e.message ~language_id
    ~origin:Diag.Typing ~primary:(Ep_syntax.to_loc e.at) ()

let diagnostic_of_routine (e : Ep_routine.error) : Diag.t =
  Diag.error ~code:e.code ~message:e.message ~language_id
    ~origin:Diag.Typing ~primary:(Ep_syntax.to_loc e.at) ()

(** R1 always-accept warning (ADDENDUM 13(6), user decision 2026-11-23):
    a script that declares no purpose and reads no context compiles to
    [(lam ctx (con unit ()))] and accepts every transaction. The warning
    is located at the validator header (the program name) and is
    additive: the artifact is unchanged byte-for-byte, exit stays 0. *)
let r1_warning_code = "PASC-W001"

let r1_warning_message =
  "this script accepts every transaction (no purpose declared)"

let r1_warning (at : Ep_syntax.span) : Diag.t =
  Diag.warning ~code:r1_warning_code ~message:r1_warning_message
    ~primary:(Ep_syntax.to_loc at) ~origin:Diag.Typing ~language_id ()

(** Always-accept warning scope (controller ruling, lane 88 r28 N2,
    extends ADDENDUM 13(6) with the ADDENDUM 15 note): the degenerate R2
    form [params ctx] + [accept] with no cast also accepts every ledger
    transaction, so it carries PASC-W001 too. Purposeful (cast) programs
    are not warned. The artifact is unchanged byte-for-byte, exit stays 0. *)
let warns_always_accept (checked : Ep_check.checked) : bool =
  checked.Ep_check.r1
  ||
  match checked.Ep_check.purpose_gate with
  | Some _ -> false
  | None -> (
      match checked.Ep_check.policy with
      | [ Ep_check.P_accept _ ] -> true
      | _ -> false)

(* M3 file units resolve beside a real source path; pseudo-filenames
   (<input> and friends) carry no directory. *)
let unit_dir_of_filename filename =
  if String.length filename > 0 && filename.[0] = '<' then None
  else Some (Filename.dirname filename)

let internal_diagnostic where message : Diag.t =
  Diag.error ~code:"PASC-EP-E099"
    ~message:(Printf.sprintf "internal error %s: %s" where message)
    ~language_id ~origin:Diag.Lowering ()

(* --- Pipeline. --- *)

(* Predicate names for routine expansion: the resolved context
   unit's routines when uses resolve, else the embedded routines. The
   checker re-validates every call against the schema. *)
let expansion_predicates ?unit_dir (prog : Ep_syntax.program) : string list =
  let embedded () =
    match Ep_units.load_embedded_plutus_v3 () with
    | Error _ -> []
    | Ok env -> Ep_units.routine_names env
  in
  match prog.Ep_syntax.params with
  | None -> embedded ()
  | Some (_, ptype) -> (
      match ptype.Ep_syntax.segments with
      | [] -> embedded ()
      | head :: _ -> (
          match Ep_units.resolve_uses ?unit_dir prog.Ep_syntax.uses with
          | Error _ -> embedded ()
          | Ok envs -> (
              match
                List.find_opt
                  (fun (n, _) ->
                    String.equal
                      (String.lowercase_ascii n)
                      (String.lowercase_ascii head))
                  envs
              with
              | None -> embedded ()
              | Some (_, env) -> Ep_units.routine_names env)))

(* Syntax-only parse for [pascard parse] on the locked surface. *)
let source_checks ~filename src =
  match Ep_lex.compiler_switches ~file:filename src with
  | Error e -> Error [ diagnostic_of_lex e ]
  | Ok checks -> Ok checks

let parse_source ~filename (src : string) :
    (Ep_syntax.program, Diag.t list) result =
  match source_checks ~filename src with
  | Error _ as e -> e
  | Ok checks -> (
      match Ep_lex.tokenize ~file:filename src with
      | Error e -> Error [ diagnostic_of_lex e ]
      | Ok tokens -> (
          match Ep_parse.parse_program_tokens ~checks ~file:filename tokens with
          | Error e -> Error [ diagnostic_of_parse e ]
          | Ok prog -> Ok prog))

let parse_and_check ~filename (src : string) :
    (Ep_check.checked, Diag.t list) result =
  match source_checks ~filename src with
  | Error _ as e -> e
  | Ok checks -> (
      match Ep_lex.tokenize ~file:filename src with
      | Error e -> Error [ diagnostic_of_lex e ]
      | Ok tokens -> (
          match Ep_parse.parse_program_tokens ~checks ~file:filename tokens with
          | Error e -> Error [ diagnostic_of_parse e ]
          | Ok prog -> (
          let unit_dir = unit_dir_of_filename filename in
          let predicates = expansion_predicates ?unit_dir prog in
          match Ep_routine.expand ~predicates prog with
          | Error e -> Error [ diagnostic_of_routine e ]
          | Ok prog -> (
              match Ep_check.check_program ?unit_dir prog with
              | Error e -> Error [ diagnostic_of_check e ]
              | Ok checked -> Ok checked))))

let check_source ?(filename = "<input>") (src : string) : Diag.t list =
  match parse_and_check ~filename src with
  | Error diags -> diags
  | Ok checked ->
      if warns_always_accept checked then
        [ r1_warning checked.Ep_check.header_at ]
      else []

(* --- Script parameters (PAS-26 / SUB-PARAM-1). --- *)

(** A program that DECLARES script parameters compiled with no sidecar
    threads the declared list as [Backend_config.script_param]s with
    every value [None]: the R4-P0 audit mode. The backend then emits
    [BE-PARAM-AUDIT] and stamps [params_mode = audit]: the artifact is
    the full curried form, which is NOT deployable. *)
let declared_unvalued_params (declared : string list) :
    B.Backend_config.script_param list =
  List.map
    (fun name -> { B.Backend_config.sp_name = name; sp_data = None })
    declared

(* --- Sidecar values against the declared types (ruling of
   2026-10-13). The shapes are the ones the entry decode accepts for a
   datum field of the type: PaymentKeyHash is a byte-string Data of
   exactly 28 bytes, Integer is an integer Data, Data is any value. --- *)

let param_type_diagnostics ~path ~text
    ~(types : Ep_check.checked_param list)
    (bound : B.Backend_config.script_param list) : Diag.t list =
  let expect =
    List.map
      (fun (cp : Ep_check.checked_param) ->
        let shape, label =
          match cp.cp_pty with
          | Ep_check.P_data -> (B.Apply_params.Any_data, "")
          | Ep_check.P_pkh ->
              ( B.Apply_params.Bytes_data (Some 28),
                "is declared PaymentKeyHash (28 bytes)" )
          | Ep_check.P_int ->
              (B.Apply_params.Integer_data, "is declared Integer")
        in
        { B.Apply_params.pe_name = cp.cp_name; pe_shape = shape;
          pe_label = label })
      types
  in
  B.Apply_params.check_types ~sidecar:(path, text) ~expect bound

(** Bind the deployment sidecar against the declared parameter list
    BEFORE compiling, so the values ride [Backend_config.script_params]
    through the R4-P0 seam (sidecar-only values, hash-after-apply). No
    sidecar and no declared parameter leaves [config] untouched. *)
let bind_params ?config ~(types : Ep_check.checked_param list)
    ?(params_sidecar : (string * string) option) () :
    (B.Backend_config.t option, Diag.t list) result =
  let declared = List.map (fun (p : Ep_check.checked_param) -> p.cp_name) types in
  let bound =
    match params_sidecar with
    | None when declared = [] -> Ok None
    | None -> Ok (Some (declared_unvalued_params declared))
    | Some (path, text) -> (
        match B.Apply_params.parse_and_bind ~declared ~path ~text with
        | Error diags -> Error diags
        | Ok params -> (
            match param_type_diagnostics ~path ~text ~types params with
            | [] -> Ok (Some params)
            | diags -> Error diags))
  in
  match bound with
  | Error _ as e -> e
  | Ok None -> Ok config
  | Ok (Some params) ->
      let base =
        match config with
        | Some c -> c
        | None -> B.Backend_config.default ()
      in
      Ok (Some { base with B.Backend_config.script_params = params })

let compile_source_with ?requested_optimization ?config ?params_sidecar
    ?(purpose : Cabol_kernel.Script_context.purpose option option)
    ?(filename = "<input>") ?output_file ?check_policy (src : string) :
    B.Compile.compile_outcome =
  (* Source-wins: the ScriptInfo cast states the purpose; a caller
     override never changes the checked program. *)
  let _ = purpose in
  let refuse diagnostics =
    { B.Compile.artifacts = None; diagnostics }
  in
  let resolved =
    match check_policy with
    | Some policy -> Ok policy
    | None -> (
        match Ep_lex.compiler_switches ~file:filename src with
        | Error e -> Error [ diagnostic_of_lex e ]
        | Ok source ->
            let policy =
              Cabol_common.Check_policy.merge
                ~cli:Cabol_common.Check_policy.empty_cli ~source
            in
            Cabol_common.Check_policy.report policy;
            Ok policy)
  in
  match resolved with
  | Error diags -> refuse diags
  | Ok policy -> (
  (* D2 (user decision 2026-11-05): the direct-call fallback merge above
     carries no level, so resolve it here from the effective level, the
     same rule as the product choke point. *)
  let level =
    match requested_optimization with
    | Some level -> level
    | None -> (
        match config with
        | Some c -> c.Cabol_backend.Backend_config.optimization
        | None -> Cabol_common.Optimization_level.default)
  in
  let policy = Cabol_common.Check_policy.with_d2_for_level level policy in
  match parse_and_check ~filename src with
  | Error diags -> refuse diags
  | Ok checked -> (
      match
        bind_params ?config ~types:checked.Ep_check.script_params
          ?params_sidecar ()
      with
      | Error diags -> refuse diags
      | Ok config -> (
          match
            (try Ok (Ep_lower.lower ~policy ~filename checked)
             with Failure msg -> Error msg)
          with
          | Error msg -> refuse [ internal_diagnostic "lowering" msg ]
          | Ok cps ->
              let base =
                Option.value config ~default:(B.Backend_config.default ())
              in
              let config : B.Backend_config.t =
                {
                  base with
                  language_id;
                  language_version;
                  pretty = true;
                  emit_source_map = true;
                  residual_mode = Some B.Backend_artifacts.Residual;
                }
              in
              (* Lane 88 r34 (B4): the locked route records the
                 accepted output argv token in the v3 map (the R1
                 receipt contract test_live_d123_composition.ml:397
                 pins map "file" to the -o token): without locs the
                 backend falls back to [filename ^ ".uplc"], which no
                 staged route passes. Empty loc tables keep every
                 mapping/name/source byte identical; only "file" moves
                 to the caller's -o (default: the previous fallback,
                 byte-identical when -o is absent). *)
              let source_map_locs =
                Some
                  {
                    B.Backend_input.loc_map = [];
                    B.Backend_input.use_locs = [];
                    B.Backend_input.use_site_names = [];
                    B.Backend_input.output_file =
                      Option.value output_file
                        ~default:(filename ^ ".uplc");
                  }
              in
              let input : B.Backend_input.t =
                {
                  B.Backend_input.program = cps;
                  source_files = [ { path = filename; content = Some src } ];
                  field_strategy = B.Backend_input.No_fields;
                  language_id;
                  language_version;
                  purpose =
                    Option.map
                      (fun (p, _, _) -> Ep_units.kernel_purpose p)
                      checked.Ep_check.purpose_gate;
                  source_map_locs;
                }
              in
              let out =
                B.Compile.compile_from_cps ?requested_optimization config
                  input
              in
              if warns_always_accept checked then
                {
                  out with
                  diagnostics =
                    out.diagnostics
                    @ [ r1_warning checked.Ep_check.header_at ];
                }
              else out)))
let compile_source ?config ?params_sidecar ?purpose ?filename ?output_file
    ?check_policy __p1 =
  compile_source_with ?config ?params_sidecar ?purpose ?filename ?output_file
    ?check_policy __p1

