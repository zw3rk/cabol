open OUnit2

module R = Route_profile_d1_internal
module P = Route_profile_d1

type slot_desc = string * R.direction * R.path_policy * int * string option
type token_desc = Fixed_desc of string | Slot_desc of string

let some = Option.get

let nominal parser value = some (parser value)

let zero_digest = nominal Sha256_hex.of_string (String.make 64 '0')

let identity ?(language_id = "pascard") ?(language_version = "0.1.0-rc1")
    ?(cell_id = "native-showcase") ?(purpose = "spending") ?specialization_id
    route_id operation digest =
  { language_id = nominal Language_id.of_string language_id;
    language_version = nominal Language_version.of_string language_version;
    route_profile_id = nominal Route_profile_id.of_string route_id;
    cell_id = nominal Cell_id.of_string cell_id;
    purpose = nominal Purpose.of_string purpose;
    operation = nominal Operation.of_string operation;
    specialization_id = Option.map (nominal Specialization_id.of_string) specialization_id;
    route_profile_sha256 = digest }

let slot_from_desc digest (slot_id, direction, path_policy, cardinality, output_leaf) =
  R.make_slot digest (nominal R.Slot_id.of_string slot_id) direction path_policy cardinality output_leaf

let token_from_desc digest slots = function
  | Fixed_desc value -> R.Fixed value
  | Slot_desc slot_id ->
      (match Array.find_opt
               (fun slot -> R.Slot_id.to_string (R.Slot.id slot) = slot_id)
               slots with
       | Some slot -> R.Slot slot
       | None ->
           R.Slot
             (R.make_slot digest (nominal R.Slot_id.of_string slot_id)
                (R.Input R.Runtime_arguments) R.Whole_token 1 None))

let seal ?stored_digest ?language_id ?language_version ?cell_id ?purpose
    ?specialization_id ~route_id ~operation ~suffix ~cases ~slots ~tokens ~publication ~exits () =
  let raw_identity = identity ?language_id ?language_version ?cell_id ?purpose
      ?specialization_id route_id operation zero_digest in
  let raw_slots = Array.of_list (List.map (slot_from_desc zero_digest) slots) in
  let raw_tokens = Array.of_list (List.map (token_from_desc zero_digest raw_slots) tokens) in
  let transcript =
    R.profile_digest_for raw_identity suffix
      cases raw_slots raw_tokens publication exits
  in
  let computed_digest = nominal Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes transcript) in
  let digest = match stored_digest with Some value -> value | None -> computed_digest in
  let checked_identity = { raw_identity with route_profile_sha256 = digest } in
  let checked_slots = Array.map (fun slot -> { slot with R.slot_profile_digest = computed_digest }) raw_slots in
  let checked_tokens = Array.map (function
      | R.Fixed value -> R.Fixed value
      | R.Slot slot ->
          R.Slot
            (match Array.find_opt
                     (fun candidate -> R.Slot_id.equal (R.Slot.id candidate) (R.Slot.id slot))
                     checked_slots with
             | Some candidate -> candidate
             | None -> { slot with R.slot_profile_digest = computed_digest })) raw_tokens
  in
  match R.make_profile checked_identity suffix
          cases checked_slots checked_tokens publication exits with
  | Error _ -> Error ()
  | Ok profile -> Ok ({ authority_identity = checked_identity; profile }, computed_digest, transcript)

let compile_profile ?stored_digest ?language_id ?language_version ?cell_id ?purpose
    ?specialization_id ?(route_id = "pascard.d1.compile") ?(operation = "compile")
    ?(cases = [ R.Positive; R.Negative; R.Invalid ])
    ?(exits = [ 1, R.Controlled_reject; 0, R.Success; 2, R.Evidence_error ])
    ?(tokens = [
    Fixed_desc "tool"; Fixed_desc "contract"; Fixed_desc "compile";
    Fixed_desc "--validator"; Fixed_desc "Vesting"; Fixed_desc "--source";
    Slot_desc "source"; Fixed_desc "--out"; Slot_desc "uplc";
    Fixed_desc "--map"; Slot_desc "map" ]) () =
  seal ?stored_digest ?language_id ?language_version ?cell_id ?purpose
    ?specialization_id ~route_id ~operation
    ~suffix:".pascard"
    ~cases ~exits
    ~slots:[
      "source", R.Input R.Case_source, R.Case_source_path, 1, None;
      "uplc", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "out.uplc";
      "map", R.Output (R.Artifact_output R.Source_map), R.Private_route_output, 1, Some "out.map" ]
    ~tokens ~publication:R.Atomic_outputs ()

let eval_profile () =
  seal ~route_id:"pascard.d1.eval" ~operation:"eval" ~suffix:".pascard"
    ~cases:[ R.Positive; R.Invalid ]
    ~slots:[
      "source", R.Input R.Case_source, R.Case_source_path, 1, None;
      "fixture", R.Input R.Runtime_fixture, R.Whole_token, 1, None ]
    ~tokens:[
      Fixed_desc "tool"; Fixed_desc "--native"; Fixed_desc "bounded-auth";
      Fixed_desc "eval"; Slot_desc "source"; Fixed_desc "--fixture"; Slot_desc "fixture" ]
    ~publication:R.No_publication
    ~exits:[ 1, R.Controlled_reject; 0, R.Success ] ()

let arguments_profile () =
  seal ~route_id:"pascard.d1.arguments" ~operation:"version" ~suffix:".pascard"
    ~cases:[ R.Positive ]
    ~slots:[ "args", R.Input R.Runtime_arguments, R.Whole_token, 2, None ]
    ~tokens:[ Fixed_desc "tool"; Fixed_desc "--args"; Slot_desc "args" ]
    ~publication:R.No_publication ~exits:[ 0, R.Success ] ()

let authority result =
  match result with
  | Ok (value, _, _) -> value
  | Error () -> assert_failure "synthetic route profile was rejected"

let digest result =
  match result with
  | Ok (_, digest, _) -> Sha256_hex.to_string digest
  | Error () -> assert_failure "synthetic route profile has no digest"

let expect_rejected result =
  match result with
  | Error () -> ()
  | Ok _ -> assert_failure "invalid synthetic route profile was accepted"

let profile_slots authority =
  Route_profile_d1.Template.slots (Route_profile_d1.template authority)

let assert_changed message left right =
  assert_bool message (left <> right)

let u64_at bytes offset =
  if offset < 0 || offset + 8 > Bytes.length bytes then None
  else
    let value = ref 0L in
    for index = 0 to 7 do
      value := Int64.logor (Int64.shift_left !value 8)
          (Int64.of_int (Char.code (Bytes.get bytes (offset + index))))
    done;
    if Int64.compare !value (Int64.of_int max_int) > 0 then None else Some (Int64.to_int !value)

let transcript_domain = "cabol.family.route-profile/v2\000"

let decode_transcript bytes =
  let domain_length = String.length transcript_domain in
  if Bytes.length bytes < domain_length
     || Bytes.sub_string bytes 0 domain_length <> transcript_domain then None
  else
    let rec parts offset acc =
      if offset = Bytes.length bytes then Some (List.rev acc)
      else
        match u64_at bytes offset with
        | None -> None
        | Some tag_length when tag_length = 0 || tag_length > Bytes.length bytes - offset - 8 -> None
        | Some tag_length ->
            let tag_offset = offset + 8 in
            let tag = Bytes.sub_string bytes tag_offset tag_length in
            let length_offset = tag_offset + tag_length in
            (match u64_at bytes length_offset with
             | None -> None
             | Some value_length
               when value_length > Bytes.length bytes - length_offset - 8 -> None
             | Some value_length ->
                 let value_offset = length_offset + 8 in
                 let value = Bytes.sub_string bytes value_offset value_length in
                 if String.contains tag '\000'
                    || not (String.for_all (fun c -> Char.code c >= 0x20 && Char.code c <> 0x7f) tag)
                 then None
                 else parts (value_offset + value_length) ((tag, value) :: acc))
    in
    parts domain_length []

let artifact_kind_tag = function
  | R.Uplc -> "uplc"
  | R.Compact_uplc -> "compact-uplc"
  | R.Source_map -> "source-map"
  | R.Fingerprint -> "fingerprint"
  | R.Blueprint -> "blueprint"
  | R.Flat -> "flat"
  | R.Double_cbor -> "double-cbor"

let capability_tag = function
  | R.Compile -> "compile"
  | R.Check -> "check"
  | R.Eval -> "eval"
  | R.Cost -> "cost"
  | R.Version -> "version"
  | R.Invalid_case -> "invalid-case"
  | R.File_input_capability kind -> "file-input:" ^ artifact_kind_tag kind
  | R.Runtime_fixture_capability -> "runtime-fixture"
  | R.Runtime_arguments_capability -> "runtime-arguments"
  | R.Artifact_output_capability kind -> "artifact-output:" ^ artifact_kind_tag kind

let direction_tag = function
  | R.Input R.Case_source -> "input:case-source"
  | R.Input (R.File_input kind) -> "input:file-input:" ^ artifact_kind_tag kind
  | R.Input R.Runtime_fixture -> "input:runtime-fixture"
  | R.Input R.Runtime_arguments -> "input:runtime-arguments"
  | R.Output (R.Artifact_output kind) -> "output:artifact:" ^ artifact_kind_tag kind

let path_policy_tag = function
  | R.Case_source_path -> "case-source-path"
  | R.Root_relative_input -> "root-relative-input"
  | R.Whole_token -> "whole-token"
  | R.Private_route_output -> "private-route-output-leaf-cwd"

let transcript_pairs authority =
  let identity = Route_authority.identity authority in
  let pairs = ref [
      "identity.language_id", Language_id.to_string (Identity.language_id identity);
      "identity.language_version", Language_version.to_string (Identity.language_version identity);
      "identity.route_profile_id", Route_profile_id.to_string (Identity.route_profile_id identity);
      "identity.cell_id", Cell_id.to_string (Identity.cell_id identity);
      "identity.purpose", Purpose.to_string (Identity.purpose identity);
      "identity.operation", Operation.to_string (Identity.operation identity);
    ] in
  pairs := !pairs @ [
      (match Identity.specialization_id identity with None -> "identity.specialization_id:none" | Some _ -> "identity.specialization_id:some"),
      (match Identity.specialization_id identity with None -> "" | Some value -> Specialization_id.to_string value);
      "source_suffix", P.Source_suffix.to_string (P.source_suffix authority)
    ];
  Array.iter (fun case_class ->
      pairs := !pairs @ ["case", match case_class with R.Invalid -> "invalid" | R.Negative -> "negative" | R.Positive -> "positive"])
    (P.case_classes authority);
  Array.iter (function
      | R.Fixed value -> pairs := !pairs @ ["template.fixed", value]
      | R.Slot slot -> pairs := !pairs @ ["template.slot", P.Slot_id.to_string (P.Slot.id slot)])
    (P.Template.tokens (P.template authority));
  Array.iter (fun slot ->
      pairs := !pairs @ [
        "slot.id", P.Slot_id.to_string (P.Slot.id slot);
        "slot.direction", direction_tag (P.Slot.direction slot);
        "slot.path-policy", path_policy_tag (P.Slot.path_policy slot);
        "slot.cardinality", string_of_int (P.Slot.exact_cardinality slot);
        (match P.Slot.output_leaf slot with None -> "slot.output-leaf:none" | Some _ -> "slot.output-leaf:some"),
        (match P.Slot.output_leaf slot with None -> "" | Some value -> value)
      ]) (P.Template.slots (P.template authority));
  pairs := !pairs @ ["publication", match P.publication authority with R.No_publication -> "none" | R.Atomic_outputs -> "atomic-outputs"];
  Array.iter (fun (status, disposition) ->
      pairs := !pairs @ ["exit.status", string_of_int status; "exit.disposition",
        match disposition with R.Success -> "success" | R.Controlled_reject -> "controlled-reject" | R.Evidence_error -> "evidence-error"])
    (P.Exit_policy.entries (P.exit_policy authority));
  Array.iter (fun capability -> pairs := !pairs @ ["capability", capability_tag capability]) (P.capabilities authority);
  !pairs

let test_independent_transcript_decoder _ =
  let profile = authority (compile_profile ()) in
  let payload = Route_authority.profile_payload profile in
  let decoded = match decode_transcript payload with Some value -> value | None -> assert_failure "compile transcript did not decode" in
  assert_equal (transcript_pairs profile) decoded;
  assert_equal 1 (List.length (List.filter (fun (tag, _) -> tag = "source_suffix") decoded));
  assert_equal 0 (List.length (List.filter (fun (tag, _) -> tag = "identity.route_profile_sha256") decoded));
  assert_equal None (decode_transcript (Bytes.sub payload 0 (Bytes.length payload - 1)));
  assert_equal None (decode_transcript (Bytes.cat payload (Bytes.of_string "x")));
  let bad_length = Bytes.copy payload in
  Bytes.set bad_length (String.length transcript_domain + 7) '\xff';
  assert_equal None (decode_transcript bad_length);
  let bad_value_length = Bytes.copy payload in
  let first_tag_length = String.length "identity.language_id" in
  Bytes.set bad_value_length (String.length transcript_domain + 8 + first_tag_length + 7) '\x04';
  assert_equal None (decode_transcript bad_value_length)

let test_fixed_profile_evidence _ =
  let result = compile_profile () in
  let profile = authority result in
  assert_equal ~msg:"compile transcript bytes" 1930 (Bytes.length (Route_authority.profile_payload profile));
  assert_equal ~msg:"compile transcript digest" "4c2828e3fc933d6ef8385a7e4e6fdddd98b8ab6c14e228f58754a7405c311789"
    (digest result);
  assert_equal ~msg:"compile payload hash" "4c2828e3fc933d6ef8385a7e4e6fdddd98b8ab6c14e228f58754a7405c311789"
    (Cabol_common.Sha256.hex_bytes (Route_authority.profile_payload profile));
  assert_equal ~msg:"case classes" [| R.Invalid; R.Negative; R.Positive |]
    (Route_profile_d1.case_classes profile);
  assert_equal ~msg:"capabilities" [| R.Artifact_output_capability R.Source_map;
                  R.Artifact_output_capability R.Uplc; R.Compile; R.Invalid_case |]
    (Route_profile_d1.capabilities profile);
  assert_equal ~msg:"publication" R.Atomic_outputs (Route_profile_d1.publication profile);
  assert_equal ~msg:"exit success" R.Success (R.Exit_policy.classify (Route_profile_d1.exit_policy profile) 0);
  assert_equal ~msg:"exit reject" R.Controlled_reject (R.Exit_policy.classify (Route_profile_d1.exit_policy profile) 1);
  assert_equal ~msg:"exit unknown" R.Evidence_error (R.Exit_policy.classify (Route_profile_d1.exit_policy profile) 99);
  let eval = eval_profile () and arguments = arguments_profile () in
  assert_equal ~msg:"eval transcript bytes" 1373 (Bytes.length (Route_authority.profile_payload (authority eval)));
  assert_equal ~msg:"eval transcript digest" "2cb9d60dabb30647a100b51a34ab49c6cfb8aae0ad4bd411156871e02472517b"
    (digest eval);
  assert_equal ~msg:"eval payload hash" "2cb9d60dabb30647a100b51a34ab49c6cfb8aae0ad4bd411156871e02472517b"
    (Cabol_common.Sha256.hex_bytes (Route_authority.profile_payload (authority eval)));
  assert_equal ~msg:"arguments transcript bytes" 894 (Bytes.length (Route_authority.profile_payload (authority arguments)));
  assert_equal ~msg:"arguments transcript digest" "918972cf6d5ca7393e2a1f929b9418a2fef91cfeceb797741503393b30b9cff8"
    (digest arguments);
  assert_equal ~msg:"arguments payload hash" "918972cf6d5ca7393e2a1f929b9418a2fef91cfeceb797741503393b30b9cff8"
    (Cabol_common.Sha256.hex_bytes (Route_authority.profile_payload (authority arguments)))

let test_digest_controls _ =
  let base = compile_profile () in
  let changed_fixed = compile_profile ~tokens:[
      Fixed_desc "tool"; Fixed_desc "contract"; Fixed_desc "compile";
      Fixed_desc "--validator"; Fixed_desc "Vesting"; Fixed_desc "--source";
      Slot_desc "source"; Fixed_desc "--out"; Slot_desc "uplc";
      Fixed_desc "--changed"; Slot_desc "map" ] () in
  let changed_order = compile_profile ~tokens:[
      Fixed_desc "tool"; Fixed_desc "contract"; Fixed_desc "compile";
      Fixed_desc "--validator"; Fixed_desc "Vesting"; Fixed_desc "--source";
      Slot_desc "source"; Fixed_desc "--map"; Slot_desc "map";
      Fixed_desc "--out"; Slot_desc "uplc" ] () in
  assert_bool "fixed-token mutation changes digest" (digest base <> digest changed_fixed);
  assert_bool "template order mutation changes digest" (digest base <> digest changed_order);
  let delimiter_left = compile_profile ~tokens:[
      Fixed_desc "tool"; Fixed_desc "a|fixed:b"; Slot_desc "source";
      Slot_desc "uplc"; Slot_desc "map" ] () in
  let delimiter_right = compile_profile ~tokens:[
      Fixed_desc "tool"; Fixed_desc "a"; Fixed_desc "b"; Slot_desc "source";
      Slot_desc "uplc"; Slot_desc "map" ] () in
  assert_bool "length-framing collision stays distinct"
    (digest delimiter_left <> digest delimiter_right);
  let reordered =
    seal ~route_id:"pascard.d1.compile" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive; R.Invalid; R.Negative ]
      ~slots:[
        "source", R.Input R.Case_source, R.Case_source_path, 1, None;
        "uplc", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "out.uplc";
        "map", R.Output (R.Artifact_output R.Source_map), R.Private_route_output, 1, Some "out.map" ]
      ~tokens:[ Fixed_desc "tool"; Fixed_desc "contract"; Fixed_desc "compile";
                Fixed_desc "--validator"; Fixed_desc "Vesting"; Fixed_desc "--source";
                Slot_desc "source"; Fixed_desc "--out"; Slot_desc "uplc";
                Fixed_desc "--map"; Slot_desc "map" ]
      ~publication:R.Atomic_outputs
      ~exits:[ 2, R.Evidence_error; 0, R.Success; 1, R.Controlled_reject ] ()
  in
  assert_equal (digest base) (digest reordered);
  List.iter (fun (label, changed) ->
      assert_changed (label ^ " changes digest") (digest base) (digest changed)) [
    "language_id", compile_profile ~language_id:"adabasic" ();
    "language_version", compile_profile ~language_version:"0.1.1" ();
    "route_profile_id", compile_profile ~route_id:"pascard.d1.compile.changed" ();
    "cell_id", compile_profile ~cell_id:"fc00" ();
    "purpose", compile_profile ~purpose:"minting" ();
    "operation", compile_profile ~operation:"check" ();
    "specialization_id", compile_profile ~specialization_id:"special" ()
  ];
  let inserted = compile_profile ~tokens:[
      Fixed_desc "tool"; Fixed_desc "contract"; Fixed_desc "inserted"; Fixed_desc "compile";
      Fixed_desc "--validator"; Fixed_desc "Vesting"; Fixed_desc "--source"; Slot_desc "source";
      Fixed_desc "--out"; Slot_desc "uplc"; Fixed_desc "--map"; Slot_desc "map" ] () in
  let deleted = compile_profile ~tokens:[
      Fixed_desc "tool"; Fixed_desc "compile"; Fixed_desc "--validator"; Fixed_desc "Vesting";
      Fixed_desc "--source"; Slot_desc "source"; Fixed_desc "--out"; Slot_desc "uplc";
      Fixed_desc "--map"; Slot_desc "map" ] () in
  assert_changed "fixed-token insertion changes digest" (digest base) (digest inserted);
  assert_changed "fixed-token deletion changes digest" (digest base) (digest deleted);
  let replaced = compile_profile ~tokens:[
      Fixed_desc "tool"; Fixed_desc "contract"; Fixed_desc "compile"; Fixed_desc "--validator";
      Fixed_desc "Other"; Fixed_desc "--source"; Slot_desc "source"; Fixed_desc "--out";
      Slot_desc "uplc"; Fixed_desc "--map"; Slot_desc "map" ] () in
  assert_changed "fixed-token replacement changes digest" (digest base) (digest replaced);
  let source_slots = [
    "source", R.Input R.Case_source, R.Case_source_path, 1, None;
    "uplc", R.Output (R.Artifact_output R.Compact_uplc), R.Private_route_output, 1, Some "out.uplc" ] in
  let changed_slot = seal ~route_id:"pascard.d1.compile" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:source_slots
      ~tokens:[ Fixed_desc "tool"; Slot_desc "source"; Slot_desc "uplc" ]
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] () in
  let changed_leaf = seal ~route_id:"pascard.d1.compile" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[
        "source", R.Input R.Case_source, R.Case_source_path, 1, None;
        "uplc", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "changed.uplc" ]
      ~tokens:[ Fixed_desc "tool"; Slot_desc "source"; Slot_desc "uplc" ]
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] () in
  assert_changed "slot artifact kind changes digest" (digest base) (digest changed_slot);
  assert_changed "slot output leaf changes digest" (digest base) (digest changed_leaf);
  let changed_slot_id = seal ~route_id:"pascard.d1.compile" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive; R.Negative; R.Invalid ] ~slots:[
        "source-renamed", R.Input R.Case_source, R.Case_source_path, 1, None;
        "uplc", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "out.uplc";
        "map", R.Output (R.Artifact_output R.Source_map), R.Private_route_output, 1, Some "out.map" ]
      ~tokens:[ Fixed_desc "tool"; Fixed_desc "contract"; Fixed_desc "compile";
                Fixed_desc "--validator"; Fixed_desc "Vesting"; Fixed_desc "--source";
                Slot_desc "source-renamed"; Fixed_desc "--out"; Slot_desc "uplc";
                Fixed_desc "--map"; Slot_desc "map" ] ~publication:R.Atomic_outputs
      ~exits:[ 1, R.Controlled_reject; 0, R.Success; 2, R.Evidence_error ] () in
  assert_changed "slot ID changes digest" (digest base) (digest changed_slot_id);
  let changed_cardinality = seal ~route_id:"pascard.d1.compile" ~operation:"version" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[ "args", R.Input R.Runtime_arguments, R.Whole_token, 2, None ]
      ~tokens:[ Fixed_desc "tool"; Slot_desc "args" ] ~publication:R.No_publication
      ~exits:[ 0, R.Success ] () in
  let cardinality_base = seal ~route_id:"pascard.d1.compile" ~operation:"version" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[ "args", R.Input R.Runtime_arguments, R.Whole_token, 1, None ]
      ~tokens:[ Fixed_desc "tool"; Slot_desc "args" ] ~publication:R.No_publication
      ~exits:[ 0, R.Success ] () in
  assert_changed "slot cardinality changes digest" (digest cardinality_base) (digest changed_cardinality);
  assert_changed "case-set change changes digest" (digest base)
    (digest (compile_profile ~cases:[ R.Positive; R.Negative ] ()));
  let exit_changed = compile_profile ~exits:[ 0, R.Success; 1, R.Evidence_error ] () in
  assert_changed "exit set changes digest" (digest base) (digest exit_changed);
  expect_rejected (compile_profile ~stored_digest:(nominal Sha256_hex.of_string (digest base))
      ~tokens:[ Fixed_desc "changed"; Fixed_desc "contract"; Fixed_desc "compile";
                Fixed_desc "--validator"; Fixed_desc "Vesting"; Fixed_desc "--source";
                Slot_desc "source"; Fixed_desc "--out"; Slot_desc "uplc";
                Fixed_desc "--map"; Slot_desc "map" ] ())

let test_exact_instantiation_and_copies _ =
  let compile = authority (compile_profile ()) in
  let slots = profile_slots compile in
  let find id = Option.get (Array.find_opt (fun slot -> R.Slot_id.to_string (R.Slot.id slot) = id) slots) in
  let source = find "source" and uplc = find "uplc" and map = find "map" in
  let source_input = "/checkout/case/main.pascard" in
  let output_path = "/private/route/out.uplc" in
  let map_path = "/private/route/out.map" in
  let source_binding = R.Binding.case_source source ~absolute_path:source_input |> Result.get_ok in
  let output_binding = R.Binding.private_output uplc ~route_cwd:"/private/route" ~argv_token:"out.uplc" ~absolute_path:output_path |> Result.get_ok in
  let map_binding = R.Binding.private_output map ~route_cwd:"/private/route" ~argv_token:"out.map" ~absolute_path:map_path |> Result.get_ok in
  let invocation = Route_profile_d1.instantiate compile ~case_class:R.Positive
      [| map_binding; source_binding; output_binding |] |> Result.get_ok in
  assert_equal [| "tool"; "contract"; "compile"; "--validator"; "Vesting";
                  "--source"; source_input; "--out"; "out.uplc"; "--map"; "out.map" |]
    (R.Invocation.argv invocation);
  assert_equal (Some "/private/route") (R.Invocation.cwd invocation);
  assert_equal (Route_profile_d1.profile_sha256 compile) (R.Invocation.profile_sha256 invocation);
  let argv = R.Invocation.argv invocation in
  argv.(0) <- "caller-mutated";
  assert_equal "tool" (R.Invocation.argv invocation).(0);
  let token_copy = Route_profile_d1.Template.tokens (Route_profile_d1.template compile) in
  token_copy.(0) <- R.Fixed "caller-inserted";
  assert_equal "tool" (Route_profile_d1.Template.executable_token (Route_profile_d1.template compile));
  let slot_copy = Route_profile_d1.Template.slots (Route_profile_d1.template compile) in
  slot_copy.(0) <- slot_copy.(1);
  assert_equal 3 (Array.length (Route_profile_d1.Template.slots (Route_profile_d1.template compile)));
  let payload = Route_authority.profile_payload compile in
  Bytes.set payload 0 'X';
  assert_equal 'c' (Bytes.get (Route_authority.profile_payload compile) 0);
  let input = [| "--fixture"; "unchanged" |] in
  let arg_profile = authority (arguments_profile ()) in
  let arg_slot = (profile_slots arg_profile).(0) in
  let binding = R.Binding.whole_tokens arg_slot input |> Result.get_ok in
  input.(0) <- "mutated";
  let argument_invocation = Route_profile_d1.instantiate arg_profile ~case_class:R.Positive [| binding |] |> Result.get_ok in
  assert_equal None (R.Invocation.cwd argument_invocation);
  assert_equal [| "tool"; "--args"; "--fixture"; "unchanged" |]
    (R.Invocation.argv argument_invocation)

let test_binding_rejections _ =
  let compile = authority (compile_profile ()) in
  let slots = profile_slots compile in
  let find id = Option.get (Array.find_opt (fun slot -> R.Slot_id.to_string (R.Slot.id slot) = id) slots) in
  let source = find "source" and uplc = find "uplc" and map = find "map" in
  let source_binding = R.Binding.case_source source ~absolute_path:"/checkout/case/main.pascard" |> Result.get_ok in
  let output_binding = R.Binding.private_output uplc ~route_cwd:"/private/route" ~argv_token:"out.uplc" ~absolute_path:"/private/route/out.uplc" |> Result.get_ok in
  let map_binding = R.Binding.private_output map ~route_cwd:"/private/route" ~argv_token:"out.map" ~absolute_path:"/private/route/out.map" |> Result.get_ok in
  let reject_output route_cwd argv_token absolute_path =
    match R.Binding.private_output uplc ~route_cwd ~argv_token ~absolute_path with
    | Error _ -> () | Ok _ -> assert_failure "invalid output triple accepted" in
  List.iter (fun token -> reject_output "/private/route" token
      (Filename.concat "/private/route" token))
    [ "/out.uplc"; "nested/out.uplc"; "."; ".."; "../out.uplc";
      "nested\\out.uplc"; "out.uplc\000"; "out.uplc\001"; "out.uplc\127";
      "wrong.uplc"; "" ];
  List.iter (fun cwd -> reject_output cwd "out.uplc" (Filename.concat cwd "out.uplc"))
    [ "relative"; "/private/./route"; "/private/../route"; "/private//route";
      "/private/route/"; "/private/route\001" ];
  reject_output "/private/route" "out.uplc" "/other/out.uplc";
  let mixed = R.Binding.private_output map ~route_cwd:"/other"
      ~argv_token:"out.map" ~absolute_path:"/other/out.map" |> Result.get_ok in
  (match Route_profile_d1.instantiate compile ~case_class:R.Positive
       [| source_binding; output_binding; mixed |] with
   | Error _ -> () | Ok _ -> assert_failure "mixed output directories accepted");
  let bad_kind = R.Binding.whole_tokens source [| "not-source" |] in
  (match bad_kind with Error _ -> () | Ok _ -> assert_failure "wrong binding constructor accepted");
  (match R.Binding.case_source source ~absolute_path:"relative.pascard" with
   | Error _ -> () | Ok _ -> assert_failure "relative source path accepted");
  (match R.Binding.private_output uplc ~route_cwd:"/private/route" ~argv_token:"out.uplc" ~absolute_path:"/private/route/wrong.map" with
   | Error _ -> () | Ok _ -> assert_failure "wrong output leaf accepted");
  (match Route_profile_d1.instantiate compile ~case_class:R.Positive [| source_binding; output_binding |] with
   | Error _ -> () | Ok _ -> assert_failure "missing binding accepted");
  let duplicate = [| source_binding; source_binding; output_binding; map_binding |] in
  (match Route_profile_d1.instantiate compile ~case_class:R.Positive duplicate with
   | Error _ -> () | Ok _ -> assert_failure "duplicate binding accepted");
  (match Route_profile_d1.instantiate compile ~case_class:R.Positive
      [| source_binding; output_binding; map_binding; output_binding |] with
   | Error _ -> () | Ok _ -> assert_failure "extra binding accepted");
  let eval = authority (eval_profile ()) in
  let fixture = Option.get (Array.find_opt (fun slot -> R.Slot_id.to_string (R.Slot.id slot) = "fixture") (profile_slots eval)) in
  let foreign = R.Binding.whole_tokens fixture [| "fixture" |] |> Result.get_ok in
  (match Route_profile_d1.instantiate compile ~case_class:R.Positive
      [| source_binding; output_binding; map_binding; foreign |] with
   | Error _ -> () | Ok _ -> assert_failure "cross-profile/slot binding accepted");
  let legacy_output = { output_binding with
      R.binding_payload = R.Input_values [| "/private/route/out.uplc" |] } in
  (match Route_profile_d1.instantiate compile ~case_class:R.Positive
      [| source_binding; legacy_output; map_binding |] with
   | Error _ -> () | Ok _ -> assert_failure "mixed legacy absolute-only output accepted");
  let alias_map =
    { R.binding_profile_digest = map.R.slot_profile_digest;
      binding_slot = map; binding_kind = R.Private_output_binding;
      binding_payload = R.Private_output_value { absolute_path = "/private/route/out.uplc";
        route_cwd = "/private/route"; argv_token = "out.uplc" } }
  in
  (match Route_profile_d1.instantiate compile ~case_class:R.Positive
      [| source_binding; output_binding; alias_map |] with
   | Error _ -> () | Ok _ -> assert_failure "duplicate output path accepted");
  let unsupported = authority (arguments_profile ()) in
  let argument_slot = (profile_slots unsupported).(0) in
  (match R.Binding.whole_tokens argument_slot [| "one" |] with
   | Error _ -> () | Ok _ -> assert_failure "wrong argument cardinality accepted");
  (match R.Binding.whole_tokens argument_slot [| "one"; "two"; "three" |] with
   | Error _ -> () | Ok _ -> assert_failure "extra argument cardinality accepted");
  (match Route_profile_d1.instantiate unsupported ~case_class:R.Invalid [||] with
   | Error _ -> () | Ok _ -> assert_failure "unsupported case class accepted")

let test_profile_shape_rejections _ =
  let valid_slots = [
    "source", R.Input R.Case_source, R.Case_source_path, 1, None;
    "uplc", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "out.uplc" ] in
  let valid_tokens = [ Fixed_desc "tool"; Slot_desc "source"; Slot_desc "uplc" ] in
  let base () = seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] () in
  ignore (authority (base ()));
  expect_rejected (seal ~route_id:"pascard.d1.empty-cases" ~operation:"compile" ~suffix:".pascard"
      ~cases:[] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.empty-exits" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[] ());
  expect_rejected (seal ~route_id:"pascard.d1.zero-reject" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Controlled_reject ] ());
  expect_rejected (seal ~route_id:"pascard.d1.zero-evidence" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Evidence_error ] ());
  expect_rejected (seal ~route_id:"pascard.d1.nonzero-success" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success; 1, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.duplicate-zero" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success; 0, R.Success ] ());
  ignore (authority (seal ~route_id:"pascard.d1.valid-zero" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ()));
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive; R.Positive ] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success; 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[
        "source", R.Input R.Case_source, R.Case_source_path, 1, None;
        "source", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "out.uplc" ]
      ~tokens:[ Fixed_desc "tool"; Slot_desc "source" ]
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:valid_slots
      ~tokens:[ Fixed_desc "tool"; Slot_desc "source" ]
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:valid_slots
      ~tokens:[ Fixed_desc "tool"; Slot_desc "source"; Slot_desc "source"; Slot_desc "uplc" ]
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".bad.suffix"
      ~cases:[ R.Positive ] ~slots:valid_slots ~tokens:valid_tokens
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[
        "source", R.Input (R.File_input R.Uplc), R.Case_source_path, 1, None;
        "uplc", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "out.uplc" ]
      ~tokens:valid_tokens ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[
        "source", R.Input R.Case_source, R.Whole_token, 1, None;
        "uplc", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "out.uplc" ]
      ~tokens:valid_tokens ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[
        "source", R.Input R.Case_source, R.Case_source_path, 2, None;
        "uplc", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "out.uplc" ]
      ~tokens:valid_tokens ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[
        "source", R.Input R.Case_source, R.Case_source_path, 1, None;
        "uplc", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "out/uplc" ]
      ~tokens:valid_tokens ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.shape" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[
        "source", R.Input R.Case_source, R.Case_source_path, 1, None ]
      ~tokens:[ Fixed_desc "tool"; Slot_desc "source" ]
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());
  let valid = compile_profile () in
  let fixed_digest = nominal Sha256_hex.of_string (digest valid) in
  expect_rejected (compile_profile ~stored_digest:fixed_digest
      ~tokens:[ Fixed_desc "changed"; Fixed_desc "contract"; Fixed_desc "compile";
                Fixed_desc "--validator"; Fixed_desc "Vesting"; Fixed_desc "--source";
                Slot_desc "source"; Fixed_desc "--out"; Slot_desc "uplc";
                Fixed_desc "--map"; Slot_desc "map" ] ())

let test_template_reference_controls _ =
  let slots = [
    "source", R.Input R.Case_source, R.Case_source_path, 1, None;
    "uplc", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some "out.uplc" ] in
  let common publication tokens = seal ~route_id:"pascard.d1.refs" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots ~tokens ~publication ~exits:[ 0, R.Success ] () in
  expect_rejected (common R.Atomic_outputs [ Fixed_desc "tool"; Slot_desc "source"; Slot_desc "uplc"; Slot_desc "missing" ]);
  expect_rejected (common R.Atomic_outputs [ Fixed_desc "tool"; Slot_desc "source" ]);
  expect_rejected (common R.Atomic_outputs [ Fixed_desc "tool"; Slot_desc "source"; Slot_desc "source"; Slot_desc "uplc" ])

let test_duplicate_slot_distinct_references _ =
  let raw_identity = identity "pascard.d1.duplicate-slots" "compile" zero_digest in
  let source = R.make_slot zero_digest (nominal R.Slot_id.of_string "source")
      (R.Input R.Case_source) R.Case_source_path 1 None in
  let other = R.make_slot zero_digest (nominal R.Slot_id.of_string "source")
      (R.Output (R.Artifact_output R.Uplc)) R.Private_route_output 1 (Some "out.uplc") in
  let raw_slots = [| source; other |] in
  let raw_tokens = [| R.Fixed "tool"; R.Slot source; R.Slot other |] in
  let payload = R.profile_digest_for raw_identity ".pascard" [ R.Positive ] raw_slots raw_tokens
      R.Atomic_outputs [ 0, R.Success ] in
  let digest = nominal Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes payload) in
  let checked_identity = { raw_identity with route_profile_sha256 = digest } in
  let checked_slots = Array.map (fun slot -> { slot with R.slot_profile_digest = digest }) raw_slots in
  let checked_tokens = [| R.Fixed "tool"; R.Slot checked_slots.(0); R.Slot checked_slots.(1) |] in
  match R.make_profile checked_identity ".pascard" [ R.Positive ] checked_slots checked_tokens
          R.Atomic_outputs [ 0, R.Success ] with
  | Error _ -> ()
  | Ok _ -> assert_failure "duplicate slot IDs with distinct references were accepted"

let boundary_raw_payload lengths =
  let raw_identity = identity "pascard.d1.transcript-boundary" "compile" zero_digest in
  let raw_slot = R.make_slot zero_digest (nominal R.Slot_id.of_string "source")
      (R.Input R.Case_source) R.Case_source_path 1 None in
  let raw_tokens = Array.of_list
      (R.Fixed "tool" :: R.Slot raw_slot ::
       Array.to_list (Array.map (fun length -> R.Fixed (String.make length 'x')) lengths)) in
  R.profile_digest_for raw_identity ".pascard" [ R.Positive ] [| raw_slot |]
    raw_tokens R.No_publication [ 0, R.Success ]

let boundary_lengths () =
  let lengths = Array.make 126 500 in
  let delta = 65536 - Bytes.length (boundary_raw_payload lengths) in
  let remaining = ref delta in
  for index = 0 to Array.length lengths - 1 do
    if !remaining > 0 then
      let amount = min !remaining (4096 - lengths.(index)) in
      lengths.(index) <- lengths.(index) + amount;
      remaining := !remaining - amount
    else if !remaining < 0 then
      let amount = min (- !remaining) (lengths.(index) - 1) in
      lengths.(index) <- lengths.(index) - amount;
      remaining := !remaining + amount
  done;
  assert_equal 0 !remaining;
  lengths

let boundary_tokens lengths =
  Fixed_desc "tool" :: Slot_desc "source" ::
  Array.to_list (Array.map (fun length -> Fixed_desc (String.make length 'x')) lengths)

let test_frozen_limits _ =
  let lengths = boundary_lengths () in
  let accepted = seal ~route_id:"pascard.d1.transcript-boundary" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[ "source", R.Input R.Case_source, R.Case_source_path, 1, None ]
      ~tokens:(boundary_tokens lengths) ~publication:R.No_publication ~exits:[ 0, R.Success ] () in
  let accepted_authority = authority accepted in
  assert_equal 65536 (Bytes.length (Route_authority.profile_payload accepted_authority));
  let over_lengths = Array.copy lengths in
  over_lengths.(0) <- over_lengths.(0) + 1;
  expect_rejected (seal ~route_id:"pascard.d1.transcript-boundary-over" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[ "source", R.Input R.Case_source, R.Case_source_path, 1, None ]
      ~tokens:(boundary_tokens over_lengths) ~publication:R.No_publication ~exits:[ 0, R.Success ] ());
  let token_profile length = seal ~route_id:("pascard.d1.fixed-" ^ string_of_int length)
      ~operation:"compile" ~suffix:".pascard" ~cases:[ R.Positive ]
      ~slots:[ "source", R.Input R.Case_source, R.Case_source_path, 1, None ]
      ~tokens:[ Fixed_desc (String.make length 'x'); Slot_desc "source" ]
      ~publication:R.No_publication ~exits:[ 0, R.Success ] () in
  ignore (authority (token_profile 4096));
  expect_rejected (token_profile 4097);
  let many_tokens count =
    Fixed_desc "tool" :: Slot_desc "source" ::
    List.init (count - 2) (fun index -> Fixed_desc ("x" ^ string_of_int index)) in
  ignore (authority (seal ~route_id:"pascard.d1.template-128" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[ "source", R.Input R.Case_source, R.Case_source_path, 1, None ]
      ~tokens:(many_tokens 128) ~publication:R.No_publication ~exits:[ 0, R.Success ] ()));
  expect_rejected (seal ~route_id:"pascard.d1.template-129" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[ "source", R.Input R.Case_source, R.Case_source_path, 1, None ]
      ~tokens:(many_tokens 129) ~publication:R.No_publication ~exits:[ 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.template-zero" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[ "source", R.Input R.Case_source, R.Case_source_path, 1, None ]
      ~tokens:[] ~publication:R.No_publication ~exits:[ 0, R.Success ] ());
  let slot_profile count cardinality =
    let slot_ids = List.init count (fun index -> "slot" ^ string_of_int index) in
    seal ~route_id:("pascard.d1.slots-" ^ string_of_int count) ~operation:"version" ~suffix:".pascard"
      ~cases:[ R.Positive ]
      ~slots:(List.map (fun id -> id, R.Input R.Runtime_arguments, R.Whole_token, cardinality, None) slot_ids)
      ~tokens:(Fixed_desc "tool" :: List.map (fun id -> Slot_desc id) slot_ids)
      ~publication:R.No_publication ~exits:[ 0, R.Success ] () in
  ignore (authority (slot_profile 32 1));
  expect_rejected (slot_profile 33 1);
  ignore (authority (slot_profile 1 1));
  ignore (authority (slot_profile 1 64));
  expect_rejected (slot_profile 1 0);
  expect_rejected (slot_profile 1 65);
  let suffix_profile suffix = seal ~route_id:("pascard.d1.suffix-" ^ string_of_int (String.length suffix))
      ~operation:"version" ~suffix ~cases:[ R.Positive ] ~slots:[]
      ~tokens:[ Fixed_desc "tool" ] ~publication:R.No_publication ~exits:[ 0, R.Success ] () in
  ignore (authority (suffix_profile ("." ^ String.make 31 'a')));
  expect_rejected (suffix_profile ("." ^ String.make 32 'a'));
  let leaf_profile leaf = seal ~route_id:("pascard.d1.leaf-" ^ string_of_int (String.length leaf))
      ~operation:"compile" ~suffix:".pascard" ~cases:[ R.Positive ]
      ~slots:[ "source", R.Input R.Case_source, R.Case_source_path, 1, None;
               "out", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some leaf ]
      ~tokens:[ Fixed_desc "tool"; Slot_desc "source"; Slot_desc "out" ]
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] () in
  ignore (authority (leaf_profile (String.make 128 'a')));
  expect_rejected (leaf_profile (String.make 129 'a'));
  let exit_profile count =
    let exits = (0, R.Success) :: List.init (count - 1) (fun index -> index + 1, R.Controlled_reject) in
    seal ~route_id:("pascard.d1.exits-" ^ string_of_int count) ~operation:"version" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[] ~tokens:[ Fixed_desc "tool" ]
      ~publication:R.No_publication ~exits () in
  ignore (authority (exit_profile 16));
  expect_rejected (exit_profile 17);
  expect_rejected (seal ~route_id:"pascard.d1.status-negative" ~operation:"version" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[] ~tokens:[ Fixed_desc "tool" ] ~publication:R.No_publication
      ~exits:[ -1, R.Controlled_reject; 0, R.Success ] ());
  expect_rejected (seal ~route_id:"pascard.d1.status-high" ~operation:"version" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[] ~tokens:[ Fixed_desc "tool" ] ~publication:R.No_publication
      ~exits:[ 256, R.Controlled_reject; 0, R.Success ] ())

let leaf_profile_for_test leaf =
  seal ~route_id:"pascard.d1.bad-leaf" ~operation:"compile" ~suffix:".pascard"
    ~cases:[ R.Positive ] ~slots:[
      "source", R.Input R.Case_source, R.Case_source_path, 1, None;
      "out", R.Output (R.Artifact_output R.Uplc), R.Private_route_output, 1, Some leaf ]
    ~tokens:[ Fixed_desc "tool"; Slot_desc "source"; Slot_desc "out" ]
    ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ()

let test_opaque_and_hostile_values _ =
  let basic token = seal ~route_id:"pascard.d1.hostile" ~operation:"compile" ~suffix:".pascard"
      ~cases:[ R.Positive ] ~slots:[ "source", R.Input R.Case_source, R.Case_source_path, 1, None ]
      ~tokens:[ Fixed_desc token; Slot_desc "source" ] ~publication:R.No_publication ~exits:[ 0, R.Success ] () in
  List.iter (fun token -> expect_rejected (basic token)) [
    "tool/name"; "tool\\name"; "."; ".."; "~/tool"; "cwd"; "temp"; "TMPDIR";
    "environment"; "HOME"; "${ROOT}"; "<output>"; "{fixture}"; "tool\000"; "tool\x01" ];
  expect_rejected (seal ~route_id:"pascard.d1.bad-suffix-nul" ~operation:"version" ~suffix:".bad\000"
      ~cases:[ R.Positive ] ~slots:[] ~tokens:[ Fixed_desc "tool" ] ~publication:R.No_publication
      ~exits:[ 0, R.Success ] ());
  let arguments = authority (arguments_profile ()) in
  let argument_slot = (profile_slots arguments).(0) in
  List.iter (fun value ->
      match R.Binding.whole_tokens argument_slot [| value; "ok" |] with
      | Error _ -> () | Ok _ -> assert_failure "control byte accepted in whole-token binding")
    [ "bad\000"; "bad\x01" ];
  let source_slot = (profile_slots (authority (compile_profile ()))).(1) in
  List.iter (fun path ->
      match R.Binding.case_source source_slot ~absolute_path:path with
      | Error _ -> () | Ok _ -> assert_failure ("invalid absolute path accepted: " ^ path))
    [ "relative.pascard"; "/a/./b"; "/a/../b"; "/a//b"; "/a/b/"; "/" ];
  let output_slot =
    Option.get (Array.find_opt (fun slot -> P.Slot_id.to_string (P.Slot.id slot) = "uplc")
      (profile_slots (authority (compile_profile ())))) in
  List.iter (fun path ->
      match R.Binding.private_output output_slot ~route_cwd:"/a" ~argv_token:"out.uplc" ~absolute_path:path with
      | Error _ -> () | Ok _ -> assert_failure ("invalid output path accepted: " ^ path))
    [ "relative/out.uplc"; "/a/./out.uplc"; "/a/../out.uplc"; "/a//out.uplc"; "/a/out.uplc/"; "/" ];
  expect_rejected (leaf_profile_for_test "leaf\000");
  expect_rejected (leaf_profile_for_test "leaf\x01")

let argument_shape cardinalities route_id =
  let ids = List.mapi (fun index _ -> "arg" ^ string_of_int index) cardinalities in
  seal ~route_id ~operation:"version" ~suffix:".pascard" ~cases:[ R.Positive ]
    ~slots:(List.map2 (fun id cardinality -> id, R.Input R.Runtime_arguments, R.Whole_token, cardinality, None) ids cardinalities)
    ~tokens:(Fixed_desc "tool" :: List.map (fun id -> Slot_desc id) ids)
    ~publication:R.No_publication ~exits:[ 0, R.Success ] ()

let bindings_for_argument_profile profile values =
  let slots = profile_slots profile in
  Array.mapi (fun index slot -> R.Binding.whole_tokens slot values.(index) |> Result.get_ok) slots

let test_expansion_positions_and_limits _ =
  let positioned = authority (argument_shape [ 2; 1; 2 ] "pascard.d1.positions") in
  let positioned_bindings = bindings_for_argument_profile positioned
      [| [| "one"; "two" |]; [| "middle" |]; [| "later"; "last" |] |] in
  let positioned_invocation = P.instantiate positioned ~case_class:R.Positive positioned_bindings |> Result.get_ok in
  assert_equal [| "tool"; "one"; "two"; "middle"; "later"; "last" |]
    (R.Invocation.argv positioned_invocation);
  let accepted_argv = authority (argument_shape [ 64; 64; 64; 63 ] "pascard.d1.argv-256") in
  let accepted_values = Array.map (fun slot -> Array.make (P.Slot.exact_cardinality slot) "x")
      (profile_slots accepted_argv) in
  let accepted_invocation = P.instantiate accepted_argv ~case_class:R.Positive
      (bindings_for_argument_profile accepted_argv accepted_values) in
  ignore (match accepted_invocation with Ok _ -> () | Error _ -> assert_failure "256 expanded argv rejected");
  let rejected_argv = authority (argument_shape [ 64; 64; 64; 64 ] "pascard.d1.argv-257") in
  let rejected_values = Array.map (fun slot -> Array.make (P.Slot.exact_cardinality slot) "x")
      (profile_slots rejected_argv) in
  (match P.instantiate rejected_argv ~case_class:R.Positive
      (bindings_for_argument_profile rejected_argv rejected_values) with
   | Error _ -> () | Ok _ -> assert_failure "257 expanded argv accepted");
  let bytes_profile = authority (argument_shape [ 64; 64; 64 ] "pascard.d1.bytes-262144") in
  let bytes_values = Array.init 3 (fun index ->
      Array.init 64 (fun value_index ->
        let length = if index = 0 && value_index < 60 then 1366 else 1365 in
        String.make length 'b')) in
  let bytes_invocation = P.instantiate bytes_profile ~case_class:R.Positive
      (bindings_for_argument_profile bytes_profile bytes_values) in
  ignore (match bytes_invocation with Ok _ -> () | Error _ -> assert_failure "262144 expanded bytes rejected");
  let over_values = Array.map Array.copy bytes_values in
  over_values.(0).(0) <- over_values.(0).(0) ^ "x";
  (match P.instantiate bytes_profile ~case_class:R.Positive
      (bindings_for_argument_profile bytes_profile over_values) with
   | Error _ -> () | Ok _ -> assert_failure "262145 expanded bytes accepted");
  let token_profile = authority (argument_shape [ 1 ] "pascard.d1.bound-token") in
  let token_slot = (profile_slots token_profile).(0) in
  ignore (R.Binding.whole_tokens token_slot [| String.make 4096 't' |] |> Result.get_ok);
  (match R.Binding.whole_tokens token_slot [| String.make 4097 't' |] with
   | Error _ -> () | Ok _ -> assert_failure "4097-byte bound token accepted")

let test_defensive_copies _ =
  let profile = authority (compile_profile ()) in
  let cases = P.case_classes profile in
  cases.(0) <- R.Positive;
  assert_equal [| R.Invalid; R.Negative; R.Positive |] (P.case_classes profile);
  let capabilities = P.capabilities profile in
  capabilities.(0) <- R.Compile;
  assert_equal [| R.Artifact_output_capability R.Source_map;
                  R.Artifact_output_capability R.Uplc; R.Compile; R.Invalid_case |]
    (P.capabilities profile);
  let exits = P.Exit_policy.entries (P.exit_policy profile) in
  exits.(0) <- 99, R.Evidence_error;
  assert_equal [| 0, R.Success; 1, R.Controlled_reject; 2, R.Evidence_error |]
    (P.Exit_policy.entries (P.exit_policy profile))

let test_production_registry_purpose_identity () =
  let routes =
    [ "fc00", "always-accept"; "fc01", "claim"; "fc01", "port";
      "fc01", "refund";
      "fc02", "hello-owner"; "fc03", "multisig-threshold";
      "fc04", "nft-mint-one-shot"; "fc05", "vault-claim-cancel";
      "fc06", "htlc-hashlock"; "fc07", "gift-simple" ]
  in
  assert_equal 40 (Route_authority.count ());
  [ "pascard"; "adabasic"; "karda"; "cardalog" ]
  |> List.iter (fun language_id ->
         routes
         |> List.iter (fun (cell_id, variant) ->
                let route_id =
                  Family_production_registry.route_profile_id ~language_id
                    ~cell_id ~variant
                in
                let authority =
                  Route_authority.lookup
                    (nominal Route_profile_id.of_string route_id)
                  |> Option.get
                in
                let actual =
                  Route_authority.identity authority |> Identity.purpose
                  |> Purpose.to_string
                in
                let expected =
                  if cell_id = "fc04" then "minting" else "spending"
                in
                assert_equal ~msg:route_id expected actual);
         let authority variant =
           Family_production_registry.route_profile_id ~language_id
             ~cell_id:"fc01" ~variant
           |> nominal Route_profile_id.of_string
           |> Route_authority.lookup |> Option.get
         in
         let claim = authority "claim" and port = authority "port" in
         assert_bool (language_id ^ " FC01 port identity is distinct")
           (not
              (Identity.equal (Route_authority.identity claim)
                 (Route_authority.identity port)));
         assert_bool (language_id ^ " FC01 port profile is distinct")
           (not
              (Bytes.equal (Route_authority.profile_payload claim)
                 (Route_authority.profile_payload port))))

let test_route_profile_r1a1 _ =
  test_fixed_profile_evidence ();
  test_digest_controls ();
  test_exact_instantiation_and_copies ();
  test_binding_rejections ();
  test_profile_shape_rejections ();
  test_template_reference_controls ();
  test_duplicate_slot_distinct_references ();
  test_independent_transcript_decoder ();
  test_frozen_limits ();
  test_opaque_and_hostile_values ();
  test_expansion_positions_and_limits ();
  test_defensive_copies ();
  test_production_registry_purpose_identity ()
