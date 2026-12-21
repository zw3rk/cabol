(** AdaTalk checker gates: block discipline, spec literalness, purpose
    gating, exhaustiveness, branch-class homogeneity, mono budget,
    schema cycles, nominal safety, and the zero-fallback-Reject walker. *)
open OUnit2
module A = Cabol_adatalk.Adatalk
module D = Cabol_backend.Diagnostic

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path =
  try In_channel.with_open_bin path In_channel.input_all with _ -> ""

let header =
  "Validator subclass: #T\n    instanceVariableNames: 'supplyCap'\n    \
   classVariableNames: ''\n    poolDictionaries: ''\n    category: 'T'!\n"

let datum_spec =
  "datumSpec\n    ^ (RecordSpec named: #TDatum tag: 0) field: #beneficiary \
   type: #Pkh; field: #deadline type: #PosixTime; field: #price type: \
   #Lovelace; yourself\n"

let wrap ?(extra="") body =
  header
  ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n"
  ^ body ^ "\n! !\n" ^ extra
  ^ "!T methodsFor: 'datum'!\n" ^ datum_spec ^ "! !\n"

let check_diags src =
  let (ds, _) = A.check_source ~path:"t.atalk" src in
  ds

let has_code code ds = List.exists (fun d -> d.D.code = code) ds

let has_error_code code src =
  let ds = check_diags src in
  D.has_error ds && has_code code ds

let ok_program src =
  let ds = check_diags src in
  assert_bool
    (Printf.sprintf "expected clean check, got: %s"
       (String.concat "; " (List.map D.to_string ds)))
    (not (D.has_error ds))

let test_blk03 _ =
  assert_bool "BLK03"
    (has_error_code "TALK-E-BLK03"
       (wrap "| x |\n x := 0.\n true ifTrue: [ x := 1 ].\n^ x = 1"))

let test_blk04 _ =
  assert_bool "BLK04"
    (has_error_code "TALK-E-BLK04" (wrap "^ true and: [ false ] value"))

let test_blk02 _ =
  assert_bool "BLK02"
    (has_error_code "TALK-E-BLK02"
       (wrap "| tx |\n tx := self txInfo.\n\
              ^ (tx outputs select: [ :o | ^ true ]) size = 0"))

let test_spec01 _ =
  let src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n    | x |\n    x := 1.\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #x type: #Integer; \
       yourself\n! !\n"
  in
  assert_bool "SPEC01" (has_error_code "TALK-E-SPEC01" src);
  let src2 =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #x type: datum; yourself\n\
       ! !\n"
  in
  assert_bool "SPEC01 computed" (has_error_code "TALK-E-SPEC01" src2)

let test_own_policy_spending _ =
  assert_bool "PURP01 ownPolicy in spending"
    (has_error_code "TALK-E-PURP01"
       (wrap "^ self ownPolicy = datum beneficiary"));
  (* and it is fine in a minting policy: *)
  let mint =
    header
    ^ "!T methodsFor: 'minting'!\npolicy: redeemer\n\
       ^ self ownPolicy = self ownPolicy\n! !\n"
  in
  ok_program mint

let test_caseof_nonexhaustive _ =
  let src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ redeemer caseOf: { [ #A ] -> [ true ] }\n! !\n"
    ^ "!T methodsFor: 'datum'!\nredeemerSpec\n\
       ^ (VariantSpec named: #Act) arm: #A tag: 0; arm: #B tag: 1; yourself\n\
       ! !\n"
  in
  let ds = check_diags src in
  assert_bool "non-exhaustive caseOf rejected"
    (D.has_error ds
     && List.exists
          (fun d ->
            String.length d.D.message >= 13
            && String.sub d.D.message 0 13 = "caseOf: is no")
          ds)

let test_branch_class_mismatch _ =
  assert_bool "TYPE02 branch mismatch"
    (has_error_code "TALK-E-TYPE02"
       (wrap "^ true ifTrue: [ datum price ] ifFalse: [ datum beneficiary ]"))

let test_mono_budget _ =
  let n = 12 in
  let methods =
    String.concat "\n"
      (List.init n (fun i ->
           Printf.sprintf
             "m%d\n    ^ ((self m%d) and: [ self m%d ]) ifTrue: [ true ] \
              ifFalse: [ false ]\n!\n"
             i (i + 1) (i + 1)))
  in
  let leaf = Printf.sprintf "m%d\n    ^ true\n" n in
  let src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ self m0\n! !\n"
    ^ "!T methodsFor: 'helpers'!\n" ^ methods ^ leaf ^ "! !\n"
  in
  (match A.program_of_source ~path:"t.atalk" src with
  | Ok _ -> assert_failure "mono blowup must be rejected"
  | Error ds ->
      assert_bool "MON02"
        (List.exists (fun d -> d.D.code = "TALK-E-MON02") ds))

let test_schema_cycle _ =
  let src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #x type: #LoopType; \
       yourself\n!\nloopSpec\n\
       ^ (RecordSpec named: #LoopType tag: 0) field: #next type: #LoopType; \
       yourself\n! !\n"
  in
  assert_bool "CODEC cycle" (has_error_code "TALK-E-CODEC" src)

let test_nominal_safety _ =
  assert_bool "SEL03 pkh arithmetic"
    (has_error_code "TALK-E-SEL03" (wrap "^ datum beneficiary + 1 = 2"));
  assert_bool "SEL01 startsAfter refused"
    (has_error_code "TALK-E-SEL01"
       (wrap "| tx |\n tx := self txInfo.\n\
              ^ tx validityRange startsAfter: datum deadline"));
  assert_bool "SEL02 perform refused"
    (has_error_code "TALK-E-SEL02" (wrap "^ self perform: #foo"));
  assert_bool "PARSE02 whileTrue refused"
    (has_error_code "TALK-E-PARSE02" (wrap "^ true whileTrue: [ true ]"))

let test_prec01_warning _ =
  let ds = check_diags (wrap "^ (1 + 2 * 3) = 9") in
  assert_bool "PREC01 warning present" (has_code "TALK-W-PREC01" ds);
  assert_bool "PREC01 is only a warning" (not (D.has_error ds))

let test_reserved _ =
  assert_bool "RESERVED temp"
    (has_error_code "TALK-E-RESERVED" (wrap "| at_x |\n^ true"));
  let src =
    "Validator subclass: #at_Foo\n    instanceVariableNames: ''\n    \
     classVariableNames: ''\n    poolDictionaries: ''\n    category: 'T'!\n"
    ^ "!at_Foo methodsFor: 'validation'!\nvalidate: datum redeeming: \
       redeemer\n^ true\n! !\n"
  in
  assert_bool "RESERVED class" (has_error_code "TALK-E-RESERVED" src)

let test_invariants_category _ =
  let src =
    wrap
      ~extra:
        "!T methodsFor: 'invariants'!\ninvariantCheck\n    ^ 42\n! !\n"
      "^ true"
  in
  let ds = check_diags src in
  assert_bool "invariants must answer Boolean" (D.has_error ds)

let rec walk_bad (e : Cabol_backend.Cardano_ir.expr) =
  let open Cabol_backend.Cardano_ir in
  match e with
  | EHalt _ | EListMem _ -> true
  | EReject (_, msg, _) ->
      String.length msg >= 8 && String.sub msg 0 8 = "adatalk:"
  | ELet (_, _, a, b, _) -> walk_bad a || walk_bad b
  | ECall (_, args, _) -> List.exists walk_bad args
  | EUnop (_, a, _) -> walk_bad a
  | EBinop (_, a, b, _) -> walk_bad a || walk_bad b
  | ETernop (_, a, b, c, _) -> walk_bad a || walk_bad b || walk_bad c
  | EIf (a, b, c, _) -> walk_bad a || walk_bad b || walk_bad c
  | EDispatch (arms, _) ->
      List.exists (fun a -> walk_bad a.dispatch_body) arms
  | EMakeRecord (_, xs, _) -> List.exists walk_bad xs
  | EProject (a, _, _) -> walk_bad a
  | EMakeVariant (_, _, xs, _) -> List.exists walk_bad xs
  | EMatchVariant (a, arms, _) ->
      walk_bad a || List.exists (fun a -> walk_bad a.arm_body) arms
  | EListCons (a, b, _) -> walk_bad a || walk_bad b
  | EListRev (a, _) -> walk_bad a
  | ERequire (a, _) -> walk_bad a
  | EFold (s, _) ->
      walk_bad s.fold_acc_init || walk_bad s.fold_body
      || (match s.fold_coll with UserList e -> walk_bad e | _ -> false)
  | EFindUnique (s, _) -> walk_bad s.find_pred || walk_bad s.find_body
  | EMapFold (s, _) ->
      walk_bad s.map_fold_map || walk_bad s.map_fold_body
  | EMapLookup (a, b, _) -> walk_bad a || walk_bad b
  | EMapKeys (a, _) | EMapEntries (a, _) -> walk_bad a
  | EMintQty (a, b, _) -> walk_bad a || walk_bad b
  | EValueQty (a, b, c, _) -> walk_bad a || walk_bad b || walk_bad c
  | EValueLovelace (a, _) -> walk_bad a
  | EFence (_, a, _) -> walk_bad a
  | ETxOutProj (p, a, _) ->
      walk_bad a
      || (match p with
          | OutPaysPkh e | OutPaysScript e -> walk_bad e
          | OutAsset { policy; token } -> walk_bad policy || walk_bad token
          | _ -> false)
  | _ -> false

let test_zero_fallback_walker _ =
  let files =
    [ "examples/adatalk/vesting.atalk";
      "examples/adatalk/escrow.atalk";
      "examples/adatalk/mint_policy.atalk";
      "examples/adatalk/treasury_split.atalk";
      "examples/hydra_doom/payout_invariants.atalk" ]
  in
  List.iter
    (fun rel ->
      let src = read_file (Filename.concat root rel) in
      (match A.program_of_source ~path:rel src with
      | Error ds ->
          assert_failure
            (rel ^ ": " ^ String.concat "; " (List.map D.to_string ds))
      | Ok prog ->
          assert_bool (rel ^ " no EHalt/EListMem/fallback EReject")
            (not (walk_bad prog.Cabol_backend.Cardano_ir.body));
          assert_bool (rel ^ " fns clean")
            (not (List.exists
                    (fun f -> walk_bad f.Cabol_backend.Cardano_ir.fn_body)
                    prog.Cabol_backend.Cardano_ir.fns))))
    files;
  (* probe programs using folds/cascades/early returns too *)
  let probes =
    [ wrap
        "| tx |\n tx := self txInfo.\n\
         (tx signedBy: datum beneficiary) ifFalse: [ ^ false ].\n^ true";
      wrap
        "| tx |\n tx := self txInfo.\n\
         ^ (tx outputs detectUnique: [ :o | o lovelace > 0 ]) lovelace >= 0";
      wrap
        "| tx |\n tx := self txInfo.\n\
         ^ ((tx mintFlattened collect: [ :e | e qty ]) inject: 0 into: \
            [ :a :q | a + q ]) >= 0" ]
  in
  List.iteri
    (fun i src ->
      (match A.program_of_source ~path:"probe.atalk" src with
      | Error ds ->
          assert_failure
            ("probe " ^ string_of_int i ^ ": "
             ^ String.concat "; " (List.map D.to_string ds))
      | Ok prog ->
          assert_bool "probe clean"
            (not (walk_bad prog.Cabol_backend.Cardano_ir.body))))
    probes

let test_examples_check_ok _ =
  List.iter
    (fun rel ->
      let src = read_file (Filename.concat root rel) in
      let ds = check_diags src in
      assert_bool (rel ^ " checks clean")
        (not (D.has_error ds)))
    [ "examples/adatalk/vesting.atalk";
      "examples/adatalk/escrow.atalk";
      "examples/adatalk/mint_policy.atalk";
      "examples/adatalk/treasury_split.atalk";
      "examples/hydra_doom/payout_invariants.atalk" ]

let test_trait_conformance _ =
  let trait =
    "Trait SignerChecking protocol: #SignerChecking requires:      { #signerOk. } !\n"
  in
  let good =
    "Validator subclass: #T\n    instanceVariableNames: ''\n         classVariableNames: ''\n    poolDictionaries: ''\n         uses: #SignerChecking\n    category: 'T'!\n"
    ^ trait
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n       ^ self signerOk\n! !\n"
    ^ "!T methodsFor: 'helpers'!\nsignerOk\n    ^ true\n! !\n"
  in
  let ds = check_diags good in
  assert_bool "trait conformance ok" (not (D.has_error ds));
  let bad =
    "Validator subclass: #T\n    instanceVariableNames: ''\n         classVariableNames: ''\n    poolDictionaries: ''\n         uses: #SignerChecking\n    category: 'T'!\n"
    ^ trait
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n       ^ true\n! !\n"
  in
  assert_bool "PRO01 missing required selector"
    (has_error_code "TALK-E-PRO01" bad)


let bs = "\\"

let test_c2_return_discipline _ =
  (* expression-position ifFalse: with ^ is refused (C2) *)
  assert_bool "expr ifFalse ^ BLK02"
    (has_error_code "TALK-E-BLK02"
       (wrap "| tx |\n tx := self txInfo.\n\
              x := (tx signedBy: datum beneficiary) ifFalse: [ ^ false ].\n\
              ^ true")
    );
  (* ^ inside a select: block never re-enables (C2) *)
  assert_bool "select inner ifTrue ^ BLK02"
    (has_error_code "TALK-E-BLK02"
       (wrap "| tx |\n tx := self txInfo.\n\
              ^ (tx outputs select: [ :o | (o lovelace > 0) \
                 ifTrue: [ ^ true ] ifFalse: [ false ] ]) size = 0"));
  (* ^ result type must match the entry (Boolean) return class *)
  assert_bool "ifTrue ^ 42 refused"
    (D.has_error
       (check_diags
          (wrap "| tx |\n tx := self txInfo.\n\
                 (tx signedBy: datum beneficiary) \
                 ifTrue: [ ^ 42 ] ifFalse: [ ^ false ].\n^ true")));
  (* unreachable statements after ^ (H9) *)
  assert_bool "dead code after ^ refused"
    (D.has_error (check_diags (wrap "^ 42. true")));
  assert_bool "dead code in block after ^ refused"
    (D.has_error
       (check_diags
          (wrap "^ true and: [ ^ false. true ]")));
  (* one-sided returning ifTrue:ifFalse: is fine at statement level *)
  ok_program
    (wrap "| tx |\n tx := self txInfo.\n\
           (tx signedBy: datum beneficiary) \
           ifTrue: [ tx checkStartsStrictlyAfter: datum deadline ] \
           ifFalse: [ ^ false ].\n^ true");
  (* ^ in an if-block of a helper (even return-wrapped) is BLK02 *)
  assert_bool "helper ifTrue ^ BLK02"
    (has_error_code "TALK-E-BLK02"
       (wrap ~extra:
          "!T methodsFor: 'helpers'!\nbadH\n\
           ^ true ifTrue: [ ^ false ] ifFalse: [ false ]\n! !\n"
          "^ true"));
  (* non-returning ifTrue: before rest is fine *)
  ok_program
    (wrap "| tx |\n tx := self txInfo.\n\
           (tx signedBy: datum beneficiary) \
           ifTrue: [ tx checkStartsStrictlyAfter: datum deadline ].\n\
           ^ true")

let test_h2_block_parts _ =
  let ds = check_diags (wrap "^ true and: false") in
  assert_bool "and: non-block clean TYPE01"
    (D.has_error ds && has_code "TALK-E-TYPE01" ds);
  (* Modern Option A: [#Arm] block-patterns and bare [#Arm] symbol
     patterns are both accepted; a non-symbol pattern still refuses
     cleanly. *)
  let spec_src =
    "!T methodsFor: 'datum'!\nredeemerSpec\n\
     ^ (VariantSpec named: #Act) arm: #Release tag: 0; yourself\n! !\n"
  in
  let modern_src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ redeemer caseOf: { #Release -> [ true ] }\n! !\n"
    ^ spec_src
  in
  let ds = check_diags modern_src in
  assert_bool "caseOf modern #Arm pattern accepted" (not (D.has_error ds));
  let bad_src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ redeemer caseOf: { 42 -> [ true ] }\n! !\n"
    ^ spec_src
  in
  let ds = check_diags bad_src in
  assert_bool "caseOf non-symbol pattern clean error"
    (D.has_error ds && has_code "TALK-E-TYPE01" ds)

let test_c3_class_cycle _ =
  let src =
    "B subclass: #A\n    instanceVariableNames: ''\n    \
     classVariableNames: ''\n    poolDictionaries: ''\n    category: 'T'!\n"
    ^ "A subclass: #B\n    instanceVariableNames: ''\n    \
       classVariableNames: ''\n    poolDictionaries: ''\n    category: 'T'!\n"
    ^ "!A methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
  in
  assert_bool "CLS01 cycle (terminates)"
    (has_error_code "TALK-E-CLS01" src)

let test_c3_spec_dag _ =
  let depth = 12 in
  let rec_specs =
    List.init (depth + 1) (fun i ->
      if i = depth then
        Printf.sprintf
          "r%dSpec\n    ^ (RecordSpec named: #R%d tag: 0) field: #v type: \
           #Integer; yourself\n" i i
      else
        Printf.sprintf
          "r%dSpec\n    ^ (RecordSpec named: #R%d tag: 0) field: #a type: \
           #R%d; field: #b type: #R%d; yourself\n" i i (i + 1) (i + 1))
    |> String.concat "!\n"
  in
  let src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #x type: #R0; \
       yourself\n!\n"
    ^ rec_specs ^ "! !\n"
  in
  assert_bool "CODEC on R-DAG blowup (terminates)"
    (has_error_code "TALK-E-CODEC" src)

let test_h5_caseof_type02 _ =
  let src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ redeemer caseOf: { [ #A ] -> [ 42 ]. [ #B ] -> [ datum \
       beneficiary ] }\n! !\n"
    ^ "!T methodsFor: 'datum'!\nredeemerSpec\n\
       ^ (VariantSpec named: #Act) arm: #A tag: 0; arm: #B tag: 1; \
       yourself\n!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #beneficiary type: \
       #Pkh; yourself\n! !\n"
  in
  assert_bool "caseOf TYPE02"
    (has_error_code "TALK-E-TYPE02" src)

let test_h5_helper_specialization _ =
  (* helper declared BEFORE the entry, valid only at the call site *)
  let src =
    header
    ^ "!T methodsFor: 'helpers'!\ngetPrice: d\n    ^ d price\n! !\n"
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ (self getPrice: datum) >= 0\n! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #price type: \
       #Lovelace; yourself\n! !\n"
  in
  ok_program src;
  (* implicit block escape without ^ *)
  assert_bool "implicit block escape BLK01"
    (has_error_code "TALK-E-BLK01"
       (wrap ~extra:
          "!T methodsFor: 'helpers'!\nblkFn\n    [ true ]\n! !\n"
          "^ true"))

let test_c4_program_of_source _ =
  let trait =
    "Trait SignerChecking protocol: #SignerChecking requires:      { #signerOk. } !\n"
  in
  let bad =
    "Validator subclass: #T\n    instanceVariableNames: ''\n         \
     classVariableNames: ''\n         uses: #SignerChecking\n    \
     category: 'T'!\n"
    ^ trait
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
  in
  (match A.program_of_source ~path:"t.atalk" bad with
  | Ok _ -> assert_failure "C4: errors must not yield a program"
  | Error ds ->
      assert_bool "C4 PRO01" (D.has_error ds && has_code "TALK-E-PRO01" ds))

let test_h4_params _ =
  let with_param ty =
    header
    ^ "!T methodsFor: 'minting'!\npolicy: redeemer\n    ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\nparamsSpec\n\
       ^ (ParamSpec named: #T) param: #p type: #" ^ ty ^ "; yourself\n\
       ! !\n"
  in
  List.iter
    (fun ty ->
      assert_bool ("PARAM01 for #" ^ ty)
        (has_error_code "TALK-E-PARAM01" (with_param ty)))
    [ "TxOut"; "ValidityRange"; "Value" ];
  ok_program (with_param "Pkh");
  (* non-identifier param name *)
  let bad_name =
    header
    ^ "!T methodsFor: 'minting'!\npolicy: redeemer\n    ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\nparamsSpec\n\
       ^ (ParamSpec named: #T) param: #'bad-name' type: #Pkh; \
       yourself\n! !\n"
  in
  assert_bool "PARAM01 bad param name"
    (has_error_code "TALK-E-PARAM01" bad_name)

let test_n7_opaque_param _ =
  (* N7: (OpaqueSpec named: #Foo) must not bypass the scalar whitelist. *)
  let src =
    header
    ^ "!T methodsFor: 'minting'!\npolicy: redeemer\n    ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\nparamsSpec\n\
       ^ (ParamSpec named: #T) param: #x type: (OpaqueSpec named: #Foo); \
       yourself\n! !\n"
  in
  assert_bool "PARAM01 OpaqueSpec param"
    (has_error_code "TALK-E-PARAM01" src);
  (* positive control: whitelisted scalar still passes *)
  let ok_src =
    header
    ^ "!T methodsFor: 'minting'!\npolicy: redeemer\n    ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\nparamsSpec\n\
       ^ (ParamSpec named: #T) param: #x type: #Integer; yourself\n! !\n"
  in
  ok_program ok_src

let test_n8_tuple_map_guards _ =
  (* N8: tuple equality must reach the generic comparison path, and
     TyMap inject:into: must refuse a block initializer like TyList. *)
  let src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ ((datum scores entries collect: [ :e | e = e ]) size) > 0\n! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #scores type: \
       (MapSpec key: #Pkh value: #Integer); yourself\n! !\n"
  in
  ok_program src;
  (* ~= on tuples likewise reaches the generic comparison path *)
  let src_neq =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ ((datum scores entries collect: [ :e | e ~= e ]) size) = 0\n! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #scores type: \
       (MapSpec key: #Pkh value: #Integer); yourself\n! !\n"
  in
  ok_program src_neq;
  let bad =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ (datum scores inject: [ 0 ] into: [ :acc :e | acc ]) >= 0\n! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #scores type: \
       (MapSpec key: #Pkh value: #Integer); yourself\n! !\n"
  in
  assert_bool "BLK01 TyMap inject block init"
    (has_error_code "TALK-E-BLK01" bad)

let test_h7_multi_purpose _ =
  let src =
    "Validator subclass: #T\n    instanceVariableNames: ''\n    \
     classVariableNames: ''\n    poolDictionaries: ''\n    category: 'T'!\n"
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ self ownScriptHash = self ownScriptHash\n! !\n"
    ^ "!T methodsFor: 'minting'!\npolicy: redeemer\n\
       ^ self ownPolicy = self ownPolicy\n! !\n"
  in
  ok_program src

let test_h9_temps _ =
  assert_bool "uninitialized temp read refused"
    (D.has_error (check_diags (wrap "| x |\n^ x")));
  assert_bool "parameter assignment refused"
    (D.has_error (check_diags (wrap "datum := datum.\n^ true")));
  assert_bool "ivar assignment refused"
    (D.has_error (check_diags (wrap "supplyCap := 1.\n^ true")));
  ok_program (wrap "| x |\n x := 1.\n^ x = 1")

let test_h6_h8_l2_l3 _ =
  (* H1: Smalltalk-80 modulo selector *)
  ok_program (wrap ("^ (7 " ^ bs ^ bs ^ " 2) = 1"));
  (* H6: hash builtins check clean *)
  ok_program
    (wrap
       ("^ ((datum beneficiary blake2b224) size = 28) and: \
         [ (datum beneficiary blake2b256) size = 32 ]")
    );
  (* H8: tuple selectors via inject:into: *)
  let map_src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ (datum scores inject: 0 into: [ :acc :e | acc + e value ]) >= 0\n\
       ! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #scores type: \
       (MapSpec key: #Pkh value: #Integer); yourself\n! !\n"
  in
  ok_program map_src;
  (* L2: yourself *)
  ok_program (wrap "^ (datum price) yourself >= 0");
  (* L3: variant equality *)
  let var_src =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ datum state = datum state\n! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #state type: \
       (VariantSpec named: #St arm: #A tag: 0; arm: #B tag: 1; \
       yourself); yourself\n! !\n"
  in
  ok_program var_src

let test_m1_prec01_paren _ =
  let ds = check_diags (wrap "^ ((1 + 2) * 3) = 9") in
  assert_bool "no PREC01 on parenthesised receiver"
    (not (has_code "TALK-W-PREC01" ds))

let test_m4_m5 _ =
  (* datum mint hack gone *)
  assert_bool "datum mint SEL01"
    (has_error_code "TALK-E-SEL01" (wrap "^ datum mint size >= 0"));
  (* duplicate record field *)
  let dup_field =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #TDatum tag: 0) field: #x type: #Integer; \
       field: #x type: #Integer; yourself\n! !\n"
  in
  assert_bool "duplicate field SPEC01"
    (has_error_code "TALK-E-SPEC01" dup_field);
  (* duplicate variant arm tag *)
  let dup_tag =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\nredeemerSpec\n\
       ^ (VariantSpec named: #Act) arm: #A tag: 0; arm: #B tag: 0; \
       yourself\n! !\n"
  in
  assert_bool "duplicate arm tag SPEC01"
    (has_error_code "TALK-E-SPEC01" dup_tag);
  (* reserved block parameter *)
  assert_bool "reserved block param"
    (has_error_code "TALK-E-RESERVED"
       (wrap "| tx |\n tx := self txInfo.\n\
              ^ (tx outputs select: [ :at_o | o lovelace > 0 ]) size = 0"));
  (* uses: conformance on a non-entry class *)
  let trait =
    "Trait SignerChecking protocol: #SignerChecking requires:      { #signerOk. } !\n"
  in
  let src =
    "Validator subclass: #T\n    instanceVariableNames: ''\n         \
     classVariableNames: ''\n    category: 'T'!\n"
    ^ "T subclass: #U\n    instanceVariableNames: ''\n         \
       classVariableNames: ''\n         uses: #SignerChecking\n    \
       category: 'T'!\n"
    ^ trait
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
  in
  assert_bool "PRO01 on non-entry class uses:"
    (has_error_code "TALK-E-PRO01" src);
  (* C5: dirty spec field name rejected cleanly *)
  let bad_field =
    header
    ^ "!T methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n\
       ^ true\n! !\n"
    ^ "!T methodsFor: 'datum'!\nredeemerSpec\n\
       ^ (VariantSpec named: #Act) arm: #A tag: 0 field: \
       #'bad-field)name' type: #Pkh; yourself\n! !\n"
  in
  assert_bool "dirty field name SPEC01"
    (has_error_code "TALK-E-SPEC01" bad_field)

let () =
  run_test_tt_main
    ("adatalk_check" >:::
     [ "BLK03 outer temp mutation" >:: test_blk03;
       "BLK04 eager and: value" >:: test_blk04;
       "BLK02 return in select" >:: test_blk02;
       "SPEC01 non-literal spec" >:: test_spec01;
       "ownPolicy spending PURP01" >:: test_own_policy_spending;
       "caseOf non-exhaustive" >:: test_caseof_nonexhaustive;
       "branch class mismatch TYPE02" >:: test_branch_class_mismatch;
       "mono budget DoS MON02" >:: test_mono_budget;
       "recursive schema CODEC" >:: test_schema_cycle;
       "nominal safety SEL01/02/03 PARSE02" >:: test_nominal_safety;
       "PREC01 warning" >:: test_prec01_warning;
       "reserved prefixes" >:: test_reserved;
       "invariants category Boolean" >:: test_invariants_category;
       "zero fallback walker" >:: test_zero_fallback_walker;
       "examples check ok" >:: test_examples_check_ok;
       "trait conformance PRO01" >:: test_trait_conformance;
       "C2 return discipline" >:: test_c2_return_discipline;
       "H2 block_parts clean errors" >:: test_h2_block_parts;
       "C3 class cycle terminates" >:: test_c3_class_cycle;
       "C3 spec DAG bounded" >:: test_c3_spec_dag;
       "H5 caseOf TYPE02" >:: test_h5_caseof_type02;
       "H5 helper specialization + block escape" >:: test_h5_helper_specialization;
       "C4 program_of_source errors" >:: test_c4_program_of_source;
       "H4 params whitelist" >:: test_h4_params;
       "H7 multi-purpose" >:: test_h7_multi_purpose;
       "H9 temps and read-only bindings" >:: test_h9_temps;
       "H1/H6/H8/L2/L3 selectors" >:: test_h6_h8_l2_l3;
       "M1 PREC01 paren suppression" >:: test_m1_prec01_paren;
       "M4/M5/C5 spec hygiene" >:: test_m4_m5;
       "N7 OpaqueSpec param refused" >:: test_n7_opaque_param;
       "N8 tuple equality + TyMap inject guard" >:: test_n8_tuple_map_guards ])
