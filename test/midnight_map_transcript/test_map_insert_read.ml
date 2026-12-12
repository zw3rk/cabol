(** M4 C1 lane: disclosed Bytes32-key/Uint64-value insert then present read.

    Authentic source lowering only (parser → [Midnight_ir.lower_program] →
    execution IR plus native ZKIR). No synthesized dictionaries or
    hand-built output expectations: every expectation below is derived
    from the lowered IR and its rendered artifacts.

    Contract under test (exact C1 shape):
    - ledger [BALANCES] is [MAP-OF BYTESTRING TO INTEGER], i.e.
      [Map<Bytes<32>, Uint<64>>] at native level;
    - [insert_and_read] discloses one insert then returns the present
      read of the same key: a read-your-write, which must stay
      transcript-ordered (read program after the insert program) and
      must NOT fail with [official-irsource-query-order-interleaved];
      only a read whose cell was written by the MOST RECENT write (a
      disclosed insert of that same cell) qualifies — insertA;insertB
      then readA, and insertA;scalar-write then readA, still refuse
      with [official-irsource-query-order-interleaved] and never defer;
    - a scalar read may follow only a same-cell scalar write (the
      direct-Uint64-return carve-out in the emitter's most-recent-write
      walk; the read is deferred and emits after the write), while
      cross-cell map interleavings still refuse with
      [official-irsource-query-order-interleaved];
    - read-insert-read of the same key (a guard read before a single
      disclosed insert, then a return of the same lookup text) refuses
      with [official-irsource-repeated-map-read-unlowered]: the plan
      interns the identical lookup text to one instruction/output wire
      (a single insert does not multiply-assign), so per-occurrence
      binding is not yet implemented. Read-insert-read support is NOT
      claimed.

    Provenance: the positive case lowers the committed golden source
    [test/golden/midnight/map_read_js/map_read_js.cabol]; the negative
    cases use inline authentic sources in the same CABOL shape. *)

open OUnit2

let interleave_blocker = "official-irsource-query-order-interleaved"

let read_file path =
  let input = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr input)
    (fun () ->
      let length = in_channel_length input in
      really_input_string input length)

let assoc_list = function
  | `Assoc fields -> fields
  | _ -> []

let field name json = List.assoc_opt name (assoc_list json)

let string_field name json =
  match field name json with
  | Some (`String value) -> Some value
  | _ -> None

let int_field name json =
  match field name json with
  | Some (`Int value) -> Some value
  | _ -> None

let list_field name json =
  match field name json with
  | Some (`List values) -> values
  | _ -> []

let bool_field name json =
  match field name json with
  | Some (`Bool value) -> value
  | _ -> false

let find_row ~what ~key ~value rows =
  match
    List.find_opt
      (fun row -> string_field key row = Some value)
      rows
  with
  | Some row -> row
  | None -> assert_failure ("missing " ^ what ^ " " ^ value)

let lower_source ~filename source =
  let program =
    match Cabol_parser.Parse.parse_string ~filename source with
    | Ok program -> program
    | Error error ->
        assert_failure (Cabol_parser.Parse.format_error error)
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:"authentic source lowers without diagnostics" []
    ir.Cabol_midnight.Midnight_ir.diagnostics;
  ir

let lower_golden ~family =
  lower_source
    ~filename:(family ^ ".cabol")
    (read_file
       (Filename.concat
          (Filename.concat "test/golden/midnight" family)
          (family ^ ".cabol")))

let official_rows ir =
  let json =
    Yojson.Safe.from_string
      (Cabol_midnight.Direct_zkir_emit.render_official_text ir)
  in
  list_field "circuits" json

let exec_circuits ir =
  let json =
    Yojson.Safe.from_string (Cabol_midnight.Exec_ir_emit.render ir)
  in
  list_field "circuits" json

let assert_blocker_present ~what row =
  let blockers =
    List.filter_map
      (function `String value -> Some value | _ -> None)
      (list_field "officialIrSourceJsonCandidateBlockers" row)
  in
  assert_bool
    ("expected " ^ interleave_blocker ^ " in " ^ what ^ ": "
    ^ String.concat "," blockers)
    (List.mem interleave_blocker blockers)

let assert_no_interleave_blocker ~what row =
  let blockers =
    List.filter_map
      (function `String value -> Some value | _ -> None)
      (list_field "officialIrSourceJsonCandidateBlockers" row)
  in
  assert_bool
    ("unexpected " ^ interleave_blocker ^ " in " ^ what ^ ": "
    ^ String.concat "," blockers)
    (not (List.mem interleave_blocker blockers))

(* C1 positive: the committed map_read_js source. insert_and_read must be
   IrSource-ready with no interleave blocker; the untouched read_balance
   circuit stays ready (regression control). *)
let test_insert_then_present_read_ready _ =
  let ir = lower_golden ~family:"map_read_js" in
  let rows = official_rows ir in
  let insert_and_read =
    find_row ~what:"official circuit" ~key:"compactName"
      ~value:"insert_and_read" rows
  in
  assert_bool "insert_and_read IrSource candidate is ready"
    (bool_field "officialIrSourceJsonCandidateReady" insert_and_read);
  assert_no_interleave_blocker ~what:"insert_and_read" insert_and_read;
  let read_balance =
    find_row ~what:"official circuit" ~key:"compactName"
      ~value:"read_balance" rows
  in
  assert_bool "read_balance IrSource candidate stays ready"
    (bool_field "officialIrSourceJsonCandidateReady" read_balance);
  (* Execution IR: the insert step precedes the present-read step on the
     same ledger cell. *)
  let exec_row =
    find_row ~what:"exec circuit" ~key:"compactName"
      ~value:"insert_and_read" (exec_circuits ir)
  in
  let entries = list_field "transcriptOrder" exec_row in
  let positions = Hashtbl.create 8 in
  List.iter
    (fun entry ->
      match (string_field "kind" entry, int_field "seq" entry) with
      | Some kind, Some seq
        when kind = "query-map-insert" || kind = "query-map-read" ->
          let cell =
            match field "cell" entry with
            | Some (`Int index) -> index
            | _ -> assert_failure ("map step without cell: " ^ kind)
          in
          Hashtbl.replace positions kind (seq, cell)
      | _ -> ())
    entries;
  let insert_seq, insert_cell =
    try Hashtbl.find positions "query-map-insert"
    with Not_found -> assert_failure "exec lacks query-map-insert"
  in
  let read_seq, read_cell =
    try Hashtbl.find positions "query-map-read"
    with Not_found -> assert_failure "exec lacks query-map-read"
  in
  assert_equal ~msg:"insert and present read share one ledger cell"
    insert_cell read_cell;
  assert_bool
    (Printf.sprintf "insert (seq %d) precedes present read (seq %d)"
       insert_seq read_seq)
    (insert_seq < read_seq);
  (* Native IR order (astra FINAL): inspect the ACTUAL new native IR
     operation/declare/skip stream, not just exec transcriptOrder. The
     insert program tail (cached ins, opcode 0xA1) must precede the
     deferred read program head (dup, opcode 0x30) in the emitted
     IrSource candidate instruction list; transcript declare/skip shape
     must be present. First A1 vs last 30: lowering emits no later 30
     (the epilogue is terminal) and no 161-valued data immediate, so
     the comparison pins insert-block-before-read-block exactly. *)
  let candidate =
    match field "officialIrSourceJsonCandidate" insert_and_read with
    | Some candidate -> candidate
    | None -> assert_failure "insert_and_read lacks native IR candidate"
  in
  let native_instructions = list_field "instructions" candidate in
  assert_bool "native IR candidate carries instructions"
    (native_instructions <> []);
  let native_ops =
    List.filter_map (fun instruction -> string_field "op" instruction)
      native_instructions
  in
  assert_bool "native IR declares public inputs"
    (List.mem "declare_pub_input" native_ops);
  assert_bool "native IR carries pi_skip guards" (List.mem "pi_skip" native_ops);
  let positions_of_imm hex =
    List.mapi
      (fun index instruction -> (index, instruction))
      native_instructions
    |> List.filter_map (fun (index, instruction) ->
           if
             string_field "op" instruction = Some "load_imm"
             && string_field "imm" instruction = Some hex
           then Some index
           else None)
  in
  let insert_tails = positions_of_imm "A1" in
  let read_heads = positions_of_imm "30" in
  assert_bool "insert program tail (0xA1) present in native IR"
    (insert_tails <> []);
  assert_bool "deferred read program head (0x30) present in native IR"
    (read_heads <> []);
  let first_insert_tail = List.hd insert_tails in
  let last_read_head = List.hd (List.rev read_heads) in
  assert_bool
    (Printf.sprintf
       "insert tail 0xA1 (at %d) precedes read head 0x30 (at %d) in native IR"
       first_insert_tail last_read_head)
    (first_insert_tail < last_read_head)

(* Cross-cell interleave: insert into BALANCES-A then read BALANCES-B.
   Different cells, so the reads-before-writes refusal must hold. *)
let two_map_interleave_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. TWO-MAPS-INTERLEAVE.\n"
  ^ "ENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\n"
  ^ "LEDGER-STORAGE SECTION.\n"
  ^ "01 BALANCES-A MAP-OF BYTESTRING TO INTEGER.\n"
  ^ "01 BALANCES-B MAP-OF BYTESTRING TO INTEGER.\nLINKAGE SECTION.\n"
  ^ "01 RUN-INPUTS.\n"
  ^ "    05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.\n"
  ^ "    05 NEW-BALANCE PIC 9.\nPROCEDURE DIVISION.\n"
  ^ "ENTRY-POINT TOUCH-BOTH USING ACCOUNT-KEY NEW-BALANCE.\n"
  ^ "    MOVE NEW-BALANCE TO BALANCES-A(ACCOUNT-KEY) WITH DISCLOSURE.\n"
  ^ "    GOBACK RETURNING BALANCES-B(ACCOUNT-KEY).\n"
  ^ "END CONTRACT TWO-MAPS-INTERLEAVE.\n"

let test_cross_cell_interleave_refuses _ =
  let ir =
    lower_source ~filename:"two-maps-interleave.cabol"
      two_map_interleave_source
  in
  let row =
    find_row ~what:"official circuit" ~key:"compactName"
      ~value:"touch_both" (official_rows ir)
  in
  assert_bool "cross-cell insert-then-read is not IrSource-ready"
    (not (bool_field "officialIrSourceJsonCandidateReady" row));
  assert_blocker_present ~what:"touch_both" row

(* Scalar same-cell control: a disclosed scalar write followed by a
   present read of the same cell, directly returned as Uint64, is
   IrSource-ready. The emitter defers the read past the write
   (most-recent-write classification), so no query-order interleave
   arises. Cross-cell and intervening-write shapes below still refuse. *)
let scalar_write_then_read_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. SCALAR-WRITE-THEN-READ.\n"
  ^ "ENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\n"
  ^ "LEDGER-STORAGE SECTION.\n01 COUNTER PIC 9.\nLINKAGE SECTION.\n"
  ^ "01 RUN-INPUTS.\n   05 NEW-VALUE PIC 9.\nPROCEDURE DIVISION.\n"
  ^ "ENTRY-POINT TOUCH-COUNTER USING NEW-VALUE.\n"
  ^ "    MOVE NEW-VALUE TO COUNTER WITH DISCLOSURE.\n"
  ^ "    GOBACK RETURNING COUNTER.\n"
  ^ "END CONTRACT SCALAR-WRITE-THEN-READ.\n"

let test_scalar_read_after_write_ready _ =
  let ir =
    lower_source ~filename:"scalar-write-then-read.cabol"
      scalar_write_then_read_source
  in
  let row =
    find_row ~what:"official circuit" ~key:"compactName"
      ~value:"touch_counter" (official_rows ir)
  in
  assert_bool "scalar write-then-read is IrSource-ready"
    (bool_field "officialIrSourceJsonCandidateReady" row);
  let blockers =
    List.filter_map
      (function `String value -> Some value | _ -> None)
      (list_field "officialIrSourceJsonCandidateBlockers" row)
  in
  assert_bool
    ("expected no " ^ interleave_blocker ^ " in touch_counter: "
     ^ String.concat "," blockers)
    (not (List.mem interleave_blocker blockers))

let repeated_map_read_blocker = "official-irsource-repeated-map-read-unlowered"

let blockers_of row =
  List.filter_map
    (function `String value -> Some value | _ -> None)
    (list_field "officialIrSourceJsonCandidateBlockers" row)

(* M4 C1 follow-up (astra REVISE): authentic read-insert-read regression.
   A guard read of BALANCES(KEY) before a single disclosed insert, then a
   return of the identical BALANCES(KEY) text. The plan interns the
   identical lookup text to one instruction/output wire (the single insert
   does not multiply-assign), so both pulled Q_map_read queries share it;
   the deferred classification (keyed by instruction id) marks both
   deferred and the prologue would overwrite the shared wire memory with
   the second read's public inputs. The candidate must refuse with the
   repeated-map-read blocker; read-insert-read support is NOT claimed. *)
let read_insert_read_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. MAP-READ-INSERT-READ.\n"
  ^ "ENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\n"
  ^ "WORKING-STORAGE SECTION.\n01 OLD-BALANCE PIC 9.\n"
  ^ "LEDGER-STORAGE SECTION.\n01 BALANCES MAP-OF BYTESTRING TO INTEGER.\n"
  ^ "LINKAGE SECTION.\n01 RUN-INPUTS.\n"
  ^ "    05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.\n"
  ^ "    05 NEW-BALANCE PIC 9.\nPROCEDURE DIVISION.\n"
  ^ "ENTRY-POINT TOUCH-ONCE USING ACCOUNT-KEY NEW-BALANCE.\n"
  ^ "    MOVE BALANCES(ACCOUNT-KEY) TO OLD-BALANCE.\n"
  ^ "    MOVE NEW-BALANCE TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.\n"
  ^ "    GOBACK RETURNING BALANCES(ACCOUNT-KEY).\n"
  ^ "END CONTRACT MAP-READ-INSERT-READ.\n"

let test_read_insert_read_refuses _ =
  let ir =
    lower_source ~filename:"map-read-insert-read.cabol" read_insert_read_source
  in
  let row =
    find_row ~what:"official circuit" ~key:"compactName" ~value:"touch_once"
      (official_rows ir)
  in
  assert_bool "read-insert-read is not IrSource-ready"
    (not (bool_field "officialIrSourceJsonCandidateReady" row));
  let blockers = blockers_of row in
  assert_bool
    ("expected " ^ repeated_map_read_blocker ^ " in touch_once: "
    ^ String.concat "," blockers)
    (List.mem repeated_map_read_blocker blockers)

(* M4 C1 precise (astra FINAL): insertA;insertB;readA. Another map
   cell's insert stands between the same-cell insert and its read, so
   the most-recent write is BALANCES-B while the read claims
   BALANCES-A. Gather op order cannot be reproduced: must refuse with
   query-order-interleaved and never defer. *)
let other_map_between_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. OTHER-MAP-BETWEEN.\n"
  ^ "ENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\n"
  ^ "LEDGER-STORAGE SECTION.\n"
  ^ "01 BALANCES-A MAP-OF BYTESTRING TO INTEGER.\n"
  ^ "01 BALANCES-B MAP-OF BYTESTRING TO INTEGER.\nLINKAGE SECTION.\n"
  ^ "01 RUN-INPUTS.\n"
  ^ "    05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.\n"
  ^ "    05 NEW-BALANCE PIC 9.\nPROCEDURE DIVISION.\n"
  ^ "ENTRY-POINT TOUCH-OTHER USING ACCOUNT-KEY NEW-BALANCE.\n"
  ^ "    MOVE NEW-BALANCE TO BALANCES-A(ACCOUNT-KEY) WITH DISCLOSURE.\n"
  ^ "    MOVE NEW-BALANCE TO BALANCES-B(ACCOUNT-KEY) WITH DISCLOSURE.\n"
  ^ "    GOBACK RETURNING BALANCES-A(ACCOUNT-KEY).\n"
  ^ "END CONTRACT OTHER-MAP-BETWEEN.\n"

let test_other_map_between_refuses _ =
  let ir =
    lower_source ~filename:"other-map-between.cabol" other_map_between_source
  in
  let row =
    find_row ~what:"official circuit" ~key:"compactName" ~value:"touch_other"
      (official_rows ir)
  in
  assert_bool "insertA;insertB;readA is not IrSource-ready"
    (not (bool_field "officialIrSourceJsonCandidateReady" row));
  assert_blocker_present ~what:"touch_other" row

(* M4 C1 precise (astra FINAL): insertA;scalar-write;readA. A disclosed
   scalar write stands between the map insert and its present read, so
   the most-recent write is scalar. Must refuse with
   query-order-interleaved and never defer. *)
let scalar_between_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. SCALAR-BETWEEN.\n"
  ^ "ENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\n"
  ^ "LEDGER-STORAGE SECTION.\n01 BALANCES MAP-OF BYTESTRING TO INTEGER.\n"
  ^ "01 COUNTER PIC 9.\nLINKAGE SECTION.\n"
  ^ "01 RUN-INPUTS.\n"
  ^ "    05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.\n"
  ^ "    05 NEW-BALANCE PIC 9.\nPROCEDURE DIVISION.\n"
  ^ "ENTRY-POINT TOUCH-MIXED USING ACCOUNT-KEY NEW-BALANCE.\n"
  ^ "    MOVE NEW-BALANCE TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.\n"
  ^ "    MOVE NEW-BALANCE TO COUNTER WITH DISCLOSURE.\n"
  ^ "    GOBACK RETURNING BALANCES(ACCOUNT-KEY).\n"
  ^ "END CONTRACT SCALAR-BETWEEN.\n"

let test_scalar_between_refuses _ =
  let ir =
    lower_source ~filename:"scalar-between.cabol" scalar_between_source
  in
  let row =
    find_row ~what:"official circuit" ~key:"compactName" ~value:"touch_mixed"
      (official_rows ir)
  in
  assert_bool "insertA;scalar-write;readA is not IrSource-ready"
    (not (bool_field "officialIrSourceJsonCandidateReady" row));
  assert_blocker_present ~what:"touch_mixed" row

let () =
  run_test_tt_main
    ("native map insert-then-present-read" >:::
     [
       "insert then present read is ready" >:: test_insert_then_present_read_ready;
       "cross-cell interleave still refuses" >:: test_cross_cell_interleave_refuses;
       "scalar read after write is ready" >:: test_scalar_read_after_write_ready;
       "read insert read refuses" >:: test_read_insert_read_refuses;
       "other map between refuses" >:: test_other_map_between_refuses;
       "scalar between refuses" >:: test_scalar_between_refuses;
     ])
