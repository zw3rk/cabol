let ( let* ) = Result.bind

let obj = function `Assoc fields -> Ok fields | _ -> Error "object expected"
let list = function `List values -> Ok values | _ -> Error "list expected"
let field name fields =
  match List.assoc_opt name fields with
  | Some value -> Ok value
  | None -> Error ("missing " ^ name)

let strict allowed fields =
  let names = List.map fst fields in
  if List.length names <> List.length (List.sort_uniq String.compare names)
  then Error "duplicate object key"
  else match List.find_opt (fun (name, _) -> not (List.mem name allowed)) fields with
    | Some (name, _) -> Error ("unknown field " ^ name)
    | None -> Ok ()

module Result_ext = struct
  let map_list f values =
    let rec loop acc = function
      | [] -> Ok (List.rev acc)
      | value :: rest ->
          let* result = f value in
          loop (result :: acc) rest
    in
    loop [] values
end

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

let path_key n = Wire.path_to_string n.Wire.path
let same_span a b = a.Wire.start_byte = b.Wire.start_byte && a.Wire.end_byte = b.Wire.end_byte && a.Wire.ghost = b.Wire.ghost

let check_edges host =
  let by_path = Hashtbl.create (List.length host.Wire.nodes) in
  let duplicate = ref None in
  List.iter (fun (syntax : Wire.syntax_node) ->
    let key = path_key syntax.Wire.node in
    if Hashtbl.mem by_path key then duplicate := Some key
    else Hashtbl.add by_path key syntax.Wire.node)
    host.Wire.nodes;
  match !duplicate with
  | Some key -> Error ("duplicate syntax node " ^ key)
  | None ->
      let expected_child parent edge =
        let path = parent.Wire.path @ [edge] in
        match Hashtbl.find_opt by_path (String.concat "/" (List.map Wire.edge_to_string path)) with
        | None -> None
        | Some child -> Some (Identity.node_id ~host:child.Wire.host child.Wire.path
                                ~constructor:child.Wire.constructor child.Wire.span)
      in
      let rec check_nodes = function
        | [] -> Ok ()
        | (syntax : Wire.syntax_node) :: rest ->
            let seen = Hashtbl.create 7 in
            let rec check_children = function
              | [] -> check_nodes rest
              | (edge, child_id) :: children ->
                  let ek = Wire.edge_to_string edge in
                  if Hashtbl.mem seen ek then Error ("duplicate child edge " ^ ek)
                  else (Hashtbl.add seen ek (); match expected_child syntax.Wire.node edge with
                    | Some expected when expected = child_id -> check_children children
                    | Some _ -> Error "child identity mismatch"
                    | None -> Error "child edge points to a missing node")
            in check_children syntax.Wire.children
      in check_nodes host.Wire.nodes

let check_ref ~source ~host by_path (n : Wire.node_ref) =
  if n.Wire.host <> host.Wire.host_id then Error "reference host mismatch"
  else if n.Wire.span.Wire.start_byte < 0 || n.Wire.span.Wire.end_byte > source.Wire.bytes
  then Error "reference span outside source"
  else match Hashtbl.find_opt by_path (path_key n) with
    | None -> Error "orphan node reference"
    | Some expected when expected.Wire.constructor = n.Wire.constructor && same_span expected.Wire.span n.Wire.span -> Ok ()
    | Some _ -> Error "node reference facts mismatch"

(* Decode and validate the complete self-contained graph of a host.  This is
   deliberately independent of source selection: a bundle is one schema
   object containing many hosts, and an unselected host cannot be a way to
   hide malformed references or duplicate identities. *)
let check_host_integrity (host : Wire.host) =
  let source = host.Wire.source in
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
  let by_path = Hashtbl.create (List.length host.Wire.nodes) in
  List.iter (fun (syntax : Wire.syntax_node) ->
    Hashtbl.replace by_path (path_key syntax.Wire.node) syntax.Wire.node)
    host.Wire.nodes;
  let* _ = Result_ext.map_list (fun (syntax : Wire.syntax_node) ->
    let* () = check_ref ~source ~host by_path syntax.Wire.node in
    Result_ext.map_list
      (fun (_edge, child) ->
         if List.exists
           (fun (s : Wire.syntax_node) ->
              Identity.node_id ~host:s.Wire.node.Wire.host s.Wire.node.Wire.path
                ~constructor:s.Wire.node.Wire.constructor s.Wire.node.Wire.span = child)
           host.Wire.nodes
         then Ok () else Error "orphan child id")
      syntax.Wire.children)
    host.Wire.nodes
  in
  let occurrence_ids = Hashtbl.create (List.length host.Wire.occurrences) in
  let* _ = Result_ext.map_list (fun (occ : Wire.pattern_occurrence) ->
    if Hashtbl.mem occurrence_ids occ.Wire.id then Error "duplicate occurrence id"
    else begin
      Hashtbl.add occurrence_ids occ.Wire.id ();
      check_ref ~source ~host by_path occ.Wire.node
    end)
    host.Wire.occurrences
  in
  let declaration_ids = Hashtbl.create (List.length host.Wire.declarations) in
  let check_refs refs =
    let* _ = Result_ext.map_list (fun n -> check_ref ~source ~host by_path n) refs in
    Ok ()
  in
  let* _ = Result_ext.map_list (fun (d : Wire.declaration) ->
    if String.length d.Wire.id <> 64 || Hashtbl.mem declaration_ids d.Wire.id
    then Error "duplicate or invalid declaration id"
    else begin
      Hashtbl.add declaration_ids d.Wire.id ();
      let* () = match d.Wire.origin with
        | Wire.Source x ->
            let* () = check_ref ~source ~host by_path x.owner_node in
            check_refs x.name_occurrences
        | Wire.Imported_signature _ -> Ok ()
      in
      match d.Wire.declared_type with
      | None -> Ok ()
      | Some n -> check_ref ~source ~host by_path n
    end)
    host.Wire.declarations
  in
  let obligation_ids = Hashtbl.create (List.length host.Wire.obligations) in
  let* _ = Result_ext.map_list (fun (o : Wire.obligation) ->
    if Hashtbl.mem obligation_ids o.Wire.id then Error "duplicate obligation id"
    else begin
      Hashtbl.add obligation_ids o.Wire.id ();
      check_ref ~source ~host by_path o.Wire.node
    end)
    host.Wire.obligations
  in
  let* _ = Result_ext.map_list (fun (occ : Wire.pattern_occurrence) ->
    if Hashtbl.mem declaration_ids occ.Wire.logical_binding then Ok ()
    else Error "orphan logical binding") host.Wire.occurrences
  in
  let check_resolution = function
    | Wire.Needs_context {context_obligation} ->
        if Hashtbl.mem obligation_ids context_obligation then Ok ()
        else Error "orphan context obligation"
    | Wire.Needs_value {expression;references} ->
        let* () = check_ref ~source ~host by_path expression in
        let rec check_references = function
          | [] -> Ok ()
          | reference :: rest ->
              if not (Hashtbl.mem declaration_ids reference)
              then Error "orphan resolution reference"
              else check_references rest
        in
        check_references references
    | Wire.Analysis_blocker {occurrence;_} ->
        check_ref ~source ~host by_path occurrence
  in
  let app_ids = Hashtbl.create (List.length host.Wire.applications) in
  let* _ = Result_ext.map_list (fun (a : Wire.application) ->
    let app_key = path_key a.Wire.node in
    if Hashtbl.mem app_ids app_key then Error "duplicate application node"
    else begin
      Hashtbl.add app_ids app_key ();
      let* () = check_ref ~source ~host by_path a.Wire.node in
      let* () = check_ref ~source ~host by_path a.Wire.callee in
      let* _ = Result_ext.map_list
        (fun (arg : Wire.argument) ->
           check_ref ~source ~host by_path arg.Wire.expression)
        a.Wire.arguments
      in
      let positions = List.map (fun (arg : Wire.argument) -> arg.Wire.position)
          a.Wire.arguments in
      if positions <> List.init (List.length positions) (fun i -> i)
      then Error "non-contiguous argument positions"
      else check_resolution a.Wire.callee_resolution
    end)
    host.Wire.applications
  in
  Ok ()

let check ~source ~report =
  let* root = obj report in
  let* () = strict ["schema";"hosts"] root in
  let* () = match List.assoc_opt "schema" root with Some (`String "host-evidence-bundle-v1") -> Ok () | _ -> Error "invalid bundle schema" in
  let* host_jsons = match List.assoc_opt "hosts" root with Some (`List xs) -> Ok xs | _ -> Error "missing hosts" in
  let* parsed_hosts = Result_ext.map_list Wire.host_of_json host_jsons in
  let seen_hosts = Hashtbl.create (List.length parsed_hosts) in
  let* _ = Result_ext.map_list (fun (h : Wire.host) -> if h.Wire.schema <> "host-evidence-v1" then Error "invalid host schema" else if Hashtbl.mem seen_hosts h.Wire.host_id then Error "duplicate host id" else (Hashtbl.add seen_hosts h.Wire.host_id (); Ok ())) parsed_hosts in
  let* _ = Result_ext.map_list check_host_integrity parsed_hosts in
  let* host = supplied_host ~source report in
  let* () = if host.Wire.schema = "host-evidence-v1" then Ok () else Error "invalid host schema" in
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
  let by_path = Hashtbl.create (List.length host.Wire.nodes) in
  List.iter (fun (syntax : Wire.syntax_node) -> Hashtbl.replace by_path (path_key syntax.Wire.node) syntax.Wire.node) host.Wire.nodes;
  let* _ = Result_ext.map_list (fun (syntax : Wire.syntax_node) ->
    let* () = check_ref ~source ~host by_path syntax.Wire.node in
    Result_ext.map_list (fun (_edge, child) -> if List.exists (fun (s:Wire.syntax_node) -> Identity.node_id ~host:s.Wire.node.Wire.host s.Wire.node.Wire.path ~constructor:s.Wire.node.Wire.constructor s.Wire.node.Wire.span = child) host.Wire.nodes then Ok () else Error "orphan child id") syntax.Wire.children) host.Wire.nodes in
  let occurrence_ids = Hashtbl.create (List.length host.Wire.occurrences) in
  let* _ = Result_ext.map_list (fun (occ : Wire.pattern_occurrence) ->
    if Hashtbl.mem occurrence_ids occ.Wire.id then Error "duplicate occurrence id"
    else begin
      Hashtbl.add occurrence_ids occ.Wire.id ();
      check_ref ~source ~host by_path occ.Wire.node
    end)
    host.Wire.occurrences in
  let declaration_ids = Hashtbl.create (List.length host.Wire.declarations) in
  let check_refs refs =
    let* _ = Result_ext.map_list (fun n -> check_ref ~source ~host by_path n) refs in
    Ok ()
  in
  let* _ = Result_ext.map_list (fun (d : Wire.declaration) ->
    if String.length d.Wire.id <> 64 || Hashtbl.mem declaration_ids d.Wire.id then Error "duplicate or invalid declaration id"
    else begin
      Hashtbl.add declaration_ids d.Wire.id ();
      let* () = match d.Wire.origin with
        | Wire.Source x ->
            let* () = check_ref ~source ~host by_path x.owner_node in
            check_refs x.name_occurrences
        | Wire.Imported_signature _ -> Ok ()
      in
      match d.Wire.declared_type with
      | None -> Ok ()
      | Some n -> check_ref ~source ~host by_path n
    end)
    host.Wire.declarations in
  let obligation_ids = Hashtbl.create (List.length host.Wire.obligations) in
  let* _ = Result_ext.map_list (fun (o : Wire.obligation) ->
    if Hashtbl.mem obligation_ids o.Wire.id then Error "duplicate obligation id"
    else begin
      Hashtbl.add obligation_ids o.Wire.id ();
      check_ref ~source ~host by_path o.Wire.node
    end)
    host.Wire.obligations in
  let* _ = Result_ext.map_list (fun (occ : Wire.pattern_occurrence) ->
    if Hashtbl.mem declaration_ids occ.Wire.logical_binding then Ok ()
    else Error "orphan logical binding")
    host.Wire.occurrences in
  let check_resolution = function
    | Wire.Needs_context {context_obligation} ->
        if Hashtbl.mem obligation_ids context_obligation then Ok ()
        else Error "orphan context obligation"
    | Wire.Needs_value {expression;references} ->
        let* () = check_ref ~source ~host by_path expression in
        let rec check_references = function
          | [] -> Ok ()
          | reference :: rest ->
              if not (Hashtbl.mem declaration_ids reference)
              then Error "orphan resolution reference"
              else check_references rest
        in
        check_references references
    | Wire.Analysis_blocker {occurrence;_} ->
        check_ref ~source ~host by_path occurrence
  in
  let app_ids = Hashtbl.create (List.length host.Wire.applications) in
  let* _ =
    Result_ext.map_list
      (fun (a : Wire.application) ->
        let app_key = path_key a.Wire.node in
        if Hashtbl.mem app_ids app_key then Error "duplicate application node"
        else begin
          Hashtbl.add app_ids app_key ();
          let* () = check_ref ~source ~host by_path a.Wire.node in
          let* () = check_ref ~source ~host by_path a.Wire.callee in
          let* arguments =
            Result_ext.map_list
            (fun (arg : Wire.argument) ->
              check_ref ~source ~host by_path arg.Wire.expression)
            a.Wire.arguments
          in
          let positions = List.map (fun (arg : Wire.argument) -> arg.Wire.position)
              a.Wire.arguments in
          if positions <> List.init (List.length positions) (fun i -> i)
          then Error "non-contiguous argument positions"
          else
            let* () = check_resolution a.Wire.callee_resolution in
            Ok arguments
        end)
      host.Wire.applications
  in
  let root = Filename.concat
      (Sys.getenv_opt "HOST_EVIDENCE_SOURCE_ROOT" |> Option.value ~default:".")
      source.Wire.repo_path in
  let raw = Source_coverage.parse_and_count ~path:root in
  if List.length host.Wire.applications <> raw.Source_coverage.applications
  then Error (Printf.sprintf "source application coverage mismatch supplied=%d raw=%d"
                (List.length host.Wire.applications) raw.Source_coverage.applications)
  else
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
