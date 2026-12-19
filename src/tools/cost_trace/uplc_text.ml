(** Minimal UPLC text parser for the cost-attribution instrument.

    Reads exactly what the in-tree printers emit (see [Uplc_pp]) plus the
    capitalised Data spellings that [Pluc_process.data_constant] sends to
    pluc, so the instrument runs the same artifact both evaluators see:
    a compiled [.uplc] file and a [(con data ...)] argument.

    Names keep their full printed token as the stem
    ([Name (token, 0)]); De Bruijn [ataire] indices ([!N]) parse to
    [DeBruijn N]. Lookup stays consistent because binding and use sites
    share the token. Anything outside this grammar is a loud parse
    error naming the position, never a silent default. *)

open Cabol_uplc

exception Parse_error of string

type token =
  | LParen
  | RParen
  | LBracket
  | RBracket
  | Comma
  | Atom of string
  | Str of string
  | Hex of string

let is_space = function ' ' | '\t' | '\r' | '\n' -> true | _ -> false

let is_hex = function
  | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
  | _ -> false

let lex (text : string) : token list =
  let n = String.length text in
  let buf = Buffer.create 16 in
  let out = ref [] in
  let push t = out := t :: !out in
  let rec atom i =
    if i < n then
      match text.[i] with
      | '(' | ')' | '[' | ']' | ',' | '"' when Buffer.length buf = 0 ->
          (* handled by caller *)
          i
      | c when is_space c || c = '(' || c = ')' || c = '[' || c = ']'
           || c = ',' || c = '"' ->
          i
      | '#' when Buffer.length buf = 0 -> hex i
      | c ->
          Buffer.add_char buf c;
          atom (i + 1)
    else i
  and hex i =
    (* '#' then hex digits *)
    Buffer.clear buf;
    let j = ref (i + 1) in
    while !j < n && is_hex text.[!j] do
      Buffer.add_char buf text.[!j];
      incr j
    done;
    push (Hex (Buffer.contents buf));
    Buffer.clear buf;
    !j
  and str i =
    (* opening quote consumed *)
    Buffer.clear buf;
    let j = ref i in
    let done_ = ref false in
    while not !done_ do
      if !j >= n then
        raise (Parse_error "unterminated string literal");
      (match text.[!j] with
      | '"' ->
          done_ := true;
          incr j
      | '\\' ->
          incr j;
          if !j >= n then
            raise (Parse_error "unterminated string escape");
          (match text.[!j] with
          | '"' -> Buffer.add_char buf '"'
          | '\\' -> Buffer.add_char buf '\\'
          | 'n' -> Buffer.add_char buf '\n'
          | 'r' -> Buffer.add_char buf '\r'
          | 't' -> Buffer.add_char buf '\t'
          | c ->
              raise
                (Parse_error
                   (Printf.sprintf "unsupported string escape '\\%c'" c)));
          incr j
      | c ->
          Buffer.add_char buf c;
          incr j)
    done;
    push (Str (Buffer.contents buf));
    Buffer.clear buf;
    !j
  in
  let rec go i =
    if i >= n then ()
    else
      match text.[i] with
      | c when is_space c -> go (i + 1)
      | '(' ->
          push LParen;
          go (i + 1)
      | ')' ->
          push RParen;
          go (i + 1)
      | '[' ->
          push LBracket;
          go (i + 1)
      | ']' ->
          push RBracket;
          go (i + 1)
      | ',' ->
          push Comma;
          go (i + 1)
      | '"' -> go (str (i + 1))
      | '#' -> go (hex i)
      | _ ->
          Buffer.clear buf;
          let j = atom i in
          if Buffer.length buf > 0 then push (Atom (Buffer.contents buf));
          go j
  in
  go 0;
  List.rev !out

type parser = { tokens : token array; mutable pos : int }

let make tokens = { tokens = Array.of_list tokens; pos = 0 }

let peek p = if p.pos < Array.length p.tokens then Some p.tokens.(p.pos) else None

let next p =
  match peek p with
  | None -> raise (Parse_error "unexpected end of input")
  | Some t ->
      p.pos <- p.pos + 1;
      t

let expect_lparen p =
  match next p with
  | LParen -> ()
  | _ -> raise (Parse_error "expected '('")

let expect_rparen p =
  match next p with
  | RParen -> ()
  | _ -> raise (Parse_error "expected ')'")

let expect_atom p =
  match next p with
  | Atom s -> s
  | _ -> raise (Parse_error "expected an identifier")

let skip_commas p =
  while peek p = Some Comma do
    ignore (next p)
  done

let builtin_of_string = function
  | "addInteger" -> Uplc_ast.AddInteger
  | "subtractInteger" -> Uplc_ast.SubtractInteger
  | "multiplyInteger" -> Uplc_ast.MultiplyInteger
  | "divideInteger" -> Uplc_ast.DivideInteger
  | "quotientInteger" -> Uplc_ast.QuotientInteger
  | "remainderInteger" -> Uplc_ast.RemainderInteger
  | "modInteger" -> Uplc_ast.ModInteger
  | "equalsInteger" -> Uplc_ast.EqualsInteger
  | "lessThanInteger" -> Uplc_ast.LessThanInteger
  | "lessThanEqualsInteger" -> Uplc_ast.LessThanEqualsInteger
  | "appendByteString" -> Uplc_ast.AppendByteString
  | "consByteString" -> Uplc_ast.ConsByteString
  | "sliceByteString" -> Uplc_ast.SliceByteString
  | "lengthOfByteString" -> Uplc_ast.LengthOfByteString
  | "indexByteString" -> Uplc_ast.IndexByteString
  | "equalsByteString" -> Uplc_ast.EqualsByteString
  | "lessThanByteString" -> Uplc_ast.LessThanByteString
  | "lessThanEqualsByteString" -> Uplc_ast.LessThanEqualsByteString
  | "sha2_256" -> Uplc_ast.Sha2_256
  | "sha3_256" -> Uplc_ast.Sha3_256
  | "blake2b_256" -> Uplc_ast.Blake2b_256
  | "verifyEd25519Signature" -> Uplc_ast.VerifyEd25519Signature
  | "verifyEcdsaSecp256k1Signature" ->
      Uplc_ast.VerifyEcdsaSecp256k1Signature
  | "verifySchnorrSecp256k1Signature" ->
      Uplc_ast.VerifySchnorrSecp256k1Signature
  | "appendString" -> Uplc_ast.AppendString
  | "equalsString" -> Uplc_ast.EqualsString
  | "encodeUtf8" -> Uplc_ast.EncodeUtf8
  | "decodeUtf8" -> Uplc_ast.DecodeUtf8
  | "ifThenElse" -> Uplc_ast.IfThenElse
  | "chooseUnit" -> Uplc_ast.ChooseUnit
  | "trace" -> Uplc_ast.Trace
  | "fstPair" -> Uplc_ast.FstPair
  | "sndPair" -> Uplc_ast.SndPair
  | "chooseList" -> Uplc_ast.ChooseList
  | "mkCons" -> Uplc_ast.MkCons
  | "headList" -> Uplc_ast.HeadList
  | "tailList" -> Uplc_ast.TailList
  | "nullList" -> Uplc_ast.NullList
  | "dropList" -> Uplc_ast.DropList
  | "chooseData" -> Uplc_ast.ChooseData
  | "constrData" -> Uplc_ast.ConstrData
  | "mapData" -> Uplc_ast.MapData
  | "listData" -> Uplc_ast.ListData
  | "iData" -> Uplc_ast.IData
  | "bData" -> Uplc_ast.BData
  | "unConstrData" -> Uplc_ast.UnConstrData
  | "unMapData" -> Uplc_ast.UnMapData
  | "unListData" -> Uplc_ast.UnListData
  | "unIData" -> Uplc_ast.UnIData
  | "unBData" -> Uplc_ast.UnBData
  | "equalsData" -> Uplc_ast.EqualsData
  | "serialiseData" -> Uplc_ast.SerialiseData
  | "lookupCoin" -> Uplc_ast.LookupCoin
  | "unValueData" -> Uplc_ast.UnValueData
  | "mkPairData" -> Uplc_ast.MkPairData
  | "mkNilData" -> Uplc_ast.MkNilData
  | "mkNilPairData" -> Uplc_ast.MkNilPairData
  | "andByteString" -> Uplc_ast.AndByteString
  | "orByteString" -> Uplc_ast.OrByteString
  | "xorByteString" -> Uplc_ast.XorByteString
  | "complementByteString" -> Uplc_ast.ComplementByteString
  | "shiftByteString" -> Uplc_ast.ShiftByteString
  | "rotateByteString" -> Uplc_ast.RotateByteString
  | "testBitByteString" | "readBit" -> Uplc_ast.TestBitByteString
  | "writeBitByteString" | "writeBits" -> Uplc_ast.WriteBitByteString
  | "replicateByte" -> Uplc_ast.ReplicateByte
  | "integerToByteString" -> Uplc_ast.IntegerToByteString
  | "byteStringToInteger" -> Uplc_ast.ByteStringToInteger
  | "blake2b_224" -> Uplc_ast.Blake2b_224
  | "keccak_256" -> Uplc_ast.Keccak_256
  | "countSetBits" -> Uplc_ast.CountSetBits
  | "findFirstSetBit" -> Uplc_ast.FindFirstSetBit
  | "ripemd_160" -> Uplc_ast.Ripemd_160
  | "expModInteger" -> Uplc_ast.ExpModInteger
  | "bls12_381_G1_add" -> Uplc_ast.Bls12_381_G1_add
  | "bls12_381_G1_neg" -> Uplc_ast.Bls12_381_G1_neg
  | "bls12_381_G1_scalarMul" -> Uplc_ast.Bls12_381_G1_scalarMul
  | "bls12_381_G1_equal" -> Uplc_ast.Bls12_381_G1_equal
  | "bls12_381_G1_compress" -> Uplc_ast.Bls12_381_G1_compress
  | "bls12_381_G1_uncompress" -> Uplc_ast.Bls12_381_G1_uncompress
  | "bls12_381_G1_hashToGroup" -> Uplc_ast.Bls12_381_G1_hashToGroup
  | "bls12_381_G2_add" -> Uplc_ast.Bls12_381_G2_add
  | "bls12_381_G2_neg" -> Uplc_ast.Bls12_381_G2_neg
  | "bls12_381_G2_scalarMul" -> Uplc_ast.Bls12_381_G2_scalarMul
  | "bls12_381_G2_equal" -> Uplc_ast.Bls12_381_G2_equal
  | "bls12_381_G2_compress" -> Uplc_ast.Bls12_381_G2_compress
  | "bls12_381_G2_uncompress" -> Uplc_ast.Bls12_381_G2_uncompress
  | "bls12_381_G2_hashToGroup" -> Uplc_ast.Bls12_381_G2_hashToGroup
  | "bls12_381_millerLoop" -> Uplc_ast.Bls12_381_millerLoop
  | "bls12_381_mulMlResult" -> Uplc_ast.Bls12_381_mulMlResult
  | "bls12_381_finalVerify" -> Uplc_ast.Bls12_381_finalVerify
  | "ffiOpen" -> Uplc_ast.FfiOpen
  | "ffiSym" -> Uplc_ast.FfiSym
  | "ffiCall" -> Uplc_ast.FfiCall
  | "ffiAlloc" -> Uplc_ast.FfiAlloc
  | "ffiFree" -> Uplc_ast.FfiFree
  | "ffiRead" -> Uplc_ast.FfiRead
  | "ffiWrite" -> Uplc_ast.FfiWrite
  | "ffiLoad32" -> Uplc_ast.FfiLoad32
  | "ffiStore32" -> Uplc_ast.FfiStore32
  | "ffiLoadI8" -> Uplc_ast.FfiLoadI8
  | "ffiStore8" -> Uplc_ast.FfiStore8
  | "ffiLoadU8" -> Uplc_ast.FfiLoadU8
  | "ffiLoad16" -> Uplc_ast.FfiLoad16
  | "ffiStore16" -> Uplc_ast.FfiStore16
  | "ffiLoad64" -> Uplc_ast.FfiLoad64
  | "ffiStore64" -> Uplc_ast.FfiStore64
  | "f32Add" -> Uplc_ast.F32Add
  | "f32Sub" -> Uplc_ast.F32Sub
  | "f32Mul" -> Uplc_ast.F32Mul
  | "f32Div" -> Uplc_ast.F32Div
  | "f32Lt" -> Uplc_ast.F32Lt
  | "f64Add" -> Uplc_ast.F64Add
  | "f64Sub" -> Uplc_ast.F64Sub
  | "f64Mul" -> Uplc_ast.F64Mul
  | "f64Div" -> Uplc_ast.F64Div
  | "f64Lt" -> Uplc_ast.F64Lt
  | s -> raise (Parse_error ("unknown builtin: " ^ s))

let name_of_token = function
  | s when String.length s > 1 && s.[0] = '!' -> (
      match int_of_string_opt (String.sub s 1 (String.length s - 1)) with
      | Some i -> Uplc_ast.DeBruijn i
      | None -> raise (Parse_error ("bad de Bruijn name: " ^ s)))
  | s -> Uplc_ast.Name (s, 0)

let hex_to_bytes h =
  let n = String.length h in
  if n mod 2 <> 0 then
    raise (Parse_error ("odd-length hex literal: " ^ h));
  let out = Bytes.create (n / 2) in
  for i = 0 to (n / 2) - 1 do
    let byte =
      try int_of_string ("0x" ^ String.sub h (2 * i) 2)
      with Failure _ ->
        raise (Parse_error ("bad hex literal: " ^ h))
    in
    Bytes.set out i (Char.chr byte)
  done;
  out

let rec parse_type p =
  match next p with
  | Atom "integer" -> Uplc_ast.TyInteger
  | Atom "bytestring" -> Uplc_ast.TyByteString
  | Atom "string" -> Uplc_ast.TyString
  | Atom "unit" -> Uplc_ast.TyUnit
  | Atom "bool" -> Uplc_ast.TyBool
  | Atom "data" -> Uplc_ast.TyData
  | LParen -> (
      (match expect_atom p with
      | "list" ->
          let t = parse_type p in
          expect_rparen p;
          Uplc_ast.TyList t
      | "pair" ->
          let a = parse_type p in
          let b = parse_type p in
          expect_rparen p;
          Uplc_ast.TyPair (a, b)
      | s -> raise (Parse_error ("bad type head: " ^ s))))
  | _ -> raise (Parse_error "expected a type")

(** Data in text form: [Constr t [...]], [Map [...]], [List [...]],
    [I N], [B #hex] are all bare (this is what [Contexts.render] and the
    Plutus printers emit); an extra paren pair around any datum is also
    accepted. Pairs inside maps are parenthesized [(k, v)]. *)
let rec parse_data p =
  match peek p with
  | Some LParen ->
      ignore (next p);
      let v = parse_data_bare p in
      expect_rparen p;
      v
  | _ -> parse_data_bare p

and parse_data_bare p =
  match next p with
  | Atom ("constr" | "Constr") ->
      let tag =
        match next p with
        | Atom s -> (
            try Z.of_string s
            with Invalid_argument _ ->
              raise (Parse_error ("bad Constr tag: " ^ s)))
        | _ -> raise (Parse_error "expected a Constr tag")
      in
      let fields = parse_bracketed_list p parse_data in
      (Uplc_ast.Constr (tag, fields) : Uplc_ast.data)
  | Atom ("map" | "Map") -> (
      match next p with
      | LBracket ->
          let rec pairs acc =
            skip_commas p;
            (match peek p with
            | Some RBracket ->
                ignore (next p);
                List.rev acc
            | _ -> (
                expect_lparen p;
                let k = parse_data p in
                skip_commas p;
                let v = parse_data p in
                expect_rparen p;
                pairs ((k, v) :: acc)))
          in
          Uplc_ast.Map (pairs [])
      | _ -> raise (Parse_error "expected '[' after map"))
  | Atom ("list" | "List") ->
      Uplc_ast.DataList (parse_bracketed_list p parse_data)
  | Atom (("i" | "I") as head) -> parse_bare_atom head p
  | Atom (("b" | "B") as head) -> parse_bare_atom head p
  | _ -> raise (Parse_error "expected Data")

and parse_bare_atom head p =
  match head with
  | "i" | "I" -> (
      match next p with
      | Atom s -> (
          try Uplc_ast.I (Z.of_string s)
          with Invalid_argument _ ->
            raise (Parse_error ("bad I literal: " ^ s)))
      | _ -> raise (Parse_error "expected an I literal"))
  | "b" | "B" -> (
      match next p with
      | Hex h -> Uplc_ast.B (hex_to_bytes h)
      | _ -> raise (Parse_error "expected a B literal"))
  | _ -> raise (Parse_error ("bad Data atom: " ^ head))

and parse_bracketed_list : 'a. parser -> (parser -> 'a) -> 'a list =
 fun p item ->
  (match next p with
  | LBracket -> ()
  | _ -> raise (Parse_error "expected '['"));
  let rec go acc =
    skip_commas p;
    match peek p with
    | Some RBracket ->
        ignore (next p);
        List.rev acc
    | _ ->
        let v = item p in
        go (v :: acc)
  in
  go []

let rec parse_constant p =
  expect_lparen p;
  (match expect_atom p with
  | "con" -> (
      let c =
        match peek p with
        | Some (Atom "integer") ->
            ignore (next p);
            Uplc_ast.Integer (Z.of_string (expect_atom p))
        | Some (Atom "bytestring") -> (
            ignore (next p);
            match next p with
            | Hex h -> Uplc_ast.ByteString (hex_to_bytes h)
            | _ -> raise (Parse_error "expected a bytestring literal"))
        | Some (Atom "string") -> (
            ignore (next p);
            match next p with
            | Str s -> Uplc_ast.String s
            | _ -> raise (Parse_error "expected a string literal"))
        | Some (Atom "unit") -> (
            ignore (next p);
            expect_lparen p;
            expect_rparen p;
            Uplc_ast.Unit)
        | Some (Atom "bool") -> (
            ignore (next p);
            match expect_atom p with
            | "True" -> Uplc_ast.Bool true
            | "False" -> Uplc_ast.Bool false
            | s -> raise (Parse_error ("bad bool literal: " ^ s)))
        | Some (Atom "data") ->
            ignore (next p);
            Uplc_ast.Data (parse_data p)
        | Some LParen ->
            let ty = parse_type p in
            (match ty with
            | Uplc_ast.TyList el ->
                let cs = parse_bracketed_list p parse_constant in
                Uplc_ast.List (el, cs)
            | Uplc_ast.TyPair (a, b) -> (
                expect_lparen p;
                let c1 = parse_constant p in
                skip_commas p;
                let c2 = parse_constant p in
                expect_rparen p;
                Uplc_ast.Pair (a, b, c1, c2))
            | _ -> raise (Parse_error "bad compound constant type"))
        | _ -> raise (Parse_error "bad constant head")
      in
      expect_rparen p;
      c)
  | s -> raise (Parse_error ("bad constant head: " ^ s)))

let rec parse_term p =
  match next p with
  | LParen -> (
      match expect_atom p with
      | "lam" -> (
          let name =
            match next p with
            | Atom s -> name_of_token s
            | _ -> raise (Parse_error "expected a lam binder")
          in
          let body = parse_term p in
          expect_rparen p;
          Uplc_ast.Lambda (name, body))
      | "delay" ->
          let t = parse_term p in
          expect_rparen p;
          Uplc_ast.Delay t
      | "force" ->
          let t = parse_term p in
          expect_rparen p;
          Uplc_ast.Force t
      | "constr" -> (
          (* UPLC 1.1.0 CIP-85 native constructor term:
             (constr tag field ...), fields are terms evaluated
             left-to-right. Lowercase [constr] is a term; capitalised
             [Constr] stays a bare Data literal and is rejected below. *)
          let tag =
            match next p with
            | Atom s -> (
                match int_of_string_opt s with
                | Some tag when tag >= 0 -> tag
                | Some _ ->
                    raise
                      (Parse_error ("negative constr tag: " ^ s))
                | None ->
                    raise (Parse_error ("bad constr tag: " ^ s)))
            | _ -> raise (Parse_error "expected a constr tag")
          in
          let rec fields acc =
            match peek p with
            | Some RParen ->
                ignore (next p);
                Uplc_ast.Constr (tag, List.rev acc)
            | None -> raise (Parse_error "unterminated constr")
            | _ ->
                let f = parse_term p in
                fields (f :: acc)
          in
          fields [])
      | "case" ->
          (* PV11 UPLC 1.1.0: (case scrutinee branch ...), at least
             the scrutinee is required. *)
          let scrutinee = parse_term p in
          let rec branches acc =
            match peek p with
            | Some RParen ->
                ignore (next p);
                Uplc_ast.Case (scrutinee, List.rev acc)
            | None -> raise (Parse_error "unterminated case")
            | _ ->
                let b = parse_term p in
                branches (b :: acc)
          in
          branches []
      | "error" ->
          expect_rparen p;
          Uplc_ast.Error
      | "builtin" ->
          let b = builtin_of_string (expect_atom p) in
          expect_rparen p;
          Uplc_ast.Builtin b
      | "con" -> (
          (* step back: constants start with "(con" *)
          p.pos <- p.pos - 2;
          let c = parse_constant p in
          Uplc_ast.Constant c)
      | s when s = "program" ->
          raise (Parse_error "nested program block")
      | s
        when s = "Constr" || s = "map" || s = "Map" || s = "list"
             || s = "List" ->
          raise
            (Parse_error
               ("bare Data literal in term position (wrap in con data): " ^ s))
      | _ -> raise (Parse_error "bad term head"))
  | LBracket -> (
      let f = parse_term p in
      let rec args acc =
        match peek p with
        | Some RBracket ->
            ignore (next p);
            List.rev acc
        | None -> raise (Parse_error "unterminated application")
        | _ ->
            let a = parse_term p in
            args (a :: acc)
      in
      (match args [] with
      | [] -> f
      | x :: rest ->
          List.fold_left
            (fun acc a -> Uplc_ast.Apply (acc, a))
            (Uplc_ast.Apply (f, x))
            rest))
  | Atom s -> Uplc_ast.Var (name_of_token s)
  | Str _ -> raise (Parse_error "bare string in term position")
  | Hex _ -> raise (Parse_error "bare hex in term position")
  | _ -> raise (Parse_error "bad term")

let parse_program_text (text : string) : Uplc_ast.program =
  let p = make (lex text) in
  expect_lparen p;
  (match expect_atom p with
  | "program" -> ()
  | s -> raise (Parse_error ("bad program head: " ^ s)));
  let version =
    match next p with
    | Atom v -> (
        match String.split_on_char '.' v with
        | [ a; b; c ] -> (
            try
              (int_of_string a, int_of_string b, int_of_string c)
            with Failure _ ->
              raise (Parse_error ("bad program version: " ^ v)))
        | _ -> raise (Parse_error ("bad program version: " ^ v)))
    | _ -> raise (Parse_error "expected a program version")
  in
  let term = parse_term p in
  expect_rparen p;
  (match peek p with
  | None -> ()
  | Some _ -> raise (Parse_error "trailing input after program"));
  Uplc_ast.mk_program ~version term

let parse_arg_text (text : string) : Uplc_ast.constant =
  let p = make (lex text) in
  let c = parse_constant p in
  (match peek p with
  | None -> ()
  | Some _ -> raise (Parse_error "trailing input after argument"));
  match c with
  | Uplc_ast.Data _ -> c
  | _ -> raise (Parse_error "argument must be (con data ...)")
