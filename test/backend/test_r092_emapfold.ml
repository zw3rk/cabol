(** R1-1 (0.9.2, owner ruling 1A): [EMapFold] folds entries in forward
    ledger-map order (head-to-tail left fold over the wire [MapData]
    pair list), unified with [EFold] over a [UserList] of a [TMap].

    The OCaml [forward_fold] below is the independent oracle: it is the
    exact denotation of the Blaster predicate bounded scans in
    [blaster_predicate_internal.ml]
    ([lean_bounded_data_value_asset_quantity_expr] scans the policy
    list head-to-tail, first match within the bound wins), so
    runtime-vs-oracle agreement here is the predicate-vs-runtime
    differential gate for empty / singleton / 2-entry / 3-entry /
    bounded-prefix / lovelace-first shapes. *)

open OUnit2
open Cir_test_support

module ER = Cabol_backend.Eval_reference

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let mini ?purpose ?(params = []) ?(fns = []) name body =
  {
    IR.prog_name = name;
    language_id = None;
    purpose;
    script_params = params;
    check_policy = IR.Strict_lengths;
    source_path = "r092-emapfold.cabol";
    fns;
    body;
  }

let bare_ctx ?mint ?(redeemer = uC 1 []) () =
  ctx_of ?mint ~inputs:[] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer ~scriptinfo:(uC 1 [])
    ()

let check ctx_data label prog =
  let _out, arts = compile_outcome O.O1 prog in
  (match ER.evaluate_validator_with_data arts ctx_data with
  | ER.Success _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: Eval_reference expected accept, got %s" label
           (ER.string_of_outcome other)));
  if pluc_on_path () then
    assert_pluc_accept ~label (compile_text O.O1 prog) ctx_data

let req_int name e expected rest =
  reqn name (ebinop IR.Eq e (eint expected)) rest

let emapfold m acc_ty init acc key value body =
  IR.EMapFold
    ( {
        map_fold_map = m;
        map_fold_acc_ty = acc_ty;
        map_fold_acc_init = init;
        map_fold_acc = acc;
        map_fold_key = key;
        map_fold_value = value;
        map_fold_body = body;
      },
      fresh_sp () )

let forward_fold entries =
  List.fold_left (fun acc (_k, v) -> (acc * 10) + v) 0 entries

let reverse_fold entries =
  List.fold_left (fun acc (_k, v) -> (acc * 10) + v) 0 (List.rev entries)

let t_imap = IR.TMap { key = IR.TInt; value = IR.TInt }

let redeemer_map entries =
  uM (List.map (fun (k, v) -> (uI k, uI v)) entries)

let mapfold_val_prog expected =
  mini "r092-emapfold-val"
    (elet "m" t_imap
       (IR.ERedeemer (t_imap, fresh_sp ()))
       (req_int "fwd"
          (emapfold (evar "m") IR.TInt (eint 0) "acc" "k" "v"
             (ebinop IR.Add
                (ebinop IR.Mul (evar "acc") (eint 10))
                (evar "v")))
          expected eunit))

let mapfold_key_prog expected =
  mini "r092-emapfold-key"
    (elet "m" t_imap
       (IR.ERedeemer (t_imap, fresh_sp ()))
       (req_int "fwd"
          (emapfold (evar "m") IR.TInt (eint 0) "acc" "k" "v"
             (ebinop IR.Add
                (ebinop IR.Mul (evar "acc") (eint 100))
                (evar "k")))
          expected eunit))

let efold_map_prog expected =
  mini "r092-efold-map"
    (elet "m" t_imap
       (IR.ERedeemer (t_imap, fresh_sp ()))
       (req_int "fwd"
          (IR.EFold
             ( {
                 fold_coll = IR.UserList (evar "m");
                 fold_acc_ty = IR.TInt;
                 fold_acc_init = eint 0;
                 fold_acc = "acc";
                 fold_elem = "x";
                 fold_index = "i";
                 fold_pred = None;
                 fold_body =
                   ebinop IR.Add
                     (ebinop IR.Mul (evar "acc") (eint 10))
                     (eproject (evar "x") 1);
               },
               fresh_sp () ))
          expected eunit))

let test_forward_order_and_unification _ =
  let shapes =
    [
      [];
      [ (1, 5) ];
      [ (1, 1); (2, 2) ];
      [ (1, 1); (2, 2); (3, 3) ];
      [ (7, 4); (9, 0); (3, 6); (5, 1) ];
    ]
  in
  List.iter
    (fun entries ->
      let ctx = bare_ctx ~redeemer:(redeemer_map entries) () in
      let fwd = forward_fold entries in
      check ctx "EMapFold forward" (mapfold_val_prog fwd);
      check ctx "EFold(UserList TMap) forward" (efold_map_prog fwd);
      let rev = reverse_fold entries in
      if rev <> fwd then begin
        (* The reversed (pre-1A) value must not be accepted by either. *)
        let eval prog =
          let _out, arts = compile_outcome O.O1 prog in
          ER.evaluate_validator_with_data arts ctx
        in
        (match eval (mapfold_val_prog rev) with
        | ER.Failure _ -> ()
        | other ->
            assert_failure
              (Printf.sprintf
                 "EMapFold must reject reversed-order value %d, got %s"
                 rev (ER.string_of_outcome other)));
        (match eval (efold_map_prog rev) with
        | ER.Failure _ -> ()
        | other ->
            assert_failure
              (Printf.sprintf
                 "EFold must reject reversed-order value %d, got %s" rev
                 (ER.string_of_outcome other)))
      end)
    shapes;
  (* Key-sensitive step: acc*100 + k over [(1,_);(2,_)] = 102 forward. *)
  check
    (bare_ctx ~redeemer:(redeemer_map [ (1, 7); (2, 8) ]) ())
    "EMapFold key forward" (mapfold_key_prog 102)

(* Bounded-prefix differential: first [k] entries only, forward. The
   [EMapFold] form threads a [(seen, acc)] record (the
   [bounded_asset_qty] shape); the [EFold] form reads [fold_index].
   Both must equal the oracle fold over the prefix. *)
let acc_record_ty =
  IR.TRecord
    {
      name = "R092ACC";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("seen", IR.TInt); ("accv", IR.TInt) ];
    }

let bounded_mapfold_prog bound expected =
  let body =
    eif
      (ebinop IR.Lt (eproject (evar "acc") 0) (eint bound))
      (emake_record acc_record_ty
         [
           ebinop IR.Add (eproject (evar "acc") 0) (eint 1);
           ebinop IR.Add
             (ebinop IR.Mul (eproject (evar "acc") 1) (eint 10))
             (evar "v");
         ])
      (evar "acc")
  in
  mini "r092-emapfold-bounded"
    (elet "m" t_imap
       (IR.ERedeemer (t_imap, fresh_sp ()))
       (req_int "bnd"
          (eproject
             (emapfold (evar "m") acc_record_ty
                (emake_record acc_record_ty [ eint 0; eint 0 ]) "acc" "k"
                "v" body)
             1)
          expected eunit))

let bounded_efold_prog bound expected =
  let body =
    eif
      (ebinop IR.Lt (evar "i") (eint bound))
      (ebinop IR.Add
         (ebinop IR.Mul (evar "acc") (eint 10))
         (eproject (evar "x") 1))
      (evar "acc")
  in
  mini "r092-efold-bounded"
    (elet "m" t_imap
       (IR.ERedeemer (t_imap, fresh_sp ()))
       (req_int "bnd"
          (IR.EFold
             ( {
                 fold_coll = IR.UserList (evar "m");
                 fold_acc_ty = IR.TInt;
                 fold_acc_init = eint 0;
                 fold_acc = "acc";
                 fold_elem = "x";
                 fold_index = "i";
                 fold_pred = None;
                 fold_body = body;
               },
               fresh_sp () ))
          expected eunit))

let test_bounded_prefix _ =
  let entries = [ (1, 1); (2, 2); (3, 3) ] in
  let ctx = bare_ctx ~redeemer:(redeemer_map entries) () in
  List.iter
    (fun bound ->
      let expected = forward_fold (List.filteri (fun i _ -> i < bound) entries) in
      check ctx "EMapFold bounded-prefix" (bounded_mapfold_prog bound expected);
      check ctx "EFold bounded-prefix" (bounded_efold_prog bound expected))
    [ 0; 1; 2; 3 ]

(* Lovelace-first nested Value map (mint): the ada entry is the wire
   head, then (P,T)=42, then (P2,T2)=99. Forward order folds
   2000000, then 42, then 99. *)
let test_lovelace_first_nested _ =
  let p_p = Bytes.make 28 'P' in
  let p_q = Bytes.make 28 'Q' in
  let entries =
    [
      (Bytes.empty, [ (Bytes.empty, 2_000_000) ]);
      (p_p, [ (Bytes.of_string "T", 42) ]);
      (p_q, [ (Bytes.of_string "T2", 99) ]);
    ]
  in
  let inner_sum m =
    emapfold m IR.TInt (eint 0) "s2" "tok" "q"
      (ebinop IR.Add (evar "s2") (evar "q"))
  in
  let prog expected =
    mini "r092-lovelace-first"
      (req_int "fwd"
         (emapfold (IR.ETxMintData (fresh_sp ())) IR.TInt (eint 0) "s"
            "pol" "inner"
            (ebinop IR.Add
               (ebinop IR.Mul (evar "s") (eint 10))
               (inner_sum (evar "inner"))))
         expected eunit)
  in
  let mint =
    List.map
      (fun (pol, toks) ->
        (uB pol, uM (List.map (fun (t, q) -> (uB t, uI q)) toks)))
      entries
  in
  let ctx = bare_ctx ~mint () in
  let fwd =
    List.fold_left
      (fun acc (_p, toks) ->
        (acc * 10) + List.fold_left (fun s (_t, q) -> s + q) 0 toks)
      0 entries
  in
  check ctx "lovelace-first nested EMapFold forward" (prog fwd)

(* Cost probe (R1-1 measurement): prints Flat bytes and, when pluc is
   present, ExBudget for the 3-entry [EMapFold] program. Removing the
   pre-1A [rev_pair_list] pass must not increase either; the exact
   before/after numbers are recorded in the lane report. *)
let test_cost_probe _ =
  let entries = [ (1, 1); (2, 2); (3, 3) ] in
  (* Commutative sum body: accepts before and after the 1A change, so
     its Flat/ExBudget are directly comparable across the fix. *)
  let prog =
    mini "r092-cost"
      (elet "m" t_imap
         (IR.ERedeemer (t_imap, fresh_sp ()))
         (req_int "sum"
            (emapfold (evar "m") IR.TInt (eint 0) "acc" "k" "v"
               (ebinop IR.Add (evar "acc") (evar "v")))
            6 eunit))
  in
  let _out, arts = compile_outcome O.O1 prog in
  let flat =
    match
      Cabol_uplc.Flat_encode.encode_program
        arts.Cabol_backend.Backend_artifacts.uplc_program.version
        arts.Cabol_backend.Backend_artifacts.uplc_program.term
    with
    | Some bs -> Bytes.length bs
    | None -> -1
  in
  Printf.eprintf "R092-COST flat_bytes=%d\n%!" flat;
  if pluc_on_path () then begin
    let text =
      arts.Cabol_backend.Backend_artifacts.uplc_text
    in
    let ctx = bare_ctx ~redeemer:(redeemer_map entries) () in
    ignore
      (Pluc.with_temp_files ~prefix:"r092_cost_" (fun input _output ->
        match Pluc.try_write_text input text with
        | Error m -> assert_failure m
        | Ok () ->
            let argv =
              Array.of_list
                ( "pluc"
                :: Pluc.argv_costs_stdout ~arg:(Pluc.data_constant ctx)
                     ~input )
            in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Ok result ->
                Printf.eprintf "R092-COST pluc_out=%s|%s\n%!"
                  (String.trim (Bytes.to_string result.Pluc.stdout))
                  (String.trim (Bytes.to_string result.Pluc.stderr));
                Ok ()
            | Error _ ->
                Printf.eprintf "R092-COST pluc_out=<error>\n%!";
                Ok ()))
  end;
  check (bare_ctx ~redeemer:(redeemer_map entries) ()) "cost probe accept"
    prog

(* Real Blaster Lean predicate differential (0.9.3 R3): call
   [lean_bounded_data_value_asset_quantity_expr] directly (public via
   [Cabol_blaster.Blaster_gen]'s include chain), pin its emitted
   bounded-scan structure, and check its semantics against
   [EMapFold] UPLC runtime evaluation over the nested [Value] map
   (policy -> token -> quantity), including the lovelace-first head,
   bounded-prefix limits, and first-match-wins token selection. The
   OCaml oracle below mirrors the emitted Lean scan exactly: at most
   [policy_limit] policies examined head-to-tail, first matching
   policy's token list scanned head-to-tail within [token_limit],
   first matching token's amount wins, absent -> 0. *)

let contains_str hay needle =
  let hl = String.length hay and nl = String.length needle in
  let rec go i =
    if i + nl > hl then false
    else if String.sub hay i nl = needle then true
    else go (i + 1)
  in
  go 0

let scan_qty_oracle ~policy_limit ~token_limit ~target_pol ~target_tok
    entries =
  let rec scan_toks n toks =
    if n <= 0 then 0
    else
      match toks with
      | [] -> 0
      | (tk, amt) :: rest ->
          if Bytes.equal tk target_tok then amt else scan_toks (n - 1) rest
  in
  let rec scan_pols n entries =
    if n <= 0 then 0
    else
      match entries with
      | [] -> 0
      | (pk, toks) :: rest ->
          if Bytes.equal pk target_pol then scan_toks token_limit toks
          else scan_pols (n - 1) rest
  in
  scan_pols policy_limit entries

let bounded_scan_prog ~policy_limit ~token_limit ~target_pol ~target_tok
    expected =
  let inner_body =
    eif (ebinop IR.Gte (eproject (evar "iacc") 1) (eint 0)) (evar "iacc")
      (eif
         (ebinop IR.Gte (eproject (evar "iacc") 0) (eint token_limit))
         (evar "iacc")
         (eif
            (ebinop IR.Eq (evar "tok") (ebytes target_tok))
            (emake_record acc_record_ty
               [ ebinop IR.Add (eproject (evar "iacc") 0) (eint 1);
                 evar "q" ])
            (emake_record acc_record_ty
               [ ebinop IR.Add (eproject (evar "iacc") 0) (eint 1);
                 eproject (evar "iacc") 1 ])))
  in
  let inner =
    emapfold (evar "inner") acc_record_ty
      (emake_record acc_record_ty [ eint 0; eint (-1) ])
      "iacc" "tok" "q" inner_body
  in
  let outer_body =
    eif (ebinop IR.Gte (eproject (evar "acc") 1) (eint 0)) (evar "acc")
      (eif
         (ebinop IR.Gte (eproject (evar "acc") 0) (eint policy_limit))
         (evar "acc")
         (eif
            (ebinop IR.Eq (evar "pol") (ebytes target_pol))
            (elet "inres" acc_record_ty inner
               (emake_record acc_record_ty
                  [ ebinop IR.Add (eproject (evar "acc") 0) (eint 1);
                    eif
                      (ebinop IR.Lt (eproject (evar "inres") 1) (eint 0))
                      (eint 0) (eproject (evar "inres") 1) ]))
            (emake_record acc_record_ty
               [ ebinop IR.Add (eproject (evar "acc") 0) (eint 1);
                 eproject (evar "acc") 1 ])))
  in
  let scanned =
    emapfold (IR.ETxMintData (fresh_sp ())) acc_record_ty
      (emake_record acc_record_ty [ eint 0; eint (-1) ])
      "acc" "pol" "inner" outer_body
  in
  mini "r092-blaster-scan"
    (elet "res" acc_record_ty scanned
       (req_int "scan"
          (eif
             (ebinop IR.Lt (eproject (evar "res") 1) (eint 0))
             (eint 0) (eproject (evar "res") 1))
          expected eunit))

let test_blaster_lean_bounded_scan_differential _ =
  (* Structural pins on the real emitted Lean predicate. *)
  let lean =
    Cabol_blaster.Blaster_gen.lean_bounded_data_value_asset_quantity_expr
      ~policy_limit:2 ~token_limit:3 ~policy_expr:"targetPol"
      ~token_expr:"targetTok" ~value_expr:"mintValue"
  in
  assert_bool "lean head policy pattern (limit 2)"
    (contains_str lean "(Data.B policyKey2, Data.Map tokenMap2)");
  assert_bool "lean head token pattern (limit 3)"
    (contains_str lean "(Data.B tokenKey3, Data.I tokenAmount3)");
  assert_bool "lean policy comparison"
    (contains_str lean "(targetPol) == policyKey2");
  assert_bool "lean token comparison"
    (contains_str lean "(targetTok) == tokenKey3");
  assert_bool "lean scans the supplied value expression"
    (contains_str lean "(match mintValue with");
  (* Runtime differential against the oracle over nested Value maps. *)
  let p_p = Bytes.make 28 'P' in
  let p_q = Bytes.make 28 'Q' in
  let p_z = Bytes.make 28 'Z' in
  let t_t = Bytes.of_string "T" in
  let cases =
    [
      ( 3, 3, p_p, t_t,
        [ (Bytes.empty, [ (Bytes.empty, 2_000_000) ]);
          (p_p, [ (t_t, 42) ]);
          (p_q, [ (Bytes.of_string "T2", 99) ]) ] );
      ( 2, 3, p_q, Bytes.of_string "T2",
        [ (Bytes.empty, [ (Bytes.empty, 2_000_000) ]);
          (p_p, [ (t_t, 42) ]);
          (p_q, [ (Bytes.of_string "T2", 99) ]) ] );
      ( 3, 3, p_q, Bytes.of_string "T2",
        [ (Bytes.empty, [ (Bytes.empty, 2_000_000) ]);
          (p_p, [ (t_t, 42) ]);
          (p_q, [ (Bytes.of_string "T2", 99) ]) ] );
      (3, 3, p_z, t_t, [ (p_p, [ (t_t, 42) ]) ]);
      (3, 3, p_p, Bytes.of_string "ZZ", [ (p_p, [ (t_t, 42) ]) ]);
      ( 3, 1, p_p, t_t,
        [ (p_p, [ (Bytes.of_string "A", 1); (t_t, 42) ]) ] );
      ( 3, 2, p_p, t_t,
        [ (p_p, [ (Bytes.of_string "A", 1); (t_t, 42) ]) ] );
      (3, 3, p_p, t_t, [ (p_p, [ (t_t, 42); (t_t, 43) ]) ]);
    ]
  in
  List.iter
    (fun (pl, tl, tpol, ttok, entries) ->
       let expected =
         scan_qty_oracle ~policy_limit:pl ~token_limit:tl
           ~target_pol:tpol ~target_tok:ttok entries
       in
       let mint =
         List.map
           (fun (pol, toks) ->
             (uB pol, uM (List.map (fun (t, q) -> (uB t, uI q)) toks)))
           entries
       in
       check (bare_ctx ~mint ())
         (Printf.sprintf "blaster-scan pl=%d tl=%d want=%d" pl tl expected)
         (bounded_scan_prog ~policy_limit:pl ~token_limit:tl
            ~target_pol:tpol ~target_tok:ttok expected))
    cases

let () =
  run_test_tt_main
    ( "r092-emapfold"
    >::: [
           "forward order + EMapFold/EFold unification (empty/1/2/3/4)"
             >:: test_forward_order_and_unification;
           "bounded-prefix first-K differential" >:: test_bounded_prefix;
           "lovelace-first nested forward fold"
             >:: test_lovelace_first_nested;
           "cost probe (flat/exbudget print)" >:: test_cost_probe;
           "blaster lean bounded-scan differential (0.9.3 R3)"
             >:: test_blaster_lean_bounded_scan_differential;
         ] )
