(** Shared CLI helpers for the [cabol] and [cabol batch] entry points.

    M10: these helpers existed byte-identical in both [cabol.ml] and
    [batch_compile.ml] and had already started diverging. They live here
    so both front doors consume one implementation. Behavior of each CLI
    is unchanged: where the two intentionally differ (Midnight output-dir
    derivation, type-safety failure handling), the thin wrapper stays in
    the respective CLI and only the shared core is consumed from here. *)

let chop_extension_or_identity path =
  try Filename.chop_extension path with Invalid_argument _ -> path

(* DEF-F-08: recursive mkdir. [Sys.mkdir] creates a single level, so
   [-o build/nested/out.uplc] and nested [batch --output-dir] died with
   an uncaught Sys_error unless every parent already existed. Same shape
   as the blaster generator's [ensure_dir]
   (src/blaster_model_internal.ml:4-12); that module is private to
   cabol.blaster, so the front doors share this copy instead. *)
let rec ensure_dir dir =
  if Sys.file_exists dir then begin
    if not (Sys.is_directory dir) then
      failwith (Printf.sprintf "%s exists but is not a directory" dir)
  end else begin
    let parent = Filename.dirname dir in
    if parent <> dir && parent <> "." then ensure_dir parent;
    Sys.mkdir dir 0o755
  end

(* D4 (user decision 2026-10-27): printed columns are 1-based; the
   stored locs stay 0-based. *)
let print_type_error (issue : Cabol_validation.Type_checker.warning) =
  Printf.eprintf "%s:%d:%d: error: [%s] %s\n" issue.w_loc.filename
    issue.w_loc.line_start
    (issue.w_loc.col_start + 1)
    issue.w_code issue.w_message

let print_type_errors issues = List.iter print_type_error issues

(** Print validator diagnostics prefixed with [file]; returns [true] when
    at least one diagnostic was an error. *)
let print_validation_errors file errors =
  let has_errors = ref false in
  List.iter
    (fun (err : Cabol_validation.Validator.validation_error) ->
      let severity =
        match err.severity with
        | Cabol_validation.Validator.Error ->
            has_errors := true;
            "error"
        | Cabol_validation.Validator.Warning -> "warning"
        | Cabol_validation.Validator.Info -> "info"
      in
      Printf.eprintf "%s:%d:%d: %s: [%s] %s\n" file err.location.line_start
        (err.location.col_start + 1)
        severity err.code err.message)
    errors;
  !has_errors

let print_midnight_diagnostic (diag : Cabol_midnight.Midnight_ir.diagnostic) =
  let severity = Cabol_midnight.Midnight_ir.severity_to_string diag.severity in
  let loc = diag.loc in
  if loc.line_start > 0 then
    Printf.eprintf "%s:%d:%d: %s: [%s] %s\n" loc.filename loc.line_start
      (loc.col_start + 1)
      severity diag.code diag.message
  else
    Printf.eprintf "%s: [%s] %s\n" severity diag.code diag.message

let load_midnight_official_serializer_pin = function
  | None -> Ok None
  | Some path ->
      Cabol_midnight.Direct_zkir_emit.official_serializer_pin_from_file path
      |> Result.map Option.some

(** Supply explicit source declarations. The backend derives binding facts
    after optimization and carries occurrence locations on UPLC nodes. *)
let build_source_map_locs ~program
    ~synthetic_loc_map:(_ : (string * Cabol_common.Ast.loc) list) ~output_file :
    Cabol_backend.Backend_input.source_map_locs =
  let decl_locs, _ =
    Cabol_cps.Add_locations_enhanced.build_split_loc_map program
  in
  { loc_map = decl_locs; use_locs = []; use_site_names = []; output_file }
