(* Compiles the OX-H11 install client against installed cabol.cardalog only.
   Pins Bounded_auth_plan.error as the pre-candidate three-field record. *)

open OUnit2

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let install_cardalog_lib =
  Filename.concat project_root "_build/install/default/lib/cabol/cardalog"

let install_root = Filename.concat project_root "_build/install/default/lib"

let client_source =
  Filename.concat project_root
    "test/cardalog/fixtures/ox_h11_bounded_auth_api_client.ml"

let remove_noerr path = try Sys.remove path with _ -> ()

let rec remove_tree path =
  if Sys.file_exists path then
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun name -> remove_tree (Filename.concat path name))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Sys.remove path

let with_temp_directory f =
  let path = Filename.temp_file "ox_h11_install_client_" ".dir" in
  remove_noerr path;
  Unix.mkdir path 0o700;
  Fun.protect ~finally:(fun () -> remove_tree path) (fun () -> f path)

let copy_file source destination =
  let input_channel = open_in_bin source in
  Fun.protect
    ~finally:(fun () -> close_in_noerr input_channel)
    (fun () ->
      let output_channel = open_out_bin destination in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output_channel)
        (fun () ->
          let buffer = Bytes.create 4096 in
          let rec loop () =
            let count = input input_channel buffer 0 (Bytes.length buffer) in
            if count > 0 then (
              output output_channel buffer 0 count;
              loop ())
          in
          loop ()))

let run_capture cmd =
  let stdout_path = Filename.temp_file "ox_h11_inst_out_" ".txt" in
  let stderr_path = Filename.temp_file "ox_h11_inst_err_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" cmd (Filename.quote stdout_path)
             (Filename.quote stderr_path))
      in
      let read path =
        let ic = open_in_bin path in
        let data = really_input_string ic (in_channel_length ic) in
        close_in ic;
        data
      in
      (status, read stdout_path, read stderr_path))

let findlib_path () =
  let ic = Unix.open_process_in "ocamlfind printconf path" in
  let rec loop acc =
    match input_line ic with
    | line -> loop (line :: acc)
    | exception End_of_file -> List.rev acc
  in
  let lines = loop [] in
  ignore (Unix.close_process_in ic);
  String.concat ":" lines

let read_file path =
  let channel = open_in_bin path in
  let data = really_input_string channel (in_channel_length channel) in
  close_in channel;
  data

let contains_text ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    &&
    (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let remove_once
    ?(lost_message = "installed tooling interface lost the approved addition")
    ~needle text =
  let needle_length = String.length needle in
  let rec find index =
    if index + needle_length > String.length text then
      assert_failure lost_message
    else if String.sub text index needle_length = needle then index
    else find (index + 1)
  in
  let index = find 0 in
  String.sub text 0 index
  ^ String.sub text (index + needle_length)
      (String.length text - index - needle_length)


(** Optimization-request round (cost auto-research, 2026-10-14). The CLI
    level reaches the compile routes through additive [NAME_with] values that
    take an explicit [?requested_optimization] (or [~requested_optimization]);
    every earlier value keeps its exact type. The pre-existing digests below
    stay as they were: these two helpers remove exactly the additive variants
    before comparing, and refuse a variant whose base value is missing. *)
let has_prefix p l =
  String.length l >= String.length p && String.sub l 0 (String.length p) = p

let val_name line =
  (* "val name : ..." -> "name" *)
  let rest = String.sub line 4 (String.length line - 4) in
  match String.index_opt rest ' ' with
  | Some i -> String.sub rest 0 i
  | None -> rest

let with_suffix = "_with"

let ends_with_suffix name =
  let n = String.length name and k = String.length with_suffix in
  n > k && String.sub name (n - k) k = with_suffix

let base_of name = String.sub name 0 (String.length name - String.length with_suffix)

(* ocamlc -i text: items start at column 0; continuation lines are indented. *)
let strip_explicit_request_variants_inferred text =
  let lines = String.split_on_char '\n' text in
  let item l =
    List.exists (fun p -> has_prefix p l)
      [ "val "; "type "; "module "; "exception "; "external "; "class "; "open "; "include " ]
  in
  let dropped = ref [] in
  let rec go acc skipping = function
    | [] -> List.rev acc
    | l :: rest ->
        if item l then
          if has_prefix "val " l && ends_with_suffix (val_name l) then (
            dropped := val_name l :: !dropped;
            go acc true rest)
          else go (l :: acc) false rest
        else if skipping then go acc true rest
        else go (l :: acc) false rest
  in
  let stripped = String.concat "\n" (go [] false lines) in
  List.iter
    (fun name ->
      assert_bool
        (name ^ " is an additive variant of an existing value")
        (List.exists (fun l -> has_prefix ("val " ^ base_of name ^ " :") l)
           (String.split_on_char '\n' stripped)))
    !dropped;
  stripped

(* .mli source text: the variants were inserted as a blank line, a doc comment
   "(** [NAME] with an explicit optimization request for this call ... *)" and
   a "val NAME_with :" block of indented lines. *)
let strip_explicit_request_variants_mli text =
  let lines = String.split_on_char '\n' text in
  let marker l =
    has_prefix "(** [" l
    &&
    let needle = "with an explicit optimization request for this call" in
    let n = String.length needle in
    let rec loop i = i + n <= String.length l && (String.sub l i n = needle || loop (i + 1)) in
    loop 0
  in
  (* [state]: 0 = copying, 1 = just after the marker (the variant's own
     "val" line is next), 2 = inside the variant's indented body. *)
  let rec go acc state = function
    | [] -> List.rev acc
    | l :: rest ->
        if marker l then
          let acc = match acc with "" :: tl -> tl | _ -> acc in
          go acc 1 rest
        else if state = 1 && has_prefix "val " l then go acc 2 rest
        else if state = 2 && has_prefix " " l then go acc 2 rest
        else go (l :: acc) 0 rest
  in
  String.concat "\n" (go [] 0 lines)

(** CL-H12-01 approved Relcore delta: optional [?max_outputs] on the two
    exported outputs-sum entry points only. Strip those two labels before
    comparing the pre-H12 inferred digest. Do not replace the whole digest. *)
let approved_relcore_max_outputs_label = "  ?max_outputs:int ->\n"

let relcore_baseline_interface text =
  let lost = "installed Relcore interface lost an approved ?max_outputs label" in
  let stripped =
    text
    |> remove_once ~lost_message:lost ~needle:approved_relcore_max_outputs_label
    |> remove_once ~lost_message:lost ~needle:approved_relcore_max_outputs_label
  in
  assert_bool
    "Relcore gained an extra ?max_outputs label beyond the two approved additions"
    (not (contains_text ~needle:approved_relcore_max_outputs_label stripped));
  stripped

(** WO-K approved interface delta (DEF-K-01, defect packet 2026-09-27): the
    helper-DAG unfold seam exported through [family_ports.mli] so the lane
    regression tests can observe spliced variables, plus the DEF-K-02
    [unescape_line_string] helper on the line surface. The facade module
    alias in [cardalog.mli] is stripped by exact text below. Strip exactly
    these approved additions before comparing the pre-WO-K baseline digests;
    do not replace the whole digests. *)
(* As reprinted by [ocamlc -i]: the type is fully qualified and wrapped; the
   trailing newline is part of the stripped addition. *)
let approved_family_ports_unfold_val =
  "val unfold_helper_dag :\n\
  \  Cabol_cardalog.Checked.program -> Cabol_cardalog.Checked.program option\n"

(* Lane 48 (CardaLog work package 1, 2026-11-03): the check-policy
   carrier for the typed purpose-gated path. As reprinted by [ocamlc
   -i]: the type is fully qualified on one line; the trailing newline is
   part of the stripped addition. Strip exactly this approved addition
   before comparing the pre-lane-48 baseline digest; do not replace the
   whole digest. *)
let approved_family_ports_with_policy_val =
  "val with_policy : Cabol_common.Check_policy.t -> (unit -> 'a) -> 'a\n"

let approved_surface_unescape_val = "val unescape_line_string : string -> string\n"

let approved_cardalog_mli_addition =
  {|(** The typed family port portfolio. Exported (DEF-K-01, defect packet
    2026-09-27) so the lane regression tests can observe the helper-DAG
    unfold seam directly; its surface is fixed by [family_ports.mli]. *)
module Family_ports : module type of Family_ports

|}

(* [cabol_cardalog.ml] needs no strip: the generated facade wrapper aliases
   every public module (including Family_ports) at the baseline, so its
   inferred interface is unchanged by the seam export. *)
let wo_k_inferred_baseline_strip source_filename interface =
  match source_filename with
  | "family_ports.ml" ->
      let stripped =
        remove_once
          ~lost_message:
            "installed family_ports interface lost the approved unfold seam"
          ~needle:approved_family_ports_unfold_val interface
      in
      assert_bool
        "family_ports gained unfold-helper lines beyond the approved seam"
        (not (contains_text ~needle:"val unfold_helper_dag" stripped));
      let stripped =
        remove_once
          ~lost_message:
            "installed family_ports interface lost the approved with_policy \
             seam"
          ~needle:approved_family_ports_with_policy_val stripped
      in
      assert_bool
        "family_ports gained with_policy lines beyond the approved seam"
        (not (contains_text ~needle:"val with_policy" stripped));
      stripped
  | "surface.ml" ->
      let stripped =
        remove_once
          ~lost_message:
            "installed surface interface lost the approved unescape helper"
          ~needle:approved_surface_unescape_val interface
      in
      assert_bool
        "surface gained unescape lines beyond the approved helper"
        (not (contains_text ~needle:"val unescape_line_string" stripped));
      stripped
  | _ -> interface

let baseline_interfaces =
  [ ("bounded_auth_cps.mli", "64c5f2fc9a10c6d243e292539c4d6454");
    ("bounded_auth_plan.mli", "d9863f224156881010c892b8f16c81ee");
    ("cardalog.mli", "a1a9dd061712de8815e15596cc03f2b1");
    (* R4-P1 (residual-closure 2026-10-12) merged: re-pinned for the CLG-28
       parameter spelling — the compile_options.params_sidecar field, the
       params_sidecar argument on compile_bounded_auth_structured, and the
       declared_param_names / read_file vals. Assertion strength unchanged
       (the same exact-digest pin). Digest derived through this test's own
       pipeline: fresh `dune build @install`, strip of the two approved
       additions, md5 of the installed
       _build/install/default/lib/cabol/cardalog/cardalog_tooling.mli,
       which equals the source src/cardalog/cardalog_tooling.mli. *)
    (* Guard-flags 2026-10-13 lane: the check-policy entry points;
       fix round 1 F8: compile_options gains the blueprint path
       ([--blueprint FILE]). Additive only; digest re-pinned through this
       test's own pipeline (request-variant strip + the three approved
       removals, md5 of the remaining baseline text). *)
    (* Lane 91 (CardaLog FAM-1, 2026-11-17, R4-P1, lane 91 r9, commit
       071d573a0): re-pinned for the two locked `:- param` deployment-fact
       readers ([locked_declared_param_names], [locked_cost_refusal]).
       Additive only (11 added lines, no deletions; R3-B3 shows the .mli
       diff). Assertion strength unchanged (the same exact-digest pin,
       now with the approved r9 locked-param strip). Digest derived
       through this test's own pipeline: fresh `dune build @install`,
       request-variant strip + the six approved removals, md5 of the
       remaining baseline text of the installed
       _build/install/default/lib/cabol/cardalog/cardalog_tooling.mli,
       which equals the source src/cardalog/cardalog_tooling.mli. *)
    (* Wave -1 (open-world consolidation, commit 618c0ebb1): re-pinned for
       the one-line module-path rename in the test seam
       ([Cabol_backend.Source_map_v3.decoded] becomes
       [Cabol_backend.Source_map_v3_reader.decoded]). Behavior-preserving
       consolidation; assertion strength unchanged (the same exact-digest
       pin). Digest derived through this test's own pipeline. *)
    ("cardalog_tooling.mli", "a46ae71caa780c5d1d11de915fd41fcb");
    (* Gap-closure 2026-10-03 lanes V-L + R-L merged: digests re-pinned
       for the merged interfaces (V-L's relations, R-L's constr_redeemer_head).
       I-L merged: cardano_relations.mli re-pinned for the own-script identity
       + credential-equality relations; D-L merged: re-pinned again for the
       output-datum read relations; T-L merged: re-pinned for the validity
       upper bound / strict fence interfaces (both lanes' interfaces coexist). *)
    (* I-L (gap-closure 2026-10-03) merged: the analyze_source fixture
       parameters, the reserved_registry/t fields, and the limitations
       record. *)
    (* XR (gap-closure 2026-10-03) merged: re-pinned for the rewarding
       purpose boundary — the reward_pubkey_credential/reward_script_credential
       views, the keyed withdrawal probes, the withdrawal_count view, the
       stake_credential fixture type, the analyze_source fixture parameters,
       and the new registry/t/limitations fields. *)
    (* ML (residual-closure R3 2026-10-08) merged: re-pinned for the
       minting purpose boundary — the mint_policy_id view, the tx_mint_asset
       keyed mint view, the mint_asset_count view, the ?minting_policy
       fixture parameter, and the new registry/t/limitations fields.
       Assertion strength unchanged (the same exact-digest pin). Digest
       derived through this test's own pipeline: fresh `dune build @install`,
       md5 of the installed
       _build/install/default/lib/cabol/cardalog/cardano_relations.mli,
       which equals the source src/cardalog/cardano_relations.mli. *)
    (* XL (residual-closure R3 wave 2, 2026-10-08) merged: re-pinned for the
       certifying, voting, and proposing purpose boundaries — the eight
       purpose-head views (cert_kind / cert_pubkey_credential /
       cert_script_credential, voter_role / voter_pubkey_credential /
       voter_script_credential, proposal_action / proposal_deposit), the
       ?certifying_cert / ?voter / ?proposal_procedure fixture parameters,
       and the new registry/t/limitations fields. Assertion strength
       unchanged (the same exact-digest pin). Digest derived through this
       test's own pipeline: fresh `dune build @install`, md5 of the
       installed
       _build/install/default/lib/cabol/cardalog/cardano_relations.mli,
       which equals the source src/cardalog/cardano_relations.mli. *)
    (* R4MV (residual-closure 2026-10-13) merged: re-pinned for the
       per-policy mint census — the mint_policy_asset_count view and the
       mint_policy_assets table / mint_policy_asset_count registry field.
       Assertion strength unchanged (the same exact-digest pin); the
       source-file md5 equals the installed-interface md5. *)
    (* L97 (2026-11-15) lane 97: re-pinned for the "every output counts"
       comment update — the tx_output parity note now states per-output-index
       rows instead of Set semantics. Comment-only: no val or type changed.
       Assertion strength unchanged (the same exact-digest pin). Digest
       derived through this test's own pipeline: fresh `dune build @install`,
       md5 of the installed
       _build/install/default/lib/cabol/cardalog/cardano_relations.mli,
       which equals the source src/cardalog/cardano_relations.mli. *)
    ("cardano_relations.mli", "55b65c852ceb8c623728f79d9e36bdc6");
    (* Gap-closure 2026-10-03 lane M-L: digests re-pinned for the integer
       mul/div/mod evaluation builtins — the arithmetic marker on the syntax
       and checked goal records, the planner arithmetic evidence + scheduler
       transition, and the executor arithmetic checks. syntax/checked/
       planner/reference_executor .mli re-pinned above. *)
    (* Empty-token-name lane 2026-10-24 (DEBT-CLG-EMPTY-TOKEN-NAME):
       re-pinned for the decode_hex_nominal_literal doc note — the empty
       token_name spelling decodes to the empty byte string; no val added
       or removed. Assertion strength unchanged (the same exact-digest
       pin). Digest derived through this test's own pipeline: fresh
       `dune build @install`, md5 of the installed
       _build/install/default/lib/cabol/cardalog/checked.mli, which equals
       the source src/cardalog/checked.mli (the request-variant strip is
       identity for this file). *)
    ("checked.mli", "e3617a79359b178acefd7c2591b425f5");
    ("constr_redeemer_head.mli", "3c9cc851bb3881200b69e1d345ea9d96");
    ("fact_catalog.mli", "111fed8d52f8e6e3e8d50bd498965730");
    ("fc01_live_cps.mli", "143a78aaf4b94f830860472962930dea");
    ("fc01_live_plan.mli", "b7a29714c256b2f65fa7e2f398729c63");
    ("fc03_fixture_cps.mli", "b9c9a9749358f60f86ffe53b651a7375");
    ("fc03_fixture_plan.mli", "542674a777464f03a93e6726705ade18");
    ("fc03_live_cps.mli", "0f4fa4790be701d125aa9b8d23830d90");
    ("fc03_live_plan.mli", "c00cf993399d23ad00f71718154f3767");
    ("fc05_cancel_cps.mli", "3ef6e9f28e67194f0f38b0c6351bdc8a");
    ("fc05_cancel_plan.mli", "32bc1e050a58b4876842345136728d66");
    ("fc05_claim_cps.mli", "c0e326ef9907c98090f5713209d855db");
    ("fc05_claim_plan.mli", "d7c382435f5440fb3011bf8415a1306a");
    ("fc05_dispatch_cps.mli", "cfbf84cbb89da787f9a4ab81c0bf1928");
    ("fc05_dispatch_family.mli", "808fb25c7e788eb1af6fdf93d73e0da5");
    ("fc05_dispatch_plan.mli", "f1d5ecf7ac8c3591121fdfd2c68062fe");
    ("fc06_dispatch_family.mli", "8d1ddf7adcde1e665b34e0efab0615ad");
    ("fc_live_common.mli", "642ca34aa8d1e47514c93f530ec45fab");
    (* Q-R (gap-closure 2026-10-03): the new public locked-surface reader
       interface, pinned at its round-1 content. L2A (residual-closure
       2026-10-05, R1 fix) merged: re-pinned for the CLG-11 bounded
       aggregates — the summary record's [aggregates] field (goal,
       counted-relation indicator, line, column, source order). EP-F1
       (language family 2026-10-12) merged: re-pinned for the error
       types moving to [Locked_core], the summary record's
       [library_fingerprint] field, and [check_program_typed].
       Assertion strength unchanged (the same exact-digest pin, not an
       approved addition). Digest derived through this test's own
       pipeline: fresh `dune build @install`, md5 of the installed
       _build/install/default/lib/cabol/cardalog/locked_surface.mli, which
       equals the source src/cardalog/locked_surface.mli. *)
    (* R4-P1 (residual-closure 2026-10-12) merged: re-pinned for the CLG-28
       declared_params summary field (the locked `:- param(name/1).`
       deployment-fact declarations). Assertion strength unchanged (the same
       exact-digest pin). Digest derived through this test's own pipeline:
       fresh `dune build @install`, md5 of the installed
       _build/install/default/lib/cabol/cardalog/locked_surface.mli,
       which equals the source src/cardalog/locked_surface.mli.
       Explicit-purpose staging merge (2026-10-13): re-pinned again, by
       the same rule, for the interface that holds both the CLG-28
       declared_params field and the EP-F1 additions
       (library_fingerprint, check_program_typed).
       Guard-flags 2026-10-13 lane: re-pinned for the additive
       unchecked_directives / scan_unchecked vals. Assertion strength
       unchanged (the same exact-digest pin). Digest derived through
       this test's own pipeline: fresh `dune build @install`, md5 of
       the installed
       _build/install/default/lib/cabol/cardalog/locked_surface.mli,
       which equals the source src/cardalog/locked_surface.mli. *)
    ("locked_surface.mli", "7c477a851f705502e6a95f3591086da0");
    ("nongoal.mli", "34cd30c8cace9644d0126201768550d9");
    ("planner.mli", "64a8510f95065ab6733214a56bb8c84b");
    (* Lane 48 (CardaLog work package 1, 2026-11-03): the new public
       purpose-gate interface, pinned at its round-1 content. Assertion
       strength unchanged (the same exact-digest pin). Digest derived
       through this test's own pipeline: fresh `dune build @install`, md5
       of the installed
       _build/install/default/lib/cabol/cardalog/purpose_shape_gate.mli,
       which equals the source src/cardalog/purpose_shape_gate.mli (the
       request-variant strip is identity for this file).
       Lane 61 (2026-11-09): the gate gains the optional
       [~skip_txinfo_envelope] flag for routes that never decode the
       transaction (locked _Tx-unbound heads); behavior otherwise
       unchanged. Digest re-derived through the same pipeline. *)
    ("purpose_shape_gate.mli", "24851ca7edfb2d4bdb5fef3ce4dc50e8");
    (* Lane 94 r23 (ADDENDUM 13(6) R1 always-accept warning, 2026-11-24):
       the new public R1 classifier interface. The r23 round omitted this
       row; the lane 94 r24 full-install run surfaced it. Assertion
       strength unchanged (the same exact-digest pin). Digest derived
       through this test's own pipeline: fresh `dune build @install`,
       md5 of the installed
       _build/install/default/lib/cabol/cardalog/r1_warning.mli,
       which equals the source src/cardalog/r1_warning.mli. *)
    ("r1_warning.mli", "4a27c15019bd51b1a01d051f58137b2c");
    ("reference_executor.mli", "bc9fb139af63e39832d3e0f7964b13af");
    ("syntax.mli", "9048a43c043fe8ac49ec36df4c86f98e") ]

let approved_tooling_addition =
  "(** Exact public compile route.  [output_file] is the generated-file identity\n\
   \    retained by the Source Map v3 artifact. *)\n\
   val compile_public_structured :\n\
   \  input_file:string -> output_file:string ->\n\
   \  (compile_artifact, compile_failure) result\n\n"

(* Q-R approved tooling addition (gap-closure 2026-10-03, route landing):
   the base `check` route entry point. Strip the exact approved addition
   before comparing the pre-Q-R baseline digest; do not replace the whole
   digest. *)
let approved_tooling_qr_route_addition =
  "\n(** Q-R route landing (gap-closure 2026-10-04): the base `check` route.\n\
   \    Locked-surface module programs (first statement `:- module(`) run the\n\
   \    locked checker and render [cardalog.locked.manifest.v1]; every other\n\
   \    source runs the bounded-auth preparation and renders its manifest\n\
   \    exactly as before. *)\n\
   val check_route_structured :\n\
   \  input_file:string -> (string, compile_failure) result\n"

(* EP-F1 approved tooling addition (language family 2026-10-12): the
   locked compile route entry points. Strip the exact approved addition
   before comparing the pre-EP-F1 baseline digest; do not replace the
   whole digest. *)
let approved_tooling_epf1_locked_addition =
  "\n(** EP-F1 M2: the locked route. [prepare_locked_if_module] compiles a\n\
   \    locked module ([None] when the file is not one); [cost_locked] and\n\
   \    [map_locked] project it like their bounded-auth twins. *)\n\
   type locked_prepared\n\
   \n\
   val prepare_locked_if_module :\n\
   \  input_file:string -> (locked_prepared option, compile_failure) result\n\
   val cost_locked_with_status :\n\
   \  locked_prepared -> string list -> string * bounded_auth_status\n\
   val map_locked : locked_prepared -> string\n"

(* Lane 48 (CardaLog work package 1, 2026-11-03): the fail-closed stub
   record field and its map/blueprint annotator. Strip the exact approved
   additions before comparing the pre-lane-48 baseline digest; do not
   replace the whole digest. *)
let approved_tooling_lane48_fail_closed_field =
  "  fail_closed_stub : string option;\n\
   \      (** Lane 48 (G3): set when the locked compile produced the\n\
   \          fail-closed always-reject stub (entryless module); the message\n\
   \          names the entry rule. [None] on every other route. *)\n"

let approved_tooling_lane48_fail_closed_val =
  "\nval annotate_fail_closed_stub : string -> string -> string\n\
   (** Lane 48 (G3): record the fail-closed stub message in a map/blueprint\n\
   \    JSON document under [\"fail_closed\"], following the ruling-20\n\
   \    [Check_policy.annotate_json] pattern. *)\n"

(* Lane 91 (CardaLog FAM-1, 2026-11-17, R4-P1, lane 91 r9): the locked
   `:- param` deployment-fact readers ([locked_declared_param_names] and
   [locked_cost_refusal]). Strip the exact approved addition before
   comparing the pre-r9 baseline digest; do not replace the whole digest.
   (The cost-refusal doc comment carries a UTF-8 em-dash; the needle is
   byte-exact against the installed file.) *)
let approved_tooling_r9_locked_param_addition =
  {|
(** The locked [:- param(name/1).] declarations of a source, in
    declaration order as bare binder names (R4-P1, CLG-28, lane 91 r9).
    Empty for non-locked sources and for sources that do not check. *)
val locked_declared_param_names : string -> string list

(** [Some failure] when [cost] cannot run on the source: a locked module
    that declares deployment parameters only has the curried AUDIT form
    without a sidecar, which is not evaluable — the caller must compile
    with [--params] first. [None] otherwise. *)
val locked_cost_refusal : input_file:string -> source:string -> compile_failure option|}

(* Q-R approved syntax additions (gap-closure 2026-10-03, route landing):
   the shared token stream ([token_kind]/[token]/[lex_tokens]) and the
   1x1 [point_span] helper. Strip the exact approved additions before
   comparing the pre-Q-R baseline digest; do not replace the whole digest.
   (The token-stream doc comment carries a UTF-8 em-dash; the needle is
   byte-exact against the installed file.) *)
let approved_syntax_qr_tokens_addition =
  "(** Q-R route landing (gap-closure 2026-10-04): the token stream, shared by\n\
   \    the pre-lock reader above and the locked-surface reader in\n\
   \    [Locked_surface]. The lexer is additive \xe2\x80\x94 tokens that did not lex\n\
   \    before ([`[`], [`]`], [`/`], [`>`], single-quoted atoms) were lexical\n\
   \    refusals; nothing that lexed before changed. *)\n\
   type token_kind =\n\
   \  | Ident of string\n\
   \  | Integer_token of string\n\
   \  | String_token of string\n\
   \  | Left_bracket\n\
   \  | Right_bracket\n\
   \  | Slash\n\
   \  | Greater\n\
   \  | Quoted_atom of string\n\
   \  | Left_paren\n\
   \  | Right_paren\n\
   \  | Comma\n\
   \  | Dot\n\
   \  | Neck\n\
   \  | Query_mark\n\
   \  | Colon\n\
   \  | Double_colon\n\
   \  | Question\n\
   \  | Greater_equal_token\n\
   \  | Less_equal_token\n\
   \  | Equals_token\n\
   \  | Eof\n\n\
   type token = {\n\
   \  kind : token_kind;\n\
   \  span : span;\n\
   }\n\n\
   (** Lex a source into tokens ending with [Eof]. [Error] carries the located\n\
   \    lexical refusal. *)\n\
   val lex_tokens : ?filename:string -> string -> (token list, parse_error) result\n\n"

let approved_syntax_qr_point_span_addition =
  "\n(* Q-R route landing: a 1x1 span at a source point, shared with the\n\
   \   locked-surface reader's located refusals. *)\n\
   val point_span : string -> int -> int -> span\n"

(* CardaLog's Midnight subset reuses the existing identifier grammar. Strip
   this additive predicate from the legacy syntax interface digest. *)
let approved_syntax_lower_identifier_addition =
  "val is_lower_identifier : string -> bool\n"

let baseline_public_cmis =
  [ "cabol_cardalog.cmi";
    "cabol_cardalog__Bounded_auth_cps.cmi";
    "cabol_cardalog__Bounded_auth_plan.cmi";
    "cabol_cardalog__Cardalog.cmi";
    "cabol_cardalog__Cardalog_tooling.cmi";
    "cabol_cardalog__Cardano_relations.cmi";
    "cabol_cardalog__Checked.cmi";
    (* R-L approved public addition (gap-closure 2026-10-03): the
       constr_redeemer payload clause schema ships as a public module. *)
    "cabol_cardalog__Constr_redeemer_head.cmi";
    "cabol_cardalog__Fact_catalog.cmi";
    "cabol_cardalog__Facts.cmi";
    "cabol_cardalog__Family_ports.cmi";
    "cabol_cardalog__Fc01_live_cps.cmi";
    "cabol_cardalog__Fc01_live_plan.cmi";
    "cabol_cardalog__Fc03_fixture_cps.cmi";
    "cabol_cardalog__Fc03_fixture_plan.cmi";
    "cabol_cardalog__Fc03_live_cps.cmi";
    "cabol_cardalog__Fc03_live_plan.cmi";
    "cabol_cardalog__Fc05_cancel_cps.cmi";
    "cabol_cardalog__Fc05_cancel_plan.cmi";
    "cabol_cardalog__Fc05_claim_cps.cmi";
    "cabol_cardalog__Fc05_claim_plan.cmi";
    "cabol_cardalog__Fc05_dispatch_cps.cmi";
    "cabol_cardalog__Fc05_dispatch_family.cmi";
    "cabol_cardalog__Fc05_dispatch_plan.cmi";
    "cabol_cardalog__Fc06_dispatch_family.cmi";
    "cabol_cardalog__Fc_live_common.cmi";
    (* EP-F1 approved public additions (language family 2026-10-12):
       the compiler-with-a-standard-library lane ships its checker,
       lowering, fold, schema, and embedded-library modules public. *)
    "cabol_cardalog__Locked_core.cmi";
    "cabol_cardalog__Locked_fold.cmi";
    "cabol_cardalog__Locked_heads.cmi";
    "cabol_cardalog__Locked_library_data.cmi";
    "cabol_cardalog__Locked_lower.cmi";
    "cabol_cardalog__Locked_lower_common.cmi";
    "cabol_cardalog__Locked_parse.cmi";
    "cabol_cardalog__Locked_primitive.cmi";
    "cabol_cardalog__Locked_schema.cmi";
    (* Q-R approved public addition (gap-closure 2026-10-03, route
       landing): the locked-surface reader ships as a public module. *)
    "cabol_cardalog__Locked_surface.cmi";
    "cabol_cardalog__Locked_typed.cmi";
    "cabol_cardalog__Midnight_check.cmi";
    (* Rebased-UPLC rebase (2026-11-11, midnight/rebased-uplc-20261110):
       approved Midnight family additions — the map frontends (5064c16e5a),
       the privacy routes, and the bounded-vector checker (fe815549d1). *)
    "cabol_cardalog__Midnight_map_check.cmi";
    "cabol_cardalog__Midnight_map_syntax.cmi";
    "cabol_cardalog__Midnight_privacy_check.cmi";
    "cabol_cardalog__Midnight_privacy_syntax.cmi";
    "cabol_cardalog__Midnight_syntax.cmi";
    "cabol_cardalog__Midnight_vector_check.cmi";
    "cabol_cardalog__Nongoal.cmi";
    "cabol_cardalog__Planner.cmi";
    "cabol_cardalog__Planner_aggregate.cmi";
    "cabol_cardalog__Planner_schedule.cmi";
    "cabol_cardalog__Planner_types.cmi";
    (* Lane 48 (CardaLog work package 1, 2026-11-03): the policy-aware
       purpose-gate module ships public so the lane regression tests can
       observe the gate term seam. *)
    "cabol_cardalog__Purpose_shape_gate.cmi";
    (* Lane 94 r23 (ADDENDUM 13(6) R1 always-accept warning, 2026-11-24):
       the R1 classifier module ships public. The r23 round omitted this
       inventory row; the lane 94 r24 full-install run surfaced it. *)
    "cabol_cardalog__R1_warning.cmi";
    "cabol_cardalog__Reference_aggregate.cmi";
    "cabol_cardalog__Reference_executor.cmi";
    "cabol_cardalog__Reference_runtime.cmi";
    "cabol_cardalog__Reference_types.cmi";
    "cabol_cardalog__Relcore.cmi";
    "cabol_cardalog__Residual_sc.cmi";
    "cabol_cardalog__Residual_sc_narrowing.cmi";
    "cabol_cardalog__Residual_sc_surface.cmi";
    "cabol_cardalog__Smoke.cmi";
    "cabol_cardalog__Surface.cmi";
    "cabol_cardalog__Syntax.cmi" ]

(** Interfaces that had no source [.mli] at the approved API base.  Each
    digest is over [ocamlc -i] output from the installed base source.  This
    makes the inferred CMI surface part of the compatibility contract and
    remains usable in a clean archive with no Git object database. *)
let baseline_inferred_interfaces =
  [ ("cabol_cardalog.ml", "85022f19e7ea828975e46bf43bcb736d");
    ("facts.ml", "a57173b91e6ca205e72b7b39204b4b54");
    ("family_ports.ml", "604975de21bc300fe7c6d1d32a294a87");
    ("planner_aggregate.ml", "46b2840d93e56ce67cde933eb70437d8");
    (* T-L (gap-closure 2026-10-03): inferred digests re-pinned for the
       validity upper bound / strict fence interfaces and the
       computed-relation negative-goal block (round-1 review F1/F2);
       recomputed on the merged T-L x M-L x D-L x I-L tree. *)
    ("planner_schedule.ml", "444dd878d2a42b0ec032c940a40037a6");
    ("planner_types.ml", "8d3aa8dcb0700fcc6c15edc44084e80f");
    ("reference_aggregate.ml", "a19a43d5ca387a022edab747b364b205");
    ("reference_runtime.ml", "68eeeff638d37292331a6df814067cfd");
    ("reference_types.ml", "95f1df7456168519d4a18377ae4a1a5a");
    (* R4-P1 (residual-closure 2026-10-12) merged: re-pinned for the CLG-28
       parameter carrier — compile_residual_param_threshold and its two
       shape-identical walker helpers (the frozen W6 walker is untouched).
       Assertion strength unchanged (the same exact-digest pin). Digest
       derived through this test's own pipeline: fresh `dune build
       @install`, `ocamlc -i` over the installed relcore.ml, strip of the
       two approved ?max_outputs labels, md5. *)
    ("relcore.ml", "91cf678b6c27916d9557d88d68d4b89f");
    ("residual_sc.ml", "647050cf74d7fb4e3a33575977965bbe");
    ("residual_sc_narrowing.ml", "53b626daa1c6be3d44e27841c830a2d2");
    ("residual_sc_surface.ml", "7124511eb2469af2d19607ce69faf367");
    ("smoke.ml", "2b745cfef82600f5058e43ae03cd7b6f");
    (* R4-P1 (residual-closure 2026-10-12) merged: re-pinned for the CLG-28
       canonical `PARAM name/1.` statement — the Param stmt constructor, the
       policy.threshold_param field, the ?script_params compile arguments.
       Assertion strength unchanged (the same exact-digest pin). Digest
       derived through this test's own pipeline: fresh `dune build
       @install`, `ocamlc -i` over the installed surface.ml, strip of the
       approved unescape helper, md5. *)
    ("surface.ml", "a27f5927e7cfb0ac6b01ffc1364c5fd3") ]

(* R-L approved facade addition (gap-closure 2026-10-03): the new public
   [constr_redeemer_head] module adds exactly one alias line to the
   generated facade wrapper, so [ocamlc -i] on [cabol_cardalog.ml] gains
   that line. Strip the exact approved alias before comparing the pre-R-L
   baseline digest; do not replace the whole digest. *)
let approved_facade_constr_redeemer_alias =
  "module Constr_redeemer_head = Cabol_cardalog__Constr_redeemer_head\n"

(* Q-R approved facade addition (gap-closure 2026-10-03, route landing):
   the new public [locked_surface] module adds exactly one alias line to
   the generated facade wrapper. Strip the exact approved alias before
   comparing the pre-Q-R baseline digest; do not replace the whole digest. *)
let approved_facade_locked_surface_alias =
  "module Locked_surface = Cabol_cardalog__Locked_surface\n"

(* EP-F1 approved facade additions (language family 2026-10-12): each
   new public lane module adds exactly one alias line to the generated
   facade wrapper. Strip the exact approved aliases before comparing
   the pre-EP-F1 baseline digest; do not replace the whole digest. *)
let approved_facade_epf1_aliases =
  [ "module Locked_core = Cabol_cardalog__Locked_core\n";
    "module Locked_fold = Cabol_cardalog__Locked_fold\n";
    "module Locked_heads = Cabol_cardalog__Locked_heads\n";
    "module Locked_library_data = Cabol_cardalog__Locked_library_data\n";
    "module Locked_lower = Cabol_cardalog__Locked_lower\n";
    "module Locked_lower_common = Cabol_cardalog__Locked_lower_common\n";
    "module Locked_parse = Cabol_cardalog__Locked_parse\n";
    "module Locked_primitive = Cabol_cardalog__Locked_primitive\n";
    "module Locked_schema = Cabol_cardalog__Locked_schema\n";
    "module Locked_typed = Cabol_cardalog__Locked_typed\n" ]

(* Lane 48 (CardaLog work package 1, 2026-11-03): the new public
   purpose-gate module adds exactly one alias line to the generated facade
   wrapper. Strip the exact approved alias before comparing the
   pre-lane-48 baseline digest; do not replace the whole digest. *)
let approved_facade_lane48_purpose_shape_gate_alias =
  "module Purpose_shape_gate = Cabol_cardalog__Purpose_shape_gate\n"
(* F2/F3 approved native-family additions contribute these exact generated
   public facade aliases. *)
let approved_facade_midnight_aliases =
  [ "module Midnight_check = Cabol_cardalog__Midnight_check\n";
    "module Midnight_syntax = Cabol_cardalog__Midnight_syntax\n" ]
(* Rebased-UPLC rebase (2026-11-11, midnight/rebased-uplc-20261110):
   approved Midnight family additions — the map frontends (5064c16e5a),
   the privacy routes, and the bounded-vector checker (fe815549d1) — add
   exactly one facade alias line each. Strip them before comparing the
   pre-existing baseline digest; do not replace the whole digest. *)
let approved_facade_midnight_rebased_aliases =
  [ "module Midnight_map_check = Cabol_cardalog__Midnight_map_check\n";
    "module Midnight_map_syntax = Cabol_cardalog__Midnight_map_syntax\n";
    "module Midnight_privacy_check = Cabol_cardalog__Midnight_privacy_check\n";
    "module Midnight_privacy_syntax = Cabol_cardalog__Midnight_privacy_syntax\n";
    "module Midnight_vector_check = Cabol_cardalog__Midnight_vector_check\n" ]

(* Lane 94 r23 (ADDENDUM 13(6) R1 always-accept warning, 2026-11-24): the
   new public [r1_warning] module adds exactly one alias line to the
   generated facade wrapper. Strip the exact approved alias before
   comparing the pre-r23 baseline digest; do not replace the whole
   digest. *)
let approved_facade_r23_r1_warning_alias =
  "module R1_warning = Cabol_cardalog__R1_warning\n"

let remove_private_wrapper_alias text =
  let stripped_private =
    text |> String.split_on_char '\n'
    |> List.filter (fun line ->
           not (contains_text ~needle:"Cardalog_public_private" line)
           && not (contains_text ~needle:"Canonical_value_cps" line)
           && not (contains_text ~needle:"Residual_sc_outputs_sum_cps" line))
    |> String.concat "\n"
  in
  let stripped_constr_redeemer =
    remove_once
      ~lost_message:
        "generated facade lost the approved R-L Constr_redeemer_head alias"
      ~needle:approved_facade_constr_redeemer_alias stripped_private
  in
  let stripped_qr =
    remove_once
      ~lost_message:
        "generated facade lost the approved Q-R Locked_surface alias"
      ~needle:approved_facade_locked_surface_alias stripped_constr_redeemer
  in
  let stripped =
    List.fold_left
      (fun text needle ->
        remove_once
          ~lost_message:
            "generated facade lost an approved EP-F1 module alias"
          ~needle text)
      stripped_qr approved_facade_epf1_aliases
  in
  let stripped =
    List.fold_left
      (fun text needle ->
        remove_once
          ~lost_message:
            "generated facade lost an approved Midnight frontend alias"
          ~needle text)
      stripped approved_facade_midnight_aliases
  in
  let stripped =
    List.fold_left
      (fun text needle ->
        remove_once
          ~lost_message:
            "generated facade lost an approved rebased Midnight frontend alias"
          ~needle text)
      stripped approved_facade_midnight_rebased_aliases
  in
  assert_bool
    "facade gained Constr_redeemer_head lines beyond the approved R-L alias"
    (not (contains_text ~needle:"Constr_redeemer_head" stripped));
  assert_bool
    "facade gained Locked_surface lines beyond the approved Q-R alias"
    (not (contains_text ~needle:"Locked_surface" stripped));
  List.iter
    (fun name ->
      assert_bool
        (Printf.sprintf "facade gained %s lines beyond the approved EP-F1 alias"
           name)
        (not (contains_text ~needle:name stripped)))
    [ "Locked_core"; "Locked_fold"; "Locked_heads"; "Locked_library_data";
      "Locked_lower"; "Locked_lower_common"; "Locked_parse";
      "Locked_primitive"; "Locked_schema"; "Locked_typed" ];
  let stripped =
    remove_once
      ~lost_message:
        "generated facade lost the approved lane-48 Purpose_shape_gate alias"
      ~needle:approved_facade_lane48_purpose_shape_gate_alias stripped
  in
  assert_bool
    "facade gained Purpose_shape_gate lines beyond the approved lane-48 alias"
    (not (contains_text ~needle:"Purpose_shape_gate" stripped));
  List.iter
    (fun name ->
      assert_bool
        (Printf.sprintf "facade gained %s lines beyond the approved Midnight alias"
           name)
        (not (contains_text ~needle:name stripped)))
    [ "Midnight_check"; "Midnight_syntax"; "Midnight_map_check";
      "Midnight_map_syntax"; "Midnight_privacy_check";
      "Midnight_privacy_syntax"; "Midnight_vector_check" ];
  let stripped =
    remove_once
      ~lost_message:"generated facade lost the approved r23 R1_warning alias"
      ~needle:approved_facade_r23_r1_warning_alias stripped
  in
  assert_bool
    "facade gained R1_warning lines beyond the approved r23 alias"
    (not (contains_text ~needle:"R1_warning" stripped));
  stripped

let inferred_interface source_filename =
  let stem = Filename.remove_extension source_filename in
  let installed_mli = Filename.concat install_cardalog_lib (stem ^ ".mli") in
  let source =
    if Sys.file_exists installed_mli then installed_mli
    else Filename.concat install_cardalog_lib source_filename
  in
  assert_bool (source_filename ^ " installed source exists")
    (Sys.file_exists source);
  let open_wrapper =
    if String.equal source_filename "cabol_cardalog.ml" then ""
    else "-open Cabol_cardalog"
  in
  let private_dir = Filename.concat install_cardalog_lib ".private" in
  let command =
    Printf.sprintf
      "OCAMLPATH=%s:%s ocamlfind ocamlc -package cabol.cardalog %s -I %s -i %s"
      (Filename.quote install_root) (Filename.quote (findlib_path ()))
      open_wrapper (Filename.quote private_dir) (Filename.quote source)
  in
  let status, stdout, stderr = run_capture command in
  assert_equal
    ~msg:
      (Printf.sprintf "%s interface inference\nstdout=%s\nstderr=%s"
         source_filename stdout stderr)
    0 status;
  if String.equal source_filename "cabol_cardalog.ml" then
    remove_private_wrapper_alias stdout
  else stdout

let test_complete_installed_cmi_interfaces _ =
  let public_cmis =
    Sys.readdir install_cardalog_lib |> Array.to_list
    |> List.filter (fun filename -> Filename.check_suffix filename ".cmi")
    |> List.sort String.compare
  in
  assert_equal ~msg:"complete public CardaLog CMI inventory"
    baseline_public_cmis public_cmis;
  List.iter
    (fun (source_filename, expected_digest) ->
      let interface = inferred_interface source_filename in
      let () =
        if String.equal source_filename "relcore.ml" then (
          assert_bool "Relcore must not export module H12L"
            (not (contains_text ~needle:"module H12L" interface));
          assert_bool "Relcore must not export val h12_ implementation values"
            (not (contains_text ~needle:"val h12_" interface)))
      in
      let interface = strip_explicit_request_variants_inferred interface in
      let baseline_interface =
        if String.equal source_filename "relcore.ml" then
          relcore_baseline_interface interface
        else wo_k_inferred_baseline_strip source_filename interface
      in
      assert_equal ~msg:(source_filename ^ " inferred interface digest")
        expected_digest
        (Digest.to_hex (Digest.string baseline_interface)))
    baseline_inferred_interfaces;
  let private_dir = Filename.concat install_cardalog_lib ".private" in
  let private_cmis =
    Sys.readdir private_dir |> Array.to_list
    |> List.filter (fun filename -> Filename.check_suffix filename ".cmi")
    |> List.sort String.compare
  in
  assert_equal ~msg:"complete private CardaLog CMI inventory"
    [
      "cabol_cardalog__Canonical_value_cps.cmi";
      "cabol_cardalog__Cardalog_public_private.cmi";
      "cabol_cardalog__Residual_sc_outputs_sum_cps.cmi";
    ]
    private_cmis;
  with_temp_directory (fun directory ->
      let client = Filename.concat directory "private_client.ml" in
      let channel = open_out_bin client in
      output_string channel
        "let _ = Cabol_cardalog.Cardalog_public_private.current ()\n";
      close_out channel;
      let command =
        Printf.sprintf
          "OCAMLPATH=%s:%s ocamlfind ocamlc -package cabol.cardalog -c %s"
          (Filename.quote install_root) (Filename.quote (findlib_path ()))
          (Filename.quote client)
      in
      let status, _stdout, stderr = run_capture command in
      assert_bool "private implementation CMI is not publicly reachable"
        (status <> 0 && contains_text ~needle:"is missing" stderr))

let test_exact_public_api_delta _ =
  test_complete_installed_cmi_interfaces ();
  let tooling =
    read_file (Filename.concat install_cardalog_lib "cardalog_tooling.mli")
  in
  assert_bool "structured public compile API is installed"
    (contains_text ~needle:"val compile_public_structured" tooling);
  let installed_interfaces =
    Sys.readdir install_cardalog_lib |> Array.to_list
    |> List.filter (fun filename -> Filename.check_suffix filename ".mli")
    |> List.sort String.compare
  and expected_interfaces =
    "family_ports.mli" :: "midnight_check.mli" :: "midnight_map_check.mli"
    :: "midnight_map_syntax.mli" :: "midnight_privacy_check.mli"
    :: "midnight_privacy_syntax.mli" :: "midnight_syntax.mli"
    :: "midnight_vector_check.mli"
    :: List.map fst baseline_interfaces
    |> List.sort String.compare
  in
  assert_equal ~msg:"complete installed CardaLog interface inventory"
    expected_interfaces installed_interfaces;
  List.iter
    (fun (filename, expected_digest) ->
      let text =
        strip_explicit_request_variants_mli
          (read_file (Filename.concat install_cardalog_lib filename))
      in
      let baseline_text =
        if String.equal filename "cardalog_tooling.mli" then
          remove_once ~needle:approved_tooling_addition text
          |> remove_once
               ~lost_message:
                 "installed cardalog_tooling interface lost the approved \
                  Q-R check-route addition"
               ~needle:approved_tooling_qr_route_addition
          |> remove_once
               ~lost_message:
                 "installed cardalog_tooling interface lost the approved \
                  EP-F1 locked-route addition"
               ~needle:approved_tooling_epf1_locked_addition
          |> remove_once
               ~lost_message:
                 "installed cardalog_tooling interface lost the approved \
                  lane-48 fail-closed stub field"
               ~needle:approved_tooling_lane48_fail_closed_field
          |> remove_once
               ~lost_message:
                 "installed cardalog_tooling interface lost the approved \
                  lane-48 fail-closed stub annotator"
               ~needle:approved_tooling_lane48_fail_closed_val
          |> remove_once
               ~lost_message:
                 "installed cardalog_tooling interface lost the approved \
                  r9 locked-param addition"
               ~needle:approved_tooling_r9_locked_param_addition
        else if String.equal filename "syntax.mli" then
          remove_once
            ~lost_message:
              "installed syntax interface lost the approved Q-R token-stream \
               addition"
            ~needle:approved_syntax_qr_tokens_addition text
          |> remove_once
               ~lost_message:
                 "installed syntax interface lost the approved Q-R point_span \
                  addition"
               ~needle:approved_syntax_qr_point_span_addition
          |> remove_once
               ~lost_message:
                 "installed syntax interface lost the approved CardaLog identifier \
                  predicate"
               ~needle:approved_syntax_lower_identifier_addition
        else if String.equal filename "cardalog.mli" then
          remove_once
            ~lost_message:
              "installed cardalog interface lost the approved Family_ports \
               seam"
            ~needle:approved_cardalog_mli_addition text
        else text
      in
      assert_equal ~msg:(filename ^ " baseline interface digest")
        expected_digest (Digest.to_hex (Digest.string baseline_text)))
    baseline_interfaces;
  [ "bounded_auth_cps.mli"; "bounded_auth_plan.mli";
    "cardano_relations.mli"; "fc05_dispatch_family.mli";
    "fc06_dispatch_family.mli" ]
  |> List.iter (fun filename ->
         let path = Filename.concat install_cardalog_lib filename in
         assert_bool (filename ^ " is installed") (Sys.file_exists path);
         assert_bool (filename ^ " exposes no implementation seam")
           (not (contains_text ~needle:"For_tooling" (read_file path))))

let test_ox_h11_install_client _ =
  skip_if
    (not
       (Sys.file_exists
          (Filename.concat install_cardalog_lib "cabol_cardalog.cmi")))
    "dune build @install has not produced lib/cabol/cardalog";
  assert_bool "client source present" (Sys.file_exists client_source);
  (* Public mli must expose three-field error without requiring phase. *)
  let plan_mli = Filename.concat install_cardalog_lib "bounded_auth_plan.mli" in
  assert_bool "bounded_auth_plan.mli installed" (Sys.file_exists plan_mli);
  let plan_text =
    let ic = open_in_bin plan_mli in
    let data = really_input_string ic (in_channel_length ic) in
    close_in ic;
    data
  in
  assert_bool "mli documents three-field public error"
    (let needle = "type error = {\n  code : string;\n  span : Syntax.span;\n  message : string;\n}" in
     let n = String.length needle in
     let len = String.length plan_text in
     let rec loop i =
       i + n <= len
       && (String.sub plan_text i n = needle || loop (i + 1))
     in
     loop 0);
  with_temp_directory (fun directory ->
      let copied_source = Filename.concat directory "ox_h11_bounded_auth_api_client.ml" in
      let out_exe = Filename.concat directory "ox_h11_bounded_auth_api_client.exe" in
      copy_file client_source copied_source;
      let cmd =
        Printf.sprintf
          "cd %s && OCAMLPATH=%s:%s ocamlfind ocamlopt -package \
           cabol.cardalog -linkpkg -o %s %s"
          (Filename.quote directory)
          (Filename.quote install_root)
          (Filename.quote (findlib_path ()))
          (Filename.quote out_exe) (Filename.quote copied_source)
      in
      let status, stdout, stderr = run_capture cmd in
      assert_equal
        ~msg:
          (Printf.sprintf "compile exit\nstdout=%s\nstderr=%s" stdout stderr)
        0 status;
      let run_status, run_out, run_err = run_capture (Filename.quote out_exe) in
      assert_equal
        ~msg:
          (Printf.sprintf "run exit\nstdout=%s\nstderr=%s" run_out run_err)
        0 run_status;
      assert_bool "expected stdout"
        (let sub = "ox_h11_bounded_auth install client ok" in
         let n = String.length sub in
         let rec loop i =
           i + n <= String.length run_out
           && (String.sub run_out i n = sub || loop (i + 1))
         in
         loop 0))

let suite =
  "ox-h11-installed-client"
  >::: [ "install client" >:: test_ox_h11_install_client;
         "exact public API delta" >:: test_exact_public_api_delta ]

let () = run_test_tt_main suite
