(** Flat-encoder pluc battery (lane 43 N2).

    Ports the round-2 reviewer's adversarial encoder battery (216
    cases: large/negative/multi-group integers, bytestrings at size
    boundaries, multi-byte strings, bool/unit, nested list/pair
    constants, Data I/B/List/Map/Constr including tags 10^9-1, 10^9,
    2^32, 2^62-1, 2^62, 2^63-1, 2^63 and 2^64, deep nesting, all
    builtins, case/constr-less terms, deep lambdas, long apply
    chains, misaligned blobs, a free variable). Each case encodes
    the term with {!Cabol_uplc.Flat_encode.encode_program} and
    compares the hex against the real [pluc] flat output on PATH.
    A case pluc rejects (Constr tag 2^63, 2^64, free variable) must
    fail closed ([None]). Without pluc on PATH the battery SKIPS
    with a message, never passes. *)

open OUnit2
open Cabol_uplc.Uplc_ast

module PP = Cabol_uplc.Uplc_pp
module FE = Cabol_uplc.Flat_encode

let has_pluc = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let hex_of_bytes b =
  String.concat ""
    (List.init (Bytes.length b) (fun i -> Printf.sprintf "%02x" (Char.code (Bytes.get b i))))

(** pluc-syntax printer (the repository printer renders data/list/pair
    constants in a form pluc rejects; the compiler never emits those). *)
let rec pdata = function
  | I n -> "I " ^ Z.to_string n
  | B b -> "B #" ^ PP.hex_of_bytes b
  | Constr (t, fs) ->
      "Constr " ^ Z.to_string t ^ " ["
      ^ String.concat ", " (List.map pdata fs)
      ^ "]"
  | Map ps ->
      "Map ["
      ^ String.concat ", "
          (List.map (fun (k, v) -> "(" ^ pdata k ^ ", " ^ pdata v ^ ")") ps)
      ^ "]"
  | DataList ds -> "List [" ^ String.concat ", " (List.map pdata ds) ^ "]"

let rec pbare = function
  | Integer n -> Z.to_string n
  | ByteString b -> "#" ^ PP.hex_of_bytes b
  | String s -> "\"" ^ PP.string_literal s ^ "\""
  | Unit -> "()"
  | Bool b -> if b then "True" else "False"
  | Data d -> pdata d
  | List (_, cs) -> "[" ^ String.concat ", " (List.map pbare cs) ^ "]"
  | Pair (_, _, a, b) -> "(" ^ pbare a ^ ", " ^ pbare b ^ ")"

let pty t = Format.asprintf "%a" PP.pp_builtin_type t

let pconst = function
  | Integer _ as c -> "(con integer " ^ pbare c ^ ")"
  | ByteString _ as c -> "(con bytestring " ^ pbare c ^ ")"
  | String _ as c -> "(con string " ^ pbare c ^ ")"
  | Unit -> "(con unit ())"
  | Bool _ as c -> "(con bool " ^ pbare c ^ ")"
  | Data _ as c -> "(con data " ^ pbare c ^ ")"
  | List (ty, _) as c -> "(con " ^ pty (TyList ty) ^ " " ^ pbare c ^ ")"
  | Pair (t1, t2, _, _) as c ->
      "(con " ^ pty (TyPair (t1, t2)) ^ " " ^ pbare c ^ ")"

let rec pterm = function
  | TLocated (_, t) -> pterm t
  | Var _ as v -> PP.string_of_term v
  | Lambda (n, b) -> "(lam " ^ PP.string_of_term (Var n) ^ " " ^ pterm b ^ ")"
  | Apply (f, x) -> "[" ^ pterm f ^ " " ^ pterm x ^ "]"
  | Delay t -> "(delay " ^ pterm t ^ ")"
  | Force t -> "(force " ^ pterm t ^ ")"
  | Error -> "(error)"
  | Builtin b -> (
      match b with
      | TestBitByteString -> "(builtin readBit)"
      | WriteBitByteString -> "(builtin writeBits)"
      | _ -> PP.string_of_term (Builtin b))
  | Case (s, bs) ->
      "(case " ^ pterm s
      ^ String.concat "" (List.map (fun b -> " " ^ pterm b) bs)
      ^ ")"
  | Constr (tag, []) -> "(constr " ^ string_of_int tag ^ ")"
  | Constr (tag, fields) ->
      "(constr " ^ string_of_int tag ^ " "
      ^ String.concat " " (List.map pterm fields) ^ ")"
  | Constant c -> pconst c

let pprog t = "(program 1.1.0 " ^ pterm t ^ ")"

let zi s = Z.of_string s
let ci k = Constant (Integer (Z.of_int k))
let cz s = Constant (Integer (zi s))
let bs n = Bytes.init n (fun i -> Char.chr ((i * 37 + 11) land 0xFF))
let cb n = Constant (ByteString (bs n))
let cs s = Constant (String s)
let app2 b x y = Apply (Apply (Builtin b, x), y)
let rec lams n body = if n = 0 then body else Lambda (Name ("x" ^ string_of_int n, n), lams (n - 1) body)
let rec apps n t = if n = 0 then t else Apply (apps (n - 1) t, ci n)
let big_data_int s = Constant (Data (I (zi s)))
let dbytes n = Constant (Data (B (bs n)))
let rec dnest d k = if k = 0 then d else (Constr (Z.of_int (k mod 9), [ dnest d (k - 1); I (Z.of_int k) ]) : Cabol_uplc.Uplc_ast.data)

let builtins =
  [ AddInteger; SubtractInteger; MultiplyInteger; DivideInteger; QuotientInteger; RemainderInteger; ModInteger;
    EqualsInteger; LessThanInteger; LessThanEqualsInteger; AppendByteString; ConsByteString; SliceByteString;
    LengthOfByteString; IndexByteString; EqualsByteString; LessThanByteString; LessThanEqualsByteString;
    Sha2_256; Sha3_256; Blake2b_224; Blake2b_256; Keccak_256; VerifyEd25519Signature;
    VerifyEcdsaSecp256k1Signature; VerifySchnorrSecp256k1Signature; AppendString; EqualsString; EncodeUtf8;
    DecodeUtf8; IfThenElse; ChooseUnit; Trace; FstPair; SndPair; ChooseList; MkCons; HeadList; TailList;
    NullList; DropList; ChooseData; ConstrData; MapData; ListData; IData; BData; UnConstrData; UnMapData;
    UnListData; UnIData; UnBData; EqualsData; SerialiseData; MkPairData; MkNilData; MkNilPairData;
    Bls12_381_G1_add; Bls12_381_G1_neg; Bls12_381_G1_scalarMul; Bls12_381_G1_equal; Bls12_381_G1_compress;
    Bls12_381_G1_uncompress; Bls12_381_G1_hashToGroup; Bls12_381_G2_add; Bls12_381_G2_neg;
    Bls12_381_G2_scalarMul; Bls12_381_G2_equal; Bls12_381_G2_compress; Bls12_381_G2_uncompress;
    Bls12_381_G2_hashToGroup; Bls12_381_millerLoop; Bls12_381_mulMlResult; Bls12_381_finalVerify;
    AndByteString; OrByteString; XorByteString; ComplementByteString; TestBitByteString; WriteBitByteString;
    ReplicateByte; ShiftByteString; RotateByteString; IntegerToByteString; ByteStringToInteger;
    CountSetBits; FindFirstSetBit; Ripemd_160; ExpModInteger ]

let enc_cases () =
  let ints = [ "0"; "1"; "-1"; "63"; "64"; "-64"; "-65"; "127"; "128"; "8191"; "8192"; "-8192"; "-8193";
               "9223372036854775807"; "-9223372036854775808"; "18446744073709551615"; "18446744073709551616";
               "-18446744073709551616"; "1267650600228229401496703205376"; "-1267650600228229401496703205376";
               (Z.to_string (Z.pred (Z.shift_left Z.one 512))); (Z.to_string (Z.shift_left Z.one 520)) ] in
  let c1 = List.mapi (fun i s -> (Printf.sprintf "int%02d" i, cz s)) ints in
  let c2 = List.map (fun n -> (Printf.sprintf "bs%04d" n, cb n)) [ 0; 1; 23; 24; 64; 65; 254; 255; 256; 509; 510; 511; 1000 ] in
  let c3 = [ ("str_empty", cs ""); ("str_a", cs "a"); ("str_utf8", cs "h\xc3\xa9llo \xe2\x82\xac \xf0\x9d\x84\x9e end");
             ("str_255", cs (String.make 255 'q')); ("str_256", cs (String.make 256 'q'));
             ("str_utf8_255", cs (String.concat "" (List.init 85 (fun _ -> "\xe2\x82\xac")))) ] in
  let c4 = [ ("unit", Constant Unit); ("true", Constant (Bool true)); ("false", Constant (Bool false));
             ("list_int_empty", Constant (List (TyInteger, [])));
             ("list_int", Constant (List (TyInteger, [ Integer (zi "1"); Integer (zi "-200"); Integer (zi "70000") ])));
             ("list_bool", Constant (List (TyBool, [ Bool true; Bool false; Bool true ])));
             ("list_bs", Constant (List (TyByteString, [ ByteString (bs 3); ByteString (bs 0); ByteString (bs 300) ])));
             ("list_list_int", Constant (List (TyList TyInteger, [ List (TyInteger, [ Integer (zi "5") ]); List (TyInteger, []) ])));
             ("pair_int_bs", Constant (Pair (TyInteger, TyByteString, Integer (zi "77"), ByteString (bs 5))));
             ("pair_bool_unit", Constant (Pair (TyBool, TyUnit, Bool true, Unit)));
             ("list_pair_data", Constant (List (TyPair (TyData, TyData), [ Pair (TyData, TyData, Data (I (zi "1")), Data (B (bs 2))) ])));
             ("list_data", Constant (List (TyData, [ Data (I (zi "1")); Data (DataList []) ])));
             ("pair_list_pair", Constant (Pair (TyList TyInteger, TyPair (TyBool, TyString), List (TyInteger, [ Integer (zi "9") ]), Pair (TyBool, TyString, Bool false, String "zz")))) ] in
  let dints = [ "0"; "23"; "24"; "255"; "256"; "65535"; "65536"; "4294967295"; "4294967296";
                "18446744073709551615"; "18446744073709551616"; "-1"; "-24"; "-25"; "-256"; "-257"; "-65536"; "-65537";
                "-4294967296"; "-4294967297"; "-18446744073709551615"; "-18446744073709551616"; "-18446744073709551617";
                (Z.to_string (Z.pred (Z.shift_left Z.one 512))); (Z.to_string (Z.shift_left Z.one 512));
                (Z.to_string (Z.shift_left Z.one 520)); (Z.to_string (Z.neg (Z.shift_left Z.one 520)));
                (Z.to_string (Z.shift_left Z.one 1030)) ] in
  let c5 = List.mapi (fun i s -> (Printf.sprintf "dint%02d" i, big_data_int s)) dints in
  let c6 = List.map (fun n -> (Printf.sprintf "dbs%04d" n, dbytes n)) [ 0; 1; 23; 24; 64; 65; 128; 129; 1000 ] in
  let c7 = [ ("dlist_empty", Constant (Data (DataList [])));
             ("dlist", Constant (Data (DataList [ I (zi "1"); B (bs 2); DataList [] ])));
             ("dmap_empty", Constant (Data (Map [])));
             ("dmap_3", Constant (Data (Map [ (I (zi "1"), B (bs 1)); (B (bs 2), I (zi "-5")); (DataList [], Map []) ])));
             ("dmap_24", Constant (Data (Map (List.init 24 (fun i -> (I (Z.of_int i), I (Z.of_int (-i))))))));
             ("dmap_300", Constant (Data (Map (List.init 300 (fun i -> (I (Z.of_int i), B (bs (i mod 70))))))));
             ("dconstr0", Constant (Data (Constr (zi "0", []))));
             ("dconstr6", Constant (Data (Constr (zi "6", [ I (zi "1") ]))));
             ("dconstr7", Constant (Data (Constr (zi "7", [ I (zi "1") ]))));
             ("dconstr127", Constant (Data (Constr (zi "127", [ I (zi "1") ]))));
             ("dconstr128", Constant (Data (Constr (zi "128", [ I (zi "1") ]))));
             ("dconstr255", Constant (Data (Constr (zi "255", []))));
             ("dconstr256", Constant (Data (Constr (zi "256", []))));
             ("dconstr65536", Constant (Data (Constr (zi "65536", []))));
             ("dconstr4294967296", Constant (Data (Constr (zi "4294967296", [ I (zi "3") ]))));
             ("dconstr999999999", Constant (Data (Constr (zi "999999999", []))));
             ("dconstr1000000000", Constant (Data (Constr (zi "1000000000", []))));
             ("dconstr_2p62m1", Constant (Data (Constr (zi "4611686018427387903", [ I (zi "1") ]))));
             ("dconstr_2p62", Constant (Data (Constr (zi "4611686018427387904", [ I (zi "1") ]))));
             ("dconstr_2p63m1", Constant (Data (Constr (zi "9223372036854775807", [ I (zi "1") ]))));
             ("dconstr_2p63", Constant (Data (Constr (zi "9223372036854775808", [ I (zi "1") ]))));
             ("dconstr_2p64", Constant (Data (Constr (zi "18446744073709551616", []))));
             ("dnest40", Constant (Data (dnest (I (zi "0")) 40)));
             ("dmixed", Constant (Data (Constr (zi "1", [ Map [ (I (zi "7"), Map [ (I (zi "16"), I (zi "100")) ]) ]; DataList [ B (bs 70); I (zi "-99999999999999999999") ] ])))) ] in
  let c8 = List.map (fun b -> ("bi_" ^ PP.string_of_term (Builtin b), Builtin b)) builtins in
  let c9 = [ ("error", Error); ("delay_force", Force (Delay (Force (Delay (ci 1)))));
             ("lam_var", Lambda (Name ("x", 1), Var (Name ("x", 1))));
             ("lam129", lams 129 (Var (Name ("x129", 129))));
             ("lam128", lams 128 (Var (Name ("x128", 128))));
             ("lam127", lams 127 (Var (Name ("x127", 127))));
             ("lam300_mix", lams 300 (app2 AddInteger (Var (Name ("x300", 300))) (Var (Name ("x1", 1)))));
             ("apps200", apps 200 (Lambda (Name ("y", 1), Var (Name ("y", 1)))));
             ("case_int", Case (ci 0, [ ci 1; ci 2; Error ]));
             ("case_nested", Case (Case (Constant (Bool true), [ ci 0 ]), [ Case (ci 1, []); Delay Error ]));
             ("case_empty", Case (ci 0, []));
             ("apply_chain", app2 AddInteger (app2 MultiplyInteger (ci 2) (cz "-3")) (Apply (Force (Builtin IfThenElse), Constant (Bool true))));
             ("bool_then_bs", Apply (Apply (Builtin AppendByteString, Constant (Bool true)), cb 3));
             ("bits_before_blob", Apply (Lambda (Name ("x", 1), Apply (Lambda (Name ("y", 2), cb 255), Constant (Bool false))), cs "\xc3\xa9"));
             ("deep_shadow", Lambda (Name ("a", 1), Lambda (Name ("a", 1), Var (Name ("a", 1)))));
             ("free_var", Var (Name ("zz", 9))) ] in
  let c10 =
    [ ("constr0", Constr (0, []));
      ("constr2_ints", Constr (2, [ ci 7; ci 9 ]));
      ("constr_nested",
       Constr (1, [ Constr (0, [ ci 1 ]); Constant (Bool true) ]));
      ("constr_bigtag", Constr (1073741824, [ ci 1 ]));
      ("constr_neg", Constr (-1, []));
      ("case_constr1",
       Case
         ( Constr (1, [ ci 7 ]),
           [ Lambda (Name ("x", 1), ci 0); Lambda (Name ("x", 1), Var (Name ("x", 1))) ] )) ]
  in
  c1 @ c2 @ c3 @ c4 @ c5 @ c6 @ c7 @ c8 @ c9 @ c10

(** Flat bytes of pluc-syntax [text] through the real [pluc]:
    [None] when pluc rejects the program. *)
let pluc_flat text =
  let inp = Filename.temp_file "enc_bat_" ".uplc" in
  let outp = inp ^ ".flat" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove inp with Sys_error _ -> ());
      (try Sys.remove outp with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin inp in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc (text ^ "\n"));
      let rc =
        Sys.command
          (Printf.sprintf "pluc --echo --output-format flat %s > %s 2>/dev/null"
             (Filename.quote inp) (Filename.quote outp))
      in
      if rc <> 0 then None
      else
        try
          let ic = open_in_bin outp in
          Fun.protect
            ~finally:(fun () -> close_in_noerr ic)
            (fun () ->
              let n = in_channel_length ic in
              let b = Bytes.create n in
              really_input ic b 0 n;
              Some (hex_of_bytes b))
        with Sys_error _ | End_of_file -> None)

let check_case (name, term) =
  let mine =
    match FE.encode_program (1, 1, 0) term with
    | None -> None
    | Some b -> Some (hex_of_bytes b)
  in
  match pluc_flat (pprog term) with
  | None ->
      assert_equal
        ~msg:(name ^ ": pluc rejects, encoder must fail closed")
        None mine
  | Some want ->
      assert_equal
        ~msg:(name ^ ": encoder hex must equal pluc flat output")
        (Some want) mine

let suite =
  "flat-encode-pluc-battery"
  >::: (if not has_pluc then
          [
            "pluc-missing"
            >:: (fun _ ->
                  skip_if true
                    "flat_encode_pluc_battery requires pluc on PATH; \
                     skipping without encoder evidence");
          ]
        else
          let cases = enc_cases () in
          assert_equal ~msg:"battery must hold 226 cases" 226
            (List.length cases);
          List.map (fun ((name, _) as c) -> name >:: (fun _ -> check_case c)) cases)

let () = run_test_tt_main suite
