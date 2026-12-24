(* Lane D-S (gap-closure 2026-10-03): the datum-schema product library.

   These tests pin the mined census against the corpus artifacts (counts
   are the artifact-derived numbers, re-derivable with the greps in the
   lane report), the determinism/totality of the loader, the canonical
   shapes of real corpus modules (value-level: constructor, tag, ordered
   typed fields), the recorded collision alternates, and the CALL-spelling
   family the cabol hook rides. *)

open OUnit2
open Family_datums

let m = load ()

(* [find] is Family_datums.find (opened above); [must_find] unwraps. *)
let must_find name =
  match find name with
  | Some s -> s
  | None -> assert_failure ("module not found: " ^ name)

(* ------------------------------------------------------------------ *)
(* Census: the mined-module census matches the artifacts exactly.       *)

let test_census_stats _ =
  let lines, units, mods = census_stats () in
  (* Grep-derived baselines (see DS-REPORT.md §census):
       grep -rn --include='*.karda' -E 'imports:`PlutusV3`[A-Za-z0-9_]+;'   -> 123
       grep -rn --include='*.abas'  -E '^\s*USES [A-Za-z0-9_]+'             ->  90
       grep -rn --include='*.clog'  -E '^:- use_module\([a-z0-9_]+\)\.' (minus cardano_plutus_v3) -> 97 *)
  assert_equal ~msg:"import lines" 310 lines ~printer:string_of_int;
  assert_equal ~msg:"distinct units" 124 units ~printer:string_of_int;
  assert_equal ~msg:"distinct modules" 135 mods ~printer:string_of_int

let test_census_language_split _ =
  let count lang =
    List.length
      (List.filter (fun (l, _, _) -> l = lang) census_rows) in
  assert_equal 123 (count "KARDA") ~printer:string_of_int;
  assert_equal 90 (count "ABAS") ~printer:string_of_int;
  assert_equal 97 (count "CLOG") ~printer:string_of_int

let test_census_rows_all_resolve _ =
  List.iter
    (fun (lang, unit, modname) ->
      match find modname with
      | Some _ ->
          assert_bool
            (Printf.sprintf "%s/%s: unit %s missing from census row" lang modname unit)
            (List.exists (fun (_, u, _) -> u = unit) census_rows)
      | None ->
          assert_failure
            (Printf.sprintf "census row (%s, %s, %s) does not resolve" lang unit modname)
      )
    census_rows

let test_census_no_placeholder_module _ =
  (* The campaign's cardano_plutus_v3 context module is not a datum product
     and must not appear (the clog census explicitly excludes it). *)
  assert_bool
    "cardano_plutus_v3 must not be a datum module"
    (not (List.exists (fun (_, _, m) -> m = "CardanoPlutusV3") census_rows))

(* ------------------------------------------------------------------ *)
(* Loader: deterministic and total.                                     *)

let test_loader_deterministic _ =
  assert_equal ~msg:"load () = load ()" (load ()) (load ());
  assert_equal ~msg:"modules () = load ()" (modules ()) (load ());
  let sorted m =
    m = List.sort (fun a b -> compare a.module_name b.module_name) m in
  assert_bool "load () is sorted by module_name" (sorted m)

let test_loader_total_over_census _ =
  List.iter
    (fun (_, _, modname) ->
      assert_bool ("total over census: " ^ modname)
        (Option.is_some (find modname)))
    census_rows

(* ------------------------------------------------------------------ *)
(* Real corpus module names resolve (>= 5 required by the work order;   *)
(* these are the exact spellings the artifacts import).                 *)

let test_real_corpus_modules_resolve _ =
  let camel =
    [ "VestingDatumV1"; "PoolDatumV1"; "AuctionDatumV1"; "EscrowDatumV1";
      "MarloweDataV1"; "CampaignDatumV1"; "TimeLockDatumV1"; "ZkLoginDatumV1";
      "PingPongStateV1"; "SimpleScriptV1" ] in
  List.iter
    (fun n ->
      assert_bool ("camel resolves: " ^ n) (Option.is_some (find n)))
    camel;
  let snake =
    [ "vesting_datum_v1"; "pool_datum_v1"; "auction_datum_v1"; "escrow_datum_v1";
      "marlowe_data_v1"; "crowdfund_state_datum_v1"; "escrow_state_v1";
      "sealed_bid_auction_state_v1" ] in
  List.iter
    (fun n ->
      assert_bool ("snake resolves: " ^ n) (Option.is_some (find_snake n)))
    snake

let test_find_is_case_insensitive_and_dual_spelling _ =
  let a = must_find "VESTINGDATUMV1" in
  let b = must_find "vesting_datum_v1" in
  assert_equal a.module_name b.module_name;
  assert_equal "VestingDatumV1" (normalize "vesting_datum_v1");
  assert_equal "VestingDatumV1" (normalize "VestingDatumV1");
  assert_equal "vesting_datum_v1" (snake_of_camel "VestingDatumV1")

(* ------------------------------------------------------------------ *)
(* Canonical shapes: value-level pins for representative mined modules. *)

let test_vesting_datum_v1_shape _ =
  let s = must_find "VestingDatumV1" in
  let p =
    match primary s with
    | Some p -> p
    | None -> assert_failure "VestingDatumV1 has no primary constructor" in
  assert_equal ~msg:"VestingDatumV1 ctor" "VestingDatum" p.cname;
  assert_equal ~msg:"VestingDatumV1 tag" 0 p.ctag;
  let names = List.map (fun f -> f.fname) p.cfields in
  assert_equal ~msg:"VestingDatumV1 fields (fixture-attested 2-field shape)"
    [ "beneficiary"; "deadline" ] names;
  (match p.cfields with
   | [ beneficiary; deadline ] ->
       assert_equal T_pub_key_hash beneficiary.ftype;
       assert_equal T_posix_time deadline.ftype
   | _ -> assert_failure "VestingDatumV1 field types");
  (* The recorded corpus collision: five divergent unit shapes are cited. *)
  assert_bool
    "VestingDatumV1 records its divergent unit shapes as cited alternates"
    (List.length s.alternates >= 5)

let test_time_lock_datum_v1_shape _ =
  let p =
    match primary (must_find "TimeLockDatumV1") with
    | Some p -> p
    | None -> assert_failure "TimeLockDatumV1 primary" in
  assert_equal "TimeLockDatum" p.cname;
  assert_equal [ "lockUntil"; "owner"; "beneficiary" ]
    (List.map (fun f -> f.fname) p.cfields);
  (match p.cfields with
   | [ lock_until; owner; beneficiary ] ->
       assert_equal T_posix_time lock_until.ftype;
       assert_equal T_pub_key_hash owner.ftype;
       assert_equal T_pub_key_hash beneficiary.ftype
   | _ -> assert_failure "TimeLockDatumV1 field types")

let test_pool_datum_v1_shape_and_alternates _ =
  let s = must_find "PoolDatumV1" in
  let p = Option.get (primary s) in
  assert_equal "PoolDatum" p.cname;
  (* Wave 5B 5d: the CU-043 PoolDatum has eight source fields
     (types/pool.ak 6-34; cabol banner: fields 5 fee_manager,
     6 market_open, 7 protocol_fees). The former six-field list pinned
     the defect. *)
  assert_equal
    [ "identifier"; "assets"; "circulatingLp"; "bidFeesPer10Thousand";
      "askFeesPer10Thousand"; "feeManager"; "marketOpen"; "protocolFees" ]
    (List.map (fun f -> f.fname) p.cfields);
  (* The corpus records three different PoolDatumV1 shapes across units. *)
  assert_bool "PoolDatumV1 alternates record the sibling shapes"
    (List.length s.alternates >= 2);
  (* Wave 5B 5d: UAdaStakingPosition's blueprint constructor index is 1
     (util.py:36-45, blueprint constructor index 1), not 0. *)
  let u = must_find "UadaDatumV1" in
  let up = Option.get (primary u) in
  assert_equal "UAdaStakingPosition" up.cname;
  assert_equal ~msg:"UAdaStakingPosition ctag" 1 up.ctag;
  assert_equal [ "policy_id"; "token_name" ]
    (List.map (fun f -> f.fname) up.cfields)

let test_multi_constructor_modules _ =
  (* CardaLog lane-declared state modules: nullary constructor ladders. *)
  let s = must_find "EscrowStateV1" in
  assert_equal ~msg:"escrow_state_v1 stage count" 4 (List.length s.constructors);
  assert_equal [ "escrow_state_awaiting_deposit"; "escrow_state_awaiting_resolution";
                 "escrow_state_dispute_window"; "escrow_state_arbitration" ]
    (List.map (fun c -> c.cname) s.constructors);
  assert_equal [ 0; 1; 2; 3 ]
    (List.map (fun c -> c.ctag) s.constructors);
  let ping = must_find "PingPongStateV1" in
  assert_equal 3 (List.length ping.constructors);
  List.iter
    (fun c -> assert_equal 0 (List.length c.cfields))
    ping.constructors

let test_field_access_helpers _ =
  let s = must_find "VestingDatumV1" in
  let f0 = Option.get (field_at s ~pos:0) in
  assert_equal "beneficiary" f0.fname;
  let f1 = Option.get (field_named s "DEADLINE") in
  assert_equal T_posix_time f1.ftype;
  assert_bool "unknown field is None"
    (Option.is_none (field_named s "not_a_field"))

let test_shape_unrecorded_modules_stay_name_resolvable _ =
  (* Honest mining: modules no unit record shapes carry no constructors —
     never an invented shape. *)
  let unrecorded = [ "FactoryDatumV1"; "StorageDatumV1"; "RegistryDatumV1";
                     "PoolConfigDatumV1"; "PoolStateDatumV1" ] in
  List.iter
    (fun n ->
      let s = must_find n in
      assert_equal ~msg:(n ^ " shape unrecorded") [] s.constructors;
      assert_bool (n ^ " note discloses the limit") (Option.is_some s.note);
      assert_bool (n ^ " shape_source cites the unit record")
        (String.length s.shape_source > 10))
    unrecorded

let test_every_schema_carries_a_citation _ =
  List.iter
    (fun s ->
      assert_bool
        ("schema citation: " ^ s.module_name)
        (String.length s.shape_source >= 10))
    m

(* Round-2 review finding 2: the report's alternate-record numbers are now
   test-enforced against the data file (the round-1 report prose said 38;
   the dossier's recount said 39; the file carries 37 across 23 modules —
   pinned here from the compiled library, cross-checked by two independent
   escape-aware parses of family_datums_data.ml). *)
let test_alternates_counts _ =
  let alts name = List.length (must_find name).alternates in
  let total = List.fold_left (fun acc s -> acc + List.length s.alternates) 0 m in
  let modules_with =
    List.length (List.filter (fun s -> s.alternates <> []) m) in
  assert_equal ~msg:"total cited alternate records" 37 total
    ~printer:string_of_int;
  assert_equal ~msg:"modules carrying cited alternates" 23 modules_with
    ~printer:string_of_int;
  (* The report §6 collision enumeration, pinned: *)
  assert_equal ~msg:"VestingDatumV1 alternates" 6 (alts "VestingDatumV1")
    ~printer:string_of_int;
  assert_equal ~msg:"ConfigV1 alternates" 3 (alts "ConfigV1")
    ~printer:string_of_int;
  assert_equal ~msg:"PoolDatumV1 alternates" 3 (alts "PoolDatumV1")
    ~printer:string_of_int;
  List.iter
    (fun n ->
      assert_equal ~msg:(n ^ " alternates") 2 (alts n)
        ~printer:string_of_int)
    [ "AuctionDatumV1"; "AuctionStateV1"; "EscrowDatumV1"; "ListingDatumV1";
      "SwapDatumV1" ];
  List.iter
    (fun n ->
      assert_equal ~msg:(n ^ " alternates") 1 (alts n)
        ~printer:string_of_int)
    [ "IdentityDatumV1"; "LotteryDatumV1"; "ProxyDatumV1" ]

(* ------------------------------------------------------------------ *)
(* Spelling helpers.                                                    *)

let test_snake_camel_roundtrip _ =
  List.iter
    (fun s ->
      let n = s.module_name in
      assert_equal ~msg:(n ^ " roundtrip") n
        (camel_of_snake (snake_of_camel n)))
    m

(* ------------------------------------------------------------------ *)
(* CALL-spelling family.                                                *)

let test_call_spelling_resolution _ =
  let open Family_datums in
  assert_bool "family prefix" (is_call_spelling "datum-schema-vesting_datum_v1");
  assert_bool "family prefix is case-insensitive"
    (is_call_spelling "DATUM-SCHEMA-VestingDatumV1");
  assert_bool "non-family name" (not (is_call_spelling "tx-valid-from"));
  assert_bool "bare prefix is inside the family (unknown-module path)"
    (is_call_spelling "datum-schema-");
  let r = Option.get (resolve_call_spelling "datum-schema-vesting_datum_v1") in
  assert_equal "VestingDatumV1" (fst r).module_name;
  assert_equal "datum-schema-vesting_datum_v1" (snd r);
  let r2 = Option.get (resolve_call_spelling "DATUM-SCHEMA-VestingDatumV1") in
  assert_equal "VestingDatumV1" (fst r2).module_name;
  assert_bool "unknown module inside family does not resolve"
    (Option.is_none (resolve_call_spelling "datum-schema-not_a_real_module"))

let test_call_spelling_covers_all_shaped_modules _ =
  List.iter
    (fun s ->
      match s.constructors with
      | [] -> ()
      | _ ->
          assert_bool
            ("call spelling resolves: " ^ s.module_name)
            (Option.is_some
               (resolve_call_spelling
                  (call_spelling_of_module s))))
    m

(* ------------------------------------------------------------------ *)
(* WP2 (lane 50 r3): the appended AdaBasic DIM constructors. Each new
   constructor carries the tag-0 record the unit's DIM names, with every
   field on the four-type decode surface in source order; pre-existing
   constructors are untouched (their pins above still hold). *)

let test_wp2_authored_constructors _ =
  let open Family_datums in
  let check module_name cname ctag names types =
    let s = must_find module_name in
    match
      List.find_opt (fun c -> c.cname = cname) s.constructors
    with
    | None -> assert_failure (module_name ^ " records no " ^ cname)
    | Some c ->
        assert_equal ~msg:(module_name ^ "." ^ cname ^ " tag") ctag c.ctag;
        assert_equal ~msg:(module_name ^ "." ^ cname ^ " fields") names
          (List.map (fun f -> f.fname) c.cfields);
        assert_equal ~msg:(module_name ^ "." ^ cname ^ " field types") types
          (List.map (fun f -> type_to_string f.ftype) c.cfields)
  in
  check "TwoPartyEscrowDatumV1" "TwoPartyEscrowDatum" 0
    [ "deadline"; "buyer"; "seller"; "price" ]
    [ "posix_time"; "pub_key_hash"; "pub_key_hash"; "int" ];
  check "EscrowDatumV1" "EscrowDatum" 0
    [ "contributor"; "deadline" ]
    [ "pub_key_hash"; "posix_time" ];
  check "HtlcConfigV1" "HtlcConfig" 0
    [ "committer"; "receiver"; "image"; "timeout" ]
    [ "pub_key_hash"; "pub_key_hash"; "bytes"; "posix_time" ];
  check "PartiesDatumV1" "PartiesDatum" 0
    [ "owner"; "recipient" ]
    [ "pub_key_hash"; "pub_key_hash" ];
  check "PaymentSplitterDatumV1" "PaymentSplitterDatum" 0
    [ "owner" ] [ "pub_key_hash" ];
  check "VestingParamsV1" "VestingParams" 0
    [ "source"; "beneficiary"; "fee_address"; "fee"; "deadline"; "limit" ]
    [ "pub_key_hash"; "pub_key_hash"; "pub_key_hash"; "int"; "posix_time";
      "int" ];
  check "IDStateV1" "IDState" 0
    [ "HolderAddress"; "AuthorityAddress" ]
    [ "pub_key_hash"; "pub_key_hash" ];
  check "SignerDatumV1" "SignerDatum" 0
    [ "RequiredSigner" ] [ "pub_key_hash" ];
  check "FluidSwapDatumV1" "FluidSwapDatum" 0
    [ "HashedPassword"; "OwnerAdaPubkeyHash"; "Deadline";
      "ExternalUserChainPubkey" ]
    [ "bytes"; "pub_key_hash"; "posix_time"; "bytes" ];
  (* The previously shapeless modules now resolve a shape; the pinned
     shape-unrecorded five are untouched (their pin above still holds). *)
  List.iter
    (fun n ->
      assert_bool (n ^ " now records a shape")
        ((must_find n).constructors <> []))
    [ "SignerDatumV1"; "FluidSwapDatumV1" ]

(* ------------------------------------------------------------------ *)

let suite =
  "family_datums (lane D-S mined library)"
  >::: [
         "census stats match the artifact greps" >:: test_census_stats;
         "census language split" >:: test_census_language_split;
         "every census row resolves" >:: test_census_rows_all_resolve;
         "no placeholder context module" >:: test_census_no_placeholder_module;
         "loader deterministic and total" >:: test_loader_deterministic;
         "loader total over census" >:: test_loader_total_over_census;
         "real corpus module names resolve" >:: test_real_corpus_modules_resolve;
         "dual-spelling case-insensitive find" >::
         test_find_is_case_insensitive_and_dual_spelling;
         "VestingDatumV1 canonical shape + collision alternates" >::
         test_vesting_datum_v1_shape;
         "TimeLockDatumV1 shape" >:: test_time_lock_datum_v1_shape;
         "PoolDatumV1 shape and alternates" >:: test_pool_datum_v1_shape_and_alternates;
         "multi-constructor state modules" >:: test_multi_constructor_modules;
         "field access helpers" >:: test_field_access_helpers;
         "shape-unrecorded modules stay name-resolvable" >::
         test_shape_unrecorded_modules_stay_name_resolvable;
         "WP2 appended AdaBasic DIM constructors" >::
         test_wp2_authored_constructors;
         "every schema carries a citation" >:: test_every_schema_carries_a_citation;
         "cited-alternate counts (report §1/§6 pinned)" >::
         test_alternates_counts;
         "snake/camel roundtrip over all modules" >:: test_snake_camel_roundtrip;
         "CALL-spelling resolution" >:: test_call_spelling_resolution;
         "CALL spelling covers all shaped modules" >::
         test_call_spelling_covers_all_shaped_modules;
       ]

let () = run_test_tt_main suite
