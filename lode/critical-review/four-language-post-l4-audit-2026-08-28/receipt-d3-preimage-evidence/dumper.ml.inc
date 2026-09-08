(* Opt-in private diagnostic for SYNTHETIC UNIT FIXTURES. No runtime vectors.
   Original implementation, six source files, suite and assertions are unchanged.
   Typed append arguments are retained separately from serialized bytes. *)
module Private_d3_diagnostic = struct
  let str s = `String s
  let hex s =
    String.to_seq s |> Seq.map (fun c -> Printf.sprintf "%02x" (Char.code c))
    |> List.of_seq |> String.concat ""
  let digest = Sha256_hex.to_string
  let write path bytes = Out_channel.with_open_bin path (fun ch -> output_string ch bytes)
  let json path value = write path (Yojson.Safe.pretty_to_string value ^ "\n")
  let equal label left right = if left <> right then failwith ("diagnostic mismatch: " ^ label)
  let generation_digest g = digest (R2.Generation.sha256 g)
  let binding generation id vector_sha =
    ["generation_sha256", str (generation_digest generation);
     "vector_id", str (R3.Vector_id.to_string id);
     "vector_sha256", str (digest vector_sha)]
  let tool_binding t = binding (R4.Tool.generation t) (R4.Tool.vector_id t) (R4.Tool.vector_sha256 t)
  let dump directory accepted =
    Unix.mkdir directory 0o700;
    let records = ref [] and leaves = ref [] and bindings = ref [] in
    let preimage name accessor expected (bytes, fields) =
      let actual = Cabol_common.Sha256.hex_string bytes in
      equal (name ^ " actual typed digest") (digest expected) actual;
      write (Filename.concat directory (name ^ ".bin")) bytes;
      let fields_json = List.map (fun (tag,value) -> `Assoc [
          "tag",str tag; "value",str value; "tag_hex",str (hex tag);
          "value_hex",str (hex value); "tag_length",`Int (String.length tag);
          "value_length",`Int (String.length value)]) fields in
      let domain = String.sub bytes 0 (String.index bytes '\000' + 1) in
      let record = `Assoc ["name",str name; "accessor",str accessor;
          "typed_sha256",str (digest expected); "ocaml_sha256",str actual;
          "length",`Int (String.length bytes); "domain_hex",str (hex domain);
          "typed_append_fields",`List fields_json] in
      json (Filename.concat directory (name ^ ".typed.json")) record;
      records := record :: !records
    in
    let leaf name bytes length sha extra =
      equal (name ^ " length") length (Bytes.length bytes);
      equal (name ^ " digest") (digest sha) (Cabol_common.Sha256.hex_bytes bytes);
      let file = "leaf-" ^ name ^ ".bin" in
      write (Filename.concat directory file) (Bytes.to_string bytes);
      leaves := `Assoc (["name",str name; "file",str file;
        "length",`Int length; "sha256",str (digest sha)] @ extra) :: !leaves
    in
    let receipt = D3_input.Accepted.artifact_receipt accepted in
    let complete = D3_input.Accepted.retained_vectors accepted in
    let facts = D3_input.Accepted.r4_facts accepted in
    let authority = R2.Accepted.authority receipt in
    let profile = authority.profile in
    let profile_copy = Diag_P.canonical_profile_transcript
      (Route_authority.identity authority) profile.profile_source_suffix
      profile.profile_cases profile.profile_template profile.profile_template.template_slots
      profile.profile_publication profile.profile_exit_policy.exit_entries profile.profile_capabilities in
    equal "profile actual payload bytes" (Bytes.to_string (Route_authority.profile_payload authority)) (fst profile_copy);
    preimage "profile" "Route_profile_d1.profile_sha256" (P.profile_sha256 authority) profile_copy;
    let g = R2.Accepted.generation receipt in
    let gb = R2.Generation.exact_bytes g in
    leaf "generation" gb (Bytes.length gb) (R2.Generation.sha256 g) [];
    let candidate = receipt.R2.r2_candidate in
    let file role f = leaf role (R2.File_fact.bytes f) (R2.File_fact.length f)
      (R2.File_fact.sha256 f) ["path",str (R2.File_fact.path f);
      "generation_sha256",str (generation_digest (R2.File_fact.generation f))] in
    file "source" (R2.Accepted.source receipt);
    file "invalid-source" (R2.Invalid_source.file (R2.Accepted.invalid_source receipt));
    file "pretty-uplc" (R2.Accepted.pretty_uplc receipt);
    file "compact-uplc" (R2.Accepted.compact_uplc receipt);
    file "source-map" (R2.Accepted.source_map receipt);
    file "fingerprint" (R2.Accepted.fingerprint receipt);
    Option.iter (file "blueprint") (R2.Optional_file.file (R2.Accepted.blueprint receipt));
    preimage "r2-candidate" "private retained candidate.candidate_group_sha256"
      candidate.candidate_group_sha256
      (Diag_R2.group_digest g candidate.candidate_source candidate.candidate_invalid_source
        candidate.candidate_pretty_uplc candidate.candidate_compact_uplc
        candidate.candidate_source_map candidate.candidate_fingerprint candidate.candidate_blueprint);
    preimage "r2-accepted" "R2.Accepted.group_sha256" (R2.Accepted.group_sha256 receipt)
      (Diag_R2.accepted_group_digest authority candidate);
    preimage "r3-set" "R3.Complete_set.sha256" (R3.Complete_set.sha256 complete)
      (Diag_R3.complete_digest receipt (R3.Complete_set.vectors complete));
    Array.iter (fun fact ->
      let v = R4.Accepted.vector fact in
      let id = R3.Vector_id.to_string (R3.Vector.id v) in
      let exact role value = leaf (id ^ "-" ^ role) (R3.Exact_bytes.bytes value)
        (R3.Exact_bytes.length value) (R3.Exact_bytes.sha256 value)
        ["generation_sha256",str (generation_digest (R3.Exact_bytes.generation value));
         "vector_id",str (R3.Vector_id.to_string (R3.Exact_bytes.vector_id value));
         "role",str (match R3.Exact_bytes.role value with R3.Retained_input -> "retained-input" | R3.Script_context -> "script-context")] in
      exact "input" (R3.Vector.input v); exact "context" (R3.Vector.context v);
      preimage ("r3-" ^ id) "R3.Vector.sha256" (R3.Vector.sha256 v)
        (Diag_R3.vector_digest (R3.Vector.artifact_receipt v) (R3.Vector.id v)
          (R3.Vector.purpose v) (R3.Vector.route_profile_id v) (R3.Vector.input v)
          (R3.Vector.context v) (R3.Vector.expected v) (R3.Vector.actual v) (R3.Vector.tool v));
      let cost = R4.Accepted.cost fact in
      let serializations = [R4.Accepted.raw_flat fact; R4.Accepted.validated_flat fact; R4.Accepted.double_cbor fact] in
      List.iter (fun s ->
        let role = R4.serialization_role_tag (R4.Serialization.role s) in
        Option.iter (fun bytes -> leaf (id ^ "-" ^ role) bytes
          (Option.get (R4.Serialization.length s)) (Option.get (R4.Serialization.sha256 s))
          (binding (R4.Serialization.generation s) (R4.Serialization.vector_id s)
            (R4.Serialization.vector_sha256 s))) (R4.Serialization.bytes s)) serializations;
      let t = R3.Vector.tool v in
      bindings := `Assoc ["vector_id",str id;
        "r3_tool",`Assoc ["generation_sha256",str (generation_digest (R3.Tool.generation t));
          "vector_id",str (R3.Vector_id.to_string (R3.Tool.vector_id t))];
        "cost",`Assoc (binding (R4.Cost.generation cost) (R4.Cost.vector_id cost) (R4.Cost.vector_sha256 cost));
        "cost_tool",`Assoc (tool_binding (R4.Cost.tool cost));
        "serialization_tools",`List (List.map (fun s -> `Assoc (tool_binding (R4.Serialization.tool s))) serializations)] :: !bindings;
      preimage ("r4-" ^ id) "R4.Accepted.sha256" (R4.Accepted.sha256 fact)
        (Diag_R4.receipt_digest v cost (R4.Accepted.raw_flat fact)
          (R4.Accepted.validated_flat fact) (R4.Accepted.double_cbor fact))) facts;
    (* The cost-model bytes are a source-level synthetic fixture input; the
       typed cost retains their digest only. Retain and label them explicitly. *)
    let model = Bytes.of_string "r4-cost-model" in
    leaf "synthetic-cost-model-source-input" model (Bytes.length model)
      (Option.get (R4.Cost.cost_model_sha256 (R4.Accepted.cost facts.(0))))
      ["provenance",str "literal default input in unchanged receipt_r4_test_seam.ml.inc; not runtime model bytes"];
    preimage "d3" "D3_input.Accepted.fact_root" (D3_input.Accepted.fact_root accepted)
      (Diag_D3.fact_root receipt complete facts);
    json (Filename.concat directory "manifest.json") (`Assoc [
      "fixture_kind",str "synthetic unit fixture; no runtime or ledger evidence";
      "root",str (digest (D3_input.Accepted.fact_root accepted));
      "preimages",`List (List.rev !records); "leaves",`List (List.rev !leaves);
      "typed_bindings",`List (List.rev !bindings)]);
    Printf.printf "DIAG %s: %d typed preimages matched, root %s\n%!" directory
      (List.length !records) (digest (D3_input.Accepted.fact_root accepted))

  let run directory =
    let receipt, vectors, complete = complete_r3 "fc01" in
    let facts = r4_facts vectors in
    let capture name facts = dump (Filename.concat directory name) (ok_d3_input receipt complete facts) in
    capture "baseline" facts;
    let same_r, same_v, same_c = complete_r3 "fc01" in
    dump (Filename.concat directory "identical") (ok_d3_input same_r same_c (r4_facts same_v));
    capture "reversed" (Array.init (Array.length facts) (fun i -> facts.(Array.length facts-i-1)));
    let changed = Array.copy facts in
    changed.(0) <- ok_r4_bundle ~cost:(ok_r4_cost ~cpu:(Some "123457") vectors.(0) ()) vectors.(0);
    capture "changed-r4" changed
end

let () = match Sys.getenv_opt "CABOL_D3_DIAG_DIR" with
  | None -> ()
  | Some directory -> Private_d3_diagnostic.run directory
