(** Lane 59 C1: WORKING-STORAGE scalars are not Data-bound.

    A WORKING-STORAGE leaf scalar binds a raw UPLC scalar at init
    (bytestring or integer — never Data), even when declared
    [USAGE BYTE-STRING] (which parses to the shared [Data] usage).
    The pre-pass registered every [USAGE DATA] name as Data-bound, so
    operand lifting passed such scalars raw into Data positions and
    [equalsData] faulted `Type mismatch: Expected data constant'
    (CU-129's value-of-mint-asset token-name key: every
    policy-matching mint faulted, so no mint or burn could accept).
    The fix leaves WS leaf scalars unmarked so lifting wraps them;
    WS tables (List Data init), all LINKAGE reads, CURRENT-* and
    CALL-assigned Data names keep the pass-through.

    Each cell compiles with HEAD (CABOL_REVIEW_CLI) at -O 1 and default
    and evaluates with pluc under a ledger-shaped minting context;
    MAIN (CABOL_CBL59_MAIN, the pre-fix exe) outcomes are recorded
    alongside and never gate HEAD. The MAIN exe resolves via
    test/ref_exe.ml ($CABOL_CBL59_MAIN override, else the `make
    reference-exes` cache), failing closed without either. Run with
    CABOL_REVIEW_CLI and pluc on PATH. *)

open OUnit2

let head_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

(** MAIN exe: the pre-fix compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_CBL59_MAIN override, else the `make
    reference-exes` cache). *)
let main_exe = Ref_exe.resolve Ref_exe.Cbl59_main

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith "reg_ws_databind_lift requires pluc on PATH"

let require_head () =
  match head_exe with
  | None -> failwith "reg_ws_databind_lift requires CABOL_REVIEW_CLI (HEAD exe)"
  | Some exe -> exe

let policy = String.make 56 'a'
let myield = "4d5949454c44"
let other_name = "4f54484552"
let other_policy = String.make 56 'b'
let z32 = String.make 64 '0'

let interval =
  "Constr 0 [Constr 0 [Constr 0 [], Constr 0 []], \
   Constr 0 [Constr 2 [], Constr 0 []]]"

let txinfo mint =
  Printf.sprintf
    "Constr 0 [List [], List [], List [], I 200000, %s, List [], Map [], \
     %s, List [], Map [], Map [], B #%s, Map [], List [], Constr 1 [], \
     Constr 1 []]"
    mint interval z32

let mint_val pol name qty =
  Printf.sprintf "Map [(B #%s, Map [(B #%s, I %d)])]" pol name qty

let ctx mint =
  Printf.sprintf "(con data (Constr 0 [%s, Constr 0 [], Constr 0 [B #%s]]))"
    (txinfo mint) policy

let datum_hit = ctx (mint_val policy myield 5)
let datum_miss_name = ctx (mint_val policy other_name 5)
let datum_miss_policy = ctx (mint_val other_policy myield 5)

let probe_src =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE-WSLIFT.\n       \
   AUTHOR. \"lane59\".\n       DATE-WRITTEN. \"2026-11-04\".\n       \
   MINTING-POLICY-OF \"TO_BE_FILLED_BY_COMPILER\".\n       SCRIPT-PURPOSE. \
   MINTING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       \
   COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       \
   WORKING-STORAGE SECTION.\n       01 WS-NAME PIC X(6) USAGE BYTE-STRING \
   VALUE x\"4d5949454c44\".\n       01 WS-QTY PIC S9(18) USAGE COMP-5 VALUE \
   0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT USAGE DATA TAG 0.\n          \
   02 TX-INFO USAGE DATA TAG 0.\n             03 FILLER USAGE DATA.\n             \
   03 FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             03 \
   FILLER USAGE DATA.\n             03 MINT-VALUE USAGE DATA MAP-OF \
   BYTESTRING TO DATA.\n             03 FILLER USAGE DATA.\n             03 \
   FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             03 \
   FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             03 \
   FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             03 \
   FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             03 \
   FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n          02 \
   REDEEMER USAGE DATA.\n          02 MINTING-INFO USAGE DATA TAG MINTING.\n             \
   03 POLICY-SYMBOL USAGE DATA.\n       PROCEDURE DIVISION USING \
   SCRIPT-CONTEXT.\n       MAIN-PARA.\n           CALL \
   \"value-of-mint-asset\"\n              USING CURRENT-POLICY-ID WS-NAME\n                 \
   RETURNING WS-QTY\n           IF WS-QTY IS EQUAL TO 0\n              REJECT \
   BECAUSE \"ZERO\"\n           END-IF\n           ACCEPT.\n       END CONTRACT \
   PROBE-WSLIFT.\n"

let replace_all s ~sub ~rep =
  let ls = String.length s and lsub = String.length sub in
  if lsub = 0 then s
  else (
    let buf = Buffer.create (String.length s) in
    let rec go i =
      if i + lsub > ls then Buffer.add_substring buf s i (ls - i)
      else if String.sub s i lsub = sub then (
        Buffer.add_string buf rep;
        go (i + lsub))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents buf)

let first_line s =
  match String.split_on_char '\n' s with h :: _ -> String.trim h | [] -> ""

let compile_path exe path level =
  let out = path ^ ".uplc" in
  let cmd =
    Printf.sprintf "%s compile %s -o %s%s" (Filename.quote exe)
      (Filename.quote path) (Filename.quote out)
      (match level with `O1 -> " -O 1" | `Default -> "")
  in
  let ic = Unix.open_process_in (cmd ^ " 2>&1") in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string buf (input_line ic);
       Buffer.add_char buf '\n'
     done
   with End_of_file -> ());
  let status = Unix.close_process_in ic in
  let rc = match status with Unix.WEXITED n -> n | _ -> 127 in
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
  (try Sys.remove out with Sys_error _ -> ());
  (rc, Buffer.contents buf, uplc)

let eval_uplc uplc_text datum =
  let uplc_path = Filename.temp_file "wslift_eval_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc_text);
      let cmd =
        Printf.sprintf "pluc --timeout 60 %s --arg '%s' 2>&1"
          (Filename.quote uplc_path) datum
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
      let rc = match status with Unix.WEXITED n -> n | _ -> 127 in
      (rc, Buffer.contents buf))

let run_exe exe ~label source level datum =
  let path = Filename.temp_file ("wslift_" ^ label) ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let rc, out, uplc = compile_path exe path level in
      let norm = replace_all (first_line out) ~sub:path ~rep:"SRC" in
      match (rc, uplc) with
      | 0, Some u -> (
          let erc, eout = eval_uplc u datum in
          match (erc, first_line eout) with
          | 0, "" -> `Eval "<empty stdout>"
          | _, line -> `Eval line)
      | _ -> `Refuse norm)

let levels = [ (`Default, "default"); (`O1, "o1") ]

let starts_with s ~prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains s ~sub =
  let ls = String.length s and lsub = String.length sub in
  if lsub = 0 then true
  else (
    let rec go i =
      if i + lsub > ls then false
      else if String.sub s i lsub = sub then true
      else go (i + 1)
    in
    go 0)

type outcome =
  | Value of string
  | EvalReject

let check_outcome tag (desc, result) =
  match (desc, result) with
  | Value prefix, `Eval line ->
      assert_bool
        (Printf.sprintf "%s: value %S lacks prefix %S" tag line prefix)
        (starts_with line ~prefix)
  | Value prefix, `Refuse line ->
      assert_failure
        (Printf.sprintf "%s: refused (%s), want value prefix %S" tag line
           prefix)
  | EvalReject, `Eval line ->
      assert_bool
        (Printf.sprintf "%s: eval %S is not a rejection" tag line)
        (contains line ~sub:"Encountered error term")
  | EvalReject, `Refuse line ->
      assert_failure
        (Printf.sprintf "%s: refused at compile (%s), want eval rejection"
           tag line)

let check_cell name ~datum ~head ~main _ =
  require_pluc ();
  let _head = require_head () in
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe _head ~label:(name ^ "-h") probe_src level datum in
      check_outcome ("HEAD " ^ tag) (head, h);
      let m =
        run_exe main_exe ~label:(name ^ "-m") probe_src level datum
      in
      check_outcome ("MAIN " ^ tag) (main, m))
    levels

let accept_unit = Value "(program 1.1.0 (con unit"
let type_fault = Value "Type mismatch: Expected data constant"

let suite =
  "ws-databind-lift"
  >::: [
         (* WS BYTE-STRING key hit: HEAD accepts; MAIN faults. *)
         "hit" >:: check_cell "hit" ~datum:datum_hit ~head:accept_unit
           ~main:type_fault;
         (* WS BYTE-STRING key, name absent: HEAD rejects via ZERO;
            MAIN faults before the zero check. *)
         "miss-name" >:: check_cell "miss-name" ~datum:datum_miss_name
           ~head:EvalReject ~main:type_fault;
         (* Policy absent: both reject via ZERO (outer mismatch never
            reaches the inner key compare). *)
         "miss-policy" >:: check_cell "miss-policy" ~datum:datum_miss_policy
           ~head:EvalReject ~main:EvalReject;
       ]

let () = run_test_tt_main suite
