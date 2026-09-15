let ( let* ) = Result.bind

let obj = function `Assoc fields -> Ok fields | _ -> Error "object expected"
let list = function `List values -> Ok values | _ -> Error "list expected"
let field name fields =
  match List.assoc_opt name fields with
  | Some value -> Ok value
  | None -> Error ("missing " ^ name)

let supplied_host ~source report =
  let* root = obj report in
  let* hosts = field "hosts" root in
  let* hosts = list hosts in
  let rec find = function
    | [] -> Error "no host"
    | host_json :: rest ->
        let* fields = obj host_json in
        let* source_json = field "source" fields in
        let* source_fields = obj source_json in
        (match List.assoc_opt "repo_path" source_fields with
         | Some (`String path) when path = source.Wire.repo_path ->
             Wire.host_of_json host_json
         | _ -> find rest)
  in
  find hosts

let check_source_identity source host =
  if host.Wire.source <> source then Error "trusted source mismatch"
  else if host.Wire.host_id <> Identity.host_id source then Error "host identity mismatch"
  else Ok ()

let check_node_id host node =
  if node.Wire.host <> host.Wire.host_id then Error "node belongs to another host"
  else Ok ()

let check_edges host =
  let by_path = Hashtbl.create (List.length host.Wire.nodes) in
  List.iter (fun (syntax : Wire.syntax_node) ->
    Hashtbl.replace by_path (Wire.path_to_string syntax.Wire.node.Wire.path) syntax.Wire.node)
    host.Wire.nodes;
  let expected_child parent edge =
    let path = parent.Wire.path @ [edge] in
    match Hashtbl.find_opt by_path (Wire.path_to_string path) with
    | None -> None
    | Some child -> Some (Identity.node_id ~host:child.Wire.host child.Wire.path
                            ~constructor:child.Wire.constructor child.Wire.span)
  in
  let rec check_nodes = function
    | [] -> Ok ()
    | (syntax : Wire.syntax_node) :: rest ->
        let rec check_children = function
          | [] -> check_nodes rest
          | (edge, child_id) :: children ->
              (match expected_child syntax.Wire.node edge with
               | Some expected when expected = child_id -> check_children children
               | Some _ -> Error "child identity mismatch"
               | None -> Error "child edge points to a missing node")
        in
        check_children syntax.Wire.children
  in
  check_nodes host.Wire.nodes

let check ~source ~report =
  let* host = supplied_host ~source report in
  let* () = check_source_identity source host in
  let* () =
    let rec loop = function
      | [] -> Ok ()
      | (syntax : Wire.syntax_node) :: rest ->
          let* () = check_node_id host syntax.Wire.node in
          loop rest
    in
    loop host.Wire.nodes
  in
  let* () = check_edges host in
  let root = Filename.concat
      (Sys.getenv_opt "HOST_EVIDENCE_SOURCE_ROOT" |> Option.value ~default:".")
      source.Wire.repo_path in
  let raw = Source_coverage.parse_and_count ~path:root in
  let supplied_constructors = Hashtbl.create 97 in
  List.iter (fun (syntax : Wire.syntax_node) ->
    let key = syntax.Wire.node.Wire.constructor in
    Hashtbl.replace supplied_constructors key
      (1 + Option.value ~default:0 (Hashtbl.find_opt supplied_constructors key)))
    host.Wire.nodes;
  let raw_constructors = List.sort compare raw.Source_coverage.constructors in
  let supplied_raw = List.map (fun (name, _count) ->
    (name, Option.value ~default:0 (Hashtbl.find_opt supplied_constructors name)))
      raw_constructors in
  if supplied_raw <> raw_constructors
  then Error (Printf.sprintf "source syntax coverage mismatch supplied=%s raw=%s"
                (String.concat ";" (List.map (fun (n,c) -> n ^ "=" ^ string_of_int c) supplied_raw))
                (String.concat ";" (List.map (fun (n,c) -> n ^ "=" ^ string_of_int c) raw_constructors)))
  else
    let supplied_sites = List.map (fun (occ : Wire.pattern_occurrence) ->
      (occ.Wire.name, occ.Wire.node.Wire.span.Wire.start_byte,
       occ.Wire.node.Wire.span.Wire.end_byte)) host.Wire.occurrences
    in
    let supplied_sites = List.sort compare supplied_sites in
    let raw_sites = List.sort compare raw.Source_coverage.binder_sites in
    if supplied_sites <> raw_sites then Error (Printf.sprintf "source binder coverage mismatch supplied=%s raw=%s"
      (String.concat ";" (List.map (fun (n,a,b) -> Printf.sprintf "%s@%d-%d" n a b) supplied_sites))
      (String.concat ";" (List.map (fun (n,a,b) -> Printf.sprintf "%s@%d-%d" n a b) raw_sites)))
    else Ok ()
