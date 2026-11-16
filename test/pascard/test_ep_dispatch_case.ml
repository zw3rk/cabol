(* EP-PASCARD capability 1 — redeemer case dispatch (FAM-1 parity row 1).

   Locked [case ctx.Redeemer of constr <tag>: <stmts>; … end;] dispatches
   on the redeemer Constr tag exactly like the older route's constr
   dispatch walk: unConstrData the redeemer, compare the tag arm by arm
   in ascending order, gate each matching arm on the empty field list
   (capability-1 arms read no redeemer fields, so the R-P exact arity
   is 0), and reject unmatched redeemers. Non-Constr redeemers fault
   in unConstrData on both routes (evaluator reject, fail closed).

   Tests (cells, all through the pinned pluc under direnv):
   + dispatch_accepts_matched_tags — Constr 0/1 accept (default, -O1).
   + dispatch_rejects_unmatched — Constr 9, Constr 9 [I 42], int/bytes/
     list/map redeemers and Constr 0 [I 42] (arity gate) reject.
   + dispatch_twin_agrees — the older-route twin (canonical shape, same
     2-arm accept dispatch) is retired (located 1:1 PASC-SURFACE-RETIRED,
     no artifact, at default and -O1); the locked side keeps the whole
     battery against the expected table.
   + dispatch_signed_arm — dispatch composes with SignedBy: the signed
     arm accepts/rejects on the signer while the bare arm accepts.
   − dispatch_duplicate_tag / dispatch_scrutinee / dispatch_empty_arm —
     located checker refusals (E008/E008/E007), no artifact.
   R reg_dispatch_exemplar — the enrolled CU-016 rewrite (accept-only
     Spend/Burn arms) is the capability-1 exemplar; the report carries
     its full original-vs-rewrite twin battery. *)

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

let cu016_path =
  repo_path
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.pascard"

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
  let src_path = Filename.temp_file "ep_dispatch_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_dispatch_uplc" ".uplc" in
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
  let src_path = Filename.temp_file "ep_dispatch_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_dispatch_neg" ".out" in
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

(* FAM-1 retirement (lane 88 r9): [src] is an older-route program. It
   must fail at the public CLI with located 1:1 [PASC-SURFACE-RETIRED]
   naming the locked form, and produce no artifact. *)
let assert_cli_retired ~label ~opt src =
  let src_path = Filename.temp_file "ep_dispatch_ret" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let uplc_path = Filename.temp_file "ep_dispatch_ret" ".uplc" in
      (try Sys.remove uplc_path with Sys_error _ -> ());
      let out_path = Filename.temp_file "ep_dispatch_ret" ".out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s %s -o %s >%s 2>&1" (Filename.quote cli_path)
             (if opt = "" then "" else "-O " ^ opt)
             (Filename.quote src_path) (Filename.quote uplc_path)
             (Filename.quote out_path))
      in
      let log = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      let no_uplc = not (Sys.file_exists uplc_path) in
      (try Sys.remove uplc_path with Sys_error _ -> ());
      assert_bool (label ^ ": must refuse") (status <> 0);
      assert_bool (label ^ ": no artifact, got: " ^ log) no_uplc;
      assert_bool
        (label ^ ": must carry [PASC-SURFACE-RETIRED], got: " ^ log)
        (contains log "[PASC-SURFACE-RETIRED]");
      assert_bool (label ^ ": located at 1:1, got: " ^ log)
        (contains log ":1:1:"))

let run_pluc uplc_path arg =
  assert_bool "pluc is required for dispatch cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-dispatch-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep_dispatch-pluc" ".stderr" in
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
    (* Machine fault: unConstrData/unIData on non-Constr Data, or
       another structural fault. Fail closed on both routes. *)
    Reject
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let evaluate label uplc arg =
  let uplc_path = Filename.temp_file "ep-dispatch-uplc" ".uplc" in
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

(* Locked 2-arm accept dispatch over the spending redeemer. *)
let locked_accept_src =
  {|program DispatchAccept;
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
    constr 1:
      accept;
  end;
end.|}

(* Locked dispatch with a signed arm: arm 0 needs the owner, arm 1 is
   bare. The owner is the fixture's [ben28] signer. *)
let locked_signed_src owner_hex =
  Printf.sprintf
    {|program DispatchSigned;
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
    constr 0:
      require(SignedBy(ctx.TxInfo, owner));
      accept;
    constr 1:
      accept;
  end;
end.|} owner_hex

(* Locked top-level signed require (no case): control for the signed arm. *)
let locked_signed_top_src owner_hex =
  Printf.sprintf
    {|program DispatchSignedTop;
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

  require(SignedBy(ctx.TxInfo, owner));
  accept;
end.|} owner_hex

(* Locked dispatch with a rejecting arm 0: selection probe. *)
let locked_reject_src =
  {|program DispatchReject;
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
      reject;
    constr 1:
      accept;
  end;
end.|}

(* Older-route twin: the CU-016 original body verbatim (canonical 2-arm
   accept dispatch over Spend/Burn). Names do not affect verdicts. *)
let cu016_original_src =
  {|program CardanoFoundationTemplateEditableNft;
params Context
type SpendRedeemer = (Spend, Burn);
begin
  case Context.Redeemer of
  Spend: begin
    accept
  end;
  Burn: begin
    accept
  end
  end
end.|}

(* ------------------------------------------------------------------ *)
(* Context battery.                                                   *)
(* ------------------------------------------------------------------ *)

let encode_hex bytes =
  let buf = Buffer.create (2 * Bytes.length bytes) in
  Bytes.iter (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c))) bytes;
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
           (List.map (fun (k, v) -> Printf.sprintf "(%s, %s)" (render_data k) (render_data v)) pairs))

let arg_of_data d = Printf.sprintf "(con data (%s))" (render_data d)

(* (label, redeemer, expected verdict). *)
let battery =
  [
    ("constr-0", constr 0 [], Accept);
    ("constr-1", constr 1 [], Accept);
    ("constr-9", constr 9 [], Reject);
    ("constr-9-args", constr 9 [ Ctx.int 42 ], Reject);
    ("constr-0-args", constr 0 [ Ctx.int 42 ], Reject);
    ("constr-2-bytes", constr 2 [ Ctx.bstr "spend" ], Reject);
    ("int", Ctx.int 0, Reject);
    ("bytes", Ctx.bstr "spend", Reject);
    ("list", U.DataList [ Ctx.int 1 ], Reject);
    ("map", U.Map [ (Ctx.int 1, Ctx.int 2) ], Reject);
  ]

let run_battery ~label uplc =
  List.iter
    (fun (name, redeemer, want) ->
      let arg = arg_of_data (with_redeemer redeemer) in
      assert_verdict (label ^ "/" ^ name) want (evaluate (label ^ "/" ^ name) uplc arg))
    battery

(* ------------------------------------------------------------------ *)
(* Cells.                                                             *)
(* ------------------------------------------------------------------ *)

let test_dispatch_accepts_matched_tags _ =
  let uplc_default = compile_cli ~label:"locked/default" ~opt:"" locked_accept_src in
  run_battery ~label:"locked/default" uplc_default;
  let uplc_o1 = compile_cli ~label:"locked/-O1" ~opt:"1" locked_accept_src in
  run_battery ~label:"locked/-O1" uplc_o1

let test_dispatch_twin_agrees _ =
  (* FAM-1 retirement (lane 88 r9): the older-route original no longer
     compiles — it fails with located 1:1 PASC-SURFACE-RETIRED and no
     artifact at default and -O1. The locked side keeps the whole
     battery against the expected table below; cross-route agreement
     was proven pre-retirement. *)
  assert_cli_retired ~label:"twin/default retired" ~opt:"" cu016_original_src;
  assert_cli_retired ~label:"twin/-O1 retired" ~opt:"1" cu016_original_src;
  let locked_default = compile_cli ~label:"locked/default" ~opt:"" locked_accept_src in
  let locked_o1 = compile_cli ~label:"locked/-O1" ~opt:"1" locked_accept_src in
  run_battery ~label:"locked/default" locked_default;
  run_battery ~label:"locked/-O1" locked_o1

let test_dispatch_signed_arm _ =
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
    (evaluate "signed/arm0/signed" uplc (arg_of_data (at ~signatories:signed (constr 0 []))));
  assert_verdict "signed/arm0/unsigned" Reject
    (evaluate "signed/arm0/unsigned" uplc (arg_of_data (at ~signatories:unsigned (constr 0 []))));
  assert_verdict "signed/arm1/unsigned" Accept
    (evaluate "signed/arm1/unsigned" uplc (arg_of_data (at ~signatories:unsigned (constr 1 []))));
  assert_verdict "signed/arm9/signed" Reject
    (evaluate "signed/arm9/signed" uplc (arg_of_data (at ~signatories:signed (constr 9 []))))

let test_dispatch_reject_arm _ =
  let uplc = compile_cli ~label:"reject/default" ~opt:"" locked_reject_src in
  assert_verdict "reject/arm0" Reject
    (evaluate "reject/arm0" uplc (arg_of_data (with_redeemer (constr 0 []))));
  assert_verdict "reject/arm1" Accept
    (evaluate "reject/arm1" uplc (arg_of_data (with_redeemer (constr 1 []))));
  assert_verdict "reject/unmatched" Reject
    (evaluate "reject/unmatched" uplc (arg_of_data (with_redeemer (constr 9 []))))

let test_dispatch_signed_top_control _ =
  let owner_hex = encode_hex (Bytes.of_string Ctx.ben28) in
  let uplc = compile_cli ~label:"signed-top/default" ~opt:"" (locked_signed_top_src owner_hex) in
  let ctx_of_sigs signatories =
    match Ctx.spending_data ~signatories () with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr (tag, [ txinfo; constr 0 []; script_info ])
    | _ -> assert_failure "fixture is not a ScriptContext"
  in
  assert_verdict "signed-top/signed" Accept
    (evaluate "signed-top/signed" uplc (arg_of_data (ctx_of_sigs [ Ctx.ben28 ])));
  assert_verdict "signed-top/unsigned" Reject
    (evaluate "signed-top/unsigned" uplc (arg_of_data (ctx_of_sigs [])))

let test_dispatch_exemplar_compiles _ =
  assert_bool "enrolled CU-016 rewrite exists" (Sys.file_exists cu016_path);
  let src = read_file cu016_path in
  assert_bool "rewrite dispatches on the locked redeemer"
    (contains src "case ctx.Redeemer of");
  let _uplc = compile_cli ~label:"cu016/default" ~opt:"" src in
  let _uplc_o1 = compile_cli ~label:"cu016/-O1" ~opt:"1" src in
  ()

let arm_pat tag body = Printf.sprintf "    constr %d:\n      %s\n" tag body

let case_src_of_arms scrut arms =
  Printf.sprintf
    {|program DispatchNeg;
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

let test_dispatch_duplicate_tag _ =
  let src =
    case_src_of_arms "ctx.Redeemer"
      (arm_pat 0 "accept;" ^ arm_pat 0 "accept;")
  in
  assert_cli_refuses ~label:"duplicate tag" ~code:"PASC-EP-E008" src

let test_dispatch_scrutinee _ =
  let src =
    case_src_of_arms "ctx.TxInfo" (arm_pat 0 "accept;" ^ arm_pat 1 "accept;")
  in
  assert_cli_refuses ~label:"non-redeemer scrutinee" ~code:"PASC-EP-E008" src;
  let lit =
    Printf.sprintf
      {|program DispatchNegLit;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  case 1 of
    constr 0:
      accept;
  end;
end.|}
  in
  assert_cli_refuses ~label:"literal scrutinee" ~code:"PASC-EP-E008" lit

let test_dispatch_empty_arm _ =
  let src =
    Printf.sprintf
      {|program DispatchNegEmpty;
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
    constr 1:
      accept;
  end;
end.|}
  in
  assert_cli_refuses ~label:"empty arm" ~code:"PASC-EP-E007" src

let () =
  run_test_tt_main
    ("test-ep-dispatch-case"
    >::: [
           "dispatch: matched tags accept (default, -O1)"
           >:: test_dispatch_accepts_matched_tags;
           "dispatch: older-route twin retired, locked battery holds"
           >:: test_dispatch_twin_agrees;
           "dispatch: signed arm composes" >:: test_dispatch_signed_arm;
           "dispatch: reject arm selects" >:: test_dispatch_reject_arm;
           "dispatch: top-level signed control" >:: test_dispatch_signed_top_control;
           "dispatch: CU-016 exemplar compiles (default, -O1)"
           >:: test_dispatch_exemplar_compiles;
           "dispatch: duplicate tag refused" >:: test_dispatch_duplicate_tag;
           "dispatch: scrutinee refused" >:: test_dispatch_scrutinee;
           "dispatch: empty arm refused" >:: test_dispatch_empty_arm;
         ])
