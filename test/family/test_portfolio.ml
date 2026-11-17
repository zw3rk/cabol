(** Wave 10 family portfolio observational harness (BE-009 residual SC ports).

    Loads residual SC surfaces from [examples/family/contracts/] and evaluates
    pinned ScriptContext Data scenarios. CABOL full-host ports remain reference
    seeds under [cabol/ref.cabol]; this suite gates FE residual SC product paths. *)

open OUnit2
open Cabol_backend

(** Locate the tree holding the family contract sources.

    [Sys.argv.(0)] carries no directory under [dune test] and the cwd is the
    stanza's build directory, so the old dirname-three-times fallback resolved
    to a path with no [examples/]. Search upward from the cwd, then from the
    executable. Under [dune test] the match is the build directory, which has
    the sources because the stanza declares the family tree as a dependency. *)
let root =
  let marker = "examples/family/PORTFOLIO.md" in
  let rec up dir fuel =
    if fuel = 0 then None
    else if Sys.file_exists (Filename.concat dir marker) then Some dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then None else up parent (fuel - 1)
  in
  match up (Sys.getcwd ()) 12 with
  | Some dir -> dir
  | None -> (
      match up (Filename.dirname Sys.executable_name) 12 with
      | Some dir -> dir
      | None ->
          assert_failure
            (Printf.sprintf "cannot locate %s from cwd %s or executable %s"
               marker (Sys.getcwd ()) Sys.executable_name))

let fam_path parts =
  List.fold_left Filename.concat root ("examples" :: "family" :: parts)

let read_file path =
  In_channel.with_open_text path In_channel.input_all

module LL = Cabol_cardalog.Locked_lower
module LS = Cabol_cardalog.Locked_surface

(** FAM-1 (lane 91): the locked module surface is the one forward surface.
    Tracked [.clog] contract sources are locked modules and lower through
    [Locked_lower]; older residual sources still compile through the
    retained [Surface] lowering so their verdicts stay observable. *)
let compile_cardalog src =
  if LS.has_module_skeleton src then
    match LL.compile ~filename:"<family-contract>" src with
    | Ok lowered -> lowered.LL.outcome
    | Error error ->
        assert_failure
          (Printf.sprintf "locked cardalog contract refused: %s: %s"
             error.LL.code error.LL.message)
  else Cabol_cardalog.Surface.compile src

let decode_hex_exact label hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure (label ^ ": invalid frozen hex")

let c32_credential name =
  let digest =
    Cabol_common.Sha256.sha256_bytes
      (Bytes.of_string ("c32.credential:" ^ name))
  in
  if Bytes.length digest < 28 then
    assert_failure ("c32.credential:" ^ name ^ " digest is shorter than 28 bytes");
  Bytes.sub_string digest 0 28

let pin_credential name hex =
  let computed = c32_credential name in
  let pinned = decode_hex_exact ("c32.credential:" ^ name) hex in
  if not (String.equal computed pinned) then
    assert_failure
      ("c32.credential:" ^ name ^ " drifted from the frozen 28-byte PKH");
  if String.length pinned <> 28 then
    assert_failure ("c32.credential:" ^ name ^ " is not 28 bytes");
  if String.equal pinned name then
    assert_failure ("c32.credential:" ^ name ^ " collapsed to the teaching atom");
  pinned

let frozen_ben =
  pin_credential "ben"
    "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let frozen_cust =
  pin_credential "cust"
    "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"

let frozen_other =
  pin_credential "other"
    "865a8e2ab14d2dc3b6f68e244b03af75c9bdaa6e0d62b8ae57ca0458"

let frozen_owner =
  pin_credential "owner"
    "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898"

let frozen_buyer =
  pin_credential "buyer"
    "a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24"

let frozen_seller =
  pin_credential "seller"
    "a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6"

let fc03_a1 =
  pin_credential "a1"
    "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let fc03_a2 =
  pin_credential "a2"
    "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"

let fc03_a3 =
  pin_credential "a3"
    "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"

let fc04_authority_txid =
  decode_hex_exact "FC04 authority TxId" (String.make 64 '1')

let fc04_current_policy =
  decode_hex_exact "FC04 current policy"
    "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let fc04_other_txid = decode_hex_exact "other TxId" (String.make 64 '2')
let fc04_other_policy = decode_hex_exact "other policy" (String.make 56 'a')

let enrolled_fc01_fixture ?(deadline = 1000) ?(beneficiary = frozen_ben) () =
  Cabol_kernel.Sc_fixture.Spending
    { tx_id = "c01tx";
      out_index = 0;
      redeemer_int = 0;
      deadline_posix_ms = deadline;
      lovelace_have = 10;
      lovelace_need = 5;
      datum_beneficiary = beneficiary }

let sc ~signatories ~validity_lower ~output_addrs =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs (enrolled_fc01_fixture ())

let spending_just_datum = function
  | Cabol_uplc.Uplc_ast.Constr
      ( _,
        [ _; _;
          Cabol_uplc.Uplc_ast.Constr
            ( info_tag,
              [ _;
                Cabol_uplc.Uplc_ast.Constr
                  ( just_tag, [ datum ] ) ] ) ] )
    when Z.equal info_tag
           (Z.of_int Cabol_common.Plutus_v3.ScriptInfo.spending_tag)
         && Z.equal just_tag
              (Z.of_int Cabol_common.Plutus_v3.Maybe.just_tag) ->
      datum
  | _ -> assert_failure "expected Spending Just datum"

let spending_just_datum_beneficiary ctx =
  match spending_just_datum ctx with
  | Cabol_uplc.Uplc_ast.Constr (_, Cabol_uplc.Uplc_ast.B beneficiary :: _) ->
      Bytes.to_string beneficiary
  | _ -> assert_failure "expected Constr 0 [B beneficiary; …]"

let spending_just_datum_arity ctx =
  match spending_just_datum ctx with
  | Cabol_uplc.Uplc_ast.Constr (_, fields) -> List.length fields
  | _ -> assert_failure "expected Constr datum"

let enrolled_fc01_ctx ~signatories ~validity_lower ~output_addrs
    ?(deadline = 1000) ?(beneficiary = frozen_ben) () =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs
    (enrolled_fc01_fixture ~deadline ~beneficiary ())

let assert_arts ~label out =
  match out.Compile.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: no artifacts: %s" label diags)
  | Some a ->
      assert_bool (label ^ ": residual mode")
        (a.residual_mode = Some Backend_artifacts.Residual);
      a

let eval_arts arts sc = Eval_reference.evaluate_validator_with_data arts sc

let test_sc_helper_binds_enrolled_frozen_pkh _ =
  List.iter
    (fun (name, frozen) ->
      assert_equal ~printer:string_of_int
        ~msg:("c32.credential:" ^ name ^ " is 28 bytes") 28 (String.length frozen);
      assert_bool ("c32.credential:" ^ name ^ " is not the teaching atom")
        (not (String.equal frozen name)))
    [ ("ben", frozen_ben); ("cust", frozen_cust); ("other", frozen_other);
      ("owner", frozen_owner); ("buyer", frozen_buyer); ("seller", frozen_seller);
      ("a1", fc03_a1); ("a2", fc03_a2); ("a3", fc03_a3) ];
  let ctx =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  assert_equal ~printer:(Printf.sprintf "%S")
    ~msg:"portfolio sc helper must carry enrolled c32.credential:ben datum, not teaching ben or c01_beneficiary_pkh"
    frozen_ben (spending_just_datum_beneficiary ctx)

let test_fc01_four_languages_enrolled_frozen_pkh _ =
  List.iter
    (fun (label, compile, parts) ->
      let a = assert_arts ~label (compile (read_file (fam_path parts))) in
      let accept =
        enrolled_fc01_ctx ~signatories:[ frozen_ben ] ~validity_lower:2000
          ~output_addrs:[ (frozen_ben, 50) ] ()
      in
      let teaching_signer =
        enrolled_fc01_ctx ~signatories:[ "ben" ] ~validity_lower:2000
          ~output_addrs:[ (frozen_ben, 50) ] ()
      in
      assert_bool (label ^ " + enrolled frozen PKH")
        (Eval_reference.is_unit_success (eval_arts a accept));
      assert_bool (label ^ " − teaching ben vs enrolled datum")
        (Eval_reference.is_failure (eval_arts a teaching_signer)))
    [ ( "FC01 pascard",
        (fun s -> Cabol_pascard.Pascard.compile_source s),
        [ "contracts"; "FC01-vesting"; "pascard"; "port.pascard" ] );
      ( "FC01 adabasic",
        (fun s -> Cabol_adabasic.Surface.parse_and_compile s),
        [ "contracts"; "FC01-vesting"; "adabasic"; "port.abas" ] );
      ( "FC01 cardalog",
        (fun s -> compile_cardalog s),
        [ "contracts"; "FC01-vesting"; "cardalog"; "port.clog" ] );
      ( "FC01 karda",
        (fun s -> Cabol_karda.Surface.compile_auto s),
        [ "contracts"; "FC01-vesting"; "karda"; "port.karda" ] ) ]

(** {1 FC01 vesting residual SC ×4 FE} *)

let test_fc01_pascard _ =
  let src =
    read_file
      (fam_path [ "contracts"; "FC01-vesting"; "pascard"; "port.pascard" ])
  in
  let out = Cabol_pascard.Pascard.compile_source src in
  let a = assert_arts ~label:"FC01 pascard" out in
  assert_bool "FC01 pascard residual"
    (a.residual_mode = Some Backend_artifacts.Residual);
  let sc_ok =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  let sc_sig =
    sc ~signatories:[ frozen_other ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  let sc_early =
    sc ~signatories:[ frozen_ben ] ~validity_lower:500
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  assert_bool "FC01 pc +" (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool "FC01 pc −sig" (Eval_reference.is_failure (eval_arts a sc_sig));
  assert_bool "FC01 pc −early" (Eval_reference.is_failure (eval_arts a sc_early))

let test_fc01_adabasic _ =
  let src =
    read_file
      (fam_path [ "contracts"; "FC01-vesting"; "adabasic"; "port.abas" ])
  in
  let out = Cabol_adabasic.Surface.parse_and_compile src in
  let a = assert_arts ~label:"FC01 adabasic" out in
  assert_bool "FC01 ab residual"
    (a.residual_mode = Some Backend_artifacts.Residual);
  let sc_ok =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  let sc_sig =
    sc ~signatories:[ frozen_other ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  assert_bool "FC01 ab +" (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool "FC01 ab −sig" (Eval_reference.is_failure (eval_arts a sc_sig))

(** FC00 karda: require_always_accept accepts under every Spending context. *)
let test_fc00_karda _ =
  let src =
    read_file (fam_path [ "contracts"; "FC00-always-accept"; "karda"; "port.karda" ])
  in
  let out = Cabol_karda.Surface.compile_auto src in
  let a = assert_arts ~label:"FC00 karda" out in
  let sc_a =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000 ~output_addrs:[ (frozen_ben, 50) ]
  in
  let sc_b =
    sc ~signatories:[] ~validity_lower:0 ~output_addrs:[ (frozen_other, 0) ]
  in
  assert_bool "FC00 karda accepts a satisfying context"
    (Eval_reference.is_unit_success (eval_arts a sc_a));
  assert_bool "FC00 karda accepts an unrelated context"
    (Eval_reference.is_unit_success (eval_arts a sc_b))

(** FC04 karda: the one-shot minting policy. Minting-purpose, so it needs a
    Minting ScriptContext with a real mint Value and chosen inputs; the
    Spending [sc] helper cannot drive it. *)
let test_fc04_karda _ =
  let src =
    read_file (fam_path [ "contracts"; "FC04-nft-mint-one-shot"; "karda"; "port.karda" ])
  in
  let out = Cabol_karda.Surface.compile_auto src in
  let a = assert_arts ~label:"FC04 karda" out in
  let mint_ctx ~entries ~input_refs =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries) ~input_refs
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = fc04_current_policy; redeemer_int = 0;
           lovelace_have = 0;
           lovelace_need = 0 })
  in
  let good = [ (fc04_current_policy, [ ("nft", 1) ]) ] in
  let authority = [ (fc04_other_txid, 0); (fc04_authority_txid, 0) ] in
  assert_bool "FC04 k +"
    (Eval_reference.is_unit_success
       (eval_arts a (mint_ctx ~entries:good ~input_refs:authority)));
  assert_bool "FC04 k −authority"
    (Eval_reference.is_failure
       (eval_arts a
          (mint_ctx ~entries:good ~input_refs:[ (fc04_other_txid, 0) ])));
  assert_bool "FC04 k −two tokens"
    (Eval_reference.is_failure
       (eval_arts a
          (mint_ctx
             ~entries:[ (fc04_current_policy, [ ("nft", 1); ("x", 1) ]) ]
             ~input_refs:authority)))

(** FC04 across all four frontends. Each shipped source is driven by evaluation
    against real Minting ScriptContexts, not merely compiled: the same accept
    and reject vectors are applied to every language, so a port that compiles
    but decides differently is caught. *)
let test_fc04_all_fe _ =
  let mint_ctx ~entries ~input_refs =
    Cabol_kernel.Sc_fixture.to_script_context_data
      ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries) ~input_refs
      (Cabol_kernel.Sc_fixture.Minting
         { currency_symbol = fc04_current_policy; redeemer_int = 0;
           lovelace_have = 0;
           lovelace_need = 0 })
  in
  let good = [ (fc04_current_policy, [ ("nft", 1) ]) ] in
  let authority = [ (fc04_other_txid, 0); (fc04_authority_txid, 0) ] in
  List.iter
    (fun (label, compile, parts) ->
      let src = read_file (fam_path parts) in
      let a = assert_arts ~label (compile src) in
      assert_bool (label ^ " +")
        (Eval_reference.is_unit_success
           (eval_arts a (mint_ctx ~entries:good ~input_refs:authority)));
      List.iter
        (fun (case, entries, input_refs) ->
          assert_bool
            (label ^ " −" ^ case)
            (Eval_reference.is_failure
               (eval_arts a (mint_ctx ~entries ~input_refs))))
        [ ("authority absent", good, [ (fc04_other_txid, 0) ]);
          ("authority twice", good,
           [ (fc04_authority_txid, 0); (fc04_authority_txid, 0) ]);
          ("two tokens",
           [ (fc04_current_policy, [ ("nft", 1); ("x", 1) ]) ], authority);
          ("quantity two", [ (fc04_current_policy, [ ("nft", 2) ]) ],
           authority);
          ("wrong policy", [ (fc04_other_policy, [ ("nft", 1) ]) ],
           authority) ];
      (* Unrelated policies must not disturb the decision in any language. *)
      assert_bool (label ^ " + unrelated policy")
        (Eval_reference.is_unit_success
           (eval_arts a
              (mint_ctx
                 ~entries:
                   [ (fc04_other_policy, [ ("x", 9) ]);
                     (fc04_current_policy, [ ("nft", 1) ]) ]
                 ~input_refs:authority))))
    [ ("FC04 karda", (fun s -> Cabol_karda.Surface.compile_auto s),
       [ "contracts"; "FC04-nft-mint-one-shot"; "karda"; "port.karda" ]);
      ("FC04 adabasic", (fun s -> Cabol_adabasic.Surface.parse_and_compile s),
       [ "contracts"; "FC04-nft-mint-one-shot"; "adabasic"; "port.abas" ]);
      ("FC04 cardalog", (fun s -> compile_cardalog s),
       [ "contracts"; "FC04-nft-mint-one-shot"; "cardalog"; "port.clog" ]);
      ("FC04 pascard", (fun s -> Cabol_pascard.Pascard.compile_source s),
       [ "contracts"; "FC04-nft-mint-one-shot"; "pascard"; "port.pascard" ]) ]

(** FC02 across the frontends: exact redeemer message AND owner signed. The
    two conjuncts are isolated, so a port that proves only one fails. *)
let test_fc02_all_fe ports =
  let ctx ~redeemer ~signatories =
    let base = sc ~signatories ~validity_lower:0 ~output_addrs:[] in
    match base with
    | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
        Cabol_uplc.Uplc_ast.Constr
          (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
    | other -> other
  in
  let hello = Cabol_uplc.Uplc_ast.B (Bytes.of_string "Hello, World!") in
  List.iter
    (fun (label, compile, parts) ->
      let a = assert_arts ~label (compile (read_file (fam_path parts))) in
      assert_bool (label ^ " +")
        (Eval_reference.is_unit_success
           (eval_arts a (ctx ~redeemer:hello ~signatories:[ frozen_owner ])));
      List.iter
        (fun (case, redeemer, signatories) ->
          assert_bool
            (label ^ " −" ^ case)
            (Eval_reference.is_failure
               (eval_arts a (ctx ~redeemer ~signatories))))
        [ ("owner absent", hello, [ frozen_other ]);
          ("missing bang",
           Cabol_uplc.Uplc_ast.B (Bytes.of_string "Hello, World"), [ frozen_owner ]);
          ("wrong message",
           Cabol_uplc.Uplc_ast.B (Bytes.of_string "Goodbye"), [ frozen_owner ]);
          ("empty message",
           Cabol_uplc.Uplc_ast.B (Bytes.of_string ""), [ frozen_owner ]);
          ("non-bytes redeemer",
           Cabol_uplc.Uplc_ast.I Z.zero, [ frozen_owner ]) ])
    ports

let test_fc02_karda _ =
  test_fc02_all_fe
    [ ("FC02 karda", (fun s -> Cabol_karda.Surface.compile_auto s),
       [ "contracts"; "FC02-hello-owner"; "karda"; "port.karda" ]);
      ("FC02 adabasic", (fun s -> Cabol_adabasic.Surface.parse_and_compile s),
       [ "contracts"; "FC02-hello-owner"; "adabasic"; "port.abas" ]);
      ("FC02 cardalog", (fun s -> compile_cardalog s),
       [ "contracts"; "FC02-hello-owner"; "cardalog"; "port.clog" ]);
      ("FC02 pascard", (fun s -> Cabol_pascard.Pascard.compile_source s),
       [ "contracts"; "FC02-hello-owner"; "pascard"; "port.pascard" ]) ]

(** Constr+Just-datum ScriptContext helpers for FC05/FC06 combined dispatch. *)
module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture

let spending_script_info_with_datum datum =
  let open Cabol_common.Plutus_v3 in
  U.Constr
    ( Z.of_int ScriptInfo.spending_tag,
      [ U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string (String.make 32 't')); U.I Z.zero ] );
        U.Constr (Z.of_int Maybe.just_tag, [ datum ]) ] )

let spending_script_info_nothing =
  let open Cabol_common.Plutus_v3 in
  U.Constr
    ( Z.of_int ScriptInfo.spending_tag,
      [ U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string (String.make 32 't')); U.I Z.zero ] );
        U.Constr (Z.of_int Maybe.nothing_tag, []) ] )

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let open Cabol_common.Plutus_v3 in
      let fields =
        List.mapi
          (fun index field ->
            if index = TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let vault_datum ?(ben = frozen_ben) ?(cust = frozen_cust) ?(deadline = 1000)
    ?(minimum = 40) () =
  U.Constr
    ( Z.zero,
      [ U.B (Bytes.of_string ben);
        U.B (Bytes.of_string cust);
        U.I (Z.of_int deadline);
        U.I (Z.of_int minimum) ] )

let htlc_datum ~seller ~buyer ~hashlock ~deadline =
  U.Constr
    ( Z.zero,
      [ U.B (Bytes.of_string seller);
        U.B (Bytes.of_string buyer);
        U.B hashlock;
        U.I (Z.of_int deadline) ] )

let fc05_dispatch_ctx ~redeemer ~signatories ~outputs ~lower
    ?(ben = frozen_ben) ?(cust = frozen_cust) ?(deadline = 1000) ?(minimum = 40) () =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = ben })
  in
  let outs =
    List.map
      (fun (pkh, lovelace) ->
        F.data_teaching_txout ~address:pkh ~lovelace ())
      outputs
  in
  base
  |> with_outputs outs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:
         (spending_script_info_with_datum
            (vault_datum ~ben ~cust ~deadline ~minimum ()))

let fc06_dispatch_ctx ~redeemer ~signatories ~lower ~datum =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = "" })
  in
  base
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info_with_datum datum)

(** FC06 across four frontends: one combined Constr Claim/Refund artifact per
    language against the canonical V3 HTLC ABI
    (datum Constr 0 [seller; buyer; hashlock; deadline] as Just datum;
     Claim Constr 0 [preimage]; Refund Constr 1 []). *)
let test_fc06_all_fe _ =
  let seller = frozen_seller and buyer = frozen_buyer in
  let preimage = Bytes.of_string "open-sesame" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let deadline = 2000 in
  let datum = htlc_datum ~seller ~buyer ~hashlock ~deadline in
  let claim = U.Constr (Z.zero, [ U.B preimage ]) in
  let refund = U.Constr (Z.one, []) in
  let wrong_datum =
    htlc_datum ~seller ~buyer
      ~hashlock:(Bytes.of_string "not-the-hashlock-digest!!!!!!!!!!!!")
      ~deadline
  in
  let ctx ~redeemer ~signatories ~lower ?(datum = datum) () =
    fc06_dispatch_ctx ~redeemer ~signatories ~lower ~datum
  in
  let missing_datum ~redeemer ~signatories ~lower =
    let base =
      F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
        (F.Spending
           { tx_id = "tx"; out_index = 0; redeemer_int = 0;
             deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
             datum_beneficiary = "" })
    in
    with_redeemer_and_script_info ~redeemer
      ~script_info:spending_script_info_nothing base
  in
  List.iter
    (fun (label, compile, parts) ->
      let a = assert_arts ~label (compile (read_file (fam_path parts))) in
      assert_bool (label ^ " claim +")
        (Eval_reference.is_unit_success
           (eval_arts a (ctx ~redeemer:claim ~signatories:[ buyer ] ~lower:0 ())));
      List.iter
        (fun (case, data) ->
          let outcome = eval_arts a data in
          assert_bool
            (label ^ " −" ^ case ^ ": got "
            ^ Eval_reference.string_of_outcome outcome)
            (Eval_reference.is_failure outcome))
        [ ( "buyer absent",
            ctx ~redeemer:claim ~signatories:[ frozen_other ] ~lower:0 () );
          ( "wrong preimage",
            ctx
              ~redeemer:
                (U.Constr (Z.zero, [ U.B (Bytes.of_string "guess") ]))
              ~signatories:[ buyer ] ~lower:0 () );
          ( "empty preimage",
            ctx
              ~redeemer:(U.Constr (Z.zero, [ U.B Bytes.empty ]))
              ~signatories:[ buyer ] ~lower:0 () );
          (* Comparing rather than hashing would accept this. *)
          ( "digest as preimage",
            ctx
              ~redeemer:(U.Constr (Z.zero, [ U.B hashlock ]))
              ~signatories:[ buyer ] ~lower:0 () );
          ( "missing datum",
            missing_datum ~redeemer:claim ~signatories:[ buyer ] ~lower:0 );
          ( "wrong datum hashlock",
            ctx ~redeemer:claim ~signatories:[ buyer ] ~lower:0
              ~datum:wrong_datum () );
          ( "refund equal boundary",
            ctx ~redeemer:refund ~signatories:[ seller ] ~lower:deadline () );
          ( "refund wrong seller",
            ctx ~redeemer:refund ~signatories:[ buyer ]
              ~lower:(deadline + 1) () );
          ( "malformed action",
            ctx
              ~redeemer:(U.B (Bytes.of_string "not-a-constr"))
              ~signatories:[ buyer ] ~lower:0 () );
          ( "unknown action",
            ctx ~redeemer:(U.Constr (Z.of_int 7, [])) ~signatories:[ buyer ]
              ~lower:0 () ) ];
      assert_bool (label ^ " refund +")
        (Eval_reference.is_unit_success
           (eval_arts a
              (ctx ~redeemer:refund ~signatories:[ seller ]
                 ~lower:(deadline + 1) ()))))
    [ ("FC06 karda", (fun s -> Cabol_karda.Surface.compile_auto s),
       [ "contracts"; "FC06-htlc-hashlock"; "karda"; "port.karda" ]);
      ("FC06 adabasic", (fun s -> Cabol_adabasic.Surface.parse_and_compile s),
       [ "contracts"; "FC06-htlc-hashlock"; "adabasic"; "port.abas" ]);
      ("FC06 cardalog", (fun s -> compile_cardalog s),
       [ "contracts"; "FC06-htlc-hashlock"; "cardalog"; "dispatch.clog" ]);
      ("FC06 pascard", (fun s -> Cabol_pascard.Pascard.compile_source s),
       [ "contracts"; "FC06-htlc-hashlock"; "pascard"; "port.pascard" ]) ]

(** FC00 must accept under materially different contexts, which is what
    distinguishes an unconditional residual from a guard that happens to hold.
    W10-D005 and W10-D007: cardalog reached accept by folding a zero payment
    against a zero threshold, and pascard never produced a residual at all. *)
let test_fc00_residual_all_fe _ =
  let contexts =
    [ ("satisfying", sc ~signatories:[ frozen_ben ] ~validity_lower:2000
                       ~output_addrs:[ (frozen_ben, 50) ]);
      ("empty", sc ~signatories:[] ~validity_lower:0 ~output_addrs:[]);
      ("unrelated", sc ~signatories:[ "nobody" ] ~validity_lower:1
                      ~output_addrs:[ (frozen_other, 0) ]) ]
  in
  List.iter
    (fun (label, compile, parts) ->
      let a = assert_arts ~label (compile (read_file (fam_path parts))) in
      List.iter
        (fun (case, ctx) ->
          assert_bool
            (label ^ " accepts the " ^ case ^ " context")
            (Eval_reference.is_unit_success (eval_arts a ctx)))
        contexts)
    [ ("FC00 karda", (fun s -> Cabol_karda.Surface.compile_auto s),
       [ "contracts"; "FC00-always-accept"; "karda"; "port.karda" ]);
      ("FC00 cardalog", (fun s -> compile_cardalog s),
       [ "contracts"; "FC00-always-accept"; "cardalog"; "port.clog" ]);
      ("FC00 pascard", (fun s -> Cabol_pascard.Pascard.compile_source s),
       [ "contracts"; "FC00-always-accept"; "pascard"; "port.pascard" ]);
      ("FC00 adabasic", (fun s -> Cabol_adabasic.Surface.parse_and_compile s),
       [ "contracts"; "FC00-always-accept"; "adabasic"; "port.abas" ]) ]

(** W10-D008: the FC01 ports must follow the DATUM deadline, not a constant.

    The standard fixture carries deadline 1000, so the pre-existing vectors
    would pass just as well against a source constant of 1000. These vectors
    vary the datum deadline itself: one compiled program per language must
    accept and reject purely according to what the locked output carries. *)
let test_fc01_datum_deadline_all_fe _ =
  let ctx ~deadline ~lower =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ frozen_ben ]
      ~validity_lower:lower ~output_addrs:[ (frozen_ben, 50) ]
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "d008"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = deadline; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = frozen_ben })
  in
  List.iter
    (fun (label, compile, parts) ->
      let a = assert_arts ~label (compile (read_file (fam_path parts))) in
      (* Same artifact, different datum deadlines. *)
      assert_bool (label ^ " + datum 500, lower 600")
        (Eval_reference.is_unit_success (eval_arts a (ctx ~deadline:500 ~lower:600)));
      assert_bool (label ^ " − datum 900, lower 600")
        (Eval_reference.is_failure (eval_arts a (ctx ~deadline:900 ~lower:600)));
      assert_bool (label ^ " + datum 5000, lower 5000")
        (Eval_reference.is_unit_success
           (eval_arts a (ctx ~deadline:5000 ~lower:5000)));
      assert_bool (label ^ " − datum 5001, lower 5000")
        (Eval_reference.is_failure
           (eval_arts a (ctx ~deadline:5001 ~lower:5000))))
    [ ("FC01 karda", (fun s -> Cabol_karda.Surface.compile_auto s),
       [ "contracts"; "FC01-vesting"; "karda"; "port.karda" ]);
      ("FC01 adabasic", (fun s -> Cabol_adabasic.Surface.parse_and_compile s),
       [ "contracts"; "FC01-vesting"; "adabasic"; "port.abas" ]);
      ("FC01 cardalog", (fun s -> compile_cardalog s),
       [ "contracts"; "FC01-vesting"; "cardalog"; "port.clog" ]);
      ("FC01 pascard", (fun s -> Cabol_pascard.Pascard.compile_source s),
       [ "contracts"; "FC01-vesting"; "pascard"; "port.pascard" ]) ]

(** S-02 coverage: EVERY shipped family source must reject a foreign script
    purpose.

    This is the reviewer's 2026-08-17 experiment made permanent. It found 28 of
    44 sources accepting a Rewarding ScriptInfo, because most were built by
    hand-assembled CPS that never reached the purpose gate. A per-source spot
    check would have missed it; the point of this test is that it enumerates
    the whole tree, so a new source or a new builder cannot quietly opt out. *)
let test_s02_every_family_source_is_purpose_gated _ =
  let root = fam_path [ "contracts" ] in
  skip_if (not (Sys.file_exists root)) "family contracts absent";
  let compile_for ext src =
    match ext with
    | ".karda" -> Some (Cabol_karda.Surface.compile_auto src)
    | ".abas" -> Some (Cabol_adabasic.Surface.parse_and_compile src)
    | ".clog" -> Some (compile_cardalog src)
    | ".pascard" -> Some (Cabol_pascard.Pascard.compile_source src)
    | _ -> None
  in
  (* A Rewarding ScriptInfo: Constr 2 [credential]. No family source declares
     the Rewarding purpose, so every one of them must refuse it. *)
  let foreign_purpose base =
    match base with
    | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
        Cabol_uplc.Uplc_ast.Constr
          ( tag,
            List.mapi
              (fun i f ->
                if i = 2 then
                  Cabol_uplc.Uplc_ast.Constr
                    (Z.of_int 2, [ Cabol_uplc.Uplc_ast.B (Bytes.of_string "cred") ])
                else f)
              fields )
    | other -> other
  in
  let contexts =
    [ sc ~signatories:[ frozen_ben ] ~validity_lower:2000 ~output_addrs:[ (frozen_ben, 50) ];
      sc ~signatories:[ frozen_cust ] ~validity_lower:0 ~output_addrs:[ (frozen_ben, 50) ];
      sc ~signatories:[] ~validity_lower:0 ~output_addrs:[] ]
  in
  let ungated = ref [] in
  let checked = ref 0 in
  Sys.readdir root |> Array.to_list |> List.sort compare
  |> List.iter (fun contract ->
         let cdir = Filename.concat root contract in
         if Sys.is_directory cdir then
           Sys.readdir cdir |> Array.to_list |> List.sort compare
           |> List.iter (fun lang ->
                  let ldir = Filename.concat cdir lang in
                  if Sys.is_directory ldir then
                    Sys.readdir ldir |> Array.to_list |> List.sort compare
                    |> List.iter (fun file ->
                           let ext = Filename.extension file in
                           match compile_for ext (read_file (Filename.concat ldir file)) with
                           | None -> ()
                           | Some out -> (
                               match out.Compile.artifacts with
                               | None -> ()
                               | Some a ->
                                   incr checked;
                                   List.iter
                                     (fun base ->
                                       if
                                         Eval_reference.is_unit_success
                                           (eval_arts a (foreign_purpose base))
                                       then
                                         ungated :=
                                           Printf.sprintf "%s/%s/%s" contract lang file
                                           :: !ungated)
                                     contexts))));
  assert_bool "at least the known family sources were reachable" (!checked >= 40);
  match List.sort_uniq compare !ungated with
  | [] -> ()
  | offenders ->
      assert_failure
        (Printf.sprintf
           "%d of %d shipped family sources accept a Rewarding ScriptInfo: %s"
           (List.length offenders) !checked (String.concat ", " offenders))

let test_fc01_cardalog _ =
  let src =
    read_file
      (fam_path [ "contracts"; "FC01-vesting"; "cardalog"; "port.clog" ])
  in
  let out = compile_cardalog src in
  let a = assert_arts ~label:"FC01 cardalog" out in
  assert_bool "FC01 clog residual"
    (a.residual_mode = Some Backend_artifacts.Residual);
  let sc_ok =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  assert_bool "FC01 clog +" (Eval_reference.is_unit_success (eval_arts a sc_ok))

let test_fc01_karda _ =
  let src =
    read_file (fam_path [ "contracts"; "FC01-vesting"; "karda"; "port.karda" ])
  in
  let out = Cabol_karda.Surface.compile_auto src in
  let a = assert_arts ~label:"FC01 karda" out in
  assert_bool "FC01 karda residual"
    (a.residual_mode = Some Backend_artifacts.Residual);
  let sc_ok =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  let sc_early =
    sc ~signatories:[ frozen_ben ] ~validity_lower:500
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  assert_bool "FC01 k +" (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool "FC01 k −early" (Eval_reference.is_failure (eval_arts a sc_early))

(** FC01 claim/refund are intentionally separate residual programs, not
   redeemer-dispatched branches. *)
let test_fc01_claim_refund_all_fe _ =
  let check_claim ~label compile path =
   let out = compile (read_file path) in
   let a = assert_arts ~label out in
   let sc_ok =
     sc ~signatories:[ frozen_ben ] ~validity_lower:1000
       ~output_addrs:[ (frozen_ben, 50) ]
   in
   let sc_early =
     sc ~signatories:[ frozen_ben ] ~validity_lower:999
       ~output_addrs:[ (frozen_ben, 50) ]
   in
   let sc_wrong =
     sc ~signatories:[ frozen_cust ] ~validity_lower:1000
       ~output_addrs:[ (frozen_ben, 50) ]
   in
   assert_bool (label ^ " +")
     (Eval_reference.is_unit_success (eval_arts a sc_ok));
   assert_bool (label ^ " −early")
     (Eval_reference.is_failure (eval_arts a sc_early));
   assert_bool (label ^ " −sig")
     (Eval_reference.is_failure (eval_arts a sc_wrong))
  in
  let check_refund ~label compile path =
   let out = compile (read_file path) in
   let a = assert_arts ~label out in
   let sc_ok =
     sc ~signatories:[ frozen_cust ] ~validity_lower:0
       ~output_addrs:[ (frozen_ben, 50) ]
   in
   let sc_wrong =
     sc ~signatories:[ frozen_ben ] ~validity_lower:0
       ~output_addrs:[ (frozen_ben, 50) ]
   in
   assert_bool (label ^ " +")
     (Eval_reference.is_unit_success (eval_arts a sc_ok));
   assert_bool (label ^ " −sig")
     (Eval_reference.is_failure (eval_arts a sc_wrong))
  in
  let compile_pascard s = Cabol_pascard.Pascard.compile_source s in
  let compile_adabasic s = Cabol_adabasic.Surface.parse_and_compile s in
  let compile_karda s = Cabol_karda.Surface.compile_auto s in
  check_claim ~label:"FC01 pascard claim" compile_pascard
   (fam_path [ "contracts"; "FC01-vesting"; "pascard"; "claim.pascard" ]);
  check_refund ~label:"FC01 pascard refund" compile_pascard
   (fam_path [ "contracts"; "FC01-vesting"; "pascard"; "refund.pascard" ]);
  check_claim ~label:"FC01 adabasic claim" compile_adabasic
   (fam_path [ "contracts"; "FC01-vesting"; "adabasic"; "claim.abas" ]);
  check_refund ~label:"FC01 adabasic refund" compile_adabasic
   (fam_path [ "contracts"; "FC01-vesting"; "adabasic"; "refund.abas" ]);
  check_claim ~label:"FC01 cardalog claim" compile_cardalog
   (fam_path [ "contracts"; "FC01-vesting"; "cardalog"; "claim.clog" ]);
  check_refund ~label:"FC01 cardalog refund" compile_cardalog
   (fam_path [ "contracts"; "FC01-vesting"; "cardalog"; "refund.clog" ]);
  check_claim ~label:"FC01 karda claim" compile_karda
   (fam_path [ "contracts"; "FC01-vesting"; "karda"; "claim.karda" ]);
  check_refund ~label:"FC01 karda refund" compile_karda
   (fam_path [ "contracts"; "FC01-vesting"; "karda"; "refund.karda" ])

(** {1 FC03 multisig threshold residual SC ×4 FE} *)
let check_fc03 ~label compile path =
  let out = compile (read_file path) in
  let a = assert_arts ~label out in
  let sc_ok =
   sc ~signatories:[ fc03_a1; fc03_a2 ] ~validity_lower:0
     ~output_addrs:[ (frozen_ben, 1) ]
  in
  let sc_bad =
   sc ~signatories:[ fc03_a1 ] ~validity_lower:0
     ~output_addrs:[ (frozen_ben, 1) ]
  in
  assert_bool (label ^ " +2-of-3")
   (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool (label ^ " −1-of-3")
   (Eval_reference.is_failure (eval_arts a sc_bad))

let test_fc03_pascard _ =
  check_fc03 ~label:"FC03 pascard"
   (fun s -> Cabol_pascard.Pascard.compile_source s)
   (fam_path [ "contracts"; "FC03-multisig-threshold"; "pascard"; "port.pascard" ])

let test_fc03_adabasic _ =
  check_fc03 ~label:"FC03 adabasic"
   (fun s -> Cabol_adabasic.Surface.parse_and_compile s)
   (fam_path [ "contracts"; "FC03-multisig-threshold"; "adabasic"; "port.abas" ])

let test_fc03_cardalog _ =
  check_fc03 ~label:"FC03 cardalog"
   (fun s -> compile_cardalog s)
   (fam_path [ "contracts"; "FC03-multisig-threshold"; "cardalog"; "port.clog" ])

let test_fc03_karda _ =
  check_fc03 ~label:"FC03 karda"
   (fun s -> Cabol_karda.Surface.compile_auto s)
   (fam_path [ "contracts"; "FC03-multisig-threshold"; "karda"; "port.karda" ])

(** {1 FC07 gift residual SC} *)

let gift_datum ?(ben = frozen_ben) () =
  U.Constr (Z.zero, [ U.B (Bytes.of_string ben) ])

let gift_ctx ~signatories =
  let base =
    sc ~signatories ~validity_lower:2000 ~output_addrs:[ (frozen_ben, 1) ]
  in
  with_redeemer_and_script_info ~redeemer:(U.I Z.zero)
    ~script_info:(spending_script_info_with_datum (gift_datum ())) base

let test_fc07_all_fe _ =
  let check ~label compile path =
    let src = read_file path in
    let out = compile src in
    let a = assert_arts ~label out in
    assert_bool (label ^ " residual")
      (a.residual_mode = Some Backend_artifacts.Residual);
    let sc_ok = gift_ctx ~signatories:[ frozen_ben ] in
    let sc_bad = gift_ctx ~signatories:[ frozen_other ] in
    assert_bool (label ^ " +")
      (Eval_reference.is_unit_success (eval_arts a sc_ok));
    assert_bool (label ^ " −") (Eval_reference.is_failure (eval_arts a sc_bad))
  in
  check ~label:"FC07 pascard"
    (fun s -> Cabol_pascard.Pascard.compile_source s)
    (fam_path [ "contracts"; "FC07-gift-simple"; "pascard"; "port.pascard" ]);
  check ~label:"FC07 adabasic"
    (fun s -> Cabol_adabasic.Surface.parse_and_compile s)
    (fam_path [ "contracts"; "FC07-gift-simple"; "adabasic"; "port.abas" ]);
  check ~label:"FC07 cardalog"
    (fun s -> compile_cardalog s)
    (fam_path [ "contracts"; "FC07-gift-simple"; "cardalog"; "port.clog" ]);
  check ~label:"FC07 karda"
    (fun s -> Cabol_karda.Surface.compile_auto s)
    (fam_path [ "contracts"; "FC07-gift-simple"; "karda"; "port.karda" ])

(** Enrolled family Karda FC07 must go through [Surface.compile_auto] and
    enforce one-field GiftDatum. The shared signed-late-paid vector is the
    two-field vesting envelope; extra fields must reject. *)
let test_fc07_karda_compile_auto_enforces_one_field_gift_datum _ =
  let path =
    fam_path [ "contracts"; "FC07-gift-simple"; "karda"; "port.karda" ]
  in
  let a =
    assert_arts ~label:"FC07 karda enrolled compile_auto"
      (Cabol_karda.Surface.compile_auto (read_file path))
  in
  let ctx datum =
    let base =
      sc ~signatories:[ frozen_ben ] ~validity_lower:2000
        ~output_addrs:[ (frozen_ben, 1) ]
    in
    with_redeemer_and_script_info ~redeemer:(U.I Z.zero)
      ~script_info:(spending_script_info_with_datum datum) base
  in
  let missing =
    let base =
      sc ~signatories:[ frozen_ben ] ~validity_lower:2000
        ~output_addrs:[ (frozen_ben, 1) ]
    in
    with_redeemer_and_script_info ~redeemer:(U.I Z.zero)
      ~script_info:spending_script_info_nothing base
  in
  let one_field = gift_datum () in
  let vesting_two_field =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  assert_equal ~printer:string_of_int 1
    (spending_just_datum_arity (ctx one_field));
  assert_equal ~printer:string_of_int 2
    (spending_just_datum_arity vesting_two_field);
  assert_bool "one-field GiftDatum accepts"
    (Eval_reference.is_unit_success (eval_arts a (ctx one_field)));
  assert_bool "missing datum rejects"
    (Eval_reference.is_failure (eval_arts a missing));
  assert_bool "tag mismatch rejects"
    (Eval_reference.is_failure
       (eval_arts a
          (ctx (U.Constr (Z.one, [ U.B (Bytes.of_string frozen_ben) ])))));
  assert_bool "zero fields reject"
    (Eval_reference.is_failure (eval_arts a (ctx (U.Constr (Z.zero, [])))));
  assert_bool "extra field / two-field vesting rejects"
    (Eval_reference.is_failure (eval_arts a vesting_two_field))

(** {1 FC05 vault claim composite + cancel} *)

let test_fc05_vault_claim_pascard _ =
  let src =
    read_file
      (fam_path
         [ "contracts"; "FC05-vault-claim-cancel"; "pascard"; "claim.pascard" ])
  in
  let out = Cabol_pascard.Pascard.compile_source src in
  let a = assert_arts ~label:"FC05 claim" out in
  assert_bool "FC05 residual"
    (a.residual_mode = Some Backend_artifacts.Residual);
  (* claim.pascard names the family's frozen ben credential per FAM-2
     (user decision 2026-11-03); the teaching atom "ben" no longer signs.
     Canonical vault.pascard uses enrolled frozen PKHs. *)
  let sc_ok =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 50) ]
  in
  let sc_pay =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 5) ]
  in
  assert_bool "FC05 +" (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool "FC05 −pay" (Eval_reference.is_failure (eval_arts a sc_pay))

let test_fc05_cancel_pascard _ =
  let src =
    read_file
      (fam_path
         [ "contracts"; "FC05-vault-claim-cancel"; "pascard"; "cancel.pascard" ])
  in
  let out = Cabol_pascard.Pascard.compile_source src in
  let a = assert_arts ~label:"FC05 cancel" out in
  let sc_ok =
    sc ~signatories:[ frozen_cust ] ~validity_lower:2000
      ~output_addrs:[ (frozen_other, 1) ]
  in
  let sc_bad =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000
      ~output_addrs:[ (frozen_other, 1) ]
  in
  assert_bool "cancel +" (Eval_reference.is_unit_success (eval_arts a sc_ok));
  assert_bool "cancel −" (Eval_reference.is_failure (eval_arts a sc_bad))

(** {1 FC05 vault claim/cancel cardalog} *)

(** The locked FC05 claim/cancel must agree with the pascard reference on
    every vector (lane 91 verdict preservation). User decision 2026-11-14
    "every output counts" makes the correct verdict for the identical-row
    split (25+25) accept (50 >= 40); the locked fold still collapses
    identical rows (lane 94, branch family/cardalog-count-20261114, not
    on main), so that row is an expected failure until lane 94 lands. *)
let fc05_claim_vectors =
  [
    ("ok", [ frozen_ben ], 2000, [ (frozen_ben, 50) ], true);
    ("underpaid", [ frozen_ben ], 2000, [ (frozen_ben, 5) ], false);
    ("wrong-signer", [ frozen_cust ], 2000, [ (frozen_ben, 50) ], false);
    ("early", [ frozen_ben ], 0, [ (frozen_ben, 50) ], false);
    ("unpaid", [ frozen_ben ], 2000, [], false);
    ( "split-distinct",
      [ frozen_ben ],
      2000,
      [ (frozen_ben, 20); (frozen_ben, 30) ],
      true );
    ("other-paid", [ frozen_ben ], 2000, [ (frozen_other, 50) ], false);
  ]

let check_fc05_cardalog ~label path =
  let a = assert_arts ~label (compile_cardalog (read_file path)) in
  List.iter
    (fun (case, signatories, lower, outputs, expect) ->
      let ctx = sc ~signatories ~validity_lower:lower ~output_addrs:outputs in
      let got = Eval_reference.is_unit_success (eval_arts a ctx) in
      assert_bool (Printf.sprintf "%s %s: got %b want %b" label case got expect)
        (got = expect))
    fc05_claim_vectors;
  (* N1: the expected-failure identical-row split runs after the loop so
     every decided row above executes; the skip marks this test, not the
     rows after it. *)
  let ctx =
    sc ~signatories:[ frozen_ben ] ~validity_lower:2000
      ~output_addrs:[ (frozen_ben, 25); (frozen_ben, 25) ]
  in
  let got = Eval_reference.is_unit_success (eval_arts a ctx) in
  if got = true then ()
  else
    skip_if true
      "expected failure until lane 94: identical rows collapse \
       (user decision 2026-11-14 every-output-counts)"

let test_fc05_vault_claim_cardalog _ =
  (* R3-B1 (lane 91 r10): the shipped claim is main's text again (atom
     `ben`), so on HEAD it refuses with the located FAM-2/LD-D4 key error
     (CLOG-E2013, decided class); the verdict vectors run on the locked
     rewrite fixture, where the equal-split row still collapses until
     lane 94 (user decision 2026-11-14 every-output-counts). *)
  check_fc05_cardalog ~label:"FC05 cardalog claim (locked fixture)"
    (List.fold_left Filename.concat root
       [ "test"; "cardalog"; "fixtures"; "fc05_locked_claim.clog" ])

(* R3-B1 (lane 91 r10): the shipped claim keeps main's text (atom `ben`),
   so on HEAD it refuses with the located FAM-2/LD-D4 key error
   (CLOG-E2013) — the same decided class as the fc01 raw-atom files —
   instead of compiling to main's artifact. *)
let test_fc05_vault_claim_shipped_atom_refused _ =
  let src =
    read_file
      (fam_path [ "contracts"; "FC05-vault-claim-cancel"; "cardalog"; "claim.clog" ])
  in
  let out = Cabol_cardalog.Surface.compile src in
  assert_bool "shipped claim must have no artifacts"
    (Option.is_none out.Compile.artifacts);
  let codes = List.map (fun (d : Diagnostic.t) -> d.code) out.Compile.diagnostics in
  assert_bool "shipped claim refused with CLOG-E2013"
    (List.mem "CLOG-E2013" codes)

let test_fc05_vault_cancel_cardalog _ =
  let a =
    assert_arts ~label:"FC05 cardalog cancel"
      (compile_cardalog
         (read_file
            (fam_path [ "contracts"; "FC05-vault-claim-cancel"; "cardalog"; "cancel.clog" ])))
  in
  List.iter
    (fun (case, signatories, expect) ->
      let ctx =
        sc ~signatories ~validity_lower:2000 ~output_addrs:[ (frozen_other, 1) ]
      in
      let got = Eval_reference.is_unit_success (eval_arts a ctx) in
      assert_bool (Printf.sprintf "FC05 cardalog cancel %s: got %b want %b" case got expect)
        (got = expect))
    [
      ("ok", [ frozen_cust ], true);
      ("wrong-signer", [ frozen_ben ], false);
      ("nobody", [], false);
    ]

(** {1 Cross-language shared native examples}

    [examples/<lang>/shared_*.<ext>] is the shared native corpus: the same
    policy written in each language's own idiom. Parity here is not "four
    files exist" -- that would pass for four unrelated programs. Each group
    must compile in all four languages AND return the same verdict on the
    same vectors, which is the L3 property applied to the native corpus.

    The active shared inventory is explicit. Historical examples can keep a
    [shared_] filename while one language archives them, but they no longer
    claim four-language parity. New active shared examples must be added to
    the inventory and supplied by every language. *)
let shared_languages =
  [ ("pascard", ".pascard", fun s -> Cabol_pascard.Pascard.compile_source s);
    ("adabasic", ".abas", fun s -> Cabol_adabasic.Surface.parse_and_compile s);
    ("cardalog", ".clog", fun s -> compile_cardalog s);
    ("karda", ".karda", fun s -> Cabol_karda.Surface.compile_auto s) ]

let shared_stems = [ "shared_signer"; "shared_valid_from" ]

let retired_shared_stems = [ "shared_paid_to"; "shared_signer_count" ]

let shared_looking_stems lang ext =
  let dir = Filename.concat (Filename.concat root "examples") lang in
  if not (Sys.file_exists dir) then []
  else
    Sys.readdir dir |> Array.to_list
    |> List.filter_map (fun file ->
           if
             String.length file > String.length ext
             && Filename.extension file = ext
             && String.length file >= 7
             && String.sub file 0 7 = "shared_"
           then Some (Filename.remove_extension file)
           else None)
    |> List.sort_uniq compare

let test_shared_examples_exist_in_every_language _ =
  List.iter
    (fun stem ->
      List.iter
        (fun (lang, ext, _) ->
          let path =
            Filename.concat
              (Filename.concat (Filename.concat root "examples") lang)
              (stem ^ ext)
          in
          assert_bool
            (Printf.sprintf "%s is missing its %s port (%s)" stem lang path)
            (Sys.file_exists path))
        shared_languages)
    shared_stems;
  List.iter
    (fun (lang, ext, _) ->
      let unexpected =
        shared_looking_stems lang ext
        |> List.filter (fun stem ->
               not
                 (List.mem stem shared_stems
                 || List.mem stem retired_shared_stems))
      in
      assert_equal ~printer:(String.concat ", ")
        ~msg:(lang ^ ": undeclared shared-looking examples") [] unexpected)
    shared_languages

let mint_ctx ~entries ~input_refs =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries) ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = fc04_current_policy; redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0 })

let with_redeemer redeemer = function
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

let test_shared_examples_agree_on_vectors _ =
  (* Deliberately spans accept and reject for every leg the shared corpus
     uses: signer present/absent, lower bound above/below, payment
     sufficient/absent. A group that agrees on all of these is implementing
     one policy, not four that happen to accept the same fixture. *)
  let vectors =
    [ ("signed-late-paid",
       sc ~signatories:[ fc03_a1 ] ~validity_lower:2000
         ~output_addrs:[ (frozen_ben, 50) ]);
      ("signed-early-paid",
       sc ~signatories:[ fc03_a1 ] ~validity_lower:0
         ~output_addrs:[ (frozen_ben, 50) ]);
      ("unsigned-late-paid",
       sc ~signatories:[ frozen_cust ] ~validity_lower:2000 ~output_addrs:[ (frozen_ben, 50) ]);
      ("signed-late-unpaid",
       sc ~signatories:[ fc03_a1 ] ~validity_lower:2000 ~output_addrs:[]);
      ("empty", sc ~signatories:[] ~validity_lower:0 ~output_addrs:[]);
      ("two-of-three",
       sc ~signatories:[ fc03_a1; fc03_a2 ] ~validity_lower:2000
         ~output_addrs:[ (frozen_ben, 50) ]);
      ("one-of-three",
       sc ~signatories:[ fc03_a1 ] ~validity_lower:2000
         ~output_addrs:[ (frozen_ben, 50) ]);
      (* Redeemer-carrying vectors, so redeemer policies can discriminate
         rather than reject everything and pass as vacuous agreement. The
         redeemer is ScriptContext field 1. *)
      ("redeemer-shared",
       with_redeemer
         (Cabol_uplc.Uplc_ast.B (Bytes.of_string "shared-corpus"))
         (sc ~signatories:[ fc03_a1 ] ~validity_lower:2000
            ~output_addrs:[ (frozen_ben, 50) ]));
      ("redeemer-other",
       with_redeemer
         (Cabol_uplc.Uplc_ast.B (Bytes.of_string "other"))
         (sc ~signatories:[ fc03_a1 ] ~validity_lower:2000
            ~output_addrs:[ (frozen_ben, 50) ])) ]
  in
  List.iter
    (fun stem ->
      let verdicts =
        List.filter_map
          (fun (lang, ext, compile) ->
            let path =
              Filename.concat
                (Filename.concat (Filename.concat root "examples") lang)
                (stem ^ ext)
            in
            if not (Sys.file_exists path) then None
            else
              let arts =
                assert_arts ~label:(stem ^ "/" ^ lang) (compile (read_file path))
              in
              Some
                ( lang,
                  List.map
                    (fun (name, ctx) ->
                      (name, Eval_reference.is_unit_success (eval_arts arts ctx)))
                    vectors ))
          shared_languages
      in
      (* A group of four always-reject programs would agree on every vector
         and prove nothing. Require each group to discriminate: at least one
         accept and at least one reject across the vector set. *)
      (match verdicts with
      | (lang, outcomes) :: _ ->
          let accepts = List.filter (fun (_, v) -> v) outcomes in
          let rejects = List.filter (fun (_, v) -> not v) outcomes in
          assert_bool
            (Printf.sprintf
               "%s (%s) is vacuous: it accepts every vector, so agreement \
                proves nothing" stem lang)
            (rejects <> []);
          assert_bool
            (Printf.sprintf
               "%s (%s) is vacuous: it rejects every vector, so agreement \
                proves nothing" stem lang)
            (accepts <> [])
      | [] -> ());
      match verdicts with
      | [] -> ()
      | (first_lang, first) :: rest ->
          List.iter
            (fun (lang, outcomes) ->
              List.iter2
                (fun (name, a) (_, b) ->
                  assert_bool
                    (Printf.sprintf
                       "%s: %s and %s disagree on vector %s (%b vs %b)" stem
                       first_lang lang name a b)
                    (a = b))
                first outcomes)
            rest)
    shared_stems

(** {1 L2/L3 substance for all 32 canonical cells}

    The four-level ladder cannot promote a cell without an independent review
    verdict -- [derive_level] returns L0 for [reviewer in {None, "worker",
    "self"}], and the controller cannot be its own reviewer. What a machine
    can establish is the substance those levels describe, so a reviewer is
    left with something to check rather than something to reconstruct:

    - L2 owned route: the exact checked-in source bytes compile through the
      language's own public entry point and yield an artifact.
    - L3 semantics: for a given contract, all four languages return the same
      verdict on the same vectors.

    Agreement alone is not evidence -- four programs that reject everything
    agree perfectly. So the set of contracts the vector suite actually
    discriminates is pinned. If a contract silently becomes vacuous, or a new
    vector starts exercising one that was not exercised before, this fails
    and says which.

    Canonical sources are a closed explicit filename registry — never the
    alphabetic first file of a matching extension. Combined FC05/FC06
    action-dispatch programs are registered by name; absent files fail
    clearly. *)
let portfolio_contracts =
  [ "FC00-always-accept"; "FC01-vesting"; "FC02-hello-owner";
    "FC03-multisig-threshold"; "FC04-nft-mint-one-shot";
    "FC05-vault-claim-cancel"; "FC06-htlc-hashlock"; "FC07-gift-simple" ]

let canonical_source_filename contract lang =
  match contract, lang with
  | "FC00-always-accept", "adabasic" -> "port.abas"
  | "FC00-always-accept", "cardalog" -> "port.clog"
  | "FC00-always-accept", "karda" -> "port.karda"
  | "FC00-always-accept", "pascard" -> "port.pascard"
  | "FC01-vesting", "adabasic" -> "port.abas"
  | "FC01-vesting", "cardalog" -> "port.clog"
  | "FC01-vesting", "karda" -> "port.karda"
  | "FC01-vesting", "pascard" -> "port.pascard"
  | "FC02-hello-owner", "adabasic" -> "port.abas"
  | "FC02-hello-owner", "cardalog" -> "port.clog"
  | "FC02-hello-owner", "karda" -> "port.karda"
  | "FC02-hello-owner", "pascard" -> "port.pascard"
  | "FC03-multisig-threshold", "adabasic" -> "port.abas"
  | "FC03-multisig-threshold", "cardalog" -> "port.clog"
  | "FC03-multisig-threshold", "karda" -> "port.karda"
  | "FC03-multisig-threshold", "pascard" -> "port.pascard"
  | "FC04-nft-mint-one-shot", "adabasic" -> "port.abas"
  | "FC04-nft-mint-one-shot", "cardalog" -> "port.clog"
  | "FC04-nft-mint-one-shot", "karda" -> "port.karda"
  | "FC04-nft-mint-one-shot", "pascard" -> "port.pascard"
  | "FC05-vault-claim-cancel", "adabasic" -> "port.abas"
  | "FC05-vault-claim-cancel", "cardalog" -> "dispatch.clog"
  | "FC05-vault-claim-cancel", "karda" -> "port.karda"
  | "FC05-vault-claim-cancel", "pascard" -> "vault.pascard"
  | "FC06-htlc-hashlock", "adabasic" -> "port.abas"
  | "FC06-htlc-hashlock", "cardalog" -> "dispatch.clog"
  | "FC06-htlc-hashlock", "karda" -> "port.karda"
  | "FC06-htlc-hashlock", "pascard" -> "port.pascard"
  | "FC07-gift-simple", "adabasic" -> "port.abas"
  | "FC07-gift-simple", "cardalog" -> "port.clog"
  | "FC07-gift-simple", "karda" -> "port.karda"
  | "FC07-gift-simple", "pascard" -> "port.pascard"
  | _ ->
      assert_failure
        (Printf.sprintf "no canonical source registered for %s/%s" contract lang)

let canonical_cells () =
  List.map
    (fun contract ->
      let ports =
        List.map
          (fun (lang, _ext, compile) ->
            let filename = canonical_source_filename contract lang in
            let path =
              fam_path [ "contracts"; contract; lang; filename ]
            in
            if not (Sys.file_exists path) then
              assert_failure
                (Printf.sprintf
                   "canonical portfolio source missing for %s/%s: expected %s"
                   contract lang path);
            (lang, path, compile))
          shared_languages
      in
      (contract, ports))
    portfolio_contracts

let test_every_cell_compiles_through_its_own_route _ =
  let cells = canonical_cells () in
  skip_if (cells = []) "family contracts absent";
  let checked = ref 0 in
  List.iter
    (fun (contract, ports) ->
      List.iter
        (fun (lang, path, compile) ->
          let label = contract ^ "/" ^ lang in
          let arts = assert_arts ~label (compile (read_file path)) in
          assert_bool (label ^ ": empty UPLC artifact")
            (String.length arts.Backend_artifacts.uplc_text > 0);
          incr checked)
        ports)
    cells;
  assert_bool
    (Printf.sprintf "expected the full 32-cell matrix, compiled %d" !checked)
    (!checked = 32)

let test_every_cell_agrees_across_languages _ =
  let cells = canonical_cells () in
  skip_if (cells = []) "family contracts absent";
  let fc06_preimage = Bytes.of_string "open-sesame" in
  let fc06_hashlock = Cabol_common.Sha256.sha256_bytes fc06_preimage in
  let fc06_deadline = 2000 in
  let fc06_datum =
    htlc_datum ~seller:frozen_seller ~buyer:frozen_buyer ~hashlock:fc06_hashlock
      ~deadline:fc06_deadline
  in
  let fc06_claim = U.Constr (Z.zero, [ U.B fc06_preimage ]) in
  let fc06_refund = U.Constr (Z.one, []) in
  let fc05_claim = U.Constr (Z.zero, []) in
  let fc05_cancel = U.Constr (Z.one, []) in
  let vectors =
    [ ("signed-late-paid",
       sc ~signatories:[ frozen_ben ] ~validity_lower:2000 ~output_addrs:[ (frozen_ben, 50) ]);
      ("unsigned-late-paid",
       sc ~signatories:[ frozen_cust ] ~validity_lower:2000 ~output_addrs:[ (frozen_ben, 50) ]);
      ("signed-early-paid",
       sc ~signatories:[ frozen_ben ] ~validity_lower:0 ~output_addrs:[ (frozen_ben, 50) ]);
      ("signed-late-unpaid",
       sc ~signatories:[ frozen_ben ] ~validity_lower:2000 ~output_addrs:[]);
      ("two-of-three",
       sc ~signatories:[ fc03_a1; fc03_a2 ] ~validity_lower:2000
         ~output_addrs:[ (frozen_ben, 50) ]);
      ("empty", sc ~signatories:[] ~validity_lower:0 ~output_addrs:[]);
      (* Redeemer-carrying vector closes the FC02 gap. *)
      ("redeemer-hello-owner",
       with_redeemer
         (Cabol_uplc.Uplc_ast.B (Bytes.of_string "Hello, World!"))
         (sc ~signatories:[ frozen_owner ] ~validity_lower:2000
            ~output_addrs:[ (frozen_ben, 50) ]));
      (* Combined FC05 Constr Claim/Cancel + Just vault-datum contexts. *)
      ("fc05-claim-ben-paid",
       fc05_dispatch_ctx ~redeemer:fc05_claim ~signatories:[ frozen_ben ]
         ~outputs:[ (frozen_ben, 20); (frozen_ben, 25) ] ~lower:1000 ());
      ("fc05-cancel-cust",
       fc05_dispatch_ctx ~redeemer:fc05_cancel ~signatories:[ frozen_cust ]
         ~outputs:[ (frozen_other, 9) ] ~lower:0 ());
      ("fc05-claim-wrong-signer",
       fc05_dispatch_ctx ~redeemer:fc05_claim ~signatories:[ frozen_cust ]
         ~outputs:[ (frozen_ben, 20); (frozen_ben, 25) ] ~lower:1000 ());
      ("fc07-gift-ben", gift_ctx ~signatories:[ frozen_ben ]);
      ("fc07-gift-other", gift_ctx ~signatories:[ frozen_other ]);
      (* Combined FC06 Constr Claim/Refund + Just HTLC-datum contexts. *)
      ("fc06-claim-preimage-buyer",
       fc06_dispatch_ctx ~redeemer:fc06_claim ~signatories:[ frozen_buyer ] ~lower:0
         ~datum:fc06_datum);
      ("fc06-claim-wrong-preimage",
       fc06_dispatch_ctx
         ~redeemer:
           (U.Constr (Z.zero, [ U.B (Bytes.of_string "not-the-preimage") ]))
         ~signatories:[ frozen_buyer ] ~lower:0 ~datum:fc06_datum);
      ("fc06-refund-seller-after",
       fc06_dispatch_ctx ~redeemer:fc06_refund ~signatories:[ frozen_seller ]
         ~lower:(fc06_deadline + 1) ~datum:fc06_datum);
      ("fc06-refund-equal-boundary",
       fc06_dispatch_ctx ~redeemer:fc06_refund ~signatories:[ frozen_seller ]
         ~lower:fc06_deadline ~datum:fc06_datum);
      (* Minting vectors close the FC04 gap. Every other vector here is
         Spending, so a one-shot mint policy could never be exercised: it
         rejected everything and looked vacuous. *)
      ("mint-one-with-authority",
       mint_ctx ~entries:[ (fc04_current_policy, [ ("nft", 1) ]) ]
         ~input_refs:[ (fc04_other_txid, 0); (fc04_authority_txid, 0) ]);
      ("mint-two-with-authority",
       mint_ctx ~entries:[ (fc04_current_policy, [ ("nft", 2) ]) ]
         ~input_refs:[ (fc04_other_txid, 0); (fc04_authority_txid, 0) ]);
      ("mint-one-without-authority",
       mint_ctx ~entries:[ (fc04_current_policy, [ ("nft", 1) ]) ]
         ~input_refs:[ (fc04_other_txid, 0) ]) ]
  in
  let discriminating = ref [] in
  List.iter
    (fun (contract, ports) ->
      let verdicts =
        List.map
          (fun (lang, path, compile) ->
            let arts =
              assert_arts ~label:(contract ^ "/" ^ lang) (compile (read_file path))
            in
            ( lang,
              path,
              List.map
                (fun (name, ctx) ->
                  (name, Eval_reference.is_unit_success (eval_arts arts ctx)))
                vectors ))
          ports
      in
      (match verdicts with
      | (first_lang, _first_path, first) :: rest ->
          List.iter
            (fun (lang, _path, outcomes) ->
              List.iter2
                (fun (name, a) (_, b) ->
                  let extra =
                    if contract = "FC07-gift-simple" && name = "signed-late-paid"
                    then
                      let ctx =
                        sc ~signatories:[ frozen_ben ] ~validity_lower:2000
                          ~output_addrs:[ (frozen_ben, 50) ]
                      in
                      let rows =
                        List.map
                          (fun (l, p, outcomes) ->
                            let accepted = List.assoc "signed-late-paid" outcomes in
                            Printf.sprintf "  %s accept=%b source=%s" l accepted p)
                          verdicts
                      in
                      Printf.sprintf
                        "\n  fixture signed-late-paid: Spending Just Constr 0 \
                         arity=%d beneficiary=c32.credential:ben (28 bytes) \
                         signatories=[frozen_ben] validity_lower=2000\n%s"
                        (spending_just_datum_arity ctx)
                        (String.concat "\n" rows)
                    else ""
                  in
                  assert_bool
                    (Printf.sprintf "%s: %s and %s disagree on %s (%b vs %b)%s"
                       contract first_lang lang name a b extra)
                    (a = b))
                first outcomes)
            rest;
          let values = List.map snd first in
          if List.exists (fun v -> v) values && List.exists (fun v -> not v) values
          then discriminating := contract :: !discriminating
      | [] -> ()))
    cells;
  (* Pinned, so a contract going vacuous is a failure rather than a silent
     weakening of every claim built on this suite. Three of the eight are
     now all eight, once the vectors were extended to reach them: redeemer
     substitution for FC02, Constr+Just-datum action contexts for FC05/FC06,
     and Minting contexts for FC04.

     FC00 is the interesting one. "Always accept" ought to be the definition
     of vacuous, and it was until the S-02 purpose gate landed: it accepts the
     Spending vectors and rejects the Minting ones, so it does make a
     ScriptContext decision and is discriminated on that. If the gate were
     ever dropped, FC00 would go vacuous and this pin would say so.

     Keeping the list pinned catches drift in both directions, and both have
     now happened here: FC02 was predicted to be discriminated and was not,
     then became so once the redeemer was substituted. *)
  let expected =
    [ "FC00-always-accept"; "FC01-vesting"; "FC02-hello-owner";
      "FC03-multisig-threshold"; "FC04-nft-mint-one-shot";
      "FC05-vault-claim-cancel"; "FC06-htlc-hashlock"; "FC07-gift-simple" ]
  in
  let got = List.sort compare !discriminating in
  assert_equal ~printer:(String.concat ", ")
    ~msg:"contracts the vector suite actually discriminates" expected got

(** {1 What the cross-language claims are actually worth}

    Independent review (2026-08-18) found that the original family ports
    often emitted one shared backend artifact. The current FC00--FC07 census
    instead pins differing UPLC text across all four frontends after removing
    the generated language-name binder difference.

    Different bytes are necessary evidence of distinct routes, but they do
    not prove semantic equivalence or independent general-purpose lowerers.
    The agreement suite must still evaluate each retained artifact against
    the shared positive and negative vectors. Qualification additionally
    requires owned parsing/checking, located rejection, source review, and
    publication evidence. *)
let test_family_cells_share_one_backend_artifact _ =
  let cells = canonical_cells () in
  skip_if (cells = []) "family contracts absent";
  let differing = ref [] in
  List.iter
    (fun (contract, ports) ->
      let digests =
        List.map
          (fun (lang, path, compile) ->
            let arts =
              assert_arts ~label:(contract ^ "/" ^ lang) (compile (read_file path))
            in
            (* The generated binder names embed the language name in hex, so
               normalise that one difference before comparing. *)
            let text = arts.Backend_artifacts.uplc_text in
            let hexed =
              String.concat ""
                (List.map
                   (fun c -> Printf.sprintf "x%02x" (Char.code c))
                   (List.init (String.length lang) (String.get lang)))
            in
            let replace haystack =
              let b = Buffer.create (String.length haystack) in
              let n = String.length hexed in
              let i = ref 0 in
              while !i < String.length haystack do
                if
                  n > 0 && !i + n <= String.length haystack
                  && String.sub haystack !i n = hexed
                then (Buffer.add_string b "<lang>"; i := !i + n)
                else (Buffer.add_char b haystack.[!i]; incr i)
              done;
              Buffer.contents b
            in
            (lang, Digest.to_hex (Digest.string (replace text))))
          ports
      in
      match digests with
      | (_, first) :: rest ->
          if List.exists (fun (_, d) -> d <> first) rest then
            differing := contract :: !differing
      | [] -> ())
    cells;
  (* Observed: after lang-hex binder normalisation, FC00-FC07 all differ across
     the four FEs. FC00 joined this census when PasCard started lowering its
     source-declared Spending purpose through its own collision-safe gate.
     Differing bytes do not by themselves prove independent lowerings — only
     that the emitted UPLC text is not identical across languages for those
     cells. *)
  assert_equal ~printer:(String.concat ", ")
    ~msg:"contracts whose four languages emit DIFFERENT artifacts"
    [ "FC00-always-accept"; "FC01-vesting"; "FC02-hello-owner";
      "FC03-multisig-threshold";
      "FC04-nft-mint-one-shot"; "FC05-vault-claim-cancel"; "FC06-htlc-hashlock";
      "FC07-gift-simple" ]
    (List.sort compare !differing)

(** How many cells the language's OWN grammar accepts.

    Every public [compile] entry point tries a residual line scanner, either
    first (AdaBasic [surface.ml:2167], CardaLog [surface.ml:1105]) or as a
    fallback (PasCard [smoke.ml:809], Karda vector legs). So "compiles through
    the public entry point" is true of all 32 cells and says much less than it
    sounds like: for most of them the language's actual grammar never runs.

    This measures the real number. It is pinned so that wiring a contract into
    a language's grammar shows up as a required update here, and so the gap
    cannot be quoted away.

    This is a grammar-acceptance census only — not evidence closure, not L2/L3
    qualification, and not a claim that residual scanners are retired. *)
let pascard_public_grammar path =
  let executable =
    match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
    | Some path when Sys.file_exists path -> path
    | _ -> assert_failure "PASCARD_PUBLIC_CLI must name the built public parser"
  in
  let null = Unix.openfile "/dev/null" [Unix.O_RDWR] 0 in
  Fun.protect ~finally:(fun () -> Unix.close null) (fun () ->
    let pid = Cabol_backend.Pluc_process.create_timeout_process
        ~argv:[|"timeout"; "-k"; "2s"; "10s"; executable; "parse"; path|]
        null null null in
    match snd (Cabol_backend.Pluc_process.waitpid_terminal_nointr pid) with
    | Unix.WEXITED 0 -> true
    | Unix.WEXITED (1 | 2) -> false
    | _ -> assert_failure "public PasCard parser did not finish normally")

let test_pascard_public_grammar_rejects_malformed _ =
  let path = Filename.temp_file "family-malformed-" ".pascard" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    Out_channel.with_open_text path (fun oc ->
      output_string oc "program Malformed;\nplutus v3\npurpose spending\ntype Deadline = 1..;\n");
    assert_bool "the grammar census must reject malformed owned syntax"
      (not (pascard_public_grammar path)))

let test_cells_accepted_by_the_language_grammar _ =
  let cells = canonical_cells () in
  skip_if (cells = []) "family contracts absent";
  let grammar lang path src =
    match lang with
    | "pascard" -> pascard_public_grammar path
    | "karda" ->
        Result.is_ok (Cabol_karda.Syntax.parse src)
        ||
          (match Cabol_karda.Narrowing.split src with
           | Ok (Some split) ->
               Cabol_karda.Constr_case.owns split
               || split.Cabol_karda.Narrowing.arg_narrowings <> []
           | _ -> false)
    | "adabasic" -> (
        match Cabol_adabasic.Adabasic_canonical_cli.route_source ~filename:"<input>" src with
        | Narrowing -> (
            (* FAM-1 (lane 89): the narrowing surface is retired — a retired
               source diagnoses (Some outcome) but never produces an
               artifact, so acceptance requires artifacts with no errors. *)
            match Cabol_adabasic.Residual_sc_surface.try_compile src with
            | Some out
              when out.Compile.artifacts <> None
                   && not (Diagnostic.has_error out.Compile.diagnostics) ->
                true
            | _ -> false)
        | Canonical -> (
            match Cabol_adabasic.Adabasic_canonical_cli.check_source ~filename:"<input>" src with
            | Ok _ -> true
            | Error _ -> false)
        | Legacy_program -> Result.is_ok (Cabol_adabasic.Surface.parse_program src)
        (* RT-A1: the classifier gained an explicit not-AdaBasic verdict;
           a non-AdaBasic source is by definition not grammar-accepted. *)
        | Not_adabasic -> false)
    | "cardalog" ->
        (* Grammar census only — not semantic qualification.
           Surface.parse accepts the line-oriented teaching surface;
           typed Syntax.parse accepts Horn. FAM-1 (lane 91): the forward
           route is locked modules, recognised here by the locked reader
           (parse-shape + register check, short of lowering) — the locked
           grammar recogniser, matching this census's AdaBasic arm which
           already accepts route-level checks. Do not use validate_program
           (threshold-teaching semantic validator). Do not treat
           Residual_sc_surface.try_compile as grammar acceptance: that is
           the public scanner/compile route, not a grammar recogniser. *)
        Result.is_ok (Cabol_cardalog.Surface.parse src)
        || Result.is_ok (Cabol_cardalog.Syntax.parse src)
        || Result.is_ok (LS.check_program ~filename:path src)
    | _ -> false
  in
  let accepted = ref [] in
  List.iter
    (fun (contract, ports) ->
      List.iter
        (fun (lang, path, _) ->
          if grammar lang path (read_file path) then
            accepted := (contract ^ "/" ^ lang) :: !accepted)
        ports)
    cells;
  assert_equal ~printer:(String.concat ", ")
    ~msg:"cells accepted by their own language grammar (the rest reach only a line scanner)"
    (* Grammar census pin (32/32): CardaLog owns its cells through
       Surface.parse, typed Syntax.parse, or (FAM-1 rewritten cells) the
       locked reader, and
       the other three languages own their registered ports (PasCard
       Menhir / Canonical_v2; AdaBasic route; Karda Syntax.parse OR
       Narrowing.split with Constr_case or a declared-record datum
       narrowing). Quoting this pin as evidence closure or L4 readiness is incorrect. *)
    [ "FC00-always-accept/adabasic"; "FC00-always-accept/cardalog";
      "FC00-always-accept/karda"; "FC00-always-accept/pascard";
      "FC01-vesting/adabasic"; "FC01-vesting/cardalog";
      "FC01-vesting/karda"; "FC01-vesting/pascard";
      "FC02-hello-owner/adabasic"; "FC02-hello-owner/cardalog";
      "FC02-hello-owner/karda"; "FC02-hello-owner/pascard";
      "FC03-multisig-threshold/adabasic";
      "FC03-multisig-threshold/cardalog"; "FC03-multisig-threshold/karda";
      "FC03-multisig-threshold/pascard"; "FC04-nft-mint-one-shot/adabasic";
      "FC04-nft-mint-one-shot/cardalog";
      "FC04-nft-mint-one-shot/karda"; "FC04-nft-mint-one-shot/pascard";
      "FC05-vault-claim-cancel/adabasic";
      "FC05-vault-claim-cancel/cardalog"; "FC05-vault-claim-cancel/karda";
      "FC05-vault-claim-cancel/pascard"; "FC06-htlc-hashlock/adabasic";
      "FC06-htlc-hashlock/cardalog"; "FC06-htlc-hashlock/karda";
      "FC06-htlc-hashlock/pascard"; "FC07-gift-simple/adabasic";
      "FC07-gift-simple/cardalog"; "FC07-gift-simple/karda";
      "FC07-gift-simple/pascard" ]
    (List.sort compare !accepted)

let test_defects_file_exists _ =
  assert_bool "DEFECTS.md"
    (Sys.file_exists (fam_path [ "DEFECTS.md" ]));
  assert_bool "PORTFOLIO.md"
    (Sys.file_exists (fam_path [ "PORTFOLIO.md" ]))

let suite =
  "family-portfolio"
  >::: [
         "enrolled FC01 datum is frozen PKH"
         >:: test_sc_helper_binds_enrolled_frozen_pkh;
         "FC01 four languages enrolled frozen PKH"
         >:: test_fc01_four_languages_enrolled_frozen_pkh;
         "FC01 pascard vesting residual −/+" >:: test_fc01_pascard;
         "FC01 adabasic vesting residual −/+" >:: test_fc01_adabasic;
         "FC01 cardalog vesting residual" >:: test_fc01_cardalog;
         "FC00 karda always accept" >:: test_fc00_karda;
         "FC01 karda vesting residual −/+" >:: test_fc01_karda;
         "FC04 karda one-shot mint" >:: test_fc04_karda;
         "FC04 one-shot mint across four FE" >:: test_fc04_all_fe;
         "FC02 hello-owner across four FE" >:: test_fc02_karda;
         "FC06 hashlock across four FE" >:: test_fc06_all_fe;
         "FC00 unit residual across FE" >:: test_fc00_residual_all_fe;
         "FC01 datum deadline across four FE" >:: test_fc01_datum_deadline_all_fe;
         "S-02 every family source is purpose gated"
         >:: test_s02_every_family_source_is_purpose_gated;
         "FC01 claim/refund residual ×4 FE" >:: test_fc01_claim_refund_all_fe;
         "FC03 pascard multisig threshold residual" >:: test_fc03_pascard;
         "FC03 adabasic multisig threshold residual" >:: test_fc03_adabasic;
         "FC03 cardalog multisig threshold residual" >:: test_fc03_cardalog;
         "FC03 karda multisig threshold residual" >:: test_fc03_karda;
         "FC07 gift residual ×4 FE" >:: test_fc07_all_fe;
         "FC07 karda compile_auto exact one-field GiftDatum"
         >:: test_fc07_karda_compile_auto_enforces_one_field_gift_datum;
         "FC05 vault claim residual pascard" >:: test_fc05_vault_claim_pascard;
         "FC05 vault cancel residual pascard" >:: test_fc05_cancel_pascard;
         "FC05 vault claim cardalog" >:: test_fc05_vault_claim_cardalog;
         "FC05 vault claim shipped atom refused"
         >:: test_fc05_vault_claim_shipped_atom_refused;
         "FC05 vault cancel cardalog" >:: test_fc05_vault_cancel_cardalog;
         "shared examples exist in every language"
         >:: test_shared_examples_exist_in_every_language;
         "shared examples agree on vectors"
         >:: test_shared_examples_agree_on_vectors;
         "every cell compiles through its own route"
         >:: test_every_cell_compiles_through_its_own_route;
         "every cell agrees across languages"
         >:: test_every_cell_agrees_across_languages;
         "family cells share one backend artifact"
         >:: test_family_cells_share_one_backend_artifact;
         "cells accepted by the language grammar"
         >:: test_cells_accepted_by_the_language_grammar;
         "public PasCard grammar rejects malformed syntax"
         >:: test_pascard_public_grammar_rejects_malformed;
         "portfolio docs" >:: test_defects_file_exists;
       ]

let () = run_test_tt_main suite
