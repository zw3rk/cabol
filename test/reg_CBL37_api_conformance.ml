(** Lane 37 round 8 (controller decision 2): API conformance for
    [operand_runtime_kind] under the TYPED USE-SITE KIND contract.

    Each case compiles its program with the HEAD exe with
    [CABOL_DEBUG_OPERAND_KIND] set, so the classifier is observed in
    the REAL compile — once at the pre-pass point (every requested
    name) and once at the dead-code lane-37 use in HOOK-PARA (every
    identifier-like operand that reaches the classifier during
    lowering; non-identifier operands never do — their branches
    ignore the context by construction). Both lines must carry the
    pinned answer. No replica context is built.

    Each case then checks its answer at a typed use site in the
    same program (reads do not change the fixpoint):
    - Int: [COMPUTE L = op + 0] runs and the integer is returned.
    - Bytes: a bytes builtin ([FUNCTION LENGTH-BYTESTRING]) runs on
      op (and the bytestring is returned for WS items).
    - Bool: [IF op] lowers and evaluates.
    - List (round 11 B2 positives): a whole table where it is legal
      at MAIN — [LENGTH OF] an own-OCCURS table or an inherited
      OCCURS column returns the count, and [FUNCTION NULL-LIST] of
      a whole table returns a boolean. The hook answers List at both
      observation points (pre-pass + HOOK-PARA [LENGTH OF] use) and
      the typed use proves the list value (the count, or the
      successful builtin call). A bare table as a STRING source
      refuses CBL-62 (lane 29), so List positives never observe
      through a STRING use. A bare [GOBACK RETURNING N] of a table
      works at both sides — it only returns the list, it does not
      prove the classifier's List answer at a typed use.
    - Scalar WS items: [GOBACK RETURNING op] carries the same kind
      (WS bindings are native).
    A LINKAGE raw-position canary asserts the shared Int
    predicate is FALSE on [GOBACK RETURNING INPUT-N] (raw positions
    of converted bindings observe Data — outside the guarantee);
    wrong-shape datums assert a run-time conversion fault at HEAD.
    A final case pins the counts per answer. *)

open OUnit2

let cabol_exe =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe -> exe
  | None ->
      failwith
        "reg_CBL37_api_conformance requires CABOL_REVIEW_CLI (the HEAD \
         cabol.exe); refusing to pass without the real compiler"

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL37_api_conformance requires pluc on PATH; refusing to \
       pass without the real evaluator"

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

(** Datum builder mirroring the reviewer's probe [arg]: [d] is the
    DATUM child's own datum. *)
let datum_arg d =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    txinfo d

let unused_datum_arg = datum_arg "Constr 0 [Constr 0 [I 0]]"

(* DATUM with INPUT-N = 42 (the r7 linkage-cache datum). *)
let datum_input_n_42 = datum_arg "Constr 0 [I 42]"

(* DATUM with INPUT-X = #"A,B" (bytes for a PIC X leaf). *)
let datum_input_x_bytes = datum_arg "Constr 0 [B #412c42]"

(* DATUM with INPUT-N = #"A,B" (wrong shape for a PIC 9 leaf). *)
let datum_input_n_bytes = datum_arg "Constr 0 [B #412c42]"

(* DATUM with INPUT-N = [1, 2] (wrong shape for a PIC 9 leaf). *)
let datum_input_n_list = datum_arg "Constr 0 [List [I 1, I 2]]"

(* DATUM with INPUT-X = 42 (wrong shape for a PIC X leaf). *)
let datum_input_x_int = datum_arg "Constr 0 [I 42]"

(* DATUM with M = {#A,BXY -> #"V"} (the r4 census map datum). *)
let datum_map_key =
  datum_arg "Constr 0 [Map [(B #412c425859, B #56)]]"

(* DATUM with M = Constr 0 [42] (MATCHING right shape, PIC 9). *)
let datum_match_int42 = datum_arg "Constr 0 [Constr 0 [I 42]]"

(* DATUM with M = Constr 0 [#"AB"] (right shape for PIC X, wrong
   for PIC 9). *)
let datum_match_bytes = datum_arg "Constr 0 [Constr 0 [B #4142]]"

let linkage_input_n =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X(1).\n       05 RDM.\n          10 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 INPUT-N PIC 9(3).\n"

let linkage_input_x =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X(1).\n       05 RDM.\n          10 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 INPUT-X PIC X(3).\n"

let linkage_map =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X(1).\n       05 RDM.\n          10 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 M MAP-OF BYTESTRING TO BYTESTRING.\n"

let linkage_match_datum =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X(1).\n       05 RDM.\n          10 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 M USAGE DATA.\n"

let ws_hd = "       01 HD PIC X(64) VALUE \"----------------------------------------------------------------\".\n"
let ws_l = "       01 L PIC 9(3) VALUE 0.\n"
let ws_dummy = "       01 DUMMY PIC X(1) VALUE \"-\".\n"
let ws_n42 = "       01 N PIC 9(3) VALUE 42.\n"
let no_linkage = ""

(** Round 9: no case observes [List] anymore — unsubscripted
    single-binding table reads refuse CBL-62 (lane 29), so the hook
    can no longer bind one. [List] is kept for the vocabulary. *)
type answer =
  | Int
  | Bytes
  | Bool
  | List
  | Unknown
  | NotInt
  | Fault
  | Refused of string
[@@warning "-37"]

let string_of_answer = function
  | Int -> "Int"
  | Bytes -> "Bytes"
  | Bool -> "Bool"
  | List -> "List"
  | Unknown -> "Unknown"
  | NotInt -> "NotInt"
  | Fault -> "Fault"
  | Refused code -> "Refused " ^ code

type api_case = {
  name : string;
  ws : string;
  linkage : string;
  body : string;
  hook_op : string;
  hook_src : string;
  datum : string;
  expect : answer;
}

(** The eval predicate for a case whose tail returns an integer
    although the answer is not Int: the LENGTH-BYTESTRING tails
    return the measured length, and the IF tails return the taken
    branch (1) — the bytes/bool-ness is witnessed by the builtin
    succeeding (status 0) together with the hook answer. *)
let eval_want (c : api_case) =
  match c.name with
  | "bytes-lit" | "bytes-linkage" | "bytes-match-bind" | "bool-lit"
  | "bool-function" | "list-table9" | "list-tablex" | "list-length-table9"
  | "list-length-tablex" | "list-length-g1col9" | "list-length-g1colx" ->
      Int
  | _ -> c.expect

let prog ~id ~ws ~linkage ~hook_src body =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. %s.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
%s%s       PROCEDURE DIVISION.
       MAIN-LOGIC.
%s       HOOK-PARA.
           %s
       END CONTRACT %s.
|}
    id ws linkage body hook_src id

let hook_use op =
  Printf.sprintf "STRING %s DELIMITED BY SIZE INTO HD END-STRING." op

(** Round 11 (B2): whole-table observation in HOOK-PARA. A bare
    table as a STRING source refuses CBL-62, so List positives
    observe through LENGTH OF (B1+B2: count of a proven List). *)
let hook_len op = Printf.sprintf "COMPUTE L = LENGTH OF %s." op

(** Compile with the HEAD exe with the debug hook set to [hook_op];
    return (rc, combined output, hook lines). *)
let compile_head ~label ~source ~hook_op =
  let path = Filename.temp_file ("api_" ^ label) ".cabol" in
  let out = path ^ ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with Sys_error _ -> ())
        [ path; out ])
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let env =
        Array.append (Unix.environment ())
          [| "CABOL_DEBUG_OPERAND_KIND=" ^ hook_op |]
      in
      let argv = [| cabol_exe; "compile"; path; "-o"; out; "-O"; "1" |] in
      let stdout_ch, stdin_ch, stderr_ch =
        Unix.open_process_args_full cabol_exe argv env
      in
      close_out_noerr stdin_ch;
      let read_all ic =
        let buf = Buffer.create 256 in
        (try
           while true do
             Buffer.add_string buf (input_line ic);
             Buffer.add_char buf '\n'
           done
         with End_of_file -> ());
        Buffer.contents buf
      in
      let stdout_s = read_all stdout_ch in
      let stderr_s = read_all stderr_ch in
      let status = Unix.close_process_full (stdout_ch, stdin_ch, stderr_ch) in
      let rc =
        match status with
        | Unix.WEXITED n -> n
        | _ -> 127
      in
      let uplc =
        if rc = 0 then (
          let ic = open_in_bin out in
          Fun.protect
            ~finally:(fun () -> close_in_noerr ic)
            (fun () ->
              let n = in_channel_length ic in
              let b = Bytes.create n in
              really_input ic b 0 n;
              Some (Bytes.to_string b)))
        else None
      in
      let hook_lines =
        List.filter_map
          (fun line ->
            match String.split_on_char ':' line with
            | _ :: _ :: _ as parts -> (
                let kind =
                  String.trim (List.nth parts (List.length parts - 1))
                in
                let nm =
                  String.trim
                    (String.concat ":"
                       (List.filteri
                          (fun i _ -> i < List.length parts - 1)
                          parts))
                in
                if
                  nm <> ""
                  && List.mem kind [ "Int"; "Bytes"; "Bool"; "List"; "Unknown" ]
                then Some (nm, kind)
                else None)
            | _ -> None)
          (String.split_on_char '\n' stderr_s)
      in
      (rc, stdout_s ^ stderr_s, uplc, hook_lines))

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_CBL37_api_" ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc_text);
      let cmd =
        Printf.sprintf "pluc --timeout 60 %s --arg '%s' 2>&1"
          (Filename.quote uplc_path) arg
      in
      let ic = Unix.open_process_in cmd in
      let buf = Buffer.create 256 in
      (try
         while true do
           Buffer.add_string buf (input_line ic);
           Buffer.add_char buf '\n'
         done
       with End_of_file -> ());
      let status = Unix.close_process_in ic in
      let rc =
        match status with
        | Unix.WEXITED n -> n
        | _ -> 127
      in
      (rc, Buffer.contents buf))

let has needle haystack =
  let n = String.length needle in
  let h = String.length haystack in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  go 0

let n_int = ref 0
let n_bytes = ref 0
let n_bool = ref 0
let n_list = ref 0
let n_unknown = ref 0

(** The strict agreement predicate per answer on (status, output).
    No leniency: a Data-wrapped integer is NOT an integer. *)
let agree expect (status, out) =
  match expect with
  | Int -> status = 0 && has "(con integer" out
  | Bytes -> status = 0 && has "(con bytestring" out
  | Bool -> status = 0 && has "(con bool" out
  | List -> status = 0 && has "(con bool" out
  | Unknown -> true
  | NotInt -> not (status = 0 && has "(con integer" out)
  | Fault -> status <> 0
  | Refused _ ->
      (* Unreachable: refused cases return from test_one before eval. *)
      false

let agree_desc expect =
  match expect with
  | Int -> "an integer constant"
  | Bytes -> "a bytestring constant"
  | Bool -> "a boolean constant"
  | List -> "a successful list-builtin call"
  | Unknown -> "anything"
  | NotInt -> "NOT an integer constant"
  | Fault -> "a run-time fault"
  | Refused code -> "a compile refusal [" ^ code ^ "]"

let int_cases =
  [
    {
      name = "int-lit";
      ws = ws_dummy ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE L = 42 + 0.\n           GOBACK RETURNING L.\n";
      hook_op = "42";
      hook_src = hook_use "42";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-value";
      ws = ws_n42 ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-noval";
      ws = "       01 N PIC 9(3).\n" ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-move";
      ws = ws_n42 ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           MOVE 7 TO N.\n           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-compute-op";
      ws = ws_n42 ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE N = 1 + 2.\n           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-compute-bare";
      ws = "       01 M PIC 9(3) VALUE 3.\n" ^ ws_n42 ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE N = M.\n           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-add";
      ws = ws_n42 ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           MOVE 0 TO N.\n           ADD 1 TO N.\n           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-varying";
      ws = "       01 J PIC 9(3) VALUE 0.\n" ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n               CONTINUE\n           END-PERFORM.\n           COMPUTE L = J + 0.\n           GOBACK RETURNING J.\n";
      hook_op = "J";
      hook_src = hook_use "J";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-tally";
      ws =
        "       01 T PIC 9(2) VALUE 0.\n       01 DUMMY1 PIC X(1) VALUE \"-\".\n"
        ^ ws_hd;
      linkage = no_linkage;
      body =
        "           UNSTRING \"A-B\" DELIMITED BY \"-\" INTO DUMMY1 TALLYING IN T END-UNSTRING.\n           COMPUTE T = T + 0.\n           GOBACK RETURNING T.\n";
      hook_op = "T";
      hook_src = hook_use "T";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-pointer";
      ws =
        "       01 S PIC X(5) VALUE \"AB---\".\n       01 P PIC 9(2) VALUE 3.\n"
        ^ ws_hd;
      linkage = no_linkage;
      body =
        "           STRING \"AB\" DELIMITED BY SIZE INTO S WITH POINTER P END-STRING.\n           COMPUTE P = P + 0.\n           GOBACK RETURNING P.\n";
      hook_op = "P";
      hook_src = hook_use "P";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-88child";
      ws = "       01 N PIC 9(3) VALUE 42.\n          88 M VALUE 42.\n" ^ ws_l
      ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-88set";
      ws = "       01 N PIC 9 VALUE 1.\n          88 M VALUE 1.\n" ^ ws_l
      ^ ws_hd;
      linkage = no_linkage;
      body =
        "           SET M TO TRUE.\n           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-corresponding";
      ws =
        "       01 SRCG.\n          05 N PIC 9(3) VALUE 42.\n       01 DSTG.\n          05 N PIC 9(3) VALUE 0.\n"
        ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           MOVE CORRESPONDING SRCG TO DSTG.\n           COMPUTE L = N OF DSTG + 0.\n           GOBACK RETURNING N OF DSTG.\n";
      hook_op = "N OF DSTG";
      hook_src = hook_use "N OF DSTG";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-qualified-set";
      ws =
        "       01 G1.\n          05 SRC PIC 9(3) VALUE 42.\n       01 N PIC 9(3).\n"
        ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           SET N TO SRC OF G1.\n           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-linkage";
      ws = "       01 L PIC 9(3).\n" ^ ws_hd;
      linkage = linkage_input_n;
      body =
        "           COMPUTE L = INPUT-N + 0.\n           GOBACK RETURNING L.\n";
      hook_op = "INPUT-N";
      hook_src = hook_use "INPUT-N";
      datum = datum_input_n_42;
      expect = Int;
    };
    {
      name = "int-search-index";
      ws =
        "       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n       01 K PIC 9.\n       01 N PIC 9(3) VALUE 0.\n"
        ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           SEARCH T VARYING K\n               AT END CONTINUE\n               WHEN K = 1 MOVE K TO N\n           END-SEARCH.\n           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "int-override-shadow";
      ws = "       01 N PIC 9(3) VALUE 0.\n" ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           PERFORM VARYING N FROM 1 BY 1 UNTIL N > 2\n               CONTINUE\n           END-PERFORM.\n           COMPUTE L = N + 0.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Int;
    };
  ]

let bytes_cases =
  [
    {
      name = "bytes-lit";
      ws = ws_dummy ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE L = FUNCTION LENGTH-BYTESTRING(\"A\").\n           GOBACK RETURNING L.\n";
      hook_op = "\"A\"";
      hook_src = hook_use "\"A\"";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-value";
      ws = "       01 X PIC X(5) VALUE \"A,BXY\".\n" ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE L = FUNCTION LENGTH-BYTESTRING(X).\n           GOBACK RETURNING X.\n";
      hook_op = "X";
      hook_src = hook_use "X";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-string-into";
      ws = "       01 X PIC X(9) VALUE \"---------\".\n" ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           STRING \"ab\" DELIMITED BY SIZE INTO X END-STRING.\n           COMPUTE L = FUNCTION LENGTH-BYTESTRING(X).\n           GOBACK RETURNING X.\n";
      hook_op = "X";
      hook_src = hook_use "X";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-move";
      ws = "       01 X PIC X(5) VALUE \"-----\".\n" ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           MOVE \"B\" TO X.\n           COMPUTE L = FUNCTION LENGTH-BYTESTRING(X).\n           GOBACK RETURNING X.\n";
      hook_op = "X";
      hook_src = hook_use "X";
      datum = unused_datum_arg;
      (* Lane 36 round 4: the 1-byte MOVE into PIC X(5) is refused —
         lane 36 CBL-68 (user decision 2026-10-27, enforced R2; the
         destination width comes from lane 37's shared resolution).
         MAIN and lane 37 compile this; the proven-kind width rule
         turns the MAIN success into a decided refusal (listed for
         the controller in the round-4 report). *)
      expect = Refused "CBL-68";
    };
    {
      name = "bytes-alias";
      ws =
        "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC X(5).\n"
        ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE L = FUNCTION LENGTH-BYTESTRING(SRC).\n           GOBACK RETURNING SRC.\n";
      hook_op = "SRC";
      hook_src = hook_use "SRC";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-qualified";
      ws =
        "       01 GRP.\n          05 X PIC X(3) VALUE \"A,B\".\n"
        ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE L = FUNCTION LENGTH-BYTESTRING(X OF GRP).\n           GOBACK RETURNING X OF GRP.\n";
      hook_op = "X OF GRP";
      hook_src = hook_use "X OF GRP";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-qualified-src";
      ws =
        "       01 G2.\n          05 SRC PIC X(5) VALUE \"A,BXY\".\n"
        ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE L = FUNCTION LENGTH-BYTESTRING(SRC OF G2).\n           GOBACK RETURNING SRC OF G2.\n";
      hook_op = "SRC OF G2";
      hook_src = hook_use "SRC OF G2";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-88child";
      ws =
        "       01 X PIC X(3) VALUE \"ABC\".\n          88 C VALUE \"ABC\".\n"
        ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body =
        "           COMPUTE L = FUNCTION LENGTH-BYTESTRING(X).\n           GOBACK RETURNING X.\n";
      hook_op = "X";
      hook_src = hook_use "X";
      datum = unused_datum_arg;
      expect = Bytes;
    };
    {
      name = "bytes-linkage";
      ws = "       01 L PIC 9(3).\n" ^ ws_hd;
      linkage = linkage_input_x;
      body =
        "           COMPUTE L = FUNCTION LENGTH-BYTESTRING(INPUT-X).\n           GOBACK RETURNING L.\n";
      hook_op = "INPUT-X";
      hook_src = hook_use "INPUT-X";
      datum = datum_input_x_bytes;
      expect = Bytes;
    };
    {
      name = "bytes-match-bind";
      ws = "       01 X PIC X(3).\n" ^ ws_l ^ ws_hd;
      linkage = linkage_match_datum;
      body =
        "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (X)\n                   COMPUTE L = FUNCTION LENGTH-BYTESTRING(X)\n                   GOBACK RETURNING L\n               WHEN OTHER GOBACK RETURNING 0\n           END-EVALUATE.\n";
      hook_op = "X";
      hook_src = hook_use "X";
      datum = datum_match_bytes;
      expect = Bytes;
    };
  ]

let bool_cases =
  [
    {
      name = "bool-lit";
      ws = ws_dummy ^ ws_hd;
      linkage = no_linkage;
      body =
        "           IF TRUE GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
      hook_op = "TRUE";
      hook_src = hook_use "TRUE";
      datum = unused_datum_arg;
      expect = Bool;
    };
    {
      name = "bool-function";
      ws = ws_dummy ^ ws_hd;
      linkage = no_linkage;
      body =
        "           IF FUNCTION EQ-BYTESTRING(\"A\", \"A\") GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
      hook_op = "FUNCTION EQ-BYTESTRING(\"A\", \"A\")";
      hook_src = hook_use "FUNCTION EQ-BYTESTRING(\"A\", \"A\")";
      datum = unused_datum_arg;
      expect = Bool;
    };
  ]

let list_cases =
  [
    {
      name = "list-table9";
      ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n" ^ ws_hd;
      linkage = no_linkage;
      body =
        "           IF N(1) = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      (* Round 9: the hook's observing bare read of the single-binding
         table refuses — lane 29 CBL-62 (user decision 2026-10-27). *)
      expect = Refused "CBL-62";
    };
    {
      name = "list-tablex";
      ws = "       01 N PIC X(1) OCCURS 2 TIMES VALUE \"A\".\n" ^ ws_hd;
      linkage = no_linkage;
      body =
        "           IF N(1) = \"A\" GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      (* Round 9: the hook's observing bare read of the single-binding
         table refuses — lane 29 CBL-62 (user decision 2026-10-27). *)
      expect = Refused "CBL-62";
    };
    {
      name = "table-scalar-42";
      ws = "       01 N PIC 9(3) OCCURS 2 TIMES.\n" ^ ws_hd;
      linkage = no_linkage;
      body = "           MOVE 42 TO N.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      (* Round 9: MOVE TO an unsubscripted single-binding table is an
         element write — lane 29 CBL-62 (user decision 2026-10-27). *)
      expect = Refused "CBL-62";
    };
    {
      name = "table-scalar-true";
      ws = "       01 N PIC 9(3) OCCURS 2 TIMES.\n" ^ ws_hd;
      linkage = no_linkage;
      body = "           MOVE TRUE TO N.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      (* Round 9: MOVE TO an unsubscripted single-binding table is an
         element write — lane 29 CBL-62 (user decision 2026-10-27). *)
      expect = Refused "CBL-62";
    };
    {
      name = "table-scalar-abc";
      ws = "       01 X PIC X(3) OCCURS 2 TIMES.\n" ^ ws_hd;
      linkage = no_linkage;
      body =
        "           MOVE \"ABC\" TO X.\n           GOBACK RETURNING X.\n";
      hook_op = "X";
      hook_src = hook_use "X";
      datum = unused_datum_arg;
      (* Round 9: MOVE TO an unsubscripted single-binding table is an
         element write — lane 29 CBL-62 (user decision 2026-10-27). *)
      expect = Refused "CBL-62";
    };
    {
      name = "matching-table";
      ws = "       01 N PIC 9(3) OCCURS 2 TIMES.\n" ^ ws_hd;
      linkage = linkage_match_datum;
      body =
        "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (N)\n                   GOBACK RETURNING N\n               WHEN OTHER GOBACK RETURNING 0\n           END-EVALUATE.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = datum_match_int42;
      expect = Unknown;
    };
    (* Round 11 (B2 POSITIVES): whole tables are legal at MAIN in
       LENGTH OF and Data-any FUNCTION positions, and the hook
       answers List there. Each case pins the List answer twice
       (pre-pass + HOOK-PARA use) and proves it at a typed use
       (the count, or a successful NULL-LIST call). *)
    {
      name = "list-length-table9";
      ws = "       01 T PIC 9(3) OCCURS 2 TIMES VALUE 7.\n" ^ ws_l;
      linkage = no_linkage;
      body = "           COMPUTE L = LENGTH OF T.\n           GOBACK RETURNING L.\n";
      hook_op = "T";
      hook_src = hook_len "T";
      datum = unused_datum_arg;
      expect = List;
    };
    {
      name = "list-length-tablex";
      ws = "       01 TX PIC X(2) OCCURS 2 TIMES VALUE \"AB\".\n" ^ ws_l;
      linkage = no_linkage;
      body = "           COMPUTE L = LENGTH OF TX.\n           GOBACK RETURNING L.\n";
      hook_op = "TX";
      hook_src = hook_len "TX";
      datum = unused_datum_arg;
      expect = List;
    };
    {
      name = "list-length-g1col9";
      ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n" ^ ws_l;
      linkage = no_linkage;
      body = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
      hook_op = "N";
      hook_src = hook_len "N";
      datum = unused_datum_arg;
      expect = List;
    };
    {
      name = "list-length-g1colx";
      ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC X(3) VALUE \"ABC\".\n" ^ ws_l;
      linkage = no_linkage;
      body = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
      hook_op = "N";
      hook_src = hook_len "N";
      datum = unused_datum_arg;
      expect = List;
    };
    {
      name = "list-nulllist-table9";
      ws = "       01 T PIC 9(3) OCCURS 2 TIMES VALUE 7.\n";
      linkage = no_linkage;
      body = "           GOBACK RETURNING FUNCTION NULL-LIST(T).\n";
      hook_op = "T";
      hook_src =
        "           IF FUNCTION NULL-LIST(T) GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
      datum = unused_datum_arg;
      expect = List;
    };
  ]

let unknown_cases =
  [
    {
      name = "unknown-alias-x";
      ws =
        "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 SRC REDEFINES RAW PIC 9(3).\n"
        ^ ws_hd;
      linkage = no_linkage;
      body = "           GOBACK RETURNING SRC.\n";
      hook_op = "SRC";
      hook_src = hook_use "SRC";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-tainted-move";
      ws =
        "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC 9(5).\n       01 N PIC 9(3) VALUE 42.\n"
        ^ ws_hd;
      linkage = no_linkage;
      body = "           MOVE SRC TO N.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-unstring-x";
      ws =
        "       01 X PIC X(3).\n       01 DUMMY1 PIC X(1) VALUE \"-\".\n"
        ^ ws_hd;
      linkage = no_linkage;
      body =
        "           UNSTRING \"A-B\" DELIMITED BY \"-\" INTO DUMMY1 X END-UNSTRING.\n           GOBACK RETURNING X.\n";
      hook_op = "X";
      hook_src = hook_use "X";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-mapval";
      ws =
        "       01 K PIC 9(3) VALUE 0.\n       01 V PIC 9(3) VALUE 0.\n       01 N PIC 9(3) VALUE 42.\n"
        ^ ws_hd;
      linkage = linkage_map;
      body =
        "           PERFORM VARYING K, V IN M\n               MOVE V TO N\n           END-PERFORM.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = datum_map_key;
      expect = Unknown;
    };
    {
      name = "unknown-mapkey";
      ws =
        "       01 K PIC 9(3) VALUE 0.\n       01 V PIC 9(3) VALUE 0.\n       01 N PIC 9(3) VALUE 42.\n"
        ^ ws_hd;
      linkage = linkage_map;
      body =
        "           PERFORM VARYING K, V IN M\n               MOVE K TO N\n           END-PERFORM.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = datum_map_key;
      expect = Unknown;
    };
    {
      name = "unknown-call";
      ws =
        "       01 RAW PIC X(2) VALUE \"AB\".\n       01 N PIC 9(3).\n"
        ^ ws_hd;
      linkage = no_linkage;
      body =
        "           CALL \"sha256\" USING RAW RETURNING N.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-function";
      ws =
        "       01 RAW PIC X(2) VALUE \"AB\".\n       01 N PIC 9(3).\n"
        ^ ws_hd;
      linkage = no_linkage;
      body =
        "           MOVE FUNCTION SHA-256(RAW) TO N.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-replacing";
      ws = "       01 S PIC X(5) VALUE \"-----\".\n" ^ ws_hd;
      linkage = no_linkage;
      body =
        "           INSPECT S REPLACING ALL \"-\" BY \"A\".\n           GOBACK RETURNING S.\n";
      hook_op = "S";
      hook_src = hook_use "S";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      (* Round 11 (B2): a literal in-bounds subscript proves the
         element — N(1) of PIC 9(3) answers Int (was Unknown before
         the subscripted-element rule). The typed use returns the
         element integer. *)
      name = "int-element-subscript";
      ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n" ^ ws_l ^ ws_hd;
      linkage = no_linkage;
      body = "           COMPUTE L = N(1) + 0.\n           GOBACK RETURNING L.\n";
      hook_op = "N(1)";
      hook_src = hook_use "N(1)";
      datum = unused_datum_arg;
      expect = Int;
    };
    {
      name = "unknown-corresponding-bytes";
      ws =
        "       01 SRCG.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 DSTG.\n          05 N PIC 9(3) VALUE 42.\n"
        ^ ws_hd;
      linkage = no_linkage;
      body =
        "           MOVE CORRESPONDING SRCG TO DSTG.\n           GOBACK RETURNING N OF DSTG.\n";
      hook_op = "N OF DSTG";
      hook_src = hook_use "N OF DSTG";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-qualified-set-bytes";
      ws =
        "       01 G1.\n          05 SRC PIC 9(3) VALUE 42.\n       01 G2.\n          05 SRC PIC X(5) VALUE \"A,BXY\".\n       01 N PIC 9(3).\n"
        ^ ws_hd;
      linkage = no_linkage;
      body = "           SET N TO SRC OF G2.\n           GOBACK RETURNING N.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = unused_datum_arg;
      expect = Unknown;
    };
    {
      name = "unknown-matching-raw";
      ws = "       01 U.\n" ^ ws_hd;
      linkage = linkage_match_datum;
      body =
        "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (U)\n                   GOBACK RETURNING U\n               WHEN OTHER GOBACK RETURNING 0\n           END-EVALUATE.\n";
      hook_op = "U";
      hook_src = hook_use "U";
      datum = datum_match_bytes;
      expect = Unknown;
    };
    {
      name = "linkage-raw-canary";
      ws = "       01 L PIC 9(3).\n" ^ ws_hd;
      linkage = linkage_input_n;
      body = "           GOBACK RETURNING INPUT-N.\n";
      hook_op = "INPUT-N";
      hook_src = hook_use "INPUT-N";
      datum = datum_input_n_42;
      expect = NotInt;
    };
  ]

let fault_cases =
  [
    {
      name = "link-int-wrong-bytes";
      ws = "       01 L PIC 9(3).\n" ^ ws_hd;
      linkage = linkage_input_n;
      body =
        "           COMPUTE L = INPUT-N + 0.\n           GOBACK RETURNING L.\n";
      hook_op = "INPUT-N";
      hook_src = hook_use "INPUT-N";
      datum = datum_input_n_bytes;
      expect = Fault;
    };
    {
      name = "link-int-wrong-list";
      ws = "       01 L PIC 9(3).\n" ^ ws_hd;
      linkage = linkage_input_n;
      body =
        "           COMPUTE L = INPUT-N + 0.\n           GOBACK RETURNING L.\n";
      hook_op = "INPUT-N";
      hook_src = hook_use "INPUT-N";
      datum = datum_input_n_list;
      expect = Fault;
    };
    {
      name = "link-bytes-wrong-int";
      ws = "       01 L PIC 9(3).\n" ^ ws_hd;
      linkage = linkage_input_x;
      body =
        "           COMPUTE L = FUNCTION LENGTH-BYTESTRING(INPUT-X).\n           GOBACK RETURNING L.\n";
      hook_op = "INPUT-X";
      hook_src = hook_use "INPUT-X";
      datum = datum_input_x_int;
      expect = Fault;
    };
    {
      name = "match-int-wrong-shape";
      ws = "       01 N PIC 9(3).\n" ^ ws_l ^ ws_hd;
      linkage = linkage_match_datum;
      body =
        "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (N)\n                   COMPUTE L = N + 0\n                   GOBACK RETURNING L\n               WHEN OTHER GOBACK RETURNING 0\n           END-EVALUATE.\n";
      hook_op = "N";
      hook_src = hook_use "N";
      datum = datum_match_bytes;
      expect = Fault;
    };
    {
      name = "match-bytes-wrong-shape";
      ws = "       01 X PIC X(3).\n" ^ ws_l ^ ws_hd;
      linkage = linkage_match_datum;
      body =
        "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (X)\n                   COMPUTE L = FUNCTION LENGTH-BYTESTRING(X)\n                   GOBACK RETURNING L\n               WHEN OTHER GOBACK RETURNING 0\n           END-EVALUATE.\n";
      hook_op = "X";
      hook_src = hook_use "X";
      datum = datum_match_int42;
      expect = Fault;
    };
  ]

(** Assert a refused case: the program must fail to compile with
    the pinned refusal code. Round 9: unsubscripted single-binding
    table reads/writes refuse CBL-62 (user decision 2026-10-27) —
    including the hook paragraph's own observing read. *)
let test_refused_assert c code rc combined =
  assert_bool
    (c.name ^ ": expected a refusal, but compiled clean")
    (rc <> 0);
  assert_bool
    (Printf.sprintf "%s: expected a [%s] refusal, got: %s" c.name code
       (String.trim combined))
    (has ("[" ^ code ^ "]") combined)

let test_one_compiled c combined uplc hook_lines =
  require_pluc ();
  assert_bool
    (Printf.sprintf "%s: no hook line for %s (output: %s)" c.name c.hook_op
       (String.trim combined))
    (hook_lines <> []);
  let hook_want =
    match c.expect with
    | NotInt -> Int
    | Fault -> (
        (* A wrong-shape datum faults at the lowering's own read
           conversion, AFTER the classifier has answered: the hook
           still carries the typed answer. *)
        match c.name with
        | "link-int-wrong-bytes" | "link-int-wrong-list"
        | "match-int-wrong-shape" ->
            Int
        | "link-bytes-wrong-int" | "match-bytes-wrong-shape" -> Bytes
        | _ ->
            assert_failure
              (c.name ^ ": Fault case with no pinned hook answer"))
    | other -> other
  in
  List.iter
    (fun (_, kind) ->
      assert_equal ~msg:(c.name ^ ": hook kind") ~printer:(fun s -> s)
        (string_of_answer hook_want)
        kind)
    hook_lines;
  (match hook_want with
  | Int -> incr n_int
  | Bytes -> incr n_bytes
  | Bool -> incr n_bool
  | List -> incr n_list
  | Unknown -> incr n_unknown
  | NotInt | Fault | Refused _ -> ());
  match uplc with
  | None -> assert_failure (c.name ^ ": HEAD compile produced no UPLC")
  | Some uplc_text ->
      let outcome = eval_uplc uplc_text c.datum in
      assert_bool
        (Printf.sprintf "%s: expected %s, got status %d output %s" c.name
           (agree_desc (eval_want c))
           (fst outcome)
           (snd outcome |> String.trim))
        (agree (eval_want c) outcome)

let test_one (c : api_case) _ =
  require_pluc ();
  let source =
    prog ~id:"APICONF" ~ws:c.ws ~linkage:c.linkage ~hook_src:c.hook_src
      c.body
  in
  let rc, combined, uplc, hook_lines =
    compile_head ~label:c.name ~source ~hook_op:c.hook_op
  in
  match c.expect with
  | Refused code -> test_refused_assert c code rc combined
  | _ ->
      assert_equal ~msg:(c.name ^ ": HEAD compile rc")
        ~printer:string_of_int 0 rc;
      test_one_compiled c combined uplc hook_lines

(** Pinned hook-answer totals: 17 Int + 10 Bytes + 2 Bool + 2 List
    + 16 Unknown case answers, plus the 5 hook observations whose
    programs fault or go raw after the classifier has answered
    (link-int-wrong-bytes/list, match-int-wrong-shape,
    link-bytes-wrong-int, match-bytes-wrong-shape, and the
    linkage-raw-canary): Int 17+4 = 21, Bytes 10+2 = 12.
    Round 9: the 2 List cases (list-table9/tablex) and 3 Unknown
    cases (table-scalar-42/true/abc) now refuse CBL-62 (lane 29,
    user decision 2026-10-27) instead of observing — List 2-2 = 0,
    Unknown 16-3 = 13.
    Round 11 (B2): 5 List positives (list-length-table9/tablex,
    list-length-g1col9/g1colx, list-nulllist-table9) observe whole
    tables where they are legal at MAIN — List 0+5 = 5. The former
    unknown-element (literal-subscript N(1)) now observes Int per
    the B2 subscripted-element rule — Int 21+1 = 22,
    Unknown 13-1 = 12.
    Lane 36 round 4: bytes-move now refuses lane-36 CBL-68 (1-byte
    MOVE into PIC X(5)) instead of observing — Bytes 12-1 = 11. *)
let test_counts _ =
  assert_equal ~msg:"Int count" ~printer:string_of_int 22 !n_int;
  assert_equal ~msg:"Bytes count" ~printer:string_of_int 11 !n_bytes;
  assert_equal ~msg:"Bool count" ~printer:string_of_int 2 !n_bool;
  assert_equal ~msg:"List count" ~printer:string_of_int 5 !n_list;
  assert_equal ~msg:"Unknown count" ~printer:string_of_int 12 !n_unknown

let suite =
  "lane37_api_conformance"
  >::: (List.map
          (fun (c : api_case) -> c.name >:: test_one c)
          (int_cases @ bytes_cases @ bool_cases @ list_cases
         @ unknown_cases @ fault_cases)
       @ [ "counts" >:: test_counts ])

let () = run_test_tt_main suite

