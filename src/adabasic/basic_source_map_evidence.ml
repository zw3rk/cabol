(** Exact source-map evidence projection shared by the residual routes. *)

module Common_ast = Cabol_common.Ast
module Source_map = Cabol_backend.Source_map_v3_reader

type location = string * Common_ast.loc

let normalize_source_path path =
  let path =
    String.map (fun character -> if character = '\\' then '/' else character) path
  in
  let rec remove_leading_components path =
    if String.length path >= 2 && String.sub path 0 2 = "./" then
      remove_leading_components (String.sub path 2 (String.length path - 2))
    else path
  in
  remove_leading_components path

let source_location_is_valid (loc : Common_ast.loc) =
  String.trim (normalize_source_path loc.filename) <> ""
  && loc.line_start >= 1
  && loc.col_start >= 0

let source_map_mapping_joins
    (mapping : Source_map.named_mapping)
    (name, (loc : Common_ast.loc)) =
  source_location_is_valid loc
  && String.equal mapping.name name
  && String.equal (normalize_source_path mapping.source)
       (normalize_source_path loc.filename)
  && mapping.original_line = loc.line_start - 1
  && mapping.original_column = loc.col_start

let stable_unique values =
  let rec loop seen = function
    | [] -> []
    | value :: rest when List.mem value seen -> loop seen rest
    | value :: rest -> value :: loop (value :: seen) rest
  in
  loop [] values

let project ~source_map ~use_site_names ~loc_map =
  match source_map with
  | None -> [], []
  | Some map ->
      (match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
       | Error _ -> [], []
       | Ok decoded ->
           let choose_location name =
             List.find_opt
               (fun (candidate_name, loc) ->
                 String.equal candidate_name name
                 && List.exists
                      (fun mapping ->
                        source_map_mapping_joins mapping (name, loc))
                      decoded.named_mappings)
               loc_map
           in
           let rec collect names generated_names matched_locations =
             match names with
             | [] -> List.rev generated_names, List.rev matched_locations
             | name :: rest ->
                 (match choose_location name with
                  | None -> collect rest generated_names matched_locations
                  | Some location ->
                      collect rest (name :: generated_names)
                        (location :: matched_locations))
           in
           collect (stable_unique use_site_names) [] [])
