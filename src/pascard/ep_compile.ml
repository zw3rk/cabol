(* EP-PASCARD — locked-surface compiler entry (M2).

   [is_locked_surface] is the dispatch predicate. The new compiler owns
   three shapes (all without an old-spelling [type] section, [purpose]
   line or [with…as…do] narrowing, which stay legacy): the locked/named
   program ([uses] units, [params … : ….ScriptContext] and entry casts —
   two, or one naming a known purpose); R1 ([plutus vN], no params, no
   uses, no casts); and R2 ([uses] plus [params … : ….ScriptContext]
   with no casts. Every other source keeps its route.
   [check_source]/[compile_source] run the new lexer/parser/checker/
   lowering; parse stays with the Menhir owner so [pascard parse]
   output is unchanged. *)

module Diag = Cabol_backend.Diagnostic
module B = Cabol_backend

let language_id = "pascard"
let language_version = "0.1.0-rc1"

(* --- Dispatch. --- *)

let is_locked_surface (src : string) : bool =
  match Ep_lex.tokenize ~file:"<dispatch>" src with
  | Error _ -> false
  | Ok tokens -> (
      let kinds = List.map (fun (t : Ep_lex.token) -> t.kind) tokens in
      let has_uses =
        let rec go = function
          | Ep_lex.K_uses :: Ep_lex.K_ident _ :: _ -> true
          | _ :: rest -> go rest
          | [] -> false
        in
        go kinds
      in
      let has_params = List.mem Ep_lex.K_params kinds in
      let has_plutus = List.mem Ep_lex.K_plutus kinds in
      (* M4: dispatch reads the embedded schema. The params member must
         name the embedded context record and a purpose cast must name
         one of its cases; the checker re-validates against the
         resolved (possibly shadowed) unit. File shadows keep these
         names (shadows vary numbers), so dispatch never misroutes
         them. *)
      let embedded = Ep_units.embedded_context_names () in
      let is_context_member seg =
        match embedded with
        | None -> false
        | Some (ctx, _) ->
            String.equal (String.lowercase_ascii seg)
              (String.lowercase_ascii ctx)
      in
      let is_purpose_case seg =
        match embedded with
        | None -> false
        | Some (_, cases) ->
            List.exists
              (fun c ->
                String.equal (String.lowercase_ascii seg)
                  (String.lowercase_ascii c))
              cases
      in
      let has_params_context =
        (* params <name> : <dotted>.<member> ; *)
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
      (* A cast naming a purpose case: [as ….<Case>]. *)
      let has_known_purpose_cast =
        let rec dotted_last = function
          | Ep_lex.K_ident seg :: Ep_lex.K_dot :: tail -> (
              match dotted_last tail with
              | None -> Some seg
              | Some _ as found -> found)
          | Ep_lex.K_ident seg :: _ -> Some seg
          | _ -> None
        in
        let rec go = function
          | Ep_lex.K_as :: rest -> (
              match dotted_last rest with
              | Some seg when is_purpose_case seg -> true
              | _ -> go rest)
          | _ :: rest -> go rest
          | [] -> false
        in
        go kinds
      in
      let as_count =
        List.fold_left
          (fun n k -> if k = Ep_lex.K_as then n + 1 else n)
          0 kinds
      in
      (* An old-spelling type section ([type X record…], no [=]) stays
         legacy; the LD-P2 spelling ([type X = …]) routes new. *)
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
      let has_purpose = List.mem Ep_lex.K_purpose kinds in
      let has_with = List.mem Ep_lex.K_with kinds in
      let legacy_markers = has_oldtype || has_purpose || has_with in
      let locked_or_named =
        has_uses && has_params_context
        && (as_count >= 2 || has_known_purpose_cast)
        && not legacy_markers
      in
      let r1 =
        has_plutus && (not has_params) && (not has_uses) && as_count = 0
        && not legacy_markers
      in
      let r2 =
        has_uses && has_params_context && as_count = 0 && not legacy_markers
      in
      locked_or_named || r1 || r2)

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

let parse_and_check ~filename (src : string) :
    (Ep_check.checked, Diag.t list) result =
  match Ep_lex.tokenize ~file:filename src with
  | Error e -> Error [ diagnostic_of_lex e ]
  | Ok tokens -> (
      match Ep_parse.parse_program_tokens ~file:filename tokens with
      | Error e -> Error [ diagnostic_of_parse e ]
      | Ok prog -> (
          let unit_dir = unit_dir_of_filename filename in
          let predicates = expansion_predicates ?unit_dir prog in
          match Ep_routine.expand ~predicates prog with
          | Error e -> Error [ diagnostic_of_routine e ]
          | Ok prog -> (
              match Ep_check.check_program ?unit_dir prog with
              | Error e -> Error [ diagnostic_of_check e ]
              | Ok checked -> Ok checked)))

let check_source ?(filename = "<input>") (src : string) : Diag.t list =
  match parse_and_check ~filename src with
  | Error diags -> diags
  | Ok _ -> []

let compile_source ?config
    ?(purpose : Cabol_kernel.Script_context.purpose option option)
    ?(filename = "<input>") ?output_file (src : string) :
    B.Compile.compile_outcome =
  (* Source-wins: the ScriptInfo cast states the purpose; a caller
     override never changes the checked program. *)
  let _ = purpose in
  match parse_and_check ~filename src with
  | Error diags -> { B.Compile.artifacts = None; diagnostics = diags }
  | Ok checked -> (
      let output_file =
        Option.value output_file ~default:(filename ^ ".uplc")
      in
      match
        (try Ok (Ep_lower.lower ~filename checked)
         with Failure msg -> Error msg)
      with
      | Error msg ->
          {
            B.Compile.artifacts = None;
            diagnostics = [ internal_diagnostic "lowering" msg ];
          }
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
              source_map_locs = None;
            }
          in
          let _ = output_file in
          B.Compile.compile_from_cps config input)
