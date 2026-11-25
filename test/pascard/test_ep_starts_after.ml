(* EP-PASCARD capability 6 — open-bound StartsAfter (FAM-1 parity row 6).
   Locked [require(StartsAfter(ctx.TxInfo.Validity, t));] reuses the
   same effective-lower walk the closed leg uses
   ([D.with_effective_lower]: closed [t] yields [t], open [t] yields
   [t+1], infinite/malformed reject) and compares the deadline
   strictly below the endpoint ([Cmp_lt] instead of [Cmp_le]) — the
   older backend's own [~strict] flag on one validity walk
   ([PLt] vs [PLte]). New pasunit routine
   ([primitive interval_lower_strict(validity, Closed)]), prim and
   schema leg (the [Starts_after] leg carries [strict]); the checker
   and operand rules are unchanged (integer deadline: literal,
   datum-Int/PosixTime/subrange, param; the first operand reads
   [ctx.TxInfo.Validity]). Unlike the value/mint/sha256 legs the
   interval legs are compositional, not terminal: under [or]/[and] a
   mismatching strict leg runs the next branch (the cap-1 top-flag
   fix), so the or cell pins composition, not fail-closure (the older
   routes have no boolean connectives, so or composition is
   locked-only and has no twin).
   CU-057 (fluidswaps) is the exemplar: its Claim arm is dead by
   construction (the 56-zero placeholder const never equals a 32-byte
   hash) while Cancel is live on the strict bound; the rewrite keeps
   both arms with preserved verdicts. FC06 stays: its Claim preimage
   rides redeemer field 0, which the locked surface does not read
   (no per-arm arity / field reads yet); it is listed, not narrowed.
   Tests (cells, all through the pinned pluc under direnv):
   + strict_literal_battery[_o1] — closed-1001 accepts, closed-1000
     and closed-999 reject, open-1000 accepts, open-999 and open-998
     reject, NegInf and malformed ranges reject (default, -O1).
   + strict_closed_control — the closed twin program accepts
     closed-1000 and open-999 where the strict leg rejects: the
     discriminator rows are the comparison, not the decode.
   + strict_twin_retired — the older-route closed twin is retired
     (located 1:1 PASC-SURFACE-RETIRED, no artifact, at default
     and -O1); the locked closed control keeps the closed battery
     (default, -O1).
   + strict_case_retired — the older-route Go/Nope case twin is
     retired (located 1:1 PASC-SURFACE-RETIRED, no artifact, at
     default and -O1); the locked case keeps the strict rows
     against the expected table (default, -O1), including
     Nope-accepts.
   + strict_flat_loosening — the older-route flat-strict shape is
     retired (located 1:1 PASC-SURFACE-RETIRED, no artifact, at
     default and -O1); the locked route compiles the shape with
     the shared strict walk (one-directional loosening).
   + strict_datum_cells — datum-deadline legs keep the expected table
     on the locked route (accept above, reject at, default and -O1);
     the older datum twin is retired (located 1:1
     PASC-SURFACE-RETIRED, no artifact, at default and -O1).
   + strict_degenerate — NegInf and malformed ranges reject on the
     locked route.
   + strict_or_composes — a mismatching strict left with a satisfied
     signer runs the right branch (locked-only: the older routes
     have no connectives).
   − strict_refusals — located checker refusals (E008), no artifact.
   R strict_exemplar — the verbatim original is retired (located 1:1
     PASC-SURFACE-RETIRED, no artifact, at default and -O1) while the
     enrolled CU-057 rewrite (locked) keeps the Claim/Cancel rows
     against the expected table across the closed/open battery
     (default, -O1).
*)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture

(* Lane 88 r31: dune renders %{workspace_root} build-dir-relative
   ("../..") and runs each test with cwd in its own build subdir, so a
   relative root is unresolvable without knowing whose base dune meant.
   Worse, the CLI resolves a relative --params path against the temp
   source dir. Resolve the checkout root once, absolutely, by walking
   up from the test executable to the directory carrying dune-project
   and corpus-idiomatic. *)
let workspace_root_abs =
  let rec normalize acc = function
    | [] -> List.rev acc
    | "." :: rest -> normalize acc rest
    | ".." :: rest -> (
        match acc with _ :: tl -> normalize tl rest | [] -> normalize [] rest)
    | seg :: rest -> normalize (seg :: acc) rest
  in
  let split path =
    List.filter (fun s -> s <> "") (String.split_on_char '/' path)
  in
  let parts =
    let exe = Sys.executable_name in
    let abs =
      if Filename.is_relative exe then Filename.concat (Sys.getcwd ()) exe
      else exe
    in
    normalize [] (split abs)
  in
  let rec up path =
    let has_marker name =
      try
        ignore (Unix.stat (Filename.concat path name));
        true
      with Unix.Unix_error _ -> false
    in
    if has_marker "dune-project" && has_marker "corpus-idiomatic" then Some path
    else
      let parent = Filename.dirname path in
      if parent = path then None else up parent
  in
  let start =
    "/" ^ String.concat "/" parts |> Filename.dirname |> Filename.dirname
  in
  match up start with
  | Some root -> root
  | None ->
      failwith
        "cannot locate workspace root (dune-project + corpus-idiomatic) \
         above the test executable"

let repo_path rel = Filename.concat workspace_root_abs rel

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None -> failwith "PASCARD_PUBLIC_CLI unset — run via @test/pascard/runtest"

let cu057_path =
  repo_path
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.pascard"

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
let compile_cli ~label ~opt ?params src =
  let src_path = Filename.temp_file "ep_after_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_after_uplc" ".uplc" in
  let sidecar_path =
    match params with
    | None -> None
    | Some rel ->
        let p = Filename.temp_file "ep_after_params" ".json" in
        write_file p (read_file (repo_path rel));
        Some p
  in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with Sys_error _ -> ())
        (src_path
         :: (match sidecar_path with None -> [] | Some p -> [ p ])))
    (fun () ->
      (* Lane 88 r31: the CLI resolves a relative --params path
         against the temp source dir (not the test cwd), so stage the
         sidecar — read through the proven repo_path channel — next to
         the temp source and hand over an absolute path. *)
      let params_flag =
        match sidecar_path with
        | None -> ""
        | Some p -> " --params " ^ Filename.quote p
      in
      let cmd =
        Printf.sprintf "%s compile %s %s%s -o %s 2>&1" (Filename.quote cli_path)
          (if opt = "" then "" else "-O " ^ opt)
          (Filename.quote src_path) params_flag (Filename.quote uplc_path)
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
      (* Lane 88 r31: temp_file pre-creates uplc_path, so a failed
         compile leaves an empty file behind — surface the compile
         log instead of feeding an empty program to pluc. *)
      if Sys.file_exists uplc_path then (
        let uplc = read_file uplc_path in
        (try Sys.remove uplc_path with Sys_error _ -> ());
        if String.trim uplc = "" then
          assert_failure (label ^ " compiled empty: " ^ log)
        else uplc)
      else assert_failure (label ^ " did not compile: " ^ log))

(* Refuse [src] at the public CLI; the stderr must carry [code]. *)
let assert_cli_refuses ~label ~code src =
  let src_path = Filename.temp_file "ep_after_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_after_neg" ".out" in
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

(* Retire [src] at the public CLI at [opt] ("" = default): nonzero exit,
   empty stdout, no artifact (including no .uplc.map), and the single
   located 1:1 [PASC-SURFACE-RETIRED] naming the locked form. *)
(* Lane 88 r22: the older route is retired — every older-surface
   source refuses this way at default and -O1. *)
let assert_cli_retired ~label ~opt src =
  let src_path = Filename.temp_file "ep_after_ret" ".pascard" in
  let uplc_path = src_path ^ ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove (uplc_path ^ ".map") with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_after_ret" ".out" in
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
      assert_bool (label ^ ": no .uplc.map artifact")
        (not (Sys.file_exists (uplc_path ^ ".map"))))

let run_pluc uplc_path arg =
  assert_bool "pluc is required for starts-after cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-after-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-after-pluc" ".stderr" in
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
    (* Lane 88 r31: a partially applied (e.g. params-unvalued audit
       form) program exits 0 printing a lambda whose body textually
       contains "(con unit ())" — that is not a verdict. Fail loudly
       instead of misreading it as Accept. *)
    if contains stdout "(lam " then
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 with an unapplied lambda: %s" label
           (String.sub stdout 0 (min 200 (String.length stdout))))
    else if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains blob "error term" || contains blob "Encountered error" then
    Reject
  else if contains blob "Type mismatch:" || contains blob "Evaluation error:" then
    (* Machine fault: a malformed ledger shape fails closed on both
       routes. *)
    Reject
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let evaluate label uplc arg =
  let uplc_path = Filename.temp_file "ep-after-uplc" ".uplc" in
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

(* Locked strict control (lane 88 r13, ADDENDUM 8(1) audit): the
   Spending cast the older Spending-default route agrees with. *)
let locked_strict_src =
  {|program Cap6Strict;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAfter(ctx.TxInfo.Validity, 1000));
  accept
end.|}

(* Locked closed control: the same deadline, inclusive, Spending
   cast (r13 ADDENDUM 8(1)). *)
let locked_closed_src =
  {|program Cap6Closed;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  accept
end.|}

(* Locked case strict: Go checks the strict bound, Nope accepts
   (Spending cast, r13 ADDENDUM 8(1)). *)
let locked_case_src =
  {|program Cap6CaseStrict;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0:
      require(StartsAfter(ctx.TxInfo.Validity, 1000));
      accept;
    constr 1:
      accept;
  end;
end.|}

(* Older-route twin: the same Go/Nope case through the general
   case-arm walk. A flat strict require is refused on the older route
   (the teaching walk has no strict leg — PASC-P5-E022, pinned below);
   the case arm is the twin anchor for strict semantics. *)
let twin_strict_src =
  {|program CaseStrict;
params Context
purpose spending
type Act = (Go, No);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Validity.StartsAfter(1000);
    accept
  end;
  No: begin
    accept
  end
  end
end.
|}

(* Older-route flat strict: refused at compile time (PASC-P5-E022) —
   the teaching walk has no strict leg. The locked route compiles the
   same shape with the shared strict walk (one-directional loosening,
   no accepted program changes verdict). *)
let twin_flat_strict_src =
  {|program FlatStrict;
params Context
purpose spending
begin
  require Context.Validity.StartsAfter(1000);
  accept
end.
|}

(* Older-route closed control. *)
let twin_closed_src =
  {|program ClosedOnly;
params Context
purpose spending
begin
  require Context.Validity.StartsAtOrAfter(1000);
  accept
end.
|}

(* Locked datum-deadline leg through a spending cast. *)
let locked_datum_src =
  {|program Cap6StrictDatum;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    owner: PaymentKeyHash;
    deadline: PosixTime;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  R :=
    Spend.Datum as D;

  require(StartsAfter(ctx.TxInfo.Validity, R.deadline));
  accept
end.|}

(* Older-route datum twin: the datum leg in a Go/Nope case (flat
   strict requires are refused on the older route, teaching walk). *)
let twin_datum_src =
  {|program StrictDatum;
params Context
purpose spending
type D record
  owner: PaymentKeyHash;
  deadline: Integer;
end;
type Act = (Go, No);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Validity.StartsAfter(Datum.deadline);
    accept
  end;
  No: begin
    accept
  end
  end
end.
|}

(* Locked or composition: a mismatching strict left runs the signer
   right (the older routes have no connectives, so this cell is
   locked-only). *)
(* Lane 88 r13 (ADDENDUM 8(1), audit): the or-shape carries the
   Spending cast for both arms. *)
let locked_or_src ben_hex =
  Printf.sprintf
    {|program StrictOr;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAfter(ctx.TxInfo.Validity, 1000) or SignedBy(ctx.TxInfo, ben));
  accept
end.|} ben_hex

(* Verbatim pre-rewrite CU-057 (older route): the item-4 twin for the
   enrolled rewrite. *)
let twin_cu057_src =
  {|program Fluidswaps;
params Context
purpose spending
const hashedPassword: PaymentKeyHash = "00000000000000000000000000000000000000000000000000000000";
type SwapDatum record
  deadline: Integer;
  owner: PaymentKeyHash;
end;
type SwapAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Redeemer.Sha256(hashedPassword);
    accept
  end;
  Cancel: begin
    require Context.Validity.StartsAfter(Datum.deadline);
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end
  end
end.
|}

let neg_shell cond =
  Printf.sprintf
    {|program AfterNeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(%s);
  accept
end.|} cond

(* ------------------------------------------------------------------ *)
(* Context battery.                                                   *)
(* ------------------------------------------------------------------ *)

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
      Printf.sprintf "List [%s]"
        (String.concat ", " (List.map render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (render_data k) (render_data v))
              pairs))

let arg_of_data d = Printf.sprintf "(con data (%s))" (render_data d)

(* REAL Plutus V3 interval with a controlled finite lower bound:
   Interval = Constr 0 [LowerBound, UpperBound]; Bound = Constr 0
   [Extended, Closure]; Extended = Finite (Constr 1 [I t]);
   Closure False = Constr 0 (open), True = Constr 1 (closed). *)
let test_interval ~lower ~closed =
  let finite_ext t = U.Constr (Z.one, [ U.I (Z.of_int t) ]) in
  let closure c = U.Constr (Z.of_int (if c then 1 else 0), []) in
  let bound ext cl = U.Constr (Z.zero, [ ext; cl ]) in
  let upper = bound (finite_ext (lower + 1_000_000)) (closure false) in
  U.Constr (Z.zero, [ bound (finite_ext lower) (closure closed); upper ])

let neginf_interval =
  let neginf = U.Constr (Z.zero, []) in
  let closure c = U.Constr (Z.of_int (if c then 1 else 0), []) in
  let bound ext cl = U.Constr (Z.zero, [ ext; cl ]) in
  let finite_ext t = U.Constr (Z.one, [ U.I (Z.of_int t) ]) in
  U.Constr
    (Z.zero,
     [
       bound neginf (closure true);
       bound (finite_ext 2_000_000) (closure false);
     ])

(* Replace TxInfo field 7 (valid range) wholesale. *)
let set_valid_range (iv : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) -> (
          let rec replace_at index value = function
            | [] -> None
            | _ :: rest when index = 0 -> Some (value :: rest)
            | head :: rest -> (
                match replace_at (index - 1) value rest with
                | None -> None
                | Some rest -> Some (head :: rest))
          in
          match replace_at 7 iv fields with
          | None -> assert_failure "TxInfo has no field 7"
          | Some fields ->
              U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest))
      | _ -> assert_failure "txinfo is not a Constr")
  | _ -> assert_failure "context is not a Constr"

let spending_base =
  Fx.to_script_context_data
    (Fx.Spending
       {
         Fx.tx_id = "cap6-strict";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = "ben";
       })

let spending_ctx
    ?(range = test_interval ~lower:1001 ~closed:true)
    ?(redeemer = U.I Z.zero) () =
  match set_valid_range range spending_base with
  | U.Constr (sc_tag, [ txinfo; _; si ]) ->
      U.Constr (sc_tag, [ txinfo; redeemer; si ])
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

(* (label, lower bound, bound closed?, expected strict verdict,
   expected closed verdict). *)
let battery =
  [
    ("closed-above", 1001, true, Accept, Accept);
    ("closed-at", 1000, true, Reject, Accept);
    ("closed-below", 999, true, Reject, Reject);
    ("open-above", 1000, false, Accept, Accept);
    ("open-at", 999, false, Reject, Accept);
    ("open-below", 998, false, Reject, Reject);
  ]

let run_battery ~label uplc want =
  List.iter (fun (name, lower, closed, strict_want, closed_want) ->
      let arg =
        arg_of_data
          (spending_ctx ~range:(test_interval ~lower ~closed) ())
      in
      let expected = if want = `Strict then strict_want else closed_want in
      assert_verdict (label ^ "/" ^ name) expected
        (evaluate (label ^ "/" ^ name) uplc arg))
    battery

(* ------------------------------------------------------------------ *)
(* Cells.                                                             *)
(* ------------------------------------------------------------------ *)

(* + locked strict battery, default. *)
let test_strict_literal_battery _ =
  let uplc = compile_cli ~label:"locked strict" ~opt:"" locked_strict_src in
  run_battery ~label:"locked-default" uplc `Strict

(* + locked strict battery, -O1. *)
let test_strict_literal_battery_o1 _ =
  let uplc =
    compile_cli ~label:"locked strict -O1" ~opt:"1" locked_strict_src
  in
  run_battery ~label:"locked-O1" uplc `Strict

(* + closed control: the discriminator rows are the comparison. *)
let test_strict_closed_control _ =
  let uplc = compile_cli ~label:"locked closed" ~opt:"" locked_closed_src in
  run_battery ~label:"closed-default" uplc `Closed;
  let uplc1 = compile_cli ~label:"locked closed -O1" ~opt:"1" locked_closed_src in
  run_battery ~label:"closed-O1" uplc1 `Closed

(* + older-route closed twin retired (default and -O1): the older
   closed twin refuses with located 1:1 PASC-SURFACE-RETIRED and no
   artifact; the locked closed control keeps the closed battery. *)
let test_strict_twin_agrees _ =
  (* Lane 88 r22: the older-route closed twin retires at default and
     -O1; the locked side keeps the closed battery. *)
  assert_cli_retired ~label:"twin closed/default" ~opt:"" twin_closed_src;
  assert_cli_retired ~label:"twin closed/-O1" ~opt:"1" twin_closed_src;
  let locked = compile_cli ~label:"locked closed" ~opt:"" locked_closed_src in
  run_battery ~label:"locked-closed" locked `Closed;
  let locked1 = compile_cli ~label:"locked closed -O1" ~opt:"1" locked_closed_src in
  run_battery ~label:"locked-closed-O1" locked1 `Closed

(* + case-arm twin retired: the older case twin refuses with located
   1:1 PASC-SURFACE-RETIRED and no artifact at default and -O1; the
   locked case keeps the strict rows (default, -O1); Nope accepts;
   non-Constr redeemers reject. *)
let test_strict_case_agrees _ =
  (* Lane 88 r22: the older-route case twin retires at default and
     -O1; the locked side keeps the strict rows. *)
  assert_cli_retired ~label:"twin case/default" ~opt:"" twin_strict_src;
  assert_cli_retired ~label:"twin case/-O1" ~opt:"1" twin_strict_src;
  let locked = compile_cli ~label:"locked case" ~opt:"" locked_case_src in
  let locked1 =
    compile_cli ~label:"locked case -O1" ~opt:"1" locked_case_src
  in
  let go = U.Constr (Z.zero, []) in
  let nope = U.Constr (Z.of_int 1, []) in
  List.iter
    (fun (name, range, redeemer, want) ->
      let run tag uplc =
        let arg = arg_of_data (spending_ctx ~range ~redeemer ()) in
        assert_verdict (tag ^ "/" ^ name) want
          (evaluate (tag ^ "/" ^ name) uplc arg)
      in
      run "locked-case" locked;
      run "locked-case-O1" locked1)
    [
      ("go-closed-above", test_interval ~lower:1001 ~closed:true, go, Accept);
      ("go-closed-at", test_interval ~lower:1000 ~closed:true, go, Reject);
      ("go-closed-below", test_interval ~lower:999 ~closed:true, go, Reject);
      ("go-open-above", test_interval ~lower:1000 ~closed:false, go, Accept);
      ("go-open-at", test_interval ~lower:999 ~closed:false, go, Reject);
      ("go-open-below", test_interval ~lower:998 ~closed:false, go, Reject);
      ("nope-accepts", test_interval ~lower:999 ~closed:true, nope, Accept);
      ( "bare-bytes-reject",
        test_interval ~lower:1001 ~closed:true,
        U.B (Bytes.of_string "secret"),
        Reject );
      ("int-reject", test_interval ~lower:1001 ~closed:true, U.I Z.zero, Reject);
    ]

(* + flat strict loosening retired: the older-route flat-strict shape
   refuses with located 1:1 PASC-SURFACE-RETIRED and no artifact at
   default and -O1; the locked route compiles the shape with the
   shared strict walk (covered by the locked strict battery). *)
let test_strict_flat_loosening _ =
  (* Lane 88 r22: the older-route flat strict retires at default and
     -O1. *)
  assert_cli_retired ~label:"older flat strict retired" ~opt:""
    twin_flat_strict_src;
  assert_cli_retired ~label:"older flat strict retired -O1" ~opt:"1"
    twin_flat_strict_src

(* + datum-deadline legs hold on the locked route: the datum carries
   a 28-byte owner and deadline 1000 (the cast rejects short owners,
   so the beneficiary is ledger-accurate). The older datum twin
   retires at default and -O1. *)
let datum_base =
  Fx.to_script_context_data
    (Fx.Spending
       {
         Fx.tx_id = "cap6-strict-datum";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 1000;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = String.make 28 'd';
       })

let test_strict_datum_cells _ =
  (* Lane 88 r22: the older datum twin retires at default and -O1
     (located 1:1 PASC-SURFACE-RETIRED, no artifact); the locked datum
     leg keeps the rows. *)
  assert_cli_retired ~label:"twin datum/default" ~opt:"" twin_datum_src;
  assert_cli_retired ~label:"twin datum/-O1" ~opt:"1" twin_datum_src;
  let uplc = compile_cli ~label:"locked datum" ~opt:"" locked_datum_src in
  let uplc1 = compile_cli ~label:"locked datum -O1" ~opt:"1" locked_datum_src in
  (* The locked datum program is flat: every row uses the Go redeemer
     so the leg runs. *)
  let go = U.Constr (Z.zero, []) in
  List.iter
    (fun (name, lower, closed, want) ->
      let base = set_valid_range (test_interval ~lower ~closed) datum_base in
      let arg =
        arg_of_data
          (match base with
          | U.Constr (sc_tag, [ txinfo; _; si ]) ->
              U.Constr (sc_tag, [ txinfo; go; si ])
          | _ -> assert_failure "context is not Constr")
      in
      assert_verdict ("locked-datum/" ^ name) want
        (evaluate ("locked-datum/" ^ name) uplc arg);
      assert_verdict ("locked-datum-O1/" ^ name) want
        (evaluate ("locked-datum-O1/" ^ name) uplc1 arg))
    [
      ("closed-above", 1001, true, Accept);
      ("closed-at", 1000, true, Reject);
      ("open-at", 999, false, Reject);
      ("open-above", 1000, false, Accept);
    ]

(* + or composition (locked-only): a mismatching strict left runs the
   signer right. *)
let test_strict_or_composes _ =
  let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b" in
  let decode_hex s =
    match Cabol_backend.Residual_line_dsl.decode_hex s with
    | Some bytes -> Bytes.to_string bytes
    | None -> failwith "ben is not hex"
  in
  let ben = decode_hex ben_hex in
  let uplc = compile_cli ~label:"locked or" ~opt:"" (locked_or_src ben_hex) in
  let uplc1 = compile_cli ~label:"locked or -O1" ~opt:"1" (locked_or_src ben_hex) in
  let run label uplc' range signatories want =
    let base =
      Fx.to_script_context_data ~signatories
        (Fx.Spending
           {
             Fx.tx_id = "cap6-or";
             out_index = 0;
             redeemer_int = 0;
             deadline_posix_ms = 0;
             lovelace_have = 100;
             lovelace_need = 0;
             datum_beneficiary = "ben";
           })
    in
    let arg = arg_of_data (set_valid_range range base) in
    assert_verdict label want (evaluate label uplc' arg)
  in
  (* Mismatching strict left + present signer: the right runs. *)
  run "or/mismatch+signer-accepts" uplc
    (test_interval ~lower:999 ~closed:true)
    [ ben ] Accept;
  run "or-O1/mismatch+signer-accepts" uplc1
    (test_interval ~lower:999 ~closed:true)
    [ ben ] Accept;
  (* Mismatching strict left + absent signer: rejects. *)
  run "or/mismatch+nosigner-rejects" uplc
    (test_interval ~lower:999 ~closed:true)
    [] Reject;
  (* Matching strict left + absent signer: the left accepts. *)
  run "or/match+nosigner-accepts" uplc
    (test_interval ~lower:1001 ~closed:true)
    [] Accept

(* + degenerate ranges reject on the locked route: a NegInf lower
   bound is leg-false (effective -inf never reaches the deadline, so
   the bare require rejects at the top level; lane 88 r33 proves the
   `or`/`not` composition in test_ep_lazy_reads), and a malformed range
   faults fail-closed. The Go redeemer runs the leg. The older-route case
   twin agrees (pinned in test_strict_case_agrees). *)
let test_strict_degenerate _ =
  let uplc = compile_cli ~label:"locked case" ~opt:"" locked_case_src in
  let go = U.Constr (Z.zero, []) in
  List.iter
    (fun (name, range) ->
      let arg = arg_of_data (spending_ctx ~range ~redeemer:go ()) in
      assert_verdict ("locked-degenerate/" ^ name) Reject
        (evaluate ("locked-degenerate/" ^ name) uplc arg))
    [
      ("neginf", neginf_interval);
      ("malformed", U.B (Bytes.of_string "bad-range"));
    ]

(* − located checker refusals, no artifact. *)
let test_strict_refusals _ =
  assert_cli_refuses ~label:"bytes deadline" ~code:"PASC-EP-E008"
    (neg_shell "StartsAfter(ctx.TxInfo.Validity, 'soon')");
  assert_cli_refuses ~label:"non-validity first operand" ~code:"PASC-EP-E008"
    (neg_shell "StartsAfter(ctx.TxInfo, 1000)");
  assert_cli_refuses ~label:"one operand" ~code:"PASC-EP-E008"
    (neg_shell "StartsAfter(ctx.TxInfo.Validity)");
  assert_cli_refuses ~label:"three operands" ~code:"PASC-EP-E008"
    (neg_shell "StartsAfter(ctx.TxInfo.Validity, 1000, 1001)");
  assert_cli_refuses ~label:"unknown predicate" ~code:"PASC-EP-E008"
    (neg_shell "StartsWhenever(ctx.TxInfo.Validity, 1000)")

(* R enrolled CU-057 rewrite agrees with the verbatim original:
   the Claim arm is dead by construction on both (the 56-zero const
   never matches); the Cancel arm follows the strict bound. The
   CU-057 datum is Constr 0 [I deadline; B owner], unlike the vesting
   fixture, so the Just payload is replaced wholesale (the older twin
   reads the same datum through its own declared record). *)
let set_datum (d : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, [ txinfo; redeemer; si ]) -> (
      match si with
      | U.Constr (si_tag, [ outref; maybe ]) -> (
          match maybe with
          | U.Constr (just_tag, [ _ ]) ->
              let si' =
                U.Constr (si_tag, [ outref; U.Constr (just_tag, [ d ]) ])
              in
              U.Constr (sc_tag, [ txinfo; redeemer; si' ])
          | _ -> assert_failure "scriptinfo datum is not a Just payload")
      | _ -> assert_failure "scriptinfo is not Constr [outref; datum]")
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

let owner28 = String.make 28 'o'
let cu057_datum = U.Constr (Z.zero, [ U.I (Z.of_int 1000); U.B (Bytes.of_string owner28) ])

let exemplar_ctx ~range ~signatories ~redeemer =
  let base =
    Fx.to_script_context_data ~signatories
      (Fx.Spending
         {
           Fx.tx_id = "cap6-cu057";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 100;
           lovelace_need = 0;
           datum_beneficiary = "ben";
         })
  in
  match set_datum cu057_datum (set_valid_range range base) with
  | U.Constr (sc_tag, [ txinfo; _; si ]) ->
      U.Constr (sc_tag, [ txinfo; redeemer; si ])
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

let test_strict_exemplar _ =
  (* Lane 88 r22: the verbatim CU-057 original (older route) retires
     at default and -O1 (located 1:1 PASC-SURFACE-RETIRED, no
     artifact); the enrolled rewrite keeps the exemplar rows.
     Lane 88 r31: the rewrite carries PAS-26 script parameters, so the
     enrolled instance must deploy the sidecar — the unvalued audit
     form is not deployable and misclassifies as Accept. *)
  assert_cli_retired ~label:"CU-057 original/default" ~opt:"" twin_cu057_src;
  assert_cli_retired ~label:"CU-057 original/-O1" ~opt:"1" twin_cu057_src;
  let locked_src = read_file cu057_path in
  let params =
    "corpus-idiomatic/cardano-2026-08-29/r31-batteries/CU-057.params.json"
  in
  let locked =
    compile_cli ~label:"enrolled CU-057" ~opt:"" ~params locked_src
  in
  let locked1 =
    compile_cli ~label:"enrolled CU-057 -O1" ~opt:"1" ~params locked_src
  in
  let claim_empty = U.Constr (Z.zero, []) in
  let claim_payload = U.Constr (Z.zero, [ U.B (Bytes.of_string "secret") ]) in
  let cancel = U.Constr (Z.of_int 1, []) in
  (* Lane 88 r31: owner is the deployed param (sidecar 0x11 * 28), not
     the r30 datum-carried owner28. *)
  let owner_param = String.make 28 '\x11' in
  List.iter
    (fun (name, range, signatories, redeemer, want) ->
      let arg = arg_of_data (exemplar_ctx ~range ~signatories ~redeemer) in
      assert_verdict ("locked-cu057/" ^ name) want
        (evaluate ("locked-cu057/" ^ name) locked arg);
      assert_verdict ("locked-cu057-O1/" ^ name) want
        (evaluate ("locked-cu057-O1/" ^ name) locked1 arg))
    [
      (* Claim arm: dead by construction on both. *)
      ( "claim-empty",
        test_interval ~lower:1001 ~closed:true,
        [ owner_param ],
        claim_empty,
        Reject );
      ( "claim-payload",
        test_interval ~lower:1001 ~closed:true,
        [ owner_param ],
        claim_payload,
        Reject );
      (* Cancel arm: strict bound + owner signature. *)
      ( "cancel-accepts",
        test_interval ~lower:1001 ~closed:true,
        [ owner_param ],
        cancel,
        Accept );
      ( "cancel-at-rejects",
        test_interval ~lower:1000 ~closed:true,
        [ owner_param ],
        cancel,
        Reject );
      ( "cancel-open-at-rejects",
        test_interval ~lower:999 ~closed:false,
        [ owner_param ],
        cancel,
        Reject );
      ( "cancel-open-above-accepts",
        test_interval ~lower:1000 ~closed:false,
        [ owner_param ],
        cancel,
        Accept );
      ( "cancel-unsigned-rejects",
        test_interval ~lower:1001 ~closed:true,
        [],
        cancel,
        Reject );
      (* Dispatch rejects non-Constr redeemers on both. *)
      ( "bare-bytes-rejects",
        test_interval ~lower:1001 ~closed:true,
        [ owner_param ],
        U.B (Bytes.of_string "secret"),
        Reject );
      ( "int-rejects",
        test_interval ~lower:1001 ~closed:true,
        [ owner_param ],
        U.I Z.zero,
        Reject );
    ]

let suite =
  "ep-starts-after"
  >::: [
         "locked strict battery accepts above, rejects at/below"
         >:: test_strict_literal_battery;
         "locked strict battery agrees at -O1"
         >:: test_strict_literal_battery_o1;
         "closed control accepts the discriminator rows"
         >:: test_strict_closed_control;
         "older-route closed twin retired, locked battery holds"
         >:: test_strict_twin_agrees;
         "case-arm twin retired, locked rows hold incl. Nope-accepts"
         >:: test_strict_case_agrees;
         "flat-strict retired on the older route"
         >:: test_strict_flat_loosening;
         "datum-deadline legs hold on locked, retired on twin (default, -O1)"
         >:: test_strict_datum_cells;
         "degenerate ranges reject on the locked route"
         >:: test_strict_degenerate;
         "or-left strict composes (locked-only)"
         >:: test_strict_or_composes;
         "checker refusals (E008 locked)" >:: test_strict_refusals;
         "enrolled CU-057 rewrite holds, original retired"
         >:: test_strict_exemplar;
       ]

let () = run_test_tt_main suite
