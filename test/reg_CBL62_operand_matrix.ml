(** reg_CBL62_operand_matrix — generated CBL-62 audit matrix.

    Round-3 review (REVISE, seven blocking findings,
    [lode/critical-review/cbl-data-array-remainder/REVIEW-R3.md]) traces
    every miss to one cause: the CBL-62 classifier used to re-derive
    name resolution beside the read path, and the check was opt-in per
    call site. Steps 1-4 restructured that (one seam, checked by
    default, never swallow, operand spans). This test is step 5: the
    hand-written audit table replaced by a GENERATED matrix, so no
    identifier-operand position can be missed again.

    Derivation from the grammar (src/parser/parser.mly): the
    [statement] rule (line 2498) lists every statement form. A form is
    in the matrix when one of its productions takes a data-identifier
    operand; each such operand is a slot. The inventory, with the
    production that carries the slot:

    - if_statement (2523) via condition (3249): comparison operands
      (condition_term, 3256), CONTAINS item (CondContainsOp), IN operand
      (CondIn), bare 88 (CondIdentifier), FUNCTION-call args
      (condition FUNCTION form).
    - evaluate_statement (2550): subject (evaluate_expr, 2588),
      WHEN value / THRU bounds (value_or_condition, 2640), MATCHING
      scrutinee (bare IDENTIFIER production).
    - perform_statement (2646): VARYING counter (write), FROM / BY
      operands, UNTIL condition.
    - move_statement (2705): MOVE source / dest (operand), MOVE
      CORRESPONDING group names (bare IDENTIFIER; pinned by the
      existing movecorr tests + loc-corresponding below).
    - add/subtract_statement (2749, 2771): source / dest (operand),
      bare and scoped (END-ADD / END-SUBTRACT) forms.
    - compute_statement (2799): expression (arithmetic_expression),
      dest + extra_dests (bare IDENTIFIER writes).
    - inspect_statement (2843): FOR needle (inspect_for, 2864, bare),
      REPLACING search / replacement (operand), tallying + target
      (bare IDENTIFIER writes; the target is a whole-table position).
    - validate_statement (2881): SIGNATURE id, SIGNATURES csv signers +
      WHERE flags + AT LEAST threshold, TIME AFTER / BEFORE id,
      VALIDITY-RANGE END id (all bare IDENTIFIER reads except the
      threshold, which is an operand).
    - assert_statement (3021) via assert_clause (3033): every bare
      IDENTIFIER read (HAS-VALUE / HAS-DATUM / MATCHES /
      AT-SCRIPT-HASH / TX-INPUT / MINTED-VALUE / CONTINUING OUTPUT
      hash), ContinuingCount (blaster_int_expr, checked through
      transform_operand) and ContinuingValue amount (operand).
    - goback_statement (3090): RETURNING operand.
    - display_statement (3104): operand.
    - string_statement (3108): sources + DELIMITED BY (string_source,
      3128, operands — lowered by the lane-31 COBOL grouping), target
      + pointer (bare IDENTIFIER writes).
    - unstring_statement (3136): source + delimiters (operands),
      targets + pointer + tallying (bare IDENTIFIER writes).
    - set_statement (3170): index / 88 target (bare IDENTIFIER write),
      TO value (operand).
    - search_statement (3187): table name (whole), VARYING index
      (binder, see below), WHEN conditions (operands).
    - call_statement (3220): dynamic target (call_target, 3232, bare
      read), USING params (operands), RETURNING (bare write).
    - arithmetic_expression (3365): LENGTH OF (whole) + binary
      operands; operand (3390): FUNCTION args, qualified and
      array-access spellings.

    Deliberately NOT slots (each with its reason):
    - REJECT / ACCEPT / EXIT CIRCUIT / EXIT PERFORM / CONTINUE: no
      identifier operand in any production.
    - PERFORM paragraph / THRU names: paragraph labels, not data
      items (no WS/LINKAGE resolution applies).
    - PERFORM VARYING key/val IN map, VARYING-MAP: the map slot is
      MAP-typed; a table there is the pre-existing MAP-OF
      "Unsupported pattern" on base and new alike (pinned below).
    - SEARCH VARYING name, EVALUATE MATCHING arm binds: binder
      positions — the lowering rebinds the name as a fresh loop index
      / pattern variable (transform.ml transform_search_unrolled
      local_overrides; arm binds ride write_spans as new bindings) and
      never reads the declared item; base evaluates identically
      (pinned below).
    - VALIDATE ... IS OMITTED: locked QR surface; fails closed with
      UndefinedCondition before any classification, scalar and table
      alike, on base and new (pinned below).
    - ASSERT ... HAS-DATUM FROM source / datum-replacement field:
      record-typed slots; a scalar fails the same "no leaf fields"
      Unsupported pattern on base and new (pinned below).
    - MOVE ... WITH DISCLOSURE / DISCLOSE: Midnight-gated (TARGET004
      on both compilers under a Cardano target; never touched here).
    - INITIALIZE: no such statement in the grammar (syntax error on
      both compilers; pinned below).
    - 88 condition names take no subscript in COBOL, so the cond88
      shape has no (b) variant: the refusal is total (pinned twice).
    - ContinuingValue's HAS-VALUE amount takes no identifier spelling
      on either compiler (syntax error at the operand in both), so it
      has no template; ContinuingCount (blaster_int_expr through
      transform_operand) is covered.
    - STRING DELIMITED BY operands are lowered by the lane-31
      grouping (a sourceless source takes the next delimiter, a
      trailing group with none is SIZE), so string-delim is a genuine
      read position through transform_operand. A numeric delimiter
      faults at run time on the new lowering (base ignored every
      delimiter), so those cells pin compiles + REJECTs through
      string_value_rejects with the base-ACCEPTs contrast pinned in
      fixed_suite; the qual shape is excluded (base/new pluc parity
      cannot hold where base ignores the delimiter). UNSTRING
      delimiters are lowered and covered.
    - The flat leaf is named AA so the slot finder never matches
      inside a keyword (single-letter A prefixes ADD and sits inside
      ACCEPT/THAN).
    - Bare-IDENTIFIER read/write positions (VALIDATE ids, ASSERT ids,
      SET/COMPUTE/STRING/UNSTRING/INSPECT/CALL/SEARCH/MATCHING/
      EVALUATE-subject/needle targets) admit no subscript spelling in
      the grammar (the `(` is a CABOL-SYNTAX-ERROR on base too): their
      (b) pins base parity (both fail to parse) instead of compiling.

    For each slot and each table shape the matrix generates:
    (a) unsubscripted -> exactly one refusal (CBL-62; CBL-57 for a
        LINKAGE write; CBL-61 for a clash; CBL-63/64/65 for the
        scalar-REDEFINES STRING/UNSTRING write slots, where CBL-62
        does not fire and the lane-31 shape rules judge the alias)
        at the slot's line:col;
    (b) subscripted -> compiles and evaluates ACCEPT for element
        positions (bare-identifier positions admit no subscript: both
        compilers refuse; the qual shape has no uniform subscript
        spelling: base/new parity instead);
    (c) whole-table slots -> new compiles and ACCEPTs; byte-identical
        to base where G1-G4 left the lowering untouched (flat leaves,
        LINKAGE lists, scalar groups), base-compiles-only where G1
        changed group-subordinate lowering by design.
    One row per statement form additionally records base behavior
    ("evaluates as base or fixes a base fault"). Every reviewer input
    from rounds 1-3 is a fixed case below, either as a matrix cell
    with identical declarations (noted) or as an explicit pin.
    Matrix size and per-statement counts print in the
    "matrix-stats" test. *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

(* ---------- harness (mirrors reg_CBL62_table_field.ml) ---------- *)

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "reg_CBL62_operand_matrix requires pluc on PATH; refusing to \
       silently skip"

let require_cli () =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe when exe <> "" -> exe
  | _ ->
      assert_failure
        "reg_CBL62_operand_matrix CLI tests require CABOL_REVIEW_CLI; \
         refusing to silently skip"

(* The base compiler is the pinned main-before-lane-29 exe (02e6dc552;
   it includes lane 35's O3 factor sharing; the lane's original base
   0a2b269ac predates lane 35 and fails the default-level
   byte-identity checks on every multiply-bound cell), via
   test/ref_exe.ml ($CABOL_MATRIX_BASE override, else the `make
   reference-exes` cache). Without either, the base-compare checks
   FAIL naming `make reference-exes`; every check of HEAD against
   pinned outcomes still runs. *)
let require_base () = Ref_exe.resolve Ref_exe.Cbl62_matrix

(* Pin the reference and Cardano IR artifacts independently. Keep both
   compile checks and the existing runtime comparisons for each cell. *)
let uplc_digest_pins : (string * (string * string)) list =
  [
    ("inv-copybook-dup-dflt", ("a769bbb1b4813fd5f5076de2549888f4", "d7966e6d9493faaa7d52260d28910c3e"));
    ("inv-copybook-dup-o1", ("cf339727a2857c2102f7cde09f106fe4", "708da8dcc763683084d6c92e84bb909c"));
    ("inv-dup-top-subordinate-dflt", ("a769bbb1b4813fd5f5076de2549888f4", "d7966e6d9493faaa7d52260d28910c3e"));
    ("inv-dup-top-subordinate-o1", ("cf339727a2857c2102f7cde09f106fe4", "708da8dcc763683084d6c92e84bb909c"));
    ("inv-loop-exempt-dflt", ("16f538e3fba014d201c8fcffae7d43ff", "554fd1178cbb2925351ace17b1ed3bb8"));
    ("inv-loop-exempt-o1", ("7bc3be21de1440f75b484064cfd810d8", "1a79c1f52cbf3c35da41f18acd9dd26e"));
    ("inv-move-src-dflt", ("a769bbb1b4813fd5f5076de2549888f4", "fbb0e057bd615f9ddd8d3c4e10e70d53"));
    ("inv-move-src-o1", ("cf339727a2857c2102f7cde09f106fe4", "d90a38a1df5ee41e0a93afc56b788412"));
    ("inv-qdrop-rev-reject-dflt", ("eb72f977a2125e87d7caff2a4e3f66b6", "054ee0b44690723bf90ebd071708cf8f"));
    ("inv-qdrop-rev-reject-o1", ("e37c1db75fc70b141291e4a146c31efc", "c78d81fedaac7788b426c0734ad73933"));
    ("inv-qual-table-missed-dflt", ("a769bbb1b4813fd5f5076de2549888f4", "dc3a634565a80f186e28459ad53ad30d"));
    ("inv-qual-table-missed-o1", ("0f7161fbeb345b32ba86ee2db8d4cee1", "2083e080aaa50094085bcb79c02947ea"));
    ("inv-r12-ex-cond88-whole-ser-dflt", ("a3b3b50f1dc498e45e56c49ec0ff6e0e", "159a1bb73d63edb5c8f6e5f2b94241c7"));
    ("inv-r12-ex-cond88-whole-ser-o1", ("ece2ca27da2c0927dc374844a60dc261", "920cd5060021d6fa2fb0328292e64fdd"));
    ("inv-r12-ex-match-arith-dflt", ("b8711291c126bbe04bb9985eb9ac9005", "6a5e87dc8cb8de28e86726b1c3aa519d"));
    ("inv-r12-ex-match-arith-o1", ("06fd36d1f4755539f13cc7f68975b88c", "8d68718d5f922d1f268f28986ab6a546"));
    ("inv-r12-ex-match-bytes-dflt", ("db3ce80a429048aa1fbcadaf21f94b8b", "b3b989e28495ea6e02e389dd0aa4cdb7"));
    ("inv-r12-ex-match-bytes-o1", ("4d70ed7b5bc34ba329cc9c960579bd84", "0595f396138fd3c4d54888ff0afe149a"));
    ("inv-r12-ex-match-elt-read-dflt", ("82314cca79288e77c5ba4a1b231e5227", "136a6fa6e35ccd780c46e81df34b7e77"));
    ("inv-r12-ex-match-elt-read-o1", ("d64610f36d4764c040264eec123c20ee", "24c693a255ffebebb3763989fb0b75a4"));
    ("inv-r12-ex-match-in-func-dflt", ("0c5ee8f66ada7052a89c3af9e63770cb", "475a48becc21f8cf477c761389b55acc"));
    ("inv-r12-ex-match-in-func-o1", ("07920c0bc91e4a7665b5435ff788fe8e", "804de82ac02d04e9ba3387da0464392e"));
    ("inv-r12-ex-match-length-dflt", ("e6be623f070d1d290b83f4f4b7ccfe00", "a1c1aa22f80f9eb4ddd853b63590919b"));
    ("inv-r12-ex-match-length-o1", ("d86b535f127cf2c9332353bffa09a4e1", "f9381b4c1f50b6c234096dbea4c6c156"));
    ("inv-r12-ex-match-mvsrc-dflt", ("546bc9c26a013dd1d9e2bca77d8d75a1", "9aab8e2221df9028c3c2b5033b37e00c"));
    ("inv-r12-ex-match-mvsrc-o1", ("9f0883a8f39344871a3d48595564500d", "01c18f1c22a2e6283f5cc3cd31d01c83"));
    ("inv-r12-ex-match-whole-ser-dflt", ("00923035d380ebfdbc29db3a8bd0d496", "8b740d9b381ab5d65a2801f4dcf59989"));
    ("inv-r12-ex-match-whole-ser-o1", ("a7835d8a2008e9c7207883a2e2a7bd1f", "55dccfa9e2b53416fa4eda8501d9de1d"));
    ("inv-r12-ex-search-elt-read-dflt", ("fa2e4fee531f4b964b6bd0c813b0f59f", "b6679b767d4bb0971976201a51b3ef8d"));
    ("inv-r12-ex-search-elt-read-o1", ("afba8e64dd65cf1bd3c4bcca771b220c", "ceffcaff611660433db452938b4124fe"));
    ("inv-r12-ex-search-length-dflt", ("7e622db1841407812d94104df67ed1d2", "169169e890209ca991ca9160dd67a871"));
    ("inv-r12-ex-search-length-o1", ("f8d6cb9c29b852faa5c822c41c9413b2", "312781ea1e026f7dd78e3b3086a988b3"));
    ("inv-r12-ex-search-whole-ser-dflt", ("8fdfbe6beaba78cdb576f935470db7b1", "e0bd3d0e408d34b2fcac18d5020e6873"));
    ("inv-r12-ex-search-whole-ser-o1", ("3765b6d4185c65ffd15f5c408d0f9cf6", "b5ba18a13bf7ab1aaa06e096aa9aab4e"));
    ("inv-r12-ex-select-whole-ser-dflt", ("560c6eb3f19fc102c30d62551455c48c", "329de7b391e0aa4183fb7d28c4b195be"));
    ("inv-r12-ex-select-whole-ser-o1", ("865c6fe9e01a9b90fa66634d56bdb142", "e65c74ff88b806680ea1510d07498600"));
    ("inv-r12-sg-copy-arith-dflt", ("07789f545032c6dc8463ac7e6ac74eef", "822dcfd67266fc8de7fde4eb8dd6aab9"));
    ("inv-r12-sg-copy-arith-o1", ("d19d64c2df1c71aacaa78a8aba1f135e", "5c4bf917d211bf8e66bfb7c6fa7de13c"));
    ("inv-r12-sg-copy-bytes-dflt", ("6cfc6af369a847e6ac8a5e84ecec01c8", "0645b4822baa43faa9a32bd442a2b493"));
    ("inv-r12-sg-copy-bytes-o1", ("661e2e27a99f4bce01bb944d5fdd32fe", "d95879aa2439531547852138e6bc8ac9"));
    ("inv-r12-sg-copy-constr-dflt", ("062e3568a2bc035a27519c96b8a69f64", "92da554644ef140e6e0ac6b4a010e0cf"));
    ("inv-r12-sg-copy-constr-o1", ("233a177c2f2cfc27bafb1807ebaa664f", "449f51999b0be35d51212c3bf407eb32"));
    ("inv-r12-sg-copy-in-loop-dflt", ("6e4da0904257a3da589085385815317a", "4f69314f0275fe978011d1f445081945"));
    ("inv-r12-sg-copy-in-loop-o1", ("7e4fdbc3e5c69a51b64a3c01af02fa82", "eee16f807e8f014f0dd4d14b95c528fa"));
    ("inv-r12-sg-copy-length-dflt", ("0c376703dab901822407ba256a5fb43f", "80089291ec411db84309621f9637f436"));
    ("inv-r12-sg-copy-length-o1", ("22a52b291493147da9b62dbc4d02c952", "576ae2f8f79278a06b0acfe635281cca"));
    ("inv-r12-sg-copy-mvdst-dflt", ("aa8e56653d54b88ea4a9b1c20b3ef676", "0ee87b574d2441a47171bd65bcc9717c"));
    ("inv-r12-sg-copy-mvdst-o1", ("b5c5562870515addbe5ce45c409f48a9", "4a5e197832249fa0588f55e2d15fcf3e"));
    ("inv-r12-sg-copy-mvsrc-dflt", ("103ee6d7d5d97d8e5cf3d3192c839f95", "d91b98c45a92bac9e20e788cae7862c5"));
    ("inv-r12-sg-copy-mvsrc-o1", ("81a643ebfa996205a9ac91b3ebd61228", "91f48a3a84a973f1b8cc609d49c25597"));
    ("inv-r12-sg-dup-ws-arith-dflt", ("07789f545032c6dc8463ac7e6ac74eef", "822dcfd67266fc8de7fde4eb8dd6aab9"));
    ("inv-r12-sg-dup-ws-arith-o1", ("d19d64c2df1c71aacaa78a8aba1f135e", "5c4bf917d211bf8e66bfb7c6fa7de13c"));
    ("inv-r12-sg-dup-ws-bytes-dflt", ("6cfc6af369a847e6ac8a5e84ecec01c8", "0645b4822baa43faa9a32bd442a2b493"));
    ("inv-r12-sg-dup-ws-bytes-o1", ("661e2e27a99f4bce01bb944d5fdd32fe", "d95879aa2439531547852138e6bc8ac9"));
    ("inv-r12-sg-dup-ws-constr-dflt", ("062e3568a2bc035a27519c96b8a69f64", "92da554644ef140e6e0ac6b4a010e0cf"));
    ("inv-r12-sg-dup-ws-constr-o1", ("233a177c2f2cfc27bafb1807ebaa664f", "449f51999b0be35d51212c3bf407eb32"));
    ("inv-r12-sg-dup-ws-in-loop-dflt", ("6e4da0904257a3da589085385815317a", "4f69314f0275fe978011d1f445081945"));
    ("inv-r12-sg-dup-ws-in-loop-o1", ("7e4fdbc3e5c69a51b64a3c01af02fa82", "eee16f807e8f014f0dd4d14b95c528fa"));
    ("inv-r12-sg-dup-ws-length-dflt", ("0c376703dab901822407ba256a5fb43f", "80089291ec411db84309621f9637f436"));
    ("inv-r12-sg-dup-ws-length-o1", ("22a52b291493147da9b62dbc4d02c952", "576ae2f8f79278a06b0acfe635281cca"));
    ("inv-r12-sg-dup-ws-mvdst-dflt", ("aa8e56653d54b88ea4a9b1c20b3ef676", "0ee87b574d2441a47171bd65bcc9717c"));
    ("inv-r12-sg-dup-ws-mvdst-o1", ("b5c5562870515addbe5ce45c409f48a9", "4a5e197832249fa0588f55e2d15fcf3e"));
    ("inv-r12-sg-dup-ws-mvsrc-dflt", ("103ee6d7d5d97d8e5cf3d3192c839f95", "d91b98c45a92bac9e20e788cae7862c5"));
    ("inv-r12-sg-dup-ws-mvsrc-o1", ("81a643ebfa996205a9ac91b3ebd61228", "91f48a3a84a973f1b8cc609d49c25597"));
    ("inv-r12-sg-map-arith-dflt", ("6d121de6b961fc7bc246574b13440370", "31136233f09bedfac67272840de6ee2f"));
    ("inv-r12-sg-map-arith-o1", ("056fce905bcc5a4a61be5646fe46bd92", "da20617e6330490d40053bc5b431fd63"));
    ("inv-r12-sg-map-bytes-dflt", ("56a0b5674c5b0a02f1b73ad911ef6165", "413b30c6d6ae2d41d379ba5afce4b66f"));
    ("inv-r12-sg-map-bytes-o1", ("86e33722851e1a91d028c73db69d2876", "ebc9b0d582a6bf79c01dfe49c2171020"));
    ("inv-r12-sg-map-constr-dflt", ("51abce02837d07446bcb610c965ac3b8", "b1f105300b75ffca54157d40709fbd54"));
    ("inv-r12-sg-map-constr-o1", ("d07e30d586f123713781790f64c4392b", "51067e96b7898ae2e945492f42f018ac"));
    ("inv-r12-sg-map-in-loop-dflt", ("23d1df948f40b27359da1317823688cd", "4bdfa8021db595d45d727abf069b35fe"));
    ("inv-r12-sg-map-in-loop-o1", ("69b280bbf1e6c1fc5cebc55cc2ee7640", "030936446f5afdb7f7ad6173c5a3a0d8"));
    ("inv-r12-sg-map-length-dflt", ("48ad7eefa89a748dbe19f2b2875b7c1a", "4cca8eba37f74832d01d93c1cf48557f"));
    ("inv-r12-sg-map-length-o1", ("9c1d9e7c4cf815a24f1eb721f86b6ac3", "d6c0973b68f1ab20334599e3284a27c2"));
    ("inv-r12-sg-map-mvdst-dflt", ("ff0f746a4568281fbd273878000efe42", "59cc06dd6c751ee0c771c7efd0118365"));
    ("inv-r12-sg-map-mvdst-o1", ("4ec2d5d2ba9fb30f4559f3aa829acd02", "a189269aced179bc3721511d05dfe452"));
    ("inv-r12-sg-map-mvsrc-dflt", ("c1da762e6e9f220c461b655b91b4ed11", "ef1830c26ba2aeb1cdee4a55e44d55e5"));
    ("inv-r12-sg-map-mvsrc-o1", ("7639a8fbf3ec44505a72bdce82729b7e", "d5adc2edb8355581b2819b2a593a33a3"));
    ("inv-r12-sg-match-arith-dflt", ("ff38ce1aa7f341f5756c8c7b0d7d7108", "46c6cb8717a1bec12d0eaa5350ca3af6"));
    ("inv-r12-sg-match-arith-o1", ("f488428ed76675b079b2deb6dfd4585f", "93f719251573d02b21ed5c71de044599"));
    ("inv-r12-sg-match-bytes-dflt", ("94a96838f53ba4787e1b2511b2c577db", "2ab6c3612a62cb9c0506a148d9edd01e"));
    ("inv-r12-sg-match-bytes-o1", ("6bb8ae19e1347a282c4b848f0af1318d", "0f7c45ff6d1af97ef33c6ff76907bd6c"));
    ("inv-r12-sg-match-length-dflt", ("c4a52a3d2bef0454eb52a22b8aecaf59", "edd04bc54ac39038142f78f0ecd4f6b2"));
    ("inv-r12-sg-match-length-o1", ("666ef3f23d8feecaa2459aecee08c170", "ed4c688866932613e9b1e1903eeb6ec6"));
    ("inv-r12-sg-match-mvdst-dflt", ("4ece6dca653096aa866e19ff933a3877", "6128ad639bd7d64e0119e5cf302cbc94"));
    ("inv-r12-sg-match-mvdst-o1", ("3359b23fb304f695c16ce9e0907a354a", "1cec09128421dd43dc58c7d585790550"));
    ("inv-r12-sg-match-mvsrc-dflt", ("dc254d44ce769507ce3bafc4d028f737", "b48833339a7f4714b56a74a38ae986d4"));
    ("inv-r12-sg-match-mvsrc-o1", ("10377884bde6e946bcbc3ecf0e19a8b2", "e0a679f0f9207596519ad9381291321b"));
    ("inv-r12-sg-search-bytes-dflt", ("d720589f429ebbfd15c3379633614728", "6ad969f7288b2180174ebf637f20036f"));
    ("inv-r12-sg-search-bytes-o1", ("e5e32c273781427b38d0c9ab41f6f727", "189cc1fd650a63ad4697a6408c7063cb"));
    ("inv-r12-sg-search-length-dflt", ("db2b066982d58e6b38a9a56858db67b0", "14464583290c93bc8a3a1f4a6637ee34"));
    ("inv-r12-sg-search-length-o1", ("24ca9c30988319824334f6ff63c8d429", "552bd5465401a542cf5ea3e9d0cdec9c"));
    ("inv-r12-sg-search-mvsrc-dflt", ("8a2167657ec1a2700f40743f02ccb586", "58a58c3bc29ef58a2c9324f870f95a56"));
    ("inv-r12-sg-search-mvsrc-o1", ("082af028e4144f885864b5f482d76439", "5b4eb627a38f29b669b7e6ac08254e40"));
    ("inv-r12-sg-select-arith-dflt", ("5d39c3f8d1fb3d375f7f00ee2ea031f4", "822dcfd67266fc8de7fde4eb8dd6aab9"));
    ("inv-r12-sg-select-arith-o1", ("991670318f5d3a357e484439fd65c48b", "5c4bf917d211bf8e66bfb7c6fa7de13c"));
    ("inv-r12-sg-select-bytes-dflt", ("b4ccaebe11143c99403b78c59ccaa86c", "0645b4822baa43faa9a32bd442a2b493"));
    ("inv-r12-sg-select-bytes-o1", ("b3b8ac1fa4e14ad4adcb34fd72290e37", "d95879aa2439531547852138e6bc8ac9"));
    ("inv-r12-sg-select-constr-dflt", ("1f66cbf79b5e935fa5264d1b7833c32f", "92da554644ef140e6e0ac6b4a010e0cf"));
    ("inv-r12-sg-select-constr-o1", ("d2c2b0389ef7f9a70a6101f824e9098d", "449f51999b0be35d51212c3bf407eb32"));
    ("inv-r12-sg-select-in-loop-dflt", ("c01845ee521a006f0d0d186107db04c3", "4f69314f0275fe978011d1f445081945"));
    ("inv-r12-sg-select-in-loop-o1", ("97dea730a03dec667266e42643af66bb", "eee16f807e8f014f0dd4d14b95c528fa"));
    ("inv-r12-sg-select-length-dflt", ("d8984a2b5f2cfa958f75214f19a69d91", "80089291ec411db84309621f9637f436"));
    ("inv-r12-sg-select-length-o1", ("bba82be080f5b3e5afd5fd3f085c8d0e", "576ae2f8f79278a06b0acfe635281cca"));
    ("inv-r12-sg-select-mvdst-dflt", ("609e634d3ea26cb370acbe60f10b3957", "0ee87b574d2441a47171bd65bcc9717c"));
    ("inv-r12-sg-select-mvdst-o1", ("7820dff2d07809e5f45f073afa26e127", "4a5e197832249fa0588f55e2d15fcf3e"));
    ("inv-r12-sg-select-mvsrc-dflt", ("5351f45676d87125b0a81bae4cf8fd9c", "d91b98c45a92bac9e20e788cae7862c5"));
    ("inv-r12-sg-select-mvsrc-o1", ("3424dea1efac0b0ad874d20d94588409", "91f48a3a84a973f1b8cc609d49c25597"));
    ("inv-r12-sg-single-arith-dflt", ("07789f545032c6dc8463ac7e6ac74eef", "822dcfd67266fc8de7fde4eb8dd6aab9"));
    ("inv-r12-sg-single-arith-o1", ("d19d64c2df1c71aacaa78a8aba1f135e", "5c4bf917d211bf8e66bfb7c6fa7de13c"));
    ("inv-r12-sg-single-bytes-dflt", ("6cfc6af369a847e6ac8a5e84ecec01c8", "0645b4822baa43faa9a32bd442a2b493"));
    ("inv-r12-sg-single-bytes-o1", ("661e2e27a99f4bce01bb944d5fdd32fe", "d95879aa2439531547852138e6bc8ac9"));
    ("inv-r12-sg-single-constr-dflt", ("062e3568a2bc035a27519c96b8a69f64", "92da554644ef140e6e0ac6b4a010e0cf"));
    ("inv-r12-sg-single-constr-o1", ("233a177c2f2cfc27bafb1807ebaa664f", "449f51999b0be35d51212c3bf407eb32"));
    ("inv-r12-sg-single-in-loop-dflt", ("6e4da0904257a3da589085385815317a", "4f69314f0275fe978011d1f445081945"));
    ("inv-r12-sg-single-in-loop-o1", ("7e4fdbc3e5c69a51b64a3c01af02fa82", "eee16f807e8f014f0dd4d14b95c528fa"));
    ("inv-r12-sg-single-length-dflt", ("0c376703dab901822407ba256a5fb43f", "80089291ec411db84309621f9637f436"));
    ("inv-r12-sg-single-length-o1", ("22a52b291493147da9b62dbc4d02c952", "576ae2f8f79278a06b0acfe635281cca"));
    ("inv-r12-sg-single-mvdst-dflt", ("aa8e56653d54b88ea4a9b1c20b3ef676", "0ee87b574d2441a47171bd65bcc9717c"));
    ("inv-r12-sg-single-mvdst-o1", ("b5c5562870515addbe5ce45c409f48a9", "4a5e197832249fa0588f55e2d15fcf3e"));
    ("inv-r12-sg-single-mvsrc-dflt", ("103ee6d7d5d97d8e5cf3d3192c839f95", "d91b98c45a92bac9e20e788cae7862c5"));
    ("inv-r12-sg-single-mvsrc-o1", ("81a643ebfa996205a9ac91b3ebd61228", "91f48a3a84a973f1b8cc609d49c25597"));
    ("inv-r12-sg-using-arith-dflt", ("07789f545032c6dc8463ac7e6ac74eef", "822dcfd67266fc8de7fde4eb8dd6aab9"));
    ("inv-r12-sg-using-arith-o1", ("d19d64c2df1c71aacaa78a8aba1f135e", "5c4bf917d211bf8e66bfb7c6fa7de13c"));
    ("inv-r12-sg-using-bytes-dflt", ("6cfc6af369a847e6ac8a5e84ecec01c8", "0645b4822baa43faa9a32bd442a2b493"));
    ("inv-r12-sg-using-bytes-o1", ("661e2e27a99f4bce01bb944d5fdd32fe", "d95879aa2439531547852138e6bc8ac9"));
    ("inv-r12-sg-using-constr-dflt", ("df3d694216b3dfcc9322a73b0c8c9f0e", "120109eb65971e4c1ea33428a3388b17"));
    ("inv-r12-sg-using-constr-o1", ("8ce4a0e9f655a6a84dfa9af6d6c38a5a", "9b3d35e71bde64e13f75a37bf0146672"));
    ("inv-r12-sg-using-in-loop-dflt", ("6e4da0904257a3da589085385815317a", "4f69314f0275fe978011d1f445081945"));
    ("inv-r12-sg-using-in-loop-o1", ("7e4fdbc3e5c69a51b64a3c01af02fa82", "eee16f807e8f014f0dd4d14b95c528fa"));
    ("inv-r12-sg-using-length-dflt", ("0c376703dab901822407ba256a5fb43f", "80089291ec411db84309621f9637f436"));
    ("inv-r12-sg-using-length-o1", ("22a52b291493147da9b62dbc4d02c952", "576ae2f8f79278a06b0acfe635281cca"));
    ("inv-r12-sg-using-mvdst-dflt", ("aa8e56653d54b88ea4a9b1c20b3ef676", "0ee87b574d2441a47171bd65bcc9717c"));
    ("inv-r12-sg-using-mvdst-o1", ("b5c5562870515addbe5ce45c409f48a9", "4a5e197832249fa0588f55e2d15fcf3e"));
    ("inv-r12-sg-using-mvsrc-dflt", ("103ee6d7d5d97d8e5cf3d3192c839f95", "d91b98c45a92bac9e20e788cae7862c5"));
    ("inv-r12-sg-using-mvsrc-o1", ("81a643ebfa996205a9ac91b3ebd61228", "91f48a3a84a973f1b8cc609d49c25597"));
    ("mx-whole-constr-fields", ("057dcd2510784275c81199a2a6694f49", "e63983fe0dbcd9fbd1573264cb962d6f"));
    ("mx-whole-contains-list", ("bea84744757301f2844ddb92ebfdbfbf", "fd2db2d2a1aac2c5e045543ba4f6040d"));
    ("mx-whole-dataequals-call-linkage", ("9e790911595ba1cbee322cf7e2a2868a", "75ed1f77daa21352ae0f5a7ed447c02d"));
    ("mx-whole-display-flat", ("00b627ebe74871749fdf2f4dd848f05e", "e6f295345d1bf046e758e6d5662cc592"));
    ("mx-whole-display-linkage", ("a6ce78a069519e09c6273d3e225c38e4", "43f4643d46bbabc6ddfe2fd26147e0c2"));
    ("mx-whole-eq-linkage", ("0e3e8291afa9c434e4c9dae6418e964c", "fac99e6a223b2dfaedac9db3a2879f6d"));
    ("mx-whole-head-list", ("eef1ed22ff20740174638569d703b0e5", "18a7ea7bbfb83bfb2806477176ba8999"));
    ("mx-whole-in-list", ("bea84744757301f2844ddb92ebfdbfbf", "fd2db2d2a1aac2c5e045543ba4f6040d"));
    ("mx-whole-inspect-target", ("68aa2df5fb226f8a66d2801bcbd249d7", "0128b2eba856c6a3a81f1cd5aec7d3b9"));
    ("mx-whole-length-flat", ("68703ce44ae1f056e3fa592399c56b77", "4bf423314185c0a2ab18603372dccae7"));
    ("mx-whole-list-linkage", ("91fc26f8ad7393941f36c50bd9e3d706", "a3736adf41c83c16d3bb9ea800e78b29"));
    ("mx-whole-movecorr-ok", ("c272169585ca9c0c7335dce62a49dc48", "687b5f29c7742879e4a072c9cf80bb83"));
    ("mx-whole-null-list", ("32e3fac2b18494ff92e21c0394e0c95d", "0b552f9768cd72af40154986325d1207"));
    ("mx-whole-search-flat", ("a1fe79003d1094cd9909641b1c30bfe6", "a3a48f1ec07e7036b0ffd78655b45024"));
    ("mx-whole-serialise-linkage", ("dc49eca3a88cdecff39199977879bf0a", "5c3db0abf96b4c5dce6ebe617cb6a8e5"));
    ("mx-whole-tail-list", ("ed1bb946f157063b8362f2e3c1bf9b22", "bb79bb46a589f579dc42ffc9ec6db49e"));
    ("r5-fwdisplay", ("00b627ebe74871749fdf2f4dd848f05e", "2458308f6e65a5a8111809722a80d684"));
    ("r5-selwhole", ("3b277b4f5c339e70b70da073d7899c44", "c506a53d5b232d7d5b5caaff68a8c87f"));
    ("r5-tablesub", ("ae841607e0b9e61577bb59aca7fc9bc0", "159c2aef0bd494b0b39c6f66126270fb"));
    ("inv-r12-ex-map-in-func-o1", ("945f48066b1a2f8ae56e1c30aaaab911", "0139e08c7247f347a372acb9453813a8"));
    ("inv-r12-ex-map-in-func-dflt", ("36f82b227b7868075d723f844c832813", "37f0facf265f12965cdbb9f4a4802bf0"));
    ("inv-r12-ex-map-in-loop-o1", ("d2bad77383563afbfc40009cfb706297", "030936446f5afdb7f7ad6173c5a3a0d8"));
    ("inv-r12-ex-map-in-loop-dflt", ("624eca02d9e2baf82a9b66851e7a9e81", "4bdfa8021db595d45d727abf069b35fe"));
    ("inv-r12-ex-map-mvdst-o1", ("adeebdc1019f564524c9e6574da32d76", "a189269aced179bc3721511d05dfe452"));
    ("inv-r12-ex-map-mvdst-dflt", ("ef5eb507932a64d455be970708b092cf", "59cc06dd6c751ee0c771c7efd0118365"));
    ("inv-r12-ex-map-mvsrc-o1", ("9b68b2b5119a6d258bd6150fae5650d0", "d5adc2edb8355581b2819b2a593a33a3"));
    ("inv-r12-ex-map-mvsrc-dflt", ("47e83822d3e6e92073eb3c972ff379a8", "ef1830c26ba2aeb1cdee4a55e44d55e5"));
    ("inv-r12-ex-map-constr-o1", ("69073a86cc2693ebe0c1b990b7a0ae4b", "51067e96b7898ae2e945492f42f018ac"));
    ("inv-r12-ex-map-constr-dflt", ("7ffa785776d92573667f793e2adf8941", "b1f105300b75ffca54157d40709fbd54"));
    ("inv-r12-ex-map-bytes-o1", ("a1b423233c2784d48eea4d6fb9cf2b0b", "ebc9b0d582a6bf79c01dfe49c2171020"));
    ("inv-r12-ex-map-bytes-dflt", ("88dd357c6a54452791dc40cbdfe88795", "413b30c6d6ae2d41d379ba5afce4b66f"));
    ("inv-r12-ex-map-arith-o1", ("2b71d5f46a46524f4ee2cf120a0d83ef", "da20617e6330490d40053bc5b431fd63"));
    ("inv-r12-ex-map-arith-dflt", ("57e9682c340c99c84aae62dba5ad14e1", "31136233f09bedfac67272840de6ee2f"));
    ("inv-r12-ex-map-length-o1", ("8c5f6415669ea690edd539e5309bbbbf", "d6c0973b68f1ab20334599e3284a27c2"));
    ("inv-r12-ex-map-length-dflt", ("c43f6b7c224177426170fd5eebf30ab9", "4cca8eba37f74832d01d93c1cf48557f"));
    ("inv-r12-ex-map-whole-ser-o1", ("14ff192309f579dec2dbbddecd2156ad", "1b94e99cf44f7ab73346f34c2c8204a6"));
    ("inv-r12-ex-map-whole-ser-dflt", ("580d8e537acb288e1f9b7b65044b7a60", "f3870a7a4f4d68804acf07303fefa07f"));
    ("inv-r12-ex-map-elt-read-o1", ("62edcf8d73e51f425009f5b8986b5484", "bb8a4319d16624868f3bdf3a47da0323"));
    ("inv-r12-ex-map-elt-read-dflt", ("a124900944bfa9cf4f119706691d8f1c", "8363cdfeb626ad65f87afc25d05c15a1"));
    ("r4-rootwhole", ("d2297234896e72938ba2a4500d34e07d", "9340414a7c59d25c33866a1f570fd462"));
    ("r4-dynwhole", ("32e3fac2b18494ff92e21c0394e0c95d", "97eda3c30d9da45f55d09232767bc895"));
    ("inv-r12-ex-search-mvsrc-o1", ("48515def530f5bac4c19d94fac3eec1a", "110a09caac70f83b40c2ae9cace7dba5"));
    ("inv-r12-ex-search-mvsrc-dflt", ("46810b4bc0dfee8850dce1ef7b62af28", "3b14ce1708620023ed607dd9f5350cd9"));
    ("inv-r12-ex-search-bytes-o1", ("527cd8c4eeee34ae404bf48143a228fd", "41486ff8633cec09bd7e61f54065b51d"));
    ("inv-r12-ex-search-bytes-dflt", ("45de3d61d76ad803b5bb0efa3b28d5ed", "f1722b8bbd9ddfcbedcb26e8a78088b6"));
    ("inv-r12-ex-search-elt-write-o1", ("5c97a7ef85b0b0054ce37eee623acb74", "bd25c977586942914fa532ea7939c6d5"));
    ("inv-r12-ex-search-elt-write-dflt", ("97c56fd04314388f8600a1700fc064e4", "8599c626176a49679763b2408fc13b62"));
    ("inv-r12-ex-select-elt-write-o1", ("64a71b6511ffaf33fb953778dde77d5e", "ad4ffe98fabdcf7a896ac37f7caab109"));
    ("inv-r12-ex-select-elt-write-dflt", ("d0363c5991ab0e15a7cfdc5271adfcf7", "11bdb0cba36928d8131f72501612af9d"));
    ("inv-r12-ex-cond88-in-func-o1", ("1357e3f3d8bb132f1a69350ed1600696", "856037f072fe2c3cf4edf8e5c86d2d36"));
    ("inv-r12-ex-cond88-in-func-dflt", ("083c9319932c1b6c83c6a7ef4fa2639b", "a1c4b467164ce11f8befc1b4d906497e"));
    ("inv-r12-ex-cond88-elt-read-o1", ("5d31a22b285616523b1c8a902b298e34", "c200ebe17892cc665e922ecf760ff392"));
    ("inv-r12-ex-cond88-elt-read-dflt", ("cae3a2295c2b4d225853a093cc776d07", "371eb95b4201490c10ba619597dec91b"));
    ("inv-map-elsewhere-o1", ("a45c97d8a0dc35dc16a248ad72477a76", "ef86493eab3890cd75bb86e4255de2b9"));
    ("inv-map-elsewhere-dflt", ("34444398fa3fe38977b0b046ea0f594e", "92a23cdab638e13b99869170c6b4b796"));
    ("inv-search-elsewhere-o1", ("325fb70320603fe6b132e69757f314a8", "df9c99ce254b84dfc42c8bd2d193533d"));
    ("inv-search-elsewhere-dflt", ("2a3c5d7097e59f27cc9e980075937044", "2eb23f358438aac49726db534a2b25bc"));
    ("inv-pattern-elsewhere-o1", ("1e487b833a69c3baa41c893ac5df74a3", "c518b0c5ccac210408df9bc40045915d"));
    ("inv-pattern-elsewhere-dflt", ("79082be870b3ccb6042b5f3800acc64d", "2e769db649d1e0292b325b2ac7ad4733"));
    ("inv-cond88-o1", ("d392a08fc229cea814b45674eedb7837", "5f9ff6519733b22519d22273b1db2ddf"));
    ("inv-cond88-dflt", ("a769bbb1b4813fd5f5076de2549888f4", "2794275d4ca02bc64dc0f091867666f5"));
    ("inv-r12-ex-select-in-loop-o1", ("f2caf95923ce845e2320349ed287550b", "eee16f807e8f014f0dd4d14b95c528fa"));
    ("inv-r12-ex-select-in-loop-dflt", ("de0b034c90591930a31cc7ddcb360d11", "4f69314f0275fe978011d1f445081945"));
    ("inv-r12-ex-select-mvdst-o1", ("f66e85fbe47c57c26124b24be02bd7b5", "4a5e197832249fa0588f55e2d15fcf3e"));
    ("inv-r12-ex-select-mvdst-dflt", ("b1af77db78e6cdad5571d0caed86bc3f", "0ee87b574d2441a47171bd65bcc9717c"));
    ("inv-r12-ex-select-mvsrc-o1", ("2417a9e97163bc1e601bbab89346837b", "91f48a3a84a973f1b8cc609d49c25597"));
    ("inv-r12-ex-select-mvsrc-dflt", ("92c60fffb45053faeeea220c2a806609", "d91b98c45a92bac9e20e788cae7862c5"));
    ("inv-r12-ex-select-constr-o1", ("47dbc2d801b7c79b50bbde4505044910", "449f51999b0be35d51212c3bf407eb32"));
    ("inv-r12-ex-select-constr-dflt", ("a06c0e50cbc87e833760f24a673c4fa1", "92da554644ef140e6e0ac6b4a010e0cf"));
    ("inv-r12-ex-select-bytes-o1", ("f3caf28c92394a8a4a34a098a5caa130", "d95879aa2439531547852138e6bc8ac9"));
    ("inv-r12-ex-select-bytes-dflt", ("9e4965616963ebcba5041e3276b21894", "0645b4822baa43faa9a32bd442a2b493"));
    ("inv-r12-ex-select-arith-o1", ("7951e787f28721272f9ff37f15b150c3", "5c4bf917d211bf8e66bfb7c6fa7de13c"));
    ("inv-r12-ex-select-arith-dflt", ("b79fbbe7d3a3a8504d1c4a70fc9bd495", "822dcfd67266fc8de7fde4eb8dd6aab9"));
    ("inv-r12-ex-select-length-o1", ("8c50d4ae483d42d05141d231c70de745", "576ae2f8f79278a06b0acfe635281cca"));
    ("inv-r12-ex-select-length-dflt", ("429f741195afdcbb01b51e6c2f036a4c", "80089291ec411db84309621f9637f436"));
    ("inv-r12-ex-cond88-in-loop-o1", ("7aa0ea99d31140ba51520c2468a7e020", "37555010fddfda1220a616fc686b6472"));
    ("inv-r12-ex-cond88-in-loop-dflt", ("e17dc037cf4a9a4f43d1482063cf12ee", "408fbdba2a6178ea97b6f982daef1685"));
    ("inv-r12-ex-cond88-mvdst-o1", ("8a75b283eb4609fe989f7918b15f7ae2", "154ff8796c9a29d304c4d7efe2243ea1"));
    ("inv-r12-ex-cond88-mvdst-dflt", ("f00fe5e70f4566397f4fefef4ea78bb7", "bafa13b5a3dfacddf42f303b3032c7e7"));
    ("inv-r12-ex-cond88-mvsrc-o1", ("ddb871cece048f8ddd6db90e99033ce5", "52730582b820dcff3bc0dd0a037bf933"));
    ("inv-r12-ex-cond88-mvsrc-dflt", ("43f8a6162ffa7cf28794a359c3941d82", "d048e51de5891ba4fe89d40ea49893b5"));
    ("inv-r12-ex-cond88-constr-o1", ("26ddb15ccd7beecb48803baa19cde061", "aae90eadec5810fb52201cf348a5cee2"));
    ("inv-r12-ex-cond88-constr-dflt", ("09d0f534b16c8705c85c5d0325ec5ddf", "9d96c02816df9eea08de6113ce6b93a9"));
    ("inv-r12-ex-cond88-bytes-o1", ("135ba16eb7775825f12e4f32935cc208", "33cab7e0bd8d2d65198255bb425cc3c4"));
    ("inv-r12-ex-cond88-bytes-dflt", ("4af16304ad553a768dbaee99e0fc8820", "d09816a6199fef1cdecd691b37a752b3"));
    ("inv-r12-ex-cond88-arith-o1", ("a282b1811753c307a509a0c17209a5ef", "89cfdc3cdddb2a7aeecda612d2dbacfa"));
    ("inv-r12-ex-cond88-arith-dflt", ("0aaa9edec9797f10214d5ab930b5ba1d", "bc4ae891cda5b384dd1a9edd92ddb21d"));
    ("inv-r12-ex-cond88-length-o1", ("e00bd49c3d7f92edc3da4b11306f8a90", "498ebb9cdf219973e0adf045f8753bf9"));
    ("inv-r12-ex-cond88-length-dflt", ("2e78bdab83647e44037602dfaedcb352", "c1cf0dbd1f02f0a3992aacb478f1851c"));
    ("inv-r12-ex-map-elt-write-o1", ("2f32e3ebcfdbb6ecf89e4cf58caac1b1", "c0dac175a72d19b927df675799423fd4"));
    ("inv-r12-ex-map-elt-write-dflt", ("a3a00909f381f7ba4ddcc1d668ab58cb", "b1d15c42341bd73fc9598fbef5e42988"));
    ("inv-r12-ex-match-mvdst-o1", ("f60e669e05608da29f707e587858ef9d", "08bdd03d2a93e8d1bcd43ad5ea14da52"));
    ("inv-r12-ex-match-mvdst-dflt", ("3f67a1f9914f4bdaa9b23abf58e3b14a", "021282df12d1bbb17762719a26d266fc"));
    ("inv-r12-ex-cond88-unstring-tgt-o1", ("dac397baa8214f2d577122ea68ee5ade", "5f077a5264cd27282232a441a6ef8c55"));
    ("inv-r12-ex-cond88-unstring-tgt-dflt", ("806798cdb38c9c3d95fe29e7055cd51d", "a55904918efb9dceef1e4e76cae95d99"));
    ("inv-r12-ex-cond88-elt-write-o1", ("c037cf3d69255202aa882112377f6bc1", "5690c857faec5d671c899645485efca0"));
    ("inv-r12-ex-cond88-elt-write-dflt", ("ba95e68cf8f7aa093f749ab478318d41", "18c981451c5f26b69661801cc2a7e4c7"));
    ("r5-selshadow", ("ec8bfe5b8b584665033adb653eeefbef", "2bc217df7fbd130d6039b3eeb8050c05"));
    ("mx-whole-list-lkroot", ("91fc26f8ad7393941f36c50bd9e3d706", "a5dc0ed9bca00afab55183e936b72a63"));
    ("mx-whole-eq-lkroot", ("0e3e8291afa9c434e4c9dae6418e964c", "144312e79736dbcaefe3887b3f4bec8f"));
    ("mx-whole-serialise-lkroot", ("dc49eca3a88cdecff39199977879bf0a", "a0ed6ab2971b70a468f45f2ec538845e"));
  ]

let check_uplc_digest_pins_many ~(entries : (string * string * string) list) =
  let lines =
    List.concat_map
      (fun (label, base_uplc, head_uplc) ->
        let base_md5 = Digest.to_hex (Digest.string base_uplc) in
        let head_md5 = Digest.to_hex (Digest.string head_uplc) in
        match List.assoc_opt label uplc_digest_pins with
        | Some (exp_base, exp_head) when exp_base = base_md5 && exp_head = head_md5 ->
            []
        | Some (exp_base, exp_head) ->
            [
              Printf.sprintf
                "PINMISMATCH %s base_md5=%s head_md5=%s \
                 expected_base_md5=%s expected_head_md5=%s base_len=%d \
                 head_len=%d"
                label base_md5 head_md5 exp_base exp_head
                (String.length base_uplc) (String.length head_uplc);
            ]
        | None ->
            [
              Printf.sprintf "PINMISSING %s base_md5=%s head_md5=%s" label
                base_md5 head_md5;
            ])
      entries
  in
  match lines with
  | [] -> ()
  | _ -> assert_failure (String.concat "\n" lines)

let check_uplc_digest_pins ~label ~base_uplc ~head_uplc =
  check_uplc_digest_pins_many ~entries:[ (label, base_uplc, head_uplc) ]

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let str_contains s sub =
  let ns = String.length s and nsub = String.length sub in
  let rec go i =
    i + nsub <= ns && (String.sub s i nsub = sub || go (i + 1))
  in
  go 0

(* Runs pluc once; callers use [eval_uplc], which rejects setup
   failures. *)
let eval_uplc_raw uplc_text arg =
  let uplc_path = Filename.temp_file "reg_cbl62mx_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_cbl62mx_" ".out" in
      let stderr_path = Filename.temp_file "reg_cbl62mx_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove stdout_path with Sys_error _ -> ());
          (try Sys.remove stderr_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "pluc --timeout 60 %s --arg %s > %s 2>%s"
                 (Filename.quote uplc_path) (Filename.quote arg)
                 (Filename.quote stdout_path)
                 (Filename.quote stderr_path))
          in
          let err =
            try read_file stderr_path with Sys_error _ -> ""
          in
          (status, read_file stdout_path ^ "\n[stderr]\n" ^ err)))

(* A pluc argument/program parsing failure (exit 2, "Error parsing",
   "Parse error") is harness or fixture breakage, never run-time
   evidence: fail loudly instead of letting an equal or pinned exit
   code sanctify it (R9 F2, R10). Every runner in this file evaluates
   through here, so a setup failure can pass as evidence for neither
   the base nor the HEAD compiler. *)
let eval_uplc uplc_text arg =
  let status, out = eval_uplc_raw uplc_text arg in
  if status = 2 || str_contains out "Error parsing" then
    assert_failure
      (Printf.sprintf
         "pluc setup failure (status %d), not run-time evidence, for \
          arg %s: %s"
         status arg
         (String.sub out 0 (min 300 (String.length out))));
  (status, out)

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

let spending_arg ?(txinfo = txinfo) datum_data =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    txinfo datum_data

let unused_datum_arg = spending_arg "Constr 0 [Constr 0 [I 0]]"

(* INPUT-DATA OCCURS declares a list of rows. A single row containing
   a column list has the opposite nesting and must be rejected. *)
let whole_rows_arg =
  spending_arg "List [Constr 0 [I 7], Constr 0 [I 8], Constr 0 [I 9]]"

let whole_list_datum_arg =
  spending_arg "Constr 0 [List [I 7, I 7, I 7]]"

let check_accept ~label ~uplc ~arg =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT (status 0), got %d out %s"
       label status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0)

let check_unit ~label ~uplc ~arg =
  let status, out = eval_uplc uplc arg in
  assert_equal ~msg:(label ^ " " ^ out) ~printer:string_of_int 0 status;
  assert_equal ~msg:label ~printer:Fun.id "(program 1.1.0 (con unit ()))"
    (String.trim (List.hd (String.split_on_char '\n' out)))

(* ---------- fixtures ---------- *)

(* Body lines are indented 7 spaces; body index [i] lives on
   [body_start + i]. *)
(* [build_select] carries ON-CHAIN-IO SECTION lines (SELECT ...
   ASSIGN TO ...) between CONFIGURATION SECTION and DATA DIVISION
   for the SELECT-shadowed shapes (R5): the SELECT wrapper binds the
   shadow name inside the WORKING-STORAGE TLets. Every other cell
   goes through [build] (empty SELECT), so existing line numbers
   never move. *)
let build_select ~id ~ws ~linkage ~select ~body =
  let header =
    [ "IDENTIFICATION DIVISION.";
      "CONTRACT-ID. " ^ id ^ ".";
      "SCRIPT-PURPOSE. SPENDING.";
      "ENVIRONMENT DIVISION.";
      "CONFIGURATION SECTION.";
      "COMPILER-TARGET. CARDANO-UPLC-V3." ]
    @ select
    @ [ "DATA DIVISION."; "WORKING-STORAGE SECTION." ]
  in
  let middle = [ "PROCEDURE DIVISION."; "MAIN-LOGIC." ] in
  let trailer = [ "END CONTRACT " ^ id ^ "." ] in
  let lines =
    header @ ws @ linkage @ middle
    @ List.map (fun s -> "       " ^ s) body
    @ trailer
  in
  let body_start =
    List.length header + List.length ws + List.length linkage
    + List.length middle + 1
  in
  (String.concat "\n" lines ^ "\n", body_start)

let build ~id ~ws ~linkage ~body =
  build_select ~id ~ws ~linkage ~select:[] ~body

(* Multi-paragraph variant of [build_select] for function-paragraph
   tests: [paras] is an association list of paragraph name to body
   lines; the first paragraph is the entry. Returns the source; body
   line numbers are recomputed by the caller when needed. *)
let build_paras ~id ~ws ~linkage ~select ~using ~paras =
  let header =
    [ "IDENTIFICATION DIVISION.";
      "CONTRACT-ID. " ^ id ^ ".";
      "SCRIPT-PURPOSE. SPENDING.";
      "ENVIRONMENT DIVISION.";
      "CONFIGURATION SECTION.";
      "COMPILER-TARGET. CARDANO-UPLC-V3." ]
    @ select
    @ [ "DATA DIVISION."; "WORKING-STORAGE SECTION." ]
  in
  let trailer = [ "END CONTRACT " ^ id ^ "." ] in
  let para_lines (name, stmts) =
    (name ^ ".") :: List.map (fun s -> "       " ^ s) stmts
  in
  let procedure =
    match using with
    | None -> "PROCEDURE DIVISION."
    | Some u -> "PROCEDURE DIVISION USING " ^ u ^ "."
  in
  let lines =
    header @ ws @ linkage @ [ procedure ]
    @ List.concat_map para_lines paras
    @ trailer
  in
  String.concat "\n" lines ^ "\n"

(* PROCEDURE DIVISION USING variant of [build_select] (explicit USING
   parameters are second bindings in the CBL-62 pre-pass). *)
let build_using ~id ~ws ~linkage ~select ~using ~body =
  let header =
    [ "IDENTIFICATION DIVISION.";
      "CONTRACT-ID. " ^ id ^ ".";
      "SCRIPT-PURPOSE. SPENDING.";
      "ENVIRONMENT DIVISION.";
      "CONFIGURATION SECTION.";
      "COMPILER-TARGET. CARDANO-UPLC-V3." ]
    @ select
    @ [ "DATA DIVISION."; "WORKING-STORAGE SECTION." ]
  in
  let middle =
    [ "PROCEDURE DIVISION USING " ^ using ^ "."; "MAIN-LOGIC." ]
  in
  let trailer = [ "END CONTRACT " ^ id ^ "." ] in
  let lines =
    header @ ws @ linkage @ middle
    @ List.map (fun s -> "       " ^ s) body
    @ trailer
  in
  String.concat "\n" lines ^ "\n"

let linkage_unused =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 WS-LIMIT PIC 9(5)." ]

let linkage_lk_table =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 LK-DATUM.";
    "15 LK-I PIC 9(4) OCCURS 3 TIMES." ]

let linkage_input_lk_table =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 LK-I PIC 9 OCCURS 3 TIMES." ]

(* Finding 3 shape: the LINKAGE root itself carries OCCURS, so X is a
   table field through the exploded root (reviewer linkage_root.py). *)
let linkage_exploded_root =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA OCCURS 3 TIMES.";
    "15 X PIC 9 VALUE 7." ]

(* Reviewer MATCHING probes: a scalar Data field under a plain
   INPUT-DATA root, carrying the Constr under test. *)
let linkage_with_D =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 D USAGE DATA." ]

(* Reviewer qualifier probes (R4 finding 2): G-table-X first,
   H-scalar-X last. *)
let linkage_qual_matching_table =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 G.";
    "20 X USAGE DATA OCCURS 3 TIMES.";
    "15 H.";
    "20 X USAGE DATA." ]

(* Reverse order: G-scalar-X first, H-table-X last. *)
let linkage_qual_matching_scalar =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 G.";
    "20 X USAGE DATA.";
    "15 H.";
    "20 X USAGE DATA OCCURS 3 TIMES." ]

(* ---------- refusal assertions ---------- *)

let refuse_source ~label ~source =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label
           (Parse.format_error err))
  | Ok program -> (
      match
        (try
           let _ = Cir_fixture.lower_with_locations program in
           None
         with Transform_error.Error err -> Some err)
      with
      | None ->
          assert_failure
            (label ^ ": expected refusal, but compiled clean")
      | Some err -> err)

let check_cbl62 ~label ~field ~occurs ~count ~line ~col source =
  let expected =
    Printf.sprintf
      "error: [CBL-62] %s is a table field (%s OCCURS %d); use %s(n)"
      field occurs count field
  in
  match refuse_source ~label ~source with
  | Transform_error.Located (Some loc, msg) ->
      assert_equal ~msg:(label ^ " message") expected msg;
      assert_equal ~msg:(label ^ " file") (label ^ ".cabol") loc.filename;
      assert_equal ~msg:(label ^ " line") line loc.line_start;
      assert_equal ~msg:(label ^ " col") col loc.col_start
  | Transform_error.Located (None, msg) ->
      assert_failure (label ^ ": CBL-62 without location: " ^ msg)
  | err ->
      assert_failure
        (label ^ ": wrong error kind: " ^ Transform_error.to_string err)

(* A free-form located refusal with a fully-pinned message (lane 44
   r8 G3: the user-approved B4 EVALUATE-subject-WHEN-88 refusal).
   The exit is non-zero by construction: [refuse_source] fails the
   cell when the program compiles clean instead of refusing. *)
let check_located ~label ~message ~line ~col source =
  match refuse_source ~label ~source with
  | Transform_error.Located (Some loc, msg) ->
      assert_equal ~msg:(label ^ " message") message msg;
      assert_equal ~msg:(label ^ " file") (label ^ ".cabol") loc.filename;
      assert_equal ~msg:(label ^ " line") line loc.line_start;
      assert_equal ~msg:(label ^ " col") col loc.col_start
  | Transform_error.Located (None, msg) ->
      assert_failure (label ^ ": located refusal without location: " ^ msg)
  | err ->
      assert_failure
        (label ^ ": wrong error kind: " ^ Transform_error.to_string err)

(* CBL-57 rides the LinkageWrite constructor with the bare body
   (the "error: [CBL-57]" wrapper is added by to_string). *)
let cbl57_message field =
  Printf.sprintf
    "%s is a LINKAGE item (read-only transaction input); MOVE it into \
     a WORKING-STORAGE item and write that."
    field

let check_cbl57 ~label ~field ~line ~col source =
  let expected = cbl57_message field in
  match refuse_source ~label ~source with
  | Transform_error.LinkageWrite (loc, msg) ->
      assert_equal ~msg:(label ^ " message") expected msg;
      assert_equal ~msg:(label ^ " file") (label ^ ".cabol") loc.filename;
      assert_equal ~msg:(label ^ " line") line loc.line_start;
      assert_equal ~msg:(label ^ " col") col loc.col_start
  | err ->
      assert_failure
        (label ^ ": wrong error kind: " ^ Transform_error.to_string err)

(* OCCURS DYNAMIC tables refuse with the variable-length message
   (no static count), located at the reference. *)
let check_cbl62_dyn ~label ~field ~occurs ~line ~col source =
  let expected =
    Printf.sprintf
      "error: [CBL-62] %s is a variable-length table (%s OCCURS DYNAMIC); \
       use %s(n)"
      field occurs field
  in
  match refuse_source ~label ~source with
  | Transform_error.Located (Some loc, msg) ->
      assert_equal ~msg:(label ^ " message") expected msg;
      assert_equal ~msg:(label ^ " file") (label ^ ".cabol") loc.filename;
      assert_equal ~msg:(label ^ " line") line loc.line_start;
      assert_equal ~msg:(label ^ " col") col loc.col_start
  | Transform_error.Located (None, msg) ->
      assert_failure (label ^ ": CBL-62 without location: " ^ msg)
  | err ->
      assert_failure
        (label ^ ": wrong error kind: " ^ Transform_error.to_string err)

(* Scalar-alias shapes (REDEFINES own-clause and group-REDEFINES
   subordinates): reads and writes go through the scalar extraction,
   so subscripted cells are compile-only like the linkage shapes. *)
let scalar_alias_shape sname =
  sname = "redefines" || sname = "redefines-group"

(* The staging baseline's refusal, pinned from the CLI seat: the
   base must refuse (nonzero exit) and its diagnostic must carry the
   lane-31 rule code and the key phrase. *)
let check_base_shape ~label ~code ~needle base_rc base_out =
  assert_bool (label ^ " base refuses") (base_rc <> 0);
  assert_bool (label ^ " base code " ^ code) (str_contains base_out code);
  assert_bool (label ^ " base phrase") (str_contains base_out needle)

(* Lane-31 shape rules (CBL-63/64/65) ride the StringRule constructor
   with the written operand's location and the rule code. *)
let check_cbl_shape ~label ~code ~message ~line ~col source =
  match refuse_source ~label ~source with
  | Transform_error.StringRule (loc, code', msg) ->
      assert_equal ~msg:(label ^ " code") code code';
      assert_equal ~msg:(label ^ " message") message msg;
      assert_equal ~msg:(label ^ " file") (label ^ ".cabol") loc.filename;
      assert_equal ~msg:(label ^ " line") line loc.line_start;
      assert_equal ~msg:(label ^ " col") col loc.col_start
  | Transform_error.AmbiguousName (loc, msg) when code = "CBL-77" ->
      (* Lane 39: the CBL-77 refusal carries the bare diagnostic
         message (the [CBL-77] prefix is display-only); the loc is
         0-based like every parser span. *)
      assert_equal ~msg:(label ^ " message") message msg;
      assert_equal ~msg:(label ^ " file") (label ^ ".cabol") loc.filename;
      assert_equal ~msg:(label ^ " line") line loc.line_start;
      assert_equal ~msg:(label ^ " col") col loc.col_start
  | err ->
      assert_failure
        (label ^ ": wrong error kind: " ^ Transform_error.to_string err)

(* ---------- CLI helpers (new exe + read-only base exe) ---------- *)

let write_temp_cabol ~label source =
  let path = Filename.temp_file label ".cabol" in
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc source);
  path

(** Lane 34 round 7 (controller decision Y2): [~extra_env] prefixes
    the child command with [env] assignments, so the totprec switch
    below affects only that compiler run. The test process
    environment is never mutated (OUnit2 fails tests that change
    it). *)
let run_cli ?(extra_env = []) exe args =
  let out_path = Filename.temp_file "reg_cbl62mx_cli_" ".out" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out_path with Sys_error _ -> ())
    (fun () ->
      let cmd =
        String.concat " "
          ((if extra_env = [] then []
            else
              [ "env" ]
              @ List.map Filename.quote extra_env)
          @ [ Filename.quote exe ]
          @ List.map Filename.quote args
          @ [ ">"; Filename.quote out_path; "2>&1" ])
      in
      let status = Sys.command cmd in
      (status, read_file out_path))

let totprec_env = [ "CABOL_DEBUG_UPLC_DISABLE=totprec" ]

(** D2 bisection switch: [CABOL_DEBUG_D2_DISABLE=1] keeps the D2 kind
    probes on the HEAD side, restoring the pre-D2 bytes for the
    byte-identity comparisons below (user decision 2026-11-05 drops
    them at default/O3). Threaded per-run through [run_cli], like
    [totprec_env]; the test process environment is never mutated. *)
let no_d2_env = [ "CABOL_DEBUG_D2_DISABLE=1" ]

(** P4 bisection switch (controller decision, lane 60 round 3):
    [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] restores the pre-P4 (333fe80be)
    SI payload roundtrips on the HEAD side, recovering the pre-P4
    base bytes. Threaded per-run through [run_cli], like the D2
    switch above; the test process environment is never mutated. *)
let keep_p4_env = [ "CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1" ]

(** Datum-none bisection switch (lane 95 r2): [CABOL_DEBUG_DATUMNONE_DISABLE=1]
    forces the require-Just datum path on the HEAD side, restoring the
    pre-lane-95 bytes for the byte-identity comparisons below. Threaded
    per-run through [run_cli], like the D2 switch above; the test process
    environment is never mutated. *)
let no_datumnone_env = [ "CABOL_DEBUG_DATUMNONE_DISABLE=1" ]

(** Continuation-move bisection switch (lane 86):
    [CABOL_DEBUG_CONT_MOVE_DISABLE=1] disables the single-use
    continuation move on the HEAD side, restoring the pre-move bytes
    for the byte-identity comparisons below. Threaded per-run
    through [run_cli], like the D2 switch above; the test process
    environment is never mutated. *)
let no_cont_move_env = [ "CABOL_DEBUG_CONT_MOVE_DISABLE=1" ]

let cli_compile_o1 ?(totprec = false) ?(no_d2 = false) ?(keep_p4 = false)
    ?(no_datumnone = false) ?(no_cont_move = false) ?(extra_args = [])
    exe source =
  let path = write_temp_cabol ~label:"cbl62mx" source in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl62mx_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let status, out =
            run_cli exe
              ~extra_env:
                ((if totprec then [ "CABOL_DEBUG_UPLC_DISABLE=totprec" ]
                  else [])
                @ (if no_d2 then no_d2_env else [])
                @ (if keep_p4 then keep_p4_env else [])
                @ (if no_datumnone then no_datumnone_env else [])
                @ (if no_cont_move then no_cont_move_env else []))
              ([ "compile"; path; "-O"; "1"; "-o"; uplc_path ]
              @ extra_args)
          in
          if status = 0 then (status, read_file uplc_path)
          else (status, out)))

(* Byte-identity against the BASE compiler: HEAD with totprec, the D2
   switch, the P4 roundtrip-keep switch, the datum-none switch, the
   continuation-move switch and the
   narrow payload-shape kill-switch, restoring the pre-lane-48 base
   bytes. Used only where a test asserts byte identity with base; the
   gate-on artifact is exercised elsewhere (check_accept on -O1 output
   without the datum-none switch, or separate eval-parity cells): the
   datum-none switch forces the require-Just path, which faults on the
   Nothing test contexts, so the evaluated artifact must stay on the
   gate-on dispatch. *)
let cli_compile_o1_sw ?(no_datumnone = false) exe source =
  cli_compile_o1 ~totprec:true ~no_d2:true ~keep_p4:true ~no_datumnone
    ~no_cont_move:true
    ~extra_args:[ "--unchecked=payload-shape" ] exe source

(* Default optimization level (no -O flag): the invariant test pins
   base outcomes at both -O1 and default, so HEAD must match at both. *)
let cli_compile_default ?(totprec = false) ?(no_d2 = false)
    ?(keep_p4 = false) ?(no_datumnone = false) ?(no_cont_move = false)
    ?(extra_args = []) exe source =
  let path = write_temp_cabol ~label:"cbl62mx" source in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl62mx_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let status, out =
            run_cli exe
              ~extra_env:
                ((if totprec then totprec_env else [])
                @ (if no_d2 then no_d2_env else [])
                @ (if keep_p4 then keep_p4_env else [])
                @ (if no_datumnone then no_datumnone_env else [])
                @ (if no_cont_move then no_cont_move_env else []))
              ([ "compile"; path; "-o"; uplc_path ] @ extra_args)
          in
          if status = 0 then (status, read_file uplc_path)
          else (status, out)))

(* Copybook variant: the source and its COPY book live in one fresh
   directory (COPY resolves next to the source file). *)
let cli_compile_opt_copybook ?(totprec = false) ?(no_d2 = false)
    ?(keep_p4 = false) ?(no_datumnone = false) ?(no_cont_move = false)
    ?(extra_args = []) exe ~opt
    source ~copy_name ~copy_content =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "cbl62inv_%d_%d" (Unix.getpid ())
         (Random.bits () land 0xFFFFFF))
  in
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "prog.cabol") with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir copy_name) with Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let src_path = Filename.concat dir "prog.cabol" in
      let oc = open_out_bin src_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let cp = open_out_bin (Filename.concat dir copy_name) in
      Fun.protect
        ~finally:(fun () -> close_out_noerr cp)
        (fun () -> output_string cp copy_content);
      let uplc_path = Filename.temp_file "cbl62mx_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let status, out =
            run_cli exe
              ~extra_env:
                ((if totprec then totprec_env else [])
                @ (if no_d2 then no_d2_env else [])
                @ (if keep_p4 then keep_p4_env else [])
                @ (if no_datumnone then no_datumnone_env else [])
                @ (if no_cont_move then no_cont_move_env else []))
              ([ "compile"; src_path; "-o"; uplc_path ] @ opt @ extra_args)
          in
          if status = 0 then (status, read_file uplc_path)
          else (status, out)))

(* ---------- shapes ---------- *)

type expectation =
  | R62 of string * string * int
  | R62D of string * string
      (* OCCURS DYNAMIC table field + nearest DYNAMIC item: the
         variable-length message carries no static count *)
  | R57
  | RShape of string * string (* lane-31 rule code + full message *)
  | RLocated of string
      (* A [Transform_error.Located] refusal with a fully-pinned
         message (lane 44 r8 G3: the user-approved B4
         EVALUATE-subject-WHEN-88 refusal, user decision
         2026-11-03). The cell keeps the non-zero exit (the
         [refuse_source] path raises) and the exact new text. *)
  | Compiles

type shape = {
  sname : string;
  ws : string list;
  linkage : string list;
  select : string list;
  read : string;
  sub : string;
  write : string;
  exp_read : expectation;
  exp_write : expectation;
  slot_value : int;
  eval_ok : bool;
  eval_ok_bare : bool;
      (** Whether a BARE (unsubscripted) read of this shape ACCEPTs the
          slot value: false when the bare read denotes a whole column
          list or faults (multiply-bound shapes exempted from CBL-62
          still compile, but their bare reads do not take the slot
          value). Subscripted (b) cells keep using [eval_ok]. *)
}

(* Companion declarations shared by templates that need them. Names
   avoid every shape's table, index and check names (A/G/X/N/READY/
   LK-I/H/H2/B-companions are disjoint per template). *)
let comp_b = [ "01 B PIC X(32)." ]
let comp_wss = [ "01 WS-S PIC X(6) VALUE \"ABCDEF\"." ]
let comp_wsc = [ "01 WS-C PIC 9 VALUE 0." ]
let comp_wst = [ "01 WS-T PIC X(6)." ]
let comp_wsn = [ "01 WS-N PIC 9 VALUE 7." ]
let comp_s1s2 = [ "01 S1 PIC X(32)."; "01 S2 PIC X(32)." ]
let comp_c2 = [ "01 C2 PIC 9 VALUE 1." ]
let comp_h2 = [ "01 H2 PIC X(2) VALUE \"AB\"." ]
let comp_i = [ "01 I PIC 9 VALUE 0." ]
let comp_d = [ "01 D USAGE DATA." ]

(* The flat leaf is named AA rather than A so the slot search can
   never match inside a keyword: single-letter A also prefixes ADD
   and appears in ACCEPT/THAN, which the slot finder must skip. *)
let shape_flat =
  {
    sname = "flat";
    ws =
      [ "01 AA PIC 9(4) OCCURS 3 TIMES VALUE 7."; "01 N PIC 9 VALUE 0." ];
    linkage = linkage_unused;
    select = [];
    read = "AA";
    sub = "AA(2)";
    write = "AA";
    exp_read = R62 ("AA", "AA", 3);
    exp_write = R62 ("AA", "AA", 3);
    slot_value = 7;
    eval_ok = true;
    eval_ok_bare = true;
  }

let shape_group =
  {
    sname = "group";
    ws =
      [ "01 G OCCURS 3 TIMES.";
        "05 X PIC 9(4) VALUE 7.";
        "01 N PIC 9 VALUE 0." ];
    linkage = linkage_unused;
    select = [];
    read = "X";
    sub = "X(2)";
    write = "X";
    exp_read = R62 ("X", "G", 3);
    exp_write = R62 ("X", "G", 3);
    slot_value = 7;
    eval_ok = true;
    eval_ok_bare = true;
  }

(* Reviewer qualified-table-missed declarations (+ N for the checking
   tails): the qualified read resolves to the table subordinate — but
   X is declared twice, so the single-binding rule (user decision
   2026-10-27) exempts it: CBL-62 never fires, exactly as base. R11:
   the exempt qualified binding is the base scalar (G.X VALUE 7), so
   the (a) cells assert ACCEPT on HEAD exactly as base does. *)
let shape_qual =
  {
    sname = "qual";
    ws =
      [ "01 G OCCURS 3 TIMES.";
        "05 X PIC 9 VALUE 7.";
        "01 H.";
        "05 X PIC 9 VALUE 8.";
        "01 N PIC 9 VALUE 0." ];
    linkage = linkage_unused;
    select = [];
    read = "X OF G";
    sub = "X OF G(2)";
    write = "X OF G";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = true;
    eval_ok_bare = true;
  }

let shape_linkage =
  {
    sname = "linkage";
    ws = [ "01 N PIC 9." ];
    linkage = linkage_lk_table;
    select = [];
    read = "LK-I";
    sub = "LK-I(2)";
    write = "LK-I";
    exp_read = R62 ("LK-I", "LK-I", 3);
    exp_write = R57;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

let shape_lkroot =
  {
    sname = "lkroot";
    ws = [ "01 N PIC 9." ];
    linkage = linkage_exploded_root;
    select = [];
    read = "X";
    sub = "X(2)";
    write = "X";
    exp_read = R62 ("X", "INPUT-DATA", 3);
    exp_write = R57;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

(* Reviewer qualified-ambiguous-missed declarations (+ N): bare and
   qualified reads resolve last-in-preorder, the table subordinate —
   but X is declared twice, so the single-binding rule (user decision
   2026-10-27) exempts it: CBL-62 never fires, exactly as base. R11:
   the exempt binding is the base scalar (T.X VALUE 7), so the bare
   read takes the slot value and the (a) cells assert ACCEPT on HEAD
   exactly as base does. Subscripted reads denote a list access over
   the base scalar and fault exactly as base does (base/new parity in
   the (b) cells, not ACCEPT). *)
let shape_ambiguous =
  {
    sname = "ambiguous";
    ws =
      [ "01 G.";
        "05 X PIC 9 VALUE 8.";
        "05 T OCCURS 3 TIMES.";
        "10 X PIC 9 VALUE 7.";
        "01 N PIC 9 VALUE 0." ];
    linkage = linkage_unused;
    select = [];
    read = "X";
    sub = "X(2)";
    write = "X";
    exp_read = RShape ("CBL-77", "X is declared twice in record G (X OF G, X OF T); rename one");
    exp_write = RShape ("CBL-77", "X is declared twice in record G (X OF G, X OF T); rename one");
    slot_value = 7;
    eval_ok = true;
    eval_ok_bare = true;
  }

(* Reviewer redefines-read-scalar declarations (+ N): REDEFINES
   precedence resolves the scalar, so reads compile and see 8. *)
let shape_redefines =
  {
    sname = "redefines";
    ws =
      [ "01 BASE-N PIC 9 VALUE 8.";
        "01 X REDEFINES BASE-N PIC 9.";
        "01 G OCCURS 3 TIMES.";
        "05 X PIC 9 VALUE 7.";
        "01 N PIC 9 VALUE 0." ];
    linkage = linkage_unused;
    select = [];
    read = "X";
    sub = "X(2)";
    write = "X";
    exp_read = RShape ("CBL-77", "X is also declared as a REDEFINES item (X); rename one");
    exp_write = RShape ("CBL-77", "X is also declared as a REDEFINES item (X); rename one");
    slot_value = 8;
    eval_ok = true;
    eval_ok_bare = true;
  }

(* An 88 under a table: the only legal reference is the bare
   condition name, which refuses; 88s take no subscript, so this
   shape has no (b) variant. Applies to the two 88-native slots. *)
let shape_cond88 =
  {
    sname = "cond88";
    ws =
      [ "01 G OCCURS 3 TIMES.";
        "05 X PIC 9 VALUE 7.";
        "88 READY VALUE 7.";
        "01 N PIC 9 VALUE 0." ];
    linkage = linkage_unused;
    select = [];
    read = "READY";
    sub = "X(2)";
    write = "READY";
    exp_read = R62 ("X", "G", 3);
    exp_write = R62 ("X", "G", 3);
    slot_value = 7;
    eval_ok = true;
    eval_ok_bare = true;
  }

(* Reviewer group-REDEFINES probe (R4 finding 1): the 05 X subordinate
   of the REC REDEFINES group shadows the table field G.X. The read
   binds the scalar extraction over BASE-N, so both positions compile
   and see 8 — exactly like the own-clause redefines shape. *)
let shape_redefines_group =
  {
    sname = "redefines-group";
    ws =
      [ "01 BASE-N PIC 9 VALUE 8.";
        "01 REC REDEFINES BASE-N.";
        "05 X PIC 9.";
        "01 G OCCURS 3 TIMES.";
        "05 X PIC 9 VALUE 7.";
        "01 N PIC 9 VALUE 0." ];
    linkage = linkage_unused;
    select = [];
    read = "X";
    sub = "X(2)";
    write = "X";
    exp_read = RShape ("CBL-77", "X is also declared as a group-REDEFINES item (X OF REC); rename one");
    exp_write = RShape ("CBL-77", "X is also declared as a group-REDEFINES item (X OF REC); rename one");
    slot_value = 8;
    eval_ok = true;
    eval_ok_bare = true;
  }

(* Qualifier-dropping reads with the table declared LAST (R4 finding 2,
   reverse order): the production flattens `X OF G` to the bare name,
   which resolves to the table subordinate H.X — but X is declared
   twice, so the single-binding rule (user decision 2026-10-27)
   exempts it: CBL-62 never fires, exactly as base. Only for
   qualifier-dropping templates (real qualified reads resolve by the
   qualifier, not the bare name). Compile-only: scrutinee templates
   fault on the integer field. *)
let shape_qdrop_rev =
  {
    sname = "qdrop-rev";
    ws =
      [ "01 G.";
        "05 X PIC 9 VALUE 8.";
        "01 H OCCURS 3 TIMES.";
        "05 X PIC 9 VALUE 7.";
        "01 N PIC 9 VALUE 0." ];
    linkage = linkage_unused;
    select = [];
    read = "X OF G";
    sub = "X OF G(2)";
    write = "X OF G";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = true;
    eval_ok_bare = false;
  }

(* Exploded LINKAGE OCCURS root read bare (R4 finding 4): INPUT-DATA
   lifts to its own record, so the bare reference reads the whole
   3-list — an element position refuses, naming the root itself. No
   loadable datum: compile-only everywhere (like the linkage shapes).
   DISPLAY stays legal (whole-list trace); see [exp_of]. *)
let shape_lkroot_bare =
  {
    sname = "lkroot-bare";
    ws = [ "01 N PIC 9." ];
    linkage = linkage_exploded_root;
    select = [];
    read = "INPUT-DATA";
    sub = "INPUT-DATA(2)";
    write = "INPUT-DATA";
    exp_read = R62 ("INPUT-DATA", "INPUT-DATA", 3);
    exp_write = R57;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

(* LINKAGE OCCURS DYNAMIC (R4 finding 5): the script-context field
   holds a variable-length Data list — an element read refuses with
   the DYNAMIC message. Writes are CBL-57 (LINKAGE). The item is
   spelled DY so the matching template's WS D companion (comp_d) does
   not trip CBL-61, and PIC 9 so the arithmetic templates'
   numeric-operand rule lets the CBL-62 check run. *)
let linkage_dynamic =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 DY PIC 9 OCCURS DYNAMIC." ]

let shape_dynlink =
  {
    sname = "dynlink";
    ws = [ "01 N PIC 9." ];
    linkage = linkage_dynamic;
    select = [];
    read = "DY";
    sub = "DY(2)";
    write = "DY";
    exp_read = R62D ("DY", "DY");
    exp_write = R57;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

(* WORKING-STORAGE OCCURS DYNAMIC (R4 finding 5): the declaration is a
   variable-length table — CBL-62 fires at element positions
   (including the STRING target, ahead of CBL-63). PIC 9 so the
   arithmetic templates' numeric-operand rule lets the CBL-62 check
   run (an alphanumeric item is refused by the template rule first).
   DISPLAY traces the bound value (legal); see [exp_of]. *)
let shape_dynws =
  {
    sname = "dynws";
    ws = [ "01 X PIC 9 OCCURS DYNAMIC."; "01 N PIC 9 VALUE 0." ];
    linkage = linkage_unused;
    select = [];
    read = "X";
    sub = "X(2)";
    write = "X";
    exp_read = R62D ("X", "X");
    exp_write = R62D ("X", "X");
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

(* R5 SELECT-shadowed tables: one shape per SELECT form. The SELECT
   clause binds SLX to a scalar inside the WORKING-STORAGE TLets, so
   the same-named WS table declaration is shadowed: every element
   position compiles (no CBL-62) and writes bind the scalar, on every
   template where the slot reaches the seam. PIC 9 so the arithmetic
   templates' numeric-operand rule lets the seam run (as for [dynws]).
   The lane-31 STRING/UNSTRING shape rules still judge the declared
   OCCURS table (see [select_write_exp]). Compile-only (eval_ok
   false): the SELECT value, not the WS VALUE, flows at run time;
   ACCEPT behavior for shadows is pinned by the fixed cases below. *)
let sel_ws =
  [
    "01 SLX PIC 9 OCCURS 3 TIMES VALUE 7.";
    "01 N PIC 9 VALUE 0.";
  ]

let shape_sel_keyhash =
  {
    sname = "sel-keyhash";
    ws = sel_ws;
    linkage = linkage_unused;
    select =
      [
        "ON-CHAIN-IO SECTION.";
        "REFERENCE-SCRIPT-CONTROL.";
        "SELECT SLX ASSIGN TO KEY-HASH \"" ^ String.make 56 '4' ^ "\".";
      ];
    read = "SLX";
    sub = "SLX(2)";
    write = "SLX";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

let shape_sel_scripthash =
  {
    sname = "sel-scripthash";
    ws = sel_ws;
    linkage = linkage_unused;
    select =
      [
        "ON-CHAIN-IO SECTION.";
        "REFERENCE-SCRIPT-CONTROL.";
        "SELECT SLX ASSIGN TO SCRIPT-HASH \""
        ^ String.make 56 '0'
        ^ "\".";
      ];
    read = "SLX";
    sub = "SLX(2)";
    write = "SLX";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

let shape_sel_assetname =
  {
    sname = "sel-assetname";
    ws = sel_ws;
    linkage = linkage_unused;
    select =
      [
        "ON-CHAIN-IO SECTION.";
        "REFERENCE-SCRIPT-CONTROL.";
        "SELECT SLX ASSIGN TO ASSET-NAME \"" ^ String.make 28 'P' ^ "\".";
      ];
    read = "SLX";
    sub = "SLX(2)";
    write = "SLX";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

let shape_sel_policyid =
  {
    sname = "sel-policyid";
    ws = sel_ws;
    linkage = linkage_unused;
    select =
      [
        "ON-CHAIN-IO SECTION.";
        "REFERENCE-SCRIPT-CONTROL.";
        "SELECT SLX ASSIGN TO POLICY-ID \"" ^ String.make 56 'a' ^ "\".";
      ];
    read = "SLX";
    sub = "SLX(2)";
    write = "SLX";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

let shape_sel_datumhash =
  {
    sname = "sel-datumhash";
    ws = sel_ws;
    linkage = linkage_unused;
    select =
      [
        "ON-CHAIN-IO SECTION.";
        "REFERENCE-SCRIPT-CONTROL.";
        "SELECT SLX ASSIGN TO DATUM-HASH \"" ^ String.make 56 'a' ^ "\".";
      ];
    read = "SLX";
    sub = "SLX(2)";
    write = "SLX";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

let shape_sel_data =
  {
    sname = "sel-data";
    ws = sel_ws;
    linkage = linkage_unused;
    select =
      [
        "ON-CHAIN-IO SECTION.";
        "REFERENCE-SCRIPT-CONTROL.";
        "SELECT SLX ASSIGN TO DATUM \"payload\".";
      ];
    read = "SLX";
    sub = "SLX(2)";
    write = "SLX";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

let shape_sel_utxo =
  {
    sname = "sel-utxo";
    ws = sel_ws;
    linkage = linkage_unused;
    select =
      [
        "ON-CHAIN-IO SECTION.";
        "REFERENCE-INPUT-CONTROL.";
        "SELECT SLX ASSIGN TO UTXO-REFERENCE \""
        ^ String.make 64 '0'
        ^ "#2\".";
      ];
    read = "SLX";
    sub = "SLX(2)";
    write = "SLX";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

let shape_sel_refinput =
  {
    sname = "sel-refinput";
    ws = sel_ws;
    linkage = linkage_unused;
    select =
      [
        "ON-CHAIN-IO SECTION.";
        "REFERENCE-INPUT-CONTROL.";
        "SELECT SLX ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH \""
        ^ String.make 56 '0'
        ^ "\".";
      ];
    read = "SLX";
    sub = "SLX(2)";
    write = "SLX";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

(* R5 full-width REDEFINES of a table: the alias reads the base list
   (the term IS the base term), so element positions refuse CBL-62
   naming the base OCCURS item; whole positions (DISPLAY, whole-list
   FUNCTION params) pass — pinned by the fixed whole cases below.
   Compile-only here (eval_ok false); the subscripted read and the
   element refusal are pinned by fixed cases too. *)
let shape_redefines_table =
  {
    sname = "redefines-table";
    ws =
      [
        "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
        "01 X REDEFINES A PIC 9.";
        "01 N PIC 9 VALUE 0.";
      ];
    linkage = linkage_unused;
    select = [];
    read = "X";
    sub = "X(2)";
    write = "X";
    exp_read = R62 ("X", "A", 3);
    exp_write = R62 ("X", "A", 3);
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

(* R5 full-width REDEFINES of a full-width REDEFINES of a table: the
   recursion carries the base table's kind through both aliases, so
   element positions refuse CBL-62 naming the base OCCURS item. *)
let shape_redefines_chaintable =
  {
    sname = "redefines-chaintable";
    ws =
      [
        "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
        "01 X REDEFINES A PIC 9.";
        "01 Y REDEFINES X PIC 9.";
        "01 N PIC 9 VALUE 0.";
      ];
    linkage = linkage_unused;
    select = [];
    read = "Y";
    sub = "Y(2)";
    write = "Y";
    exp_read = R62 ("Y", "A", 3);
    exp_write = R62 ("Y", "A", 3);
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

(* R5 partial-width REDEFINES of a table element group: the window
   narrows the value, so the alias is a scalar extraction and element
   positions compile, as base does. Compile-only: the extraction over
   the group subordinate faults at run time on both compilers
   (parity pinned by the fixed case below). *)
let shape_redefines_partial =
  {
    sname = "redefines-partial";
    ws =
      [
        "01 G OCCURS 3 TIMES.";
        "05 F PIC 9(4) VALUE 7.";
        "01 R REDEFINES F PIC 9(2).";
        "01 N PIC 9(4) VALUE 0.";
      ];
    linkage = linkage_unused;
    select = [];
    read = "R";
    sub = "R(2)";
    write = "R";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

(* R5 REDEFINES of a REDEFINES (scalar chain): each window covers the
   whole of its base, so the read is the base value and element
   positions compile, as base does. Compile-only here; the
   narrowing-chain parity is pinned by the fixed case below. *)
let shape_redefines_chain =
  {
    sname = "redefines-chain";
    ws =
      [
        "01 A PIC 9(3) VALUE 123.";
        "01 X REDEFINES A PIC 9(3).";
        "01 Y REDEFINES X PIC 9(3).";
        "01 N PIC 9 VALUE 0.";
      ];
    linkage = linkage_unused;
    select = [];
    read = "Y";
    sub = "Y(2)";
    write = "Y";
    exp_read = Compiles;
    exp_write = Compiles;
    slot_value = 7;
    eval_ok = false;
    eval_ok_bare = false;
  }

(* ---------- templates ---------- *)

type kind = R | W

(* SubOperand: the slot is an [operand], so a subscript spelling
   parses. SubNone: the slot is a bare IDENTIFIER production — no
   subscript spelling parses (base fails identically). SubNA: 88
   condition names take no subscript at all. *)
type sub_kind = SubOperand | SubNone | SubNA

type template = {
  tid : string;
  stmt : string;
  prod : string;
  kind : kind;
  comps : string list;
  shapes : shape list;
  mk : slot:string -> valu:int -> string list;
  mk_sub : (slot:string -> valu:int -> string list) option;
  accept : bool;
  sub_kind : sub_kind;
}

(* R5 shapes shared by the operand templates: the SELECT shadows
   and the REDEFINES alias/table shapes. Appended at the end so
   [List.hd]-based compare tests keep their historic first shape. *)
let r5_r_shapes =
  [
    shape_sel_keyhash;
    shape_sel_scripthash;
    shape_sel_assetname;
    shape_sel_policyid;
    shape_sel_datumhash;
    shape_sel_data;
    shape_sel_utxo;
    shape_sel_refinput;
    shape_redefines_table;
    shape_redefines_chaintable;
    shape_redefines_partial;
    shape_redefines_chain;
  ]

let is_select_sname sname =
  String.length sname >= 4 && String.sub sname 0 4 = "sel-"

let default_r_shapes =
  [
    shape_flat;
    shape_group;
    shape_qual;
    shape_linkage;
    shape_lkroot;
    shape_ambiguous;
    shape_redefines;
    shape_redefines_group;
    shape_lkroot_bare;
    shape_dynlink;
    shape_dynws;
  ]
  @ r5_r_shapes

(* Bare-IDENTIFIER productions admit no qualified spelling
   (csv items, ASSERT/VALIDATE bare ids, SET/COMPUTE/STRING/UNSTRING/
   INSPECT/CALL/SEARCH/MATCHING-subject slots): the qualifier is a
   syntax error on both compilers. Those templates use every shape
   except qual; operand-position templates additionally cover qual.
   VALIDATE SIGNATURE/TIME-RANGE and EVALUATE MATCHING drop their
   qualifiers before reading and classify the bare name the read
   binds (the kind the term call returns, via [binding_kind_of]),
   in both declaration orders: val-sig, val-time-after,
   val-time-before and matching use [dropping_r_shapes] instead. *)
(* UTXO-REFERENCE SELECT values only support equality comparisons in
   procedure conditions (a pre-existing validation: CURRENT-SPENDING-
   UTXO and UTXO-REFERENCE operands reject THRU ranges and UNTIL
   magnitude comparisons). The THRU-range and UNTIL templates therefore
   skip the sel-utxo shape; every other SELECT form applies there. *)
let r_shapes_no_utxo =
  List.filter (fun sh -> sh.sname <> "sel-utxo") default_r_shapes

let r_shapes_noqual =
  [
    shape_flat;
    shape_group;
    shape_linkage;
    shape_lkroot;
    shape_ambiguous;
    shape_redefines;
    shape_redefines_group;
    shape_lkroot_bare;
    shape_dynlink;
    shape_dynws;
  ]
  @ r5_r_shapes

(* Qualifier-dropping templates keep the table-first qual shape (the
   bare read resolves to the scalar, so it compiles — see [exp_of])
   and add the table-last order, which refuses. *)
let dropping_r_shapes = default_r_shapes @ [ shape_qdrop_rev ]

(* Qualified writes are a pre-existing "Qualified field assignment
   ... not yet implemented" Unsupported on base and new alike (pinned
   below), so W templates skip the qual shape. *)
let default_w_shapes =
  [
    shape_flat;
    shape_group;
    shape_linkage;
    shape_lkroot;
    shape_ambiguous;
    shape_redefines;
    shape_redefines_group;
    shape_lkroot_bare;
    shape_dynlink;
    shape_dynws;
  ]
  @ r5_r_shapes

(* Arithmetic templates (ADD/SUBTRACT/COMPUTE, plain and scoped)
   reject a GROUP operand with their own shape rule (TYPE002: operand
   is a group item, expected numeric) before CBL-62 runs, so the
   exploded root — a group — never reaches the CBL-62 check there.
   Those templates use these lists without [shape_lkroot_bare]; the
   CBL-62 story for groups at arithmetic positions is pinned by
   [test_r4_root_positions] through FUNCTION ADD-INTEGER, whose
   arguments have no group pre-check. *)
let arith_r_shapes =
  List.filter (fun sh -> sh.sname <> "lkroot-bare") default_r_shapes

let arith_w_shapes =
  List.filter (fun sh -> sh.sname <> "lkroot-bare") default_w_shapes

(* ---------- read-slot templates ---------- *)

let r_templates =
  [
    {
      tid = "if-cond";
      stmt = "IF";
      prod = "condition_term CondCompare";
      kind = R;
      comps = [];
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf "IF %s IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
              slot valu;
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "contains-item";
      stmt = "IF";
      prod = "condition_term CondContainsOp";
      kind = R;
      comps = [];
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "IF LST CONTAINS %s ACCEPT ELSE REJECT END-IF." slot ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "in-op";
      stmt = "IF";
      prod = "condition_term CondIn";
      kind = R;
      comps = [];
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "IF %s IN LST ACCEPT ELSE REJECT END-IF." slot ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "bare-88";
      stmt = "IF";
      prod = "condition_term CondIdentifier";
      kind = R;
      comps = [];
      shapes = [ shape_cond88 ];
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "IF %s ACCEPT ELSE REJECT END-IF." slot ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNA;
    };
    {
      tid = "eval-when-88";
      stmt = "EVALUATE";
      prod = "value_or_condition Condition";
      kind = R;
      comps = [];
      shapes = [ shape_cond88 ];
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "EVALUATE EV WHEN %s ACCEPT WHEN OTHER REJECT \
                            END-EVALUATE."
              slot;
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNA;
    };
    {
      tid = "fn-cond";
      stmt = "IF";
      prod = "condition FUNCTION form";
      kind = R;
      comps = [];
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf
              "IF FUNCTION ADD-INTEGER(%s, 1) IS EQUAL TO %d ACCEPT ELSE \
               REJECT END-IF."
              slot (valu + 1);
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "eval-subject";
      stmt = "EVALUATE";
      prod = "evaluate_expr";
      kind = R;
      comps = [];
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf "EVALUATE %s WHEN %d ACCEPT WHEN OTHER REJECT \
                            END-EVALUATE."
              slot valu;
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "eval-when";
      stmt = "EVALUATE";
      prod = "value_or_condition ValueCond";
      kind = R;
      comps = [];
      shapes = [ shape_qual ];
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "EVALUATE EV WHEN %s ACCEPT WHEN OTHER REJECT \
                            END-EVALUATE."
              slot;
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "eval-thru-low";
      stmt = "EVALUATE";
      prod = "value_or_condition RangeCond low";
      kind = R;
      comps = [];
      shapes = r_shapes_no_utxo;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "EVALUATE EV WHEN %s THRU 9 ACCEPT WHEN OTHER \
                            REJECT END-EVALUATE."
              slot;
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "eval-thru-high";
      stmt = "EVALUATE";
      prod = "value_or_condition RangeCond high";
      kind = R;
      comps = [];
      shapes = r_shapes_no_utxo;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "EVALUATE EV WHEN 1 THRU %s ACCEPT WHEN OTHER \
                            REJECT END-EVALUATE."
              slot;
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "matching";
      stmt = "EVALUATE-MATCHING";
      prod = "EvaluateMatchingStmt scrutinee";
      kind = R;
      comps = comp_d;
      shapes = dropping_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf
              "EVALUATE MATCHING %s WHEN CONSTR 0 () ACCEPT WHEN OTHER \
               REJECT END-EVALUATE."
              slot;
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "move-src";
      stmt = "MOVE";
      prod = "move_statement source";
      kind = R;
      comps = [];
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf "MOVE %s TO N." slot;
            Printf.sprintf "IF N IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
              valu;
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "add-src";
      stmt = "ADD";
      prod = "add_statement source";
      kind = R;
      comps = [];
      shapes = arith_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf "ADD %s TO N." slot;
            Printf.sprintf "IF N IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
              valu;
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "sub-src";
      stmt = "SUBTRACT";
      prod = "subtract_statement source";
      kind = R;
      comps = [];
      shapes = arith_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            "MOVE 14 TO N.";
            Printf.sprintf "SUBTRACT %s FROM N." slot;
            Printf.sprintf "IF N IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
              (14 - valu);
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "compute-expr";
      stmt = "COMPUTE";
      prod = "compute_statement expr";
      kind = R;
      comps = [];
      shapes = arith_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf "COMPUTE N = %s + 1." slot;
            Printf.sprintf "IF N IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
              (valu + 1);
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "fn-arg";
      stmt = "FUNCTION";
      prod = "operand OpFunctionCall args";
      kind = R;
      comps = [];
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf "COMPUTE N = FUNCTION ADD-INTEGER(%s, 1)." slot;
            Printf.sprintf "IF N IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
              (valu + 1);
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "inspect-needle";
      stmt = "INSPECT";
      prod = "inspect_for";
      kind = R;
      comps = comp_wss @ comp_wsc;
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "INSPECT WS-S TALLYING WS-C FOR ALL %s." slot ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "inspect-search";
      stmt = "INSPECT-REPLACING";
      prod = "InspectReplacingStmt search";
      kind = R;
      comps = comp_wst;
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "INSPECT WS-T REPLACING ALL %s BY \"A\"." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "inspect-by";
      stmt = "INSPECT-REPLACING";
      prod = "InspectReplacingStmt replacement";
      kind = R;
      comps = comp_wst;
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "INSPECT WS-T REPLACING ALL \"A\" BY %s." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };
  ]

let r_templates2 =
  [
    {
      tid = "val-sig";
      stmt = "VALIDATE";
      prod = "ValidateStmt ValidateSignature";
      kind = R;
      comps = [];
      shapes = dropping_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "VALIDATE SIGNATURE OF %s." slot; "ACCEPT." ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "val-time-after";
      stmt = "VALIDATE";
      prod = "ValidateStmt ValidateTimeAfter";
      kind = R;
      comps = [];
      shapes = dropping_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "VALIDATE TIME-RANGE IS AFTER %s." slot; "ACCEPT." ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "val-time-before";
      stmt = "VALIDATE";
      prod = "ValidateStmt ValidateTimeBefore";
      kind = R;
      comps = [];
      shapes = dropping_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "VALIDATE TIME-RANGE IS BEFORE %s." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "val-range-end";
      stmt = "VALIDATE";
      prod = "ValidateStmt ValidateRangeEndAfter";
      kind = R;
      comps = [];
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "VALIDATE VALIDITY-RANGE END IS AFTER %s." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "val-signers";
      stmt = "VALIDATE";
      prod = "ValidateSignatureThreshold signers";
      kind = R;
      comps = comp_s1s2;
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "VALIDATE SIGNATURES OF %s, S2 AT LEAST 1." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "val-threshold";
      stmt = "VALIDATE";
      prod = "ValidateSignatureThreshold threshold";
      kind = R;
      comps = comp_s1s2;
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "VALIDATE SIGNATURES OF S1, S2 AT LEAST %s." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "val-flags";
      stmt = "VALIDATE";
      prod = "ValidateSignatureThreshold flags";
      kind = R;
      comps = comp_s1s2 @ comp_c2;
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf
              "VALIDATE SIGNATURES OF S1, S2 WHERE %s, C2 AT LEAST 1." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "assert-minted";
      stmt = "ASSERT";
      prod = "assert_clause AssertMintedValue";
      kind = R;
      comps = [];
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "ASSERT MINTED-VALUE IS %s." slot; "ACCEPT." ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "assert-hasvalue";
      stmt = "ASSERT";
      prod = "assert_clause AssertOutputHasValue";
      kind = R;
      comps = [];
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "ASSERT OUTPUT 0 HAS-VALUE %s." slot; "ACCEPT." ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "assert-hasdatum";
      stmt = "ASSERT";
      prod = "assert_clause AssertOutputHasDatum";
      kind = R;
      comps = [];
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "ASSERT OUTPUT 0 HAS-DATUM %s." slot; "ACCEPT." ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "assert-matches";
      stmt = "ASSERT";
      prod = "assert_clause AssertOutputMatches";
      kind = R;
      comps = [];
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "ASSERT OUTPUT 0 MATCHES %s." slot; "ACCEPT." ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "assert-atscripthash";
      stmt = "ASSERT";
      prod = "assert_clause AssertOutputAtScriptHash";
      kind = R;
      comps = [];
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "ASSERT OUTPUT 0 AT SCRIPT-HASH %s." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "assert-txinput";
      stmt = "ASSERT";
      prod = "assert_clause AssertTxInputAtScriptHash";
      kind = R;
      comps = [];
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "ASSERT TX-INPUT AT SCRIPT-HASH %s." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "assert-cont-hash";
      stmt = "ASSERT";
      prod = "assert_clause AssertContinuingOutput hash";
      kind = R;
      comps = [];
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf
              "ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH %s COUNT 1." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "assert-cont-count";
      stmt = "ASSERT";
      prod = "continuing_assert_clause ContinuingCount";
      kind = R;
      comps = comp_h2;
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf
              "ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH H2 COUNT %s." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };

    {
      tid = "goback";
      stmt = "GOBACK";
      prod = "goback_statement value";
      kind = R;
      comps = [];
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "GOBACK RETURNING %s." slot ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "display";
      stmt = "DISPLAY";
      prod = "display_statement";
      kind = R;
      comps = [];
      (* DISPLAY of the OCCURS item itself (flat leaf, LINKAGE table)
         traces the whole list (covered by the whole cases); DISPLAY
         of a subordinate reads one element. cond88 is out: DISPLAY
         READY is a pre-existing BE-CPS-WF failure on both compilers
         (nodiv pin). The exploded root, the dynamic list and the
         dynamic scalar trace whole values too (legal, compile-only). *)
      shapes =
        [
          shape_group;
          shape_qual;
          shape_lkroot;
          shape_ambiguous;
          shape_redefines;
          shape_lkroot_bare;
          shape_dynlink;
          shape_dynws;
          shape_sel_keyhash;
          shape_sel_scripthash;
          shape_sel_assetname;
          shape_sel_policyid;
          shape_sel_datumhash;
          shape_sel_data;
          shape_sel_utxo;
          shape_sel_refinput;
          shape_redefines_partial;
          shape_redefines_chain;
        ];
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "DISPLAY %s." slot; "ACCEPT." ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "string-src";
      stmt = "STRING";
      prod = "string_source op";
      kind = R;
      comps = comp_wst;
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "STRING %s DELIMITED BY SIZE INTO WS-T END-STRING."
              slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };

    {
      tid = "unstring-src";
      stmt = "UNSTRING";
      prod = "unstring_statement source";
      kind = R;
      comps = comp_wst;
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "UNSTRING %s DELIMITED BY \",\" INTO WS-T \
                            END-UNSTRING."
              slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "unstring-delim";
      stmt = "UNSTRING";
      prod = "unstring_statement delimiters";
      kind = R;
      comps = comp_wss @ comp_wst;
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "UNSTRING WS-S DELIMITED BY %s INTO WS-T \
                            END-UNSTRING."
              slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "string-delim";
      stmt = "STRING";
      prod = "string_source delimiter";
      kind = R;
      comps = comp_wst;
      (* No qual shape: the qualifier's value feeds lane-31 byte
         semantics, which base ignores, so base/new pluc parity cannot
         hold there. Every table shape's delimiter is numeric and
         faults at run time on the new lowering, so those cells pin
         compiles + REJECTs through string_value_rejects (accept=false
         keeps the ACCEPT asserts off); the base-ACCEPTs contrast is
         pinned in fixed_suite. Bytes delimiters in
         reg_CBL63_string_unstring. *)
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "STRING \"A\" DELIMITED BY %s INTO WS-T END-STRING."
              slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "call-using";
      stmt = "CALL-USING";
      prod = "call_using_clause";
      kind = R;
      comps = comp_b;
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            (* This column is numeric. Check the byte value before it
               becomes the input of the byte-only hash builtin. *)
            Printf.sprintf "CALL \"integer-to-bytestring\" USING 1 1 %s RETURNING B." slot;
            "CALL \"sha256\" USING B RETURNING B.";
            "IF FUNCTION LENGTH-BYTESTRING(B) = 32 ACCEPT ELSE REJECT END-IF.";
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "call-target";
      stmt = "CALL";
      prod = "call_target";
      kind = R;
      comps = comp_b;
      shapes = r_shapes_noqual;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "CALL %s USING \"AB\" RETURNING B." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "perform-from";
      stmt = "PERFORM-VARYING";
      prod = "PerformVarying from";
      kind = R;
      comps = comp_i;
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf
              "PERFORM VARYING I FROM %s BY 1 UNTIL I IS GREATER THAN %d"
              slot (valu + 1);
            "MOVE 7 TO N";
            "END-PERFORM.";
            "IF N IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "perform-by";
      stmt = "PERFORM-VARYING";
      prod = "PerformVarying by";
      kind = R;
      comps = comp_i;
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf
              "PERFORM VARYING I FROM 1 BY %s UNTIL I IS GREATER THAN 20"
              slot;
            "MOVE 7 TO N";
            "END-PERFORM.";
            "IF N IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "perform-until";
      stmt = "PERFORM-UNTIL";
      prod = "PerformUntil until";
      kind = R;
      comps = [];
      shapes = r_shapes_no_utxo;
      mk =
        (fun ~slot ~valu ->
          [
            "MOVE 0 TO N.";
            Printf.sprintf "PERFORM UNTIL N IS GREATER THAN %s" slot;
            "ADD 1 TO N";
            "END-PERFORM.";
            Printf.sprintf "IF N IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
              (valu + 1);
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "search-when";
      stmt = "SEARCH";
      prod = "search_when condition";
      kind = R;
      comps = [];
      shapes = default_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf "SEARCH ST WHEN %s IS EQUAL TO %d MOVE 1 TO N \
                            END-SEARCH."
              slot valu;
            "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF.";
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "scoped-add";
      stmt = "ADD-SCOPED";
      prod = "add_statement handlers";
      kind = R;
      comps = [];
      shapes = arith_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf "ADD %s TO N ON SIZE ERROR REJECT END-ADD." slot;
            Printf.sprintf "IF N IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
              valu;
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "scoped-sub";
      stmt = "SUBTRACT-SCOPED";
      prod = "subtract_statement handlers";
      kind = R;
      comps = [];
      shapes = arith_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            "MOVE 14 TO N.";
            Printf.sprintf "SUBTRACT %s FROM N ON SIZE ERROR REJECT \
                            END-SUBTRACT."
              slot;
            Printf.sprintf "IF N IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
              (14 - valu);
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "scoped-compute";
      stmt = "COMPUTE-SCOPED";
      prod = "compute_statement handlers";
      kind = R;
      comps = [];
      shapes = arith_r_shapes;
      mk =
        (fun ~slot ~valu ->
          [
            Printf.sprintf "COMPUTE N = %s ON SIZE ERROR REJECT END-COMPUTE."
              slot;
            Printf.sprintf "IF N IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
              valu;
          ]);
      mk_sub = None;
      accept = true;
      sub_kind = SubOperand;
    };
  ]

let all_r_templates = r_templates @ r_templates2

(* ---------- write-slot templates ---------- *)

let w_templates =
  [
    {
      tid = "move-dest";
      stmt = "MOVE";
      prod = "move_statement dest";
      kind = W;
      comps = [];
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ -> [ Printf.sprintf "MOVE 7 TO %s." slot; "ACCEPT." ]);
      mk_sub =
        Some
          (fun ~slot ~valu:_ ->
            [
              Printf.sprintf "MOVE 7 TO %s." slot;
              Printf.sprintf "IF %s IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF."
                slot;
            ]);
      accept = true;
      sub_kind = SubOperand;
    };
    {
      tid = "add-dest";
      stmt = "ADD";
      prod = "add_statement dest";
      kind = W;
      comps = [];
      shapes = arith_w_shapes;
      mk =
        (fun ~slot ~valu:_ -> [ Printf.sprintf "ADD 1 TO %s." slot; "ACCEPT." ]);
      mk_sub =
        Some
          (fun ~slot ~valu:_ ->
            [
              Printf.sprintf "ADD 1 TO %s." slot;
              Printf.sprintf "IF %s IS EQUAL TO 8 ACCEPT ELSE REJECT END-IF."
                slot;
            ]);
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "sub-dest";
      stmt = "SUBTRACT";
      prod = "subtract_statement dest";
      kind = W;
      comps = [];
      shapes = arith_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "SUBTRACT 1 FROM %s." slot; "ACCEPT." ]);
      mk_sub =
        Some
          (fun ~slot ~valu ->
            [
              Printf.sprintf "MOVE %d TO N." (valu + 1);
              Printf.sprintf "MOVE N TO %s." slot;
              Printf.sprintf "SUBTRACT 1 FROM %s." slot;
              Printf.sprintf "IF %s IS EQUAL TO %d ACCEPT ELSE REJECT END-IF."
                slot valu;
            ]);
      accept = false;
      sub_kind = SubOperand;
    };
    {
      tid = "compute-dest";
      stmt = "COMPUTE";
      prod = "compute_statement dest";
      kind = W;
      comps = [];
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [ "MOVE 0 TO N."; Printf.sprintf "COMPUTE %s = 7." slot; "ACCEPT." ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "compute-extra";
      stmt = "COMPUTE";
      prod = "compute_statement extra_dests";
      kind = W;
      comps = [];
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "COMPUTE N %s = 1." slot; "ACCEPT." ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "string-target";
      stmt = "STRING";
      prod = "string_statement target";
      kind = W;
      comps = [];
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "STRING \"A\" DELIMITED BY SIZE INTO %s END-STRING."
              slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "string-pointer";
      stmt = "STRING";
      prod = "string_pointer_clause";
      kind = W;
      comps = comp_b;
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf
              "STRING \"A\" DELIMITED BY SIZE INTO B WITH POINTER %s \
               END-STRING."
              slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "unstring-target";
      stmt = "UNSTRING";
      prod = "unstring_statement targets";
      kind = W;
      comps = comp_wss;
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "UNSTRING WS-S DELIMITED BY \",\" INTO %s \
                            END-UNSTRING."
              slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "unstring-tally";
      stmt = "UNSTRING";
      prod = "unstring_option tallying";
      kind = W;
      comps = comp_wss @ comp_wst;
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "UNSTRING WS-S DELIMITED BY \",\" INTO WS-T \
                            TALLYING %s END-UNSTRING."
              slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "unstring-pointer";
      stmt = "UNSTRING";
      prod = "unstring_option pointer";
      kind = W;
      comps = comp_wss @ comp_wst;
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "UNSTRING WS-S DELIMITED BY \",\" INTO WS-T \
                            WITH POINTER %s END-UNSTRING."
              slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "call-returning";
      stmt = "CALL";
      prod = "call_returning_clause";
      kind = W;
      comps = [];
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "CALL \"sha256\" USING \"AB\" RETURNING %s." slot;
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "inspect-tally";
      stmt = "INSPECT";
      prod = "InspectStmt tallying";
      kind = W;
      comps = comp_wss @ comp_wsn;
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [ Printf.sprintf "INSPECT WS-S TALLYING %s FOR ALL WS-N." slot ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "set-index";
      stmt = "SET";
      prod = "set_statement SetIndex";
      kind = W;
      comps = [];
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf "SET %s TO 9." slot;
            Printf.sprintf "IF %s IS EQUAL TO 9 ACCEPT ELSE REJECT END-IF."
              slot;
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "perform-counter";
      stmt = "PERFORM-VARYING";
      prod = "PerformVarying varying";
      kind = W;
      comps = comp_i;
      shapes = default_w_shapes;
      mk =
        (fun ~slot ~valu:_ ->
          [
            Printf.sprintf
              "PERFORM VARYING %s FROM 1 BY 1 UNTIL I IS GREATER THAN 3" slot;
            "MOVE 1 TO I";
            "END-PERFORM.";
            "ACCEPT.";
          ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNone;
    };
    {
      tid = "set-88";
      stmt = "SET";
      prod = "set_statement SetCondition";
      kind = W;
      comps = [];
      shapes = [ shape_cond88 ];
      mk =
        (fun ~slot ~valu:_ -> [ Printf.sprintf "SET %s TO TRUE." slot; "ACCEPT." ]);
      mk_sub = None;
      accept = false;
      sub_kind = SubNA;
    };
  ]


(* List-membership templates compare against a fixed 7-list; on the
   value-8 redefines shape the list must hold 8s instead. *)
let valu_comps tid valu =
  match tid with
  | "contains-item" | "in-op" ->
      [ Printf.sprintf "01 LST PIC 9 OCCURS 3 TIMES VALUE %d." valu ]
  | "search-when" ->
      [
        "01 ST OCCURS 3 TIMES.";
        Printf.sprintf "05 SX PIC 9 VALUE %d." valu;
      ]
  | "eval-when" | "eval-thru-low" | "eval-thru-high" | "eval-when-88" ->
      [ Printf.sprintf "01 EV PIC 9 VALUE %d." valu ]
  | _ -> []

(* ---------- cell generators ---------- *)

let ws_of t sh = sh.ws @ t.comps @ valu_comps t.tid sh.slot_value

let slot_of t sh =
  match t.kind with R -> sh.read | W -> sh.write

(* STRING/UNSTRING write slots on the redefines shape resolve the
   scalar REDEFINES alias (REDEFINES precedence): CBL-57 and CBL-62 do
   not fire, so the lane-31 shape rules judge the alias. Every other W
   template keeps the shape's own exp_write (unaffected positions). *)
let string_write_redefines tid =
  match tid with
  | "string-target" ->
      Some
        (RShape
           ( "CBL-63",
             "STRING INTO target X must be an elementary alphanumeric \
              (PIC X) item: it is a REDEFINES alias." ))
  | "string-pointer" ->
      Some
        (RShape
           ( "CBL-64",
             "STRING pointer X must be an integer item large enough to \
              hold 33 (target size 32 + 1): it is a REDEFINES alias." ))
  | "unstring-target" ->
      Some
        (RShape
           ( "CBL-63",
             "UNSTRING receiver X must be an elementary alphanumeric \
              (PIC X) item: it is a REDEFINES alias." ))
  | "unstring-pointer" ->
      Some
        (RShape
           ( "CBL-64",
             "UNSTRING pointer X must be an integer item large enough \
              to hold 7 (source size 6 + 1): it is a REDEFINES alias." ))
  | "unstring-tally" ->
      Some
        (RShape
           ( "CBL-65",
             "UNSTRING TALLYING IN counter X must be an integer item: \
              it is a REDEFINES alias." ))
  | _ -> None

(* Group-REDEFINES subordinates resolve through the lane-31 shape rule
   to the redefined base (PIC 9), not to the alias message: the
   pointer/counter positions compile (the scalar extraction is a
   usable integer), the alphanumeric targets refuse naming the PIC 9
   base. *)
let string_write_redefines_group tid =
  match tid with
  | "string-target" ->
      Some
        (RShape
           ( "CBL-63",
             "STRING INTO target X must be an elementary alphanumeric \
              (PIC X) item: it is declared as PIC 9." ))
  | "string-pointer" ->
      Some
        (RShape
           ( "CBL-64",
             "STRING pointer X (PIC 9) holds at most 9 but must hold 33 \
              (target size 32 + 1): use PIC 9(2) or larger." ))
  | "unstring-target" ->
      Some
        (RShape
           ( "CBL-63",
             "UNSTRING receiver X must be an elementary alphanumeric \
              (PIC X) item: it is declared as PIC 9." ))
  | _ -> None

(* Qualifier-dropping template ids (the productions read the bare
   name). *)
let is_dropping_tid tid =
  match tid with
  | "matching" | "val-sig" | "val-time-after" | "val-time-before" -> true
  | _ -> false

(* R5: the SELECT-shadowed names resolve to scalars, so the lane-31
   STRING/UNSTRING shape rules judge the declared OCCURS table where
   they apply (the CBL-62 check passes first, as for scalars). *)
let select_write_exp tid =
  match tid with
  | "string-target" ->
      Some
        (RShape
           ( "CBL-63",
             "STRING INTO target SLX must be an elementary alphanumeric \
              (PIC X) item: it is an OCCURS table." ))
  | "string-pointer" ->
      Some
        (RShape
           ( "CBL-64",
             "STRING pointer SLX must be an integer item large enough \
              to hold 33 (target size 32 + 1): it is an OCCURS table." ))
  | "unstring-target" ->
      Some
        (RShape
           ( "CBL-63",
             "UNSTRING receiver SLX must be an elementary alphanumeric \
              (PIC X) item: it is an OCCURS table." ))
  | "unstring-pointer" ->
      Some
        (RShape
           ( "CBL-64",
             "UNSTRING pointer SLX must be an integer item large enough \
              to hold 7 (source size 6 + 1): it is an OCCURS table." ))
  | "unstring-tally" ->
      Some
        (RShape
           ( "CBL-65",
             "UNSTRING TALLYING IN counter SLX must be an integer item: \
              it is an OCCURS table." ))
  | _ -> None

(* R5: the partial/chain REDEFINES aliases read as PIC 9 scalars
   (the CBL-62 check passes), but the lane-31 STRING/UNSTRING shape
   rules resolve through the alias and judge the base: a table
   subordinate or another alias is not a plain item, so all five
   write slots refuse with the alias tail. Every other position
   compiles. *)
let alias_string_write_exp tid slot =
  let tail = "it is a REDEFINES alias." in
  match tid with
  | "string-target" ->
      Some
        (RShape
           ( "CBL-63",
             Printf.sprintf
               "STRING INTO target %s must be an elementary alphanumeric \
                (PIC X) item: %s"
               slot tail ))
  | "string-pointer" ->
      Some
        (RShape
           ( "CBL-64",
             Printf.sprintf
               "STRING pointer %s must be an integer item large enough \
                to hold 33 (target size 32 + 1): %s"
               slot tail ))
  | "unstring-target" ->
      Some
        (RShape
           ( "CBL-63",
             Printf.sprintf
               "UNSTRING receiver %s must be an elementary alphanumeric \
                (PIC X) item: %s"
               slot tail ))
  | "unstring-pointer" ->
      Some
        (RShape
           ( "CBL-64",
             Printf.sprintf
               "UNSTRING pointer %s must be an integer item large enough \
                to hold 7 (source size 6 + 1): %s"
               slot tail ))
  | "unstring-tally" ->
      Some
        (RShape
           ( "CBL-65",
             Printf.sprintf
               "UNSTRING TALLYING IN counter %s must be an integer item: %s"
               slot tail ))
  | _ -> None

(* Lane-31 lowering reads STRING/UNSTRING sources and delimiters as
   byte strings (length/slice primops on the bound operand). A numeric
   scalar read, or an OCCURS-element read (elements stay non-bytes in
   the list), faults at run time where base bound it raw and ACCEPTED.
   These cells pin compiles + REJECTs (the D1-D3 bytes-only semantics;
   scalar bytes and literals are covered by
   reg_CBL63_string_unstring). Applies to (a) scalar reads and (b)
   element reads; unsubscripted tables refuse at compile time instead,
   LINKAGE shapes stay compile-only, and the qual shape keeps
   base/new parity. *)
let string_value_rejects tid sname =
  match tid with
  | "string-src" -> (
      match sname with
      | "redefines" | "redefines-group" ->
          (* Round 9: these now ACCEPT (lane-37 digits on the
             proven-Int scalar/element read, where base faulted) — no
             longer rejects; the ACCEPT is pinned by the callers'
             accept path. *)
          false
      | "ambiguous" | "qual" ->
          (* R11 (controller decision B2): the read binds a whole
             table column (an OCCURS ancestor's subordinate), so the
             kind is List, never Int — no digits apply and the raw
             list read faults exactly as base does (verified: R13,
             MAIN and HEAD all compile clean and fault exit 6). *)
          true
      | "flat" | "group" ->
          (* Round 9: subscripted elements of a proven-Int PIC 9
             table now digit-format (lane-37 digits, base faulted) —
             ACCEPT instead of REJECT. *)
          false
      | _ -> false)
  | "string-delim" -> (
      match sname with
      | "ambiguous" ->
          (* R11 (controller decision B2): the exempt bare binding
             reads a whole column (List, never Int), so no CBL-70
             fires and the raw read faults exactly as base does
             (verified: R13, MAIN and HEAD all compile clean and
             fault exit 6). *)
          true
      | _ -> false)
  | "unstring-src" | "unstring-delim" -> (
      match sname with
      | "flat" | "group" | "ambiguous" | "redefines" | "redefines-group"
      | "qual" ->
          (* R11: the exempt qual binding is the base PIC 9 scalar, so
             byte-position reads fault exactly as base does. *)
          true
      | _ -> false)
  | _ -> false

let check_rejects ~label ~uplc ~arg =
  let status, _ = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected runtime REJECT (nonzero), got ACCEPT"
       label)
    (status <> 0)

(* Manual substring search (no Str dependency). *)
let find_sub hay needle =
  let hn = String.length hay and nn = String.length needle in
  let rec go i =
    if i + nn > hn then None
    else if String.sub hay i nn = needle then Some i
    else go (i + 1)
  in
  go 0

let is_ident_char c =
  ('A' <= c && c <= 'Z')
  || ('a' <= c && c <= 'z')
  || ('0' <= c && c <= '9')
  || c = '-'

(* First body-line occurrence of the slot with a non-identifier char
   on the right and a space, paren or comma on the left (FUNCTION
   arguments follow `(`, csv items follow `,`); returns (line_offset,
   col_0based). *)
(* User decision 2026-10-30b: G1 refuses duplicate-WS shapes at
   the second declaration. The three duplicate shapes open the
   file's WORKING-STORAGE at line 9 with 0-based name column 3, so
   the refusal span is fixed per shape: (1-based line, 0-based
   column). *)
let dup_decl_span = function
  | "ambiguous" -> Some (12, 3)
  | "redefines" -> Some (12, 3)
  | "redefines-group" -> Some (13, 3)
  | _ -> None

let find_slot body_lines slot_text =
  let nn = String.length slot_text in
  let left_ok line idx =
    idx = 0
    ||
    match line.[idx - 1] with
    | ' ' | '(' | ',' -> true
    | _ -> false
  in
  let rec scan line idx =
    match find_sub (String.sub line idx (String.length line - idx)) slot_text with
    | None -> None
    | Some rel -> (
        let abs = idx + rel in
        if left_ok line abs
           && (abs + nn >= String.length line
              || not (is_ident_char line.[abs + nn]))
        then Some (7 + abs)
        else scan line (abs + 1))
  in
  let rec go i = function
    | [] ->
        assert_failure
          (Printf.sprintf "matrix: slot %S not found in body" slot_text)
    | line :: rest -> (
        match scan line 0 with
        | Some col -> (i, col)
        | None -> go (i + 1) rest)
  in
  go 0 body_lines

(* Full in-process compile that never raises: Ok uplc | Error msg. *)
let try_compile_uplc ~label ~source =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err -> Error ("parse: " ^ Parse.format_error err)
  | Ok program -> (
      match
        (try
           Ok (Cir_fixture.lower_with_locations program)
         with Transform_error.Error err ->
           Error ("transform: " ^ Transform_error.to_string err))
      with
      | Error _ as e -> e
      | Ok (cps, _) -> (
          let field_info = Field_analysis.analyze_program program cps in
          let input : Backend.Backend_input.t =
            {
              program = cps;
              source_files =
                [ { path = label ^ ".cabol"; content = Some source } ];
              field_strategy =
                Backend.Backend_input.Cabol_fields field_info;
              language_id = "cabol";
              language_version = "0.0.0";
              purpose = None;
              source_map_locs = None;
            }
          in
          let config =
            { (Backend.Backend_config.default ()) with optimization = Opt.O1 }
          in
          let outcome = Backend.Compile.compile_from_cps config input in
          match outcome.artifacts with
          | Some arts -> Ok arts.Backend.Backend_artifacts.uplc_text
          | None ->
              Error
                ("backend: "
                ^ String.concat "; "
                    (List.map Backend.Diagnostic.to_string
                       outcome.diagnostics))))

let id_of tid sname = Printf.sprintf "MX-%s-%s" tid sname

(* Duplicate-declared X is exempt from CBL-62 (single-binding rule),
   so the WRITE slots fall through to the lane-31 shape rule, which
   judges the resolved scalar declaration (both X's are PIC 9). The
   messages are the actual rule-order output: CBL-62 is silent, then
   the shape rule fires naming the PIC 9 declaration. *)
let ambiguous_write_exp tid =
  match tid with
  | "string-target" ->
      Some
        (RShape
           ( "CBL-63",
             "STRING INTO target X must be an elementary alphanumeric \
              (PIC X) item: it is declared as PIC 9." ))
  | "string-pointer" ->
      Some
        (RShape
           ( "CBL-64",
             "STRING pointer X (PIC 9) holds at most 9 but must hold 33 \
              (target size 32 + 1): use PIC 9(2) or larger." ))
  | "unstring-target" ->
      Some
        (RShape
           ( "CBL-63",
             "UNSTRING receiver X must be an elementary alphanumeric \
              (PIC X) item: it is declared as PIC 9." ))
  | _ -> None

(* Round 9 decided pins. Lane-37 refuses these (tid, shape) cells where
   base compiled and faulted at run time: CBL-70 (numeric STRING /
   UNSTRING delimiter) and CBL-72 (numeric UNSTRING source) come after
   CBL-61 > CBL-57 > CBL-62 for the same operand, and multiply-bound
   exempt names are classified exactly as base binds them
   (redefines/redefines-group/ambiguous/qual read the base scalar, so
   the numeric-operand rule still fires). Each pins the exact
   diagnostic the compiler emits. *)
let string_delim_pin what sname =
  let f field pic =
    Some
      (RShape
         ( "CBL-70",
           Printf.sprintf "%s must be alphanumeric: %s is declared as %s."
             what field pic ))
  in
  match sname with
  | "flat" -> f "AA" "PIC 9(4)"
  | "group" -> f "X" "PIC 9(4)"
  | "linkage" -> f "LK-I" "PIC 9(4)"
  | "lkroot" -> f "X" "PIC 9"
  | "dynlink" -> f "DY" "PIC 9"
  | "dynws" -> f "X" "PIC 9"
  | s when is_select_sname s -> f "SLX" "PIC 9"
  | "redefines" -> f "X" "PIC 9"
  | "redefines-table" -> f "X" "PIC 9"
  | "redefines-group" -> f "X" "PIC 9"
  | "redefines-partial" -> f "R" "PIC 9(2)"
  | "redefines-chain" -> f "Y" "PIC 9(3)"
  | "redefines-chaintable" -> f "Y" "PIC 9"
  | "ambiguous" -> f "X" "PIC 9"
  | _ -> None

let unstring_src_pin sname =
  let f field pic =
    Some
      (RShape
         ( "CBL-72",
           Printf.sprintf
             "UNSTRING source %s is numeric (%s); use an alphanumeric item."
             field pic ))
  in
  match sname with
  | "flat" -> f "AA" "PIC 9(4)"
  | "group" -> f "X" "PIC 9(4)"
  | "linkage" -> f "LK-I" "PIC 9(4)"
  | "lkroot" -> f "X" "PIC 9"
  | "dynlink" -> f "DY" "PIC 9"
  | "dynws" -> f "X" "PIC 9"
  | s when is_select_sname s -> f "SLX" "PIC 9"
  | "redefines" -> f "X" "PIC 9"
  | "redefines-table" -> f "X" "PIC 9"
  | "redefines-group" -> f "X" "PIC 9"
  | "redefines-partial" -> f "R" "PIC 9(2)"
  | "redefines-chain" -> f "Y" "PIC 9(3)"
  | "redefines-chaintable" -> f "Y" "PIC 9"
  | "ambiguous" -> f "X" "PIC 9"
  | "qual" -> f "X OF G" "PIC 9"
  | _ -> None

(* (a)-only refusing allowlist: exactly the cells where lane-37
   refuses the unsubscripted numeric operand. Whole-table shapes
   (flat, group, linkage, lkroot, dynlink, dynws, and the select
   shapes) stay on their R62/R57 pins — CBL-62 fires first for the
   same operand — and (a) redefines-table cells still compile and
   REJECT at run time (their read resolves through the table
   binding), so neither is pinned here. The single-binding
   redefines-scalar shapes (redefines, redefines-group,
   redefines-partial, redefines-chain) prove [Int] and reach
   CBL-70/72 unsubscripted. R11 (controller decision B2): the
   ambiguous and qual shapes bind whole table columns (List, never
   Int — and the names are exempt), so no CBL-70/72 fires there;
   those cells compile and REJECT as base does. Round 13
   (controller decision G1): the ambiguous binding answers Unknown
   (buried OCCURS ancestor) rather than List — the observable is
   unchanged (still compiles and REJECTs as base). *)
let string_a_lane37 t sh =
  if t.kind <> R then None
  else
    match (t.tid, sh.sname) with
    | "string-delim", ("redefines" | "redefines-group") ->
        string_delim_pin "STRING delimiter" sh.sname
    | "string-delim", "redefines-partial" ->
        string_delim_pin "STRING delimiter" sh.sname
    | "string-delim", "redefines-chain" ->
        string_delim_pin "STRING delimiter" sh.sname
    | "unstring-delim", ("redefines" | "redefines-group") ->
        string_delim_pin "UNSTRING delimiter" sh.sname
    | "unstring-delim", "redefines-partial" ->
        string_delim_pin "UNSTRING delimiter" sh.sname
    | "unstring-delim", "redefines-chain" ->
        string_delim_pin "UNSTRING delimiter" sh.sname
    | "unstring-src", ("redefines" | "redefines-group") ->
        unstring_src_pin sh.sname
    | "unstring-src", "redefines-partial" -> unstring_src_pin sh.sname
    | "unstring-src", "redefines-chain" -> unstring_src_pin sh.sname
    | _ -> None

(* (b)/cmp refusing set: exactly the subscripted shapes whose
   element the shared resolution proves [Int] — the WS OCCURS-table
   elements (flat, group). The subscript forces a scalar numeric
   read, which CBL-70/72 reject. (Round 13, controller decision G1:
   the ambiguous winning binding sits under a buried OCCURS
   ancestor, so it answers Unknown — never a proven [Int] — and
   takes the parity arm with base instead, which is MAIN's
   outcome.) Every other subscripted shape (linkage/lkroot tables
   whose elements arrive as Data, OCCURS DYNAMIC tables, SELECT
   shadows, REDEFINES aliases and windows — and the non-numeric
   cond88/lkroot-bare shapes, and qual with its own parity arm)
   keeps base/new parity: the element is never a proven [Int], so no
   refusal fires ([is_r11_unproven_sub] routes them to the parity
   arm, which asserts it). *)
let string_b_decided t sh =
  if t.kind <> R then None
  else
    match sh.sname with
    | "flat" | "group" -> (
        match t.tid with
        | "string-delim" -> string_delim_pin "STRING delimiter" sh.sname
        | "unstring-delim" -> string_delim_pin "UNSTRING delimiter" sh.sname
        | "unstring-src" -> unstring_src_pin sh.sname
        | _ -> None)
    | _ -> None

(* R11 (controller decisions B2/B3): subscripted shapes whose element
   the shared resolution never proves [Int], so the round-9 refusal
   no longer fires and the cell keeps base/new parity instead. *)
let is_r11_unproven_sub tid sname =
  match tid with
  | "string-delim" | "unstring-delim" | "unstring-src" -> (
      match sname with
      | "linkage" | "lkroot" | "dynlink" | "dynws" | "redefines"
      | "redefines-group" | "redefines-partial" | "redefines-chain"
      | "redefines-table" | "redefines-chaintable" | "sel-keyhash"
      | "sel-scripthash" | "sel-assetname" | "sel-policyid"
      | "sel-datumhash" | "sel-data" | "sel-utxo" | "sel-refinput" ->
          true
      | _ -> false)
  | _ -> false

(* Lane 34 round 6 (controller decision 2026-10-29, "Front end proves
   these"): the shared classifier proves SELECT-bound names Data, so
   these comparison templates refuse CBL-67 on every SELECT form that
   binds a Data term (was: compiled, then rejected or accepted at run
   time). Round 10 (U2): UTXO-REFERENCE SELECT names prove Utxo at
   Compare sites instead (their old KUnknown carve-out is gone), so
   the Read-slot templates comparing SLX with a number refuse with
   lane 38's CBL-67 UTXO form; the write-then-read set-index shape
   still compiles (a written UTXO-REFERENCE name stays Unknown).
   The slot is always the SELECT name (SLX here); the other side is
   the template's fixed numeric. *)
let lane34_select_cmp_tids =
  [ "if-cond"; "set-index"; "search-when"; "perform-until";
    "eval-subject"; "eval-thru-low"; "eval-thru-high" ]

let is_lane34_select_cmp tid sname =
  List.mem tid lane34_select_cmp_tids
  && is_select_sname sname && sname <> "sel-utxo"

let is_lane34_select_utxo_cmp tid sname =
  sname = "sel-utxo"
  &&
  (match tid with
  | "if-cond" | "search-when" | "eval-subject" -> true
  | _ -> false)

let lane34_select_data_message tid =
  let hint =
    "\nhint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA"
  in
  match tid with
  | "if-cond" | "search-when" | "eval-subject" ->
      "cannot compare Data item SLX with numeric literal 7" ^ hint
  | "set-index" ->
      "cannot compare Data item SLX with numeric literal 9" ^ hint
  | "perform-until" ->
      "cannot compare numeric N (PIC 9) with Data item SLX" ^ hint
  | "eval-thru-low" | "eval-thru-high" ->
      "cannot compare numeric EV (PIC 9) with Data item SLX" ^ hint
  | _ -> invalid_arg "lane34_select_data_message"

(* Lane-34 SELECT Data refusals locate at the comparison the lowering
   builds, which is not always the slot's first body occurrence:
   - eval-subject: the EVALUATE desugar localizes each arm comparison
     at the arm value, so the refusal sits on the WHEN literal (the
     body's only occurrence of the arm value [valu]);
   - set-index: the SET target is a write (no comparison runs there);
     the refusal sits on the trailing IF's read, i.e. the slot's first
     occurrence at/after the second body line. *)
let lane34_select_data_loc tid body slot valu =
  match tid with
  | "eval-subject" -> find_slot body (string_of_int valu)
  | "set-index" -> (
      match body with
      | _ :: rest ->
          let off, col = find_slot rest slot in
          (off + 1, col)
      | [] -> assert_failure "matrix: set-index body has no SET line")
  | _ -> find_slot body slot

(* (a) cell: unsubscripted refuses (or compiles for the redefines
   positive control). *)
let exp_of t sh =
  (* Lane 39 (CBL-77, user decision 2026-10-30): every slot on a
     duplicate-name shape references the bare duplicate, so CBL-77
     (a resolution refusal) precedes every lane-37, lane-31 and CBL-62
     pin on the same reference — the shape's own refusal is the
     expectation for all slots. *)
  match sh.sname with
  | "ambiguous" | "redefines" | "redefines-group" -> (
      match t.kind with R -> sh.exp_read | W -> sh.exp_write)
  | "qual" | "qdrop-rev"
    when t.kind = R
         && (t.tid = "matching" || t.tid = "val-sig"
            || t.tid = "val-time-after" || t.tid = "val-time-before") -> (
      (* Lane 39: the qualifier-dropping productions (EVALUATE
         MATCHING scrutinee, VALIDATE SIGNATURE/TIME bare fields)
         read the bare name in the lowering, so a qualified reference
         there carries the bare candidacy — CBL-77 precedes. The qual
         and qdrop-rev shapes share their WS pair, hence one pin. *)
      RShape ("CBL-77", "X is ambiguous (X OF G, X OF H); qualify it"))
  | _ -> (
      match string_a_lane37 t sh with
      | Some exp -> exp
      | None -> ( match t.kind with
      (* Lane 34 round 6: SELECT-bound Data names refuse mismatched
         comparisons at every read slot (if-cond, set-index trailing
         IF, search-when, perform-until, evaluate arms). Round 10
         (U2): UTXO-REFERENCE SELECT names refuse with lane 38's
         UTXO form instead. *)
      | R when is_lane34_select_cmp t.tid sh.sname ->
          RShape ("CBL-67", lane34_select_data_message t.tid)
      | R when is_lane34_select_utxo_cmp t.tid sh.sname ->
          RShape
            ( "CBL-67",
              "cannot compare a UTXO reference SLX with numeric 7\n\
               hint: compare two UTXO references or two non-UTXO values" )
      | R when is_dropping_tid t.tid && sh.sname = "qual" ->
      (* The shared qual shape declares the table first: the dropping
         production flattens `X OF G` to the bare name, which resolves
         to the scalar H.X — compiles (the table-last order is
         [shape_qdrop_rev]). *)
      Compiles
  | R when t.tid = "display"
           && (sh.sname = "lkroot-bare" || sh.sname = "dynlink"
              || sh.sname = "dynws") ->
      (* DISPLAY traces one UPLC value: the exploded root's whole list,
         the dynamic list, or the bound dynamic scalar — legal in all
         three cases (like an OCCURS item itself). *)
      Compiles
  | R when t.tid = "eval-when-88" && sh.sname = "cond88" ->
      (* Lane 44 r8 (G3, user decision 2026-11-03): EVALUATE <subject>
         WHEN <88-name> takes the user-approved B4 condition-name
         refusal before CBL-62 — the 88 under the table is named as
         a condition-name, located at the WHEN name. The pin keeps
         the non-zero exit and the exact new located text (it does
         not weaken the cell to base/new parity or to a bare
         refusal). *)
      RLocated
        "EVALUATE EV WHEN READY: READY is a condition-name \
         (88-level); condition-names are tested only under EVALUATE \
         TRUE — use EVALUATE TRUE, or compare the subject against a \
         literal or data item"
  | R -> sh.exp_read
  | W when is_lane34_select_cmp t.tid sh.sname ->
      (* Lane 34 round 9 (N4): the SET target is a write to the SELECT
         name, so the SELECT fact ends there; the trailing IF reads
         Unknown and compiles. Only set-index has kind W among these
         tids, so this arm is exactly the write-then-read shape. *)
      Compiles
  | W -> (
      match sh.sname with
      | "redefines" -> (
          match string_write_redefines t.tid with
          | Some exp -> exp
          | None -> sh.exp_write)
      | "redefines-group" -> (
          match string_write_redefines_group t.tid with
          | Some exp -> exp
          | None -> sh.exp_write)
      | s when is_select_sname s -> (
          match select_write_exp t.tid with
          | Some exp -> exp
          | None -> sh.exp_write)
      | "redefines-partial" | "redefines-chain" -> (
          match alias_string_write_exp t.tid sh.write with
          | Some exp -> exp
          | None -> sh.exp_write)
      | "ambiguous" -> (
          match ambiguous_write_exp t.tid with
          | Some exp -> exp
          | None -> sh.exp_write)
      | _ -> sh.exp_write)))

let test_a t sh _ =
  let slot = slot_of t sh in
  let body = t.mk ~slot ~valu:sh.slot_value in
  let source, body_start =
    build_select ~id:(id_of t.tid sh.sname) ~ws:(ws_of t sh) ~select:sh.select ~linkage:sh.linkage
      ~body
  in
  let label = Printf.sprintf "mx-a-%s-%s" t.tid sh.sname in
  (* Round 9: lane-37 CBL-70/72 pins locate at the statement start
     (source/delimiter operands carry no spans — the parser records
     spans for written operands only), while CBL-62/57/63/64/65 pin
     the operand slot. Lane 39: on duplicate-name shapes CBL-77
     precedes every lane-37 pin, so the shape refusal (via [exp_of])
     judges those cells. *)
  match
    (match sh.sname with
    | "ambiguous" | "redefines" | "redefines-group" -> None
    | _ -> string_a_lane37 t sh)
  with
  | Some (RShape (code, message)) ->
      let off, col = find_slot body t.stmt in
      check_cbl_shape ~label ~code ~message ~line:(body_start + off)
        ~col source
  | Some _ ->
      assert_failure (label ^ ": lane-37 pin is never non-RShape")
  | None -> ( match exp_of t sh with
  | R62 (field, occurs, count) ->
      let off, col = find_slot body slot in
      check_cbl62 ~label ~field ~occurs ~count ~line:(body_start + off)
        ~col source
  | R62D (field, occurs) ->
      let off, col = find_slot body slot in
      check_cbl62_dyn ~label ~field ~occurs ~line:(body_start + off)
        ~col source
  | R57 ->
      let off, col = find_slot body slot in
      check_cbl57 ~label ~field:slot ~line:(body_start + off) ~col source
  | RLocated message -> (
      let off, col = find_slot body slot in
      check_located ~label ~message ~line:(body_start + off) ~col source)
  | RShape (code, message) -> (
      match dup_decl_span sh.sname with
      | Some (line, col) ->
          (* User decision 2026-10-30b: G1 refuses at the
             declaration, not at the reference slot. *)
          check_cbl_shape ~label ~code ~message ~line ~col source
      | None ->
          let off, col =
            (* Lane 34 round 6: SELECT Data refusals locate at the
               comparison the lowering builds (arm value / trailing
               IF read), not the slot's first occurrence. Round 10
               (U2): the UTXO form shares the same sites. *)
            if is_lane34_select_cmp t.tid sh.sname
               || is_lane34_select_utxo_cmp t.tid sh.sname then
              lane34_select_data_loc t.tid body slot sh.slot_value
            else find_slot body slot
          in
          check_cbl_shape ~label ~code ~message ~line:(body_start + off)
            ~col source)
  | Compiles -> (
      match try_compile_uplc ~label ~source with
      | Error msg -> assert_failure (label ^ ": expected compile, got " ^ msg)
      | Ok uplc ->
          if string_value_rejects t.tid sh.sname then
            check_rejects ~label ~uplc ~arg:unused_datum_arg
          else if t.accept && sh.eval_ok && sh.eval_ok_bare then
            check_accept ~label ~uplc ~arg:unused_datum_arg
          else ()))

(* (b) cell: subscripted compiles (+ ACCEPT for element positions).
   LINKAGE writes refuse CBL-57 whether or not they are subscripted
   (rule order), so W cells on linkage shapes pin CBL-57 at the
   subscripted slot. The qual shape has no uniformly-working
   subscript spelling (`X(2) OF G` is a syntax error; `X OF G(2)`
   reaches the backend on some paths and fails BE-CODEGEN on
   others): those cells pin base/new parity (same compile rc, same
   pluc rc when both compile) instead of compiling. R11: the
   ambiguous shape pins the same parity — the exempt bare binding is
   the base scalar, so subscripted reads fault exactly as base.
   Round 13 (G1): the subscripted ambiguous read answers Unknown
   (buried OCCURS ancestor), so every ambiguous (b) cell takes this
   parity arm. *)
let test_b t sh _ =
  let label = Printf.sprintf "mx-b-%s-%s" t.tid sh.sname in
  let is_linkage_write =
    t.kind = W
    && (sh.sname = "linkage" || sh.sname = "lkroot"
       || sh.sname = "lkroot-bare" || sh.sname = "dynlink")
  in
  match t.sub_kind with
  | SubNA ->
      assert_failure (label ^ ": 88 slot must not generate a (b) cell")
  | SubNone -> (
      let body = t.mk ~slot:sh.sub ~valu:sh.slot_value in
      let source, _ =
        build_select ~id:(id_of t.tid sh.sname) ~ws:(ws_of t sh) ~select:sh.select
          ~linkage:sh.linkage ~body
      in
      match try_compile_uplc ~label ~source with
      | Ok _ ->
          assert_failure
            (label ^ ": subscripted bare-identifier position compiled")
      | Error _ -> ())
  | SubOperand when is_linkage_write -> (
      let body = t.mk ~slot:sh.sub ~valu:sh.slot_value in
      let source, body_start =
        build_select ~id:(id_of t.tid sh.sname) ~ws:(ws_of t sh) ~select:sh.select
          ~linkage:sh.linkage ~body
      in
      let off, col = find_slot body sh.sub in
      let field =
        match t.kind with R -> sh.read | W -> sh.write
      in
      check_cbl57 ~label ~field ~line:(body_start + off) ~col source)
  | SubOperand when sh.sname = "qual" -> (
      require_pluc ();
      let new_exe = require_cli () in
      let base_exe = require_base () in
      let body = t.mk ~slot:sh.sub ~valu:sh.slot_value in
      let source, _ =
        build_select ~id:(id_of t.tid sh.sname) ~ws:(ws_of t sh) ~select:sh.select
          ~linkage:sh.linkage ~body
      in
      let base_rc, base_out = cli_compile_o1 base_exe source in
      let new_rc, new_out = cli_compile_o1 new_exe source in
      assert_equal ~msg:(label ^ " base/new compile rc") base_rc new_rc;
      if base_rc = 0 then (
        let base_eval, _ = eval_uplc base_out unused_datum_arg in
        let new_eval, _ = eval_uplc new_out unused_datum_arg in
        assert_equal ~msg:(label ^ " base/new pluc rc") base_eval new_eval)
      else ())
  | SubOperand
    when sh.sname = "ambiguous" || sh.sname = "redefines"
         || sh.sname = "redefines-group" -> (
      (* Lane 39 (CBL-77): the subscripted name is still a bare
         duplicate-name reference — CBL-77 precedes every other check
         (this supersedes the round-13 G1 parity pin: HEAD refuses
         where base compiled). The shape's own refusal judges. *)
      let mk_sub =
        match t.mk_sub with None -> t.mk | Some f -> f
      in
      let body = mk_sub ~slot:sh.sub ~valu:sh.slot_value in
      let source, body_start =
        build_select ~id:(id_of t.tid sh.sname) ~ws:(ws_of t sh)
          ~select:sh.select ~linkage:sh.linkage ~body
      in
      let code, message =
        match sh.exp_read with
        | RShape (c, m) -> (c, m)
        | _ -> assert_failure (label ^ ": dup shape lost its CBL-77 pin")
      in
      (* User decision 2026-10-30b: G1 refuses at the declaration,
         not at the subscripted slot. *)
      let line, col =
        match dup_decl_span sh.sname with
        | Some lc -> lc
        | None ->
            let off, col = find_slot body sh.sub in
            (body_start + off, col)
      in
      check_cbl_shape ~label ~code ~message ~line ~col source)
  | SubOperand when string_b_decided t sh <> None -> (
      (* Round 9: lane-37 refuses the subscripted numeric operand
         (CBL-70/72 after CBL-62-first) where base compiled+faulted. *)
      let mk_sub =
        match t.mk_sub with None -> t.mk | Some f -> f
      in
      let body = mk_sub ~slot:sh.sub ~valu:sh.slot_value in
      let source, body_start =
        build_select ~id:(id_of t.tid sh.sname) ~ws:(ws_of t sh)
          ~select:sh.select ~linkage:sh.linkage ~body
      in
      let code, message =
        match string_b_decided t sh with
        | Some (RShape (code, message)) -> (code, message)
        | _ -> assert_failure (label ^ ": decided pin vanished")
      in
      let off, col = find_slot body t.stmt in
      check_cbl_shape ~label ~code ~message ~line:(body_start + off)
        ~col source)
  | SubOperand when is_r11_unproven_sub t.tid sh.sname -> (
      (* R11 (controller decisions B2/B3): the element is never a
         proven [Int], so no CBL-70/72 fires — pin base/new parity
         (same compile rc, same pluc rc when both compile) instead
         of the round-9 refusal. *)
      require_pluc ();
      let new_exe = require_cli () in
      let base_exe = require_base () in
      let mk_sub =
        match t.mk_sub with None -> t.mk | Some f -> f
      in
      let body = mk_sub ~slot:sh.sub ~valu:sh.slot_value in
      let source, _ =
        build_select ~id:(id_of t.tid sh.sname) ~ws:(ws_of t sh) ~select:sh.select
          ~linkage:sh.linkage ~body
      in
      let base_rc, base_out = cli_compile_o1 base_exe source in
      let new_rc, new_out = cli_compile_o1 new_exe source in
      assert_equal ~msg:(label ^ " base/new compile rc") base_rc new_rc;
      if base_rc = 0 then (
        let base_eval, _ = eval_uplc base_out unused_datum_arg in
        let new_eval, _ = eval_uplc new_out unused_datum_arg in
        assert_equal ~msg:(label ^ " base/new pluc rc") base_eval
          new_eval)
      else ())
  | SubOperand -> (
      let mk_sub =
        match t.mk_sub with None -> t.mk | Some f -> f
      in
      let body = mk_sub ~slot:sh.sub ~valu:sh.slot_value in
      let source, _ =
        build_select ~id:(id_of t.tid sh.sname) ~ws:(ws_of t sh) ~select:sh.select
          ~linkage:sh.linkage ~body
      in
      match try_compile_uplc ~label ~source with
      | Error msg -> assert_failure (label ^ ": expected compile, got " ^ msg)
      | Ok uplc ->
          (* A REDEFINES subscript reads through the scalar alias
             (pre-existing quirk, base-identical, pinned separately):
             compile-only here, except STRING/UNSTRING byte positions
             (string_value_rejects), which fault on the scalar. LINKAGE
             shapes have no loadable datum: compile-only. *)
          if string_value_rejects t.tid sh.sname then
            check_rejects ~label ~uplc ~arg:unused_datum_arg
          else if t.accept && sh.eval_ok && not (scalar_alias_shape sh.sname)
          then
            check_accept ~label ~uplc ~arg:unused_datum_arg
          else ())

let ounit_name prefix t sh =
  Printf.sprintf "matrix %s %s/%s" prefix t.stmt t.tid ^ "/" ^ sh.sname

(* One row per statement form on its first shape: base compiles the
   unsubscripted body (rc=0 — the G1 gap CBL-62 newly refuses), both
   compilers compile the subscripted body, and the new one evaluates
   ACCEPT for element positions. Base's own (b) rc is recorded in the
   log but not asserted: G1-G4 intentionally changed table lowering
   (list reads faulted at base, accept now), so "evaluates as base"
   holds exactly where base accepted, and "fixes a base fault"
   everywhere else. Bare-identifier positions admit no subscript:
   both fail there. *)
let test_form_compare t _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let sh = List.hd t.shapes in
  let label = Printf.sprintf "mx-cmp-%s-%s" t.tid sh.sname in
  let a_body = t.mk ~slot:(slot_of t sh) ~valu:sh.slot_value in
  let a_source, _ =
    build ~id:("MXA-" ^ t.tid) ~ws:(ws_of t sh) ~linkage:sh.linkage
      ~body:a_body
  in
  (* Base (cb47f3f91) compiled every unsubscripted cell, including
     numeric-table write positions: the old lowering bound the table
     name raw (delimiters ignored, pointer ignored) instead of
     refusing. New refuses tables first (CBL-62, one diagnostic).
     Against the staging baseline (lane-31, no CBL-62) the five
     STRING/UNSTRING shape-rule slots are refused with CBL-63/64/65
     instead — pinned here with the staging diagnostic; every other
     template keeps the base-ACCEPTS pin. *)
  let base_a_rc, base_a_out = cli_compile_o1 base_exe a_source in
  (match t.tid with
   | "string-target" ->
       check_base_shape ~label ~code:"[CBL-63]" ~needle:"must be an elementary alphanumeric" base_a_rc base_a_out
   | "string-pointer" ->
       check_base_shape ~label ~code:"[CBL-64]" ~needle:"must be an integer item large enough" base_a_rc base_a_out
   | "unstring-target" ->
       check_base_shape ~label ~code:"[CBL-63]" ~needle:"must be an elementary alphanumeric" base_a_rc base_a_out
   | "unstring-pointer" ->
       check_base_shape ~label ~code:"[CBL-64]" ~needle:"must be an integer item large enough" base_a_rc base_a_out
   | "unstring-tally" ->
       check_base_shape ~label ~code:"[CBL-65]" ~needle:"must be an integer item" base_a_rc base_a_out
   | _ ->
       assert_equal ~msg:(label ^ " base accepts unsubscripted") 0 base_a_rc);
  (match t.sub_kind with
  | SubNA -> ()
  | SubNone -> (
      (* No subscript spelling parses: both compilers refuse. *)
      let b_body = t.mk ~slot:sh.sub ~valu:sh.slot_value in
      let b_source, _ =
        build ~id:("MXB-" ^ t.tid) ~ws:(ws_of t sh) ~linkage:sh.linkage
          ~body:b_body
      in
      let base_rc, _ = cli_compile_o1 base_exe b_source in
      let new_rc, _ = cli_compile_o1 new_exe b_source in
      assert_bool (label ^ " base refuses subscripted") (base_rc <> 0);
      assert_bool (label ^ " new refuses subscripted") (new_rc <> 0))
  | SubOperand when string_b_decided t sh <> None -> (
      (* Round 9: lane-37 refuses the subscripted numeric operand
         where base compiled+faulted — pin base compiles and the new
         CBL-70/72 diagnostic. *)
      let b_body = t.mk ~slot:sh.sub ~valu:sh.slot_value in
      let b_source, body_start =
        build ~id:("MXB-" ^ t.tid) ~ws:(ws_of t sh) ~linkage:sh.linkage
          ~body:b_body
      in
      let code, message =
        match string_b_decided t sh with
        | Some (RShape (code, message)) -> (code, message)
        | _ -> assert_failure (label ^ ": decided pin vanished")
      in
      let base_rc, _ = cli_compile_o1 base_exe b_source in
      assert_equal ~msg:(label ^ " base compiles subscripted") 0 base_rc;
      let off, col = find_slot b_body t.stmt in
      check_cbl_shape ~label ~code ~message ~line:(body_start + off)
        ~col b_source)
  | SubOperand when is_r11_unproven_sub t.tid sh.sname -> (
      (* R11 (controller decisions B2/B3): the element is never a
         proven [Int], so no CBL-70/72 fires — pin base/new parity
         (same compile rc, same pluc rc when both compile) instead
         of the round-9 refusal. *)
      require_pluc ();
      let new_exe = require_cli () in
      let base_exe = require_base () in
      let b_body = t.mk ~slot:sh.sub ~valu:sh.slot_value in
      let b_source, _ =
        build ~id:("MXB-" ^ t.tid) ~ws:(ws_of t sh) ~linkage:sh.linkage
          ~body:b_body
      in
      let base_rc, base_out = cli_compile_o1 base_exe b_source in
      let new_rc, new_out = cli_compile_o1 new_exe b_source in
      assert_equal ~msg:(label ^ " base/new compile rc") base_rc new_rc;
      if base_rc = 0 then (
        let base_eval, _ = eval_uplc base_out unused_datum_arg in
        let new_eval, _ = eval_uplc new_out unused_datum_arg in
        assert_equal ~msg:(label ^ " base/new pluc rc") base_eval
          new_eval)
      else ())
  | SubOperand -> (
      let b_body = t.mk ~slot:sh.sub ~valu:sh.slot_value in
      let b_source, _ =
        build ~id:("MXB-" ^ t.tid) ~ws:(ws_of t sh) ~linkage:sh.linkage
          ~body:b_body
      in
      let base_rc, base_out = cli_compile_o1 base_exe b_source in
      let new_rc, new_out = cli_compile_o1 new_exe b_source in
      assert_equal ~msg:(label ^ " base/new compile rc") base_rc new_rc;
      if base_rc = 0 then (
        let base_eval, _ = eval_uplc base_out unused_datum_arg in
        Printf.printf "%s base (b) pluc rc=%d\n" label base_eval;
        if string_value_rejects t.tid sh.sname then
          check_rejects ~label ~uplc:new_out ~arg:unused_datum_arg
        else if t.accept then (
          let new_eval, _ = eval_uplc new_out unused_datum_arg in
          assert_equal ~msg:(label ^ " ACCEPT") 0 new_eval)
        else ())
      else ()))

(* ---------- whole-table positions ---------- *)

(* identical: G1-G4 left this whole position byte-untouched (flat
   leaves, LINKAGE lists, scalar groups), so base/new UPLC must match
   byte-for-byte. Group-subordinate tables changed lowering under G1
   (list reads faulted at base, accept now): those pin new ACCEPT +
   base compiles, no byte assert. *)
type whole = {
  wid : string;
  wstmt : string;
  ws : string list;
  linkage : string list;
  arg : string;
  body : string list;
  identical : bool;
}

let whole_tests =
  [
    {
      wid = "search-group";
      wstmt = "SEARCH";
      ws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "SEARCH G WHEN X(G_IDX) = 7 MOVE 1 TO N END-SEARCH.";
          "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = false;
    };
    {
      wid = "search-flat";
      wstmt = "SEARCH";
      ws =
        [ "01 A PIC 9 OCCURS 3 TIMES VALUE 7."; "01 N PIC 9 VALUE 0." ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "SEARCH A WHEN A(A_IDX) = 7 MOVE 1 TO N END-SEARCH.";
          "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = true;
    };
    {
      wid = "search-all";
      wstmt = "SEARCH-ALL";
      ws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9(4) VALUE 7.";
          "01 N PIC 9(4) VALUE 0.";
          "01 K PIC 9.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "SEARCH ALL G WHEN X(G_IDX) = 7 MOVE 1 TO N END-SEARCH.";
          "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = false;
    };
    {
      wid = "length-flat";
      wstmt = "LENGTH-OF";
      ws =
        [ "01 A PIC 9 OCCURS 3 TIMES VALUE 7."; "01 N PIC 9 VALUE 0." ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "COMPUTE N = LENGTH OF A.";
          "IF N IS EQUAL TO 3 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = true;
    };
    {
      wid = "length-group";
      wstmt = "LENGTH-OF";
      ws =
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 N PIC 9 VALUE 0." ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "COMPUTE N = LENGTH OF G.";
          "IF N IS EQUAL TO 3 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = false;
    };
    {
      wid = "contains-list";
      wstmt = "CONTAINS";
      ws = [ "01 A PIC 9 OCCURS 3 TIMES VALUE 7." ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body = [ "IF A CONTAINS 7 ACCEPT ELSE REJECT END-IF." ];
      identical = true;
    };
    {
      wid = "in-list";
      wstmt = "IN";
      ws = [ "01 A PIC 9 OCCURS 3 TIMES VALUE 7." ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body = [ "IF 7 IN A ACCEPT ELSE REJECT END-IF." ];
      identical = true;
    };
    {
      wid = "display-flat";
      wstmt = "DISPLAY";
      ws = [ "01 A PIC 9 OCCURS 3 TIMES VALUE 7." ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body = [ "DISPLAY A."; "ACCEPT." ];
      identical = true;
    };
    {
      wid = "display-group";
      wstmt = "DISPLAY";
      ws = [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7." ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body = [ "DISPLAY G."; "ACCEPT." ];
      identical = false;
    };
    {
      wid = "inspect-target";
      wstmt = "INSPECT";
      ws =
        [
          "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9.";
          "01 NEEDLE PIC 9 VALUE 7.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "INSPECT A TALLYING N FOR ALL NEEDLE.";
          "IF N IS EQUAL TO 3 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = true;
    };
    {
      wid = "null-list";
      wstmt = "NULL-LIST";
      ws = [ "01 N PIC 9." ];
      linkage = linkage_input_lk_table;
      arg = whole_list_datum_arg;
      body = [ "IF FUNCTION NULL-LIST(LK-I) REJECT ELSE ACCEPT END-IF." ];
      identical = true;
    };
    {
      wid = "head-list";
      wstmt = "HEAD-LIST";
      ws = [ "01 N PIC 9." ];
      linkage = linkage_input_lk_table;
      arg = whole_list_datum_arg;
      body = [ "DISPLAY FUNCTION HEAD-LIST(LK-I)."; "ACCEPT." ];
      identical = true;
    };
    {
      wid = "tail-list";
      wstmt = "TAIL-LIST";
      ws = [ "01 N PIC 9." ];
      linkage = linkage_input_lk_table;
      arg = whole_list_datum_arg;
      body = [ "DISPLAY FUNCTION TAIL-LIST(LK-I)."; "ACCEPT." ];
      identical = true;
    };
    {
      wid = "constr-fields";
      wstmt = "CONSTR-DATA";
      ws = [ "01 D USAGE DATA." ];
      linkage = linkage_input_lk_table;
      arg = whole_list_datum_arg;
      body =
        [
          "MOVE FUNCTION CONSTR-DATA(0, LK-I) TO D.";
          "DISPLAY D.";
          "ACCEPT.";
        ];
      identical = true;
    };
    {
      wid = "movecorr-ok";
      wstmt = "MOVE-CORRESPONDING";
      ws =
        [ "01 S1."; "05 Y PIC 9 VALUE 7."; "01 S2."; "05 Y PIC 9 VALUE 0." ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "MOVE CORRESPONDING S1 TO S2.";
          "IF Y OF S2 IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = true;
    };
    {
      wid = "display-linkage";
      wstmt = "DISPLAY";
      ws = [ "01 N PIC 9." ];
      linkage = linkage_input_lk_table;
      arg = whole_list_datum_arg;
      body = [ "DISPLAY LK-I."; "ACCEPT." ];
      identical = true;
    };
    (* Round 6 ("whole table legal"): SERIALISE-DATA takes any Data.
       LINKAGE and exploded-root slots are byte-identical to base;
       WORKING-STORAGE slots changed lowering under G1 (subordinates
       bind a UPLC list of Data, serialised as one list via listData;
       flat leaves faulted at base and accept now), so those pin new
       ACCEPT with base compiling and no byte assert. *)
    {
      wid = "serialise-linkage";
      wstmt = "SERIALISE-DATA";
      ws = [ "01 N PIC 9."; "01 B PIC X." ];
      linkage = linkage_input_lk_table;
      arg = whole_list_datum_arg;
      body =
        [
          "MOVE FUNCTION SERIALISE-DATA(LK-I) TO B.";
          "IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = true;
    };
    {
      wid = "serialise-lkroot";
      wstmt = "SERIALISE-DATA";
      ws = [ "01 N PIC 9."; "01 B PIC X." ];
      linkage = linkage_exploded_root;
      arg = whole_rows_arg;
      body =
        [
          "MOVE FUNCTION SERIALISE-DATA(X) TO B.";
          "IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = true;
    };
    {
      wid = "serialise-flat";
      wstmt = "SERIALISE-DATA";
      ws =
        [
          "01 AA PIC 9(4) OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9 VALUE 0.";
          "01 B PIC X.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "MOVE FUNCTION SERIALISE-DATA(AA) TO B.";
          "IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = false;
    };
    {
      wid = "serialise-group";
      wstmt = "SERIALISE-DATA";
      ws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9(4) VALUE 7.";
          "01 N PIC 9 VALUE 0.";
          "01 B PIC X.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "MOVE FUNCTION SERIALISE-DATA(X) TO B.";
          "IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = false;
    };
    {
      wid = "serialise-qual";
      wstmt = "SERIALISE-DATA";
      ws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
          "01 N PIC 9 VALUE 0.";
          "01 B PIC X.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "MOVE FUNCTION SERIALISE-DATA(X OF G) TO B.";
          "IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = false;
    };
    {
      wid = "serialise-ambiguous";
      wstmt = "SERIALISE-DATA";
      ws =
        [
          "01 G.";
          "05 X PIC 9 VALUE 8.";
          "05 T OCCURS 3 TIMES.";
          "10 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
          "01 B PIC X.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "MOVE FUNCTION SERIALISE-DATA(X) TO B.";
          "IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = false;
    };
    {
      wid = "serialise-redefines";
      wstmt = "SERIALISE-DATA";
      ws =
        [
          "01 BASE-N PIC 9 VALUE 8.";
          "01 X REDEFINES BASE-N PIC 9.";
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
          "01 B PIC X.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "MOVE FUNCTION SERIALISE-DATA(X) TO B.";
          "IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = false;
    };
    (* Round 6: EQ-DATA takes any two Data. Same shape split as
       SERIALISE-DATA: LINKAGE slots byte-identical, WS slots new
       ACCEPT with base compiling. *)
    {
      wid = "eq-linkage";
      wstmt = "EQ-DATA";
      ws = [ "01 N PIC 9." ];
      linkage = linkage_input_lk_table;
      arg = whole_list_datum_arg;
      body =
        [ "IF FUNCTION EQ-DATA(LK-I, LK-I) ACCEPT ELSE REJECT END-IF." ];
      identical = true;
    };
    {
      wid = "eq-lkroot";
      wstmt = "EQ-DATA";
      ws = [ "01 N PIC 9." ];
      linkage = linkage_exploded_root;
      arg = whole_rows_arg;
      body = [ "IF FUNCTION EQ-DATA(X, X) ACCEPT ELSE REJECT END-IF." ];
      identical = true;
    };
    {
      wid = "eq-flat";
      wstmt = "EQ-DATA";
      ws =
        [
          "01 AA PIC 9(4) OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body = [ "IF FUNCTION EQ-DATA(AA, AA) ACCEPT ELSE REJECT END-IF." ];
      identical = false;
    };
    {
      wid = "eq-group";
      wstmt = "EQ-DATA";
      ws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9(4) VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body = [ "IF FUNCTION EQ-DATA(X, X) ACCEPT ELSE REJECT END-IF." ];
      identical = false;
    };
    {
      wid = "eq-qual";
      wstmt = "EQ-DATA";
      ws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
          "01 N PIC 9 VALUE 0.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [ "IF FUNCTION EQ-DATA(X OF G, X OF G) ACCEPT ELSE REJECT END-IF." ];
      identical = false;
    };
    {
      wid = "eq-ambiguous";
      wstmt = "EQ-DATA";
      ws =
        [
          "01 G.";
          "05 X PIC 9 VALUE 8.";
          "05 T OCCURS 3 TIMES.";
          "10 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body = [ "IF FUNCTION EQ-DATA(X, X) ACCEPT ELSE REJECT END-IF." ];
      identical = false;
    };
    {
      wid = "eq-redefines";
      wstmt = "EQ-DATA";
      ws =
        [
          "01 BASE-N PIC 9 VALUE 8.";
          "01 X REDEFINES BASE-N PIC 9.";
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body = [ "IF FUNCTION EQ-DATA(X, X) ACCEPT ELSE REJECT END-IF." ];
      identical = false;
    };
    (* Round 6: every LIST-DATA item is one Data value, so a whole
       table is one item. Same shape split: LINKAGE byte-identical,
       WS new ACCEPT with base compiling. *)
    {
      wid = "list-linkage";
      wstmt = "LIST-DATA";
      ws = [ "01 N PIC 9."; "01 D USAGE DATA." ];
      linkage = linkage_input_lk_table;
      arg = whole_list_datum_arg;
      body =
        [ "MOVE FUNCTION LIST-DATA(LK-I) TO D."; "DISPLAY D."; "ACCEPT." ];
      identical = true;
    };
    {
      wid = "list-lkroot";
      wstmt = "LIST-DATA";
      ws = [ "01 N PIC 9."; "01 D USAGE DATA." ];
      linkage = linkage_exploded_root;
      arg = whole_rows_arg;
      body =
        [ "MOVE FUNCTION LIST-DATA(X) TO D."; "DISPLAY D."; "ACCEPT." ];
      identical = true;
    };
    {
      wid = "list-flat";
      wstmt = "LIST-DATA";
      ws =
        [
          "01 AA PIC 9(4) OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9 VALUE 0.";
          "01 D USAGE DATA.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [ "MOVE FUNCTION LIST-DATA(AA) TO D."; "DISPLAY D."; "ACCEPT." ];
      identical = false;
    };
    {
      wid = "list-group";
      wstmt = "LIST-DATA";
      ws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9(4) VALUE 7.";
          "01 N PIC 9 VALUE 0.";
          "01 D USAGE DATA.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [ "MOVE FUNCTION LIST-DATA(X) TO D."; "DISPLAY D."; "ACCEPT." ];
      identical = false;
    };
    {
      wid = "list-qual";
      wstmt = "LIST-DATA";
      ws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
          "01 N PIC 9 VALUE 0.";
          "01 D USAGE DATA.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "MOVE FUNCTION LIST-DATA(X OF G) TO D."; "DISPLAY D."; "ACCEPT.";
        ];
      identical = false;
    };
    {
      wid = "list-ambiguous";
      wstmt = "LIST-DATA";
      ws =
        [
          "01 G.";
          "05 X PIC 9 VALUE 8.";
          "05 T OCCURS 3 TIMES.";
          "10 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
          "01 D USAGE DATA.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [ "MOVE FUNCTION LIST-DATA(X) TO D."; "DISPLAY D."; "ACCEPT." ];
      identical = false;
    };
    {
      wid = "list-redefines";
      wstmt = "LIST-DATA";
      ws =
        [
          "01 BASE-N PIC 9 VALUE 8.";
          "01 X REDEFINES BASE-N PIC 9.";
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
          "01 D USAGE DATA.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [ "MOVE FUNCTION LIST-DATA(X) TO D."; "DISPLAY D."; "ACCEPT." ];
      identical = false;
    };
    (* Round 6: CALL USING classifies the same parameter the same way
       — data-equals takes any two Data. LINKAGE byte-identical; the
       WS group slot is new ACCEPT with base compiling (G1). *)
    {
      wid = "dataequals-call-linkage";
      wstmt = "CALL-DATA-EQUALS";
      ws = [ "01 N PIC 9." ];
      linkage = linkage_input_lk_table;
      arg = whole_list_datum_arg;
      body =
        [
          "CALL \"data-equals\" USING LK-I LK-I RETURNING N.";
          "IF N = 1 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = true;
    };
    {
      wid = "dataequals-call-group";
      wstmt = "CALL-DATA-EQUALS";
      ws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9(4) VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ];
      linkage = linkage_unused;
      arg = unused_datum_arg;
      body =
        [
          "CALL \"data-equals\" USING X X RETURNING N.";
          "IF N = 1 ACCEPT ELSE REJECT END-IF.";
        ];
      identical = false;
    };
  ]

(* Lane 39 duplicate-name whole-table cells: the bare X in a
   whole-table FUNCTION argument has two declarations, so HEAD
   refuses CBL-77. Returns the refusal message plus the twin's WS
   tail (the twin qualifies; ambiguous shapes rename T.X to T.Y
   first) for the six duplicate-name wids, [None] otherwise. *)
let dup_whole_pin wid =
  match wid with
  | "eq-ambiguous" | "list-ambiguous" | "serialise-ambiguous" ->
      (* User decision 2026-10-30b: G1(a) refuses at the second
         declaration (was: bare-X reference refusal). *)
      Some
        ( "[CBL-77] X is declared twice in record G (X OF G, X OF T); rename one",
          [ "01 G.";
            "05 X PIC 9 VALUE 8.";
            "05 T OCCURS 3 TIMES.";
            "10 Y PIC 9 VALUE 7.";
            "01 N PIC 9 VALUE 0." ] )
  | "eq-redefines" | "list-redefines" | "serialise-redefines" ->
      (* User decision 2026-10-30b: G1(b) refuses at the second
         declaration (was: bare-X reference refusal). *)
      Some
        ( "[CBL-77] X is also declared as a REDEFINES item (X); rename one",
          [ "01 BASE-N PIC 9 VALUE 8.";
            "01 X REDEFINES BASE-N PIC 9.";
            "01 G OCCURS 3 TIMES.";
            "05 X PIC 9 VALUE 7.";
            "01 N PIC 9 VALUE 0." ] )
  | _ -> None

let twin_whole_tail wid =
  match wid with
  | "list-ambiguous" | "list-redefines" -> [ "01 D USAGE DATA." ]
  | "serialise-ambiguous" | "serialise-redefines" -> [ "01 B PIC X." ]
  | _ -> []

let twin_whole_body wid =
  match wid with
  | "eq-ambiguous" | "eq-redefines" ->
      [ "IF FUNCTION EQ-DATA(X OF G, X OF G) ACCEPT ELSE REJECT END-IF." ]
  | "list-ambiguous" | "list-redefines" ->
      [ "MOVE FUNCTION LIST-DATA(X OF G) TO D. DISPLAY D. ACCEPT." ]
  | _ ->
      [ "MOVE FUNCTION SERIALISE-DATA(X OF G) TO B.";
        "IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF." ]

let test_whole w _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let label = Printf.sprintf "mx-whole-%s" w.wid in
  let source, _ =
    build ~id:("MXW-" ^ w.wid) ~ws:w.ws ~linkage:w.linkage ~body:w.body
  in
  match dup_whole_pin w.wid with
  | Some (msg, twin_ws_head) ->
      let new_rc, new_out = cli_compile_o1 new_exe source in
      assert_bool (label ^ " new refuses") (new_rc <> 0);
      assert_bool (label ^ " new CBL-77") (str_contains new_out msg);
      let base_rc, _base_out = cli_compile_o1 base_exe source in
      assert_equal ~msg:(label ^ " base compiles") 0 base_rc;
      (* Qualified twin (rename for ambiguous shapes): the
         whole-table FUNCTION keeps ACCEPTing. The redefines shapes
         have no compiling twin (user decision 2026-10-30b): the twin
         carries the same alias declaration, so G1(b) refuses it at
         the declaration. *)
      let twin_ws = twin_ws_head @ twin_whole_tail w.wid in
      let twin_body = twin_whole_body w.wid in
      let twin_source, _ =
        build ~id:("MXW-" ^ w.wid ^ "-Q") ~ws:twin_ws
          ~linkage:w.linkage ~body:twin_body
      in
      let twin_base_rc, twin_base_out =
        cli_compile_o1 base_exe twin_source
      in
      assert_equal ~msg:(label ^ " twin base compiles") 0 twin_base_rc;
      let twin_base_eval, _ = eval_uplc twin_base_out w.arg in
      let twin_rc, twin_out = cli_compile_o1 new_exe twin_source in
      (match w.wid with
      | "eq-redefines" | "list-redefines" | "serialise-redefines" ->
          assert_bool (label ^ " twin new refuses") (twin_rc <> 0);
          assert_bool (label ^ " twin new CBL-77")
            (str_contains twin_out
               "[CBL-77] X is also declared as a REDEFINES item (X); rename one")
      | _ ->
          assert_equal ~msg:(label ^ " twin compiles") 0 twin_rc;
          check_accept ~label:(label ^ "-q") ~uplc:twin_out ~arg:w.arg;
          let twin_eval, _ = eval_uplc twin_out w.arg in
          assert_equal ~msg:(label ^ " twin eval parity") twin_base_eval
            twin_eval)
  | None ->
      let new_rc, new_out = cli_compile_o1_sw new_exe source in
      assert_equal ~msg:(label ^ " new compiles") 0 new_rc;
      let base_rc, base_out = cli_compile_o1 base_exe source in
      assert_equal ~msg:(label ^ " base compiles") 0 base_rc;
      (if w.identical then (
         let sw_rc, sw_out =
           cli_compile_o1_sw ~no_datumnone:true new_exe source
         in
         assert_equal ~msg:(label ^ " switched compiles") 0 sw_rc;
         check_uplc_digest_pins ~label ~base_uplc:base_out
           ~head_uplc:sw_out)
       else
         let base_eval, _ = eval_uplc base_out w.arg in
         Printf.printf
           "%s base pluc rc=%d (G1-affected, informational)\n" label
           base_eval);
      if w.linkage = linkage_exploded_root then begin
        let status, out = eval_uplc new_out whole_list_datum_arg in
        assert_equal ~msg:out 6 status;
        assert_bool out (str_contains out "Evaluation error: Encountered error term");
        check_unit ~label ~uplc:new_out ~arg:w.arg
      end else
        check_accept ~label ~uplc:new_out ~arg:w.arg

(* ---------- reviewer fixed cases (rounds 1-3) ---------- *)

(* Reviewer edges.py WORKING-STORAGE block, byte-for-byte (the
   continuation-line refusal probes). *)
let loc_ws =
  [
    "01 G OCCURS 3 TIMES.";
    "05 X PIC 9(4) VALUE 7.";
    "01 N PIC 9(4).";
    "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
    "01 B PIC X(32).";
  ]

let test_loc ~label ~body ~line ~col _ =
  let source, body_start =
    build ~id:("MX-LOC-" ^ label) ~ws:loc_ws ~linkage:linkage_unused ~body
  in
  check_cbl62 ~label:("mx-loc-" ^ label) ~field:"X" ~occurs:"G" ~count:3
    ~line:(body_start + line) ~col source

(* body_start for loc_ws is 8 + 5 + 7 + 2 + 1 = 23; every slot below
   sits on the second body line with a 4-space continuation, so
   line = body_start + 1, col = 7 + 4. *)
let loc_cases =
  [
    ( "function",
      [ "COMPUTE N = FUNCTION ADD-INTEGER("; "    X, 1)."; "ACCEPT." ] );
    ("call", [ "CALL \"sha256\" USING"; "    X RETURNING B."; "ACCEPT." ]);
    ("display", [ "DISPLAY"; "    X."; "ACCEPT." ]);
    ("goback", [ "GOBACK RETURNING"; "    X." ]);
    ( "inspect",
      [ "INSPECT A TALLYING N FOR ALL"; "    X."; "ACCEPT." ] );
    ( "contains",
      [ "IF A CONTAINS"; "    X ACCEPT ELSE REJECT END-IF." ] );
    ( "matching",
      [
        "EVALUATE MATCHING";
        "    X";
        "WHEN CONSTR 0 () ACCEPT";
        "WHEN OTHER REJECT END-EVALUATE.";
      ] );
    ( "evaluate",
      [ "EVALUATE"; "    X"; "WHEN 7 ACCEPT"; "WHEN OTHER REJECT END-EVALUATE." ]
    );
    ("index", [ "MOVE A("; "    X) TO N."; "ACCEPT." ]);
  ]

(* Single-binding rule (user decision 2026-10-27): X is declared under
   both G and H, so the corresponding-table source leaf is multiply-bound
   and never refused — the statement compiles exactly as base (compile +
   eval parity). A corresponding pair always names a leaf declared in
   both records, so this CBL-62 path only fires for multiply-bound
   names. *)
let test_loc_corresponding _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let ws = loc_ws @ [ "01 H."; "05 X PIC 9." ] in
  let source, _ =
    build ~id:"MX-LOC-CORR" ~ws ~linkage:linkage_unused
      ~body:[ "MOVE CORRESPONDING"; "    G TO H."; "ACCEPT." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"mx-loc-corresponding base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"mx-loc-corresponding head compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"mx-loc-corresponding eval parity" base_eval new_eval

(* Finding 3 triple: bare, qualified and fully-qualified reads through
   the exploded LINKAGE root all refuse (reviewer linkage_root.py). *)
let test_lkroot ~label ~stmt _ =
  let source, body_start =
    build ~id:("MX-LKROOT-" ^ label) ~ws:[ "01 N PIC 9." ]
      ~linkage:linkage_exploded_root ~body:[ stmt; "ACCEPT." ]
  in
  check_cbl62 ~label:("mx-lkroot-" ^ label) ~field:"X" ~occurs:"INPUT-DATA"
    ~count:3 ~line:body_start ~col:12 source

(* Reviewer qualified-ambiguous-false-positive: the scalar direction
   still compiles and reads 8, byte-identically to base. *)
let test_amb_fp _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-AMB-FP"
      ~ws:
        [
          "01 G.";
          "05 X PIC 9 OCCURS 3 TIMES VALUE 7.";
          "05 T.";
          "10 X PIC 9 VALUE 8.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused
      ~body:[ "IF X OF G IS EQUAL TO 8 ACCEPT ELSE REJECT END-IF." ]
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "amb-fp new refuses" (new_rc <> 0);
  assert_bool "amb-fp new CBL-77"
    (str_contains new_out
       "[CBL-77] X is declared twice in record G (X OF G, X OF T); rename one");
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"amb-fp base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"amb-fp base ACCEPTs" 0 base_eval
  (* No compiling twin with this WS: G holds two X, so every
     qualification is still ambiguous by construction (the
     user-approved qualified-still-ambiguous shape). The escape is
     renaming; qualified-single reads stay covered by the qual-shape
     matrix cells, which keep compiling. *)

(* Reviewer redefines-read-table: the scalar alias reads the shared
   storage; both compilers fault the comparison the same way (R3
   evidence: base/head eval rc=6 "Type mismatch"), so this pins rc
   parity, not ACCEPT. *)
(* R5 finding 2 (REVISE-1): a full-width REDEFINES alias of a table
   carries the table — the old base-compiles-plus-runtime-fault parity
   pin becomes the decided CBL-62 refusal, naming the base OCCURS
   item. The staging baseline still compiles and faults at run time
   (evaluate 6), proving the contrast the rule order decides: a
   working program without an unsubscripted table reference keeps its
   output; an unsubscripted table read is a located compile error. *)
let test_redefines_table _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let body = [ "IF X IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ] in
  let source, body_start =
    build ~id:"MX-REDEF-TABLE"
      ~ws:
        [
          "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 X REDEFINES A PIC 9.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused ~body
  in
  let off, col = find_slot body "X" in
  check_cbl62 ~label:"mx-redefines-table" ~field:"X" ~occurs:"A" ~count:3
    ~line:(body_start + off) ~col source;
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"redefines-table base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"redefines-table base faults at run time" 6 base_eval;
  (* The new CLI refuses from its own seat as well (in addition to
     the in-process pin above). *)
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "redefines-table new refuses" (new_rc <> 0);
  assert_bool "redefines-table new CBL-62" (str_contains new_out "[CBL-62]")

(* R5 finding 1 (REVISE-0): the SELECT wrapper binds SLX around the
   body, shadowing the same-named WS table — the read uses the SELECT
   scalar, so no CBL-62 fires on either compiler, and both ACCEPT
   with byte-identical UPLC. *)
let test_r5_select_shadow _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build_select ~id:"MX-R5-SELSHADOW"
      ~ws:
        [
          "01 SLX PIC X(2) OCCURS 3 TIMES VALUE \"ZZ\".";
          "01 B PIC X(2).";
        ]
      ~select:
        [
          "ON-CHAIN-IO SECTION.";
          "REFERENCE-SCRIPT-CONTROL.";
          "SELECT SLX ASSIGN TO KEY-HASH \"4142\".";
        ]
      ~linkage:linkage_unused
      ~body:
        [
          "MOVE FUNCTION UN-B-DATA(SLX) TO B.";
          "IF FUNCTION EQUALS-BYTES(B, \"AB\") ACCEPT ELSE REJECT END-IF.";
        ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r5 selshadow base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r5 selshadow base ACCEPTs" 0 base_eval;
  let new_rc, new_out = cli_compile_o1_sw new_exe source in
  assert_equal ~msg:"r5 selshadow new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"r5 selshadow new ACCEPTs" 0 new_eval;
  let sw_dn_rc, sw_dn_out =
    cli_compile_o1_sw ~no_datumnone:true new_exe source
  in
  assert_equal ~msg:"r5 selshadow switched compiles" 0 sw_dn_rc;
  check_uplc_digest_pins ~label:"r5-selshadow" ~base_uplc:base_out
  ~head_uplc:sw_dn_out

(* R5 finding 1, whole positions: a SELECT-shadowed table at DISPLAY
   and whole-list FUNCTION positions reads the SELECT scalar on both
   compilers — ACCEPT with byte-identical UPLC. *)
let test_r5_select_whole _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build_select ~id:"MX-R5-SELWHOLE"
      ~ws:
        [
          "01 SLX PIC X(2) OCCURS 3 TIMES VALUE \"ZZ\".";
          "01 B PIC X(2).";
          "01 D USAGE DATA.";
        ]
      ~select:
        [
          "ON-CHAIN-IO SECTION.";
          "REFERENCE-SCRIPT-CONTROL.";
          "SELECT SLX ASSIGN TO KEY-HASH \"4142\".";
        ]
      ~linkage:linkage_unused
      ~body:
        [
          "DISPLAY SLX.";
          "MOVE FUNCTION SERIALISE-DATA(SLX) TO D.";
          "ACCEPT.";
        ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r5 selwhole base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r5 selwhole base ACCEPTs" 0 base_eval;
  let new_rc, new_out = cli_compile_o1_sw new_exe source in
  assert_equal ~msg:"r5 selwhole new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"r5 selwhole new ACCEPTs" 0 new_eval;
  let sw_dn_rc, sw_dn_out =
    cli_compile_o1_sw ~no_datumnone:true new_exe source
  in
  assert_equal ~msg:"r5 selwhole switched compiles" 0 sw_dn_rc;
  check_uplc_digest_pins ~label:"r5-selwhole" ~base_uplc:base_out
  ~head_uplc:sw_dn_out

(* R5 finding 2, wide alias (new.py alias-table-wide): the 3-digit
   window covers the whole 1-digit base field, so the term is the
   base list and the element read carries the table — CBL-62 naming
   the base OCCURS item. Staging still compiles and faults (evaluate
   6). *)
let test_r5_alias_wide _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let body = [ "COMPUTE N = FUNCTION ADD-INTEGER(X, 1)."; "IF N = 8 ACCEPT ELSE REJECT END-IF." ] in
  let source, body_start =
    build ~id:"MX-R5-ALIASWIDE"
      ~ws:
        [
          "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 X REDEFINES A PIC 9(3).";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused ~body
  in
  let off, col = find_slot body "X" in
  check_cbl62 ~label:"mx-r5-aliaswide" ~field:"X" ~occurs:"A" ~count:3
    ~line:(body_start + off) ~col source;
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r5 aliaswide base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r5 aliaswide base faults at run time" 6 base_eval;
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r5 aliaswide new refuses" (new_rc <> 0);
  assert_bool "r5 aliaswide new CBL-62" (str_contains new_out "[CBL-62]")

(* R5 finding 2, identity alias (new.py alias-table-identity): the
   1-digit window is the whole base field — same decided refusal,
   same staging fault. *)
let test_r5_alias_identity _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let body = [ "COMPUTE N = FUNCTION ADD-INTEGER(X, 1)."; "IF N = 8 ACCEPT ELSE REJECT END-IF." ] in
  let source, body_start =
    build ~id:"MX-R5-ALIASIDENT"
      ~ws:
        [
          "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 X REDEFINES A PIC 9.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused ~body
  in
  let off, col = find_slot body "X" in
  check_cbl62 ~label:"mx-r5-aliasident" ~field:"X" ~occurs:"A" ~count:3
    ~line:(body_start + off) ~col source;
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r5 aliasident base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r5 aliasident base faults at run time" 6 base_eval;
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r5 aliasident new refuses" (new_rc <> 0);
  assert_bool "r5 aliasident new CBL-62" (str_contains new_out "[CBL-62]")

(* R5 new.py pattern-in-loop: a working program whose loop threads an
   arm-bound table name — both compilers compile and ACCEPT (no new
   refusal); UPLC bytes differ across the lane generations, so only
   compile and evaluate parity is pinned here. *)
let test_r5_pattern_in_loop _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  (* The reviewer's linkage/datum: D is a USAGE DATA ScriptInfo
     field and the datum carries Constr 0 [Constr 0 [I 8]]. *)
  let linkage_d =
    [
      "LINKAGE SECTION.";
      "01 SCRIPT-CONTEXT.";
      "05 FILLER PIC X(1).";
      "05 FILLER PIC X(1).";
      "05 SCRIPT-INFO.";
      "10 INPUT-DATA.";
      "15 D USAGE DATA.";
    ]
  in
  let arg = spending_arg "Constr 0 [Constr 0 [I 8]]" in
  let source, _ =
    build ~id:"MX-R5-PATLOOP"
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 I PIC 9." ]
      ~linkage:linkage_d
      ~body:
        [
          "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
          "EVALUATE MATCHING D";
          "WHEN CONSTR 0 (X)";
          "IF X = 8 ACCEPT ELSE REJECT END-IF";
          "WHEN OTHER REJECT END-EVALUATE";
          "END-PERFORM.";
          "ACCEPT.";
        ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r5 patloop base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out arg in
  assert_equal ~msg:"r5 patloop base ACCEPTs" 0 base_eval;
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"r5 patloop new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out arg in
  assert_equal ~msg:"r5 patloop new ACCEPTs" 0 new_eval

(* R6 finding 1 (REVISE-0): a pattern binder inside a PERFORM loop. The
   arm binds X (a WS table subordinate) and the arm body both reads
   and writes X through the shadow. The single-binding rule exempts X
   (declared once, bound once by the arm): both compilers compile and
   ACCEPT with the same value. *)
let test_r6_pattern_read_in_loop _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let linkage_d =
    [
      "LINKAGE SECTION.";
      "01 SCRIPT-CONTEXT.";
      "05 FILLER PIC X(1).";
      "05 FILLER PIC X(1).";
      "05 SCRIPT-INFO.";
      "10 INPUT-DATA.";
      "15 D USAGE DATA.";
    ]
  in
  let arg = spending_arg "Constr 0 [Constr 0 [I 8]]" in
  let source, _ =
    build ~id:"MX-R6-PATREADLOOP"
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 I PIC 9." ]
      ~linkage:linkage_d
      ~body:
        [
          "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
          "EVALUATE MATCHING D";
          "WHEN CONSTR 0 (X)";
          "IF X = 8 CONTINUE ELSE REJECT END-IF";
          "MOVE 9 TO X";
          "IF X = 9 ACCEPT ELSE REJECT END-IF";
          "WHEN OTHER REJECT END-EVALUATE";
          "END-PERFORM.";
          "ACCEPT.";
        ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r6 patreadloop base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out arg in
  assert_equal ~msg:"r6 patreadloop base ACCEPTs" 0 base_eval;
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"r6 patreadloop new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out arg in
  assert_equal ~msg:"r6 patreadloop new ACCEPTs" 0 new_eval;
  assert_equal ~msg:"r6 patreadloop value parity" base_eval new_eval

(* R6 finding 2 (REVISE-1): a duplicate WS name. `05 X` under
   `REC REDEFINES BASE-N` shadows nothing: the `01 X OCCURS 3` table
   shares the spelling, so X is multiply-bound and CBL-62 never fires
   for it. Source and destination MOVEs compile and ACCEPT as base. *)
let test_r6_flat_alias_move_source _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-R6-FLATALIASSRC"
      ~ws:
        [
          "01 BASE-N PIC 9 VALUE 8.";
          "01 REC REDEFINES BASE-N.";
          "05 X PIC 9.";
          "01 X PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9.";
        ]
      ~linkage:linkage_unused
      ~body:[ "MOVE X TO N."; "IF N = 8 ACCEPT ELSE REJECT END-IF." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r6 flataliassrc base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r6 flataliassrc base ACCEPTs" 0 base_eval;
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r6 flataliassrc new refuses" (new_rc <> 0);
  assert_bool "r6 flataliassrc new CBL-77"
    (str_contains new_out
       "[CBL-77] X is also declared as a group-REDEFINES item (X OF REC); rename one");
  (* Rename twin (table X to Y): the alias MOVE reads 8 — compiles
     and ACCEPTs exactly as base did. *)
  let qsource, _ =
    build ~id:"MX-R6-FLATALIASSRC-Q"
      ~ws:
        [ "01 BASE-N PIC 9 VALUE 8.";
          "01 REC REDEFINES BASE-N.";
          "05 X PIC 9.";
          "01 Y PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9." ]
      ~linkage:linkage_unused
      ~body:[ "MOVE X TO N."; "IF N = 8 ACCEPT ELSE REJECT END-IF." ]
  in
  let q_rc, q_out = cli_compile_o1 new_exe qsource in
  assert_equal ~msg:"r6 flataliassrc twin compiles" 0 q_rc;
  let q_eval, _ = eval_uplc q_out unused_datum_arg in
  assert_equal ~msg:"r6 flataliassrc twin ACCEPTs" 0 q_eval;
  assert_equal ~msg:"r6 flataliassrc value parity" base_eval q_eval

let test_r6_flat_alias_move_dest _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-R6-FLATALIASDST"
      ~ws:
        [
          "01 BASE-N PIC 9 VALUE 8.";
          "01 REC REDEFINES BASE-N.";
          "05 X PIC 9.";
          "01 X PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9.";
        ]
      ~linkage:linkage_unused
      ~body:[ "MOVE 9 TO X."; "IF X = 9 ACCEPT ELSE REJECT END-IF." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r6 flatliasdst base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r6 flatliasdst base ACCEPTs" 0 base_eval;
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r6 flatliasdst new refuses" (new_rc <> 0);
  assert_bool "r6 flatliasdst new CBL-77"
    (str_contains new_out
       "[CBL-77] X is also declared as a group-REDEFINES item (X OF REC); rename one");
  (* Rename twin (table X to Y): the alias write/read round-trips 9
     — compiles and ACCEPTs exactly as base did. *)
  let qsource, _ =
    build ~id:"MX-R6-FLATALIASDST-Q"
      ~ws:
        [ "01 BASE-N PIC 9 VALUE 8.";
          "01 REC REDEFINES BASE-N.";
          "05 X PIC 9.";
          "01 Y PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9." ]
      ~linkage:linkage_unused
      ~body:[ "MOVE 9 TO X."; "IF X = 9 ACCEPT ELSE REJECT END-IF." ]
  in
  let q_rc, q_out = cli_compile_o1 new_exe qsource in
  assert_equal ~msg:"r6 flatliasdst twin compiles" 0 q_rc;
  let q_eval, _ = eval_uplc q_out unused_datum_arg in
  assert_equal ~msg:"r6 flatliasdst twin ACCEPTs" 0 q_eval;
  assert_equal ~msg:"r6 flatliasdst value parity" base_eval q_eval

(* R10 single-binding rule: SELECT-shadowed reads inside a PERFORM loop
   that mutates the shadow name. SLX is declared once (WS table) and
   bound once (SELECT): the loop accumulator carries the SELECT scalar,
   and the name is multiply-bound anyway — every SELECT form compiles
   on both with identical evaluation (rc parity; ACCEPT where the
   SELECT value cooperates with the default datum). *)
let test_r10_select_in_loop _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let shapes =
    [ shape_sel_keyhash; shape_sel_scripthash; shape_sel_assetname;
      shape_sel_policyid; shape_sel_datumhash; shape_sel_data;
      shape_sel_utxo; shape_sel_refinput ]
  in
  List.iter
    (fun sh ->
      let label = "r10 selloop " ^ sh.sname in
      let source, _ =
        build_select ~id:("MX-R10-SELLOOP-" ^ sh.sname)
          ~ws:(sh.ws @ [ "01 I PIC 9." ]) ~linkage:sh.linkage
          ~select:sh.select
          ~body:
            [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
              "MOVE 9 TO SLX";
              "IF SLX = 9 CONTINUE ELSE REJECT END-IF";
              "END-PERFORM.";
              "IF SLX = 9 ACCEPT ELSE REJECT END-IF." ]
      in
      let base_rc, base_out = cli_compile_o1 base_exe source in
      assert_equal ~msg:(label ^ " base compiles") 0 base_rc;
      let base_eval, _ = eval_uplc base_out unused_datum_arg in
      let new_rc, new_out = cli_compile_o1 new_exe source in
      assert_equal ~msg:(label ^ " new compiles") 0 new_rc;
      let historical = if List.mem sh.sname ["sel-utxo"; "sel-refinput"] then 6 else 0 in
      assert_equal ~msg:(label ^ " base verdict") historical base_eval;
      if sh.sname = "sel-refinput" then begin
        (* SELECT still requires a matching inline datum. A successful
           local MOVE cannot supply a missing ledger reference. *)
        let rc, out = eval_uplc new_out unused_datum_arg in
        assert_equal ~msg:out 6 rc;
        assert_bool out (str_contains out "Evaluation error: Encountered error term");
        let input =
          "Constr 0 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [Constr 1 [B #"
          ^ String.make 56 '0'
          ^ "], Constr 1 []], Map [], Constr 2 [I 42], Constr 1 []]]"
        in
        let txinfo =
          Str.replace_first (Str.regexp_string "List [], List []")
            ("List [], List [" ^ input ^ "]") txinfo
        in
        check_unit ~label ~uplc:new_out
          ~arg:(spending_arg ~txinfo "Constr 0 [Constr 0 [I 0]]")
      end else check_unit ~label ~uplc:new_out ~arg:unused_datum_arg)
    shapes

(* R10 single-binding rule: a SELECT name declared twice in WS (table
   plus scalar) is multiply-bound: compiles on both with identical
   evaluation on every SELECT form (rc parity). *)
let test_r10_select_duplicate _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let shapes =
    [ shape_sel_keyhash; shape_sel_scripthash; shape_sel_assetname;
      shape_sel_policyid; shape_sel_datumhash; shape_sel_data;
      shape_sel_utxo; shape_sel_refinput ]
  in
  List.iter
    (fun sh ->
      let label = "r10 seldup " ^ sh.sname in
      let source, _ =
        build_select ~id:("MX-R10-SELDUP-" ^ sh.sname)
          ~ws:(sh.ws @ [ "01 G."; "05 SLX PIC 9." ]) ~linkage:sh.linkage
          ~select:sh.select
          ~body:[ "DISPLAY SLX."; "ACCEPT." ]
      in
      let base_rc, base_out = cli_compile_o1 base_exe source in
      assert_equal ~msg:(label ^ " base compiles") 0 base_rc;
      let base_eval, _ = eval_uplc base_out unused_datum_arg in
      let new_rc, new_out = cli_compile_o1 new_exe source in
      assert_equal ~msg:(label ^ " new compiles") 0 new_rc;
      let new_eval, _ = eval_uplc new_out unused_datum_arg in
      assert_equal ~msg:(label ^ " eval parity") base_eval new_eval;
      assert_equal ~msg:(label ^ " value parity") base_eval new_eval)
    shapes

(* R10 single-binding rule: a pattern binder whose name is declared
   twice in WS, read and written through the arm shadow inside a loop
   that mutates it. Three bindings (two declarations plus the arm):
   compiles on both with identical evaluation (rc parity; the
   loop-mutated arm write faults identically on both). *)
let test_r10_pattern_duplicate_in_loop _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let linkage_d =
    [ "LINKAGE SECTION.";
      "01 SCRIPT-CONTEXT.";
      "05 FILLER PIC X(1).";
      "05 FILLER PIC X(1).";
      "05 SCRIPT-INFO.";
      "10 INPUT-DATA.";
      "15 D USAGE DATA." ]
  in
  let arg = spending_arg "Constr 0 [Constr 0 [I 8]]" in
  let source, _ =
    build ~id:"MX-R10-PATDUPLOOP"
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 X PIC 9.";
          "01 I PIC 9." ]
      ~linkage:linkage_d
      ~body:
        [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
          "EVALUATE MATCHING D";
          "WHEN CONSTR 0 (X)";
          "IF X = 8 CONTINUE ELSE REJECT END-IF";
          "MOVE 9 TO X";
          "IF X = 9 ACCEPT ELSE REJECT END-IF";
          "WHEN OTHER REJECT END-EVALUATE";
          "END-PERFORM.";
          "ACCEPT." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r10 patduploop base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out arg in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"r10 patduploop new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out arg in
  assert_equal ~msg:"r10 patduploop eval parity" base_eval new_eval

(* R10 single-binding positive guard: a full-width REDEFINES alias
   declared ONCE, written through a loop that mutates it. The loop
   accumulator carries the same table value, so the name stays
   single-binding and CBL-62 still fires; staging (no CBL-62)
   compiles. *)
let test_r10_redefines_single_in_loop _ =
  let _new_exe = require_cli () in
  let base_exe = require_base () in
  let body =
    [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
      "MOVE 9 TO X";
      "END-PERFORM.";
      "ACCEPT." ]
  in
  let source, body_start =
    build ~id:"MX-R10-REDSINGLELOOP"
      ~ws:
        [ "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 X REDEFINES A PIC 9(3)."; "01 I PIC 9." ]
      ~linkage:linkage_unused ~body
  in
  let off, col = find_slot body "X" in
  check_cbl62 ~label:"mx-r10-redsingleloop" ~field:"X" ~occurs:"A"
    ~count:3 ~line:(body_start + off) ~col source;
  let base_rc, _ = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r10 redsingleloop base compiles" 0 base_rc

(* R10 single-binding rule: a duplicate-declared name read and written
   inside a loop that mutates it. X is declared twice, so the
   accumulator's table kind is filtered: compiles on both with
   identical evaluation (rc parity; the loop write faults identically
   on both). *)
let test_r10_duplicate_in_loop _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-R10-DUPLOOP"
      ~ws:
        [ "01 BASE-N PIC 9 VALUE 8."; "01 REC REDEFINES BASE-N.";
          "05 X PIC 9."; "01 X PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9."; "01 I PIC 9." ]
      ~linkage:linkage_unused
      ~body:
        [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
          "MOVE 9 TO X";
          "END-PERFORM.";
          "IF X = 9 ACCEPT ELSE REJECT END-IF." ]
  in
  let base_rc, _base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r10 duploop base compiles" 0 base_rc;
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r10 duploop new refuses" (new_rc <> 0);
  assert_bool "r10 duploop new CBL-77"
    (str_contains new_out
       "[CBL-77] X is also declared as a group-REDEFINES item (X OF REC); rename one");
  (* Rename twin (table X to Y): the alias loop write/read compiles
     on both but faults at run time on both (the alias write/read
     round-trip faults, as the twin probes showed) — base-identical,
     out of lane scope. Pin parity. *)
  let qsource, _ =
    build ~id:"MX-R10-DUPLOOP-Q"
      ~ws:
        [ "01 BASE-N PIC 9 VALUE 8.";
          "01 REC REDEFINES BASE-N.";
          "05 X PIC 9.";
          "01 Y PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9.";
          "01 I PIC 9." ]
      ~linkage:linkage_unused
      ~body:
        [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
          "MOVE 9 TO X";
          "END-PERFORM.";
          "IF X = 9 ACCEPT ELSE REJECT END-IF." ]
  in
  let q_base_rc, q_base_out = cli_compile_o1 base_exe qsource in
  assert_equal ~msg:"r10 duploop twin base compiles" 0 q_base_rc;
  let q_base_eval, _ = eval_uplc q_base_out unused_datum_arg in
  let q_rc, q_out = cli_compile_o1 new_exe qsource in
  assert_equal ~msg:"r10 duploop twin compiles" 0 q_rc;
  assert_equal ~msg:"r10 duploop historical loop fault" 6 q_base_eval;
  check_unit ~label:"r10 duploop updated value" ~uplc:q_out ~arg:unused_datum_arg

(* R10 single-binding rule: a SEARCH binder whose name is a WS table
   subordinate, read inside a loop that also mutates it. The VARYING
   index and the declaration make X multiply-bound, and the loop
   accumulator's table kind is filtered: compiles on both with
   identical evaluation (rc parity). *)
let test_r10_search_in_loop _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-R10-SEARCHLOOP"
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0."; "01 I PIC 9." ]
      ~linkage:linkage_unused
      ~body:
        [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
          "SEARCH G VARYING X WHEN X(1) IS EQUAL TO 7 MOVE 1 TO N \
           END-SEARCH";
          "MOVE 9 TO X";
          "END-PERFORM.";
          "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r10 searchloop base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"r10 searchloop new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"r10 searchloop eval parity" base_eval new_eval

(* R10 single-binding rule: a SEARCH binder whose name is declared
   twice in WS. Three bindings for X: compiles on both with identical
   evaluation (rc parity). *)
let test_r10_search_duplicate _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-R10-SEARCHDUP"
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 X PIC 9.";
          "01 N PIC 9 VALUE 0." ]
      ~linkage:linkage_unused
      ~body:
        [ "SEARCH G VARYING X WHEN X(1) IS EQUAL TO 7 MOVE 1 TO N \
           END-SEARCH.";
          "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r10 searchdup base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"r10 searchdup new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"r10 searchdup eval parity" base_eval new_eval

(* R10 single-binding rule (lane 39): MAP key/value binders. K is a
   WS table subordinate (loop) and, in the second program, also
   declared as a top-level scalar. The outer declared write to the
   duplicate K is CBL-77 (user decision 2026-10-30 supersedes the
   lane-29 single-binding rule); the MAP binders
   themselves stay exempt. The rename twin keeps the binder loop
   compiling with identical evaluation. *)
let test_r10_map_binder_variants _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let ws_of extra =
    [ "01 G OCCURS 3 TIMES."; "05 K PIC X(28)."; "01 N PIC 9 VALUE 0.";
      "01 I PIC 9."; "01 M MAP-OF BYTESTRING TO INTEGER." ]
    @ extra
  in
  (* Lane 36 round 4: the setup MOVE literal is exact-width for
     K (PIC X(28)) so lane-36 CBL-68 stays silent; the map-binder
     loop both variants exercise is unchanged. *)
  let body =
    [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
      "MOVE \"K---------------------------\" TO K";
      "PERFORM VARYING K, V IN M CONTINUE END-PERFORM";
      "END-PERFORM.";
      "ACCEPT." ]
  in
  List.iter
    (fun (tag, extra) ->
      let label = "r10 mapbind " ^ tag in
      let source, _ =
        build ~id:("MX-R10-MAPBIND-" ^ tag) ~ws:(ws_of extra)
          ~linkage:linkage_unused ~body
      in
      let base_rc, base_out = cli_compile_o1 base_exe source in
      assert_equal ~msg:(label ^ " base compiles") 0 base_rc;
      let base_eval, _ = eval_uplc base_out unused_datum_arg in
      let new_rc, new_out = cli_compile_o1 new_exe source in
      assert_equal ~msg:(label ^ " new compiles") 0 new_rc;
      let new_eval, _ = eval_uplc new_out unused_datum_arg in
      assert_equal ~msg:(label ^ " eval parity") base_eval new_eval)
    [ ("loop", []) ];
  (* Duplicate-K program: the outer MOVE is a declared write to an
     ambiguous name — CBL-77. *)
  let dup_source, _ =
    build ~id:"MX-R10-MAPBIND-dup" ~ws:(ws_of [ "01 K PIC X(28)." ])
      ~linkage:linkage_unused ~body
  in
  let dup_base_rc, dup_base_out = cli_compile_o1 base_exe dup_source in
  assert_equal ~msg:"r10 mapbind dup base compiles" 0 dup_base_rc;
  let _ = dup_base_out in
  let dup_new_rc, dup_new_out = cli_compile_o1 new_exe dup_source in
  assert_bool "r10 mapbind dup new refuses" (dup_new_rc <> 0);
  assert_bool "r10 mapbind dup new CBL-77"
    (str_contains dup_new_out
       "[CBL-77] K is ambiguous (K OF G, K); qualify it");
  (* Rename twin (table K to J): the MAP binder loop compiles and
     evaluates exactly as base did. *)
  let twin_ws =
    [ "01 G OCCURS 3 TIMES."; "05 J PIC X(28)."; "01 N PIC 9 VALUE 0.";
      "01 I PIC 9."; "01 M MAP-OF BYTESTRING TO INTEGER.";
      "01 K PIC X(28)." ]
  in
  let twin_body =
    [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
      "MOVE \"K---------------------------\" TO K";
      "PERFORM VARYING K, V IN M CONTINUE END-PERFORM";
      "END-PERFORM.";
      "ACCEPT." ]
  in
  let twin_source, _ =
    build ~id:"MX-R10-MAPBIND-twin" ~ws:twin_ws
      ~linkage:linkage_unused ~body:twin_body
  in
  let twin_base_rc, twin_base_out =
    cli_compile_o1 base_exe twin_source
  in
  assert_equal ~msg:"r10 mapbind twin base compiles" 0 twin_base_rc;
  let twin_base_eval, _ = eval_uplc twin_base_out unused_datum_arg in
  let twin_rc, twin_out = cli_compile_o1 new_exe twin_source in
  assert_equal ~msg:"r10 mapbind twin compiles" 0 twin_rc;
  let twin_eval, _ = eval_uplc twin_out unused_datum_arg in
  assert_equal ~msg:"r10 mapbind twin eval parity" twin_base_eval
    twin_eval

(* R11 single-binding rule (controller decision on R7 F2/F3): the
   "potential function params" heuristic is deleted. Threaded
   function-paragraph parameters carry the SAME item's value (like
   PERFORM VARYING accumulators), so a single-binding table field read
   inside a function-paragraph refuses CBL-62 exactly as when pasted.
   Formation is forced by prefixing the HEAD compile command with
   CABOL_DEBUG_PERFORM_CALL_BUDGET=0 (the base compile is untouched,
   so no process environment leaks between tests). *)
let cli_compile_opt_copybook_zero_budget exe source ~copy_name ~copy_content =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "cbl62inv_%d_%d" (Unix.getpid ())
         (Random.bits () land 0xFFFFFF))
  in
  Unix.mkdir dir 0o700;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "prog.cabol") with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir copy_name) with Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let src_path = Filename.concat dir "prog.cabol" in
      let oc = open_out_bin src_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let cp = open_out_bin (Filename.concat dir copy_name) in
      Fun.protect
        ~finally:(fun () -> close_out_noerr cp)
        (fun () -> output_string cp copy_content);
      let uplc_path = Filename.temp_file "cbl62mx_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let out_path = Filename.temp_file "reg_cbl62mx_cli_" ".out" in
          Fun.protect
            ~finally:(fun () ->
              try Sys.remove out_path with Sys_error _ -> ())
            (fun () ->
              let cmd =
                String.concat " "
                  ( "CABOL_DEBUG_PERFORM_CALL_BUDGET=0"
                    :: Filename.quote exe
                    :: List.map Filename.quote
                         [ "compile"; src_path; "-O"; "1"; "-o"; uplc_path ]
                  @ [ ">"; Filename.quote out_path; "2>&1" ] )
              in
              let status = Sys.command cmd in
              if status = 0 then (status, read_file uplc_path)
              else (status, read_file out_path))))

let cli_compile_o1_zero_budget exe source =
  let path = write_temp_cabol ~label:"cbl62mx" source in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let uplc_path = Filename.temp_file "cbl62mx_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let out_path = Filename.temp_file "reg_cbl62mx_cli_" ".out" in
          Fun.protect
            ~finally:(fun () ->
              try Sys.remove out_path with Sys_error _ -> ())
            (fun () ->
              let cmd =
                String.concat " "
                  ( "CABOL_DEBUG_PERFORM_CALL_BUDGET=0"
                    :: Filename.quote exe
                    :: List.map Filename.quote
                         [ "compile"; path; "-O"; "1"; "-o"; uplc_path ]
                  @ [ ">"; Filename.quote out_path; "2>&1" ] )
              in
              let status = Sys.command cmd in
              if status = 0 then (status, read_file uplc_path)
              else (status, read_file out_path))))

(* R11 single-binding rule (R7 F2): HELPER is PERFORMed twice and X
   has one binding, so the read refuses CBL-62 at the default budget
   (pasted) and with the function formed (zero budget) alike. Base
   compiles and ACCEPTs. *)
let test_r10_function_param_forced _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source =
    build_paras ~id:"MX-R10-FNPARAM" ~linkage:linkage_unused ~select:[]
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 N PIC 9." ]
      ~using:None ~paras:
        [ ( "MAIN-LOGIC",
            [ "PERFORM HELPER."; "PERFORM HELPER.";
              "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF." ] );
          ( "HELPER",
            [ "IF X IS EQUAL TO 7 MOVE 1 TO N ELSE MOVE 0 TO N END-IF." ] )
        ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r10 fnparam base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r10 fnparam base ACCEPTs" 0 base_eval;
  check_cbl62 ~label:"mx-r10-fnparam" ~field:"X" ~occurs:"G" ~count:3
    ~line:25 ~col:10 source;
  let new_rc_d, new_out_d = cli_compile_default new_exe source in
  assert_equal ~msg:"r10 fnparam default refuses" 1 new_rc_d;
  assert_bool "r10 fnparam default CBL-62"
    (str_contains new_out_d "[CBL-62] X is a table field (G OCCURS 3)");
  let new_rc, new_out = cli_compile_o1_zero_budget new_exe source in
  assert_equal ~msg:"r10 fnparam zero-budget refuses" 1 new_rc;
  assert_bool "r10 fnparam zero-budget CBL-62"
    (str_contains new_out "[CBL-62] X is a table field (G OCCURS 3)")

(* R11 single-binding rule (R7 F2/F3): the helper loops over the
   single-binding X. Pasted or formed, the read refuses CBL-62. Base
   compiles and ACCEPTs. *)
let test_r10_function_param_loop _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source =
    build_paras ~id:"MX-R10-FNPARAMLOOP" ~linkage:linkage_unused
      ~select:[]
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7.";
          "01 I PIC 9." ]
      ~using:None ~paras:
        [ ( "MAIN-LOGIC",
            [ "PERFORM HELPER."; "PERFORM HELPER."; "ACCEPT." ] );
          ( "HELPER",
            [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
              "IF X IS EQUAL TO 7 CONTINUE ELSE REJECT END-IF";
              "END-PERFORM." ] ) ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r10 fnparamloop base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r10 fnparamloop base ACCEPTs" 0 base_eval;
  check_cbl62 ~label:"mx-r10-fnparamloop" ~field:"X" ~occurs:"G" ~count:3
    ~line:26 ~col:10 source;
  let new_rc_d, new_out_d = cli_compile_default new_exe source in
  assert_equal ~msg:"r10 fnparamloop default refuses" 1 new_rc_d;
  assert_bool "r10 fnparamloop default CBL-62"
    (str_contains new_out_d "[CBL-62] X is a table field (G OCCURS 3)");
  let new_rc, new_out = cli_compile_o1_zero_budget new_exe source in
  assert_equal ~msg:"r10 fnparamloop zero-budget refuses" 1 new_rc;
  assert_bool "r10 fnparamloop zero-budget CBL-62"
    (str_contains new_out "[CBL-62] X is a table field (G OCCURS 3)")

(* R11 single-binding rule (R7 F3): MAIN performs AA twice; AA -> BB
   -> CC reads the single-binding X. Pasted or formed, the CC read
   refuses CBL-62 at the CC line, at default and zero budgets alike.
   Base compiles and ACCEPTs. *)
let test_r10_function_two_hop _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source =
    build_paras ~id:"MX-R10-FNTWOHOP" ~linkage:linkage_unused ~select:[]
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 N PIC 9." ]
      ~using:None ~paras:
        [ ( "MAIN-LOGIC",
            [ "PERFORM AA."; "PERFORM AA.";
              "IF N = 8 ACCEPT ELSE REJECT END-IF." ] );
          ("AA", [ "PERFORM BB." ]);
          ("BB", [ "PERFORM CC." ]);
          ("CC", [ "COMPUTE N = X + 1." ]) ]
  in
  let lines = String.split_on_char '\n' source in
  let cc_line =
    let rec go i = function
      | [] -> assert_failure "two-hop CC read missing"
      | l :: ls ->
          if str_contains l "COMPUTE N = X" then (i, l) else go (i + 1) ls
    in
    go 1 lines
  in
  let line_no, cc_text = cc_line in
  let col_no = String.index cc_text 'X' in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r10 fntwohop base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r10 fntwohop base ACCEPTs" 0 base_eval;
  check_cbl62 ~label:"mx-r10-fntwohop" ~field:"X" ~occurs:"G" ~count:3
    ~line:line_no ~col:col_no source;
  let new_rc_d, new_out_d = cli_compile_default new_exe source in
  assert_equal ~msg:"r10 fntwohop default refuses" 1 new_rc_d;
  assert_bool "r10 fntwohop default CBL-62 at CC read"
    (str_contains new_out_d "[CBL-62] X is a table field (G OCCURS 3)");
  let new_rc, new_out = cli_compile_o1_zero_budget new_exe source in
  assert_equal ~msg:"r10 fntwohop zero-budget refuses" 1 new_rc;
  assert_bool "r10 fntwohop zero-budget CBL-62 at CC read"
    (str_contains new_out "[CBL-62] X is a table field (G OCCURS 3)")

(* R11 single-binding rule (R7 F1): X is declared under both G and H,
   so it is exempt everywhere, including inside the twice-PERFORMed
   (forced-function) helper: HEAD compiles and evaluates exactly as
   base (the F1 base binding closes the old G1 term gap, so the HEAD
   evaluation assert holds now). *)
let test_r10_function_param_duplicate _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source =
    build_paras ~id:"MX-R10-FNPARAMDUP" ~linkage:linkage_unused
      ~select:[]
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7.";
          "01 H OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7.";
          "01 N PIC 9." ]
      ~using:None ~paras:
        [ ( "MAIN-LOGIC",
            [ "PERFORM HELPER."; "PERFORM HELPER.";
              "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF." ] );
          ( "HELPER",
            [ "IF X IS EQUAL TO 7 MOVE 1 TO N ELSE MOVE 0 TO N END-IF." ] )
        ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r10 fnparamdup base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r10 fnparamdup base ACCEPTs" 0 base_eval;
  let new_rc, new_out = cli_compile_o1_zero_budget new_exe source in
  assert_bool "r10 fnparamdup new refuses" (new_rc <> 0);
  assert_bool "r10 fnparamdup new CBL-77"
    (str_contains new_out
       "[CBL-77] X is ambiguous (X OF G, X OF H); qualify it");
  (* Qualified twin (X OF G in the helper): the forced-function read
     compiles and ACCEPTs exactly as base did. *)
  let qsource =
    build_paras ~id:"MX-R10-FNPARAMDUP-Q" ~linkage:linkage_unused
      ~select:[]
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7.";
          "01 H OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7.";
          "01 N PIC 9." ]
      ~using:None ~paras:
        [ ( "MAIN-LOGIC",
            [ "PERFORM HELPER."; "PERFORM HELPER.";
              "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF." ] );
          ( "HELPER",
            [ "IF X OF G IS EQUAL TO 7 MOVE 1 TO N ELSE MOVE 0 TO N END-IF." ]
          ) ]
  in
  let q_rc, q_out = cli_compile_o1_zero_budget new_exe qsource in
  assert_equal ~msg:"r10 fnparamdup twin compiles" 0 q_rc;
  check_accept ~label:"mx-r10-fnparamdup-q" ~uplc:q_out
    ~arg:unused_datum_arg;
  let q_eval, _ = eval_uplc q_out unused_datum_arg in
  assert_equal ~msg:"r10 fnparamdup twin pluc rc" base_eval q_eval

(* R10 single-binding positive guard: a single-binding table read in a
   helper that is PERFORMed ONCE (pasted, never a function parameter)
   still refuses CBL-62; staging (no CBL-62) compiles. *)
let test_r10_function_single_positive _ =
  let _new_exe = require_cli () in
  let base_exe = require_base () in
  let source =
    build_paras ~id:"MX-R10-FNSINGLE" ~linkage:linkage_unused ~select:[]
      ~ws:[ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 N PIC 9." ]
      ~using:None ~paras:
        [ ( "MAIN-LOGIC",
            [ "PERFORM HELPER.";
              "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF." ] );
          ( "HELPER",
            [ "IF X IS EQUAL TO 7 MOVE 1 TO N ELSE MOVE 0 TO N END-IF." ] )
        ]
  in
  check_cbl62 ~label:"mx-r10-fnsingle" ~field:"X" ~occurs:"G" ~count:3
    ~line:24 ~col:10 source;
  let base_rc, _ = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r10 fnsingle base compiles" 0 base_rc

(* R5 whole positions of a full-width table alias: DISPLAY traces the
   whole base list (ACCEPT, byte-identical); a whole-list FUNCTION
   argument faults identically on both compilers (parity) — the alias
   is the base term, so whole positions pass exactly as base does. *)
let test_r5_fw_whole _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let ws =
    [
      "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
      "01 X REDEFINES A PIC 9.";
      "01 N PIC 9 VALUE 0.";
      "01 B PIC X.";
    ]
  in
  let disp, _ =
    build ~id:"MX-R5-FWDISP" ~ws ~linkage:linkage_unused
      ~body:[ "DISPLAY X."; "ACCEPT." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe disp in
  assert_equal ~msg:"r5 fwdisplay base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r5 fwdisplay base ACCEPTs" 0 base_eval;
  let new_rc, new_out = cli_compile_o1_sw new_exe disp in
  assert_equal ~msg:"r5 fwdisplay new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"r5 fwdisplay new ACCEPTs" 0 new_eval;
  let sw_dn_rc, sw_dn_out =
    cli_compile_o1_sw ~no_datumnone:true new_exe disp
  in
  assert_equal ~msg:"r5 fwdisplay switched compiles" 0 sw_dn_rc;
  check_uplc_digest_pins ~label:"r5-fwdisplay" ~base_uplc:base_out
  ~head_uplc:sw_dn_out;
  let ser, _ =
    build ~id:"MX-R5-FWSER" ~ws ~linkage:linkage_unused
      ~body:
        [
          "MOVE FUNCTION SERIALISE-DATA(X) TO B.";
          "IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.";
        ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe ser in
  assert_equal ~msg:"r5 fwser base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_bool "r5 fwser base faults" (base_eval <> 0);
  let new_rc, new_out = cli_compile_o1 new_exe ser in
  assert_equal ~msg:"r5 fwser new compiles" 0 new_rc;
  check_unit ~label:"r5 fwser" ~uplc:new_out ~arg:unused_datum_arg

(* R5 subscripted read through a full-width table alias: the alias
   reads the base list, so X(2) is the second element on both
   compilers — ACCEPT with byte-identical UPLC. *)
let test_r5_table_sub _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-R5-TABLESUB"
      ~ws:
        [
          "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 X REDEFINES A PIC 9.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused
      ~body:[ "IF X(2) IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r5 tablesub base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r5 tablesub base ACCEPTs" 0 base_eval;
  let new_rc, new_out = cli_compile_o1_sw new_exe source in
  assert_equal ~msg:"r5 tablesub new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"r5 tablesub new ACCEPTs" 0 new_eval;
  let sw_dn_rc, sw_dn_out =
    cli_compile_o1_sw ~no_datumnone:true new_exe source
  in
  assert_equal ~msg:"r5 tablesub switched compiles" 0 sw_dn_rc;
  check_uplc_digest_pins ~label:"r5-tablesub" ~base_uplc:base_out
  ~head_uplc:sw_dn_out

(* R5 partial-width REDEFINES of a table element group, and the
   narrowing REDEFINES chain: both compilers compile (the alias is a
   scalar extraction) and agree at run time — compile and evaluate
   parity, as base does. *)
let test_r5_partial_parity _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-R5-PARTIAL"
      ~ws:
        [
          "01 G OCCURS 3 TIMES.";
          "05 F PIC 9(4) VALUE 7.";
          "01 R REDEFINES F PIC 9(2).";
          "01 N PIC 9(4) VALUE 0.";
        ]
      ~linkage:linkage_unused
      ~body:[ "IF R IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r5 partial base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"r5 partial new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"r5 partial eval parity" base_eval new_eval

let test_r5_narrow_chain_parity _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-R5-NARROWCHAIN"
      ~ws:
        [
          "01 A PIC 9(3) VALUE 123.";
          "01 X REDEFINES A PIC 9(2).";
          "01 Y REDEFINES X PIC 9.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused
      ~body:[ "IF Y IS EQUAL TO 12 ACCEPT ELSE REJECT END-IF." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r5 narrowchain base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"r5 narrowchain new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"r5 narrowchain eval parity" base_eval new_eval

(* Reviewer qualified-ambiguous-missed (R7 F1): `X OF G` resolves
   last-in-preorder to the nested `10 X VALUE 7` — but X is declared
   twice under G, so the qualified read is still ambiguous: CBL-77
   (user decision 2026-10-30 supersedes the lane-29 single-binding
   rule). Base compiles and ACCEPTs (the read binds the scalar 7). *)
let test_amb_qual_exempt _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-AMBQUAL"
      ~ws:
        [
          "01 G.";
          "05 X PIC 9 VALUE 8.";
          "05 T OCCURS 3 TIMES.";
          "10 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused
      ~body:[ "IF X OF G IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"ambqual base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"ambqual base ACCEPTs" 0 base_eval;
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "ambqual new refuses" (new_rc <> 0);
  assert_bool "ambqual new CBL-77"
    (str_contains new_out
       "[CBL-77] X is declared twice in record G (X OF G, X OF T); rename one")
  (* No compiling twin with this WS: G holds two X (scalar + nested),
     so every qualification is still ambiguous by construction. The
     escape is renaming; qualified-single reads stay covered by the
     qual-shape matrix cells, which keep compiling. *)

(* The four qualifier-dropping productions all compile at base with a
   qualified table reference (the G1 gap, flattened to the bare
   name); the matrix (a)-cells pin the new refusal. One base run per
   form documents the premise. *)
let test_qual_flatten_base _ =
  let base_exe = require_base () in
  let ws =
    [
      "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 H.";
      "05 X PIC 9 VALUE 8.";
      "01 N PIC 9 VALUE 0.";
      "01 D USAGE DATA.";
    ]
  in
  let bodies =
    [
      "sig";
      "time-after";
      "time-before";
      "matching";
    ]
  in
  let body_of = function
    | "sig" -> [ "VALIDATE SIGNATURE OF X OF G."; "ACCEPT." ]
    | "time-after" -> [ "VALIDATE TIME-RANGE IS AFTER X OF G."; "ACCEPT." ]
    | "time-before" -> [ "VALIDATE TIME-RANGE IS BEFORE X OF G."; "ACCEPT." ]
    | _ ->
        [
          "EVALUATE MATCHING X OF G WHEN CONSTR 0 () ACCEPT WHEN OTHER \
           REJECT END-EVALUATE.";
        ]
  in
  List.iter
    (fun b ->
      let source, _ =
        build ~id:("MX-QFB-" ^ b) ~ws ~linkage:linkage_unused
          ~body:(body_of b)
      in
      let rc, _ = cli_compile_o1 base_exe source in
      assert_equal ~msg:("qual-flatten-base " ^ b) 0 rc)
    bodies

(* Scalar dynamic CALL targets compile on both compilers (the Step-3
   catch narrowing keeps candidate arity mismatches falling through):
   sha256 of "AB" then ACCEPT. *)
(* A numeric OCCURS element is still an integer at the builtin
   boundary. The positive matrix cases explicitly convert to bytes. *)
let test_hash_integer_slot _ =
  require_pluc ();
  let exe = require_cli () in
  let source, _ =
    build ~id:"MX-HASH-INTEGER" ~linkage:linkage_unused
      ~ws:[ "01 AA PIC 9(4) OCCURS 3 TIMES VALUE 7."; "01 B PIC X(32)." ]
      ~body:[ {|CALL "sha256" USING AA(2) RETURNING B. ACCEPT.|} ]
  in
  List.iter (fun (rc, uplc) ->
    assert_equal ~msg:uplc 0 rc;
    let status, out = eval_uplc uplc unused_datum_arg in
    assert_equal ~msg:out 6 status;
    assert_equal ~printer:Fun.id
      "Type mismatch: unBData((I 7)) failed: expected B (bytestring), got major type 0 (integer)"
      (String.trim (List.hd (Str.split (Str.regexp_string "[stderr]") out |> List.rev))))
    [cli_compile_o1 exe source; cli_compile_default exe source]

let test_call_scalar_target _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-CALLSCALAR"
      ~ws:[ "01 F PIC X(6) VALUE \"sha256\"."; "01 B PIC X(32)." ]
      ~linkage:linkage_unused
      ~body:[ "CALL F USING \"AB\" RETURNING B."; "ACCEPT." ]
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"call-scalar new compiles" 0 new_rc;
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"call-scalar base compiles" 0 base_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"call-scalar pluc rc" base_eval new_eval;
  assert_equal ~msg:"call-scalar ACCEPT" 0 new_eval

(* Lane 39 round 3 (C1 re-pin): X OF T OF G is unique (only G.T.X
   has ancestors T then G), so HEAD compiles and reads the table's
   first element (7, hence REJECT against 8). The round-13 base
   compiles and ACCEPTs (last-match H.X = 8). *)
let test_multilevel _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-MULTILEVEL"
      ~ws:
        [
          "01 G.";
          "05 T OCCURS 3 TIMES.";
          "10 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused
      ~body:[ "IF X OF T OF G IS EQUAL TO 8 ACCEPT ELSE REJECT END-IF." ]
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"multilevel new compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_bool "multilevel new REJECTs (reads G.T.X = 7)" (new_eval <> 0);
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"multilevel base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"multilevel base ACCEPT" 0 base_eval

(* Binder positions are not element positions: SEARCH VARYING and
   MATCHING arm binds rebind the name and never read the declared
   item. Base evaluates identically (both nonzero here). *)
let test_search_varying_binder _ =
  require_pluc ();
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-SEARCH-VARYING"
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 N PIC 9 VALUE 0." ]
      ~linkage:linkage_unused
      ~body:
        [
          "SEARCH G VARYING X WHEN X(1) IS EQUAL TO 7 MOVE 1 TO N END-SEARCH.";
          "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF.";
        ]
  in
  let uplc =
    match try_compile_uplc ~label:"mx-search-varying" ~source with
    | Ok u -> u
    | Error msg -> assert_failure ("mx-search-varying: " ^ msg)
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"search-varying base compiles" 0 base_rc;
  let new_eval, _ = eval_uplc uplc unused_datum_arg in
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"search-varying pluc rc" base_eval new_eval

let test_arm_bind_binder _ =
  require_pluc ();
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-ARMBIND"
      ~ws:
        [
          "01 D USAGE DATA.";
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused
      ~body:
        [
          "EVALUATE MATCHING D WHEN CONSTR 0 (X) ACCEPT WHEN OTHER REJECT \
           END-EVALUATE.";
        ]
  in
  let uplc =
    match try_compile_uplc ~label:"mx-armbind" ~source with
    | Ok u -> u
    | Error msg -> assert_failure ("mx-armbind: " ^ msg)
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"armbind base compiles" 0 base_rc;
  let new_eval, _ = eval_uplc uplc unused_datum_arg in
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"armbind pluc rc" base_eval new_eval

(* The arm bind must be READ: X shadows the WS table field G.X, so
   the bound scalar (the datum's Constr field) is what the arm sees.
   Before the binding-kind fix this refused [CBL-62]; both compilers
   ACCEPT. *)
let test_arm_bind_binder_reads _ =
  require_pluc ();
  let base_exe = require_base () in
  let arg = spending_arg "Constr 0 [Constr 0 [I 8]]" in
  let source, _ =
    build ~id:"MX-ARMBINDREAD"
      ~ws:[ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7." ]
      ~linkage:linkage_with_D
      ~body:
        [ "EVALUATE MATCHING D WHEN CONSTR 0 (X) IF X IS EQUAL TO 8 \
           ACCEPT ELSE REJECT END-IF WHEN OTHER REJECT END-EVALUATE." ]
  in
  let uplc =
    match try_compile_uplc ~label:"mx-armbindread" ~source with
    | Ok u -> u
    | Error msg -> assert_failure ("mx-armbindread: " ^ msg)
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"armbindread base compiles" 0 base_rc;
  check_accept ~label:"mx-armbindread-new" ~uplc ~arg;
  let base_eval, _ = eval_uplc base_out arg in
  assert_equal ~msg:"armbindread pluc rc" 0 base_eval

(* R4 finding 3 (write): writing the bound name stores into the arm
   shadow, then reads it back. Compiles and ACCEPTs on both. *)
let test_r4_pattern_write _ =
  require_pluc ();
  let base_exe = require_base () in
  let arg = spending_arg "Constr 0 [Constr 0 [I 8]]" in
  let source, _ =
    build ~id:"MX-R4-PATWRITE"
      ~ws:[ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7." ]
      ~linkage:linkage_with_D
      ~body:
        [ "EVALUATE MATCHING D WHEN CONSTR 0 (X) MOVE 9 TO X IF X IS \
           EQUAL TO 9 ACCEPT ELSE REJECT END-IF WHEN OTHER REJECT \
           END-EVALUATE." ]
  in
  let uplc =
    match try_compile_uplc ~label:"mx-r4-patwrite" ~source with
    | Ok u -> u
    | Error msg -> assert_failure ("mx-r4-patwrite: " ^ msg)
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 patwrite base compiles" 0 base_rc;
  check_accept ~label:"mx-r4-patwrite-new" ~uplc ~arg;
  let base_eval, _ = eval_uplc base_out arg in
  assert_equal ~msg:"r4 patwrite pluc rc" 0 base_eval

(* R4 finding 3 (read): the bound name shadows the WS table field.
   Compiles and ACCEPTs on both. *)
let test_r4_pattern_shadow _ =
  require_pluc ();
  let base_exe = require_base () in
  let arg = spending_arg "Constr 0 [Constr 0 [I 8]]" in
  let source, _ =
    build ~id:"MX-R4-PATSHADOW"
      ~ws:[ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7." ]
      ~linkage:linkage_with_D
      ~body:
        [ "EVALUATE MATCHING D WHEN CONSTR 0 (X) IF X IS EQUAL TO 8 \
           ACCEPT ELSE REJECT END-IF WHEN OTHER REJECT END-EVALUATE." ]
  in
  let uplc =
    match try_compile_uplc ~label:"mx-r4-patshadow" ~source with
    | Ok u -> u
    | Error msg -> assert_failure ("mx-r4-patshadow: " ^ msg)
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 patshadow base compiles" 0 base_rc;
  check_accept ~label:"mx-r4-patshadow-new" ~uplc ~arg;
  let base_eval, _ = eval_uplc base_out arg in
  assert_equal ~msg:"r4 patshadow pluc rc" 0 base_eval

(* R4 extras2 malformed arms (missing END-EVALUATE continuation): a
   syntax error on both compilers, unchanged. *)
let test_r4_matching_bind_malformed _ =
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-R4-MALFORMED"
      ~ws:[ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7." ]
      ~linkage:linkage_with_D
      ~body:
        [ "EVALUATE MATCHING D WHEN CONSTR 0 (X) IF X IS EQUAL TO 8 \
           ACCEPT ELSE REJECT END-IF. WHEN OTHER REJECT END-EVALUATE." ]
  in
  let new_rc, _ = cli_compile_o1 new_exe source in
  assert_bool "r4 malformed new refuses" (new_rc <> 0);
  let base_rc, _ = cli_compile_o1 base_exe source in
  assert_bool "r4 malformed base refuses" (base_rc <> 0)

(* R4 finding 1 (lane 39): the group-REDEFINES scalar X shares its
   name with the G.X table field, so the bare read is CBL-77 (user
   decision 2026-10-30 supersedes the lane-29 single-binding rule).
   The qualified twin compiles and ACCEPTs, reading REC.X. *)
let test_r4_group_redefines _ =
  require_pluc ();
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let ws =
    [ "01 BASE-N PIC 9 VALUE 8.";
      "01 REC REDEFINES BASE-N.";
      "05 X PIC 9.";
      "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 N PIC 9 VALUE 0." ]
  in
  let source, _ =
    build ~id:"MX-R4-GROUPREDEF" ~ws ~linkage:linkage_unused
      ~body:[ "IF X IS EQUAL TO 8 ACCEPT ELSE REJECT END-IF." ]
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r4 groupredef new refuses" (new_rc <> 0);
  assert_bool "r4 groupredef new CBL-77"
    (str_contains new_out
       "[CBL-77] X is also declared as a group-REDEFINES item (X OF REC); rename one");
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 groupredef base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r4 groupredef pluc rc" 0 base_eval;
  (* User decision 2026-10-30b: the twin program carries the same
     declarations, so G1(b) refuses it at the declaration too (was:
     qualified-single ACCEPT via round-5 E1 extraction). *)
  let qsource, _ =
    build ~id:"MX-R4-GROUPREDEF-Q" ~ws ~linkage:linkage_unused
      ~body:[ "IF X OF REC IS EQUAL TO 8 ACCEPT ELSE REJECT END-IF." ]
  in
  let q_base_rc, _ = cli_compile_o1 base_exe qsource in
  assert_equal ~msg:"r4 groupredef twin base compiles" 0 q_base_rc;
  let q_rc, q_out = cli_compile_o1 new_exe qsource in
  assert_bool "r4 groupredef twin new refuses" (q_rc <> 0);
  assert_bool "r4 groupredef twin new CBL-77"
    (str_contains q_out
       "[CBL-77] X is also declared as a group-REDEFINES item (X OF REC); rename one")

(* R4 finding 1b (lane 39): the REDEFINES alias X shares its name
   with the G.X table field, so the bare loop write and read are
   CBL-77 (user decision 2026-10-30 supersedes the lane-29
   single-binding rule). The rename twin keeps the alias-accumulator
   mechanism compiling with identical expectations. *)
let test_r4_redefines_loop _ =
  require_pluc ();
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let ws =
    [ "01 BASE-N PIC 9 VALUE 8.";
      "01 X REDEFINES BASE-N PIC 9.";
      "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 I PIC 9." ]
  in
  let source, _ =
    build ~id:"MX-R4-REDLOOP" ~ws ~linkage:linkage_unused
      ~body:
        [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I IS GREATER THAN 1";
          "ADD 1 TO X";
          "END-PERFORM.";
          "IF X IS EQUAL TO 9 ACCEPT ELSE REJECT END-IF." ]
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r4 redloop new refuses" (new_rc <> 0);
  assert_bool "r4 redloop new CBL-77"
    (str_contains new_out
       "[CBL-77] X is also declared as a REDEFINES item (X); rename one");
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 redloop base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"r4 redloop base faults" 6 base_eval;
  (* Rename twin (table X to Y): the alias accumulator compiles on
     both but faults at run time on both (the documented faulting
     tail, rc 6) — base-identical, out of lane scope. Pin parity. *)
  let qws =
    [ "01 BASE-N PIC 9 VALUE 8.";
      "01 X REDEFINES BASE-N PIC 9.";
      "01 G OCCURS 3 TIMES.";
      "05 Y PIC 9 VALUE 7.";
      "01 I PIC 9." ]
  in
  let qsource, _ =
    build ~id:"MX-R4-REDLOOP-Q" ~ws:qws ~linkage:linkage_unused
      ~body:
        [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I IS GREATER THAN 1";
          "ADD 1 TO X";
          "END-PERFORM.";
          "IF X IS EQUAL TO 9 ACCEPT ELSE REJECT END-IF." ]
  in
  let q_base_rc, q_base_out = cli_compile_o1 base_exe qsource in
  assert_equal ~msg:"r4 redloop twin base compiles" 0 q_base_rc;
  let q_base_eval, _ = eval_uplc q_base_out unused_datum_arg in
  let q_rc, q_out = cli_compile_o1 new_exe qsource in
  assert_equal ~msg:"r4 redloop twin compiles" 0 q_rc;
  assert_equal ~msg:"r4 redloop historical loop fault" 6 q_base_eval;
  check_unit ~label:"r4 redloop updated value" ~uplc:q_out ~arg:unused_datum_arg

(* R4 finding 2, table-last (lane 39): the qualifier-dropping
   scrutinee reads the bare name, and X is declared twice in LINKAGE
   (G-table-X and H-scalar-X) — so it is CBL-77 (user decision
   2026-10-30 supersedes the lane-29 single-binding rule). The rename
   twin keeps the qualifier-dropping coverage compiling. *)
let test_r4_qualified_matching_table _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let _arg =
    spending_arg
      "Constr 0 [Constr 0 [Constr 0 [], Constr 0 [List [I 7, I 7, I 7]]]]"
  in
  let body =
    [ "EVALUATE MATCHING X OF H WHEN CONSTR 0 () ACCEPT WHEN OTHER \
       REJECT END-EVALUATE." ]
  in
  let source, _ =
    build ~id:"MX-R4-QMATCHT" ~ws:[ "01 N PIC 9." ]
      ~linkage:linkage_qual_matching_table ~body
  in
  let base_rc, _base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 qmatcht base compiles" 0 base_rc;
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r4 qmatcht new refuses" (new_rc <> 0);
  assert_bool "r4 qmatcht new CBL-77"
    (str_contains new_out
       "[CBL-77] X is ambiguous (X OF G, X OF H); qualify it");
  (* Rename twin (G-table-X to Y): the dropped qualifier reads the
     one X declaration — compiles and ACCEPTs. The datum keeps the
     G-table list and matches the empty H scalar. *)
  let qlinkage =
    [ "LINKAGE SECTION.";
      "01 SCRIPT-CONTEXT.";
      "05 FILLER PIC X(1).";
      "05 FILLER PIC X(1).";
      "05 SCRIPT-INFO.";
      "10 INPUT-DATA.";
      "15 G.";
      "20 Y USAGE DATA OCCURS 3 TIMES.";
      "15 H.";
      "20 X USAGE DATA." ]
  in
  let qsource, _ =
    build ~id:"MX-R4-QMATCHT-Q" ~ws:[ "01 N PIC 9." ] ~linkage:qlinkage
      ~body
  in
  let qarg =
    spending_arg
      "Constr 0 [Constr 0 [List [I 7, I 7, I 7]], Constr 0 [Constr 0 \
       []]]"
  in
  let q_rc, q_out = cli_compile_o1 new_exe qsource in
  assert_equal ~msg:"r4 qmatcht twin compiles" 0 q_rc;
  check_accept ~label:"mx-r4-qmatcht-q" ~uplc:q_out ~arg:qarg;
  let q_eval, _ = eval_uplc q_out qarg in
  assert_equal ~msg:"r4 qmatcht twin pluc rc" 0 q_eval

(* R4 finding 2, table-first (lane 39): the qualifier-dropping
   scrutinee reads the bare name, and X is declared twice in LINKAGE
   — so it is CBL-77 (user decision 2026-10-30). The rename twin
   keeps the qualifier-dropping coverage compiling. *)
let test_r4_qualified_matching_scalar _ =
  require_pluc ();
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let arg =
    spending_arg
      "Constr 0 [Constr 0 [Constr 0 []], Constr 0 [List [I 7, I 7, I 7]]]"
  in
  let body =
    [ "EVALUATE MATCHING X OF H WHEN CONSTR 0 () ACCEPT WHEN OTHER \
       REJECT END-EVALUATE." ]
  in
  let source, _ =
    build ~id:"MX-R4-QMATCHS" ~ws:[ "01 N PIC 9." ]
      ~linkage:linkage_qual_matching_scalar ~body
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r4 qmatchs new refuses" (new_rc <> 0);
  assert_bool "r4 qmatchs new CBL-77"
    (str_contains new_out
       "[CBL-77] X is ambiguous (X OF G, X OF H); qualify it");
  let base_rc, _base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 qmatchs base compiles" 0 base_rc;
  (* After renaming H.X to Y the original qualifier is invalid.
     Only G.X still denotes the scalar. *)
  let qlinkage =
    [ "LINKAGE SECTION.";
      "01 SCRIPT-CONTEXT.";
      "05 FILLER PIC X(1).";
      "05 FILLER PIC X(1).";
      "05 SCRIPT-INFO.";
      "10 INPUT-DATA.";
      "15 G.";
      "20 X USAGE DATA.";
      "15 H.";
      "20 Y USAGE DATA OCCURS 3 TIMES." ]
  in
  let qsource, _ =
    build ~id:"MX-R4-QMATCHS-Q" ~ws:[ "01 N PIC 9." ] ~linkage:qlinkage
      ~body
  in
  let bad_rc, bad_out = cli_compile_o1 new_exe qsource in
  assert_bool bad_out (bad_rc <> 0);
  assert_bool bad_out
    (str_contains bad_out "Field not found in linkage records: H OF X");
  let valid =
    Str.replace_first (Str.regexp_string "MATCHING X OF H") "MATCHING X OF G" qsource
  in
  let q_rc, q_out = cli_compile_o1 new_exe valid in
  assert_equal ~msg:q_out 0 q_rc;
  check_unit ~label:"mx-r4-qmatchs-q" ~uplc:q_out ~arg;
  let q_eval, _ = eval_uplc q_out arg in
  assert_equal ~msg:"r4 qmatchs twin pluc rc" 0 q_eval

(* R4 finding 2, VALIDATE TIME: the qualifier-dropping field reads the
   bare scalar — compiles and ACCEPTs on both. *)
let test_r4_qualified_validate_time_scalar _ =
  require_pluc ();
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let body = [ "VALIDATE TIME-RANGE IS AFTER X OF G."; "ACCEPT." ] in
  let source, _ =
    build ~id:"MX-R4-QVALTIME"
      ~ws:
        [ "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8." ]
      ~linkage:linkage_unused ~body
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r4 qvaltime new refuses" (new_rc <> 0);
  assert_bool "r4 qvaltime new CBL-77"
    (str_contains new_out
       "[CBL-77] X is ambiguous (X OF G, X OF H); qualify it");
  let base_rc, _base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 qvaltime base compiles" 0 base_rc;
  (* Single-X twin (scalar G.X): the dropped qualifier reads the one
     declaration — compiles on both with identical evaluation. *)
  let qsource, _ =
    build ~id:"MX-R4-QVALTIME-Q"
      ~ws:[ "01 G."; "05 X PIC 9 VALUE 7."; "01 N PIC 9 VALUE 0." ]
      ~linkage:linkage_unused
      ~body:[ "VALIDATE TIME-RANGE IS AFTER X OF G."; "ACCEPT." ]
  in
  let q_base_rc, q_base_out = cli_compile_o1 base_exe qsource in
  assert_equal ~msg:"r4 qvaltime twin base compiles" 0 q_base_rc;
  let q_rc, q_out = cli_compile_o1 new_exe qsource in
  assert_equal ~msg:"r4 qvaltime twin compiles" 0 q_rc;
  let q_base_eval, _ = eval_uplc q_base_out unused_datum_arg in
  let q_eval, _ = eval_uplc q_out unused_datum_arg in
  assert_equal ~msg:"r4 qvaltime twin pluc rc" q_base_eval q_eval

(* R4 finding 2, VALIDATE SIGNATURE: the qualifier-dropping key reads
   the bare scalar — compiles and ACCEPTs on both. *)
let test_r4_qualified_validate_signature_scalar _ =
  require_pluc ();
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let body = [ "VALIDATE SIGNATURE OF X OF G."; "ACCEPT." ] in
  let source, _ =
    build ~id:"MX-R4-QVALSIG"
      ~ws:
        [ "01 G OCCURS 3 TIMES.";
          "05 X PIC X(2) VALUE \"AB\".";
          "01 H.";
          "05 X PIC X(2) VALUE \"AB\"." ]
      ~linkage:linkage_unused ~body
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "r4 qvalsig new refuses" (new_rc <> 0);
  assert_bool "r4 qvalsig new CBL-77"
    (str_contains new_out
       "[CBL-77] X is ambiguous (X OF G, X OF H); qualify it");
  let base_rc, _base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 qvalsig base compiles" 0 base_rc;
  (* Single-X twin (scalar G.X): the dropped qualifier reads the one
     declaration — compiles on both with identical evaluation. *)
  let qsource, _ =
    build ~id:"MX-R4-QVALSIG-Q"
      ~ws:[ "01 G."; "05 X PIC X(2) VALUE \"AB\"."; "01 N PIC 9 VALUE 0." ]
      ~linkage:linkage_unused
      ~body:[ "VALIDATE SIGNATURE OF X OF G."; "ACCEPT." ]
  in
  let q_base_rc, q_base_out = cli_compile_o1 base_exe qsource in
  assert_equal ~msg:"r4 qvalsig twin base compiles" 0 q_base_rc;
  let q_rc, q_out = cli_compile_o1 new_exe qsource in
  assert_equal ~msg:"r4 qvalsig twin compiles" 0 q_rc;
  let q_base_eval, _ = eval_uplc q_base_out unused_datum_arg in
  let q_eval, _ = eval_uplc q_out unused_datum_arg in
  assert_equal ~msg:"r4 qvalsig twin pluc rc" q_base_eval q_eval

(* R4 finding 4: the exploded LINKAGE OCCURS root at element positions
   refuses, naming the root itself. Base compiles the premise. *)
let test_r4_root_positions =
  let cases =
    [ ("compute", [ "COMPUTE N = FUNCTION ADD-INTEGER(INPUT-DATA, 1).";
                    "ACCEPT." ]);
      ("condition", [ "IF INPUT-DATA IS EQUAL TO 7 ACCEPT ELSE REJECT \
                       END-IF." ]);
      ("matching", [ "EVALUATE MATCHING INPUT-DATA WHEN CONSTR 0 () \
                       ACCEPT WHEN OTHER REJECT END-EVALUATE." ]) ]
  in
  List.map
    (fun (nm, body) ->
      nm >:: fun _ ->
        let base_exe = require_base () in
        let source, body_start =
          build ~id:("MX-R4-ROOT-" ^ nm) ~ws:[ "01 N PIC 9." ]
            ~linkage:linkage_exploded_root ~body
        in
        let off, col = find_slot body "INPUT-DATA" in
        check_cbl62 ~label:("mx-r4-root-" ^ nm) ~field:"INPUT-DATA"
          ~occurs:"INPUT-DATA" ~count:3 ~line:(body_start + off) ~col
          source;
        let base_rc, _ = cli_compile_o1 base_exe source in
        assert_equal ~msg:("r4 root-" ^ nm ^ " base compiles") 0 base_rc)
    cases

(* R4 finding 4, whole position: NULL-LIST over the exploded root
   compiles and ACCEPTs, byte-identical to base. *)
let test_r4_root_whole _ =
  require_pluc ();
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let arg =
    spending_arg "List [Constr 0 [I 7], Constr 0 [I 7], Constr 0 [I 7]]"
  in
  let body =
    [ "IF FUNCTION NULL-LIST(INPUT-DATA) REJECT ELSE ACCEPT END-IF." ]
  in
  let source, _ =
    build ~id:"MX-R4-ROOTWHOLE" ~ws:[ "01 N PIC 9." ]
      ~linkage:linkage_exploded_root ~body
  in
  let new_rc, new_out = cli_compile_o1_sw new_exe source in
  assert_equal ~msg:"r4 rootwhole new compiles" 0 new_rc;
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 rootwhole base compiles" 0 base_rc;
  check_uplc_digest_pins ~label:"r4-rootwhole" ~base_uplc:base_out
  ~head_uplc:new_out;
  check_accept ~label:"mx-r4-rootwhole" ~uplc:new_out ~arg

(* R4 finding 5: UN-I-DATA over a LINKAGE DYNAMIC list refuses with
   the DYNAMIC message. Base compiles the premise (then faults). *)
let test_r4_dynamic_data_un_i _ =
  require_pluc ();
  let base_exe = require_base () in
  let body =
    [ "COMPUTE N = FUNCTION UN-I-DATA(DY)."; "IF N IS EQUAL TO 7 ACCEPT \
       ELSE REJECT END-IF." ]
  in
  let source, body_start =
    build ~id:"MX-R4-DYNUNI" ~ws:[ "01 N PIC 9." ] ~linkage:linkage_dynamic
      ~body
  in
  let off, col = find_slot body "DY" in
  check_cbl62_dyn ~label:"mx-r4-dynuni" ~field:"DY" ~occurs:"DY"
    ~line:(body_start + off) ~col source;
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 dynuni base compiles" 0 base_rc;
  let arg = spending_arg "Constr 0 [List [I 7]]" in
  let base_eval, _ = eval_uplc base_out arg in
  assert_bool "r4 dynuni base faults" (base_eval <> 0)

(* R4 finding 5, whole position: NULL-LIST over the dynamic list
   compiles and ACCEPTs, byte-identical to base. *)
let test_r4_dynamic_data_whole _ =
  require_pluc ();
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let arg = spending_arg "Constr 0 [List [I 7]]" in
  let body =
    [ "IF FUNCTION NULL-LIST(DY) REJECT ELSE ACCEPT END-IF." ]
  in
  let source, _ =
    build ~id:"MX-R4-DYNWHOLE" ~ws:[ "01 N PIC 9." ]
      ~linkage:linkage_dynamic ~body
  in
  let new_rc, new_out = cli_compile_o1_sw new_exe source in
  assert_equal ~msg:"r4 dynwhole new compiles" 0 new_rc;
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"r4 dynwhole base compiles" 0 base_rc;
  check_uplc_digest_pins ~label:"r4-dynwhole" ~base_uplc:base_out
  ~head_uplc:new_out;
  check_accept ~label:"mx-r4-dynwhole" ~uplc:new_out ~arg

(* R4 finding 5, precedence: a WS DYNAMIC STRING target is CBL-62
   (variable-length table), not CBL-63. The G1 base predates the
   lane-31 shape rules and compiles the premise; the CBL-63-to-CBL-62
   contrast against staging is covered by the reviewer probe runs
   (probe_all.json in the session scratch). *)
let test_r4_dynamic_string_target _ =
  let base_exe = require_base () in
  let body = [ "STRING \"A\" INTO X END-STRING."; "ACCEPT." ] in
  let source, body_start =
    build ~id:"MX-R4-DYNSTR"
      ~ws:[ "01 X PIC X OCCURS DYNAMIC." ]
      ~linkage:linkage_unused ~body
  in
  let off, col = find_slot body "X" in
  check_cbl62_dyn ~label:"mx-r4-dynstr" ~field:"X" ~occurs:"X"
    ~line:(body_start + off) ~col source;
  (* Against the staging baseline (lane-31, no CBL-62) the STRING
     target rule refuses CBL-63 instead: the old base-compiles pin
     (old cabol-base bound the list raw) becomes a staging-refuses
     pin. New's CBL-62 (rule order CBL-62 > CBL-63/64/65) is unchanged. *)
  let base_rc, base_out = cli_compile_o1 base_exe source in
  check_base_shape ~label:"mx-r4-dynstr" ~code:"[CBL-63]"
    ~needle:"must be an elementary alphanumeric" base_rc base_out

(* Ordered consequence: WS-dynamic scalars newly refuse at element
   positions (the declaration is a variable-length table). Base
   compiles the premise. *)
let test_r4_dynamic_ws_scalar =
  let cases =
    [ ("if", [ "IF X IS EQUAL TO 0 ACCEPT ELSE REJECT END-IF." ]);
      ("write", [ "MOVE 7 TO X."; "ACCEPT." ]) ]
  in
  List.map
    (fun (nm, body) ->
      nm >:: fun _ ->
        let base_exe = require_base () in
        let source, body_start =
          build ~id:("MX-R4-DYNWS-" ^ nm)
            ~ws:[ "01 X PIC 9 OCCURS DYNAMIC." ]
            ~linkage:linkage_unused ~body
        in
        let off, col = find_slot body "X" in
        check_cbl62_dyn ~label:("mx-r4-dynws-" ^ nm) ~field:"X"
          ~occurs:"X" ~line:(body_start + off) ~col source;
        let base_rc, _ = cli_compile_o1 base_exe source in
        assert_equal ~msg:("r4 dynws-" ^ nm ^ " base compiles") 0 base_rc)
    cases

(* Static-table DATA positions (edges.py batch): element reads refuse
   with the static message, indexed and whole positions compile with
   base parity. *)
let linkage_data_static_3 =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 D USAGE DATA OCCURS 3 TIMES." ]

let test_r4_data_batch =
  let refuse_cases =
    [ ("element-un-i", "D", [ "COMPUTE N = FUNCTION UN-I-DATA(D).";
                              "IF N IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ],
       6);
      ("element-mint", "D", [ "COMPUTE N = FUNCTION VALUE-OF-MINT-ASSET(D, \
                               \"\").";
                              "IF N IS EQUAL TO 0 ACCEPT ELSE REJECT END-IF." ],
       0);
      ("call-mint", "D", [ "CALL \"value-of-mint-asset\" USING D \"\" \
                             RETURNING N.";
                            "IF N IS EQUAL TO 0 ACCEPT ELSE REJECT END-IF." ],
       0) ]
  in
  let refuse_tests =
    List.map
      (fun (nm, slot, body, base_eval) ->
        ("r4-data-" ^ nm) >:: fun _ ->
          require_pluc ();
          let base_exe = require_base () in
          let source, body_start =
            build ~id:("MX-R4-DATA-" ^ nm) ~ws:[ "01 N PIC 9." ]
              ~linkage:linkage_data_static_3 ~body
          in
          let off, col = find_slot body slot in
          check_cbl62 ~label:("mx-r4-data-" ^ nm) ~field:"D"
            ~occurs:"D" ~count:3 ~line:(body_start + off) ~col source;
          let base_rc, base_out = cli_compile_o1 base_exe source in
          assert_equal ~msg:("r4 data-" ^ nm ^ " base compiles") 0 base_rc;
          let arg = spending_arg "Constr 0 [List [I 7, I 7, I 7]]" in
          let got, _ = eval_uplc base_out arg in
          assert_equal ~msg:("r4 data-" ^ nm ^ " base eval") base_eval got)
      refuse_cases
  in
  let parity_cases =
    [ ("indexed-un-i", [ "COMPUTE N = FUNCTION UN-I-DATA(D(1)).";
                         "IF N IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]);
      ("whole-null", [ "IF FUNCTION NULL-LIST(D) REJECT ELSE ACCEPT \
                        END-IF." ]) ]
  in
  let parity_tests =
    List.map
      (fun (nm, body) ->
        ("r4-data-" ^ nm) >:: fun _ ->
          require_pluc ();
          let base_exe = require_base () in
          let new_exe = require_cli () in
          let source, _ =
            build ~id:("MX-R4-DATAP-" ^ nm) ~ws:[ "01 N PIC 9." ]
              ~linkage:linkage_data_static_3 ~body
          in
          let new_rc, new_out = cli_compile_o1 new_exe source in
          assert_equal ~msg:("r4 data-" ^ nm ^ " new compiles") 0 new_rc;
          let base_rc, base_out = cli_compile_o1 base_exe source in
          assert_equal ~msg:("r4 data-" ^ nm ^ " base compiles") 0 base_rc;
          let arg = spending_arg "Constr 0 [List [I 7, I 7, I 7]]" in
          let new_eval, _ = eval_uplc new_out arg in
          let base_eval, _ = eval_uplc base_out arg in
          assert_equal ~msg:("r4 data-" ^ nm ^ " pluc rc") base_eval
            new_eval)
      parity_cases
  in
  refuse_tests @ parity_tests

(* Static-table whole positions (extras2 batch): DATA builtins over
   the whole list compile and agree with base. *)
let test_r4_whole_static_batch =
  let ws =
    [ "01 B PIC X(20)."; "01 N PIC 9.";
      "01 A PIC 9 OCCURS 3 TIMES VALUE 1." ]
  in
  let arg = spending_arg "Constr 0 [List [I 7, I 7, I 7]]" in
  (* accepts?: eq/call-eq ACCEPT on both; serialise still faults
     identically on both (pre-existing whole-read behavior).
     Lane 80 r4 repairs list-data and constr-data: HEAD evaluates the
     source-correct ACCEPT (pluc rc 0, [(con unit ())], at -O1 and
     default) while base faults (pluc rc 6, "Type mismatch: Expected
     integer constant", at both levels on 02e6dc552 and on main
     4768927c5). Base wraps the whole-static Data-list constructions
     in bogus [iData] (its o1 UPLC carries two); HEAD's
     reaching-representation lift drops them (proven Data passes
     through), so LIST-DATA wraps the whole table as one Data item,
     HEAD-LIST unwraps it, TAIL-LIST(D) compares equal to itself, and
     self-equality ACCEPTs. The comparison is live, not vacuous:
     false twins REJECT on HEAD (EQ-DATA(HEAD-LIST(LIST-DATA(D)),
     D(1)) and EQ-DATA(TAIL-LIST(D), D) both hit the REJECT error
     term at both levels). Base stays pinned at its exact fault;
     HEAD at ACCEPT. *)
  (* [base_pin]: [None] keeps the base/HEAD parity comparison;
     [Some rc] pins an exact base fault for a lane-80 repair cell
     (HEAD expectation is [accepts]). *)
  let cases =
    [ ("serialise", false, None, [ "MOVE FUNCTION SERIALISE-DATA(D) TO B.";
                                   "IF FUNCTION EQUALS-BYTES(B, X\"83070707\") \
                                    ACCEPT ELSE REJECT END-IF." ]);
      ("eq", true, None, [ "IF FUNCTION EQ-DATA(D, D) ACCEPT ELSE REJECT END-IF." ]);
      ("list-data", true, Some 6, [ "IF FUNCTION EQ-DATA(FUNCTION \
                                    HEAD-LIST(FUNCTION LIST-DATA(D)), D) ACCEPT \
                                    ELSE REJECT END-IF." ]);
      ("constr-data", true, Some 6, [ "IF FUNCTION EQ-DATA(FUNCTION \
                                      TAIL-LIST(D), FUNCTION TAIL-LIST(D)) ACCEPT \
                                      ELSE REJECT END-IF." ]);
      ("call-eq", true, None, [ "CALL \"data-equals\" USING D D RETURNING N.";
                                 "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF." ]) ]
  in
  List.map
    (fun (nm, accepts, base_pin, body) ->
      ("r4-whole-static-" ^ nm) >:: fun _ ->
        require_pluc ();
        let base_exe = require_base () in
        let new_exe = require_cli () in
        let source, _ =
          build ~id:("MX-R4-WHOLES-" ^ nm) ~ws
            ~linkage:linkage_data_static_3 ~body
        in
        let new_rc, new_out = cli_compile_o1 new_exe source in
        assert_equal ~msg:("r4 wholes-" ^ nm ^ " new compiles") 0 new_rc;
        let base_rc, base_out = cli_compile_o1 base_exe source in
        assert_equal ~msg:("r4 wholes-" ^ nm ^ " base compiles") 0 base_rc;
        let new_eval, _ = eval_uplc new_out arg in
        let base_eval, _ = eval_uplc base_out arg in
        (match base_pin with
        | None ->
            assert_equal ~msg:("r4 wholes-" ^ nm ^ " pluc rc") base_eval
              new_eval
        | Some pinned ->
            assert_equal ~msg:("r4 wholes-" ^ nm ^ " base pluc rc") pinned
              base_eval);
        if accepts then
          assert_equal ~msg:("r4 wholes-" ^ nm ^ " ACCEPTs") 0 new_eval
        else ())
    cases

(* Dynamic-table whole positions (values.py batch): the variable-length
   list flows whole through DATA builtins on both compilers. *)
let test_r4_whole_dynamic_batch =
  let arg = spending_arg "Constr 0 [List [I 7, I 7, I 7]]" in
  (* The historical HEAD-LIST fault is retained on the reference only. *)
  let cases =
    [ ("serialise-ok", true, [ "01 B PIC X." ],
       [ "MOVE FUNCTION SERIALISE-DATA(DY) TO B.";
         "IF FUNCTION LENGTH-BYTESTRING(B) IS GREATER THAN 0 ACCEPT ELSE \
          REJECT END-IF." ]);
      ("list-ok", true, [ "01 V USAGE DATA." ],
       [ "MOVE FUNCTION LIST-DATA(DY) TO V."; "DISPLAY V."; "ACCEPT." ]);
      ("constr-ok", true, [ "01 V USAGE DATA." ],
       [ "MOVE FUNCTION CONSTR-DATA(0, DY) TO V."; "DISPLAY V.";
         "ACCEPT." ]);
      ("head-ok", false, [ "01 N PIC 9." ],
       [ "MOVE FUNCTION HEAD-LIST(DY) TO N.";
         "IF N IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]) ]
  in
  List.map
    (fun (nm, accepts, ws, body) ->
      ("r4-whole-dynamic-" ^ nm) >:: fun _ ->
        require_pluc ();
        let base_exe = require_base () in
        let new_exe = require_cli () in
        let source, _ =
          build ~id:("MX-R4-WHOLED-" ^ nm) ~ws ~linkage:linkage_dynamic
            ~body
        in
        let new_rc, new_out = cli_compile_o1 new_exe source in
        assert_equal ~msg:("r4 wholed-" ^ nm ^ " new compiles") 0 new_rc;
        let base_rc, base_out = cli_compile_o1 base_exe source in
        assert_equal ~msg:("r4 wholed-" ^ nm ^ " base compiles") 0 base_rc;
        let base_eval, _ = eval_uplc base_out arg in
        assert_equal ~msg:("r4 wholed-" ^ nm ^ " reference")
          (if accepts then 0 else 6) base_eval;
        check_unit ~label:("r4 wholed-" ^ nm) ~uplc:new_out ~arg)
    cases

(* Static table subordinates in CALL positions (missed.py dynamic-call
   probes): the target/using reads refuse; base compiles. *)
let test_r4_dynamic_call_batch =
  let cases =
    [ ("using",
       [ "01 G OCCURS 3 TIMES.";
         "05 X PIC 9 VALUE 7.";
         "01 F PIC X(6) VALUE \"sha256\".";
         "01 B PIC X(32)." ],
       [ "CALL F USING X RETURNING B."; "ACCEPT." ], "X", "G", 3);
      ("target",
       [ "01 G OCCURS 3 TIMES.";
         "05 F PIC X(6) VALUE \"sha256\".";
         "01 B PIC X(32)." ],
       [ "CALL F USING \"AB\" RETURNING B."; "ACCEPT." ], "F", "G", 3) ]
  in
  List.map
    (fun (nm, ws, body, field, occurs, count) ->
      ("r4-dynamic-call-" ^ nm) >:: fun _ ->
        let base_exe = require_base () in
        let source, body_start =
          build ~id:("MX-R4-DYNCALL-" ^ nm) ~ws
            ~linkage:linkage_unused ~body
        in
        let off, col = find_slot body field in
        check_cbl62 ~label:("mx-r4-dyncall-" ^ nm) ~field ~occurs ~count
          ~line:(body_start + off) ~col source;
        let base_rc, _ = cli_compile_o1 base_exe source in
        assert_equal ~msg:("r4 dyncall-" ^ nm ^ " base compiles") 0 base_rc)
    cases

(* SET-numeric-TO-TRUE and MOVE-to-88 compile on both compilers with
   identical evaluation: not CBL-62 positions (pinned parity, the 88
   write check lives in SET ... TO TRUE on actual 88s, covered by the
   set-88 matrix cells). *)
let test_set88_num_parity _ =
  require_pluc ();
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let source, _ =
    build ~id:"MX-SET88NUM"
      ~ws:
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9(4) VALUE 7."; "01 N PIC 9 VALUE 0." ]
      ~linkage:linkage_unused
      ~body:
        [ "SET X TO TRUE."; "IF X(1) IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"set88-num new compiles" 0 new_rc;
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"set88-num base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"set88-num base" 6 base_eval;
  check_unit ~label:"set88-num" ~uplc:new_out ~arg:unused_datum_arg

let test_move_to_88_parity _ =
  require_pluc ();
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let source, _ =
    build ~id:"MX-WREADY"
      ~ws:
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "88 READY VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused ~body:[ "MOVE 7 TO READY."; "ACCEPT." ]
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"w-ready new compiles" 0 new_rc;
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"w-ready base compiles" 0 base_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"w-ready ACCEPT" 0 new_eval;
  assert_equal ~msg:"w-ready pluc rc" base_eval new_eval

(* Qualified writes are unimplemented on both compilers (pre-existing
   backend gap, out of lane): same Unsupported refusal. *)
let test_qualified_write_parity _ =
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let source, _ =
    build ~id:"MX-WQUAL"
      ~ws:
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused ~body:[ "MOVE 7 TO X OF G."; "ACCEPT." ]
  in
  let contains s sub =
    match find_sub s sub with Some _ -> true | None -> false
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_bool "w-qual new refuses" (new_rc <> 0);
  assert_bool "w-qual base refuses" (base_rc <> 0);
  assert_bool "w-qual new unimplemented"
    (contains new_out "Qualified field assignment");
  assert_bool "w-qual base unimplemented"
    (contains base_out "Qualified field assignment")

(* Qualified subscripted element access has no working spelling on
   either compiler (`X(2) OF G` is a syntax error; `X OF G(2)` is the
   same pre-existing BE-CODEGEN refusal): parity. *)
let test_qualified_sub_parity _ =
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let source, _ =
    build ~id:"MX-QSUB"
      ~ws:
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
          "01 N PIC 9 VALUE 0.";
        ]
      ~linkage:linkage_unused
      ~body:
        [ "MOVE X OF G(2) TO N."; "IF N IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let new_rc, _ = cli_compile_o1 new_exe source in
  let base_rc, _ = cli_compile_o1 base_exe source in
  assert_bool "qsub new refuses" (new_rc <> 0);
  assert_bool "qsub base refuses" (base_rc <> 0)

(* The redefines subscript quirk (lane 39): `X(2)` names the
   ambiguous X, so HEAD refuses CBL-77 (name-based candidacy — CBL-77
   precedes subscript analysis). Base reads through the scalar alias
   and ACCEPTs. *)
let test_redefines_sub_parity _ =
  require_pluc ();
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let source, _ =
    build ~id:"MX-REDEFSUB" ~ws:shape_redefines.ws
      ~linkage:linkage_unused
      ~body:
        [ "MOVE X(2) TO N."; "IF N IS EQUAL TO 8 ACCEPT ELSE REJECT END-IF." ]
  in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_bool "redefines-sub new refuses" (new_rc <> 0);
  assert_bool "redefines-sub new CBL-77"
    (str_contains new_out
       "[CBL-77] X is also declared as a REDEFINES item (X); rename one");
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"redefines-sub base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_equal ~msg:"redefines-sub base faults" 6 base_eval
  (* No compiling twin with this WS: every X spelling is ambiguous
     (bare X has two declarations; X(2) names the same ambiguous
     name; X OF G(2) is unimplemented on both compilers). The escape
     is renaming; qualified-single subscript reads stay covered by
     the qual-shape (b) matrix cells, which keep their parity pins. *)

(* Non-CBL-62 reviewer inputs with identical behavior on both
   compilers (each pins no divergence, not CBL-62 semantics). *)
let test_nodiv ~label ~ws ~body ~linkage _ =
  let base_exe = require_base () in
  let new_exe = require_cli () in
  let source, _ =
    build ~id:("MX-NODIV-" ^ label) ~ws ~linkage ~body
  in
  let new_rc, _ = cli_compile_o1 new_exe source in
  let base_rc, _ = cli_compile_o1 base_exe source in
  assert_bool (label ^ " new refuses") (new_rc <> 0);
  assert_bool (label ^ " base refuses") (base_rc <> 0)

let nodiv_ws =
  [ "01 G OCCURS 3 TIMES."; "05 X PIC 9(4) VALUE 7."; "01 N PIC 9 VALUE 0." ]

(* Rule order with OCCURS on both sides (lane 39): a bare LK-I
   reference resolves first — CBL-77 precedes the program-level
   CBL-61 clash check (decision A4). With no LK-I reference, CBL-61
   still fires (twin). *)
let test_order61 tid stmt _ =
  let linkage =
    [
      "LINKAGE SECTION.";
      "01 SCRIPT-CONTEXT.";
      "05 FILLER PIC X(1).";
      "05 FILLER PIC X(1).";
      "05 SCRIPT-INFO.";
      "10 LK-DATUM.";
      "15 LK-I PIC 9 OCCURS 3 TIMES.";
    ]
  in
  let ws =
    [
      "01 LK-I PIC 9 OCCURS 2 TIMES.";
      "01 A PIC 9 OCCURS 3 TIMES.";
      "01 NEEDLE PIC 9.";
    ]
  in
  let source, _ =
    build ~id:("MX-ORDER61-" ^ tid) ~ws ~linkage ~body:[ stmt; "ACCEPT." ]
  in
  (match refuse_source ~label:("mx-order61-" ^ tid) ~source with
  | Transform_error.AmbiguousName
      ( _loc,
        "LK-I is ambiguous (LK-I, LK-I OF LK-DATUM); qualify it" ) ->
      ()
  | err ->
      assert_failure
        (Printf.sprintf "mx-order61-%s: expected CBL-77, got %s" tid
           (Transform_error.to_string err)));
  (* Twin without any LK-I reference: the program-level CBL-61 fires. *)
  let twin_source, _ =
    build ~id:("MX-ORDER61-" ^ tid ^ "-Q") ~ws ~linkage
      ~body:[ "ACCEPT." ]
  in
  match refuse_source ~label:("mx-order61-" ^ tid ^ "-q") ~source:twin_source with
  | Transform_error.DuplicateWsLinkage [ _ ] -> ()
  | err ->
      assert_failure
        (Printf.sprintf "mx-order61-%s twin: expected exactly one CBL-61, got %s"
           tid
           (Transform_error.to_string err))

(* Rule order CBL-57 > CBL-62 > CBL-63/64/65 on STRING/UNSTRING
   write slots. INTO/POINTER/receivers/tally are bare IDENTIFIERs (no
   subscript spelling exists — the (b) matrix cells pin base parse
   parity), so an unsubscripted table INTO reports exactly one CBL-62,
   never CBL-63. *)
let test_order62_string_target _ =
  let stmt =
    "STRING \"A\" DELIMITED BY SIZE INTO X END-STRING."
  in
  let source, body_start =
    build ~id:"MX-ORDER62-STRING"
      ~ws:
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9(4) VALUE 7.";
          "01 N PIC 9 VALUE 0.";
          "01 OUT PIC X(6).";
        ]
      ~linkage:linkage_unused
      ~body:[ stmt; "ACCEPT." ]
  in
  let off, col = find_slot [ stmt ] "X" in
  check_cbl62 ~label:"mx-order62-string" ~field:"X" ~occurs:"G" ~count:3
    ~line:(body_start + off) ~col source

(* A LINKAGE table in WITH POINTER reports exactly one CBL-57: the
   pointer is a write (lane 31 threads it through the lowering), so
   CBL-57 fires before CBL-62 even though the operand is also an
   unsubscripted table field. *)
let test_order62_string_pointer_linkage _ =
  let stmt =
    "STRING \"A\" DELIMITED BY SIZE INTO OUT WITH POINTER LK-I END-STRING."
  in
  let source, body_start =
    build ~id:"MX-ORDER62-SPTR"
      ~ws:[ "01 N PIC 9."; "01 OUT PIC X(6)." ]
      ~linkage:linkage_lk_table
      ~body:[ stmt; "ACCEPT." ]
  in
  let off, col = find_slot [ stmt ] "LK-I" in
  check_cbl57 ~label:"mx-order62-sptr" ~field:"LK-I"
    ~line:(body_start + off) ~col source

(* Subscripted elements keep lane-31 behavior: no rule is widened to
   table elements. An element source compiles (CBL-62 does not fire
   for elements; CBL-63 never applied to reads). A proper-bytes
   element ACCEPTs: lane-29 G1-G4 stores X(4) elements as SBytes where
   base bound them raw and REJECTED, and lane-37 digits reads the
   proven-string element; a group-subordinate PIC X INTO target still
   passes CBL-63 and ACCEPTs. INTO admits no subscript spelling in the
   grammar. *)
let test_element_string_source _ =
  require_pluc ();
  let new_exe = require_cli () in
  let source, _ =
    build ~id:"MX-ELEM-SRC"
      ~ws:
        [
          "01 T PIC X(4) OCCURS 3 TIMES VALUE \"abcd\".";
          "01 OUT PIC X(6).";
        ]
      ~linkage:linkage_unused
      ~body:
        [
          "STRING T(2) DELIMITED BY SIZE INTO OUT END-STRING.";
          "IF OUT IS EQUAL TO \"abcd\" ACCEPT ELSE REJECT END-IF.";
        ]
  in
  let rc, uplc = cli_compile_o1 new_exe source in
  assert_equal ~msg:"elem-src new compiles" 0 rc;
  (* Round 9: X(4) elements hold a proper SBytes under lane-29 G1-G4,
     so lane-37 digits ACCEPT the element read where base REJECTED
     ("Expected list constant"). *)
  check_accept ~label:"mx-elem-src" ~uplc ~arg:unused_datum_arg

let test_element_string_target _ =
  require_pluc ();
  let new_exe = require_cli () in
  let source, _ =
    build ~id:"MX-ELEM-TGT"
      ~ws:[ "01 GRP."; "05 E PIC X(4)."; "01 N PIC 9 VALUE 0." ]
      ~linkage:linkage_unused
      ~body:
        [
          "STRING \"AB\" DELIMITED BY SIZE INTO E END-STRING.";
          "IF E IS EQUAL TO \"AB\" ACCEPT ELSE REJECT END-IF.";
        ]
  in
  let rc, uplc = cli_compile_o1 new_exe source in
  assert_equal ~msg:"elem-tgt new compiles" 0 rc;
  check_accept ~label:"mx-elem-tgt" ~uplc ~arg:unused_datum_arg

(* Numeric delimiters: base compiles the subscripted numeric
   delimiter and REJECTs it at run time; the merged compiler refuses
   it at compile time (Round 9: lane-37 S2 CBL-70 covers subscripted
   numeric delimiters — the pre-merge lane-37 check matches
   OpArrayAccess by declared picture — where base faulted). *)
let test_string_delim_numeric_divergence _ =
  require_pluc ();
  let base_exe = require_base () in
  let body =
    [ "STRING \"A\" DELIMITED BY AA(2) INTO WS-T END-STRING."; "ACCEPT." ]
  in
  let source, body_start =
    build ~id:"MX-DELIMDIV"
      ~ws:
        [
          "01 AA PIC 9(4) OCCURS 3 TIMES VALUE 7.";
          "01 N PIC 9 VALUE 0.";
          "01 WS-T PIC X(6).";
        ]
      ~linkage:linkage_unused ~body
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"delimdiv base compiles" 0 base_rc;
  (* The staging baseline shares the lane-31 lowering, so it REJECTs
     the numeric delimiter at run time (the old base-ACCEPTs pin
     held only against the old cabol-base). *)
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  assert_bool "delimdiv base REJECTs numeric delimiter" (base_eval <> 0);
  let off, col = find_slot body "STRING" in
  check_cbl_shape ~label:"mx-delimdiv" ~code:"CBL-70"
    ~message:
      "STRING delimiter must be alphanumeric: AA is declared as PIC 9(4)."
    ~line:(body_start + off) ~col source

(* Round 9 interplay (controller decision 3): a single-binding
   unsubscripted table field read as a STRING source refuses CBL-62 —
   lane-29's rule order CBL-61 > CBL-57 > CBL-62 > CBL-63/64/65 puts
   CBL-62 before lane-37's CBL-69..73 for the same operand, so no
   numeric-source rule fires here. *)
let test_interplay_single_table_string_cbl62 _ =
  let body =
    [ "STRING T DELIMITED BY SIZE INTO OUT END-STRING."; "ACCEPT." ]
  in
  let source, body_start =
    build ~id:"MX-INTERPLAY-TBL"
      ~ws:[ "01 T PIC 9(3) OCCURS 3 TIMES."; "01 OUT PIC X(6)." ]
      ~linkage:linkage_unused ~body
  in
  let off, col = find_slot body "T" in
  check_cbl62 ~label:"mx-interplay-tbl" ~field:"T" ~occurs:"T" ~count:3
    ~line:(body_start + off) ~col source

(* Reviewer corresponding-no-match: X is declared under both G and H,
   so the corresponding-table source leaf is multiply-bound and never
   refused — the statement compiles exactly as base (single-binding
   rule, user decision 2026-10-27). Compile + eval parity; the
   destination-side variant below covers the second raiser. *)
let test_movecorr_nomatch _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-MOVECORR-NOMATCH"
      ~ws:
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
        ]
      ~linkage:linkage_unused ~body:[ "MOVE CORRESPONDING G TO H." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"mx-movecorr-nomatch base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"mx-movecorr-nomatch head compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"mx-movecorr-nomatch eval parity" base_eval new_eval

(* Destination-side corresponding exemption: the source leaf X is a
   scalar while the destination leaf is a table field, but X is declared
   three times, so the destination raiser (transform.ml) stays silent
   and the statement compiles exactly as base. *)
let test_movecorr_dest_exempt _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-MOVECORR-DEST-EXEMPT"
      ~ws:
        [
          "01 S1.";
          "05 X PIC 9 VALUE 7.";
          "01 H OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 0.";
          "01 S2.";
          "05 X PIC 9 VALUE 8.";
        ]
      ~linkage:linkage_unused
      ~body:[ "MOVE CORRESPONDING S1 TO H."; "ACCEPT." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"mx-movecorr-dest-exempt base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"mx-movecorr-dest-exempt head compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"mx-movecorr-dest-exempt eval parity" base_eval new_eval

(* Plain group-MOVE member exemption: the group G is declared once but
   its table member X is declared twice (05 under G, 01 at top level),
   so X is multiply-bound and CBL-62 never fires for it — the group
   scan skips the exempt member and the statement compiles exactly as
   base, with the same evaluation result. *)
let test_groupmove_member_exempt _ =
  require_pluc ();
  let new_exe = require_cli () in
  let base_exe = require_base () in
  let source, _ =
    build ~id:"MX-GROUPMOVE-MEMBER-EXEMPT"
      ~ws:
        [
          "01 G.";
          "05 X PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 X PIC 9 VALUE 1.";
          "01 H PIC X(9) VALUE SPACES.";
        ]
      ~linkage:linkage_unused
      ~body:[ "MOVE G TO H."; "ACCEPT." ]
  in
  let base_rc, base_out = cli_compile_o1 base_exe source in
  assert_equal ~msg:"mx-groupmove-member-exempt base compiles" 0 base_rc;
  let base_eval, _ = eval_uplc base_out unused_datum_arg in
  let new_rc, new_out = cli_compile_o1 new_exe source in
  assert_equal ~msg:"mx-groupmove-member-exempt head compiles" 0 new_rc;
  let new_eval, _ = eval_uplc new_out unused_datum_arg in
  assert_equal ~msg:"mx-groupmove-member-exempt eval parity" base_eval
    new_eval

(* ---------- R11 invariant: multiply-bound names lower exactly as base ----------

   Mechanical parity matrix over every multiply-bound form (controller
   decision 4): duplicate declarations in WS/LINKAGE/copybook
   (including a table column), 88 names, REDEFINES members,
   pattern/SELECT/SEARCH/MAP binders, explicit USING params, qualified
   and unqualified reads, reads inside loops, writes, MOVE
   source/destination, STRING/UNSTRING operands — plus single-binding
   positive controls. Each cell asserts compile AND pluc evaluation
   identical to the base exe at -O1 and default; base outcomes are
   pinned as data below, measured with the base exe:

     /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/cost-run/baseline-r12-wt/_build/default/src/cabol.exe

   (0a2b269ac, the lane's merge-base compiler). After the merge into
   main the base is main before lane 29, 02e6dc552:

     /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/cost-run/baseline-r13-wt/_build/default/src/cabol.exe

   Lane 35 (O3 factor sharing) sits between the two. It changes
   default-level bytes but no compile or evaluation outcome, so the
   pins hold for both; the byte-identity checks (ibytes) pass only
   against 02e6dc552 (3243/3243 on main 618f03406; 0a2b269ac fails
   all 208 ibytes cells at default). When CABOL_MATRIX_BASE names
   an exe, the runner additionally cross-checks the live base against
   the pins, so stale pins fail loudly. pluc runs through direnv
   (fixed 0.2.0): eval 0 is ACCEPT, nonzero is REJECT/fault. *)

type inv_head =
  | Returns_unit (* Exact unit result, independently of the archive verdict *)
  | Par (* HEAD compiles and evaluates exactly the pinned base outcome *)
  | Ref of string (* HEAD must refuse; diagnostic carries this substring *)

type inv_cell = {
  iname : string;
  iws : string list;
  ilinkage : string list;
  iselect : string list;
  iusing : string option;
  icopy : (string * string) option;
  iparas : (string * string list) list option;
  ibody : string list;
  idatum : string;
  ipin_o1 : int * int;
  ipin_dflt : int * int;
  ihead : inv_head;
  izero : bool;
      (** Also exercise the forced-function budget
          (CABOL_DEBUG_PERFORM_CALL_BUDGET=0): positives refuse there
          too, exempt cells compile and evaluate as base. *)
  ibytes : bool;
      (** Pin archived and switched IR UPLC separately at both levels.
          Exercise the normal checked outputs independently via pluc. *)
  ibase : bool;
      (** Live-check the base exe against the pins. False for cells
          whose HEAD behavior intentionally differs from base: the
          decided G1-G4 value on single-binding cells, and the
          decided lane-37 S1 digits ACCEPT (round 9, base faulted)
          on STRING-source cells single or exempt (decision 3);
          their pins are HEAD behavior justified in the report. *)
}

let default_datum = "Constr 0 [Constr 0 [I 0]]"

let build_inv_source c =
  let id = "MX-INV-" ^ c.iname in
  match c.iparas with
  | Some paras ->
      build_paras ~id ~ws:c.iws ~linkage:c.ilinkage ~select:c.iselect
        ~using:c.iusing ~paras
  | None -> (
      match c.iusing with
      | Some using ->
          build_using ~id ~ws:c.iws ~linkage:c.ilinkage
            ~select:c.iselect ~using ~body:c.ibody
      | None ->
          let source, _ =
            build_select ~id ~ws:c.iws ~linkage:c.ilinkage
              ~select:c.iselect ~body:c.ibody
          in
          source)

(* Invariant cells evaluate through [eval_uplc], which rejects pluc
   setup failures for every runner. *)
let eval_inv uplc_text datum_data =
  eval_uplc uplc_text (spending_arg datum_data)

(* OUnit's bare [assert_equal] on ints reports only "not equal"; the
   invariant pins are meaningless without the data. Carry expected,
   actual, the datum and compile/eval output. *)
let assert_int_eq ~msg ~expected ~actual ~context =
  if expected <> actual then
    assert_failure
      (Printf.sprintf "%s expected=%d actual=%d datum_context: %s" msg
         expected actual context)

let assert_refusal ~msg ~rc ~out ~needle =
  if rc = 0 then
    assert_failure
      (Printf.sprintf "%s expected refusal (rc<>0) actual=0 out=%s" msg
         out);
  if not (str_contains out needle) then
    assert_failure
      (Printf.sprintf
         "%s diagnostic missing needle=%S rc=%d out=%s" msg needle rc out)

let run_inv_cell c _ =
  let corrected = c.ihead = Returns_unit in
  require_pluc ();
  let new_exe = require_cli () in
  let source = build_inv_source c in
  let check_head ~tag ~cli ~pin =
    let pin_c, pin_e = if corrected then (0, 0) else pin in
    let label = Printf.sprintf "inv-%s-%s" c.iname tag in
    let compile =
      match c.icopy with
      | None -> cli new_exe source
      | Some (copy_name, copy_content) ->
          let opt =
            if tag = "o1" then [ "-O"; "1" ] else []
          in
          cli_compile_opt_copybook new_exe ~opt source ~copy_name
            ~copy_content
    in
    let rc, out = compile in
    (match c.ihead with
    | Par | Returns_unit ->
        assert_int_eq ~msg:(label ^ " head compiles") ~expected:pin_c
          ~actual:rc
          ~context:
            (Printf.sprintf "datum=%s compile_out=%s" c.idatum out);
        if rc = 0 then (
          let status, eval_out = eval_inv out c.idatum in
          if corrected then
            assert_equal ~msg:label ~printer:Fun.id "(program 1.1.0 (con unit ()))"
              (String.trim (List.hd (String.split_on_char '\n' eval_out)));
          assert_int_eq ~msg:(label ^ " head eval") ~expected:pin_e
            ~actual:status
            ~context:
              (Printf.sprintf "datum=%s eval_out=%s" c.idatum eval_out))
    | Ref needle ->
        assert_refusal ~msg:(label ^ " head refuses") ~rc ~out ~needle);
    (rc, out)
  in
  let head_o1 = check_head ~tag:"o1" ~cli:cli_compile_o1 ~pin:c.ipin_o1 in
  let head_dflt =
    check_head ~tag:"dflt" ~cli:cli_compile_default ~pin:c.ipin_dflt
  in
  (match c.ihead, c.izero with
  | Ref needle, true ->
      let rc, out =
        match c.icopy with
        | None -> cli_compile_o1_zero_budget new_exe source
        | Some (copy_name, copy_content) ->
            cli_compile_opt_copybook_zero_budget new_exe source
              ~copy_name ~copy_content
      in
      let label = "inv-" ^ c.iname ^ "-zero" in
      assert_int_eq ~msg:(label ^ " zero-budget refuses") ~expected:1
        ~actual:rc
        ~context:(Printf.sprintf "datum=%s out=%s" c.idatum out);
      assert_refusal ~msg:(label ^ " zero-budget diagnostic") ~rc:1 ~out
        ~needle
  | (Par | Returns_unit), true ->
      let rc, out =
        match c.icopy with
        | None -> cli_compile_o1_zero_budget new_exe source
        | Some (copy_name, copy_content) ->
            cli_compile_opt_copybook_zero_budget new_exe source
              ~copy_name ~copy_content
      in
      let label = "inv-" ^ c.iname ^ "-zero" in
      let pin_c, pin_e = if corrected then (0, 0) else c.ipin_o1 in
      assert_int_eq ~msg:(label ^ " zero-budget compiles") ~expected:pin_c
        ~actual:rc
        ~context:(Printf.sprintf "datum=%s out=%s" c.idatum out);
      if rc = 0 then (
        let status, eval_out = eval_inv out c.idatum in
        if corrected then
          assert_equal ~msg:label ~printer:Fun.id "(program 1.1.0 (con unit ()))"
            (String.trim (List.hd (String.split_on_char '\n' eval_out)));
        assert_int_eq ~msg:(label ^ " zero-budget eval") ~expected:pin_e
          ~actual:status
          ~context:
            (Printf.sprintf "datum=%s eval_out=%s" c.idatum eval_out))
  | _, false -> ());
  (* Check the archive independently, including historical faults. *)
  (let base_exe = require_base () in
   let check_base ~tag ~cli ~pin =
        let pin_c, pin_e = pin in
        let label = Printf.sprintf "inv-%s-%s-base" c.iname tag in
        let rc, out =
          match c.icopy with
          | None -> cli base_exe source
          | Some (copy_name, copy_content) ->
              let opt = if tag = "o1" then [ "-O"; "1" ] else [] in
              cli_compile_opt_copybook base_exe ~opt source ~copy_name
                ~copy_content
        in
        (if c.ibase then (
           assert_int_eq ~msg:(label ^ " base compiles = pin")
             ~expected:pin_c ~actual:rc
             ~context:
               (Printf.sprintf "datum=%s compile_out=%s" c.idatum out);
           if rc = 0 then (
             let status, eval_out = eval_inv out c.idatum in
             assert_int_eq ~msg:(label ^ " base eval = pin") ~expected:pin_e
               ~actual:status
               ~context:
                 (Printf.sprintf "datum=%s eval_out=%s" c.idatum
                    eval_out))
           else ignore out)
        else ignore out);
        (rc, out)
      in
      let base_o1 = check_base ~tag:"o1" ~cli:cli_compile_o1 ~pin:c.ipin_o1 in
      let base_dflt =
        check_base ~tag:"dflt" ~cli:cli_compile_default ~pin:c.ipin_dflt
      in
      if c.ibytes then (
        match c.ihead with
        | Ref _ ->
            assert_failure ("inv-" ^ c.iname ^ ": ibytes on a refusal cell")
        | Par | Returns_unit ->
            let rules_on tag (head_rc, head_out) (base_rc, base_out) =
              let label =
                Printf.sprintf "inv-%s-%s-ruleson" c.iname tag
              in
              assert_int_eq ~msg:(label ^ " rc = base rc") ~expected:base_rc
                ~actual:head_rc
                ~context:
                  (Printf.sprintf
                     "datum=%s head_out=%s base_out=%s" c.idatum
                     head_out base_out);
              if head_rc = 0 then (
                let h_status, h_eval = eval_inv head_out c.idatum in
                let b_status, b_eval = eval_inv base_out c.idatum in
                assert_int_eq
                  ~msg:(label ^ " rules-on verdict")
                  ~expected:(if corrected then 0 else b_status) ~actual:h_status
                  ~context:
                    (Printf.sprintf
                       "datum=%s head_eval=%s base_eval=%s" c.idatum
                       h_eval b_eval))
            in
            rules_on "o1" head_o1 base_o1;
            rules_on "dflt" head_dflt base_dflt;
            (* Switched outputs have their own digests. The datum-none
               switch changes the behavior on Nothing, so evaluate the
               checked outputs above, independently of these pins. *)
            let no_payload = [ "--unchecked=payload-shape" ] in
            let head_sw_o1 =
              match c.icopy with
              | None ->
                  cli_compile_o1 ~totprec:true ~no_d2:true ~keep_p4:true
                    ~no_datumnone:true ~no_cont_move:true
                    ~extra_args:no_payload new_exe source
              | Some (copy_name, copy_content) ->
                  cli_compile_opt_copybook ~totprec:true ~no_d2:true
                    ~keep_p4:true ~no_datumnone:true ~no_cont_move:true
                    ~extra_args:no_payload new_exe
                    ~opt:[ "-O"; "1" ] source ~copy_name ~copy_content
            in
            let head_sw_dflt =
              match c.icopy with
              | None ->
                  cli_compile_default ~totprec:true ~no_d2:true
                    ~keep_p4:true ~no_datumnone:true ~no_cont_move:true
                    ~extra_args:no_payload new_exe source
              | Some (copy_name, copy_content) ->
                  cli_compile_opt_copybook ~totprec:true ~no_d2:true
                    ~keep_p4:true ~no_datumnone:true ~no_cont_move:true
                    ~extra_args:no_payload new_exe ~opt:[]
                    source ~copy_name ~copy_content
            in
            check_uplc_digest_pins_many
              ~entries:
                (List.filter_map
                   (fun (tag, (head_rc, head_uplc), (base_rc, base_uplc)) ->
                     if head_rc = 0 && base_rc = 0 then
                       Some
                         ( "inv-" ^ c.iname ^ "-" ^ tag, base_uplc,
                           head_uplc )
                     else None)
                   [
                     ("o1", head_sw_o1, base_o1);
                     ("dflt", head_sw_dflt, base_dflt);
                   ])))

(* Presence witness: every multiply-bound form the pre-pass counts is
   named here (WS/LINKAGE/copybook duplicates incl. table columns, 88
   names, REDEFINES members, pattern/SELECT/SEARCH/MAP binders,
   explicit USING params; qualified/unqualified reads, loop reads,
   writes, MOVE source/destination, STRING/UNSTRING operands), plus
   single-binding positives. *)
let inv_cells =
  [
    {
      iname = "qual-ambiguous";
      iws =
        [
          "01 G.";
          "05 X PIC 9 VALUE 8.";
          "05 T OCCURS 3 TIMES.";
          "10 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [ "IF X OF G = 7 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-77] X is declared twice in record G";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "dup-top-subordinate";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 X PIC 9 VALUE 8.";
          "01 N PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [ "IF X OF G = 7 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Par;
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "dup-cols-bare";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 N PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [ "IF X = 7 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-77] X is ambiguous";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "qual-table-missed";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
          "01 N PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [ "IF X OF H = 8 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Par;
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "copybook-dup";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 N PIC 9.";
          "COPY dup.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = Some ("dup", "       01 H.\n       05 x PIC 9 VALUE 8.\n");
      iparas = None;
      ibody = [ "IF X OF G = 7 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Par;
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "cond88";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 FLAG PIC 9.";
          "88 X VALUE 1.";
          "01 N PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [ "COMPUTE N = X + 1."; "IF N = 8 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Par;
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "pattern-elsewhere";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
        ];
      ilinkage = linkage_with_D;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [
          "IF X = 7 CONTINUE ELSE REJECT END-IF.";
          "EVALUATE MATCHING D";
          "WHEN CONSTR 0 (X) CONTINUE";
          "WHEN OTHER REJECT END-EVALUATE.";
          "ACCEPT.";
        ];
      idatum = "Constr 0 [Constr 0 [I 8]]";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Par;
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "search-elsewhere";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [
          "IF X = 7 CONTINUE ELSE REJECT END-IF.";
          "SEARCH A VARYING X WHEN A(X) = 7 CONTINUE END-SEARCH.";
          "ACCEPT.";
        ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Par;
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "map-elsewhere";
      iws =
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 K PIC X(28)." ];
      ilinkage =
        [
          "LINKAGE SECTION.";
          "01 SCRIPT-CONTEXT.";
          "05 FILLER PIC X(1).";
          "05 FILLER PIC X(1).";
          "05 SCRIPT-INFO.";
          "10 INPUT-DATA.";
          "15 M MAP-OF BYTESTRING TO INTEGER.";
        ];
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [
          "IF X = 7 CONTINUE ELSE REJECT END-IF.";
          "PERFORM VARYING K, X IN M CONTINUE END-PERFORM.";
          "ACCEPT.";
        ];
      idatum = "Constr 0 [Map []]";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Par;
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "redefines-member";
      iws =
        [
          "01 G.";
          "05 X PIC 9 OCCURS 3 TIMES VALUE 7.";
          "01 X PIC 9 VALUE 1.";
          "01 N PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [ "IF X = 1 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-77] X is ambiguous";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "loop-exempt";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
          "01 I PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [
          "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
          "IF X OF G = 7 CONTINUE ELSE REJECT END-IF";
          "END-PERFORM.";
          "ACCEPT.";
        ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Par;
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "write-bare";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [ "MOVE 5 TO X."; "IF X = 5 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-77] X is ambiguous";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "move-src";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
          "01 N PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [ "MOVE X OF G TO N."; "IF N = 7 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Par;
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "linkage-dup";
      iws = [ "01 N PIC 9." ];
      ilinkage = linkage_qual_matching_table;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [
          "EVALUATE MATCHING X OF H WHEN CONSTR 0 () ACCEPT WHEN OTHER \
           REJECT END-EVALUATE.";
        ];
      idatum = "Constr 0 [Constr 0 [Constr 0 [], Constr 0 [List [I 7, I 7, I 7]]]]";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-77] X is ambiguous";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "func-dup";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 X PIC 9 VALUE 7.";
          "01 N PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas =
        Some
          [
            ( "MAIN-LOGIC",
              [
                "PERFORM HELPER.";
                "PERFORM HELPER.";
                "IF N = 8 ACCEPT ELSE REJECT END-IF.";
              ] );
            ("HELPER", [ "COMPUTE N = X + 1." ]);
          ];
      ibody = [];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-77] X is ambiguous";
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "string-fault";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 X PIC 9 VALUE 1.";
          "01 WS-T PIC X(6).";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [ "STRING \"AB\" DELIMITED BY SIZE INTO X END-STRING."; "ACCEPT." ];
      idatum = default_datum;
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      ihead = Ref "[CBL-77] X is ambiguous";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "unstring-fault";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 X PIC 9 VALUE 1.";
          "01 WS-S PIC X(2) VALUE \"AB\".";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [ "UNSTRING WS-S DELIMITED BY \"A\" INTO X END-UNSTRING."; "ACCEPT." ];
      idatum = default_datum;
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      ihead = Ref "[CBL-77] X is ambiguous";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "qual-write-unsupported";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [
          "MOVE 5 TO X OF H.";
          "IF X OF H = 5 ACCEPT ELSE REJECT END-IF.";
        ];
      idatum = default_datum;
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      ihead = Returns_unit;
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "linkage-clash";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 WS-LIMIT PIC 9 VALUE 3.";
          "01 N PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [ "IF WS-LIMIT OF G = 3 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      ihead = Ref "[CBL-61] WS-LIMIT is declared in both WORKING-STORAGE";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "qdrop-rev-reject";
      iws =
        [
          "01 G.";
          "05 X PIC 9 VALUE 8.";
          "01 H OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 N PIC 9 VALUE 0.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [ "IF X OF G = 7 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      ihead = Par;
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "proc-using-positive";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 N PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
      ibody = [ "IF X = 7 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-62] X is a table field (G OCCURS 3)";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "single-read";
      iws = [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7." ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [ "IF X = 7 ACCEPT ELSE REJECT END-IF." ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-62] X is a table field (G OCCURS 3)";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "single-loop";
      iws =
        [
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 I PIC 9.";
        ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody =
        [
          "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1";
          "IF X = 7 CONTINUE ELSE REJECT END-IF";
          "END-PERFORM.";
          "ACCEPT.";
        ];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-62] X is a table field (G OCCURS 3)";
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "helper-halts";
      iws =
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 N PIC 9." ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas =
        Some
          [
            ( "MAIN-LOGIC",
              [ "PERFORM HELPER."; "PERFORM HELPER."; "ACCEPT." ] );
            ("HELPER", [ "IF X = 7 ACCEPT ELSE REJECT END-IF." ]);
          ];
      ibody = [];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-62] X is a table field (G OCCURS 3)";
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "helper-small";
      iws =
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 N PIC 9." ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas =
        Some
          [
            ( "MAIN-LOGIC",
              [
                "PERFORM HELPER.";
                "PERFORM HELPER.";
                "IF N = 8 ACCEPT ELSE REJECT END-IF.";
              ] );
            ("HELPER", [ "COMPUTE N = X + 1." ]);
          ];
      ibody = [];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-62] X is a table field (G OCCURS 3)";
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "helper-two-hop";
      iws =
        [ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7."; "01 N PIC 9." ];
      ilinkage = linkage_unused;
      iselect = [];
      iusing = None;
      icopy = None;
      iparas =
        Some
          [
            ( "MAIN-LOGIC",
              [
                "PERFORM AA.";
                "PERFORM AA.";
                "IF N = 8 ACCEPT ELSE REJECT END-IF.";
              ] );
            ("AA", [ "PERFORM BB." ]);
            ("BB", [ "PERFORM CC." ]);
            ("CC", [ "COMPUTE N = X + 1." ]);
          ];
      ibody = [];
      idatum = default_datum;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      ihead = Ref "[CBL-62] X is a table field (G OCCURS 3)";
      izero = true;
      ibytes = false;
      ibase = true;
    };
  ]

(* R12 generated cross product: 12 binding forms x 14 use sites (minus dropped),
   plus mixed and reviewer-r8 cells. Generated by data-array2/r12/emit_ocaml.py
   from gen_matrix.py programs; pins measured against the base exe 0a2b269ac.
   R13 (inv_cells_r13 below) adds the reviewer-r9 inputs: the F1
   gated-helper COUNT programs and the N3 match+CONSTR combination in the
   reviewer's form.
   Dropped combinations (each refused by the BASE grammar; HEAD refuses
   identically, rc 1):
   - linkws length: `COMPUTE N = LENGTH OF F9 OF LKF.` — base:
     `error: [CABOL-SYNTAX-ERROR] ... Syntax error` at the qualified
     name (qualified reads do not compose with LENGTH OF).
   - linkws unstring-tgt: `UNSTRING B DELIMITED BY " " INTO FX OF LKF
     END-UNSTRING.` — base: `error: [CABOL-SYNTAX-ERROR] ... Syntax
     error` at the qualified name (no qualified INTO target).
   - UNSTRING INTO <subscript>: `UNSTRING B DELIMITED BY " " INTO B(1)
     END-UNSTRING.` — base: `error: [CABOL-SYNTAX-ERROR] ... Syntax
     error` at the subscript (the grammar takes no subscript in the
     INTO slot); whole-table UNSTRING targets are CBL-63 fault-parity
     cells instead.
   match+constr is NOT dropped (R9 N3): the reviewer's separate-field
   form compiles and evaluates 0/0 byte-identically (r13-match-constr). *)
let r12_datum_match = "Constr 0 [Constr 0 [I 7]]"
let r12_datum_matchb = "Constr 0 [Constr 0 [B #4142]]"
let r12_datum_map = "Constr 0 [Map []]"
let r12_datum_constr = "Constr 0 [List [], Constr 7 []]"
let r12_datum_linktag = "Constr 0 [Constr 0 [I 0], Constr 0 [I 0], List []]"
let r12_linkage_matchd =
  [ "LINKAGE SECTION."; "01 SCRIPT-CONTEXT."; "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1)."; "05 SCRIPT-INFO."; "10 INPUT-DATA."; "15 D USAGE DATA." ]

let inv_cells_r12 = [
    {
      iname = "r12-ex-dup-ws-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-constr";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-ex-dup-ws-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-ws-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-ws-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-constr";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-ws-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-ws-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] FX is a table field (FX OCCURS 3)";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-ws-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-elt-read";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-elt-write";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-whole-ser";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-length";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-arith";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-bytes";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] FX is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-constr";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-mvsrc";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-mvdst";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-mvdstb";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] FX is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-string-src";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] FX is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-unstring-tgt";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] FX is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      (* Lane 39: Ref cells carry no UPLC (CBL-77 precedes); the Y2
         ibytes=true restoration applied when this cell compiled. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-in-loop";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-dup-sub-in-func";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 H OCCURS 2 TIMES.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2 OCCURS 2 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-sub-elt-read";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (G OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-sub-elt-write";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (G OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-sub-whole-ser";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-sub-length";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-sub-arith";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-sub-bytes";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-sub-constr";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-sub-mvsrc";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-sub-mvdst";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-sub-mvdstb";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-sub-string-src";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-sub-unstring-tgt";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] FX is a table field (G2 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-dup-sub-in-loop";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-dup-sub-in-func";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (G OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-elt-read";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-elt-write";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-whole-ser";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-length";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-arith";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-bytes";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-constr";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-mvsrc";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-mvdst";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-mvdstb";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-string-src";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-ex-copy-unstring-tgt";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-in-loop";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-copy-in-func";
     iws = [
       {|COPY MXB.|};
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-elt-read";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-elt-write";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-whole-ser";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-copy-length";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-arith";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-bytes";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-constr";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-mvsrc";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-mvdst";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-mvdstb";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-copy-string-src";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-copy-unstring-tgt";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] FX is a table field (FX OCCURS 3)";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-in-loop";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-copy-in-func";
     iws = [
       {|COPY MXB.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = Some ("MXB", {|       01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.
       01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|});
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-elt-read";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-elt-write";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-whole-ser";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-length";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-arith";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-bytes";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FXB(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-constr";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-mvsrc";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-mvdst";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-mvdstb";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FXB(1).|};
       {|IF FUNCTION EQUALS-BYTES(FXB(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-string-src";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FXB(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-unstring-tgt";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FXB END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      (* Lane 34 round 7: byte-identity holds with CABOL_DEBUG_UPLC_DISABLE=totprec. *)
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-in-loop";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-cond88-in-func";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|88 F9 VALUE 1.|};
       {|88 FXB VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-cond88-elt-read";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (G OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-cond88-elt-write";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (G OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-cond88-whole-ser";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-cond88-length";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-cond88-arith";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-cond88-bytes";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FXB(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-cond88-constr";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-cond88-mvsrc";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-cond88-mvdst";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-cond88-mvdstb";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FXB(1).|};
       {|IF FUNCTION EQUALS-BYTES(FXB(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-cond88-string-src";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FXB(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-cond88-unstring-tgt";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FXB END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] FXB is a table field (G2 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-cond88-in-loop";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-cond88-in-func";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 F9 PIC 9 VALUE 7.|};
       {|01 FLAG PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 FXB PIC X(2) VALUE "AB".|};
       {|01 B2 PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (G OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-elt-read";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-elt-write";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-whole-ser";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-length";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-arith";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-bytes";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-constr";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-mvsrc";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-mvdst";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-mvdstb";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-string-src";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-unstring-tgt";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-in-loop";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-redefines-in-func";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 H.|};
       {|05 A9 PIC 9 VALUE 8.|};
       {|05 F9 PIC 9 VALUE 8.|};
       {|01 H2.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX PIC X(2) VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is also declared as a REDEFINES item (F9 OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-elt-read";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (G OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-elt-write";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (G OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-whole-ser";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-length";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-redefines-arith";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-bytes";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-constr";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-mvsrc";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-mvdst";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-redefines-mvdstb";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-redefines-string-src";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-unstring-tgt";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] FX is a table field (G2 OCCURS 3)";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-in-loop";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-redefines-in-func";
     iws = [
       {|01 G OCCURS 3 TIMES.|};
       {|05 A9 PIC 9 VALUE 7.|};
       {|05 F9 REDEFINES A9 PIC 9.|};
       {|01 G2 OCCURS 3 TIMES.|};
       {|05 AB PIC X(2) VALUE "AB".|};
       {|05 FX REDEFINES AB PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (G OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-match-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (F9)|};
       {|IF F9 = 7 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-match-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (F9)|};
       {|MOVE 7 TO F9|};
       {|ACCEPT|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-match-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (F9)|};
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-match-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (F9)|};
       {|COMPUTE N = LENGTH OF F9|};
       {|IF N = 3 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-match-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (F9)|};
       {|COMPUTE N = F9(1) + 1|};
       {|IF N = 8 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-match-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (FX)|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_matchb;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-match-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (F9)|};
       {|MOVE F9(1) TO N|};
       {|IF N = 7 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-match-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (F9)|};
       {|MOVE 7 TO F9(1)|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-match-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (FX)|};
       {|MOVE "AB" TO FX(1)|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_matchb;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-match-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (FX)|};
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_matchb;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-match-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (FX)|};
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING|};
       {|ACCEPT|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_matchb;
      ihead = Ref "[CBL-63] UNSTRING receiver FX must be an elementary alphanumeric (PIC X) item: it is an OCCURS tabl";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-match-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (F9)|};
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM|};
       {|ACCEPT|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-match-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|EVALUATE MATCHING D|};
          {|WHEN CONSTR 0 (F9)|};
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF|};
          {|WHEN OTHER REJECT END-EVALUATE.|}
        ])
      ];
      ibody = [];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-match-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (G9)|};
       {|IF F9 = 7 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-match-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (G9)|};
       {|MOVE 7 TO F9|};
       {|ACCEPT|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-match-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (G9)|};
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-match-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (G9)|};
       {|COMPUTE N = LENGTH OF F9|};
       {|IF N = 3 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-match-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (G9)|};
       {|COMPUTE N = F9(1) + 1|};
       {|IF N = 8 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-match-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (GX)|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_matchb;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-match-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (G9)|};
       {|MOVE F9(1) TO N|};
       {|IF N = 7 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-match-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (G9)|};
       {|MOVE 7 TO F9(1)|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-match-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (GX)|};
       {|MOVE "AB" TO FX(1)|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_matchb;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      (* Single-binding G3 write fix (R9 F2 audit): base wraps the
         "AB" move source with PIData and faults 6 (Type mismatch:
         Expected integer constant) on the element read; HEAD wraps
         PBData and ACCEPTs. Pins are HEAD behavior. *)
      ibase = false;
    };
    {
      iname = "r12-sg-match-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (GX)|};
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_matchb;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-match-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (GX)|};
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING|};
       {|ACCEPT|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_matchb;
      ihead = Ref "[CBL-62] FX is a table field (FX OCCURS 3)";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-match-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING D|};
       {|WHEN CONSTR 0 (G9)|};
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM|};
       {|ACCEPT|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_match;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-match-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = r12_linkage_matchd;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|EVALUATE MATCHING D|};
          {|WHEN CONSTR 0 (G9)|};
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF|};
          {|WHEN OTHER REJECT END-EVALUATE.|}
        ])
      ];
      ibody = [];
      idatum = r12_datum_match;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-select-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      (* Lane 34 round 6 (controller decision 2026-10-29): SELECT F9
         shadows the OCCURS table and binds a Data term, so the
         comparison is CBL-67 (was: compiled, rejected at run time). *)
      ihead = Ref "[CBL-67] cannot compare Data item F9 with numeric literal 7";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-select-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-select-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-select-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-select-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-select-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-select-constr";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-select-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-select-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-select-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-select-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-select-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-63] UNSTRING receiver FX must be an elementary alphanumeric (PIC X) item: it is an OCCURS tabl";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-select-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-select-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT F9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT FX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      (* Lane 34 round 6 (controller decision 2026-10-29): SELECT F9
         shadows the OCCURS table and binds a Data term, so the
         comparison is CBL-67 (was: compiled, rejected at run time). *)
      ihead = Ref "[CBL-67] cannot compare Data item F9 with numeric literal 7";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-select-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-select-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-select-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-select-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-select-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-select-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-select-constr";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-select-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-select-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-select-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-select-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-select-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] FX is a table field (FX OCCURS 3)";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-select-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-select-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [
       {|ON-CHAIN-IO SECTION.|};
       {|REFERENCE-SCRIPT-CONTROL.|};
       {|SELECT G9 ASSIGN TO KEY-HASH "4142".|};
       {|SELECT GX ASSIGN TO KEY-HASH "4242".|}
     ];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-map-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-map-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-map-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-map-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-map-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-map-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-map-constr";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-map-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-map-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-map-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Ref "[CBL-68] literal is 2 bytes but FX is PIC X(28); use a 28-byte literal or PIC X(2)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-map-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-map-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_map;
      ihead = Ref "[CBL-63] UNSTRING receiver FX must be an elementary alphanumeric (PIC X) item: it is an OCCURS tabl";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-map-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-map-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|PERFORM VARYING FX, F9 IN M CONTINUE END-PERFORM.|};
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-map-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-map-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_map;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-map-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-map-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-map-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-map-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-map-constr";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-map-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-map-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-map-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|MOVE "ABCCCCCCCCCCCCCCCCCCCCCCCCCC" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "ABCCCCCCCCCCCCCCCCCCCCCCCCCC") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-map-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-map-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_map;
      ihead = Ref "[CBL-62] FX is a table field (FX OCCURS 3)";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-map-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = r12_datum_map;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-map-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(28) OCCURS 3 TIMES.|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(28).|};
       {|01 M MAP-OF BYTESTRING TO INTEGER.|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|PERFORM VARYING GX, G9 IN M CONTINUE END-PERFORM.|};
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = r12_datum_map;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-search-elt-read";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-search-elt-write";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-search-whole-ser";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-search-length";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-search-arith";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      (* Lane 42 R2 option B: the O1 sweep shares this SEARCH
         shape's duplicated exit continuation (O1 UPLC shrinks, e.g.
         r12-ex-search-arith O1 text bytes 152942 -> 74303) with identical rc/eval
         outcomes (the ipin_o1/ipin_dflt + Par pins still hold), so
         byte identity vs the base is lifted. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-search-bytes";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-search-constr";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      (* Lane 42 R2 option B: the O1 sweep shares this SEARCH
         shape's duplicated exit continuation (O1 UPLC shrinks, e.g.
         r12-ex-search-constr O1 text bytes 185086 -> 79943) with identical rc/eval
         outcomes (the ipin_o1/ipin_dflt + Par pins still hold), so
         byte identity vs the base is lifted. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-search-mvsrc";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-ex-search-mvdst";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      (* Lane 42 R2 option B: the O1 sweep shares this SEARCH
         shape's duplicated exit continuation (O1 UPLC shrinks, e.g.
         r12-ex-search-mvdst O1 text bytes 164222 -> 76069) with identical rc/eval
         outcomes (the ipin_o1/ipin_dflt + Par pins still hold), so
         byte identity vs the base is lifted. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-search-mvdstb";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      (* Lane 42 R2 option B: the O1 sweep shares this SEARCH
         shape's duplicated exit continuation (O1 UPLC shrinks, e.g.
         r12-ex-search-mvdstb O1 text bytes 161774 -> 75026) with identical rc/eval
         outcomes (the ipin_o1/ipin_dflt + Par pins still hold), so
         byte identity vs the base is lifted. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-search-string-src";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-search-unstring-tgt";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-63] UNSTRING receiver FX must be an elementary alphanumeric (PIC X) item: it is an OCCURS tabl";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-search-in-loop";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      (* Lane 42 R2 option B: the O1 sweep shares this SEARCH
         shape's duplicated exit continuation (O1 UPLC shrinks, e.g.
         r12-ex-search-in-loop O1 text bytes 189470 -> 78471) with identical rc/eval
         outcomes (the ipin_o1/ipin_dflt + Par pins still hold), so
         byte identity vs the base is lifted. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-search-in-func";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|SEARCH A9 VARYING F9 WHEN A9(F9) = 7 CONTINUE END-SEARCH.|};
          {|SEARCH AB VARYING FX WHEN AB(FX) = "AB" CONTINUE END-SEARCH.|};
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      (* Lane 42 R2 option B: the O1 sweep shares this SEARCH
         shape's duplicated exit continuation (O1 UPLC shrinks, e.g.
         r12-ex-search-in-func O1 text bytes 1569663 -> 134093) with identical rc/eval
         outcomes (the ipin_o1/ipin_dflt + Par pins still hold), so
         byte identity vs the base is lifted. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-search-elt-read";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-search-elt-write";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-search-whole-ser";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-search-length";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-search-arith";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      (* Lane 42 R2 option B: the O1 sweep shares this SEARCH
         shape's duplicated exit continuation (O1 UPLC shrinks, e.g.
         r12-sg-search-arith O1 text bytes 153550 -> 75217) with identical rc/eval
         outcomes (the ipin_o1/ipin_dflt + Par pins still hold), so
         byte identity vs the base is lifted. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-search-bytes";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-search-constr";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      (* Lane 42 R2 option B: the O1 sweep shares this SEARCH
         shape's duplicated exit continuation (O1 UPLC shrinks, e.g.
         r12-sg-search-constr O1 text bytes 185694 -> 80857) with identical rc/eval
         outcomes (the ipin_o1/ipin_dflt + Par pins still hold), so
         byte identity vs the base is lifted. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-search-mvsrc";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-search-mvdst";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      (* Lane 42 R2 option B: the O1 sweep shares this SEARCH
         shape's duplicated exit continuation (O1 UPLC shrinks, e.g.
         r12-sg-search-mvdst O1 text bytes 164830 -> 76983) with identical rc/eval
         outcomes (the ipin_o1/ipin_dflt + Par pins still hold), so
         byte identity vs the base is lifted. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-search-mvdstb";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-search-string-src";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-search-unstring-tgt";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] FX is a table field (FX OCCURS 3)";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-search-in-loop";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
       {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      (* Lane 42 R2 option B: the O1 sweep shares this SEARCH
         shape's duplicated exit continuation (O1 UPLC shrinks, e.g.
         r12-sg-search-in-loop O1 text bytes 190078 -> 79385) with identical rc/eval
         outcomes (the ipin_o1/ipin_dflt + Par pins still hold), so
         byte identity vs the base is lifted. *)
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-search-in-func";
     iws = [
       {|01 A9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 AB PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 G9 PIC 9.|};
       {|01 GX PIC X(2).|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|SEARCH A9 VARYING G9 WHEN A9(G9) = 7 CONTINUE END-SEARCH.|};
          {|SEARCH AB VARYING GX WHEN AB(GX) = "AB" CONTINUE END-SEARCH.|};
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-constr";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-using-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "F9";
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[PURP004] PROCEDURE DIVISION USING F9 names no LINKAGE SECTION 01 record";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-using-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-using-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-using-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-using-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-using-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-using-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-using-constr";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-using-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-using-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-using-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-using-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-using-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] FX is a table field (FX OCCURS 3)";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-using-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-using-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = Some "SCRIPT-CONTEXT";
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 OF LKF = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-61] F9 is declared in both WORKING-STORAGE";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9 OF LKF.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-61] F9 is declared in both WORKING-STORAGE";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9 OF LKF) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-61] F9 is declared in both WORKING-STORAGE";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] FX is ambiguous";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-constr";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] FX is ambiguous";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] FX is ambiguous";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-ex-linkws-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 WS-LIMIT PIC 9(5).|};
       {|15 LKF.|};
       {|20 F9 PIC 9 OCCURS 2 TIMES.|};
       {|20 FX PIC X(2) OCCURS 2 TIMES.|}
     ];
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 OF LKF = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-61] F9 is declared in both WORKING-STORAGE";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-single-elt-read";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF F9 = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-single-elt-write";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-single-whole-ser";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-single-length";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = LENGTH OF F9.|};
       {|IF N = 3 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-single-arith";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = F9(1) + 1.|};
       {|IF N = 8 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-single-bytes";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-single-constr";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
     ilinkage = [
       {|LINKAGE SECTION.|};
       {|01 SCRIPT-CONTEXT.|};
       {|05 FILLER PIC X(1).|};
       {|05 FILLER PIC X(1).|};
       {|05 SCRIPT-INFO.|};
       {|10 INPUT-DATA.|};
       {|15 F USAGE DATA.|};
       {|15 EXPECTED USAGE DATA.|}
     ];
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE FUNCTION CONSTR-DATA(F9(1), F) TO D.|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r12_datum_constr;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-single-mvsrc";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE F9(1) TO N.|};
       {|IF N = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-single-mvdst";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE 7 TO F9(1).|};
       {|IF F9(1) = 7 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-single-mvdstb";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|MOVE "AB" TO FX(1).|};
       {|IF FUNCTION EQUALS-BYTES(FX(1), "AB") ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-single-string-src";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|STRING FX(1) DELIMITED BY SIZE INTO B END-STRING.|};
       {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = false;
    };
    {
      iname = "r12-sg-single-unstring-tgt";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|UNSTRING B DELIMITED BY " " INTO FX END-UNSTRING.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Ref "[CBL-62] FX is a table field (FX OCCURS 3)";
      ipin_o1 = (1, -1);
      ipin_dflt = (1, -1);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r12-sg-single-in-loop";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1|};
       {|IF F9(1) = 7 CONTINUE ELSE REJECT END-IF|};
       {|END-PERFORM.|};
       {|ACCEPT.|}
     ];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = true;
      ibase = true;
    };
    {
      iname = "r12-sg-single-in-func";
     iws = [
       {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 FX PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
       {|01 N PIC 9.|};
       {|01 B PIC X(30).|};
       {|01 D USAGE DATA.|};
       {|01 I PIC 9.|}
     ];
     iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF F9 = 7 CONTINUE ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Ref "[CBL-62] F9 is a table field (F9 OCCURS 3)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    (* r12-mx-dupsub-serial: exempt serialise identical to base; single S9T guard changes nothing *)
    {
      iname = "r12-mx-dupsub-serial";
      iws = [
        {|01 G OCCURS 3 TIMES.|};
        {|05 F9 PIC 9 VALUE 7.|};
        {|01 H OCCURS 2 TIMES.|};
        {|05 F9 PIC 9 VALUE 8.|};
        {|01 N PIC 9.|};
        {|01 B PIC X(30).|};
        {|01 D USAGE DATA.|};
        {|01 I PIC 9.|};
        {|01 S9T PIC 9 OCCURS 3 TIMES VALUE 7.|}
      ];
      iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|IF S9T(2) = 7 CONTINUE ELSE REJECT END-IF.|};
        {|MOVE FUNCTION SERIALISE-DATA(F9) TO B.|};
        {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-mx-dupsub-serial-b: byte twin of the mixed serialise cell *)
    {
      iname = "r12-mx-dupsub-serial-b";
      iws = [
        {|01 G2 OCCURS 3 TIMES.|};
        {|05 FX PIC X(2) VALUE "AB".|};
        {|01 H2 OCCURS 2 TIMES.|};
        {|05 FX PIC X(2) VALUE "AB".|};
        {|01 N PIC 9.|};
        {|01 B PIC X(30).|};
        {|01 D USAGE DATA.|};
        {|01 I PIC 9.|};
        {|01 S9B PIC X(2) OCCURS 3 TIMES VALUE "AB".|}
      ];
      iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|IF FUNCTION EQUALS-BYTES(S9B(2), "AB") CONTINUE ELSE REJECT END-IF.|};
        {|MOVE FUNCTION SERIALISE-DATA(FX) TO B.|};
        {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] FX is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-mx-dupws-single-read: decided CBL-62 on the single read; exempt twins untouched *)
    {
      iname = "r12-mx-dupws-single-read";
      iws = [
        {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
        {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
        {|01 N PIC 9.|};
        {|01 B PIC X(30).|};
        {|01 D USAGE DATA.|};
        {|01 I PIC 9.|};
        {|01 S9T PIC 9 OCCURS 3 TIMES VALUE 7.|}
      ];
      iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|IF S9T = 7 ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-mx-dupws-single-read-b: byte twin of the decided-CBL-62 mixed cell *)
    {
      iname = "r12-mx-dupws-single-read-b";
      iws = [
        {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
        {|01 F9 PIC 9 OCCURS 3 TIMES VALUE 7.|};
        {|01 N PIC 9.|};
        {|01 B PIC X(30).|};
        {|01 D USAGE DATA.|};
        {|01 I PIC 9.|};
        {|01 S9B PIC X(2) OCCURS 3 TIMES VALUE "AB".|}
      ];
      iselect = [];
      ilinkage = linkage_unused;
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|IF S9B = "AB" ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] F9 is declared twice in record F9";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-r8-dup-byte-native: R8 F1 bytes probe: exempt multiply-bound array unwraps per PIC exactly as base *)
    {
      iname = "r12-r8-dup-byte-native";
      iws = [
        {|01 G.|};
        {|05 A PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
        {|01 H.|};
        {|05 A PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
        {|01 N PIC 9.|};
        {|01 B PIC X(2).|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 WS-LIMIT PIC 9(5).|}
      ];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|IF FUNCTION EQUALS-BYTES(A(1), "AB") ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] A is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-r8-dup-byte-special: R8 LENGTH-BYTESTRING variant over an exempt array *)
    {
      iname = "r12-r8-dup-byte-special";
      iws = [
        {|01 G.|};
        {|05 A PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
        {|01 H.|};
        {|05 A PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
        {|01 N PIC 9.|};
        {|01 B PIC X(2).|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 WS-LIMIT PIC 9(5).|}
      ];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|IF FUNCTION LENGTH-BYTESTRING(A(1)) = 2 ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] A is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-r8-dup-whole-serialise: R8 F2 probe: exempt own-OCCURS whole read takes the base scalar lift (fault 6) *)
    {
      iname = "r12-r8-dup-whole-serialise";
      iws = [
        {|01 G.|};
        {|05 A PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
        {|01 H.|};
        {|05 A PIC X(2) OCCURS 3 TIMES VALUE "AB".|};
        {|01 N PIC 9.|};
        {|01 B PIC X(2).|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 WS-LIMIT PIC 9(5).|}
      ];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|MOVE FUNCTION SERIALISE-DATA(A) TO B.|};
        {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] A is ambiguous";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-r8-dup-num-cons-bytes: numeric CONS-BYTES probe over an exempt array *)
    {
      iname = "r12-r8-dup-num-cons-bytes";
      iws = [
        {|01 G.|};
        {|05 A PIC 9 OCCURS 3 TIMES VALUE 7.|};
        {|01 H.|};
        {|05 A PIC 9 OCCURS 3 TIMES VALUE 7.|};
        {|01 B PIC X(2).|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 WS-LIMIT PIC 9(5).|}
      ];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|MOVE FUNCTION CONS-BYTES(A(1), "AB") TO B.|};
        {|IF FUNCTION LENGTH-BYTESTRING(B) = 3 ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] A is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-r8-dup-num-constr-tag: R8 F1 CONSTR-tag probe: exempt numeric array unwraps per PIC exactly as base *)
    {
      iname = "r12-r8-dup-num-constr-tag";
      iws = [
        {|01 G.|};
        {|05 A PIC 9 OCCURS 3 TIMES VALUE 7.|};
        {|01 H.|};
        {|05 A PIC 9 OCCURS 3 TIMES VALUE 7.|};
        {|01 D USAGE DATA.|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 F USAGE DATA.|};
        {|15 EXPECTED USAGE DATA.|}
      ];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|MOVE FUNCTION CONSTR-DATA(A(1), F) TO D.|};
        {|IF FUNCTION EQ-DATA(D, EXPECTED) ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = r12_datum_constr;
      ihead = Ref "[CBL-77] A is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-r8-dup-linkage-tag: exempt array under a linkage tag group: base fault identical; bytes differ by the decided lane-80 lift (ibytes false, round-80 r4 note) *)
    {
      iname = "r12-r8-dup-linkage-tag";
      iws = [
        {|01 D USAGE DATA.|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 G.|};
        {|20 TAG PIC 9.|};
        {|15 H.|};
        {|20 TAG PIC 9.|};
        {|15 F USAGE DATA.|}
      ];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|MOVE FUNCTION CONSTR-DATA(TAG OF G, F) TO D.|};
        {|IF FUNCTION EQ-DATA(D, FUNCTION CONSTR-DATA(0, F)) ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = r12_datum_linktag;
      ihead = Returns_unit;
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-r8-dup-alias-single: mixed (A single): identical fault to base; bytes differ by the intended G1 list *)
    {
      iname = "r12-r8-dup-alias-single";
      iws = [
        {|01 G OCCURS 3 TIMES.|};
        {|05 A PIC 9 VALUE 7.|};
        {|05 X REDEFINES A PIC 9.|};
        {|01 H.|};
        {|05 X PIC 9 VALUE 8.|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 WS-LIMIT PIC 9(5).|}
      ];
      iusing = None;
      icopy = None;
      iparas = None;
      ibody = [
        {|IF X = 7 ACCEPT ELSE REJECT END-IF.|}
      ];
      idatum = default_datum;
      ihead = Ref "[CBL-77] X is also declared as a REDEFINES item (X OF G)";
      ipin_o1 = (0, 6);
      ipin_dflt = (0, 6);
      izero = false;
      ibytes = false;
      ibase = true;
    };
    (* r12-r8-budget-whole-serialise: R8 F3 probe: threaded single table reads as the item at budget 0 and default *)
    {
      iname = "r12-r8-budget-whole-serialise";
      iws = [
        {|01 G OCCURS 3 TIMES.|};
        {|05 X PIC 9 VALUE 7.|};
        {|01 B PIC X(30).|};
        {|01 N PIC 9.|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 WS-LIMIT PIC 9(5).|}
      ];
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|IF FUNCTION LENGTH-BYTESTRING(B) > 0 ACCEPT ELSE REJECT END-IF.|}
        ]);
        ("HELPER", [
          {|MOVE FUNCTION SERIALISE-DATA(X) TO B.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    (* r12-r8-budget-whole-eq: threaded EQ-DATA of a single table agrees across budgets and compilers *)
    {
      iname = "r12-r8-budget-whole-eq";
      iws = [
        {|01 G OCCURS 3 TIMES.|};
        {|05 X PIC 9 VALUE 7.|};
        {|01 B PIC X(30).|};
        {|01 N PIC 9.|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 WS-LIMIT PIC 9(5).|}
      ];
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF FUNCTION EQ-DATA(X, X) MOVE 1 TO N ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    (* r12-r8-budget-whole-length: intended G1: LENGTH OF a single table is 3 where base faults; agrees across budgets *)
    {
      iname = "r12-r8-budget-whole-length";
      iws = [
        {|01 G OCCURS 3 TIMES.|};
        {|05 X PIC 9 VALUE 7.|};
        {|01 B PIC X(30).|};
        {|01 N PIC 9.|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 WS-LIMIT PIC 9(5).|}
      ];
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|COMPUTE N = LENGTH OF X.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = false;
    };
    (* r12-r8-budget-whole-null: intended G1: a single table is a non-empty list (NULL-LIST false) where base faults; agrees across budgets *)
    {
      iname = "r12-r8-budget-whole-null";
      iws = [
        {|01 G OCCURS 3 TIMES.|};
        {|05 X PIC 9 VALUE 7.|};
        {|01 B PIC X(30).|};
        {|01 N PIC 9.|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 WS-LIMIT PIC 9(5).|}
      ];
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF FUNCTION NULL-LIST(X) REJECT ELSE MOVE 1 TO N END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = false;
    };
    (* r12-r8-budget-indexed-bytes: indexed single read through a threaded paragraph; agrees across budgets *)
    {
      iname = "r12-r8-budget-indexed-bytes";
      iws = [
        {|01 G OCCURS 3 TIMES.|};
        {|05 X PIC 9 VALUE 7.|};
        {|01 B PIC X(30).|};
        {|01 N PIC 9.|}
      ];
      iselect = [];
      ilinkage = [
        {|LINKAGE SECTION.|};
        {|01 SCRIPT-CONTEXT.|};
        {|05 FILLER PIC X(1).|};
        {|05 FILLER PIC X(1).|};
        {|05 SCRIPT-INFO.|};
        {|10 INPUT-DATA.|};
        {|15 WS-LIMIT PIC 9(5).|}
      ];
      iusing = None;
      icopy = None;
      iparas = Some [
        ("MAIN-LOGIC", [
          {|PERFORM HELPER.|};
          {|PERFORM HELPER.|};
          {|ACCEPT.|}
        ]);
        ("HELPER", [
          {|IF X(1) = 7 MOVE 1 TO N ELSE REJECT END-IF.|}
        ])
      ];
      ibody = [];
      idatum = default_datum;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = false;
    };
]

(* R13 reviewer-r9 cells (lane 29): the F1 gated-helper COUNT programs
   (duplicate-P LINKAGE groups: every G1-G4/CBL-62-touched name is
   multiply bound, so HEAD must be byte-identical to base) and the N3
   match+CONSTR combination in the reviewer's separate-field form
   (single-X, so no byte-identity assertion; the live base check pins
   the shared 0/0 outcome). Pins measured against the base exe
   0a2b269ac at -O1 and default, plus the forced-function zero
   budget. *)
let r13_linkage_dup_p =
  [ "LINKAGE SECTION."; "01 SCRIPT-CONTEXT."; "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1)."; "05 SCRIPT-INFO."; "10 INPUT-DATA.";
    "15 G."; "20 P PIC 9."; "15 H."; "20 P PIC 9.";
    "15 SIGNERS USAGE DATA." ]

let r13_datum_counts = "Constr 0 [Constr 0 [I 0], Constr 0 [I 0], B #00]"

let r13_linkage_match_constr =
  [ "LINKAGE SECTION."; "01 SCRIPT-CONTEXT."; "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1)."; "05 SCRIPT-INFO."; "10 INPUT-DATA.";
    "15 MATCH-D USAGE DATA."; "15 F USAGE DATA.";
    "15 EXPECTED USAGE DATA." ]

let r13_datum_match_constr =
  "Constr 0 [Constr 0 [I 7], List [], Constr 7 []]"

let inv_cells_r13 = [
    {
      iname = "r13-count-sigs-dup-p";
     iws = [
       {|01 N PIC 9.|}
     ];
     iselect = [];
      ilinkage = r13_linkage_dup_p;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = FUNCTION COUNT-SIGNATURES-IN(P, SIGNERS).|};
       {|IF N = 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r13_datum_counts;
      ihead = Ref "[CBL-77] P is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r13-count-outs-dup-p";
     iws = [
       {|01 N PIC 9.|}
     ];
     iselect = [];
      ilinkage = r13_linkage_dup_p;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = FUNCTION COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST("AB", P).|};
       {|IF N = 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r13_datum_counts;
      ihead = Ref "[CBL-77] P is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r13-count-ins-dup-p";
     iws = [
       {|01 N PIC 9.|}
     ];
     iselect = [];
      ilinkage = r13_linkage_dup_p;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|COMPUTE N = FUNCTION COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST("AB", P).|};
       {|IF N = 0 ACCEPT ELSE REJECT END-IF.|}
     ];
      idatum = r13_datum_counts;
      ihead = Ref "[CBL-77] P is ambiguous";
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = true;
    };
    {
      iname = "r13-match-constr";
     iws = [
       {|01 X PIC 9 OCCURS 3 TIMES VALUE 7.|};
       {|01 D USAGE DATA.|}
     ];
     iselect = [];
      ilinkage = r13_linkage_match_constr;
      iusing = None;
      icopy = None;
      iparas = None;
     ibody = [
       {|EVALUATE MATCHING MATCH-D|};
       {|WHEN CONSTR 0 (X)|};
       {|MOVE FUNCTION CONSTR-DATA(X, F) TO D|};
       {|IF FUNCTION EQ-DATA(D, EXPECTED) CONTINUE ELSE REJECT END-IF|};
       {|WHEN OTHER REJECT END-EVALUATE.|};
       {|ACCEPT.|}
     ];
      idatum = r13_datum_match_constr;
      ihead = Par;
      ipin_o1 = (0, 0);
      ipin_dflt = (0, 0);
      izero = true;
      ibytes = false;
      ibase = true;
    };
]


let inv_class c =
  match c.ihead, c.ipin_o1 with
  | Par, _ -> "parity";
  | Returns_unit, _ -> "unit";
  | Ref _, (1, _) -> "fault";
  | Ref _, _ -> "positive"

let inv_suite =
  List.map
    (fun c -> ("matrix invariant " ^ c.iname) >:: run_inv_cell c)
    (inv_cells @ inv_cells_r12 @ inv_cells_r13)

let test_inv_stats _ =
  let count cls =
    List.length
      (List.filter
         (fun c -> inv_class c = cls)
         (inv_cells @ inv_cells_r12 @ inv_cells_r13))
  in
  Printf.printf "invariant: %d cells (%d parity, %d unit, %d fault, %d positive)\n"
    (List.length (inv_cells @ inv_cells_r12 @ inv_cells_r13))
    (count "parity") (count "unit") (count "fault") (count "positive")

(* ---------- suite ---------- *)

let all_templates = all_r_templates @ w_templates

let a_cells =
  List.concat_map
    (fun t ->
      List.map (fun sh -> ounit_name "unsub" t sh >:: test_a t sh) t.shapes)
    all_templates

let b_cells =
  List.concat_map
    (fun t ->
      match t.sub_kind with
      | SubNA -> []
      | SubNone | SubOperand ->
          List.map
            (fun sh -> ounit_name "sub" t sh >:: test_b t sh)
            t.shapes)
    all_templates

let compare_tests =
  List.map
    (fun t -> ("matrix compare " ^ t.stmt ^ "/" ^ t.tid) >:: test_form_compare t)
    all_templates

let whole_suite =
  List.map
    (fun w -> ("matrix whole " ^ w.wstmt ^ "/" ^ w.wid) >:: test_whole w)
    whole_tests

let fixed_suite =
  (List.map
     (fun (label, body) ->
       ("matrix loc " ^ label) >:: test_loc ~label ~body ~line:1 ~col:11)
     loc_cases)
  @ [ "matrix loc corresponding" >:: test_loc_corresponding ]
  @ [
      "matrix lkroot bare"
      >:: test_lkroot ~label:"bare" ~stmt:"MOVE X TO N.";
      "matrix lkroot qualified"
      >:: test_lkroot ~label:"qualified" ~stmt:"MOVE X OF INPUT-DATA TO N.";
      "matrix lkroot multi"
      >:: test_lkroot ~label:"multi"
           ~stmt:"MOVE X OF INPUT-DATA OF SCRIPT-INFO OF SCRIPT-CONTEXT TO N.";
      "matrix ambiguous scalar compiles" >:: test_amb_fp;
      "matrix ambiguous qualified exempt" >:: test_amb_qual_exempt;
      "matrix qualifier-dropping base premise" >:: test_qual_flatten_base;
      "matrix redefines table parity" >:: test_redefines_table;
      "matrix r5 select shadow" >:: test_r5_select_shadow;
      "matrix r5 select whole" >:: test_r5_select_whole;
      "matrix r5 alias wide" >:: test_r5_alias_wide;
      "matrix r5 alias identity" >:: test_r5_alias_identity;
      "matrix r5 pattern in loop" >:: test_r5_pattern_in_loop;
      "matrix r6 pattern read in loop" >:: test_r6_pattern_read_in_loop;
      "matrix r6 flat alias move source" >:: test_r6_flat_alias_move_source;
      "matrix r6 flat alias move dest" >:: test_r6_flat_alias_move_dest;
      "matrix hash integer slot" >:: test_hash_integer_slot;
      "matrix r10 select in loop" >:: test_r10_select_in_loop;
      "matrix r10 select duplicate" >:: test_r10_select_duplicate;
      "matrix r10 pattern duplicate in loop"
      >:: test_r10_pattern_duplicate_in_loop;
      "matrix r10 redefines single in loop"
      >:: test_r10_redefines_single_in_loop;
      "matrix r10 duplicate in loop" >:: test_r10_duplicate_in_loop;
      "matrix r10 search binder in loop" >:: test_r10_search_in_loop;
      "matrix r10 search binder duplicate" >:: test_r10_search_duplicate;
      "matrix r10 map binder variants" >:: test_r10_map_binder_variants;
      "matrix r10 function param forced" >:: test_r10_function_param_forced;
      "matrix r10 function two hop" >:: test_r10_function_two_hop;
      "matrix r10 function param loop" >:: test_r10_function_param_loop;
      "matrix r10 function param duplicate"
      >:: test_r10_function_param_duplicate;
      "matrix r10 function single positive"
      >:: test_r10_function_single_positive;
      "matrix r5 fullwidth whole" >:: test_r5_fw_whole;
      "matrix r5 table subscript" >:: test_r5_table_sub;
      "matrix r5 partial parity" >:: test_r5_partial_parity;
      "matrix r5 narrow chain parity" >:: test_r5_narrow_chain_parity;
      "matrix scalar dynamic call target" >:: test_call_scalar_target;
      "matrix multilevel fallback" >:: test_multilevel;
      "matrix search varying binder" >:: test_search_varying_binder;
      "matrix arm bind binder" >:: test_arm_bind_binder;
      "matrix set-numeric-to-true parity" >:: test_set88_num_parity;
      "matrix move-to-88 parity" >:: test_move_to_88_parity;
      "matrix qualified write parity" >:: test_qualified_write_parity;
      "matrix qualified subscript parity" >:: test_qualified_sub_parity;
      "matrix redefines subscript parity" >:: test_redefines_sub_parity;
      "matrix nodiv initialize"
      >:: test_nodiv ~label:"initialize" ~ws:nodiv_ws
           ~body:[ "INITIALIZE G."; "ACCEPT." ]
           ~linkage:linkage_unused;
      "matrix nodiv omitted"
      >:: test_nodiv ~label:"omitted" ~ws:nodiv_ws
           ~body:[ "IF X IS OMITTED ACCEPT ELSE REJECT END-IF." ]
           ~linkage:linkage_unused;
      "matrix nodiv datum-from"
      >:: test_nodiv ~label:"datum-from" ~ws:nodiv_ws
           ~body:[ "ASSERT OUTPUT 0 HAS-DATUM FROM X."; "ACCEPT." ]
           ~linkage:linkage_unused;
      "matrix nodiv varying-map"
      >:: test_nodiv ~label:"varying-map" ~ws:nodiv_ws
           ~body:
             [
               "PERFORM VARYING K, V IN X MOVE 1 TO N END-PERFORM.";
               "ACCEPT.";
             ]
           ~linkage:linkage_unused;
      "matrix nodiv disclose"
      >:: test_nodiv ~label:"disclose"
           ~ws:(nodiv_ws @ [ "01 B PIC 9." ])
           ~body:[ "MOVE X TO B WITH DISCLOSURE."; "ACCEPT." ]
           ~linkage:linkage_unused;
      "matrix nodiv display-88"
      >:: test_nodiv ~label:"display-88"
           ~ws:
             [
               "01 G OCCURS 3 TIMES.";
               "05 X PIC 9 VALUE 7.";
               "88 READY VALUE 7.";
               "01 N PIC 9 VALUE 0.";
             ]
           ~body:[ "DISPLAY READY."; "ACCEPT." ]
           ~linkage:linkage_unused;
      "matrix order61 add" >:: test_order61 "add" "ADD 1 TO LK-I.";
      "matrix order61 move" >:: test_order61 "move" "MOVE 7 TO LK-I.";
      "matrix order61 inspect"
      >:: test_order61 "inspect" "INSPECT A TALLYING LK-I FOR ALL NEEDLE.";
      "matrix order62 string-target" >:: test_order62_string_target;
      "matrix order62 string-pointer-linkage"
      >:: test_order62_string_pointer_linkage;
      "matrix element string-source" >:: test_element_string_source;
      "matrix element string-target" >:: test_element_string_target;
      "matrix string-delim numeric divergence"
      >:: test_string_delim_numeric_divergence;
      "matrix interplay single-table-string-cbl62"
      >:: test_interplay_single_table_string_cbl62;
      "matrix movecorr no-match" >:: test_movecorr_nomatch;
      "matrix movecorr dest exempt" >:: test_movecorr_dest_exempt;
      "matrix groupmove member exempt" >:: test_groupmove_member_exempt;
      "matrix arm bind binder reads" >:: test_arm_bind_binder_reads;
      "matrix r4 pattern write" >:: test_r4_pattern_write;
      "matrix r4 pattern shadow" >:: test_r4_pattern_shadow;
      "matrix r4 matching bind malformed" >:: test_r4_matching_bind_malformed;
      "matrix r4 group redefines" >:: test_r4_group_redefines;
      "matrix r4 redefines loop" >:: test_r4_redefines_loop;
      "matrix r4 qualified matching table" >:: test_r4_qualified_matching_table;
      "matrix r4 qualified matching scalar" >:: test_r4_qualified_matching_scalar;
      "matrix r4 qualified validate time" >:: test_r4_qualified_validate_time_scalar;
      "matrix r4 qualified validate signature" >:: test_r4_qualified_validate_signature_scalar;
      "matrix r4 dynamic data un-i" >:: test_r4_dynamic_data_un_i;
      "matrix r4 dynamic data whole" >:: test_r4_dynamic_data_whole;
      "matrix r4 dynamic string target" >:: test_r4_dynamic_string_target;
      "matrix r4 root whole" >:: test_r4_root_whole;
    ]
  @ test_r4_root_positions
  @ test_r4_dynamic_ws_scalar
  @ test_r4_data_batch
  @ test_r4_whole_static_batch
  @ test_r4_whole_dynamic_batch
  @ test_r4_dynamic_call_batch

let test_stats _ =
  let n_a = List.length a_cells in
  let n_b = List.length b_cells in
  let per_stmt =
    List.fold_left
      (fun acc t ->
        let n = List.length t.shapes in
        let b =
          match t.sub_kind with SubNA -> 0 | _ -> n
        in
        let cur =
          match List.assoc_opt t.stmt acc with None -> 0 | Some c -> c
        in
        (t.stmt, cur + n + b) :: List.remove_assoc t.stmt acc)
      [] all_templates
  in
  let per_whole =
    List.fold_left
      (fun acc (w : whole) ->
        let cur =
          match List.assoc_opt w.wstmt acc with None -> 0 | Some c -> c
        in
        (w.wstmt, cur + 1) :: List.remove_assoc w.wstmt acc)
      [] whole_tests
  in
  Printf.printf "matrix: %d templates, %d whole, %d unsub cells, %d sub cells\n"
    (List.length all_templates)
    (List.length whole_tests)
    n_a n_b;
  List.iter
    (fun (s, n) -> Printf.printf "matrix stmt %s: %d cells\n" s n)
    (List.sort compare (per_stmt @ per_whole));
  Printf.printf "matrix fixed cases: %d\n" (List.length fixed_suite)

let suite =
  "reg_CBL62_operand_matrix"
  >::: a_cells @ b_cells @ compare_tests @ whole_suite @ fixed_suite
       @ inv_suite
       @ [ "matrix-stats" >:: test_stats; "matrix-invariant-stats" >:: test_inv_stats ]


let () = run_test_tt_main suite

