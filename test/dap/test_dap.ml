(** End-to-end DAP transcript tests for [cabol-dap] across all seven
    CABOL-family languages.

    Spawns the real [cabol-dap] executable (path via [CABOL_DAP_EXE],
    set by the dune stanza) and speaks authentic Content-Length framed
    DAP over its stdio pipes: initialize -> launch (stopOnEntry) ->
    initialized -> setBreakpoints -> configurationDone -> entry stop ->
    continue to breakpoint -> threads/stackTrace/scopes/variables
    (Locals + ExBudget) -> evaluate ($cpu, a local) -> next/stepIn
    (positive ExBudget deltas) -> stepOut -> continue to
    terminated+exited -> disconnect. *)

open OUnit2

(* ── Fixtures (contents pinned to probed -O1 source-mapped lines) ───── *)

type lang = {
  id : string;
  file_name : string;
  source : string;
  bp_line : int;
  unchecked : string list;
  datum : string;
  redeemer : string;
}

let join_lines ls = String.concat "\n" ls ^ "\n"

let cabol_source =
  join_lines
    [
      "       IDENTIFICATION DIVISION.";
      "       CONTRACT-ID. DAP-ACCEPT2.";
      "       SCRIPT-PURPOSE. SPENDING.";
      "       ENVIRONMENT DIVISION.";
      "       CONFIGURATION SECTION.";
      "       COMPILER-TARGET. CARDANO-UPLC-V3.";
      "       DATA DIVISION.";
      "       WORKING-STORAGE SECTION.";
      "       01 TOTAL-PRICE PIC 9(10).";
      "       LINKAGE SECTION.";
      "       01 SCRIPT-CONTEXT.";
      "       05 SPEND-TRANSACTION.";
      "          10 FILLER          PIC X(1).";
      "       05 SPEND-REDEEMER.";
      "          10 FILLER          PIC X(1).";
      "       05 SCRIPT-INFO.";
      "       10 SPEND-DATUM.";
      "          15 FILLER          PIC X(1).";
      "       PROCEDURE DIVISION.";
      "       MAIN-LOGIC.";
      "           COMPUTE TOTAL-PRICE = 40 + 2";
      "           IF TOTAL-PRICE IS GREATER THAN 1";
      "               ACCEPT";
      "           END-IF";
      "           REJECT BECAUSE \"x\".";
      "       END CONTRACT DAP-ACCEPT2.";
    ]

let pascard_source =
  join_lines
    [
      "program ProbePas;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "function IsBig(x: Integer): Boolean;";
      "var";
      "  Y: Integer;";
      "begin";
      "  Y := x;";
      "  IsBig := Y >= 1";
      "end;";
      "begin";
      "  require(IsBig(1));";
      "  accept";
      "end.";
    ]

let adabasic_source =
  join_lines
    [
      "CONTRACT ProbeBas";
      "TARGET Cardano.PlutusV3";
      "FUNCTION IsBig(X AS Integer) AS Boolean";
      "  DIM Y AS Integer = X";
      "  RETURN Y >= 1";
      "END FUNCTION";
      "VALIDATOR Main SPENDING CONTEXT Ctx";
      "  REQUIRE IsBig(1)";
      "  ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
    ]

let cardalog_source =
  join_lines
    [
      ":- module(probe, [spend/1]).";
      ":- use_module(cardano_plutus_v3).";
      "";
      "spend(script_context(Tx, _, spending_script(_, _))) :-";
      "    X is 1 + 1,";
      "    X =:= 2.";
    ]

let karda_source =
  join_lines
    [
      "imports:`PlutusV3;";
      "accept: {[tx] 1b};";
      "validator: PlutusV3.validator[accept];";
      "PlutusV3.export[`validator; validator];";
    ]

(* CardaQL: bp on the ASSERT predicate line (4), probed against the
   real cabol-dap source-map/span resolution. *)
let cardaql_source =
  join_lines
    [
      "TARGET CARDANO_UPLC_V3;";
      "CREATE VALIDATOR FeeGuard (SPENDING) AS";
      "  ASSERT fee_positive:";
      "    tx_info.fee > 0;";
    ]

(* uplC: bp on the return line (4), probed against the real cabol-dap
   source-map/span resolution. *)
let uplc_source =
  join_lines
    [
      "[[plutus::validator(spending)]]";
      "bool fee_guard(const ScriptContext *ctx, data_t datum, data_t redeemer) {";
      "    int total = 40 + 2;";
      "    return total == 42;";
      "}";
    ]

let spada_source =
  join_lines
    [
      "package Probe is";
      "   type Datum_Rec is record";
      "      Owner : Pub_Key_Hash;";
      "      Amount : Lovelace;";
      "   end record with Plutus_Tag => 0;";
      "   function Validate (Datum : in Opaque_Data; Redeemer : in Opaque_Data)";
      "     return Boolean";
      "     with Global => (Input => (Tx_Signatories)),";
      "          Depends => (Validate'Result => Tx_Signatories, null => Datum, null => Redeemer),";
      "          Validator_Entry => (Purpose => Spending);";
      "end Probe;";
      "package body Probe is";
      "   function Validate (Datum : in Opaque_Data; Redeemer : in Opaque_Data)";
      "     return Boolean is";
      "   begin";
      "      return Signed_By (Hex (\"070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3\"));";
      "   end Validate;";
      "end Probe;";
    ]

let forthano_source =
  join_lines
    [
      "\\ Vesting: beneficiary signed and starts after deadline.";
      "RECORD VESTING-DATUM 0 BENEFICIARY:PKH DEADLINE:POSIX END";
      "";
      ": VALIDATE ( vesting-datum data -- bool )";
      "  DROP";
      "  DUP >BENEFICIARY SIGNED-BY?";
      "  SWAP >DEADLINE STARTS-AFTER?";
      "  AND ;";
      "ENTRY SPENDING VALIDATE";
    ]

let lamada_source =
  join_lines
    [
      ";; Vesting probe.";
      "(module vesting";
      "  (define-record vesting-datum 0";
      "    (beneficiary pkh) (deadline posix-time))";
      "  (define-validator vesting spending";
      "    ((datum vesting-datum) (redeemer data))";
      "    (require! (signed-by? (vesting-datum-beneficiary datum)) \
       \"signatory missing\")";
      "    (starts-after? (vesting-datum-deadline datum))))";
    ]

let linada_source =
  join_lines
    [
      "// Vesting probe.";
      "validator Vesting {";
      "  datum record VestingDatum @0 {";
      "    beneficiary: Pkh,";
      "    deadline: PosixTime";
      "  }";
      "  redeemer opaque OpaqueRedeemer;";
      "  spending validate(own: OwnInput, datum: VestingDatum, \
       redeemer: OpaqueRedeemer) -> Bool {";
      "    if tx.starts_strictly_after(datum.deadline) {";
      "      authorize_spend(own, datum.beneficiary);";
      "      return true;";
      "    } else {";
      "      reject(own, \"vesting conditions not met\");";
      "    }";
      "  }";
      "}";
    ]

let obj_uplc_source =
  join_lines
    [
      "// Vesting probe.";
      "@record VestingDatum { Pkh beneficiary; PosixTime deadline; }";
      "@opaque OpaqueRedeemer;";
      "@validator(spending) Vesting";
      "@implementation Vesting";
      "- (Bool)validate:(VestingDatum)datum redeeming:(OpaqueRedeemer)redeemer {";
      "  TxInfo tx = [self txInfo];";
      "  if ([tx validityStartsAfter:datum.deadline]) {";
      "    require([tx isSignedBy:datum.beneficiary]);";
      "    return true;";
      "  }";
      "  return false;";
      "}";
      "@end";
    ]

let adatalk_source =
  join_lines
    [
      "\"Vesting probe.\"";
      "Validator subclass: #Vesting";
      "    instanceVariableNames: ''";
      "    classVariableNames: ''";
      "    poolDictionaries: ''";
      "    category: 'AdaTalk-Examples'!";
      "";
      "!Vesting methodsFor: 'validation'!";
      "validate: datum redeeming: redeemer";
      "    | tx |";
      "    tx := self txInfo.";
      "    ^ (tx signatories includes: datum beneficiary)";
      "        and: [ tx validityRange startsStrictlyAfter: datum deadline ]";
      "! !";
      "";
      "!Vesting methodsFor: 'datum'";
      "!";
      "datumSpec";
      "    ^ (RecordSpec named: #VestingDatum tag: 0)";
      "        field: #beneficiary type: #Pkh;";
      "        field: #deadline type: #PosixTime;";
      "        yourself";
      "!";
      "redeemerSpec";
      "    ^ OpaqueSpec named: #VestingRedeemer; yourself";
      "! !";
    ]

let langs =
  [
    {
      id = "cabol";
      file_name = "accept.cabol";
      source = cabol_source;
      bp_line = 21;
      unchecked = [ "ledger-context" ];
      datum = "d87980";
      redeemer = "00";
    };
    {
      id = "pascard";
      file_name = "accept.pascard";
      source = pascard_source;
      bp_line = 13;
      unchecked = [];
      datum = "d87980";
      redeemer = "00";
    };
    {
      id = "adabasic";
      file_name = "accept.abas";
      source = adabasic_source;
      bp_line = 8;
      unchecked = [];
      datum = "d87980";
      redeemer = "00";
    };
    {
      id = "cardalog";
      file_name = "accept.clog";
      source = cardalog_source;
      bp_line = 5;
      unchecked = [];
      datum = "d87980";
      redeemer = "00";
    };
    {
      id = "karda";
      file_name = "accept.karda";
      source = karda_source;
      bp_line = 2;
      unchecked = [];
      datum = "d87980";
      redeemer = "00";
    };
    {
      id = "cardaql";
      file_name = "accept.upql";
      source = cardaql_source;
      bp_line = 4;
      unchecked = [];
      datum = "d87980";
      redeemer = "00";
    };
    {
      id = "uplc-c";
      file_name = "accept.upc";
      source = uplc_source;
      bp_line = 4;
      unchecked = [];
      datum = "d87980";
      redeemer = "00";
    };
    {
      id = "spada";
      file_name = "accept.ada";
      source = spada_source;
      bp_line = 16;
      unchecked = [];
      datum = "d87980";
      redeemer = "00";
    };
    {
      id = "forthano";
      file_name = "accept.4th";
      source = forthano_source;
      bp_line = 7;
      unchecked = [];
      datum = "d87982581c82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b1903e8";
      redeemer = "d87980";
    };
    {
      id = "lamada";
      file_name = "accept.lama";
      source = lamada_source;
      bp_line = 7;
      unchecked = [];
      datum = "d87982581c82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b1903e8";
      redeemer = "d87980";
    };
    {
      id = "linada";
      file_name = "accept.lina";
      source = linada_source;
      bp_line = 8;
      unchecked = [];
      datum = "d87982581c82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b1903e8";
      redeemer = "d87980";
    };
    {
      id = "adatalk";
      file_name = "accept.atalk";
      source = adatalk_source;
      bp_line = 12;
      unchecked = [];
      datum = "d87982581c82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b1903e8";
      redeemer = "d87980";
    };
    {
      id = "obj-uplc";
      file_name = "accept.m";
      source = obj_uplc_source;
      bp_line = 8;
      unchecked = [];
      datum = "d87982581c82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b1903e8";
      redeemer = "d87980";
    };
  ]

(* ── DAP client over stdio pipes ─────────────────────────────────────── *)

let exe_path () =
  match Sys.getenv_opt "CABOL_DAP_EXE" with
  | Some p -> if Filename.is_relative p then Filename.concat (Sys.getcwd ()) p else p
  | None ->
      Filename.concat (Filename.dirname Sys.executable_name)
        "../../src/dap/cabol_dap_main.exe"
      |> fun p ->
      if Filename.is_relative p then Filename.concat (Sys.getcwd ()) p else p

type client = {
  ic : in_channel;
  oc : out_channel;
  ec : in_channel;
  mutable seq : int;
  queue : (string * Yojson.Safe.t) list ref;
      (** (event name, body) arrived but not yet consumed *)
  seen : string list ref;
}

let spawn () =
  let cmd = Filename.quote_command (exe_path ()) [] ^ " 2>/dev/null" in
  let ic, oc, ec = Unix.open_process_full cmd (Unix.environment ()) in
  { ic; oc; ec; seq = 0; queue = ref []; seen = ref [] }

let close_client c =
  let status =
    try Unix.close_process_full (c.ic, c.oc, c.ec)
    with _ -> Unix.WEXITED 0
  in
  match status with Unix.WEXITED 0 -> () | _ -> ()

let read_message c : Yojson.Safe.t =
  let len = ref None in
  let rec headers () =
    match input_line c.ic with
    | line ->
        let line =
          if String.length line > 0 && line.[String.length line - 1] = '\r' then
            String.sub line 0 (String.length line - 1)
          else line
        in
        if line = "" then ()
        else begin
          (match String.split_on_char ':' line with
           | k :: v :: _ ->
               if String.lowercase_ascii (String.trim k) = "content-length" then
                 len := Some (int_of_string (String.trim v))
           | _ -> ());
          headers ()
        end
  in
  (try headers ()
   with End_of_file ->
     assert_failure "cabol-dap closed the stream mid-transcript");
  let n = Option.value !len ~default:0 in
  let buf = Bytes.create n in
  (try really_input c.ic buf 0 n
   with End_of_file -> assert_failure "cabol-dap closed the stream mid-message");
  Yojson.Safe.from_string (Bytes.to_string buf)

let jget name = function `Assoc f -> List.assoc_opt name f | _ -> None
let jstring name j = match jget name j with Some (`String s) -> Some s | _ -> None
let jint name j = match jget name j with Some (`Int i) -> Some i | _ -> None
let jbool name j = match jget name j with Some (`Bool b) -> Some b | _ -> None

let record c msg =
  match jstring "event" msg with
  | Some name ->
      c.seen := name :: !(c.seen);
      let body = match jget "body" msg with Some b -> b | None -> `Null in
      c.queue := !(c.queue) @ [ (name, body) ]
  | None -> ()

let send c command arguments : Yojson.Safe.t =
  c.seq <- c.seq + 1;
  let seq = c.seq in
  let msg =
    `Assoc
      [
        ("seq", `Int seq);
        ("type", `String "request");
        ("command", `String command);
        ("arguments", arguments);
      ]
  in
  let body = Yojson.Safe.to_string msg in
  output_string c.oc
    (Printf.sprintf "Content-Length: %d\r\n\r\n%s" (String.length body) body);
  flush c.oc;
  let rec loop () =
    let m = read_message c in
    match jstring "type" m with
    | Some "response" when jint "request_seq" m = Some seq -> m
    | Some "event" ->
        record c m;
        loop ()
    | _ -> loop ()
  in
  loop ()

let take_event c name : Yojson.Safe.t option =
  let rec split acc = function
    | [] -> None
    | (n, b) :: rest ->
        if n = name then begin
          c.queue := List.rev acc @ rest;
          Some b
        end
        else split ((n, b) :: acc) rest
  in
  split [] !(c.queue)

let wait_event c name : Yojson.Safe.t =
  match take_event c name with
  | Some b -> b
  | None ->
      let rec loop budget =
        if budget <= 0 then assert_failure ("timeout waiting for event " ^ name);
        let m = read_message c in
        record c m;
        (match take_event c name with Some b -> b | None -> loop (budget - 1))
      in
      loop 200

let seen_event c name = List.mem name !(c.seen)

(* Await the next stopped/terminated event, consuming output events. *)
let await_stop c : [ `Stopped of string | `Terminated ] =
  match take_event c "terminated" with
  | Some _ -> `Terminated
  | None -> (
      match take_event c "stopped" with
      | Some body ->
          `Stopped (Option.value (jstring "reason" body) ~default:"")
      | None ->
          let rec loop budget =
            if budget <= 0 then assert_failure "timeout waiting for stopped/terminated";
            let m = read_message c in
            record c m;
            match take_event c "terminated" with
            | Some _ -> `Terminated
            | None -> (
                match take_event c "stopped" with
                | Some body ->
                    `Stopped (Option.value (jstring "reason" body) ~default:"")
                | None -> loop (budget - 1))
          in
          loop 200)

let body_of resp = Option.value (jget "body" resp) ~default:`Null
let assert_success name resp =
  assert_bool (name ^ " must succeed") (jbool "success" resp = Some true);
  body_of resp

(* ── Fixture trees ───────────────────────────────────────────────────── *)

let counter = ref 0

let write_file path contents =
  let oc = open_out path in
  output_string oc contents;
  close_out oc

let with_client (l : lang) (body : client -> string -> unit) =
  incr counter;
  let root =
    Filename.concat (Sys.getcwd ())
      (Printf.sprintf "dap-test-%s-%d-%d.d" l.id (Unix.getpid ()) !counter)
  in
  let rec remove_tree path =
    (try
       Array.iter
         (fun e ->
           let p = Filename.concat path e in
           match (try Some (Unix.lstat p) with _ -> None) with
           | Some { Unix.st_kind = Unix.S_DIR; _ } -> remove_tree p
           | Some _ -> (try Sys.remove p with _ -> ())
           | None -> ())
         (Sys.readdir path)
     with _ -> ());
    try Unix.rmdir path with _ -> ()
  in
  Fun.protect ~finally:(fun () -> remove_tree root) (fun () ->
      (try remove_tree root with _ -> ());
      Unix.mkdir root 0o755;
      let file = Filename.concat root l.file_name in
      write_file file l.source;
      let c = spawn () in
      Fun.protect
        ~finally:(fun () ->
          (try ignore (send c "disconnect" (`Assoc [])) with _ -> ());
          close_client c)
        (fun () -> body c file))

let var_value name vars =
  match
    List.find_opt (fun v -> jstring "name" v = Some name) vars
  with
  | Some v -> (
      match jstring "value" v with
      | Some s -> (
          try Some (int_of_string s)
          with _ -> (
            (* values like "688100" parse; others have prefixes *)
            let rec digits i =
              if i < String.length s && s.[i] >= '0' && s.[i] <= '9' then
                digits (i + 1)
              else i
            in
            let n = digits 0 in
            if n = 0 then None else Some (int_of_string (String.sub s 0 n))))
      | None -> None)
  | None -> None

let int_of_value_string s =
  let rec go i acc =
    if i >= String.length s then acc
    else if s.[i] >= '0' && s.[i] <= '9' then
      go (i + 1) ((acc * 10) + (Char.code s.[i] - Char.code '0'))
    else acc
  in
  go 0 0

let budget_vars c ~frame_ref =
  let body =
    assert_success "variables(ExBudget)"
      (send c "variables"
         (`Assoc [ ("variablesReference", `Int frame_ref) ]))
  in
  match jget "variables" body with Some (`List vs) -> vs | _ -> []

let transcript (l : lang) _ctxt =
  with_client l (fun c file ->
      (* initialize *)
      let init =
        assert_success "initialize"
          (send c "initialize"
             (`Assoc
                [
                  ( "adapterID", `String "cabol" );
                  ("pathFormat", `String "path");
                ]))
      in
      assert_bool "supportsConfigurationDoneRequest"
        (jbool "supportsConfigurationDoneRequest" init = Some true);
      (* launch (stopOnEntry) *)
      let launch_args =
        [
          ("program", `String file);
          ("datum", `String l.datum);
          ("redeemer", `String l.redeemer);
          ("optLevel", `Int 1);
          ("stopOnEntry", `Bool true);
        ]
      in
      let launch_args =
        match l.unchecked with
        | [] -> launch_args
        | u ->
            launch_args
            @ [ ("unchecked", `List (List.map (fun s -> `String s) u)) ]
      in
      ignore (assert_success "launch" (send c "launch" (`Assoc launch_args)));
      (* initialized event (arrives interleaved; queued by send) *)
      let _ = wait_event c "initialized" in
      (* setBreakpoints on a realistic executable line *)
      let bp_body =
        assert_success "setBreakpoints"
          (send c "setBreakpoints"
             (`Assoc
                [
                  ("source", `Assoc [ ("path", `String file) ]);
                  ("breakpoints", `List [ `Assoc [ ("line", `Int l.bp_line) ] ]);
                ]))
      in
      (match jget "breakpoints" bp_body with
      | Some (`List [ bp ]) ->
          assert_bool "breakpoint verified" (jbool "verified" bp = Some true);
          assert_equal ~printer:string_of_int l.bp_line
            (Option.value (jint "line" bp) ~default:(-1))
      | _ -> assert_failure "expected one breakpoint result");
      (* configurationDone -> entry stop *)
      ignore
        (assert_success "configurationDone"
           (send c "configurationDone" (`Assoc [])));
      (match await_stop c with
      | `Stopped "entry" -> ()
      | `Stopped r -> assert_failure ("expected entry stop, got " ^ r)
      | `Terminated -> assert_failure "terminated before entry stop");
      (* continue -> breakpoint stop *)
      ignore
        (assert_success "continue"
           (send c "continue" (`Assoc [ ("threadId", `Int 1) ])));
      (match await_stop c with
      | `Stopped "breakpoint" -> ()
      | `Stopped r -> assert_failure ("expected breakpoint stop, got " ^ r)
      | `Terminated -> assert_failure "terminated before breakpoint hit");
      (* threads / stackTrace *)
      let threads =
        assert_success "threads" (send c "threads" (`Assoc []))
      in
      (match jget "threads" threads with
      | Some (`List [ t ]) ->
          assert_equal ~printer:string_of_int 1
            (Option.value (jint "id" t) ~default:0)
      | _ -> assert_failure "expected one thread");
      let st_body =
        assert_success "stackTrace"
          (send c "stackTrace" (`Assoc [ ("threadId", `Int 1) ]))
      in
      let frame_id, frame_line =
        match jget "stackFrames" st_body with
        | Some (`List (f :: _)) ->
            ( Option.value (jint "id" f) ~default:1,
              Option.value (jint "line" f) ~default:0 )
        | _ -> assert_failure "expected at least one stack frame"
      in
      assert_bool "stack frame line is valid" (frame_line >= 1);
      assert_equal
        ~msg:(Printf.sprintf "top frame at breakpoint line %d" l.bp_line)
        ~printer:string_of_int l.bp_line frame_line;
      (* scopes: Locals + ExBudget *)
      let scopes_body =
        assert_success "scopes"
          (send c "scopes" (`Assoc [ ("frameId", `Int frame_id) ]))
      in
      let scope_ref name =
        match jget "scopes" scopes_body with
        | Some (`List scopes) ->
            List.find_map
              (fun s ->
                if jstring "name" s = Some name then jint "variablesReference" s
                else None)
              scopes
        | _ -> None
      in
      let locals_ref =
        match scope_ref "Locals" with
        | Some r -> r
        | None -> assert_failure "missing Locals scope"
      in
      let budget_ref =
        match scope_ref "ExBudget" with
        | Some r -> r
        | None -> assert_failure "missing ExBudget scope"
      in
      (* variables: Locals *)
      let locals_body =
        assert_success "variables(Locals)"
          (send c "variables"
             (`Assoc [ ("variablesReference", `Int locals_ref) ]))
      in
      let locals =
        match jget "variables" locals_body with Some (`List vs) -> vs | _ -> []
      in
      assert_bool "Locals has bindings at the breakpoint"
        (List.length locals > 0);
      (* variables: ExBudget with CPU/Mem fields *)
      let bvars = budget_vars c ~frame_ref:budget_ref in
      let cpu0 = var_value "cpu" bvars in
      let mem0 = var_value "mem" bvars in
      assert_bool "ExBudget cpu present and positive"
        (match cpu0 with Some n -> n > 0 | None -> false);
      assert_bool "ExBudget mem present and positive"
        (match mem0 with Some n -> n > 0 | None -> false);
      (* evaluate $cpu and a local *)
      let eval_body =
        assert_success "evaluate $cpu"
          (send c "evaluate"
             (`Assoc
                [
                  ("expression", `String "$cpu");
                  ("frameId", `Int frame_id);
                ]))
      in
      (match jstring "result" eval_body with
      | Some s -> assert_bool "evaluate $cpu positive" (int_of_value_string s > 0)
      | None -> assert_failure "evaluate $cpu has no result");
      (match locals with
      | first :: _ -> (
          let vname = Option.value (jstring "name" first) ~default:"" in
          let eb =
            assert_success "evaluate local"
              (send c "evaluate"
                 (`Assoc
                    [
                      ("expression", `String vname);
                      ("frameId", `Int frame_id);
                    ]))
          in
          assert_bool "evaluate local returns a result"
            (jstring "result" eb <> None))
      | [] -> assert_failure "no locals to evaluate");
      (* next: positive ExBudget delta (or termination on short bodies) *)
      let step_and_check_delta label cmd =
        ignore
          (assert_success label
             (send c cmd (`Assoc [ ("threadId", `Int 1) ])));
        match await_stop c with
        | `Terminated -> `Terminated
        | `Stopped _ ->
            let vs = budget_vars c ~frame_ref:budget_ref in
            let dcpu = var_value "delta_cpu" vs in
            let dmem = var_value "delta_mem" vs in
            assert_bool (label ^ " delta_cpu positive")
              (match dcpu with Some n -> n > 0 | None -> false);
            assert_bool (label ^ " delta_mem positive")
              (match dmem with Some n -> n > 0 | None -> false);
            `Stopped
      in
      let state1 = step_and_check_delta "next" "next" in
      let state2 =
        if state1 = `Terminated then `Terminated
        else step_and_check_delta "stepIn" "stepIn"
      in
      let _state3 =
        if state2 = `Terminated then `Terminated
        else step_and_check_delta "stepOut" "stepOut"
      in
      (* continue to clean termination *)
      let rec finish tries =
        if tries <= 0 then assert_failure "did not terminate within 8 continues";
        if seen_event c "terminated" then ()
        else begin
          ignore
            (assert_success "continue(final)"
               (send c "continue" (`Assoc [ ("threadId", `Int 1) ])));
          (match await_stop c with
          | `Terminated -> ()
          | `Stopped _ -> finish (tries - 1))
        end
      in
      finish 8;
      assert_bool "terminated event seen" (seen_event c "terminated");
      assert_bool "exited event seen" (seen_event c "exited"))

let tests =
  List.concat_map
    (fun l ->
      [ (l.id ^ " DAP transcript") >:: (transcript l) ])
    langs

let () =
  ignore (Unix.alarm 600);
  run_test_tt_main ("dap" >::: tests)
