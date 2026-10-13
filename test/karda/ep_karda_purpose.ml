(* EP-KARDA M1 — the six-purpose matrix contexts.

   The shape table and the six arms are copied from
   test/pascard/test_gen10_context_purpose.ml:99-171 ([known_purposes],
   [script_info_shape], [script_info_of_purpose], [with_script_info],
   [context_of_purpose]): Minting is Constr 0 [CurrencySymbol], Rewarding is
   Constr 2 [Credential], Certifying is Constr 3 [Integer; TxCert], Voting is
   Constr 4 [Voter], Proposing is Constr 5 [Integer; ProposalProcedure]. The
   spending and minting bases are built locally in the locked-route teaching
   style (cf. test/karda/test_karda_locked_route.ml:99-191) so validity,
   signatories, mint and datum stay under caller control. Added here: the
   malformed script info ([malformed_script_info], [malformed_context]). *)

module Purpose = Cabol_kernel.Script_context
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let known_purposes =
  [ Purpose.Spending; Purpose.Minting; Purpose.Rewarding; Purpose.Certifying;
    Purpose.Voting; Purpose.Proposing ]

let purpose_name = function
  | Purpose.Spending -> "spending"
  | Purpose.Minting -> "minting"
  | Purpose.Rewarding -> "rewarding"
  | Purpose.Certifying -> "certifying"
  | Purpose.Voting -> "voting"
  | Purpose.Proposing -> "proposing"

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

let hex_val c =
  match c with
  | '0' .. '9' -> Char.code c - Char.code '0'
  | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
  | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
  | _ -> invalid_arg "ep_karda_purpose: bad hex"

let fb (hex : string) : U.data =
  let n = String.length hex in
  if n mod 2 <> 0 then invalid_arg "ep_karda_purpose: odd hex length";
  let out = Bytes.create (n / 2) in
  for k = 0 to (n / 2) - 1 do
    Bytes.set out k
      (Char.chr ((hex_val hex.[2 * k] * 16) + hex_val hex.[(2 * k) + 1]))
  done;
  U.B out

let closure_data closed = constr (if closed then 1 else 0) []

type extended = Finite of int | Neg_inf | Pos_inf

let bound_data ~closed (extended : extended) =
  let ext =
    match extended with
    | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
    | Neg_inf -> constr P.Interval.Extended.neg_inf_tag []
    | Pos_inf -> constr P.Interval.Extended.pos_inf_tag []
  in
  constr P.Interval.Bound.constr_tag [ ext; closure_data closed ]

let interval_data ~(lower_closed : bool) (lower : extended)
    ~(upper_closed : bool) (upper : extended) =
  constr P.Interval.constr_tag
    [ bound_data ~closed:lower_closed lower;
      bound_data ~closed:upper_closed upper ]

let value_map lovelace = U.Map [ (b "", U.Map [ (b "", i lovelace) ]) ]
let no_output_datum = constr P.OutputDatum.no_datum_tag []
let ledger_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]

let txout address value =
  constr P.TxOut.constr_tag
    [ ledger_address address; value; no_output_datum; nothing ]

let txin address value =
  constr 0 [ constr 0 [ b "in_tx"; i 0 ]; txout address value ]

(** The 16-field teaching TxInfo with caller-built validity, signatories and
    mint. *)
let txinfo ~(valid_range : U.data) ~(signatories : U.data list)
    ~(mint : U.data) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ dlist [ txin pkh_b (value_map 10) ];
      empty_list;
      dlist [ txout pkh_b (value_map 5) ];
      i 0;
      mint;
      empty_list;
      empty_map;
      valid_range;
      dlist signatories;
      empty_map;
      empty_map;
      b "ep-karda-matrix-tx";
      empty_map;
      empty_list;
      nothing;
      nothing ]

(** The teaching VestingDatum: Constr 0 [beneficiary: PubKeyHash; deadline:
    POSIXTime]. *)
let vesting_datum ~beneficiary ~deadline =
  constr 0 [ fb beneficiary; i deadline ]

let default_datum () = vesting_datum ~beneficiary:pkh_a ~deadline:2000

let script_info_shape = function
  | Purpose.Spending -> (P.ScriptInfo.spending_tag, 2)
  | Purpose.Minting -> (P.ScriptInfo.minting_tag, 1)
  | Purpose.Rewarding -> (P.ScriptInfo.rewarding_tag, 1)
  | Purpose.Certifying -> (P.ScriptInfo.certifying_tag, 2)
  | Purpose.Voting -> (P.ScriptInfo.voting_tag, 1)
  | Purpose.Proposing -> (P.ScriptInfo.proposing_tag, 2)

let pubkey_credential pkh = U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ])
let dummy_tx_cert = U.Constr (Z.zero, [ pubkey_credential "cert-cred" ])
let dummy_voter = U.Constr (Z.zero, [ pubkey_credential "voter-pkh" ])

let dummy_proposal_procedure =
  U.Constr (Z.zero, [ U.I Z.zero; pubkey_credential "proposal-cred" ])

let minting_policy = String.make 28 'p'

let script_info_of_purpose ~datum purpose =
  let tag, _arity = script_info_shape purpose in
  match purpose with
  | Purpose.Spending ->
      U.Constr
        (Z.of_int tag, [ constr 0 [ b "in_tx"; i 0 ]; just datum ])
  | Purpose.Minting -> U.Constr (Z.of_int tag, [ b minting_policy ])
  | Purpose.Rewarding ->
      U.Constr (Z.of_int tag, [ pubkey_credential "reward-cred" ])
  | Purpose.Certifying ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_tx_cert ])
  | Purpose.Voting -> U.Constr (Z.of_int tag, [ dummy_voter ])
  | Purpose.Proposing ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_proposal_procedure ])

let with_script_info script_info = function
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

(** A ScriptContext of the given purpose shape over a teaching TxInfo. The
    redeemer defaults to [I 0]; the spending arm carries [~datum]. *)
let context_of_purpose ?(lower_closed = true) ?(lower = Finite 2000)
    ?(upper_closed = true) ?(upper = Pos_inf) ?(signatories = []) ?(mint = None)
    ?(datum = None) ?(redeemer = None) purpose =
  let datum = match datum with Some d -> d | None -> default_datum () in
  let redeemer = match redeemer with Some r -> r | None -> i 0 in
  let mint = match mint with Some m -> m | None -> U.Map [] in
  let txinfo_data =
    txinfo
      ~valid_range:(interval_data ~lower_closed lower ~upper_closed upper)
      ~signatories ~mint ()
  in
  constr P.ScriptContext.constr_tag
    [ txinfo_data; redeemer; script_info_of_purpose ~datum purpose ]

(** A script info no purpose accepts: a bad Constr tag. *)
let malformed_script_info = constr 7 []

let malformed_context ?(lower_closed = true) ?(lower = Finite 2000)
    ?(upper_closed = true) ?(upper = Pos_inf) ?(signatories = []) () =
  let txinfo_data =
    txinfo
      ~valid_range:(interval_data ~lower_closed lower ~upper_closed upper)
      ~signatories ~mint:(U.Map []) ()
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; malformed_script_info ]
