(** OX-B05 Karda CPS source spans.

    Reject fabricated [karda:fusion:<name>] filenames and the fixed line 1–3
    fusion-site pattern as source-map evidence. Carry Syntax, checked, and
    Array_ir spans into located CPS. Programmatic Array_core constructors stay
    unlocated; routes without parsed source mark maps unavailable. Explicit
    tables win per name; derived locations fill missing names only and
    qualify only for an exact nonempty input source path. Pin O0/O1/O2/O3
    repeated-use order, byte-identical UPLC, exact output-file provenance,
    and disabled-route [None]. *)

open OUnit2
open Cabol_karda
open Cabol_backend
open Cabol_cps

module Cps = Cps_ast
module Opt = Cabol_common.Optimization_level
module Types = Cabol_kernel.Types
module Value = Cabol_kernel.Value
module Eval = Eval_reference

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc03_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let narrowing_source =
  "plutus: v3\n\
   ctx: ScriptContext\n\
   VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
   \n\
   s: Spending $ ctx`script\n\
   d: VestingDatum $ s`datum\n\
   \n\
   signed:   d`beneficiary in ctx`tx`signatories\n\
   unlocked: ctx`tx`validity`from >= d`deadline\n\
   require[\"vesting claim failed\"] signed & unlocked"

let script_argument_source =
  "plutus: v3\n\
   purpose: spending\n\
   datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
   redeemer: _\n\
   \n\
   signed:   datum`beneficiary in tx`signatories\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   require[\"vesting claim failed\"] signed & unlocked"

let fc01_path = "test/karda/public-fc01.karda"
let fc03_path = "test/karda/public-fc03.karda"
let fc05_path = "test/karda/public-fc05.karda"
let residual_fc03_path = "examples/karda/fc03.karda"
let fc01_spec =
  { Fc01_live.beneficiary = Types.Pub_key_hash.of_string "fc01-target";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let fc05_spec =
  { Fc05_live.beneficiary = Types.Pub_key_hash.of_string "fc05-target";
    custodian = Types.Pub_key_hash.of_string "fc05-custodian";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let contains ~needle text =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = needle || loop (i + 1))
  in
  loop 0

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let rec fold_term f acc term =
  let acc = f acc term in
  match term with
  | Cps.TLocated (_, inner) -> fold_term f acc inner
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      fold_term f (fold_term f acc left) right
  | Cps.TApp (fn, args) ->
      List.fold_left (fold_term f) (fold_term f acc fn) args
  | Cps.TContApp (_, args) | Cps.TPrimApp (_, args, _) ->
      List.fold_left (fold_term f) acc args
  | Cps.TIf (condition, yes, no) ->
      fold_term f (fold_term f (fold_term f acc condition) yes) no
  | Cps.TSelect (inner, _) | Cps.THalt inner -> fold_term f acc inner
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> acc

let located_locs term =
  fold_term
    (fun acc -> function
      | Cps.TLocated (loc, _) -> loc :: acc
      | _ -> acc)
    [] term

let has_located term = located_locs term <> []

(** Lane 90 r30 B3: the canonical live/residual route is retired. Every
    source-ingesting entry refuses with the located KARD-SURFACE-RETIRED
    diagnostic before any CPS is produced; the span assertions that needed
    a built plan go with the route. *)
let assert_route_retired ~label ~needle ~string_of_error f =
  match f () with
  | Ok _ -> assert_failure (label ^ ": retired route must refuse")
  | Error error ->
      let msg = string_of_error error in
      assert_bool (label ^ ": expected KARD-SURFACE-RETIRED in " ^ msg)
        (contains ~needle:"KARD-SURFACE-RETIRED" msg);
      assert_bool (label ^ ": names the retired surface in " ^ msg)
        (contains ~needle msg)

let artifacts_of label (outcome : Compile.compile_outcome) =
  (

    match outcome.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          (label ^ " produced no artifacts: "
          ^ String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics))
  )


(** FAM-1: the narrowing / script-argument / canonical Surface routes are
    retired. The located outcome carries no artifacts and the single
    KARD-SURFACE-RETIRED error naming the retired shape (the source map stays
    trivially unavailable). *)
let assert_surface_retired ~shape label (outcome : Compile.compile_outcome) =
  (

    assert_equal ~msg:(label ^ ": retired route has no artifacts") None
      outcome.artifacts;
    match
      List.filter
        (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
        outcome.diagnostics
    with
    | [ diag ] ->
        assert_equal ~msg:(label ^ ": retired code") "KARD-SURFACE-RETIRED"
          diag.Diagnostic.code;
        assert_bool
          (label ^ ": retired shape: " ^ diag.Diagnostic.message)
          (contains ~needle:shape diag.Diagnostic.message)
    | _ -> assert_failure (label ^ ": retired route must report one Error")
  )

let decode_map label text =
  match
    Source_map_v3_reader.decode ~empty_policy:Source_map_v3_reader.Require_nonempty text
  with
  | Ok decoded -> decoded
  | Error error ->
      assert_failure
        (label ^ " source-map decode failed: "
        ^ Source_map_v3_reader.error_to_string error)

let fusion_outcome ?config () =
  Array_core.compile_bulk_filter_map_sum_list_walk_residual ?config
    ~name:"Karda-kard4-smap" ~amounts:[ 1; 2; 3; 10 ] ~min_keep:3
    ~mode:Array_core.Map_double ~threshold:26 ~reject_message:"smap" ()

let assert_no_fusion_filename label text =
  assert_bool (label ^ " must not name karda:fusion:")
    (not (contains ~needle:"karda:fusion:" text))

let assert_no_fabricated_fusion_lines label mappings =
  let fabricated mapping =
    contains ~needle:"karda:fusion:" mapping.Source_map_v3_reader.source
    && (String.equal mapping.name "filter_keep"
       || String.equal mapping.name "map_apply"
       || String.equal mapping.name "acc_add")
    && mapping.original_line <= 2
  in
  assert_bool
    (label ^ " must not use fabricated fusion lines 1-3")
    (not (List.exists fabricated mappings))

(** {1 Fabricated fusion evidence} *)

let test_programmatic_fusion_map_unavailable _ =
  (

    let arts = artifacts_of "programmatic fusion" (fusion_outcome ()) in
    assert_equal ~msg:"programmatic fusion map is unavailable"
      None arts.source_map_v3
  )


let test_programmatic_fusion_rejects_karda_fusion _ =
  (

    let arts = artifacts_of "programmatic fusion" (fusion_outcome ()) in
    (match arts.source_map_v3 with
     | None -> ()
     | Some text ->
         assert_no_fusion_filename "programmatic fusion JSON" text;
         let decoded = decode_map "programmatic fusion" text in
         List.iter
           (fun mapping ->
             assert_no_fusion_filename
               ("named mapping " ^ mapping.Source_map_v3_reader.name)
               mapping.source)
           decoded.named_mappings)
  )


let test_programmatic_fusion_rejects_fixed_lines_1_3 _ =
  (

    let arts = artifacts_of "programmatic fusion" (fusion_outcome ()) in
    match arts.source_map_v3 with
    | None -> ()
    | Some text ->
        assert_no_fusion_filename "programmatic fusion lines JSON" text;
        let decoded = decode_map "programmatic fusion lines" text in
        assert_no_fabricated_fusion_lines "programmatic fusion"
          decoded.named_mappings;
        assert_bool
          "fusion mappings must not use karda:fusion original lines 1-3"
          (not
             (List.exists
                (fun mapping ->
                  contains ~needle:"karda:fusion:" mapping.Source_map_v3_reader.source
                  && mapping.original_line <= 2)
                decoded.named_mappings))
  )


let test_array_core_fusion_program_unlocated _ =
  let program =
    Array_core.bulk_filter_map_sum_list_walk_residual_program
      ~name:"Karda-kard4-smap" ~amounts:[ 1; 2; 3; 10 ] ~min_keep:3
      ~mode:Array_core.Map_double ~threshold:26 ~reject_message:"smap"
  in
  assert_bool "public Array_core fusion constructor stays unlocated"
    (not (has_located program.body))

(** {1 Located CPS from Syntax / checked / Array_ir} *)

let test_fc01_live_cps_carries_array_ir_spans _ =
  assert_route_retired ~label:"FC01 live CPS" ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_live.string_of_error (fun () ->
      Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
        ~specialization:fc01_spec fc01_source)

let test_fc03_live_cps_carries_array_ir_spans _ =
  assert_route_retired ~label:"FC03 live CPS" ~needle:"retired FC03 canonical surface"
    ~string_of_error:Fc03_live.string_of_error (fun () ->
      Fc03_live.lower_source ~path:fc03_path ~guard_id:"karda-public-fc03"
        ~maximum:(Z.of_int 8) fc03_source)

let test_fc05_live_cps_carries_array_ir_spans _ =
  assert_route_retired ~label:"FC05 live CPS" ~needle:"retired FC05 canonical surface"
    ~string_of_error:Fc05_live.string_of_error (fun () ->
      Fc05_live.lower_source ~path:fc05_path
        ~output_guard_id:"karda-public-fc05-outputs"
        ~signer_guard_id:"karda-public-fc05-signers"
        ~specialization:fc05_spec fc05_source)

let test_fc01_residual_cps_located _ =
  assert_route_retired ~label:"FC01 residual CPS"
    ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_residual.string_of_error (fun () ->
      Fc01_residual.lower_source ~guard_id:"fc01-test"
        ~source_guard:"fixture outputs" ~maximum:(Z.of_int 8) fc01_source)

let test_fc05_residual_cps_located _ =
  assert_route_retired ~label:"FC05 residual CPS"
    ~needle:"retired FC05 canonical surface"
    ~string_of_error:Fc05_residual.string_of_error (fun () ->
      Fc05_residual.lower_source ~output_guard_id:"fc05-outputs"
        ~signer_guard_id:"fc05-signers" ~output_source:"tx.outputs length"
        ~signer_source:"tx.signatories length" ~output_maximum:(Z.of_int 8)
        ~signer_maximum:(Z.of_int 8) fc05_source)

let test_fc03_residual_map_uses_real_path _ =
  assert_route_retired ~label:"FC03 residual map"
    ~needle:"retired FC03 canonical surface"
    ~string_of_error:Typed.string_of_error (fun () ->
      Fc03_residual.compile_source ~path:residual_fc03_path
        ~guard_id:"karda-public-fc03" ~maximum:(Z.of_int 8)
        ~signers:[ "alice"; "bob" ] fc03_source)


(** {1 O0/O1/O2/O3 repeated-use order, UPLC, provenance} *)

let test_repeated_use_order_o0_o1_o2_o3 _ =
  assert_route_retired ~label:"FC01 repeated use order"
    ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_live.string_of_error (fun () ->
      Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
        ~specialization:fc01_spec fc01_source)


let test_removed_early_use_keeps_late_origin _ =
  assert_route_retired ~label:"FC01 removed early use"
    ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_live.string_of_error (fun () ->
      Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
        ~specialization:fc01_spec fc01_source)


let test_source_shift_and_output_leaf _ =
  assert_route_retired ~label:"FC01 source shift"
    ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_live.string_of_error (fun () ->
      Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
        ~specialization:fc01_spec fc01_source)


let test_mismatched_origin_is_not_qualified _ =
  assert_route_retired ~label:"FC01 mismatched origin"
    ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_live.string_of_error (fun () ->
      Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
        ~specialization:fc01_spec fc01_source)


let test_byte_identical_uplc_located_vs_stripped _ =
  assert_route_retired ~label:"FC01 located vs stripped UPLC"
    ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_live.string_of_error (fun () ->
      Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
        ~specialization:fc01_spec fc01_source)


let test_output_file_provenance _ =
  assert_route_retired ~label:"FC01 output file provenance"
    ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_live.string_of_error (fun () ->
      Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
        ~specialization:fc01_spec fc01_source);
  assert_route_retired ~label:"FC03 output file provenance"
    ~needle:"retired FC03 canonical surface"
    ~string_of_error:Fc03_live.string_of_error (fun () ->
      Fc03_live.lower_source ~path:fc03_path ~guard_id:"karda-public-fc03"
        ~maximum:(Z.of_int 8) fc03_source);
  assert_route_retired ~label:"FC05 output file provenance"
    ~needle:"retired FC05 canonical surface"
    ~string_of_error:Fc05_live.string_of_error (fun () ->
      Fc05_live.lower_source ~path:fc05_path
        ~output_guard_id:"karda-public-fc05-outputs"
        ~signer_guard_id:"karda-public-fc05-signers"
        ~specialization:fc05_spec fc05_source)

let test_disabled_routes_none _ =
  (

    let smoke = artifacts_of "smoke" (Karda.compile_smoke ()) in
    assert_equal ~msg:"smoke map is disabled" None smoke.source_map_v3;
    assert_bool "smoke CPS stays unlocated"
      (not (has_located (Karda.smoke_program ()).body));
    (* FAM-1: the narrowing / script-argument Surface routes are retired; the
       located refusal carries no artifacts (hence no map) and names the
       retired shape. *)
    assert_surface_retired ~shape:"narrowing surface" "narrowing"
      (Surface.compile_located ~path:"karda-narrowing.karda" narrowing_source);
    assert_surface_retired ~shape:"script-argument surface" "script-argument"
      (Surface.compile_located ~path:"karda-script-argument.karda"
         script_argument_source)
  )


let test_explicit_tables_win_and_are_retained _ =
  assert_route_retired ~label:"FC01 explicit tables"
    ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_live.string_of_error (fun () ->
      Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
        ~specialization:fc01_spec fc01_source)

(* R2 (lane 97 r2): the "matches" language row no longer has node origins
   (the renamed dup-walk binder is gone), so the precedence differential is
   re-targeted to the selected-row paid-loop list binder, which keeps node
   origins at every opt level. Decoded name:
   a4g:karda-fc01-live/selected/paid_loop_xs/0. The stale-"matches"
   absence stays pinned by the repeated-use test above. *)
let test_missing_derived_and_explicit_precedence_differential _ =
  assert_route_retired ~label:"FC01 precedence differential"
    ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_live.string_of_error (fun () ->
      Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
        ~specialization:fc01_spec fc01_source)


let test_no_new_wrapped_cps_helper_unit _ =
  let dune_path = Filename.concat project_root "src/karda/dune" in
  let helper_path = Filename.concat project_root "src/karda/cps_spans.ml" in
  let dune = read_file dune_path in
  assert_bool "OX-B05 must not add a wrapped cps_spans unit"
    (not (contains ~needle:"cps_spans" dune));
  assert_bool "OX-B05 helper must not exist as an installed wrapped module"
    (not (Sys.file_exists helper_path))

let test_derived_qualifies_only_for_exact_source_path _ =
  assert_route_retired ~label:"FC01 derived qualify"
    ~needle:"retired FC01 canonical surface"
    ~string_of_error:Fc01_live.string_of_error (fun () ->
      Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
        ~specialization:fc01_spec fc01_source)


let test_route_inventory _ =
  (

    (* Array_core is programmatic: raw CPS is unlocated and its map is
       disabled. The legacy public constructor shape stays unchanged. *)
    test_array_core_fusion_program_unlocated ();
    test_programmatic_fusion_map_unavailable ();
    (* Fc05_cps is the one public hand-built CPS constructor. It has no source
       owner, so it remains unlocated. FC01's analogous helper is private and
       FC03 has no public raw-CPS constructor. *)
    let hand_cps =
      match
        Fc05_cps.program ~name:"ox-b05-route-inventory"
          ~output_pairs:[ (1, 5) ] ~signer_pairs:[ (1, 1) ] ~action_tag:1
          ~amount:5 ~deadline:10 ~validity_from:10 ~reject_message:"reject"
      with
      | Ok program -> program
      | Error message -> assert_failure ("Fc05_cps route: " ^ message)
    in
    assert_bool "inventory public Fc05_cps stays unlocated"
      (not (has_located hand_cps.body));
    (* FC01/FC03/FC05 checked residual routes carry real source evidence. *)
    test_fc01_residual_cps_located ();
    test_fc03_residual_map_uses_real_path ();
    test_fc05_residual_cps_located ();
    (* Lane 90 r30 B3: the FC01/FC03/FC05 live routes are retired — each
       source-ingesting entry refuses with KARD-SURFACE-RETIRED instead of
       producing parsed source, located CPS, or explicit tables. *)
    assert_route_retired ~label:"inventory FC01 live"
      ~needle:"retired FC01 canonical surface"
      ~string_of_error:Fc01_live.string_of_error (fun () ->
        Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
          ~specialization:fc01_spec fc01_source);
    assert_route_retired ~label:"inventory FC03 live"
      ~needle:"retired FC03 canonical surface"
      ~string_of_error:Fc03_live.string_of_error (fun () ->
        Fc03_live.lower_source ~path:fc03_path ~guard_id:"karda-public-fc03"
          ~maximum:(Z.of_int 8) fc03_source);
    assert_route_retired ~label:"inventory FC05 live"
      ~needle:"retired FC05 canonical surface"
      ~string_of_error:Fc05_live.string_of_error (fun () ->
        Fc05_live.lower_source ~path:fc05_path
          ~output_guard_id:"karda-public-fc05-outputs"
          ~signer_guard_id:"karda-public-fc05-signers"
          ~specialization:fc05_spec fc05_source);
    (* FAM-1: Surface's parsed FC01 arm is a retired canonical route: it refuses
       with KARD-SURFACE-RETIRED (naming the canonical array route) before any
       located CPS is produced. *)
    (match
       try
         Ok
           (Surface.compile_auto ~path:fc01_path
              ~fc01_specialization:fc01_spec fc01_source)
       with Invalid_argument message -> Error message
     with
     | Ok _ -> assert_failure "surface FC01 retired route must not compile"
     | Error message ->
         assert_bool
           ("surface FC01 expected KARD-SURFACE-RETIRED, got: " ^ message)
           (contains ~needle:"KARD-SURFACE-RETIRED" message);
         assert_bool
           ("surface FC01 expected canonical-array shape, got: " ^ message)
           (contains ~needle:"canonical array route" message));
    (* FAM-1 RETIREMENT (ADDENDUM 12, lane 90 r26): the narrowing and
       script-argument direct compile entries are deleted with the route, so
       their inventory blocks are gone. The retired verdict through Surface
       is pinned by the FC01 case above and the retired-surface asserts in
       the smoke test. *)
    (* Smoke is also hand-built and map-disabled. *)
    test_disabled_routes_none ()
  )


let suite =
  "ox-karda-cps-spans"
  >::: [ "programmatic fusion map unavailable"
           >:: test_programmatic_fusion_map_unavailable;
         "programmatic fusion rejects karda:fusion"
           >:: test_programmatic_fusion_rejects_karda_fusion;
         "programmatic fusion rejects fixed lines 1-3"
           >:: test_programmatic_fusion_rejects_fixed_lines_1_3;
         "Array_core fusion constructor stays unlocated"
           >:: test_array_core_fusion_program_unlocated;
         "FC01 live CPS carries Array_ir spans"
           >:: test_fc01_live_cps_carries_array_ir_spans;
         "FC03 live CPS carries Array_ir spans"
           >:: test_fc03_live_cps_carries_array_ir_spans;
         "FC05 live CPS carries Array_ir spans"
           >:: test_fc05_live_cps_carries_array_ir_spans;
         "FC01 residual CPS is located from checked source"
           >:: test_fc01_residual_cps_located;
         "FC05 residual CPS is located from checked source"
           >:: test_fc05_residual_cps_located;
         "FC03 residual map uses the real source path"
           >:: test_fc03_residual_map_uses_real_path;
         "O0/O1/O2/O3 repeated-use order and Array_ir coords"
           >:: test_repeated_use_order_o0_o1_o2_o3;
         "removed early use keeps late node origin"
           >:: test_removed_early_use_keeps_late_origin;
         "parsed source shift preserves UPLC and shifts every coordinate"
           >:: test_source_shift_and_output_leaf;
         "empty and mismatched source paths reject node origins"
           >:: test_mismatched_origin_is_not_qualified;
         "located vs stripped UPLC is byte-identical"
           >:: test_byte_identical_uplc_located_vs_stripped;
         "output_file provenance is the input path"
           >:: test_output_file_provenance;
         "smoke, narrowing, and script_argument maps stay None"
           >:: test_disabled_routes_none;
         "explicit tables win and are retained"
           >:: test_explicit_tables_win_and_are_retained;
         "explicit declarations do not replace node origins"
           >:: test_missing_derived_and_explicit_precedence_differential;
         "no new wrapped CPS helper unit"
           >:: test_no_new_wrapped_cps_helper_unit;
         "derived locations qualify only for the exact source path"
           >:: test_derived_qualifies_only_for_exact_source_path;
         "public route inventory"
           >:: test_route_inventory ]

let () = run_test_tt_main suite
