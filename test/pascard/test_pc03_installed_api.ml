(* Approved PC-03 follow-up: pin the pre-v1 Lower/Pascard CMI expansion and
   the bound-operand client links the test-only legacy library in-tree
   (pc03_bound_operand_client test stanza); compiling it against the
   installed package must fail. *)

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

let install_pascard_lib =
  Filename.concat project_root "_build/install/default/lib/cabol/pascard"

let install_root = Filename.concat project_root "_build/install/default/lib"

let client_source =
  Filename.concat project_root "test/pascard/pc03_bound_operand_client.ml"

(* PC-03 Lower/Pascard/Surface_bridge CMI digests after the FC05/v1 test-only
   split. These move when the wrapped Cabol_pascard module inventory changes.
   The Pascard self CRC also moves when an approved wrapped backend unit
   addition changes imported backend CRCs. Pascard keeps the explicit copied
   Ast signature (not [module Ast = Ast]). The approved D04 wrapped kernel
   dependency rebuild moves Lower/Pascard and requires consumers to rebuild.
   The approved UP01 located CPS/UPLC dependency rebuild moves these two
   imported-interface CRCs again; public signatures and unit inventory stay
   unchanged, and consumers must rebuild against the new dependencies.
   Surface_bridge moves only with the
   approved [of_string] removal — it must not export [parse_fc05_recovery].
   EP-PASCARD M1 re-pin: eight new private Ep_* units join the wrapped
   inventory and the decode helpers move from Value_predicates to
   Ep_decode, so the wrapper CRC moves and Lower/Pascard/Surface_bridge
   follow; public signatures and the installed unit inventory stay
   unchanged.
   EP-PASCARD M3 re-pin: one more private unit (Ep_routine) joins the
   wrapped inventory; same story, no signature or inventory change.
   EP-PASCARD M4 re-pin: two more private units (Ep_prim, Ep_schema)
   join the wrapped inventory and the Ep_* CMIs change shape; same
   story, no signature or inventory change. M4 s4-b2 extraction moves
   the pin again (Ep_types joins; Ep_check shrinks below budget).
   EP-PASCARD fix-up re-pin: Ep_units_text (generated unit text) joins the
   wrapped inventory and Product_compile gains Parsed_locked; no public
   signature or installed inventory change.
   EP-PASCARD state-machine deletion re-pin: the two locked-only Ast
   constructors Cardano_signed_by_datum_ref / Cardano_validity_datum_ref
   leave the Ast signature (nothing builds them once the Menhir locked
   productions are gone), so Lower and Pascard move; Surface_bridge does
   not.
   Explicit-purpose staging re-pin (2026-10-13), after merging the
   state-machine deletion into the integration branch: this test already
   failed on the integration branch before that merge, so the lane's
   values (Lower d4bb3cdf..., Pascard c0c747e3...) no longer describe the
   merged tree. The merged Pascard signature also holds the optional
   [?params_sidecar] argument of [compile_source] and [compile_file]
   (PAS-26, kept by the port to the new compiler); the Ast typed-parameter
   constructors of the state machine are gone again. The values below are
   the ones the test prints after a fresh [dune build @install] of the
   merge result; Surface_bridge does not move. *)
(* Re-pinned 2026-10-13 at the exit of the residual-closure census-class
   wave. Lane r4mv (reviewed ACCEPT) added the PasCard context requirement
   [Context.Tx.MintsAssetExactly]; that changes the Surface_bridge
   interface and, through it, the Pascard interface. Lower does not move.
   The pins had been stale since that merge (7c5ddcb9d); the campaign's
   base-test-failures record listed this test, so the merge gate did not
   show it. Values: the ones the test prints after a fresh
   [dune build @install] of the integration head.

   Re-pinned (Pascard only) when [Backend_config] gained the scoped
   optimization request and [extract_optimization_flags]: the Pascard CMI
   imports the Backend_config interface digest. Lower and Surface_bridge
   did not move.

   Re-pinned again (Pascard only) when the optimization request moved from
   scoped state in [Backend_config] to an explicit [?requested_optimization]
   argument: [Pascard] gained the additive [compile_file_with] /
   [compile_source_with] values and imports the new Backend_config
   interface; every old Pascard value keeps its exact type. Lower and
   Surface_bridge did not move.

   Re-pinned again (Pascard only) for the guard-flags 2026-10-13 lane:
   [compile_source], [compile_file], and their [_with] twins gain the
   optional [?check_policy] argument and [resolve_check_policy] joins
   the interface; every old Pascard value keeps its exact type. Lower
   and Surface_bridge did not move. Re-pinned once more (Pascard only)
   when guard flags met the compile-examples lane in staging
   (2026-10-17): that lane adds Phase_timings to the wrapped common
   library; src/pascard is unchanged and the interface text is the
   same, only the digest moves. Re-pinned again (Pascard only) when the
   cost-attribution lane added Eval_cost to the wrapped backend library
   (2026-10-17); src/pascard unchanged.

   O3 beta2 lane 33 re-pin (Pascard only, 2026-10-26): lane 33 adds
   the private unit Totality to the wrapped cabol_uplc library (the
   shared sound totality rules) plus additive beta2/keeper values in
   Optimize; no existing Optimize value changes type. Public
   signatures (Lower/Pascard/Surface_bridge .mli) and the installed
   pascard unit inventory are unchanged; consumers rebuild against
   the new imported Cabol_uplc CRC. Lower and Surface_bridge do not
   move.

   Lane 48r2 re-pin (Pascard only, 2026-11-03): Pascard's
   transitive interface closure changed since the totality pin while
   src/pascard/pascard.mli and pascard.ml are byte-identical to the
   pin commit (no log entries between; no new pascard units, so the
   installed unit inventory is unchanged): the CABOL lanes 34-41
   interface churn in cabol_cps/cabol_uplc, plus lane 48r2 S1 (new
   Cabol_common.Purpose_payload unit), S2 (transform_v3_helpers.mli)
   and S4 (additive [gate_payload_term] / [payload_binder_names] in
   Purpose_gate). Every Pascard value keeps its exact type; only the
   digest moves. Lower and Surface_bridge do not move.

   Lane 49 re-pin (Pascard only, 2026-11-03): the P1 diagnostics lane
   adds the additive [warnings] field to [Canonical_v2.parsed]
   (teaching-atom warnings travel with [Ok]) and the matching payload
   to [resolve_v2_with_set_expr_spans]/[resolve_v2]; every old value
   keeps its exact type and the installed unit inventory is unchanged.
   Lower and Surface_bridge do not move.

   Lane 42 r10 re-pin (Pascard only, 2026-11-03): the
   continuation-sharing lane imports lane 43's bit-exact Flat_encode
   module into the wrapped cabol_uplc library (new
   Cabol_uplc__Flat_encode unit) plus additive Uplc_ast values; no
   existing Optimize/Uplc_ast value changes type. Public signatures
   (Lower/Pascard/Surface_bridge .mli) and the installed pascard
   unit inventory are unchanged; consumers rebuild against the new
   imported Cabol_uplc CRC. Lower and Surface_bridge do not move.

   Lane 43 r6 re-pin (Pascard only): the UPLC-sharing lane adds the
   Factor_model (shared flat cost model) and Share_post_factor
   (post-factor sharing pass) modules to the wrapped cabol_uplc
   library (new Cabol_uplc__Factor_model and
   Cabol_uplc__Share_post_factor units) and moves the cost-model
   code out of Optimize into Factor_model; Optimize.mli keeps its
   interface (plus the lane-42 factor_flat_bits re-export, same
   type). Public signatures (Lower/Pascard/Surface_bridge .mli)
   and the installed pascard unit inventory are unchanged;
   consumers rebuild against the new imported Cabol_uplc CRC.
   Lower and Surface_bridge do not move (verified: Lower still
   77f7a63cb2e899029c2c8a7863181972, bridge still
   24c801bb1e880035ed297c678475e207); main d74a24b2d passes with
   the lane-42 pin, so the lane-43 tree is the sole mover.
   Lane 48r4 merge re-pin (Pascard only): merging main 4d9041ab3 (lane
   49) into the lane-48 branch combines both transitive closures, so
   the digest is neither side's: recomputed from a fresh
   @install build of the merged tree via ocamlobjinfo
   (Interfaces imported row for Cabol_pascard__Pascard). Lower and
   Surface_bridge are unchanged by the merge.

   Lane 48r5 merge re-pin (Pascard only): merging main d74a24b2d
   (lanes 42 and 52) into the lane-48 branch combines all three
   transitive closures, so the digest is neither side's: recomputed
   from a fresh @install build of the merged tree via ocamlobjinfo
   (Interfaces imported row for Cabol_pascard__Pascard). Lower and
   Surface_bridge are unchanged by the merge.

   Lane 43 r10 merge re-pin (Pascard only): merging main bc4133c59
   (lane 48 purpose-shape parity + PasCard withdrawal-key fix) into
   the lane-43 branch combines both transitive closures, so the
   digest is neither side's (HEAD 4ffdc7a8, main dc7d886e):
   recomputed from a fresh @install build of the merged tree via
   ocamlobjinfo (self row for Cabol_pascard__Pascard,
   8f121752edb5151839813ee8562e59b3). Lower and Surface_bridge
   are unchanged by the merge (Lower still
   77f7a63cb2e899029c2c8a7863181972, bridge still
   24c801bb1e880035ed297c678475e207). *)
(* Lane 57 r2 (D2 reject-kind rule, 2026-11-05): R1 adds the [d2] bit
   (plus [d2_on]/[with_d2_for_level]) to [Check_policy.t], so the
   Check_policy interface CRC moves and every CMI naming
   [Check_policy.t]/[Check_policy.cli] moves with it. Pascard names
   both ([resolve_check_policy] and the [compile_*_with] entries), so
   Pascard moves 8f121752edb5151839813ee8562e59b3 ->
   bb57699614dd1581fe4de216342bb0c9 (self row of a fresh @install
   build, confirmed by direct ocamlobjinfo as well as this test).
   Lower names no Check_policy type, so Lower still
   77f7a63cb2e899029c2c8a7863181972 (verified on the same fresh
   install tree); Surface_bridge's row in Pascard's import table is
   still 24c801bb1e880035ed297c678475e207. *)
(* Lane 88 r26: Lower left the installed library; the digest pin retires
   with the unit (absence pinned in test_approved_pascard_cmi_digest). *)
let _lower_cmi_digest_retired = "f7f11c229d75527c27b64cb6cb2d361f"
(* Lane 60 r3 (P4 roundtrip-keep bisection switch): Part A adds
   [p4_roundtrip_keep] to [Check_policy] (.mli), so the Check_policy
   interface CRC moves and every CMI naming [Check_policy.t] moves
   with it. Pascard names [Check_policy.t] (EP decode builder
   policy), so Pascard moves bb57699614dd1581fe4de216342bb0c9 ->
   bc0b4ec14dfa61189fb02c6cf887f54f (Interfaces imported row for
   Cabol_pascard__Pascard of a fresh @install build, confirmed by
   direct ocamlobjinfo as well as this test). Transform's .mli is
   untouched and Lower/bridge name no Check_policy type, so Lower
   still 77f7a63cb2e899029c2c8a7863181972 (its assert passes) and
   bridge still 24c801bb1e880035ed297c678475e207. The src/ diff
   since round-2 HEAD is exactly check_policy.{ml,mli} +
   transform.ml, so no other closure member can have moved. *)
(* Lane 95 r2 (datum-none bisection switch): Part A adds
   [datumnone_disabled_by_env] to [Check_policy] (.mli), so the
   Check_policy interface CRC moves (73cf525c2355bf68c257dcb6ff770287)
   and every CMI naming [Check_policy.t] moves with it. Pascard names
   [Check_policy.t], so Pascard moves bc0b4ec14dfa61189fb02c6cf887f54f
   -> 111426f211db0009148c1ea85ff1f84f (Interfaces imported row for
   Cabol_pascard__Pascard of a fresh @install build, confirmed by
   direct ocamlobjinfo as well as this test). Transform's .mli is
   untouched and Lower/bridge name no Check_policy type, so Lower and
   bridge are unchanged. *)
(* Lane 96 r4 item 1 (690dd004a, ledger-context opt-out): [suppressed_classes]
   and [refusal_for] join [Check_policy] (.mli), so the Check_policy
   interface CRC moves (40bad47276edb4beda6b6a6303865a34) and every CMI
   naming [Check_policy.t] moves with it. Pascard names [Check_policy.t],
   so Pascard moves 111426f211db0009148c1ea85ff1f84f ->
   b21510d8c91be76b553ecb9c6bd69245 (Interfaces imported row for
   Cabol_pascard__Pascard of a fresh @install build, confirmed by
   direct ocamlobjinfo as well as this test). No .mli under src/pascard
   changed in ab6a0c708..HEAD, so this is an imported-CRC move with no
   PasCard interface change; Lower and bridge name no Check_policy type
   in their interfaces, so Lower and bridge are unchanged. *)
(* Lane 99 item 1 (D2 decided faults, a724e5d33): [d2_checks_wanted]
   joins [Check_policy] (.mli), so the Check_policy interface CRC moves
   and every CMI naming [Check_policy.t] moves with it. Pascard names
   [Check_policy.t], so Pascard moves b21510d8c91be76b553ecb9c6bd69245
   -> 5bb8d7b656cb49bfb64578551b135b3b (Interfaces imported row for
   Cabol_pascard__Pascard of a fresh @install build, confirmed by
   direct ocamlobjinfo as well as this test). No .mli under src/pascard
   changed in a26f2e900..HEAD, so this is an imported-CRC move with no
   PasCard interface change; Lower and bridge name no Check_policy type
   in their interfaces, so Lower and bridge are unchanged. *)
(* Lane 88 r22 DO(2): re-pinned after the older-route cluster deletion
   (Canonical_v2, Recovery_vault, Surface_bridge, Surface_resolve,
   V2_teaching removed from the library; Canonical_v2 sig removed from
   pascard.mli). The library alias CRC moves with the member set, so the
   alias row inside the Lower and Pascard import tables moves and both
   digests move with it; neither interface changed shape otherwise. The
   Surface_bridge digest pin went with the deleted unit. *)
(* Lane 88 r26 DO(1): facade trim re-pin after the retired host-IR
   surface left the installed library (self row of a fresh @install
   build, confirmed by direct ocamlobjinfo as well as this test). *)
(* Phase 3.5 Option B post-Batch-2 re-pin: the merge joins the Option B
   Midnight_* alias units to the Batch-2 installed wrapper, so the
   Pascard self CRC moves 8d637df5.. -> 84281fdd.. (Interfaces imported
   row for Cabol_pascard__Pascard of a fresh @install build, confirmed by
   direct ocamlobjinfo as well as this test). Same value as the Batch-1
   trial re-pin: the wrapper alias delta is identical. The resolution
   keeps the Batch-2 trimmed pascard.mli (ours-wins per runbook);
   Lower/Surface_bridge stay retired. *)
(* Wave -1 open-world consolidation re-pin (commit 618c0ebb1): the
   retired output_datum unit leaves the installed wrapper and the
   backend .mli files gain the Wave -1 deprecation notes, so the
   Pascard self CRC moves 84281fdd.. -> 6de316b4.. (self row for
   Cabol_pascard__Pascard of a fresh @install build, confirmed by
   direct ocamlobjinfo as well as this test). No pascard.mli shape
   change; Lower/Surface_bridge stay retired. *)
let pascard_cmi_digest = "6de316b4e11696ab546b7feba69106c8"
let pascard_unit = "Cabol_pascard__Pascard"

let run_capture cmd =
  let stdout_path = Filename.temp_file "pc03_inst_out_" ".txt" in
  let stderr_path = Filename.temp_file "pc03_inst_err_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" cmd (Filename.quote stdout_path)
             (Filename.quote stderr_path))
      in
      let read path =
        let channel = open_in_bin path in
        let data = really_input_string channel (in_channel_length channel) in
        close_in channel;
        data
      in
      (status, read stdout_path, read stderr_path))

let findlib_path () =
  let channel = Unix.open_process_in "ocamlfind printconf path" in
  let rec loop acc =
    match input_line channel with
    | line -> loop (line :: acc)
    | exception End_of_file -> List.rev acc
  in
  let lines = loop [] in
  ignore (Unix.close_process_in channel);
  String.concat ":" lines

let ocamlobjinfo_bin () =
  match Sys.getenv_opt "OCAMLOBJINFO" with
  | Some path -> path
  | None -> "ocamlobjinfo"

let ocamlobjinfo_text path =
  let cmd =
    Printf.sprintf "%s %s" (Filename.quote (ocamlobjinfo_bin ()))
      (Filename.quote path)
  in
  let status, stdout, stderr = run_capture cmd in
  if status <> 0 then
    assert_failure
      (Printf.sprintf "ocamlobjinfo %s failed (%d)\nstdout=%s\nstderr=%s" path
         status stdout stderr);
  stdout

let is_hex32 s =
  String.length s = 32
  && String.for_all
       (function '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true | _ -> false)
       s

let parse_import_line line =
  let tokens =
    line |> String.trim |> String.split_on_char '\t'
    |> List.concat_map (String.split_on_char ' ')
    |> List.filter (fun tok -> tok <> "")
  in
  match tokens with
  | crc :: name :: _ when is_hex32 crc -> Some (crc, name)
  | _ -> None

let imported_interfaces text =
  let lines = String.split_on_char '\n' text in
  let rec drop_until = function
    | [] -> []
    | line :: rest ->
        if String.trim line = "Interfaces imported:" then rest
        else drop_until rest
  in
  let rec take acc = function
    | [] -> List.rev acc
    | line :: rest -> (
        match parse_import_line line with
        | Some row -> take (row :: acc) rest
        | None -> if String.trim line = "" then take acc rest else List.rev acc)
  in
  take [] (drop_until lines)

let unit_crc ~unit_name interfaces =
  match List.find_opt (fun (_, name) -> String.equal name unit_name) interfaces
  with
  | Some (crc, _) -> crc
  | None ->
      assert_failure
        (Printf.sprintf "ocamlobjinfo has no Interfaces imported row for %s"
           unit_name)

let install_ready () =
  Sys.file_exists (Filename.concat install_pascard_lib "cabol_pascard.cmi")

let find_install_cmi ~suffix_ci =
  let entries =
    try Array.to_list (Sys.readdir install_pascard_lib) with _ -> []
  in
  List.find_opt
    (fun name ->
      String.equal (String.lowercase_ascii name) (String.lowercase_ascii suffix_ci))
    entries
  |> Option.map (Filename.concat install_pascard_lib)

let find_install_cmi_private ~suffix_ci =
  let dir = Filename.concat install_pascard_lib ".private" in
  let entries = try Array.to_list (Sys.readdir dir) with _ -> [] in
  List.find_opt
    (fun name ->
      String.equal (String.lowercase_ascii name) (String.lowercase_ascii suffix_ci))
    entries
  |> Option.map (Filename.concat dir)

let contains text needle =
  let n = String.length needle in
  let rec loop index =
    index + n <= String.length text
    && (String.sub text index n = needle || loop (index + 1))
  in
  n = 0 || loop 0

(* ocamlopt writes the .cmi/.cmx/.o next to the file it compiles. Compile a
   copy in a private temporary directory and remove it afterwards, so the
   test leaves no objects under test/pascard (the cost loop refuses any
   changed path under test/) or in $TMPDIR. The copy keeps the base name,
   so the module name is unchanged. *)
let rec remove_tree path =
  if Sys.is_directory path then begin
    Array.iter (fun name -> remove_tree (Filename.concat path name)) (Sys.readdir path);
    Sys.rmdir path
  end else Sys.remove path

let with_scratch_dir f =
  let dir = Filename.temp_dir "pc03_build_" "" in
  Fun.protect ~finally:(fun () -> try remove_tree dir with _ -> ()) (fun () -> f dir)

let copy_into dir source =
  let ic = open_in_bin source in
  let text = Fun.protect ~finally:(fun () -> close_in ic)
      (fun () -> really_input_string ic (in_channel_length ic)) in
  let copy = Filename.concat dir (Filename.basename source) in
  let oc = open_out_bin copy in
  Fun.protect ~finally:(fun () -> close_out oc) (fun () -> output_string oc text);
  copy

let compile_against_install ~warn_error source output =
  Printf.sprintf
    "OCAMLPATH=%s:%s ocamlfind ocamlopt -package cabol.pascard -linkpkg %s -o \
     %s %s"
    (Filename.quote install_root)
    (Filename.quote (findlib_path ()))
    (if warn_error then "-w +8 -warn-error +8" else "")
    (Filename.quote output) (Filename.quote source)

let test_approved_pascard_cmi_digest _ =
  skip_if (not (install_ready ()))
    "dune build @install has not produced lib/cabol/pascard";
  (* Lane 88 r26: Lower left the installed library — absent everywhere. *)
  (match find_install_cmi ~suffix_ci:"cabol_pascard__lower.cmi" with
  | Some path ->
      assert_failure ("retired Cabol_pascard__Lower.cmi still installed: " ^ path)
  | None -> ());
  (match find_install_cmi_private ~suffix_ci:"cabol_pascard__lower.cmi" with
  | Some path ->
      assert_failure
        ("retired Cabol_pascard__Lower.cmi still installed (private): " ^ path)
  | None -> ());
  let pascard_cmi =
    match find_install_cmi ~suffix_ci:"cabol_pascard__pascard.cmi" with
    | Some path -> path
    | None -> assert_failure "installed Cabol_pascard__Pascard.cmi missing"
  in
  let pascard_info = ocamlobjinfo_text pascard_cmi in
  let pascard_crc =
    unit_crc ~unit_name:pascard_unit (imported_interfaces pascard_info)
  in
  (* Lane 88 r22 DO(2): the Surface_bridge CMI is gone with the deleted
     unit; its digest pin and parse_fc05_recovery absence pin go with it. *)
  (match find_install_cmi ~suffix_ci:"cabol_pascard__surface_bridge.cmi" with
  | Some path ->
      assert_failure
        ("retired Cabol_pascard__Surface_bridge.cmi still installed: " ^ path)
  | None -> ());
  assert_equal
    ~msg:
      (Printf.sprintf "Cabol_pascard__Pascard CMI digest must match PC-03\n%s"
         pascard_info)
    pascard_cmi_digest pascard_crc

let test_bound_operand_source_client _ =
  skip_if (not (install_ready ()))
    "dune build @install has not produced lib/cabol/pascard";
  assert_bool "PC-03 client source present" (Sys.file_exists client_source);
  (* Lane 88 r26: the client links the test-only legacy Lower, which is
     not installed — compiling it against the installed package must
     FAIL (nothing installed lowers an older-surface bound operand). *)
  with_scratch_dir (fun dir ->
      let out_exe = Filename.concat dir "pc03_bound_operand.exe" in
      let cmd =
        compile_against_install ~warn_error:true (copy_into dir client_source) out_exe
      in
      let status, stdout, stderr = run_capture cmd in
      let blob = stdout ^ stderr in
      assert_bool
        (Printf.sprintf
           "PC-03 bound_operand client must refuse against install\nstdout=%s\nstderr=%s"
           stdout stderr)
        (status <> 0);
      assert_bool "unbound legacy module diagnostic"
        (contains blob "Unbound module"))

let test_old_exhaustive_matcher_is_nonexhaustive _ =
  skip_if (not (install_ready ()))
    "dune build @install has not produced lib/cabol/pascard";
  (* Lane 88 r26: Lower is gone from the install tree, so the old matcher
     no longer even links — the refusal names the unbound module. *)
  with_scratch_dir (fun dir ->
      let source = Filename.concat dir "pc03_old_matcher.ml" in
      let output = Filename.concat dir "pc03_old_matcher.exe" in
      let channel = open_out_bin source in
      output_string channel
        "let classify = function\n\
        \  | Cabol_pascard.Lower.Op_none -> \"none\"\n\
        \  | Cabol_pascard.Lower.Op_datum _ -> \"datum\"\n\
        \  | Cabol_pascard.Lower.Op_datum_subrange _ -> \"subrange\"\n\
        \  | Cabol_pascard.Lower.Op_redeemer -> \"redeemer\"\n\
         let () = print_endline (classify Cabol_pascard.Lower.Op_none)\n";
      close_out channel;
      let cmd = compile_against_install ~warn_error:true source output in
      let status, stdout, stderr = run_capture cmd in
      let blob = stdout ^ stderr in
      assert_bool
        (Printf.sprintf
           "retired Lower matcher must fail against install\n\
            stdout=%s\n\
            stderr=%s"
           stdout stderr)
        (status <> 0);
      assert_bool "unbound module diagnostic" (contains blob "Unbound module"))

let suite =
  "pascard-pc03-installed-api"
  >::: [
         "Lower absent, Pascard CMI digest matches approved PC-03"
         >:: test_approved_pascard_cmi_digest;
         "Op_datum_record source-client refuses against install"
         >:: test_bound_operand_source_client;
         "old exhaustive bound_operand matcher is unbound"
         >:: test_old_exhaustive_matcher_is_nonexhaustive;
       ]

let () = run_test_tt_main suite
