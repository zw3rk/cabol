(* EP-PASCARD capability 12 — integer-tag redeemer case dispatch
   (FAM-1 parity row: STOP-6 canonical_recovery_vault).

   Locked [case ctx.Redeemer of <tag>: <stmts>; <tag>: <stmts>; end;]
   dispatches on an integer redeemer exactly like the older route's
   integer walk ([dispatch_redeemer_int_in_context]: unIData the raw
   redeemer, compare each tag in ascending order, reject unmatched):
   non-integer redeemers fault in the bare unIData (pluc "Type
   mismatch", kind [check]), unmatched integers reach the explicit
   unknown-redeemer error (kind [evaluator]), and a matched arm runs
   with no field gate. The checker fixes the shape: exactly two
   bare-int arms, non-negative distinct tags, no field lists, no
   mixing with [constr] arms.

   Tests (cells, all through the pinned pluc under direnv, kinds
   asserted per cell):
   + intdispatch_accepts_matched_tags — I 0/1 accept; I 2/9 reject with
     the evaluator kind; Constr/B/List/Map redeemers reject with the
     check kind (default, -O1).
   + intdispatch_signed_arm — dispatch composes with SignedBy legs.
   + intdispatch_vault_exemplar — the enrolled canonical vault rewrite
     compiles (default, -O1); the full original-vs-rewrite twin battery
     runs in the lane scratch (r4/vault-pair.json via verdict.py).
   − intdispatch_one_arm / three_arms / mixed_forms / duplicate_tag —
     located checker refusals (E008); intdispatch_empty_arm — E007;
     intdispatch_int_fields — parser refusal (no field lists).
   R intdispatch_exemplar — the enrolled canonical_recovery_vault
     rewrite is the capability-12 exemplar; the report carries its
     full original-vs-rewrite twin battery. *)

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

let vault_path = repo_path "examples/pascard/canonical_recovery_vault.pascard"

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
  let src_path = Filename.temp_file "ep_intdispatch_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_intdispatch_uplc" ".uplc" in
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

(* Refuse [src] at the public CLI; the stderr must carry [code]. *)
let assert_cli_refuses ~label ~code src =
  let src_path = Filename.temp_file "ep_intdispatch_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_intdispatch_neg" ".out" in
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

(* Refuse [src] at the public CLI with a parse-level message fragment
   (no PASC-EP code is attached to parse refusals). *)
let assert_cli_parse_refuses ~label ~fragment src =
  let src_path = Filename.temp_file "ep_intdispatch_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_intdispatch_neg" ".out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s >%s 2>&1" (Filename.quote cli_path)
             (Filename.quote src_path) (Filename.quote out_path))
      in
      let log = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      assert_bool (label ^ ": must refuse") (status <> 0);
      assert_bool (label ^ ": must say " ^ fragment ^ ", got: " ^ log)
        (contains log fragment))

let run_pluc uplc_path arg =
  assert_bool "pluc is required for int-dispatch cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-intdispatch-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep_intdispatch-pluc" ".stderr" in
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

(* Kind-aware verdicts: the capability-12 contract pins the pluc kind
   per cell, matching the older route's integer walk (BASE-measured):
   non-integer redeemers fault in the bare unIData ("Type mismatch",
   [Check]); unmatched integers and failed legs reach the explicit
   error term ([Evaluator]). *)
type verdict = Accept | Reject of reject_kind
and reject_kind = Check | Evaluator

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains blob "error term" || contains blob "Encountered error" then
    Reject Evaluator
  else if contains blob "Type mismatch:" then Reject Check
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let evaluate label uplc arg =
  let uplc_path = Filename.temp_file "ep-intdispatch-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function
    | Accept -> "accept"
    | Reject Check -> "reject/check"
    | Reject Evaluator -> "reject/evaluator"
  in
  assert_equal ~msg:label ~printer:show expected actual

(* ------------------------------------------------------------------ *)
(* Subjects.                                                          *)
(* ------------------------------------------------------------------ *)

(* Locked 2-arm accept dispatch over integer redeemers. *)
let locked_accept_src =
  {|program IntDispatchAccept;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  case ctx.Redeemer of
    0:
      accept;
    1:
      accept;
  end;
end.|}

(* Locked dispatch with a signed arm 0 and a bare arm 1. *)
let locked_signed_src owner_hex =
  Printf.sprintf
    {|program IntDispatchSigned;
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

  case ctx.Redeemer of
    0:
      require(SignedBy(ctx.TxInfo, owner));
      accept;
    1:
      accept;
  end;
end.|} owner_hex

(* Locked dispatch with a rejecting arm 0: selection probe. *)
let locked_reject_src =
  {|program IntDispatchReject;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  case ctx.Redeemer of
    0:
      reject;
    1:
      accept;
  end;
end.|}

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
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (render_data k) (render_data v))
              pairs))

let arg_of_data d = Printf.sprintf "(con data (%s))" (render_data d)

(* (label, redeemer, expected verdict with kind). *)
let battery =
  [
    ("int-0", Ctx.int 0, Accept);
    ("int-1", Ctx.int 1, Accept);
    ("int-2", Ctx.int 2, Reject Evaluator);
    ("int-9", Ctx.int 9, Reject Evaluator);
    ("constr-0", constr 0 [], Reject Check);
    ("constr-1", constr 1 [], Reject Check);
    ("constr-0-args", constr 0 [ Ctx.int 42 ], Reject Check);
    ("int-bytes", Ctx.bstr "spend", Reject Check);
    ("list", U.DataList [ Ctx.int 1 ], Reject Check);
    ("map", U.Map [ (Ctx.int 1, Ctx.int 2) ], Reject Check);
  ]

let run_battery ~label uplc =
  List.iter
    (fun (name, redeemer, want) ->
      let arg = arg_of_data (with_redeemer redeemer) in
      assert_verdict (label ^ "/" ^ name) want
        (evaluate (label ^ "/" ^ name) uplc arg))
    battery

(* ------------------------------------------------------------------ *)
(* Cells.                                                             *)
(* ------------------------------------------------------------------ *)

let test_intdispatch_accepts_matched_tags _ =
  let uplc_default = compile_cli ~label:"locked/default" ~opt:"" locked_accept_src in
  run_battery ~label:"locked/default" uplc_default;
  let uplc_o1 = compile_cli ~label:"locked/-O1" ~opt:"1" locked_accept_src in
  run_battery ~label:"locked/-O1" uplc_o1

let test_intdispatch_signed_arm _ =
  let owner_hex = encode_hex (Bytes.of_string Ctx.ben28) in
  let uplc = compile_cli ~label:"signed/default" ~opt:"" (locked_signed_src owner_hex) in
  let at ~signatories redeemer =
    match Ctx.spending_data ~signatories () with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr (tag, [ txinfo; redeemer; script_info ])
    | _ -> assert_failure "fixture is not a ScriptContext"
  in
  let signed = [ Ctx.ben28 ] in
  let unsigned = [] in
  assert_verdict "signed/arm0/signed" Accept
    (evaluate "signed/arm0/signed" uplc (arg_of_data (at ~signatories:signed (Ctx.int 0))));
  assert_verdict "signed/arm0/unsigned" (Reject Evaluator)
    (evaluate "signed/arm0/unsigned" uplc (arg_of_data (at ~signatories:unsigned (Ctx.int 0))));
  assert_verdict "signed/arm1/unsigned" Accept
    (evaluate "signed/arm1/unsigned" uplc (arg_of_data (at ~signatories:unsigned (Ctx.int 1))));
  assert_verdict "signed/arm9/signed" (Reject Evaluator)
    (evaluate "signed/arm9/signed" uplc (arg_of_data (at ~signatories:signed (Ctx.int 9))));
  assert_verdict "signed/constr0/signed" (Reject Check)
    (evaluate "signed/constr0/signed" uplc (arg_of_data (at ~signatories:signed (constr 0 []))))

let test_intdispatch_reject_arm _ =
  let uplc = compile_cli ~label:"reject/default" ~opt:"" locked_reject_src in
  assert_verdict "reject/arm0" (Reject Evaluator)
    (evaluate "reject/arm0" uplc (arg_of_data (with_redeemer (Ctx.int 0))));
  assert_verdict "reject/arm1" Accept
    (evaluate "reject/arm1" uplc (arg_of_data (with_redeemer (Ctx.int 1))));
  assert_verdict "reject/unmatched" (Reject Evaluator)
    (evaluate "reject/unmatched" uplc (arg_of_data (with_redeemer (Ctx.int 9))));
  assert_verdict "reject/constr" (Reject Check)
    (evaluate "reject/constr" uplc (arg_of_data (with_redeemer (constr 0 []))))

let test_intdispatch_exemplar_compiles _ =
  assert_bool "enrolled canonical vault rewrite exists" (Sys.file_exists vault_path);
  let src = read_file vault_path in
  assert_bool "rewrite dispatches on integer redeemer tags"
    (contains src "case ctx.Redeemer of");
  let _uplc = compile_cli ~label:"vault/default" ~opt:"" src in
  let _uplc_o1 = compile_cli ~label:"vault/-O1" ~opt:"1" src in
  ()

let arm_pat tag body = Printf.sprintf "    %d:\n      %s\n" tag body

let case_src_of_arms scrut arms =
  Printf.sprintf
    {|program IntDispatchNeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  case %s of
%s  end;
end.|} scrut arms

let test_intdispatch_one_arm _ =
  let src = case_src_of_arms "ctx.Redeemer" (arm_pat 0 "accept;") in
  assert_cli_refuses ~label:"one int arm" ~code:"PASC-EP-E008" src

let test_intdispatch_three_arms _ =
  let src =
    case_src_of_arms "ctx.Redeemer"
      (arm_pat 0 "accept;" ^ arm_pat 1 "accept;" ^ arm_pat 2 "accept;")
  in
  assert_cli_refuses ~label:"three int arms" ~code:"PASC-EP-E008" src

let test_intdispatch_mixed_forms _ =
  let src =
    Printf.sprintf
      {|program IntDispatchNegMixed;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  case ctx.Redeemer of
    constr 0:
      accept;
    1:
      accept;
  end;
end.|}
  in
  assert_cli_refuses ~label:"mixed arms" ~code:"PASC-EP-E008" src

let test_intdispatch_duplicate_tag _ =
  let src =
    case_src_of_arms "ctx.Redeemer" (arm_pat 1 "accept;" ^ arm_pat 1 "accept;")
  in
  assert_cli_refuses ~label:"duplicate int tag" ~code:"PASC-EP-E008" src

let test_intdispatch_empty_arm _ =
  let src =
    Printf.sprintf
      {|program IntDispatchNegEmpty;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  case ctx.Redeemer of
    0:
    1:
      accept;
  end;
end.|}
  in
  assert_cli_refuses ~label:"empty int arm" ~code:"PASC-EP-E007" src

let test_intdispatch_int_fields _ =
  let src =
    Printf.sprintf
      {|program IntDispatchNegFields;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  case ctx.Redeemer of
    0 (preimage: Bytes):
      accept;
    1:
      accept;
  end;
end.|}
  in
  assert_cli_parse_refuses ~label:"int arm fields" ~fragment:"bind no fields" src

let () =
  run_test_tt_main
    ("test-ep-int-dispatch"
    >::: [
           "intdispatch: matched tags accept with BASE kinds (default, -O1)"
           >:: test_intdispatch_accepts_matched_tags;
           "intdispatch: signed arm composes" >:: test_intdispatch_signed_arm;
           "intdispatch: reject arm selects" >:: test_intdispatch_reject_arm;
           "intdispatch: vault exemplar compiles (default, -O1)"
           >:: test_intdispatch_exemplar_compiles;
           "intdispatch: one arm refused" >:: test_intdispatch_one_arm;
           "intdispatch: three arms refused" >:: test_intdispatch_three_arms;
           "intdispatch: mixed forms refused" >:: test_intdispatch_mixed_forms;
           "intdispatch: duplicate tag refused" >:: test_intdispatch_duplicate_tag;
           "intdispatch: empty arm refused" >:: test_intdispatch_empty_arm;
           "intdispatch: int arm fields refused" >:: test_intdispatch_int_fields;
         ])
