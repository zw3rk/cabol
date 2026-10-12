(* EP-PASCARD — locked-surface compiler entry (M1).

   [is_locked_surface] is the dispatch predicate: the M1 locked program
   spells [uses] units, a [params … : ….ScriptContext] line and (at
   least) the two entry casts, with no in-file [type] section, no
   [purpose] line and no [with…as…do] narrowing. Every other source
   keeps its route. [check_source]/[compile_source] run the new
   lexer/parser/checker/lowering; parse stays with the Menhir owner so
   [pascard parse] output is unchanged. *)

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
      let has_params_scriptcontext =
        (* params <name> : <dotted>.ScriptContext ; *)
        let rec go = function
          | Ep_lex.K_params :: Ep_lex.K_ident _ :: Ep_lex.K_colon :: rest ->
              let rec dotted last = function
                | Ep_lex.K_ident seg :: Ep_lex.K_dot :: tail ->
                    dotted (Some seg) tail
                | Ep_lex.K_ident seg :: Ep_lex.K_semi :: _ ->
                    let last_seg = seg in
                    let _ = last in
                    String.equal
                      (String.lowercase_ascii last_seg)
                      "scriptcontext"
                | _ -> false
              in
              dotted None rest || go rest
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
      let has_excluded =
        List.exists
          (fun k ->
            k = Ep_lex.K_type || k = Ep_lex.K_purpose || k = Ep_lex.K_with)
          kinds
      in
      has_uses && has_params_scriptcontext && as_count >= 2 && not has_excluded)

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

let internal_diagnostic where message : Diag.t =
  Diag.error ~code:"PASC-EP-E099"
    ~message:(Printf.sprintf "internal error %s: %s" where message)
    ~language_id ~origin:Diag.Lowering ()

(* --- Pipeline. --- *)

let parse_and_check ~filename (src : string) :
    (Ep_check.checked, Diag.t list) result =
  match Ep_lex.tokenize ~file:filename src with
  | Error e -> Error [ diagnostic_of_lex e ]
  | Ok tokens -> (
      match Ep_parse.parse_program_tokens ~file:filename tokens with
      | Error e -> Error [ diagnostic_of_parse e ]
      | Ok prog -> (
          match Ep_check.check_program prog with
          | Error e -> Error [ diagnostic_of_check e ]
          | Ok checked -> Ok checked))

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
                Some (Ep_units.kernel_purpose checked.Ep_check.purpose);
              source_map_locs = None;
            }
          in
          let _ = output_file in
          B.Compile.compile_from_cps config input)
