(* EQ identical-matrices round: the decode of context Data is total.

   Before every unwrap of a Data value that comes from the script context
   the general lowering tests the Data kind; every record is checked for its
   constructor tag and exact field count (the end of the list is tested
   before every head or tail step); a declared PaymentKeyHash is 28 bytes.
   A malformed value ends in the script's explicit reject (the error term),
   never in a builtin fault. The laws are PasCard's (Ep_decode), so the
   locked fixture and PasCard's fixture give the same verdict on each
   context below.

   Value level: the real compile route and the reference evaluator. *)

open OUnit2

module Ctx = Ep_purpose_context
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast

let project_root =
  let rec search directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then failwith "no project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let fixture name =
  Filename.concat project_root ("test/family/locked_fc01/family_vesting_claim." ^ name)

let read_file path = In_channel.with_open_text path In_channel.input_all

let constr tag fields = U.Constr (Z.of_int tag, fields)
let bytes s = U.B (Bytes.of_string s)
let int n = U.I (Z.of_int n)

let ben = String.make 28 'b'
let other = String.make 28 'o'
let deadline = 1_000

let finite t = constr 1 [ int t ]
let bound extended closed = constr 0 [ extended; constr (if closed then 1 else 0) [] ]
let range lower upper = constr 0 [ lower; upper ]

(* Navigate Constr fields and Data lists by index; replace one node. *)
let rec set path value node =
  match path, node with
  | [], _ -> value
  | i :: rest, U.Constr (tag, fields) ->
      U.Constr (tag, List.mapi (fun k f -> if k = i then set rest value f else f) fields)
  | i :: rest, U.DataList items ->
      U.DataList (List.mapi (fun k f -> if k = i then set rest value f else f) items)
  | _ -> failwith "set: bad path"

let rec drop_last path node =
  match path, node with
  | [], U.Constr (tag, fields) ->
      U.Constr (tag, List.filteri (fun k _ -> k < List.length fields - 1) fields)
  | i :: rest, U.Constr (tag, fields) ->
      U.Constr (tag, List.mapi (fun k f -> if k = i then drop_last rest f else f) fields)
  | _ -> failwith "drop_last: bad path"

let vesting_ctx ?(signatories = [ ben ]) ?(lower = bound (finite deadline) true)
    ?(upper = bound (constr 2 []) false) ?(out_ref = constr 0 [ bytes "id"; int 0 ]) () =
  Ctx.spending_data ~signatories ()
  |> set [ 0; 7 ] (range lower upper)
  |> set [ 0; 8 ] (U.DataList (List.map bytes signatories))
  |> set [ 2; 0 ] out_ref
  |> set [ 2; 1 ] (constr 0 [ constr 0 [ bytes ben; int deadline ] ])

let accepting = vesting_ctx ()

let compile_abas name source =
  Ctx.compile_ok name ~filename:(name ^ ".abas") source

let compile_abas_o1 name ~filename source =
  let out =
    Cabol_adabasic.Adabasic_canonical_cli.compile_source_with
      ~requested_optimization:Cabol_common.Optimization_level.O1
      ~filename source
  in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None -> assert_failure (name ^ " o1 did not compile")

let outcome_string arts ctx =
  Cabol_backend.Eval_reference.string_of_outcome
    (Cabol_backend.Eval_reference.evaluate_validator_with_data arts ctx)

(* D2 (2026-11-05): at default the kind probe is dropped where the guarded
   builtin faults identically; those rows fault. At -O1 every named check
   stays. *)
let named_reject = "Failure(\"error term\")"
let unb_fault = "Failure(\"unBData: expected B Data\")"
let uni_fault = "Failure(\"unIData: expected I Data\")"

let assert_reject_d2 arts arts_o1 label data ~default =
  let default_outcome = outcome_string arts data in
  (if default_outcome <> default then
     assert_failure
       (label ^ ": default=" ^ default_outcome ^ " want=" ^ default));
  let o1_outcome = outcome_string arts_o1 data in
  if o1_outcome <> named_reject then
    assert_failure (label ^ ": o1=" ^ o1_outcome ^ " want=" ^ named_reject)

(* D2 (2026-11-05): the total-decode gate drops its kind probes where the
   guarded unwrap faults identically; those rows fault at default. At -O1
   every named check stays. *)
let malformed_default =
  let u = "Failure(\"unConstrData: expected Constr Data\")" in
  [ ("context is an integer", u);
    ("TxInfo is an integer", u);
    ("validity range is an integer", u);
    ("lower bound is an integer", u);
    ("extended bound is an integer", u);
    ("finite time is bytes", uni_fault);
    ("closure is an integer", u);
    ("ScriptInfo is an integer", u);
    ("signatories are an integer",
     "Failure(\"unListData: expected Data (DataList _)\")");
    ("a signatory is an integer", unb_fault);
    ("a later signatory is an integer", unb_fault);
    ("the datum option is an integer", u);
    ("the datum is an integer", u);
    ("the beneficiary is an integer", unb_fault);
    ("the deadline is bytes", uni_fault) ]

let assert_malformed_both arts arts_o1 label ctx =
  let default =
    match List.assoc_opt label malformed_default with
    | Some d -> d
    | None -> named_reject
  in
  assert_reject_d2 arts arts_o1 label ctx ~default

(* ------------------------------------------------------------------ *)
(* The malformed side: each class of value the route decodes.           *)

(* (label, context, must the validity-only program reject it? -- true
   when the program reads the value, plus the ledger-built Maybe
   envelope rows that reject even unread per user decision
   2026-11-09.) *)
let malformed =
  let c = accepting in
  [ ("context is an integer", int 0, true);
    ("context has two fields",
     (match c with U.Constr (t, [ a; b; _ ]) -> U.Constr (t, [ a; b ]) | _ -> c), true);
    ("context has the wrong tag",
     (match c with U.Constr (_, f) -> U.Constr (Z.of_int 3, f) | _ -> c), true);
    ("TxInfo is an integer", set [ 0 ] (int 0) c, true);
    ("TxInfo has 15 fields", drop_last [ 0 ] c, true);
    ("validity range is an integer", set [ 0; 7 ] (int 0) c, true);
    ("validity range has one field", set [ 0; 7 ] (constr 0 [ bound (finite deadline) true ]) c, true);
    ("lower bound is an integer", set [ 0; 7; 0 ] (int 0) c, true);
    ("lower bound has one field", set [ 0; 7; 0 ] (constr 0 [ finite deadline ]) c, true);
    ("extended bound is an integer", set [ 0; 7; 0; 0 ] (int 0) c, true);
    ("finite bound has no time", set [ 0; 7; 0; 0 ] (constr 1 []) c, true);
    ("finite time is bytes", set [ 0; 7; 0; 0 ] (constr 1 [ bytes "x" ]) c, true);
    ("closure is an integer", set [ 0; 7; 0; 1 ] (int 0) c, true);
    ("closure has a field", set [ 0; 7; 0; 1 ] (constr 1 [ int 0 ]) c, true);
    ("ScriptInfo is an integer", set [ 2 ] (int 0) c, true);
    ("signatories are an integer", set [ 0; 8 ] (int 0) c, false);
    ("a signatory is an integer", set [ 0; 8 ] (U.DataList [ int 0 ]) c, false);
    ("a signatory is 27 bytes", set [ 0; 8 ] (U.DataList [ bytes (String.make 27 'x') ]) c, false);
    ("a later signatory is an integer",
     set [ 0; 8 ] (U.DataList [ bytes ben; int 0 ]) c, false);
    (* B3: the Maybe envelope is ledger-built ScriptInfo payload, so it
       rejects even unread (user decision 2026-11-09). The datum CONTENTS
       rows below stay unread-accepted. *)
    ("the datum option is an integer", set [ 2; 1 ] (int 0) c, true);
    ("Just has no payload", set [ 2; 1 ] (constr 0 []) c, true);
    ("the datum is an integer", set [ 2; 1; 0 ] (int 0) c, false);
    ("the datum has one field", set [ 2; 1; 0 ] (constr 0 [ bytes ben ]) c, false);
    ("the beneficiary is an integer", set [ 2; 1; 0; 0 ] (int 0) c, false);
    ("the beneficiary is 27 bytes", set [ 2; 1; 0; 0 ] (bytes (String.make 27 'x')) c, false);
    ("the deadline is bytes", set [ 2; 1; 0; 1 ] (bytes "x") c, false) ]

let test_fixture_malformed _ =
  let arts = compile_abas "fixture" (read_file (fixture "abas")) in
  let arts_o1 =
    compile_abas_o1 "fixture" ~filename:"fixture.abas"
      (read_file (fixture "abas"))
  in
  Ctx.accept arts "fixture accepts the accepting context" accepting;
  List.iter
    (fun (label, ctx, _) -> assert_malformed_both arts arts_o1 label ctx)
    malformed

(* A second program on the same (general) route: it reads the validity
   lower bound only. The classes of values it decodes reject explicitly.
   Values it never reads are not checked -- except the ledger-built
   ScriptInfo payload envelope (user decision 2026-11-09, lane 61r2 B3):
   the general route proves the per-purpose payload shape for every
   purpose, so a malformed Maybe envelope rejects even though the
   program never reads the datum. Datum CONTENTS and TxInfo field
   contents stay readers' business and are still ignored when unread. *)
let time_lock =
  String.concat "\n"
    [ "CONTRACT Second"; "TARGET PlutusV3"; "VALIDATOR V"; "  SPENDING CONTEXT Ctx";
      "  REQUIRE Ctx.ValidityStart >= 1000"; "  ACCEPT"; "END VALIDATOR";
      "END CONTRACT"; "" ]

let test_second_program _ =
  let arts = compile_abas "second" time_lock in
  let arts_o1 = compile_abas_o1 "second" ~filename:"second.abas" time_lock in
  Ctx.accept arts "second program accepts" accepting;
  List.iter
    (fun (label, ctx, read) ->
      if read then assert_malformed_both arts arts_o1 label ctx
      else Ctx.accept arts ("second ignores an unread value: " ^ label) ctx)
    malformed

(* ------------------------------------------------------------------ *)
(* The well-formed side: not too strict, and the same verdicts as the   *)
(* PasCard fixture.                                                      *)

let well_formed =
  [ ("closed finite lower at the deadline", vesting_ctx ());
    ("open finite lower below the deadline",
     vesting_ctx ~lower:(bound (finite (deadline - 1)) false) ());
    ("finite upper, closed", vesting_ctx ~upper:(bound (finite 9_999) true) ());
    ("finite upper, open", vesting_ctx ~upper:(bound (finite 9_999) false) ());
    ("negative-infinity upper", vesting_ctx ~upper:(bound (constr 0 []) true) ());
    ("positive-infinity upper", vesting_ctx ~upper:(bound (constr 2 []) true) ());
    ("two signatories, beneficiary last", vesting_ctx ~signatories:[ other; ben ] ());
    ("three signatories, beneficiary first", vesting_ctx ~signatories:[ ben; other; other ] ());
    ("empty transaction id", vesting_ctx ~out_ref:(constr 0 [ bytes ""; int 0 ]) ());
    ("negative output index", vesting_ctx ~out_ref:(constr 0 [ bytes "id"; int (-1) ]) ());
    ("long transaction id", vesting_ctx ~out_ref:(constr 0 [ bytes (String.make 40 'x'); int 7 ]) ()) ]

(* Contexts the contract itself decides: it must still be reached. *)
let policy_rejects =
  [ ("no signatory", vesting_ctx ~signatories:[] ());
    ("signatories without the beneficiary", vesting_ctx ~signatories:[ other ] ());
    ("lower bound before the deadline",
     vesting_ctx ~lower:(bound (finite (deadline - 1)) true) ());
    ("negative-infinity lower", vesting_ctx ~lower:(bound (constr 0 []) true) ());
    ("positive-infinity lower", vesting_ctx ~lower:(bound (constr 2 []) true) ()) ]

let verdict arts data =
  match Eval.evaluate_validator_with_data arts data with
  | Eval.Success (Eval.VConst U.Unit) -> `Accept
  | Eval.Failure "error term" -> `Reject_check
  | Eval.Failure _ -> `Reject_fault
  | _ -> `Other

let test_same_verdicts_as_pascard _ =
  let ada = compile_abas "fixture" (read_file (fixture "abas")) in
  let out = Cabol_pascard.Pascard.compile_file (fixture "pascard") in
  let pas =
    match out.Cabol_backend.Compile.artifacts with
    | Some a -> a
    | None -> assert_failure "PasCard fixture did not compile"
  in
  List.iter
    (fun (label, ctx) ->
      Ctx.accept ada ("AdaBasic accepts: " ^ label) ctx;
      assert_equal ~msg:("PasCard verdict: " ^ label) `Accept (verdict pas ctx))
    well_formed;
  List.iter
    (fun (label, ctx) ->
      assert_equal ~msg:("AdaBasic policy reject: " ^ label) `Reject_check
        (verdict ada ctx);
      assert_equal ~msg:("PasCard policy reject: " ^ label) `Reject_check
        (verdict pas ctx))
    policy_rejects;
  List.iter
    (fun (label, ctx, _) ->
      assert_equal ~msg:("same verdict and kind as PasCard: " ^ label)
        (verdict pas ctx) (verdict ada ctx))
    malformed


(* ------------------------------------------------------------------ *)
(* AdaBasic's own law for declared datum fields: every declared field is  *)
(* checked at the boundary, kind and declared length, whether the policy  *)
(* reads it or not. (PasCard checks a field only when the program reads   *)
(* it; this is a recorded difference.)                                    *)

let box_module =
  String.concat "\n"
    [ "MODULE BoxTypes"; "TYPE Box AS RECORD"; "  owner AS PaymentKeyHash";
      "  quota AS Integer"; "END TYPE"; "END MODULE"; "" ]

let box_source body =
  String.concat "\n"
    ([ "CONTRACT Box"; "TARGET PlutusV3"; "USES BoxTypes"; "VALIDATOR V";
       "  SPENDING CONTEXT Ctx"; "  DIM B AS Box = Ctx.Datum" ]
    @ body @ [ "  ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ])

(* The datum module sits beside the contract source, as the language's
   modules do. *)
let compile_box name source =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "eq_total_decode_%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let write file content =
    let path = Filename.concat dir file in
    Out_channel.with_open_text path (fun out -> Out_channel.output_string out content);
    path
  in
  ignore (write "BoxTypes.abas" box_module);
  let path = write (name ^ ".abas") source in
  Ctx.compile_ok name ~filename:path source

let compile_box_o1 name source =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "eq_total_decode_o1_%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let write file content =
    let path = Filename.concat dir file in
    Out_channel.with_open_text path (fun out -> Out_channel.output_string out content);
    path
  in
  ignore (write "BoxTypes.abas" box_module);
  let path = write (name ^ ".abas") source in
  compile_abas_o1 name ~filename:path source

(* BoxQuota reads only the quota; BoundUnused reads nothing. *)
let box_quota = box_source [ "  REQUIRE B.Quota >= 1" ]
let box_owner = box_source [ "  REQUIRE B.Owner IN Ctx.Signers" ]
let bound_unused = box_source []

let box_ctx owner quota =
  accepting |> set [ 2; 1; 0 ] (constr 0 [ owner; quota ])

let test_eager_declared_fields _ =
  let quota = compile_box "BoxQuota" box_quota in
  let quota_o1 = compile_box_o1 "BoxQuota" box_quota in
  let unused = compile_box "BoundUnused" bound_unused in
  let unused_o1 = compile_box_o1 "BoundUnused" bound_unused in
  let owner_read = compile_box "BoxOwner" box_owner in
  let owner_o1 = compile_box_o1 "BoxOwner" box_owner in
  let good = bytes ben in
  (* A well-formed unread field accepts. *)
  Ctx.accept quota "BoxQuota accepts" (box_ctx good (int 5));
  Ctx.accept unused "BoundUnused accepts" (box_ctx good (int 0));
  (* An unread declared key hash of the wrong length rejects by check at
     both levels; of the wrong kind it faults at default (D2) and rejects
     by check at -O1. *)
  List.iter
    (fun (label, owner, default) ->
      assert_reject_d2 quota quota_o1 ("BoxQuota unread owner " ^ label)
        (box_ctx owner (int 5)) ~default;
      assert_reject_d2 unused unused_o1 ("BoundUnused unread owner " ^ label)
        (box_ctx owner (int 0)) ~default)
    [ ("27 bytes", bytes (String.make 27 'x'), named_reject);
      ("29 bytes", bytes (String.make 29 'x'), named_reject);
      ("empty", bytes "", named_reject);
      ("an integer", int 3, unb_fault);
      ("a list", U.DataList [], unb_fault);
      ("a constructor", constr 0 [], unb_fault) ];
  (* An unread declared integer of the wrong kind faults at default (D2),
     rejects by check at -O1. *)
  assert_reject_d2 unused unused_o1 "BoundUnused unread quota is bytes"
    (box_ctx good (bytes "x")) ~default:uni_fault;
  assert_reject_d2 quota quota_o1 "BoxQuota read quota is bytes"
    (box_ctx good (bytes "x")) ~default:uni_fault;
  (* A malformed key that the policy reads rejects by check. *)
  Ctx.accept owner_read "BoxOwner accepts" (box_ctx good (int 0));
  assert_reject_d2 owner_read owner_o1 "BoxOwner read owner is 27 bytes"
    (box_ctx (bytes (String.make 27 'x')) (int 0)) ~default:named_reject;
  (* Lane 99 r32 B1: the whole datum (presence, tag, arity) is checked
     eagerly at the DIM statement, even when the body reads no field.
     BoundUnused reads nothing and still rejects every malformed datum
     at default and -O1 (the locked contract: "Nothing, a malformed
     datum ... rejects at the DIM statement"). *)
  let unconstr_fault = "Failure(\"unConstrData: expected Constr Data\")" in
  let bad_datums =
    [ ("datum-less spend", constr 1 [], named_reject);
      ("wrong datum tag", constr 0 [ constr 5 [ good; int 0 ] ], named_reject);
      ("short datum", constr 0 [ constr 0 [ good ] ], named_reject);
      (* D2: the kind probe is dropped where the guarded unwrap faults
         identically; at -O1 every named check stays. *)
      ("non-constructor datum", constr 0 [ int 7 ], unconstr_fault) ]
  in
  List.iter
    (fun (label, maybe, default) ->
      let ctx = accepting |> set [ 2; 1 ] maybe in
      assert_reject_d2 unused unused_o1 ("BoundUnused " ^ label) ctx ~default;
      assert_reject_d2 quota quota_o1 ("BoxQuota " ^ label) ctx ~default)
    bad_datums

(* ------------------------------------------------------------------ *)
(* No signer limit: the whole list is walked, whatever its length, and    *)
(* every element is still checked as 28-byte bytes.                       *)

let signer k = String.make 28 (Char.chr (65 + (k mod 26)))

let signers_with_beneficiary n position =
  let others = List.init (n - 1) (fun k -> signer k) in
  match position with
  | `First -> ben :: others
  | `Last -> others @ [ ben ]
  | `Middle ->
      let h = (n - 1) / 2 in
      List.filteri (fun k _ -> k < h) others @ [ ben ]
      @ List.filteri (fun k _ -> k >= h) others

let test_no_signer_limit _ =
  let ada = compile_abas "fixture" (read_file (fixture "abas")) in
  let ada_o1 =
    compile_abas_o1 "fixture" ~filename:"fixture.abas"
      (read_file (fixture "abas"))
  in
  let out = Cabol_pascard.Pascard.compile_file (fixture "pascard") in
  let pas =
    match out.Cabol_backend.Compile.artifacts with
    | Some a -> a
    | None -> assert_failure "PasCard fixture did not compile"
  in
  List.iter
    (fun n ->
      List.iter
        (fun (pname, position) ->
          let ctx = vesting_ctx ~signatories:(signers_with_beneficiary n position) () in
          let label = Printf.sprintf "%d signers, beneficiary %s" n pname in
          Ctx.accept ada ("AdaBasic accepts " ^ label) ctx;
          assert_equal ~msg:("PasCard verdict: " ^ label) `Accept (verdict pas ctx))
        [ ("first", `First); ("in the middle", `Middle); ("last", `Last) ])
    [ 9; 10; 16; 100 ];
  (* Without the beneficiary the contract still decides. *)
  let no_ben = vesting_ctx ~signatories:(List.init 100 signer) () in
  assert_equal ~msg:"100 signers without the beneficiary" `Reject_check
    (verdict ada no_ben);
  assert_equal ~msg:"PasCard agrees" `Reject_check (verdict pas no_ben);
  (* A malformed element at position 9 or later still rejects: a
     wrong-kind element faults at default (D2) and rejects by check at -O1;
     a wrong-length element rejects by check at both levels, also after a
     match. PasCard agrees exactly: its signers gate drops the same kind
     probe under D2. *)
  List.iter
    (fun (label, bad, default, pas_default) ->
      List.iter
        (fun pos ->
          let sigs = List.init 12 (fun k -> bytes (if k = 0 then ben else signer k)) in
          let sigs = List.mapi (fun k s -> if k = pos then bad else s) sigs in
          let ctx = vesting_ctx () |> set [ 0; 8 ] (U.DataList sigs) in
          assert_reject_d2 ada ada_o1
            (Printf.sprintf "%s at position %d" label (pos + 1)) ctx ~default;
          assert_equal ~msg:("PasCard: " ^ label) pas_default (verdict pas ctx))
        [ 8; 9; 11 ])
    [ ("an integer signer", int 7, unb_fault, `Reject_fault);
      ("a 27-byte signer", bytes (String.make 27 'x'), named_reject,
       `Reject_check) ]

(* ------------------------------------------------------------------ *)
(* Static side: the context signer view is a private nominal type, so no  *)
(* source-declared bounded list (MAX 256 included) accepts it.            *)

let signers_view_source ~bound ~body =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3";
      "TYPE Signers AS LIST OF PaymentKeyHash MAX " ^ bound; "VALIDATOR V";
      "    SPENDING CONTEXT Ctx" ]
  ^ "\n" ^ String.concat "\n" body
  ^ "\nEND VALIDATOR\nEND CONTRACT\n"

let test_signer_view_not_assignable _ =
  List.iter
    (fun bound ->
      List.iter
        (fun (form, body) ->
          let src = signers_view_source ~bound ~body:(body @ [ "    ACCEPT" ]) in
          match Cabol_adabasic.Basic_check.check_source ~filename:"view.abas" src with
          | Ok _ ->
              assert_failure
                (Printf.sprintf "%s into Signers MAX %s was accepted" form bound)
          | Error error ->
              assert_equal ~msg:(form ^ " MAX " ^ bound) "ABAS-E2206"
                error.Cabol_adabasic.Syntax.code;
              let message = error.Cabol_adabasic.Syntax.message in
              let contains needle =
                let n = String.length needle and m = String.length message in
                let rec at i = i + n <= m && (String.sub message i n = needle || at (i + 1)) in
                at 0
              in
              assert_bool "the diagnostic names the view readably"
                (contains "the context signer view");
              assert_bool "the private name is never shown"
                (not (contains "<context-signers>")))
        [ ("assignment", [ "    DIM S AS Signers"; "    S = Ctx.Signers" ]);
          ("COMPUTE", [ "    COMPUTE S AS Signers = Ctx.Signers" ]) ])
    [ "256"; "8" ]

let test_signer_view_still_usable _ =
  (* Membership through IN and through SIGNER_PRESENT keeps working, and
     the run time enforces no count (not even 256). *)
  let in_source =
    String.concat "\n"
      [ "CONTRACT T"; "TARGET PlutusV3"; "USES VestingDatumV1"; "VALIDATOR V";
        "    SPENDING CONTEXT Ctx"; "    DIM D AS VestingDatum = Ctx.Datum";
        "    REQUIRE D.beneficiary IN Ctx.Signers"; "    ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let arts = compile_abas "view-in" in_source in
  let many = List.init 299 signer @ [ ben ] in
  Ctx.accept arts "300 signers, beneficiary last" (vesting_ctx ~signatories:many ());
  Ctx.accept arts "fixture's 300 signers"
    (vesting_ctx ~signatories:(ben :: List.init 299 signer) ());
  let fixture_arts = compile_abas "fixture" (read_file (fixture "abas")) in
  Ctx.accept fixture_arts "fixture accepts 300 signers" (vesting_ctx ~signatories:many ())

(* ------------------------------------------------------------------ *)
(* Lane l99 r11 (DEBT-ABAS-D2-FAULTS residue): the short-TxInfo,          *)
(* range/output kind and redeemer-shape rows are named rejections at     *)
(* -O1 on every residual route that reads them; at default the decided  *)
(* kind probes drop and the same rows fault, with zero byte change.     *)
(* Each program below reads one residue field through the route the     *)
(* review-r1 d2 probe faulted on: flat signer/deadline/message/hash     *)
(* legs, the flat CONTEXT paid leg, a WITH-datum nested arm (signer,    *)
(* validity, paid) and a redeemer CONSTR dispatch.  The accept cell     *)
(* keeps accepting at both levels; every mutant row faults at default   *)
(* and hits the error term at -O1.                                       *)

let ben28 = String.make 28 'b'
let ben28_hex = String.concat "" (List.init 28 (fun _ -> "62"))
let c28 = String.make 28 'c'

let r11_signer_flat =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      Printf.sprintf "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))"
        ben28_hex;
      "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]

let r11_count_flat =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      Printf.sprintf
        "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\")) AND \
         TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))"
        ben28_hex
        (String.concat "" (List.init 28 (fun _ -> "63")));
      "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]

let r11_deadline_flat =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)"; "ACCEPT";
      "END VALIDATOR"; "END CONTRACT"; "" ]

let r11_message_flat =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      "REQUIRE TRANSACTION_REDEEMER_MESSAGE(\"Hello, World!\")"; "ACCEPT";
      "END VALIDATOR"; "END CONTRACT"; "" ]

let r11_hash_flat =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      "REQUIRE SHA2_256_EQ(\"secret\", \
       \"2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b\")";
      "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]

let r11_paid_flat =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      Printf.sprintf
        "REQUIRE VALUE_PAID_TO_AT_LEAST(PaymentKeyHash(\"%s\"), 40)"
        ben28_hex;
      "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]

let r11_nested =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3";
      "TYPE VestingDatum AS RECORD"; "  beneficiary AS PaymentKeyHash";
      "  deadline AS PosixTime"; "  minimum AS Lovelace"; "END TYPE";
      "VALIDATOR V SPENDING"; "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING"; "  WITH DATUM AS VestingDatum";
      "    REQUIRE TRANSACTION_SIGNED_BY(beneficiary)";
      "    REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(deadline)";
      "    REQUIRE VALUE_PAID_TO_AT_LEAST(beneficiary, minimum)";
      "    ACCEPT"; "  END WITH"; "END WITH"; "END VALIDATOR"; "END CONTRACT";
      "" ]

let r11_dispatch =
  String.concat "\n"
    [ "CONTRACT M"; "TARGET PlutusV3"; "TYPE Claim AS CONSTR 0 ()";
      "TYPE VestingDatum AS RECORD"; "  beneficiary AS PaymentKeyHash";
      "END TYPE"; "VALIDATOR V SPENDING"; "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING"; "  WITH DATUM AS VestingDatum";
      "    MATCH Ctx.REDEEMER"; "      WHEN AS Claim"; "        ACCEPT";
      "      WHEN OTHER"; "        REJECT \"no\""; "    END MATCH";
      "  END WITH"; "END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]

let r11_accepting program =
  match program with
  | `Signer -> Ctx.spending_data ~signatories:[ ben28 ] ()
  | `Count -> Ctx.spending_data ~signatories:[ ben28; c28 ] ()
  | `Deadline ->
      Ctx.spending_data () |> set [ 0; 7 ]
      @@ range (bound (finite deadline) true) (bound (constr 2 []) false)
  | `Message ->
      Ctx.spending_data ~signatories:[] () |> set [ 1 ]
      @@ bytes "Hello, World!"
  | `Hash ->
      Ctx.spending_data ~signatories:[] () |> set [ 1 ] @@ bytes "secret"
  | `Paid -> Ctx.spending_data ~signatories:[] ~outputs:[ (ben28, 50) ] ()
  | `Nested ->
      Ctx.spending_data ~signatories:[ ben28 ] ~outputs:[ (ben28, 50) ] ()
      |> set [ 0; 7 ]
      @@ range (bound (finite deadline) true) (bound (constr 2 []) false)
      |> set [ 2; 1; 0 ] @@ constr 0 [ bytes ben28; int deadline; int 40 ]
  | `Dispatch ->
      Ctx.spending_data ~signatories:[] ()
      |> set [ 1 ] @@ constr 0 []
      |> set [ 2; 1; 0 ] @@ constr 0 [ bytes ben28 ]

let r11_sources = function
  | `Signer -> r11_signer_flat
  | `Count -> r11_count_flat
  | `Deadline -> r11_deadline_flat
  | `Message -> r11_message_flat
  | `Hash -> r11_hash_flat
  | `Paid -> r11_paid_flat
  | `Nested -> r11_nested
  | `Dispatch -> r11_dispatch

(* (mutant label, context edit).  The -O1 outcome is always the named
   error term; the default outcome is the decided fault. *)
let r11_mutants program accepting =
  let short15 = ("TxInfo has 15 fields", drop_last [ 0 ] accepting) in
  let empty0 = ("TxInfo is empty", set [ 0 ] (constr 0 []) accepting) in
  match program with
  | `Signer | `Count -> [ short15; empty0 ]
  | `Deadline ->
      [ short15; empty0;
        ("validity range is an integer", set [ 0; 7 ] (int 0) accepting) ]
  | `Message | `Hash ->
      (* These legs never read TxInfo: short lists keep accepting at both
         levels.  Only the redeemer shape is decoded. *)
      [ ("redeemer is a list", set [ 1 ] (U.DataList []) accepting) ]
  | `Paid ->
      [ short15; empty0;
        ("outputs are an integer", set [ 0; 2 ] (int 0) accepting) ]
  | `Nested ->
      [ short15; empty0;
        ("validity range is an integer", set [ 0; 7 ] (int 0) accepting);
        ("outputs are an integer", set [ 0; 2 ] (int 0) accepting) ]
  | `Dispatch ->
      [ ("redeemer is a list", set [ 1 ] (U.DataList []) accepting) ]

let test_r11_d2_residue _ =
  let tail_fault = "Failure(\"tailList: empty list\")" in
  let programs =
    [ (`Signer, "signer"); (`Count, "count"); (`Deadline, "deadline");
      (`Message, "message");
      (`Hash, "hash"); (`Paid, "paid"); (`Nested, "nested");
      (`Dispatch, "dispatch") ]
  in
  List.iter
    (fun (program, name) ->
      let source = r11_sources program in
      let arts = compile_abas name source in
      let arts_o1 = compile_abas_o1 name ~filename:(name ^ ".abas") source in
      let accepting = r11_accepting program in
      Ctx.accept arts (name ^ " accepts the accepting context") accepting;
      Ctx.accept arts_o1 (name ^ " accepts at -O1 too") accepting;
      (match program with
      | `Message | `Hash ->
          (* Unread fields stay accepted: verdict preservation at both
             levels. *)
          Ctx.accept arts (name ^ " accepts short TxInfo")
            (drop_last [ 0 ] accepting);
          Ctx.accept arts_o1 (name ^ " accepts short TxInfo at -O1 too")
            (drop_last [ 0 ] accepting)
      | _ -> ());
      List.iter
        (fun (label, ctx) ->
          let default =
            if label = "TxInfo has 15 fields" || label = "TxInfo is empty"
            then tail_fault
            else
              match program with
              | `Deadline | `Nested when label = "validity range is an integer"
                ->
                  "Failure(\"unConstrData: expected Constr Data\")"
              | `Paid | `Nested when label = "outputs are an integer" ->
                  "Failure(\"unListData: expected Data (DataList _)\")"
              | `Message | `Hash | `Dispatch
                when label = "redeemer is a list" ->
                  if program = `Dispatch then
                    "Failure(\"unConstrData: expected Constr Data\")"
                  else unb_fault
              | _ -> named_reject
          in
          assert_reject_d2 arts arts_o1 (name ^ ": " ^ label) ctx ~default)
        (r11_mutants program accepting))
    programs

(* ------------------------------------------------------------------ *)
(* Lane l99 r12 (deeper-field D2 residue, review r11 N1+N4): the range   *)
(* arity/kind rows, the output-element row, the signatory-element row   *)
(* and the redeemer-arity row are named rejections at -O1 on every      *)
(* residual route that reads them; at default the decided kind probes  *)
(* drop and the same rows fault, with zero byte change. Each program    *)
(* below reads one residue field through the route the review-r11 d2   *)
(* matrix faulted on: flat deadline/paid/signer/count legs, a          *)
(* WITH-datum nested arm (validity, paid, signer) and a CONSTR dispatch *)
(* whose Claim arm takes one field. The accept cell keeps accepting at  *)
(* both levels; every mutant row faults at default and hits the error   *)
(* term at -O1.                                                         *)

let head_fault = "Failure(\"headList: empty list\")"
let r12_tail_fault = "Failure(\"tailList: empty list\")"
let unb_element_fault = "Failure(\"unBData: expected B Data\")"

let r12_dispatch1 =
  String.concat "\n"
    [ "CONTRACT M"; "TARGET PlutusV3";
      "TYPE Claim AS CONSTR 0 (preimage AS ByteString)";
      "TYPE VestingDatum AS RECORD"; "  beneficiary AS PaymentKeyHash";
      "END TYPE"; "VALIDATOR V SPENDING"; "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING"; "  WITH DATUM AS VestingDatum";
      "    MATCH Ctx.REDEEMER"; "      WHEN AS Claim"; "        ACCEPT";
      "      WHEN OTHER"; "        REJECT \"no\""; "    END MATCH";
      "  END WITH"; "END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]

type r12_program =
  [ `Deadline | `Paid | `Signer | `Count | `Nested | `Dispatch1 ]

let r12_accepting (program : r12_program) =
  match program with
  | `Deadline -> r11_accepting `Deadline
  | `Paid -> r11_accepting `Paid
  | `Signer -> r11_accepting `Signer
  | `Count -> r11_accepting `Count
  | `Nested -> r11_accepting `Nested
  | `Dispatch1 ->
      Ctx.spending_data ~signatories:[] ()
      |> set [ 1 ] @@ constr 0 [ bytes "secret" ]
      |> set [ 2; 1; 0 ] @@ constr 0 [ bytes ben28 ]

let r12_mutants (program : r12_program) accepting =
  let range0 = ("validity range is empty", set [ 0; 7 ] (constr 0 []) accepting) in
  let range1 =
    ( "validity range has one field",
      set [ 0; 7 ]
        (constr 0 [ bound (finite deadline) true ])
        accepting )
  in
  let range_lb_int =
    ( "validity lower bound is an integer",
      set [ 0; 7 ] (constr 0 [ int 3; bound (constr 2 []) false ]) accepting )
  in
  let outputs_elem =
    ("an output is an integer", set [ 0; 2 ] (U.DataList [ int 1 ]) accepting)
  in
  let signatory_elem =
    ( "a signatory is an integer",
      set [ 0; 8 ] (U.DataList [ int 1 ]) accepting )
  in
  match program with
  | `Deadline -> [ range0; range1; range_lb_int ]
  | `Paid -> [ outputs_elem ]
  | `Signer | `Count -> [ signatory_elem ]
  | `Nested ->
      [ range0; range1; range_lb_int; outputs_elem; signatory_elem ]
  | `Dispatch1 ->
      [ ("Claim redeemer has no fields", set [ 1 ] (constr 0 []) accepting) ]

let r12_default (program : r12_program) label =
  match program with
  | `Deadline when label = "validity range is empty" -> head_fault
  | `Deadline when label = "validity range has one field" -> r12_tail_fault
  | `Deadline when label = "validity lower bound is an integer" ->
      "Failure(\"unConstrData: expected Constr Data\")"
  | `Paid | `Nested when label = "an output is an integer" ->
      "Failure(\"unConstrData: expected Constr Data\")"
  | `Signer | `Count | `Nested when label = "a signatory is an integer" ->
      unb_element_fault
  | `Dispatch1 -> r12_tail_fault
  | `Nested when label = "validity range is empty" -> head_fault
  | `Nested when label = "validity range has one field" -> r12_tail_fault
  | `Nested when label = "validity lower bound is an integer" ->
      "Failure(\"unConstrData: expected Constr Data\")"
  | _ -> named_reject

(* ------------------------------------------------------------------ *)
(* Lane l99 r13 (deeper D2 residue, review r12 N1): the lower-bound     *)
(* inner walk (empty/short bound, non-Constr extended bound,           *)
(* field-less/bytes finite value), the TxOut inner walk (field-less    *)
(* TxOut, non-Constr address) and the fc06port preimage kind are named *)
(* rejections at -O1 on every residual route that reads them; at       *)
(* default the decided kind probes drop and the same rows fault, with  *)
(* zero byte change. Each program below reads one residue field        *)
(* through the route the review-r12 d2 matrix faulted on. The accept   *)
(* cell keeps accepting at both levels.                                *)

let r13_range_mutants accepting =
  [ ( "lower bound has no fields",
      set [ 0; 7; 0 ] (constr 0 []) accepting );
    ( "lower bound has one field",
      set [ 0; 7; 0 ] (constr 0 [ finite deadline ]) accepting );
    ( "extended bound is an integer",
      set [ 0; 7; 0 ] (bound (int 3) true) accepting );
    ( "finite bound has no fields",
      set [ 0; 7; 0 ] (bound (constr 1 []) true) accepting );
    ( "finite bound is bytes",
      set [ 0; 7; 0 ] (bound (constr 1 [ bytes "x" ]) true) accepting )
  ]

let r13_paid_mutants accepting =
  [ ( "output has no fields",
      set [ 0; 2 ] (U.DataList [ constr 0 [] ]) accepting );
    ( "output has one field",
      set [ 0; 2 ] (U.DataList [ constr 0 [ constr 0 [] ] ]) accepting );
    ( "output address is an integer",
      set [ 0; 2 ] (U.DataList [ constr 0 [ int 1; int 2 ] ]) accepting )
  ]

let r13_mutants (program : r12_program) accepting =
  match program with
  | `Deadline -> r13_range_mutants accepting
  | `Paid -> r13_paid_mutants accepting
  | `Signer | `Count -> []
  | `Nested -> r13_range_mutants accepting @ r13_paid_mutants accepting
  | `Dispatch1 ->
      [ ("claim preimage is an integer", set [ 1 ] (constr 0 [ int 1 ]) accepting) ]

let r13_default label =
  match label with
  | "lower bound has no fields" -> head_fault
  | "lower bound has one field" -> head_fault
  | "extended bound is an integer" ->
      "Failure(\"unConstrData: expected Constr Data\")"
  | "finite bound has no fields" -> head_fault
  | "finite bound is bytes" -> uni_fault
  | "output has no fields" -> head_fault
  | "output has one field" -> head_fault
  | "output address is an integer" ->
      "Failure(\"unConstrData: expected Constr Data\")"
  | "claim preimage is an integer" -> unb_fault
  | _ -> named_reject

(* Lane l99 r13 (review r12 N1, fc06port row): the Claim arm reads its
   preimage through the standalone redeemer helper because the hashlock
   REQUIRE precedes the signer leg (legacy arm). The preimage kind is
   named at -O1 and faults unBData at default. *)
let r13_legacy =
  String.concat "\n"
    [ "CONTRACT M"; "TARGET PlutusV3";
      "TYPE Claim AS CONSTR 0 (preimage AS ByteString)";
      "TYPE LockDatum AS RECORD"; "  buyer AS PaymentKeyHash";
      "  lock AS ByteString"; "END TYPE";
      "VALIDATOR V SPENDING"; "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING"; "  WITH DATUM AS LockDatum";
      "    MATCH Ctx.REDEEMER"; "      WHEN AS Claim";
      "        REQUIRE SHA2_256_EQ(preimage, lock)";
      "        REQUIRE TRANSACTION_SIGNED_BY(buyer)"; "        ACCEPT";
      "      WHEN OTHER"; "        REJECT \"no\""; "    END MATCH";
      "  END WITH"; "END WITH"; "END VALIDATOR"; "END CONTRACT"; "" ]

let test_r13_legacy_redeemer _ =
  let digest =
    "\x2b\xb8\x0d\x53\x7b\x1d\xa3\xe3\x8b\xd3\x03\x61\xaa\x85\x56\x86\xbd\xe0\xea\xcd\x71\x62\xfe\xf6\xa2\x5f\xe9\x7b\xf5\x27\xa2\x5b"
  in
  let accepting =
    Ctx.spending_data ~signatories:[ ben ] ()
    |> set [ 1 ] (constr 0 [ bytes "secret" ])
    |> set [ 2; 1; 0 ] (constr 0 [ bytes ben; bytes digest ])
  in
  let arts = compile_abas "r13-legacy" r13_legacy in
  let arts_o1 =
    compile_abas_o1 "r13-legacy" ~filename:"r13-legacy.abas" r13_legacy
  in
  Ctx.accept arts "r13-legacy accepts the accepting context" accepting;
  Ctx.accept arts_o1 "r13-legacy accepts at -O1 too" accepting;
  assert_reject_d2 arts arts_o1
    "r13-legacy: claim preimage is an integer"
    (set [ 1 ] (constr 0 [ int 1 ]) accepting)
    ~default:unb_fault

let test_r13_d2_residue _ =
  let programs =
    [ (`Deadline, "r13-deadline"); (`Paid, "r13-paid");
      (`Nested, "r13-nested"); (`Dispatch1, "r13-dispatch1") ]
  in
  List.iter
    (fun (program, name) ->
      let source =
        match program with
        | `Dispatch1 -> r12_dispatch1
        | `Deadline -> r11_deadline_flat
        | `Paid -> r11_paid_flat
        | `Signer -> r11_signer_flat
        | `Count -> r11_count_flat
        | `Nested -> r11_nested
      in
      let arts = compile_abas name source in
      let arts_o1 = compile_abas_o1 name ~filename:(name ^ ".abas") source in
      let accepting = r12_accepting program in
      Ctx.accept arts (name ^ " accepts the accepting context") accepting;
      Ctx.accept arts_o1 (name ^ " accepts at -O1 too") accepting;
      List.iter
        (fun (label, ctx) ->
          assert_reject_d2 arts arts_o1 (name ^ ": " ^ label) ctx
            ~default:(r13_default label))
        (r13_mutants program accepting))
    programs

(* ------------------------------------------------------------------ *)
(* Lane l99 r14 (deeper D2 residue, review r13 N1): the paid walk      *)
(* reads address -> credential -> hash and the ADA value fold. An      *)
(* empty address, a non-Constr/empty credential, a non-bytes hash,     *)
(* and a non-Map/non-bytes/non-integer value shape are named           *)
(* rejections at -O1 on every paid-reader route; at default the same  *)
(* rows fault, with zero byte change. Each program below reads the    *)
(* paid field through the routes the review-r13 d2 matrix faulted on. *)
(* The accept cell keeps accepting at both levels.                     *)

let unm_fault = "Failure(\"unMapData: expected Data (Map _)\")"
let unc_fault = "Failure(\"unConstrData: expected Constr Data\")"

(* Navigate Constr fields and Data lists by index; read one node. *)
let rec get path node =
  match path, node with
  | [], _ -> node
  | i :: rest, U.Constr (_, fields) -> get rest (List.nth fields i)
  | i :: rest, U.DataList items -> get rest (List.nth items i)
  | _ -> failwith "get: bad path"

let r14_paid_mutants accepting =
  let good = get [ 0; 2; 0 ] accepting in
  let bad_first = set [ 0; 0 ] (int 1) good in
  [ ( "output address has no fields",
      set [ 0; 2; 0; 0 ] (constr 0 []) accepting );
    ( "output credential is an integer",
      set [ 0; 2; 0; 0; 0 ] (int 1) accepting );
    ( "output credential is bytes",
      set [ 0; 2; 0; 0; 0 ] (bytes "xx") accepting );
    ( "output credential has no fields",
      set [ 0; 2; 0; 0; 0 ] (constr 0 []) accepting );
    ( "output credential hash is an integer",
      set [ 0; 2; 0; 0; 0; 0 ] (int 1) accepting );
    ( "first of two outputs has an integer credential",
      set [ 0; 2 ] (U.DataList [ bad_first; good ]) accepting );
    ( "output value is an integer",
      set [ 0; 2; 0; 1 ] (int 1) accepting );
    ( "output value is a list",
      set [ 0; 2; 0; 1 ] (U.DataList []) accepting );
    ( "output value is Constr",
      set [ 0; 2; 0; 1 ] (constr 0 []) accepting );
    ( "output value key is an integer",
      set [ 0; 2; 0; 1 ]
        (U.Map [ (int 1, U.Map [ (bytes "", int 50) ]) ])
        accepting );
    ( "output ADA token map is an integer",
      set [ 0; 2; 0; 1 ] (U.Map [ (bytes "", int 50) ]) accepting );
    ( "output token name is an integer",
      set [ 0; 2; 0; 1 ]
        (U.Map [ (bytes "", U.Map [ (int 1, int 50) ]) ])
        accepting );
    ( "output amount is bytes",
      set [ 0; 2; 0; 1 ]
        (U.Map [ (bytes "", U.Map [ (bytes "", bytes "x") ]) ])
        accepting );
    ( "output amount is Constr",
      set [ 0; 2; 0; 1 ]
        (U.Map [ (bytes "", U.Map [ (bytes "", constr 0 []) ]) ])
        accepting )
  ]

let r14_default label =
  match label with
  | "output address has no fields" -> head_fault
  | "output credential is an integer" -> unc_fault
  | "output credential is bytes" -> unc_fault
  | "output credential has no fields" -> head_fault
  | "output credential hash is an integer" -> unb_fault
  | "first of two outputs has an integer credential" -> unc_fault
  | "output value is an integer" -> unm_fault
  | "output value is a list" -> unm_fault
  | "output value is Constr" -> unm_fault
  | "output value key is an integer" -> unb_fault
  | "output ADA token map is an integer" -> unm_fault
  | "output token name is an integer" -> unb_fault
  | "output amount is bytes" -> uni_fault
  | "output amount is Constr" -> uni_fault
  | _ -> named_reject

let test_r14_d2_residue _ =
  let programs = [ (`Paid, "r14-paid"); (`Nested, "r14-nested") ] in
  List.iter
    (fun (program, name) ->
      let source =
        match program with
        | `Paid -> r11_paid_flat
        | `Nested -> r11_nested
        | _ -> assert_failure (name ^ ": no r14 source")
      in
      let arts = compile_abas name source in
      let arts_o1 = compile_abas_o1 name ~filename:(name ^ ".abas") source in
      let accepting = r11_accepting program in
      Ctx.accept arts (name ^ " accepts the accepting context") accepting;
      Ctx.accept arts_o1 (name ^ " accepts at -O1 too") accepting;
      List.iter
        (fun (label, ctx) ->
          assert_reject_d2 arts arts_o1 (name ^ ": " ^ label) ctx
            ~default:(r14_default label))
        (r14_paid_mutants accepting))
    programs

let test_r12_d2_residue _ =
  let programs =
    [ (`Deadline, "r12-deadline"); (`Paid, "r12-paid");
      (`Signer, "r12-signer"); (`Count, "r12-count");
      (`Nested, "r12-nested"); (`Dispatch1, "r12-dispatch1") ]
  in
  List.iter
    (fun (program, name) ->
      let source =
        match program with
        | `Dispatch1 -> r12_dispatch1
        | `Deadline -> r11_deadline_flat
        | `Paid -> r11_paid_flat
        | `Signer -> r11_signer_flat
        | `Count -> r11_count_flat
        | `Nested -> r11_nested
      in
      let arts = compile_abas name source in
      let arts_o1 = compile_abas_o1 name ~filename:(name ^ ".abas") source in
      let accepting = r12_accepting program in
      Ctx.accept arts (name ^ " accepts the accepting context") accepting;
      Ctx.accept arts_o1 (name ^ " accepts at -O1 too") accepting;
      List.iter
        (fun (label, ctx) ->
          assert_reject_d2 arts arts_o1 (name ^ ": " ^ label) ctx
            ~default:(r12_default program label))
        (r12_mutants program accepting))
    programs

let suite =
  "EQ total decode"
  >::: [ "fixture rejects each malformed class" >:: test_fixture_malformed;
         "second program on the same route" >:: test_second_program;
         "well-formed contexts, same verdicts as PasCard"
         >:: test_same_verdicts_as_pascard;
         "declared datum fields are checked eagerly" >:: test_eager_declared_fields;
         "no signer limit" >:: test_no_signer_limit;
         "signer view is not assignable to a declared list"
         >:: test_signer_view_not_assignable;
         "signer view still usable, no run-time limit"
         >:: test_signer_view_still_usable;
         "r11 D2 residue rows reject by name at -O1" >:: test_r11_d2_residue;
         "r12 D2 residue rows reject by name at -O1" >:: test_r12_d2_residue;
         "r13 D2 residue rows reject by name at -O1" >:: test_r13_d2_residue;
         "r13 legacy-arm preimage kind rejects by name at -O1"
         >:: test_r13_legacy_redeemer;
         "r14 D2 residue rows reject by name at -O1" >:: test_r14_d2_residue ]

let () = run_test_tt_main suite
