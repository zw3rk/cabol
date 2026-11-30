(* EP-PASCARD capability 2 — bytes equality (FAM-1 parity row 2).

   Locked [require(ctx.Redeemer = '<msg>');] reads the redeemer as bytes
   (project field 1 out of the context, unBData it with no length gate)
   and compares with PEqualsByteString — the same walk the older route's
   [Context.Redeemer.Message("<msg>")] leg uses (unConstrData the context,
   tail past txinfo, head the redeemer, unBData, PEqualsByteString,
   error reject). A non-bytes redeemer faults in unBData on both routes
   (evaluator reject, fail closed). ['<>'] is the negation; ordering
   comparisons stay integer-only and mixed operands are refused.

   Tests (cells, all through the pinned pluc under direnv):
   + message_accepts_match — the FC02-shaped locked program (message
     equality + SignedBy) accepts the message with the owner present and
     rejects the bad/empty/prefix/suffix messages and the owner-absent
     row (default, -O1).
   + message_twin_agrees — the older-route twin (the verbatim FC02
     original: Message predicate + SignedBy) is retired (located 1:1
     PASC-SURFACE-RETIRED, no artifact, at default and -O1); the locked
     side keeps the whole battery against the expected table.
   + message_nonbytes_reject — int/constr/list/map redeemers reject on
     both routes (fail closed).
   + bytes_not_equal — ['<>'] accepts on mismatch and rejects on match
     (default, -O1; no older-route twin: the older surface has no bytes
     inequality — same prim negated, covered by the ['='] twin).
   − message_ordering_refused / message_mixed_refused /
     message_bad_path_refused — located checker refusals (E008), no
     artifact.
   R message_exemplar — the enrolled FC02 rewrite (locked) keeps the
     battery against the expected table (default, -O1); the verbatim
     original is retired (PASC-SURFACE-RETIRED, no artifact, at default
     and -O1). *)

open OUnit2

module Ctx = Ep_test_context
module U = Cabol_uplc.Uplc_ast

let workspace_root =
  match Sys.getenv_opt "PASCARD_WORKSPACE_ROOT" with
  | Some r when r <> "" -> r
  | _ -> Sys.getcwd ()

let repo_path rel = Filename.concat workspace_root rel

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None -> failwith "PASCARD_PUBLIC_CLI unset — run via @test/pascard/runtest"

let fc02_path =
  repo_path "examples/family/contracts/FC02-hello-owner/pascard/port.pascard"

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i =
    if i + n > m then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

(* Compile [src] with the public CLI at [opt] ("" = default). Returns the
   UPLC text on success, fails the test with the CLI diagnostics. *)
let compile_cli ~label ~opt src =
  let src_path = Filename.temp_file "ep_bytes_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_bytes_uplc" ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let cmd =
        Printf.sprintf "%s compile %s %s -o %s 2>&1" (Filename.quote cli_path)
          (if opt = "" then "" else "-O " ^ opt)
          (Filename.quote src_path) (Filename.quote uplc_path)
      in
      let ic = Unix.open_process_in cmd in
      let log =
        Fun.protect
          ~finally:(fun () -> try ignore (Unix.close_process_in ic) with _ -> ())
          (fun () ->
            let buf = Buffer.create 256 in
            (try
               while true do
                 Buffer.add_channel buf ic 4096
               done
             with End_of_file -> ());
            Buffer.contents buf)
      in
      if Sys.file_exists uplc_path then (
        let uplc = read_file uplc_path in
        (try Sys.remove uplc_path with Sys_error _ -> ());
        uplc)
      else assert_failure (label ^ " did not compile: " ^ log))

(* Retire [src] at the public CLI at [opt] ("" = default): nonzero exit,
   empty stdout, no artifact (including the .uplc.map), and the single
   located 1:1 [PASC-SURFACE-RETIRED] naming the locked form. *)
(* Lane 88 r22: the older-route twin retires — it refuses at default
   and -O1 with no artifact; the locked side keeps its battery. *)
let assert_cli_retired ~label ~opt src =
  let src_path = Filename.temp_file "ep_bytes_ret" ".pascard" in
  let uplc_path = src_path ^ ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove (uplc_path ^ ".map") with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_bytes_ret" ".out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s %s -o %s >%s 2>&1"
             (Filename.quote cli_path)
             (if opt = "" then "" else "-O " ^ opt)
             (Filename.quote src_path) (Filename.quote uplc_path)
             (Filename.quote out_path))
      in
      let log = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      assert_bool (label ^ ": retired must refuse") (status <> 0);
      assert_bool
        (label ^ ": retired code, got: " ^ log)
        (contains log "[PASC-SURFACE-RETIRED]");
      assert_bool (label ^ ": retired located at 1:1, got: " ^ log)
        (contains log ":1:1:");
      assert_bool (label ^ ": retired names the locked form, got: " ^ log)
        (contains log "locked surface");
      assert_bool (label ^ ": no artifact") (not (Sys.file_exists uplc_path));
      assert_bool
        (label ^ ": no artifact map")
        (not (Sys.file_exists (uplc_path ^ ".map"))))

(* Refuse [src] at the public CLI; the stderr must carry [code]. *)
let assert_cli_refuses ~label ~code src =
  let src_path = Filename.temp_file "ep_bytes_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_bytes_neg" ".out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s >%s 2>&1" (Filename.quote cli_path)
             (Filename.quote src_path) (Filename.quote out_path))
      in
      let log = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      assert_bool (label ^ ": must refuse") (status <> 0);
      assert_bool (label ^ ": must carry " ^ code ^ ", got: " ^ log)
        (contains log ("[" ^ code ^ "]")))

let run_pluc uplc_path arg =
  assert_bool "pluc is required for bytes cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-bytes-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-bytes-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr out_fd;
      close_noerr err_fd;
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let argv =
        [| "pluc"; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg"; arg |]
      in
      let pid = Unix.create_process "pluc" argv Unix.stdin out_fd err_fd in
      close_noerr out_fd;
      close_noerr err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED c -> c
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file out_path, read_file err_path))

type verdict = Accept | Reject

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains blob "error term" || contains blob "Encountered error" then
    Reject
  else if contains blob "Type mismatch:" || contains blob "Evaluation error:" then
    (* Machine fault: unBData on non-bytes Data, or another structural
       fault. Fail closed on both routes. *)
    Reject
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let evaluate label uplc arg =
  let uplc_path = Filename.temp_file "ep-bytes-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject -> "reject" in
  assert_equal ~msg:label ~printer:show expected actual

(* ------------------------------------------------------------------ *)
(* Subjects.                                                          *)
(* ------------------------------------------------------------------ *)

(* Locked FC02 shape: message equality composed with SignedBy. The owner
   hex is a parameter so the battery can run on the fixture signer. *)
let locked_msg_src owner_hex =
  Printf.sprintf
    {|program HelloOwnerMsg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  owner: PaymentKeyHash = PaymentKeyHash('%s');

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  require(ctx.Redeemer = 'Hello, World!');
  require(SignedBy(ctx.TxInfo, owner));
  accept
end.|} owner_hex

(* Older-route twin: the FC02 original, verbatim canonical shape. *)
let twin_msg_src owner_hex =
  Printf.sprintf
    {|program FamilyHelloOwner;
params Context
const owner: PaymentKeyHash = "%s";
begin
  require Context.Redeemer.Message("Hello, World!");
  require Context.Tx.SignedBy(owner);
  accept
end.
|} owner_hex

(* Locked ['<>'] shape: no older-route twin (the older surface has no
   bytes inequality); same prim negated, covered by the ['='] twin. *)
let locked_ne_src owner_hex =
  Printf.sprintf
    {|program HelloOwnerNe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  owner: PaymentKeyHash = PaymentKeyHash('%s');

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  require(ctx.Redeemer <> 'Hello, World!');
  require(SignedBy(ctx.TxInfo, owner));
  accept
end.|} owner_hex

let neg_shell cond =
  Printf.sprintf
    {|program BytesNeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  require(%s);
  accept
end.|} cond

(* ------------------------------------------------------------------ *)
(* Context battery.                                                   *)
(* ------------------------------------------------------------------ *)

let encode_hex bytes =
  let buf = Buffer.create (2 * Bytes.length bytes) in
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

let base_ctx = Ctx.spending_data ()

let with_redeemer r =
  match base_ctx with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; r; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let at_sigs ~signatories redeemer =
  match Ctx.spending_data ~signatories () with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let constr tag fields = U.Constr (Z.of_int tag, fields)

(* Render Data the way pluc parses an applied constant (old syntax:
   Constr/I/B/List/Map — see scripts/cost/contexts.py render_arg). *)
let rec render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]" (String.concat ", " (List.map render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) -> Printf.sprintf "(%s, %s)" (render_data k) (render_data v))
              pairs))

let arg_of_data d = Printf.sprintf "(con data (%s))" (render_data d)

(* (label, redeemer, expected verdict) with the owner present. *)
let battery =
  [
    ("hello", Ctx.bstr "Hello, World!", Accept);
    ("goodbye", Ctx.bstr "Goodbye", Reject);
    ("empty", Ctx.bstr "", Reject);
    ("prefix", Ctx.bstr "Hello, World", Reject);
    ("suffix", Ctx.bstr "Hello, World!!", Reject);
  ]

let run_battery ~label uplc =
  List.iter
    (fun (name, redeemer, want) ->
      let arg = arg_of_data (with_redeemer redeemer) in
      assert_verdict (label ^ "/" ^ name) want (evaluate (label ^ "/" ^ name) uplc arg))
    battery

let nonbytes_battery =
  [
    ("int", Ctx.int 0);
    ("constr", constr 0 []);
    ("constr-args", constr 3 [ Ctx.bstr "Hello, World!" ]);
    ("list", U.DataList [ Ctx.int 1 ]);
    ("map", U.Map [ (Ctx.int 1, Ctx.int 2) ]);
  ]

(* ------------------------------------------------------------------ *)
(* Cells.                                                             *)
(* ------------------------------------------------------------------ *)

let test_message_accepts_match _ =
  let owner_hex = encode_hex (Bytes.of_string Ctx.ben28) in
  let uplc_default =
    compile_cli ~label:"locked/default" ~opt:"" (locked_msg_src owner_hex)
  in
  run_battery ~label:"locked/default" uplc_default;
  assert_verdict "locked/default/owner-absent" Reject
    (evaluate "locked/default/owner-absent" uplc_default
       (arg_of_data (at_sigs ~signatories:[] (Ctx.bstr "Hello, World!"))));
  let uplc_o1 =
    compile_cli ~label:"locked/-O1" ~opt:"1" (locked_msg_src owner_hex)
  in
  run_battery ~label:"locked/-O1" uplc_o1;
  assert_verdict "locked/-O1/owner-absent" Reject
    (evaluate "locked/-O1/owner-absent" uplc_o1
       (arg_of_data (at_sigs ~signatories:[] (Ctx.bstr "Hello, World!"))))

let test_message_twin_agrees _ =
  (* Lane 88 r22: the older-route twin is retired at default and -O1
     (located 1:1 PASC-SURFACE-RETIRED, no artifact); the locked side
     keeps the whole battery against the expected table. *)
  let owner_hex = encode_hex (Bytes.of_string Ctx.ben28) in
  assert_cli_retired ~label:"twin/default" ~opt:"" (twin_msg_src owner_hex);
  assert_cli_retired ~label:"twin/-O1" ~opt:"1" (twin_msg_src owner_hex);
  let locked_default =
    compile_cli ~label:"locked/default" ~opt:"" (locked_msg_src owner_hex)
  in
  let locked_o1 =
    compile_cli ~label:"locked/-O1" ~opt:"1" (locked_msg_src owner_hex)
  in
  run_battery ~label:"locked/default" locked_default;
  run_battery ~label:"locked/-O1" locked_o1;
  let arg =
    arg_of_data (at_sigs ~signatories:[] (Ctx.bstr "Hello, World!"))
  in
  List.iter
    (fun (tag, uplc) ->
      assert_verdict (tag ^ "/owner-absent") Reject
        (evaluate (tag ^ "/owner-absent") uplc arg))
    [ ("locked/default", locked_default); ("locked/-O1", locked_o1) ]

let test_message_nonbytes_reject _ =
  (* Non-bytes redeemers fault in unBData on the locked route: fail
     closed. The older-route twin is retired (pinned above). *)
  let owner_hex = encode_hex (Bytes.of_string Ctx.ben28) in
  let locked = compile_cli ~label:"locked/default" ~opt:"" (locked_msg_src owner_hex) in
  let locked_o1 = compile_cli ~label:"locked/-O1" ~opt:"1" (locked_msg_src owner_hex) in
  List.iter
    (fun (name, redeemer) ->
      let arg = arg_of_data (with_redeemer redeemer) in
      assert_verdict ("locked/default/" ^ name) Reject
        (evaluate ("locked/default/" ^ name) locked arg);
      assert_verdict ("locked/-O1/" ^ name) Reject
        (evaluate ("locked/-O1/" ^ name) locked_o1 arg))
    nonbytes_battery

let test_bytes_not_equal _ =
  let owner_hex = encode_hex (Bytes.of_string Ctx.ben28) in
  let uplc = compile_cli ~label:"ne/default" ~opt:"" (locked_ne_src owner_hex) in
  assert_verdict "ne/mismatch" Accept
    (evaluate "ne/mismatch" uplc
       (arg_of_data (with_redeemer (Ctx.bstr "Goodbye"))));
  assert_verdict "ne/match" Reject
    (evaluate "ne/match" uplc
       (arg_of_data (with_redeemer (Ctx.bstr "Hello, World!"))));
  let uplc_o1 = compile_cli ~label:"ne/-O1" ~opt:"1" (locked_ne_src owner_hex) in
  assert_verdict "ne/-O1/mismatch" Accept
    (evaluate "ne/-O1/mismatch" uplc_o1
       (arg_of_data (with_redeemer (Ctx.bstr "Goodbye"))));
  assert_verdict "ne/-O1/match" Reject
    (evaluate "ne/-O1/match" uplc_o1
       (arg_of_data (with_redeemer (Ctx.bstr "Hello, World!"))))

let test_message_ordering_refused _ =
  assert_cli_refuses ~label:"bytes ordering" ~code:"PASC-EP-E008"
    (neg_shell "ctx.Redeemer < 'Hello, World!'")

let test_message_mixed_refused _ =
  assert_cli_refuses ~label:"mixed int/bytes" ~code:"PASC-EP-E008"
    (neg_shell "ctx.Redeemer = 42");
  assert_cli_refuses ~label:"mixed bytes/int" ~code:"PASC-EP-E008"
    (neg_shell "'Hello, World!' = 42")

let test_message_bad_path_refused _ =
  assert_cli_refuses ~label:"non-redeemer bytes path" ~code:"PASC-EP-E008"
    (neg_shell "ctx.Bogus = 'Hello, World!'")

let test_message_exemplar _ =
  (* Lane 88 r22: the verbatim original (older route) is retired at
     default and -O1 (located 1:1 PASC-SURFACE-RETIRED, no artifact).
     The enrolled FC02 rewrite (locked) keeps the battery. *)
  assert_bool "enrolled FC02 rewrite exists" (Sys.file_exists fc02_path);
  let src = read_file fc02_path in
  assert_bool "rewrite reads the locked redeemer as bytes"
    (contains src "ctx.Redeemer = 'Hello, World!'");
  let uplc = compile_cli ~label:"fc02/default" ~opt:"" src in
  let uplc_o1 = compile_cli ~label:"fc02/-O1" ~opt:"1" src in
  let owner_hex = "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898" in
  assert_cli_retired ~label:"verbatim original/default" ~opt:""
    (twin_msg_src owner_hex);
  assert_cli_retired ~label:"verbatim original/-O1" ~opt:"1"
    (twin_msg_src owner_hex);
  let owner_bytes =
    let hex = owner_hex in
    let n = String.length hex / 2 in
    let b = Bytes.create n in
    for i = 0 to n - 1 do
      Bytes.set b i
        (Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))
    done;
    b
  in
  let at_owner redeemer =
    match Ctx.spending_data ~signatories:[ Bytes.to_string owner_bytes ] () with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr (tag, [ txinfo; redeemer; script_info ])
    | _ -> assert_failure "fixture is not a ScriptContext"
  in
  List.iter
    (fun (name, redeemer, want) ->
      let arg = arg_of_data (at_owner redeemer) in
      assert_verdict ("exemplar/default/" ^ name) want
        (evaluate ("exemplar/default/" ^ name) uplc arg);
      assert_verdict ("exemplar/-O1/" ^ name) want
        (evaluate ("exemplar/-O1/" ^ name) uplc_o1 arg))
    battery

let () =
  run_test_tt_main
    ("test-ep-bytes-equality"
    >::: [
           "bytes: message accepts match, rejects the rest (default, -O1)"
           >:: test_message_accepts_match;
           "bytes: older-route twin retired, locked battery holds"
           >:: test_message_twin_agrees;
           "bytes: non-bytes redeemers reject on the locked route"
           >:: test_message_nonbytes_reject;
           "bytes: '<>' accepts mismatch, rejects match"
           >:: test_bytes_not_equal;
           "bytes: ordering refused" >:: test_message_ordering_refused;
           "bytes: mixed operands refused" >:: test_message_mixed_refused;
           "bytes: non-redeemer path refused" >:: test_message_bad_path_refused;
           "bytes: FC02 rewrite holds, original retired"
           >:: test_message_exemplar;
         ])
