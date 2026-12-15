(** Wave 2 Part B — differential parity of the in-tree reference
    evaluator ([Eval_reference]) against pinned [pluc] for every
    cryptographic / bitwise builtin wired through established
    libraries: RIPEMD-160 (digestif), all 17 BLS12-381 builtins
    (bls12-381/blst), [verifyEcdsaSecp256k1Signature] and
    [verifySchnorrSecp256k1Signature] (libsecp256k1 0.6.0 via thin
    stubs), [verifyEd25519Signature] (HACL-star), plus the PV11
    bitwise/modular edges.

    Each case is one UPLC term built twice — as [Uplc_ast] for the
    reference evaluator and as text for [pluc] — and the normalized
    outcomes must agree exactly: same Bool/ByteString/Integer value,
    or both failure ([pluc] evaluation error ↔ evaluator [Failure]).
    [Unsupported] from the reference evaluator is always a test
    failure here: these builtins must reduce. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module Pluc = Cabol_backend.Pluc_process

(* ------------------------------------------------------------------ *)
(* Case DSL: one expression, two renderings                            *)

type expr =
  | Int of Z.t
  | BoolE of bool
  | BytesE of string (* hex *)
  | ListInt of Z.t list
  | App of U.default_fun * expr list

let hex_bytes hex =
  let n = String.length hex in
  assert_bool "hex literal must be even-length" (n mod 2 = 0);
  Bytes.init (n / 2) (fun i ->
      let v c =
        if c >= '0' && c <= '9' then Char.code c - Char.code '0'
        else if c >= 'a' && c <= 'f' then 10 + Char.code c - Char.code 'a'
        else if c >= 'A' && c <= 'F' then 10 + Char.code c - Char.code 'A'
        else assert_failure ("bad hex digit: " ^ Char.escaped c)
      in
      Char.chr ((v hex.[2 * i] * 16) + v hex.[(2 * i) + 1]))

let bytes_hex bs =
  let buf = Buffer.create (Bytes.length bs * 2) in
  Bytes.iter
    (fun c ->
      Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bs;
  Buffer.contents buf

let rec to_term = function
  | Int z -> U.Constant (U.Integer z)
  | BoolE b -> U.Constant (U.Bool b)
  | BytesE hex -> U.Constant (U.ByteString (hex_bytes hex))
  | ListInt items ->
      U.Constant
        (U.List (U.TyInteger, List.map (fun z -> U.Integer z) items))
  | App (f, args) ->
      List.fold_left
        (fun t a -> U.Apply (t, to_term a))
        (U.Builtin f) args

let rec to_text = function
  | Int z -> Printf.sprintf "(con integer %s)" (Z.to_string z)
  | BoolE b -> Printf.sprintf "(con bool %s)" (if b then "True" else "False")
  | BytesE hex -> Printf.sprintf "(con bytestring #%s)" hex
  | ListInt items ->
      "(con (list integer) ["
      ^ String.concat " " (List.map Z.to_string items)
      ^ "])"
  | App (f, args) ->
      List.fold_left
        (fun t a -> "[" ^ t ^ " " ^ to_text a ^ "]")
        ("(builtin " ^ U.string_of_builtin f ^ ")")
        args

let app1 f a = App (f, [ a ])
let app2 f a b = App (f, [ a; b ])
let app3 f a b c = App (f, [ a; b; c ])
let bs hex = BytesE hex
let i n = Int (Z.of_int n)
let big_int s = Int (Z.of_string s)

(* ------------------------------------------------------------------ *)
(* Outcome normalization                                               *)

type outcome =
  | OBool of bool
  | OBytes of string
  | OInt of Z.t
  | OFailure

let outcome_string = function
  | OBool b -> "bool " ^ string_of_bool b
  | OBytes h -> "bytes #" ^ h
  | OInt z -> "int " ^ Z.to_string z
  | OFailure -> "failure"

let eval_outcome label expr =
  let program = U.mk_program ~version:(1, 1, 0) (to_term expr) in
  match E.run program with
  | E.Success (E.VConst (U.Bool b)) -> OBool b
  | E.Success (E.VConst (U.ByteString bs)) -> OBytes (bytes_hex bs)
  | E.Success (E.VConst (U.Integer z)) -> OInt z
  | E.Success v ->
      assert_failure
        (Printf.sprintf "%s: unexpected success value %s" label (E.string_of_outcome (E.Success v)))
  | E.Failure _ -> OFailure
  | E.Unsupported msg ->
      assert_failure
        (Printf.sprintf "%s: eval_reference Unsupported (must reduce): %s"
           label msg)

let includes hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let find_sub hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then None
    else if String.sub hay i n = needle then Some i
    else go (i + 1)
  in
  go 0

let pluc_outcome label text =
  assert_bool
    (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let result =
    Pluc.with_temp_files ~prefix:"v04_eval_crypto_" (fun input _output ->
        match Pluc.try_write_text input text with
        | Error message -> Error message
        | Ok () ->
            let argv = [| "pluc"; input |] in
            (match
               Pluc.run_contained ~program:"pluc" ~argv
                 ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                 ~stdin:Pluc.Dev_null_stdin ~wall_seconds:60.0
                 ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                 ~output_bytes:Pluc.max_output_bytes
             with
             | Error failure ->
                 Error (Pluc.contained_failure_message failure)
             | Ok result -> Ok result))
  in
  match result with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result ->
      let out =
        Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr
      in
      if result.Pluc.status <> Pluc.Exited 0 then
        if includes out "Evaluation error" then OFailure
        else
          assert_failure
            (Printf.sprintf "%s: pluc failed non-evaluation: %s" label
               (String.escaped out))
      else if includes out "(con bool True)" then OBool true
      else if includes out "(con bool False)" then OBool false
      else (
        match find_sub out "(con bytestring #" with
        | Some start ->
            let hex_start = start + String.length "(con bytestring #" in
            let rec go j =
              if j >= String.length out || out.[j] = ')' then j
              else go (j + 1)
            in
            OBytes
              (String.sub out hex_start (go hex_start - hex_start))
        | None -> (
            match find_sub out "(con integer " with
            | Some start ->
                let num_start = start + String.length "(con integer " in
                let rec go j =
                  if j >= String.length out || out.[j] = ')' then j
                  else go (j + 1)
                in
                OInt
                  (Z.of_string
                     (String.sub out num_start (go num_start - num_start)))
            | None ->
                assert_failure
                  (Printf.sprintf "%s: unparseable pluc output: %s" label
                     (String.escaped out))))

let check_case label expr =
  let expected = pluc_outcome label ("(program 1.1.0 " ^ to_text expr ^ ")") in
  let got = eval_outcome label expr in
  let equal =
    match (expected, got) with
    | OBool a, OBool b -> a = b
    | OBytes a, OBytes b -> String.equal a b
    | OInt a, OInt b -> Z.equal a b
    | OFailure, OFailure -> true
    | _ -> false
  in
  assert_bool
    (Printf.sprintf "%s: pluc=%s eval_reference=%s" label
       (outcome_string expected) (outcome_string got))
    equal

let check_pair label term text =
  let expected = pluc_outcome label ("(program 1.1.0 " ^ text ^ ")") in
  let got =
    let program = U.mk_program ~version:(1, 1, 0) term in
    match E.run program with
    | E.Success (E.VConst (U.Bool b)) -> OBool b
    | E.Success (E.VConst (U.ByteString bs)) -> OBytes (bytes_hex bs)
    | E.Success (E.VConst (U.Integer z)) -> OInt z
    | E.Success v ->
        assert_failure
          (Printf.sprintf "%s: unexpected success %s" label (E.string_of_outcome (E.Success v)))
    | E.Failure _ -> OFailure
    | E.Unsupported msg ->
        assert_failure
          (Printf.sprintf "%s: eval_reference Unsupported: %s" label msg)
  in
  let equal =
    match (expected, got) with
    | OBool a, OBool b -> a = b
    | OBytes a, OBytes b -> String.equal a b
    | OInt a, OInt b -> Z.equal a b
    | OFailure, OFailure -> true
    | _ -> false
  in
  assert_bool
    (Printf.sprintf "%s: pluc=%s eval_reference=%s" label
       (outcome_string expected) (outcome_string got))
    equal

(* ------------------------------------------------------------------ *)
(* Hashes + RIPEMD-160                                                 *)

let test_hashes _ =
  List.iter
    (fun (label, expr) -> check_case label expr)
    [ ("sha2_256 abc", app1 U.Sha2_256 (bs "616263"));
      ("sha3_256 abc", app1 U.Sha3_256 (bs "616263"));
      ("keccak_256 abc", app1 U.Keccak_256 (bs "616263"));
      ("blake2b_256 abc", app1 U.Blake2b_256 (bs "616263"));
      ("blake2b_224 abc", app1 U.Blake2b_224 (bs "616263"));
      ("ripemd160 empty", app1 U.Ripemd_160 (bs ""));
      ("ripemd160 abc", app1 U.Ripemd_160 (bs "616263"));
      ( "ripemd160 long",
        app1 U.Ripemd_160
          (bs
             "6162636465666768696a6b6c6d6e6f707172737475767778797a3132333435\
              3637383940") );
      ("ripemd160 nul", app1 U.Ripemd_160 (bs "00ff")) ]

(* ------------------------------------------------------------------ *)
(* Ed25519 (pk 32B, sig 64B; RFC8032 strictness probed against pluc)   *)

let ed_pk = "03a107bff3ce10be1d70dd18e74bc09967e4d6309ba50d5f1ddc8664125531b8"
let ed_msg = "68656c6c6f206361626f6c"
let ed_sig =
  "0cd85ddee1afe83c9e4599f21b7a060a3cdd2892edaef01cbe24241e6f4213c58ed8521bf\
   59593ec903d4e2e9e6179c4e8726a57abf437416b4faadd86811d08"
(* Same honest signature with R replaced by R + (0,-1) (order-2 torsion):
   satisfies the cofactored equation, fails the cofactorless one. *)
let ed_sig_r_torsion =
  "e127a2211e5017c361ba660de485f9f5c322d76d12510fe341dbdbe190bdec3a8ed8521bf\
   59593ec903d4e2e9e6179c4e8726a57abf437416b4faadd86811d08"

let ed pk msg sig_ =
  app3 U.VerifyEd25519Signature (bs pk) (bs msg) (bs sig_)

let z_of_bytes_le_for_test hex =
  let bs = hex_bytes hex in
  let acc = ref Z.zero in
  for idx = Bytes.length bs - 1 downto 0 do
    acc := Z.add (Z.shift_left !acc 8) (Z.of_int (Char.code (Bytes.get bs idx)))
  done;
  !acc

let le_hex z =
  let out = Bytes.make 32 '\000' in
  let v = ref z in
  for idx = 0 to 31 do
    Bytes.set out idx
      (Char.chr (Z.to_int (Z.logand !v (Z.of_int 0xff))));
    v := Z.shift_right !v 8
  done;
  bytes_hex out

let test_ed25519 _ =
  let l =
    Z.add (Z.shift_left Z.one 252)
      (Z.of_string "27742317777372353535851937790883648493")
  in
  let s_val = z_of_bytes_le_for_test (String.sub ed_sig 64 64) in
  let sig_s_plus_l = String.sub ed_sig 0 64 ^ le_hex (Z.add s_val l) in
  let sig_s_eq_l = String.sub ed_sig 0 64 ^ le_hex l in
  List.iter
    (fun (label, expr) -> check_case label expr)
    [ ("ed25519 valid", ed ed_pk ed_msg ed_sig);
      ("ed25519 wrong msg", ed ed_pk "00" ed_sig);
      ("ed25519 wrong pk (zero)", ed (String.make 64 '0') ed_msg ed_sig);
      ("ed25519 short pk 31", ed (String.sub ed_pk 0 62) ed_msg ed_sig);
      ("ed25519 long pk 33", ed (ed_pk ^ "aa") ed_msg ed_sig);
      ("ed25519 short sig 63", ed ed_pk ed_msg (String.sub ed_sig 0 126));
      ("ed25519 long sig 65", ed ed_pk ed_msg (ed_sig ^ "aa"));
      ("ed25519 small-order pk identity",
        ed ("01" ^ String.make 62 '0') ed_msg ed_sig);
      ( "ed25519 R identity S=1",
        ed ed_pk ed_msg ("01" ^ String.make 62 '0' ^ "01" ^ String.make 62 '0') );
      ("ed25519 R+S zero", ed ed_pk ed_msg (String.make 128 '0'));
      ("ed25519 S+L malleable", ed ed_pk ed_msg sig_s_plus_l);
      ("ed25519 S=L", ed ed_pk ed_msg sig_s_eq_l);
      ("ed25519 R+torsion forgery", ed ed_pk ed_msg ed_sig_r_torsion);
      ("ed25519 pk all-ff", ed (String.make 64 'f') ed_msg ed_sig);
      ( "ed25519 R all-ff",
        ed ed_pk ed_msg (String.make 64 'f' ^ String.sub ed_sig 64 64) ) ]

(* ------------------------------------------------------------------ *)
(* secp256k1 ECDSA (CIP-0049: 33B compressed pk, 32B digest msg,       *)
(* 64B compact r||s; probed against pluc)                              *)

let secp_pk =
  "03b2b9ae7d540d29a4551e439a5449d6a74044795316257e58b527db7fa552fde3"
let secp_msg32 =
  "76b0db8be40611fb3a41fd6e196d54f1d60510d7048a46bff9d70dea1a1502cd"
let ecdsa_sig_low =
  "ce16a2e63935d1d5edfa99660d023a266ff4995821a80ea0d41200c11ff67b6454a38bf\
   8329515b9129e9f4be57533403b8d939938992717bde862068031ae1f"
let ecdsa_sig_high =
  "ce16a2e63935d1d5edfa99660d023a266ff4995821a80ea0d41200c11ff67b64ab5c740\
   7cd6aea46ed6160b41a8accbe7f21494d76af792401e9fc8650049322"

let ecdsa pk msg sig_ =
  app3 U.VerifyEcdsaSecp256k1Signature (bs pk) (bs msg) (bs sig_)

let test_ecdsa _ =
  let n_hex =
    let n =
      Z.of_string
        "115792089237316195423570985008687907852837564279074904382605163141518161494337"
    in
    let out = Bytes.make 32 '\000' in
    let v = ref n in
    for idx = 31 downto 0 do
      Bytes.set out idx (Char.chr (Z.to_int (Z.logand !v (Z.of_int 0xff))));
      v := Z.shift_right !v 8
    done;
    bytes_hex out
  in
  List.iter
    (fun (label, expr) -> check_case label expr)
    [ ("ecdsa valid", ecdsa secp_pk secp_msg32 ecdsa_sig_low);
      ("ecdsa high-S", ecdsa secp_pk secp_msg32 ecdsa_sig_high);
      ("ecdsa wrong msg", ecdsa secp_pk (String.make 64 '0') ecdsa_sig_low);
      ("ecdsa msg 31B", ecdsa secp_pk (String.sub secp_msg32 0 62) ecdsa_sig_low);
      ("ecdsa msg 33B", ecdsa secp_pk (secp_msg32 ^ "aa") ecdsa_sig_low);
      ("ecdsa sig 63B", ecdsa secp_pk secp_msg32 (String.sub ecdsa_sig_low 0 126));
      ("ecdsa sig 65B", ecdsa secp_pk secp_msg32 (ecdsa_sig_low ^ "aa"));
      ("ecdsa pk 32B", ecdsa (String.sub secp_pk 2 64) secp_msg32 ecdsa_sig_low);
      ( "ecdsa pk 04-prefix 33B",
        ecdsa ("04" ^ String.sub secp_pk 2 64) secp_msg32 ecdsa_sig_low );
      ( "ecdsa pk not on curve",
        ecdsa ("02" ^ String.make 64 'f') secp_msg32 ecdsa_sig_low );
      ( "ecdsa pk infinity-shaped",
        ecdsa ("00" ^ String.make 64 '0') secp_msg32 ecdsa_sig_low );
      ( "ecdsa r=0",
        ecdsa secp_pk secp_msg32 (String.make 64 '0' ^ String.sub ecdsa_sig_low 64 64) );
      ( "ecdsa s=0",
        ecdsa secp_pk secp_msg32 (String.sub ecdsa_sig_low 0 64 ^ String.make 64 '0') );
      ( "ecdsa r=2^256-1",
        ecdsa secp_pk secp_msg32 (String.make 64 'f' ^ String.sub ecdsa_sig_low 64 64) );
      ( "ecdsa s=2^256-1",
        ecdsa secp_pk secp_msg32 (String.sub ecdsa_sig_low 0 64 ^ String.make 64 'f') );
      ( "ecdsa r=n",
        ecdsa secp_pk secp_msg32 (n_hex ^ String.sub ecdsa_sig_low 64 64) );
      ( "ecdsa s=n",
        ecdsa secp_pk secp_msg32 (String.sub ecdsa_sig_low 0 64 ^ n_hex) ) ]

(* ------------------------------------------------------------------ *)
(* secp256k1 Schnorr BIP-340 (32B x-only pk, arbitrary msg, 64B sig)   *)

let schnorr_pk =
  "b2b9ae7d540d29a4551e439a5449d6a74044795316257e58b527db7fa552fde3"
let schnorr_sig =
  "259d88f038784446a5e9617a9342974abc695c88a4d38b06e5092fc5b2c86c5247b3b9b\
   7df410161fcfba3f129b4d6813d0d5ee901cb66047a161031106a73e6"
let schnorr_arb_msg = "6172626974726172792d6c656e677468206d657373616765"
let schnorr_arb_sig =
  "eb00d095fb7ae53c9565ded7eeac14f4068d3d30e6373febc6f735d4c654c67b419f2fb\
   847341b71cfef43ed7b17e65e6a2ab1292f84ee25d1c99d2c297ace4d"

let schnorr pk msg sig_ =
  app3 U.VerifySchnorrSecp256k1Signature (bs pk) (bs msg) (bs sig_)

let test_schnorr _ =
  List.iter
    (fun (label, expr) -> check_case label expr)
    [ ("schnorr valid 32B msg", schnorr schnorr_pk secp_msg32 schnorr_sig);
      ("schnorr valid arb msg", schnorr schnorr_pk schnorr_arb_msg schnorr_arb_sig);
      ("schnorr wrong msg", schnorr schnorr_pk (String.make 64 '0') schnorr_sig);
      ("schnorr empty msg wrong sig", schnorr schnorr_pk "" schnorr_sig);
      ("schnorr pk 31B", schnorr (String.sub schnorr_pk 0 62) secp_msg32 schnorr_sig);
      ("schnorr pk 33B", schnorr ("02" ^ schnorr_pk) secp_msg32 schnorr_sig);
      ("schnorr sig 63B", schnorr schnorr_pk secp_msg32 (String.sub schnorr_sig 0 126));
      ("schnorr sig 65B", schnorr schnorr_pk secp_msg32 (schnorr_sig ^ "aa"));
      ("schnorr pk x=2^256-1", schnorr (String.make 64 'f') secp_msg32 schnorr_sig);
      ("schnorr pk x=0", schnorr (String.make 64 '0') secp_msg32 schnorr_sig);
      ( "schnorr Rx=2^256-1",
        schnorr schnorr_pk secp_msg32 (String.make 64 'f' ^ String.sub schnorr_sig 64 64) );
      ( "schnorr s=2^256-1",
        schnorr schnorr_pk secp_msg32 (String.sub schnorr_sig 0 64 ^ String.make 64 'f') );
      ( "schnorr s=0",
        schnorr schnorr_pk secp_msg32 (String.sub schnorr_sig 0 64 ^ String.make 64 '0') );
      ( "schnorr Rx=0",
        schnorr schnorr_pk secp_msg32 (String.make 64 '0' ^ String.sub schnorr_sig 64 64) ) ]

(* ------------------------------------------------------------------ *)
(* BLS12-381 G1/G2 + pairing (argument orders and failure semantics    *)
(* probed against pluc; hashToGroup is (msg, dst), DST <= 255 bytes)   *)

let g1_gen =
  "97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb"
let g1_neg_gen =
  "b7f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb"
let g1_inf = "c0" ^ String.make 94 '0'
let g2_inf = "c0" ^ String.make 190 '0'
let bls_r =
  "52435875175126190479447740508185965837690552500527637822603658699938581184513"
let bls_msg = "6d657373616765" (* "message" *)
let bls_dst = "44455354" (* "DEST" *)

let g1_of hex = app1 U.Bls12_381_G1_uncompress (bs hex)
let g1_gen_e = g1_of g1_gen
let g2_hash_e =
  app2 U.Bls12_381_G2_hashToGroup (bs bls_msg) (bs bls_dst)
let g2_hash_rev_e =
  app2 U.Bls12_381_G2_hashToGroup (bs bls_dst) (bs bls_msg)
let g2_of_c = app1 U.Bls12_381_G2_compress g2_hash_e

let test_bls_g1 _ =
  let cases =
    [ ("g1 compress(uncompress(gen))",
       app1 U.Bls12_381_G1_compress g1_gen_e);
      ("g1 neg(neg(gen)) compress",
       app1 U.Bls12_381_G1_compress
         (app1 U.Bls12_381_G1_neg (app1 U.Bls12_381_G1_neg g1_gen_e)));
      ("g1 neg(gen) compress",
       app1 U.Bls12_381_G1_compress (app1 U.Bls12_381_G1_neg g1_gen_e));
      ("g1 add(gen, inf) compress",
       app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_add g1_gen_e (g1_of g1_inf)));
      ("g1 add(gen, neg) compress = inf",
       app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_add g1_gen_e (g1_of g1_neg_gen)));
      ("g1 equal(gen, gen)",
       app2 U.Bls12_381_G1_equal g1_gen_e g1_gen_e);
      ("g1 equal(gen, neg)",
       app2 U.Bls12_381_G1_equal g1_gen_e (g1_of g1_neg_gen));
      ("g1 hashToGroup(msg,dst) compress",
       app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_hashToGroup (bs bls_msg) (bs bls_dst)));
      ("g1 hashToGroup(dst,msg) compress",
       app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_hashToGroup (bs bls_dst) (bs bls_msg)));
      ("g1 hashToGroup empty dst",
       app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_hashToGroup (bs bls_msg) (bs "")));
      ("g1 hashToGroup empty msg",
       app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_hashToGroup (bs "") (bs bls_dst)));
      ("g1 hashToGroup dst 255",
       app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_hashToGroup (bs "6d")
            (bs (String.make (255 * 2) 'a'))));
      ("g1 hashToGroup dst 256 fails",
       app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_hashToGroup (bs "6d")
            (bs (String.make (256 * 2) 'a'))));
      ("g1 hashToGroup msg 300B ok",
       app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_hashToGroup (bs (String.make (300 * 2) 'a'))
            (bs bls_dst)));
      ("g1 uncompress short fails",
       app1 U.Bls12_381_G1_compress (g1_of "97f1d3a7"));
      ("g1 uncompress 49B fails",
       app1 U.Bls12_381_G1_compress (g1_of (g1_gen ^ "aa")));
      ("g1 uncompress zeros48 fails",
       app1 U.Bls12_381_G1_compress (g1_of (String.make 96 '0')));
      ("g1 uncompress inf compress",
       app1 U.Bls12_381_G1_compress (g1_of g1_inf));
      ("g1 uncompress e0 flags fails",
       app1 U.Bls12_381_G1_compress (g1_of ("e0" ^ String.make 94 '0')));
      ("g1 uncompress 60 flags fails",
       app1 U.Bls12_381_G1_compress (g1_of ("60" ^ String.make 94 '0')));
      ("g1 uncompress x=0 not subgroup fails",
       app1 U.Bls12_381_G1_compress (g1_of ("80" ^ String.make 94 '0')));
      ("g1 uncompress x=all-ones fails",
       app1 U.Bls12_381_G1_compress (g1_of (String.make 96 'f')));
      ("g1 uncompress neg-gen compress",
       app1 U.Bls12_381_G1_compress (g1_of g1_neg_gen)) ]
  in
  let scalar_cases =
    List.map
      (fun (label, n) ->
        ( "g1 scalarMul " ^ label ^ " compress",
          app1 U.Bls12_381_G1_compress
            (app2 U.Bls12_381_G1_scalarMul (big_int n) g1_gen_e) ))
      [ ("0", "0"); ("1", "1"); ("2", "2"); ("-1", "-1"); ("r", bls_r);
        ("r+1", Z.add (Z.of_string bls_r) Z.one |> Z.to_string);
        ( "3r+5",
          Z.add (Z.mul (Z.of_string bls_r) (Z.of_int 3)) (Z.of_int 5)
          |> Z.to_string );
        ("-2", "-2") ]
  in
  List.iter
    (fun (label, expr) -> check_case label expr)
    (cases @ scalar_cases)

let test_bls_g2 _ =
  List.iter
    (fun (label, expr) -> check_case label expr)
    [ ("g2 hashToGroup(msg,dst) compress", app1 U.Bls12_381_G2_compress g2_hash_e);
      ("g2 hashToGroup(dst,msg) compress",
       app1 U.Bls12_381_G2_compress g2_hash_rev_e);
      ("g2 roundtrip compress(uncompress(compress(hash)))",
       app1 U.Bls12_381_G2_compress (app1 U.Bls12_381_G2_uncompress g2_of_c));
      ("g2 scalarMul r compress = inf",
       app1 U.Bls12_381_G2_compress
         (app2 U.Bls12_381_G2_scalarMul (big_int bls_r) g2_hash_e));
      ("g2 scalarMul 0 compress = inf",
       app1 U.Bls12_381_G2_compress
         (app2 U.Bls12_381_G2_scalarMul (i 0) g2_hash_e));
      ("g2 scalarMul 2 compress",
       app1 U.Bls12_381_G2_compress
         (app2 U.Bls12_381_G2_scalarMul (i 2) g2_hash_e));
      ("g2 neg(neg) compress",
       app1 U.Bls12_381_G2_compress
         (app1 U.Bls12_381_G2_neg (app1 U.Bls12_381_G2_neg g2_hash_e)));
      (* NOTE: no ("g2 add self") differential case — pinned pluc
         returns infinity for G2_add(P,P) (equal-x treated as
         inverses), diverging from CIP-0381/ledger semantics.
         See [test_bls_add_self_doubling]. *)
      ("g2 equal self", app2 U.Bls12_381_G2_equal g2_hash_e g2_hash_e);
      ("g2 equal other hash false",
       app2 U.Bls12_381_G2_equal g2_hash_e g2_hash_rev_e);
      ("g2 hashToGroup dst 256 fails",
       app1 U.Bls12_381_G2_compress
         (app2 U.Bls12_381_G2_hashToGroup (bs "6d")
            (bs (String.make (256 * 2) 'a'))));
      ("g2 uncompress short fails",
       app1 U.Bls12_381_G2_compress
         (app1 U.Bls12_381_G2_uncompress (bs "aabb")));
      ("g2 uncompress zeros96 fails",
       app1 U.Bls12_381_G2_compress
         (app1 U.Bls12_381_G2_uncompress (bs (String.make 192 '0'))));
      ("g2 uncompress inf96 compress",
       app1 U.Bls12_381_G2_compress
         (app1 U.Bls12_381_G2_uncompress (bs g2_inf)));
      ("g2 uncompress 95B fails",
       app1 U.Bls12_381_G2_compress
         (app1 U.Bls12_381_G2_uncompress (bs (String.make 190 '0')))) ]

(** KNOWN PLUC DIVERGENCE (Wave 2 Part B audit): pinned [pluc]
    computes [bls12_381_G1_add(P,P)] and [bls12_381_G2_add(P,P)] as
    the point at infinity — it treats equal x-coordinates as
    inverses instead of doubling. Ledger/blst semantics (CIP-0381)
    give [2P], which is what [bls12-381] computes here. The
    reference evaluator follows the ledger semantics; this test pins
    [add(P,P) = scalarMul(2,P)] inside [eval_reference] and records
    that [pluc] disagrees (verified by direct probes:
    [G1_add(gen,gen)] and [G2_add(P,P)] both yield the compressed
    infinity under [pluc], while [G2_add(P,2P)] correctly equals
    [scalarMul(3,P)] there). *)
let test_bls_add_self_doubling _ =
  let g1_add_self =
    eval_outcome "g1 add(gen,gen)"
      (app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_add g1_gen_e g1_gen_e))
  in
  let g1_double =
    eval_outcome "g1 scalarMul(2,gen)"
      (app1 U.Bls12_381_G1_compress
         (app2 U.Bls12_381_G1_scalarMul (i 2) g1_gen_e))
  in
  assert_bool "G1_add(P,P) must equal scalarMul(2,P) (ledger semantics)"
    (match (g1_add_self, g1_double) with
     | OBytes a, OBytes b -> String.equal a b
     | _ -> false);
  assert_bool "G1_add(P,P) must not be infinity (pluc divergence)"
    (match g1_add_self with OBytes h -> not (String.equal h g1_inf) | _ -> false);
  let g2_add_self =
    eval_outcome "g2 add(P,P)"
      (app1 U.Bls12_381_G2_compress
         (app2 U.Bls12_381_G2_add g2_hash_e g2_hash_e))
  in
  let g2_double =
    eval_outcome "g2 scalarMul(2,P)"
      (app1 U.Bls12_381_G2_compress
         (app2 U.Bls12_381_G2_scalarMul (i 2) g2_hash_e))
  in
  assert_bool "G2_add(P,P) must equal scalarMul(2,P) (ledger semantics)"
    (match (g2_add_self, g2_double) with
     | OBytes a, OBytes b -> String.equal a b
     | _ -> false);
  assert_bool "G2_add(P,P) must not be infinity (pluc divergence)"
    (match g2_add_self with OBytes h -> not (String.equal h g2_inf) | _ -> false)

let ml_e = app2 U.Bls12_381_millerLoop g1_gen_e g2_hash_e
let ml_other_e =
  app2 U.Bls12_381_millerLoop g1_gen_e
    (app2 U.Bls12_381_G2_hashToGroup (bs "6f74686572") (bs bls_dst))

let test_bls_pairing _ =
  List.iter
    (fun (label, expr) -> check_case label expr)
    [ ("finalVerify(ml, ml)", app2 U.Bls12_381_finalVerify ml_e ml_e);
      ("finalVerify(ml, ml_other)",
       app2 U.Bls12_381_finalVerify ml_e ml_other_e);
      ("finalVerify(mulMl(ml,ml), ml)",
       app2 U.Bls12_381_finalVerify
         (app2 U.Bls12_381_mulMlResult ml_e ml_e) ml_e);
      ("finalVerify(mulMl(ml,ml), mulMl(ml,ml))",
       app2 U.Bls12_381_finalVerify
         (app2 U.Bls12_381_mulMlResult ml_e ml_e)
         (app2 U.Bls12_381_mulMlResult ml_e ml_e));
      ("finalVerify(miller(inf,hash), miller(inf,hash))",
       app2 U.Bls12_381_finalVerify
         (app2 U.Bls12_381_millerLoop (g1_of g1_inf) g2_hash_e)
         (app2 U.Bls12_381_millerLoop (g1_of g1_inf) g2_hash_e)) ]

(** [finalVerify] compares after final exponentiation, not raw Fq12
    equality: [a^(r+1)] differs from [a] in Fq12 but has the same
    final exponentiation. Square-and-multiply via lam sharing keeps
    the term linear. Probed against [pluc] during Part B audit. *)
let test_bls_finalverify_pow _ =
  let counter = ref 0 in
  let fresh_name prefix =
    incr counter;
    let s = Printf.sprintf "%s%d" prefix !counter in
    (U.Name (s, !counter), s)
  in
  let mulml_pair (t1, x1) (t2, x2) =
    let f = U.Bls12_381_mulMlResult in
    ( U.Apply (U.Apply (U.Builtin f, t1), t2),
      Printf.sprintf "[[(builtin %s) %s] %s]"
        (U.string_of_builtin f) x1 x2 )
  in
  let square_pair (t, x) =
    let name, s = fresh_name "sq" in
    let body_t, body_x = mulml_pair (U.Var name, s) (U.Var name, s) in
    (U.Apply (U.Lambda (name, body_t), t),
     Printf.sprintf "[(lam %s %s) %s]" s body_x x)
  in
  let base_term = to_term ml_e in
  let base_text = to_text ml_e in
  let mulby_pair (t, x) =
    let n1, s1 = fresh_name "a" in
    let n2, s2 = fresh_name "b" in
    let mul_t, mul_x = mulml_pair (U.Var n1, s1) (U.Var n2, s2) in
    let body_t = U.Apply (U.Lambda (n2, mul_t), base_term) in
    let body_x = Printf.sprintf "[(lam %s %s) %s]" s2 mul_x base_text in
    (U.Apply (U.Lambda (n1, body_t), t),
     Printf.sprintf "[(lam %s %s) %s]" s1 body_x x)
  in
  let bin_string z =
    let buf = Buffer.create 256 in
    let rec go v =
      if Z.sign v > 0 then (
        go (Z.shift_right v 1);
        Buffer.add_char buf (if Z.testbit v 0 then '1' else '0'))
    in
    go z;
    Buffer.contents buf
  in
  let one_expr =
    app2 U.Bls12_381_millerLoop (g1_of g1_inf)
      (app1 U.Bls12_381_G2_uncompress (bs g2_inf))
  in
  let acc = ref (to_term one_expr, to_text one_expr) in
  let first = ref true in
  String.iter
    (fun ch ->
      if not !first then acc := square_pair !acc;
      first := false;
      if ch = '1' then acc := mulby_pair !acc)
    (bin_string (Z.add (Z.of_string bls_r) Z.one));
  let pow_term, pow_text = !acc in
  let fv = U.Bls12_381_finalVerify in
  let term = U.Apply (U.Apply (U.Builtin fv, pow_term), base_term) in
  let text =
    Printf.sprintf "[[(builtin %s) %s] %s]" (U.string_of_builtin fv)
      pow_text base_text
  in
  check_pair "finalVerify(a^(r+1), a) (post-final-exp equality)" term text

(* ------------------------------------------------------------------ *)
(* Bitwise / conversion / modular edges (PV11; probed against pluc)    *)

let test_bitwise_modular _ =
  let cases =
    [ ("expMod 2^10 mod 1000",
       app3 U.ExpModInteger (i 2) (i 10) (i 1000));
      ("expMod neg exp inverse",
       app3 U.ExpModInteger (i 3) (i (-1)) (i 7));
      ("expMod neg exp no inverse fails",
       app3 U.ExpModInteger (i 2) (i (-1)) (i 4));
      ("expMod mod 1 = 0", app3 U.ExpModInteger (i 7) (i 3) (i 1));
      ("expMod neg base", app3 U.ExpModInteger (i (-2)) (i 3) (i 5));
      ("expMod mod 0 fails", app3 U.ExpModInteger (i 2) (i 3) (i 0));
      ("expMod neg mod fails", app3 U.ExpModInteger (i 2) (i 3) (i (-5)));
      ("replicateByte 3x65", app2 U.ReplicateByte (i 3) (i 65));
      ("replicateByte neg count fails",
       app2 U.ReplicateByte (i (-1)) (i 65));
      ("replicateByte byte 256 fails",
       app2 U.ReplicateByte (i 3) (i 256));
      ("replicateByte byte -1 fails",
       app2 U.ReplicateByte (i 3) (i (-1)));
      ("i2b LE width3 val5",
       app3 U.IntegerToByteString (BoolE false) (i 3) (i 5));
      ("i2b BE width3 val5 pad",
       app3 U.IntegerToByteString (BoolE true) (i 3) (i 5));
      ("i2b width0 val5", app3 U.IntegerToByteString (BoolE true) (i 0) (i 5));
      ("i2b width0 val0", app3 U.IntegerToByteString (BoolE true) (i 0) (i 0));
      ("i2b neg val fails",
       app3 U.IntegerToByteString (BoolE false) (i 0) (i (-5)));
      ("i2b neg width fails",
       app3 U.IntegerToByteString (BoolE true) (i (-1)) (i 5));
      ("i2b width 8193 fails",
       app3 U.IntegerToByteString (BoolE true) (i 8193) (i 5));
      ("i2b width 8192 len ok",
       app1 U.LengthOfByteString
         (app3 U.IntegerToByteString (BoolE true) (i 8192) (i 5)));
      ("b2i BE", app2 U.ByteStringToInteger (BoolE true) (bs "0100"));
      ("b2i LE", app2 U.ByteStringToInteger (BoolE false) (bs "0100"));
      ("writeBits set 0,7",
       app3 U.WriteBitByteString (bs "00") (ListInt [ Z.zero; Z.of_int 7 ])
         (BoolE true));
      ("writeBits clear 0",
       app3 U.WriteBitByteString (bs "ff") (ListInt [ Z.zero ]) (BoolE false));
      ("writeBits empty list",
       app3 U.WriteBitByteString (bs "abcd") (ListInt []) (BoolE true));
      ("writeBits oob fails",
       app3 U.WriteBitByteString (bs "00") (ListInt [ Z.of_int 8 ])
         (BoolE true));
      ("writeBits neg idx fails",
       app3 U.WriteBitByteString (bs "00") (ListInt [ Z.minus_one ])
         (BoolE true));
      ("writeBits empty bs idx0 fails",
       app3 U.WriteBitByteString (bs "") (ListInt [ Z.zero ]) (BoolE true));
      ("readBit 0", app2 U.TestBitByteString (bs "01") (i 0));
      ("readBit oob fails", app2 U.TestBitByteString (bs "00") (i 8));
      ("readBit neg fails", app2 U.TestBitByteString (bs "00") (i (-1)));
      ("shift left 8", app2 U.ShiftByteString (bs "01") (i 8));
      ("shift huge", app2 U.ShiftByteString (bs "01") (i 100));
      ("shift right -1", app2 U.ShiftByteString (bs "81") (i (-1)));
      ("rotate -1", app2 U.RotateByteString (bs "81") (i (-1)));
      ("rotate 9", app2 U.RotateByteString (bs "81") (i 9));
      ("complement", app1 U.ComplementByteString (bs "0f"));
      ("and fill true pad ff",
       app3 U.AndByteString (BoolE true) (bs "ff00") (bs "0f"));
      ("and fill false truncate",
       app3 U.AndByteString (BoolE false) (bs "ff00") (bs "0f"));
      ("or fill true", app3 U.OrByteString (BoolE true) (bs "f000") (bs "0f"));
      ("xor fill false",
       app3 U.XorByteString (BoolE false) (bs "ff00") (bs "0f"));
      ("countSetBits ff01", app1 U.CountSetBits (bs "ff01"));
      ("countSetBits empty", app1 U.CountSetBits (bs ""));
      ("findFirstSetBit 0100", app1 U.FindFirstSetBit (bs "0100"));
      ("findFirstSetBit zeros", app1 U.FindFirstSetBit (bs "0000")) ]
  in
  List.iter (fun (label, expr) -> check_case label expr) cases

let () =
  run_test_tt_main
    ("eval-crypto-parity"
     >::: [ "hashes+ripemd160" >:: test_hashes;
            "ed25519" >:: test_ed25519;
            "ecdsa-secp256k1" >:: test_ecdsa;
            "schnorr-secp256k1" >:: test_schnorr;
            "bls-g1" >:: test_bls_g1;
            "bls-g2" >:: test_bls_g2;
            "bls-pairing" >:: test_bls_pairing;
            "bls-add-self-doubling" >:: test_bls_add_self_doubling;
            "bls-finalverify-pow" >:: test_bls_finalverify_pow;
            "bitwise-modular" >:: test_bitwise_modular ])
