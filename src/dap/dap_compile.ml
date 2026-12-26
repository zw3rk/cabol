(** Debug compilation pipeline for [cabol-dap] (see [.mli]). *)

open Cabol_common
module U = Cabol_uplc.Uplc_ast
module D = Cabol_backend.Diagnostic
module IR = Cabol_backend.Cardano_ir

type frontend =
  | Cabol
  | Pascard
  | Adabasic
  | Cardalog
  | Karda
  | Cardaql
  | Uplc_c
  | Spada
  | Forthano
  | Lamada
  | Linada
  | Adatalk
  | Obj_uplc

let language_id_of = function
  | Cabol -> "cabol"
  | Pascard -> "pascard"
  | Adabasic -> "adabasic"
  | Cardalog -> "cardalog"
  | Karda -> "karda"
  | Cardaql -> "cardaql"
  | Uplc_c -> "uplc-c"
  | Spada -> "spada"
  | Forthano -> "forthano"
  | Lamada -> "lamada"
  | Linada -> "linada"
  | Adatalk -> "adatalk"
  | Obj_uplc -> "obj-uplc"

let extension_of = function
  | Cabol -> ".cabol"
  | Pascard -> ".pascard"
  | Adabasic -> ".abas"
  | Cardalog -> ".clog"
  | Karda -> ".karda"
  | Cardaql -> ".upql"
  | Uplc_c -> ".upc"
  | Spada -> ".ada"
  | Forthano -> ".4th"
  | Lamada -> ".lama"
  | Linada -> ".lina"
  | Adatalk -> ".atalk"
  | Obj_uplc -> ".m"

let all_frontends =
  [ Cabol; Pascard; Adabasic; Cardalog; Karda; Cardaql; Uplc_c; Spada;
    Forthano; Lamada; Linada; Adatalk; Obj_uplc ]

let frontend_variant_of_filename filename =
  let lower = String.lowercase_ascii filename in
  let f =
    List.find_opt
      (fun f -> Filename.check_suffix lower (extension_of f))
      all_frontends
  in
  Option.value f ~default:Cabol

let frontend_of_filename name =
  language_id_of (frontend_variant_of_filename name)

(* PasCard/AdaBasic columns are stored 1-based; the others 0-based.
   DAP positions are 1-based in both line and column. *)
let dap_column frontend col =
  match frontend with
  | Pascard | Adabasic -> max 1 col
  | Cabol | Cardalog | Karda | Cardaql | Uplc_c | Spada | Forthano | Lamada
  | Linada | Adatalk | Obj_uplc -> col + 1

type span = { file : string; line : int; column : int; name : string option }

type compiled = {
  program : U.program;
  source_map : string option;
  spans : span list;
  language_id : string;
  source_path : string;
}

let diags_to_string diags =
  diags |> List.map D.to_string |> String.concat "\n"

let backend_config frontend level : Cabol_backend.Backend_config.t =
  let base = Cabol_backend.Backend_config.default () in
  {
    base with
    Cabol_backend.Backend_config.optimization = level;
    pretty = false;
    validate_semantics = false;
    emit_source_map = true;
    language_id = language_id_of frontend;
  }

(* ── Sibling IR routes (mirrors Frontend_adapter.to_ir_program) ──────── *)

let adabasic_program ~filename content : (IR.program, D.t list) result =
  match Cabol_adabasic.Adabasic.check ~filename content with
  | Error ds -> Error ds
  | Ok g -> (
      match Cabol_adabasic.Adabasic.validators g with
      | [] -> Cabol_adabasic.Adabasic.to_program ~filename content
      | first :: _ ->
          Cabol_adabasic.Adabasic.to_program ~validator:first ~filename content)

let to_ir_program (f : frontend) ~filename content :
    (IR.program, D.t list) result =
  match f with
  | Cabol -> assert false
  | Pascard -> (
      match Cabol_pascard.Pascard.lower_source ~filename content with
      | Ok prog -> Ok prog
      | Error d -> Error [ d ])
  | Adabasic -> adabasic_program ~filename content
  | Cardalog -> (
      match Cabol_cardalog.Cardalog.ir_of_source ~filename content with
      | Error ds -> Error ds
      | Ok (_, prog) -> Ok prog)
  | Karda -> Cabol_karda.Karda.program_of_source ~path:filename content
  | Cardaql -> Cabol_cardaql.Cardaql.program_of_source ~path:filename content
  | Uplc_c -> Cabol_uplc_c.Uplc_c.program_of_source ~path:filename content
  | Spada -> Cabol_spada.Spada.program_of_source ~path:filename content
  | Forthano -> Cabol_forthano.Forthano.program_of_source ~path:filename content
  | Lamada -> Cabol_lamada.Lamada.program_of_source ~path:filename content
  | Linada -> Cabol_linada.Linada.program_of_source ~path:filename content
  | Adatalk -> Cabol_adatalk.Adatalk.program_of_source ~path:filename content
  | Obj_uplc -> Cabol_obj_uplc.Obj_uplc.program_of_source ~path:filename content

(* ── Span extraction ─────────────────────────────────────────────────── *)

let term_spans frontend (program : U.program) : span list =
  let acc = ref [] in
  let col1 = dap_column frontend in
  let rec walk = function
    | U.TLocated (loc, t) ->
        acc :=
          {
            file = loc.Ast.filename;
            line = loc.Ast.line_start;
            column = col1 loc.Ast.col_start;
            name = None;
          }
          :: !acc;
        walk t
    | U.Var _ | U.Constant _ | U.Builtin _ | U.Error -> ()
    | U.Delay t | U.Force t | U.Lambda (_, t) -> walk t
    | U.Apply (a, b) -> walk a; walk b
    | U.Constr (_, fields) -> List.iter walk fields
    | U.Case (s, branches) -> walk s; List.iter walk branches
  in
  walk program.term;
  !acc

let vlq_segments (s : string) : int list =
  let tbl_len = 64 in
  let digit_of c =
    let code = Char.code c in
    if code >= 65 && code <= 90 then code - 65
    else if code >= 97 && code <= 122 then code - 97 + 26
    else if code >= 48 && code <= 57 then code - 48 + 52
    else if c = '+' then 62
    else if c = '/' then 63
    else tbl_len
  in
  let values = ref [] in
  let shift = ref 0 and value = ref 0 in
  String.iter
    (fun c ->
      let d = digit_of c in
      if d < tbl_len then begin
        value := !value lor ((d land 31) lsl !shift);
        if d land 32 <> 0 then shift := !shift + 5
        else begin
          let v = !value in
          values := ((if v land 1 <> 0 then -(v lsr 1) else v lsr 1)) :: !values;
          value := 0;
          shift := 0
        end
      end)
    s;
  List.rev !values

let source_map_spans (map_json : string) : span list =
  try
    match Yojson.Safe.from_string map_json with
    | `Assoc fields ->
        let sources =
          match List.assoc_opt "sources" fields with
          | Some (`List xs) ->
              List.filter_map
                (function `String s -> Some s | _ -> None)
                xs
          | _ -> []
        in
        let names =
          match List.assoc_opt "names" fields with
          | Some (`List xs) ->
              Array.of_list
                (List.filter_map
                   (function `String s -> Some s | _ -> None)
                   xs)
          | _ -> [||]
        in
        let mappings =
          match List.assoc_opt "mappings" fields with
          | Some (`String s) -> s
          | _ -> ""
        in
        let srcs = Array.of_list sources in
        let acc = ref [] in
        let src = ref 0 and oline = ref 0 and ocol = ref 0 and name = ref 0 in
        List.iter
          (fun line ->
            if line <> "" then
              List.iter
                (fun seg ->
                  if seg <> "" then
                    match vlq_segments seg with
                    | _ :: s :: l :: c :: rest -> (
                        src := !src + s;
                        oline := !oline + l;
                        ocol := !ocol + c;
                        let nm =
                          match rest with
                          | n :: _ ->
                              name := !name + n;
                              (if !name >= 0 && !name < Array.length names then
                                 Some names.(!name)
                               else None)
                          | [] -> None
                        in
                        if !src >= 0 && !src < Array.length srcs then
                          acc :=
                            {
                              file = srcs.(!src);
                              line = !oline + 1;
                              column = !ocol + 1;
                              name = nm;
                            }
                            :: !acc)
                    | _ -> ())
                (String.split_on_char ',' line))
          (String.split_on_char ';' mappings);
        !acc
    | _ -> []
  with _ -> []

let dedupe_spans spans =
  let key (s : span) = (s.file, s.line, s.column) in
  let seen = Hashtbl.create 64 in
  List.filter
    (fun s ->
      let k = key s in
      if Hashtbl.mem seen k then false
      else (
        Hashtbl.add seen k ();
        true))
    spans
  |> List.sort (fun a b ->
         match String.compare a.file b.file with
         | 0 -> (
             match compare a.line b.line with
             | 0 -> compare a.column b.column
             | n -> n)
         | n -> n)

let finish ~frontend ~source_path ?source_map artifacts =
  let program = artifacts.Cabol_backend.Backend_artifacts.uplc_program in
  let spans =
    dedupe_spans
      (term_spans frontend program
      @ (match source_map with
        | Some sm -> source_map_spans sm
        | None -> []))
  in
  Ok
    {
      program;
      source_map;
      spans;
      language_id = language_id_of frontend;
      source_path;
    }

(* ── Compile routes ──────────────────────────────────────────────────── *)

let compile_sibling frontend level ~source_path content :
    (compiled, string) result =
  match to_ir_program frontend ~filename:source_path content with
  | Error ds -> Error (diags_to_string ds)
  | Ok prog -> (
      match
        Cabol_backend.Cardano_ir_lower.compile
          ~requested_optimization:level
          (backend_config frontend level) prog
      with
      | Error ds -> Error (diags_to_string ds)
      | Ok outcome -> (
          match outcome.artifacts with
          | None -> Error (diags_to_string outcome.diagnostics)
          | Some artifacts ->
              finish ~frontend ~source_path
                ?source_map:artifacts.Cabol_backend.Backend_artifacts.source_map_v3
                artifacts))

let compile_cabol level ~unchecked ~source_path content :
    (compiled, string) result =
  match Cabol_parser.Parse.parse_string ~filename:source_path content with
  | Error err ->
      Error
        (Printf.sprintf "%s:%d:%d %s" err.Cabol_parser.Parse.filename
           err.Cabol_parser.Parse.line err.Cabol_parser.Parse.column
           err.Cabol_parser.Parse.message)
  | Ok program -> (
      if program.Cabol_common.Ast.environment.node.compiler_target
         <> Cabol_common.Ast.CardanoUplcV3
      then
        Error
          "cabol-dap: a CARDANO-UPLC-V3 document is required (no \
           COMPILER-TARGET. CARDANO-UPLC-V3 found)"
      else
        let cli =
          List.fold_left
            (fun cli name ->
              match Check_policy.add_unchecked cli name with
              | Ok cli -> cli
              | Error msg -> failwith msg)
            Check_policy.empty_cli unchecked
        in
        let policy =
          Check_policy.merge ~cli
            ~source:program.Cabol_common.Ast.environment.node.check_directives
        in
        let config = backend_config Cabol level in
        match
          Cabol_cir.compile ~source_path ~policy config program
        with
        | Error ds -> Error (diags_to_string ds)
        | Ok outcome -> (
            match outcome.artifacts with
            | None -> Error (diags_to_string outcome.diagnostics)
            | Some artifacts ->
                finish ~frontend:Cabol ~source_path
                  ?source_map:
                    artifacts.Cabol_backend.Backend_artifacts.source_map_v3
                  artifacts))

let compile_quiet f =
  (* Compiler passes print progress to stdout (e.g. CPS optimizer
     notes); on the DAP stdio wire that corrupts Content-Length
     framing, so redirect stdout to stderr for the compile only. *)
  flush stdout;
  let saved = Unix.dup Unix.stdout in
  Unix.dup2 Unix.stderr Unix.stdout;
  let result =
    try f ()
    with exn ->
      flush stdout;
      Unix.dup2 saved Unix.stdout;
      Unix.close saved;
      raise exn
  in
  flush stdout;
  Unix.dup2 saved Unix.stdout;
  Unix.close saved;
  result

let compile ?(opt_level = Optimization_level.O1) ?(unchecked = [])
    ~source_path content =
  let frontend = frontend_variant_of_filename source_path in
  try
    compile_quiet (fun () ->
        match frontend with
        | Cabol -> compile_cabol opt_level ~unchecked ~source_path content
        | _ -> compile_sibling frontend opt_level ~source_path content)
  with
  | Failure msg -> Error msg
  | exn -> Error (Printexc.to_string exn)

(** R2 DAP: exact normalized path matching — no basename fallback
    to a same-named file in another directory. Collapses [.],
    empty, and [..] components textually. *)
let normalize_path p =
  let absolute = String.length p > 0 && p.[0] = '/' in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> (
            (* R2: preserve leading [..] segments in relative paths.
               [acc] is reversed, so a [..] already at the head means
               every kept segment so far is itself a leading [..] —
               push another instead of popping it away
               ([../../a] must not collapse to [a]). *)
            match acc with
            | ".." :: _ -> ".." :: acc
            | _ :: rest -> rest
            | [] -> if absolute then [] else [ ".." ])
        | _ -> part :: acc)
      [] (String.split_on_char '/' p)
  in
  let joined = String.concat "/" (List.rev parts) in
  if absolute then "/" ^ joined else joined

let file_matches a b =
  String.equal (normalize_path a) (normalize_path b)

let mappable_lines (c : compiled) ~file =
  c.spans
  |> List.filter (fun s -> file_matches s.file file)
  |> List.map (fun s -> s.line)
  |> List.sort_uniq compare

let resolve_breakpoint (c : compiled) ~file ~line =
  let lines = mappable_lines c ~file in
  if List.mem line lines then Some line
  else
    match List.find_opt (fun l -> l >= line) lines with
    | Some l -> Some l
    | None -> (
        match List.rev lines with
        | [] -> None
        | last :: _ -> Some (List.fold_left max last lines))
