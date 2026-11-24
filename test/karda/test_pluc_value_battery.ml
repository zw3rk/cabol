(** Census accept/reject battery as tracked pluc value tests (lane kardawp, K3).

    Every program below is compiled through the production compiler
    ({!Karda.Surface.compile_auto} on the shipped source bytes) and every
    verdict is produced by the fixed pluc evaluator — never by the in-tree
    reference evaluator. The vectors mirror the lane-46 census battery:
    accept plus the key reject per program.

    FC01 rows follow examples/family/contracts/FC01-vesting/SPEC.md: the
    claim path accepts iff the beneficiary signed and the validity lower
    bound is at least the deadline. There is no paid leg in FC01, so paid
    amounts never decide a vector (the signed-late-unpaid ACCEPT row pins
    this); the boundary rows pin lower = deadline ACCEPTS and
    deadline - 1 REJECTS.

    Pluc-dependent cases skip when pluc is absent (same precedent as the M38
    cost tests). *)

open OUnit2
open Cabol_karda
open Cabol_backend

module M = Karda.Surface
module Fixture = Cabol_kernel.Sc_fixture
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process

let port_path rel =
  let from_cwd = Filename.concat (Sys.getcwd ()) rel in
  if Sys.file_exists from_cwd then from_cwd
  else Filename.concat (Filename.dirname Sys.argv.(0)) ("../../../../" ^ rel)

let read_file path =
  In_channel.with_open_text path In_channel.input_all

let compile_source ~label src =
  match (M.compile_auto src).artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": compile produced no artifacts: "
        ^ String.concat "; "
            (List.map Diagnostic.to_string
               (M.compile_auto src).diagnostics))

let uplc_text arts = arts.Backend_artifacts.uplc_text

(* ------------------------------------------------------------------ *)
(* Context builders: real Plutus V3 ScriptContext shapes, Map_ada values. *)

let data_i n = U.I (Z.of_int n)
let data_b s = U.B (Bytes.of_string s)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let unhex hex =
  if String.length hex = 0 || String.length hex mod 2 <> 0 then
    assert_failure ("unhex: hex must be nonempty even-length: " ^ hex);
  let byte i =
    let digit c =
      match c with
      | '0' .. '9' -> Char.code c - Char.code '0'
      | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
      | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
      | _ -> assert_failure ("unhex: bad digit in " ^ hex)
    in
    Char.chr (digit hex.[2 * i] * 16 + digit hex.[2 * i + 1])
  in
  String.init (String.length hex / 2) byte

let just_datum datum = data_constr P.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ data_b (String.make 32 't'); data_i 0 ];
      just_datum datum ]

let output ~address ~lovelace =
  Fixture.data_teaching_txout ~address ~lovelace ()

let base_spending =
  Fixture.to_script_context_data ~signatories:[ "ben" ] ~validity_lower:2000
    ~output_addrs:[]
    (Fixture.Spending
       { tx_id = "pluc-battery";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 1000;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext Constr [TxInfo; Redeemer; _]"

let txinfo_field index f = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi (fun i field -> if i = index then f field else field) fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let with_outputs outputs = txinfo_field P.TxInfo.outputs (fun _ ->
    U.DataList outputs)

let with_signatories signatories =
  txinfo_field 8 (fun _ -> U.DataList (List.map data_b signatories))

let with_validity_lower lower =
  txinfo_field 7 (fun _ ->
      Fixture.data_teaching_valid_range ~lower ~upper:(lower + 1000000) ())

let ctx ?(redeemer = data_i 0) ?script_info ~datum ~signatories ~lower ~outputs () =
  base_spending
  |> with_outputs (List.map (fun (address, lovelace) -> output ~address ~lovelace) outputs)
  |> with_signatories signatories
  |> with_validity_lower lower
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:
         (match script_info with
         | None -> spending_script_info datum
         | Some si -> si)

(* ------------------------------------------------------------------ *)
(* Fixed-pluc execution. *)

type pluc_result = { status : int; stdout : string; stderr : string }

let read_all path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let run_pluc ~pretty arg =
  let stdout_path = Filename.temp_file "karda-pluc-battery-" ".stdout" in
  let stderr_path = Filename.temp_file "karda-pluc-battery-" ".stderr" in
  let stdout_fd =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  Fun.protect
    ~finally:(fun () ->
      (try Unix.close stdout_fd with Unix.Unix_error _ -> ());
      (try Unix.close stderr_fd with Unix.Unix_error _ -> ());
      (try Sys.remove stdout_path with Sys_error _ -> ());
      (try Sys.remove stderr_path with Sys_error _ -> ()))
    (fun () ->
      let argv = [| "pluc"; "--timeout"; "25"; "--arg"; arg; pretty |] in
      let pid =
        Unix.create_process "pluc" argv Unix.stdin stdout_fd stderr_fd
      in
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED signal -> 128 + signal
        | Unix.WSTOPPED signal -> 128 + signal
      in
      { status = code; stdout = read_all stdout_path; stderr = read_all stderr_path })

let require_pluc _ =
  if not (Array_core.pluc_on_path ()) then skip_if true "pluc not on PATH"

let contains ~needle haystack =
  let n = String.length needle and len = String.length haystack in
  let rec loop i =
    i + n <= len && (String.sub haystack i n = needle || loop (i + 1))
  in
  loop 0

let execute ~label ~pretty arg expected =
  let result = run_pluc ~pretty arg in
  let output = result.stdout ^ result.stderr in
  match expected with
  | `Accept ->
      assert_equal ~printer:string_of_int
        ~msg:(label ^ ": pluc status (expected accept)") 0 result.status;
      assert_bool (label ^ ": accept result is unit success")
        (contains ~needle:"(con unit ())" result.stdout)
  | `Reject ->
      assert_bool
        (Printf.sprintf "%s: pluc status (expected reject, got %d, output %s)"
           label result.status (String.escaped output))
        (result.status <> 0);
      assert_bool (label ^ ": rejection is an evaluation error")
        (contains ~needle:"Evaluation error" output);
      (* A parse error or crash is an evaluator failure, never a pass. *)
      assert_bool (label ^ ": rejection is not a parse error")
        (not (contains ~needle:"Parse error" output))

let with_uplc arts f =
  let path = Filename.temp_file "karda-pluc-battery-" ".uplc" in
  Out_channel.with_open_bin path (fun channel ->
      Out_channel.output_string channel (uplc_text arts));
  Fun.protect ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () -> f path)

let check ~label src vectors _ =
  require_pluc ();
  let arts = compile_source ~label src in
  with_uplc arts (fun pretty ->
      List.iter
        (fun (name, arg, expected) ->
          execute ~label:(label ^ " " ^ name) ~pretty
            (Pluc.data_constant arg) expected)
        vectors)

(* ------------------------------------------------------------------ *)
(* Programs. *)

let two_field_datum = data_constr 0 [ data_b "ben"; data_i 1000 ]
let other10 = ("other", 10)

let shared_signer_src =
  read_file (port_path "examples/karda/shared_signer.karda")

let signer_key = unhex "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

(* KRD-10: the scalar signatories walks (datum-PubKeyHash needles, as in
   the FC01/FC05 rewrites) enforce exactly-28-byte elements — a short
   teaching label errors the walk instead of comparing false. The FC01
   and FC05 vectors therefore use KRD-10-valid 28-byte keys (matching
   where the leg must pass, distinct where it must fail); the shared,
   vault, FC00 and datum-arity vectors keep their short labels (their
   walks are lenient Bytes/vector and stay green). *)
let ben28 = String.make 28 'b'
let cust28 = String.make 28 'c'
let other28 = String.make 28 'd'

let test_shared_signer =
  check ~label:"shared_signer"
    shared_signer_src
    [ ( "authorized signs accepts",
        ctx ~datum:two_field_datum ~signatories:[ signer_key ]
          ~lower:2000 ~outputs:[ other10 ] (),
        `Accept );
      ( "stranger rejects",
        ctx ~datum:two_field_datum ~signatories:[ "other" ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Reject ) ]

(** Lane 90 r33 (review r30 B3, FAM-2): the 2-of-3 policy tests the
    three authorized keys (was: teaching labels "a1"/"a2"/"a3"). *)
let signer_k1 = String.make 28 '\x11'
let signer_k2 = String.make 28 '\x22'

let test_shared_signer_count =
  check ~label:"shared_signer_count"
    (read_file (port_path "examples/karda/shared_signer_count.karda"))
    [ ( "two of three accepts",
        ctx ~datum:two_field_datum ~signatories:[ signer_k1; signer_k2 ]
          ~lower:2000 ~outputs:[ other10 ] (),
        `Accept );
      ( "one of three rejects",
        ctx ~datum:two_field_datum ~signatories:[ signer_k1 ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Reject ) ]

let test_shared_valid_from =
  check ~label:"shared_valid_from"
    (read_file (port_path "examples/karda/shared_valid_from.karda"))
    [ ( "lower bound after 1000 accepts",
        ctx ~datum:two_field_datum ~signatories:[ "ben" ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Accept );
      ( "lower bound before 1000 rejects",
        ctx ~datum:two_field_datum ~signatories:[ "ben" ] ~lower:500
          ~outputs:[ other10 ] (),
        `Reject ) ]

let minting_script_info =
  data_constr P.ScriptInfo.minting_tag [ data_b (unhex (String.make 56 'a')) ]

(** Lane 90 r33 (review r30 B3, FAM-2): the paid_to filter spells the
    28-byte ben key (the 0x070a...f3 literal in the source); the funded
    outputs carry that key hash, so the accept row funds the key and the
    reject rows starve it. *)
let ben_key = unhex "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let test_shared_paid_to =
  check ~label:"shared_paid_to"
    (read_file (port_path "examples/karda/shared_paid_to.karda"))
    [ ( "paid 50 accepts",
        ctx ~datum:two_field_datum ~signatories:[ "cust"; "ben" ] ~lower:2000
          ~outputs:[ other10; (ben_key, 50) ] (),
        `Accept );
      ( "paid 5 rejects",
        ctx ~datum:two_field_datum ~signatories:[ "cust"; "ben" ] ~lower:2000
          ~outputs:[ other10; (ben_key, 5) ] (),
        `Reject );
      ( "unfunded key rejects",
        ctx ~datum:two_field_datum ~signatories:[ "cust"; "ben" ] ~lower:2000
          ~outputs:[ other10; ("other", 50) ] (),
        `Reject );
      (* B2 (lane 90 r4): the Spending $ purpose gate — a Minting context
         rejects even when funded, as on the retired `purpose: spending`
         envelope. *)
      ( "minting purpose rejects when funded",
        ctx ~datum:two_field_datum ~signatories:[ "cust"; "ben" ] ~lower:2000
          ~outputs:[ other10; (ben_key, 50) ]
          ~script_info:minting_script_info (),
        `Reject ) ]

(** Lane 90 r33 (review r30 B3, FAM-2): the custodian slot takes the
    0x custodian key (was: the teaching label "cust"). *)
let custodian_key = String.make 28 '\x99'

let test_vault_s3_cancel =
  check ~label:"vault_s3_cancel"
    (read_file (port_path "examples/karda/vault_s3_cancel.karda"))
    [ ( "custodian signs accepts",
        ctx ~datum:two_field_datum ~signatories:[ custodian_key ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Accept );
      ( "stranger rejects",
        ctx ~datum:two_field_datum ~signatories:[ "other" ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Reject ) ]

let fc00_src =
  read_file (port_path "examples/family/contracts/FC00-always-accept/karda/port.karda")

let fc00_minting_ctx =
  base_spending
  |> with_outputs [ output ~address:"other" ~lovelace:10 ]
  |> with_signatories [ "ben" ]
  |> with_validity_lower 2000
  |> with_redeemer_and_script_info ~redeemer:(data_i 0)
       ~script_info:minting_script_info

let test_fc00 _ =
  require_pluc ();
  let arts = compile_source ~label:"FC00 port" fc00_src in
  with_uplc arts (fun pretty ->
      execute ~label:"FC00 port spending accepts" ~pretty
        (Pluc.data_constant
           (ctx ~datum:two_field_datum ~signatories:[ "ben" ] ~lower:2000
              ~outputs:[ other10 ] ()))
        `Accept;
      execute ~label:"FC00 port minting rejects" ~pretty
        (Pluc.data_constant fc00_minting_ctx) `Reject)

(** FC01 vesting claim: datum-bound beneficiary + deadline (SPEC.md: signed
    and lower >= deadline accepts; no paid leg). The datum lists the fields
    in first-appearance order ([beneficiary; deadline]); the deadline here
    is 1000, so the boundary rows are lower = 1000 (ACCEPT) and 999
    (REJECT). *)
let fc01_datum = data_constr 0 [ data_b ben28; data_i 1000 ]

let test_fc01_claim =
  check ~label:"FC01 claim"
    (read_file
       (port_path "examples/family/contracts/FC01-vesting/karda/claim.karda"))
    [ ( "signed late paid accepts",
        ctx ~datum:fc01_datum ~signatories:[ ben28 ] ~lower:2000
          ~outputs:[ other10; ("ben", 50) ] (),
        `Accept );
      ( "signed late unpaid accepts (no paid leg)",
        ctx ~datum:fc01_datum ~signatories:[ ben28 ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Accept );
      ( "lower equals deadline accepts",
        ctx ~datum:fc01_datum ~signatories:[ ben28 ] ~lower:1000
          ~outputs:[ other10 ] (),
        `Accept );
      ( "lower one below deadline rejects",
        ctx ~datum:fc01_datum ~signatories:[ ben28 ] ~lower:999
          ~outputs:[ other10 ] (),
        `Reject );
      ( "wrong signer rejects",
        ctx ~datum:fc01_datum ~signatories:[ other28 ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Reject );
      ( "early validity rejects",
        ctx ~datum:fc01_datum ~signatories:[ ben28 ] ~lower:500
          ~outputs:[ other10 ] (),
        `Reject ) ]

let test_fc01_port =
  check ~label:"FC01 port"
    (read_file
       (port_path "examples/family/contracts/FC01-vesting/karda/port.karda"))
    [ ( "signed late paid accepts",
        ctx ~datum:fc01_datum ~signatories:[ ben28 ] ~lower:2000
          ~outputs:[ other10; ("ben", 50) ] (),
        `Accept );
      ( "signed late unpaid accepts (no paid leg)",
        ctx ~datum:fc01_datum ~signatories:[ ben28 ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Accept ) ]

(** B7 (lane 90 r4): the FC01 refund is a datum ignorer — the Spending $
    purpose gate stays, but there is no datum cast. A datum-less spend by
    the custodian accepts (the reader form rejected it); a present datum
    is ignored; a malformed Maybe node still rejects via the narrow. *)
let fc01_custodian =
  unhex "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"

let nothing_maybe = data_constr P.Maybe.nothing_tag []

let refund_ctx ~maybe ~signatories () =
  base_spending
  |> with_outputs [ output ~address:"other" ~lovelace:10 ]
  |> with_signatories signatories
  |> with_validity_lower 2000
  |> with_redeemer_and_script_info ~redeemer:(data_i 0)
       ~script_info:
         (data_constr P.ScriptInfo.spending_tag
            [ data_constr 0 [ data_b (String.make 32 't'); data_i 0 ];
              maybe ])

let test_fc01_refund =
  check ~label:"FC01 refund"
    (read_file
       (port_path
          "examples/family/contracts/FC01-vesting/karda/refund.karda"))
    [ ( "datum-less spend by custodian accepts",
        refund_ctx ~maybe:nothing_maybe ~signatories:[ fc01_custodian ] (),
        `Accept );
      ( "datum-less spend by stranger rejects",
        refund_ctx ~maybe:nothing_maybe ~signatories:[ other28 ] (),
        `Reject );
      ( "present datum ignored accepts",
        refund_ctx
          ~maybe:(just_datum fc01_datum)
          ~signatories:[ fc01_custodian ] (),
        `Accept );
      ( "malformed datum rejects",
        refund_ctx
          ~maybe:(data_constr 5 [ data_b "x" ])
          ~signatories:[ fc01_custodian ] (),
        `Reject ) ]

let k1 = unhex "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let k2 = unhex "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let k3 = unhex "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"

let test_fc03 =
  check ~label:"FC03 port"
    (read_file
       (port_path "examples/family/contracts/FC03-multisig-threshold/karda/port.karda"))
    [ ( "two of three accept",
        ctx ~datum:two_field_datum ~signatories:[ k1; k2 ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Accept );
      ( "another two of three accept",
        ctx ~datum:two_field_datum ~signatories:[ k2; k3 ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Accept );
      ( "one of three rejects",
        ctx ~datum:two_field_datum ~signatories:[ k1 ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Reject ) ]

let fc05_datum =
  data_constr 0 [ data_b ben28; data_b cust28; data_i 1000; data_i 40 ]

let test_fc05_claim =
  check ~label:"FC05 claim"
    (read_file
       (port_path
          "examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda"))
    (* Lane 90 r33 (review r30 B3, FAM-2): FC05-claim pins the ben KEY
       (the 0x070a...f3 literal in the program): the signer list and the
       paid outputs carry the 28-byte key hash, unlike the port below,
       which reads the datum beneficiary through a scalar PubKeyHash
       walk. *)
    [ ( "beneficiary paid accepts",
        ctx ~datum:fc05_datum ~signatories:[ ben_key ] ~lower:2000
          ~outputs:[ other10; (ben_key, 50) ] (),
        `Accept );
      (* Lane 97: equal amounts both count — 20 + 20 = 40 accepts. *)
      ( "equal beneficiary payments accept",
        ctx ~datum:fc05_datum ~signatories:[ ben_key ] ~lower:2000
          ~outputs:[ other10; (ben_key, 20); (ben_key, 20) ] (),
        `Accept );
      ( "underpayment rejects",
        ctx ~datum:fc05_datum ~signatories:[ ben_key ] ~lower:2000
          ~outputs:[ other10; (ben_key, 5) ] (),
        `Reject );
      ( "custodian cannot claim",
        ctx ~datum:fc05_datum ~signatories:[ "cust" ] ~lower:2000
          ~outputs:[ other10; (ben_key, 50) ] (),
        `Reject );
      ( "early validity rejects",
        ctx ~datum:fc05_datum ~signatories:[ ben_key ] ~lower:500
          ~outputs:[ other10; (ben_key, 50) ] (),
        `Reject ) ]

let fc05_port_src =
  read_file
    (port_path "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda")

let test_fc05_port =
  check ~label:"FC05 port"
    fc05_port_src
    [ ( "claim arm accepts",
        ctx ~redeemer:(data_constr 0 []) ~datum:fc05_datum
          ~signatories:[ ben28 ] ~lower:2000
          ~outputs:[ other10; (ben28, 50) ] (),
        `Accept );
      (* Lane 97: equal amounts both count — 20 + 20 = 40 accepts.
         The port reads the beneficiary from the datum (ben28), so the
         signatories must carry that key (as in "claim arm accepts" above);
         the short "ben" teaching literal never signs for it on any route
         (old and locked alike reject that mismatch). *)
      ( "claim arm equal payments accept",
        ctx ~redeemer:(data_constr 0 []) ~datum:fc05_datum
          ~signatories:[ ben28 ] ~lower:2000
          ~outputs:[ other10; (ben28, 20); (ben28, 20) ] (),
        `Accept );
      ( "cancel arm accepts",
        ctx ~redeemer:(data_constr 1 []) ~datum:fc05_datum
          ~signatories:[ cust28 ] ~lower:2000 ~outputs:[ other10 ] (),
        `Accept );
      ( "unknown action rejects",
        ctx ~redeemer:(data_constr 2 []) ~datum:fc05_datum
          ~signatories:[ ben28 ] ~lower:2000
          ~outputs:[ other10; (ben28, 50) ] (),
        `Reject ) ]

let seller = String.make 28 '\221'
let buyer = String.make 28 '\238'

(** The datum carries the RAW 32-byte digest: [sha256'] returns raw bytes,
    so the hex-ascii spelling of the digest correctly rejects. *)
let htlc_hashlock =
  unhex "2264ffd6e49ca9a19ad7b4e544739947684b90b64b6a2e7e1906ae7a3f2d9f0f"
let htlc_deadline = 3000

let htlc_datum =
  data_constr 0
    [ data_b seller; data_b buyer; data_b htlc_hashlock; data_i htlc_deadline ]

let claim_redeemer = data_constr 0 [ data_b "open-sesame-1" ]
let refund_redeemer = data_constr 1 []

let test_fc06 =
  check ~label:"FC06 port"
    (read_file
       (port_path "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda"))
    [ ( "claim with preimage accepts",
        ctx ~redeemer:claim_redeemer ~datum:htlc_datum ~signatories:[ buyer ]
          ~lower:2000 ~outputs:[ other10 ] (),
        `Accept );
      ( "claim with wrong preimage rejects",
        ctx
          ~redeemer:(data_constr 0 [ data_b "wrong-preimage" ])
          ~datum:htlc_datum ~signatories:[ buyer ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Reject );
      ( "claim without buyer rejects",
        ctx ~redeemer:claim_redeemer ~datum:htlc_datum ~signatories:[ seller ]
          ~lower:2000 ~outputs:[ other10 ] (),
        `Reject );
      ( "refund after deadline accepts",
        ctx ~redeemer:refund_redeemer ~datum:htlc_datum ~signatories:[ seller ]
          ~lower:3001 ~outputs:[ other10 ] (),
        `Accept );
      ( "refund before deadline rejects",
        ctx ~redeemer:refund_redeemer ~datum:htlc_datum ~signatories:[ seller ]
          ~lower:2000 ~outputs:[ other10 ] (),
        `Reject );
      (let ascii_datum =
         data_constr 0
           [ data_b seller; data_b buyer;
             data_b
               "2264ffd6e49ca9a19ad7b4e544739947684b90b64b6a2e7e1906ae7a3f2d9f0f";
             data_i htlc_deadline ]
       in
       ( "hex-ascii hashlock spelling rejects",
         ctx ~redeemer:claim_redeemer ~datum:ascii_datum ~signatories:[ buyer ]
           ~lower:2000 ~outputs:[ other10 ] (),
         `Reject )) ]

(** G3 (Karda WP2): the G1-APPROVED guard forms already lower on the canonical
    route; pin their value semantics through the production compiler and the
    fixed pluc. KRD-20 view-comparison disjunction and KRD-42 view arithmetic
    over checked views. Credentials are 28 bytes; the view argument is their
    hex spelling. *)

let party_a = 0x61
let party_b = 0x62

let party_hex b =
  String.concat "" (List.init 28 (fun _ -> Printf.sprintf "%02x" b))

(** B4 (lane 90 r4): the KRD-20 view-disjunction and KRD-42 view-arithmetic
    twins on the locked surface. The retired `lovelace_at("hex")` view
    filters outputs by 28-byte credential; `paid_to(0x...)` is the same
    bytewise filter. `|` is the locked or; `*` is the locked product
    (lane 90 r4 extension, mirroring addition). Both keep the Spending $
    purpose gate. *)
let disj_a = String.make 28 'a'
let disj_b = String.make 28 'b'

let view_disjunction_src =
  Printf.sprintf
    "/ KRD-20 twin.\n\
     imports:`PlutusV3;\n\
     disjLogic:{[ctx]\n\
     \  s: Spending $ ctx`scriptInfo;\n\
     \  paid: ctx`tx[`outputs;`paid_to(0x%s)];\n\
     \  locked: ctx`tx[`outputs;`paid_to(0x%s)];\n\
     \  ok: (paid >= 2000000) | (locked >= 1);\n\
     \  require[\"funded\"; ok];\n\
     \  1b\n\
     \ };\n\
     compiledValidator:PlutusV3.anyValidator[disjLogic];\n\
     PlutusV3.exportValidator[`compiledValidator;compiledValidator];"
    (party_hex party_a) (party_hex party_b)

let test_view_disjunction =
  check ~label:"view_disjunction" view_disjunction_src
    [ ( "left arm funded accepts",
        ctx ~datum:two_field_datum ~signatories:[ "ben" ] ~lower:2000
          ~outputs:[ (disj_a, 2000000) ] (),
        `Accept );
      ( "right arm funded accepts",
        ctx ~datum:two_field_datum ~signatories:[ "ben" ] ~lower:2000
          ~outputs:[ (disj_b, 5) ] (),
        `Accept );
      ( "both arms funded accepts",
        ctx ~datum:two_field_datum ~signatories:[ "ben" ] ~lower:2000
          ~outputs:[ (disj_a, 2000000); (disj_b, 5) ] (),
        `Accept );
      ( "neither funded rejects",
        ctx ~datum:two_field_datum ~signatories:[ "ben" ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Reject ) ]

let view_arithmetic_src =
  Printf.sprintf
    "/ KRD-42 twin.\n\
     imports:`PlutusV3;\n\
     arithLogic:{[ctx]\n\
     \  s: Spending $ ctx`scriptInfo;\n\
     \  paid: ctx`tx[`outputs;`paid_to(0x%s)];\n\
     \  price: 1000;\n\
     \  qty: 2;\n\
     \  ok: paid >= price * qty;\n\
     \  require[\"fee short\"; ok];\n\
     \  1b\n\
     \ };\n\
     compiledValidator:PlutusV3.anyValidator[arithLogic];\n\
     PlutusV3.exportValidator[`compiledValidator;compiledValidator];"
    (party_hex party_a)

let test_view_arithmetic =
  check ~label:"view_arithmetic" view_arithmetic_src
    [ ( "exact fee accepts",
        ctx ~datum:two_field_datum ~signatories:[ "ben" ] ~lower:2000
          ~outputs:[ (disj_a, 2000) ] (),
        `Accept );
      ( "short fee rejects",
        ctx ~datum:two_field_datum ~signatories:[ "ben" ] ~lower:2000
          ~outputs:[ (disj_a, 1999) ] (),
        `Reject ) ]

(** FAM-2: the locked 0x PubKeyHash literal denotes 28 key bytes (never
    56 ASCII bytes). The literal key signs: accept. A different key
    signs: reject on the require's value. *)
let locked_key_src =
  String.concat "\n"
    [ "/ 0x key literal row (FAM-2).";
      "imports:`PlutusV3`VestingDatumV1;";
      "claimLogic:{[tx;datum]";
      "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];";
      "  require[\"literal key\";0x070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3 in tx`signatories];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.spendingValidator[";
      "  VestingDatumV1.VestingDatum;";
      "  claimLogic";
      " ];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let locked_key_datum = data_constr 0 [ data_b signer_key; data_i 1000 ]

let test_locked_pubkeyhash_literal =
  check ~label:"locked 0x key" locked_key_src
    [ ( "literal key signs accepts",
        ctx ~datum:locked_key_datum ~signatories:[ signer_key ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Accept );
      ( "other key signs rejects",
        ctx ~datum:locked_key_datum ~signatories:[ k2 ] ~lower:2000
          ~outputs:[ other10 ] (),
        `Reject ) ]

let () =
  run_test_tt_main
    ( "pluc-value-battery"
    >::: [ "shared_signer" >:: test_shared_signer;
           "shared_signer_count" >:: test_shared_signer_count;
           "shared_valid_from" >:: test_shared_valid_from;
           "shared_paid_to" >:: test_shared_paid_to;
           "vault_s3_cancel" >:: test_vault_s3_cancel;
           "FC00 port" >:: test_fc00;
           "FC01 claim" >:: test_fc01_claim;
           "FC01 port" >:: test_fc01_port;
           "FC01 refund" >:: test_fc01_refund;
           "FC03 port" >:: test_fc03;
           "FC05 claim" >:: test_fc05_claim;
           "FC05 port" >:: test_fc05_port;
           "FC06 port" >:: test_fc06;
           "view disjunction" >:: test_view_disjunction;
           "view arithmetic" >:: test_view_arithmetic;
           "locked 0x key" >:: test_locked_pubkeyhash_literal ] )
