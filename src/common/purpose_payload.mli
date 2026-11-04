(** Lane 48r2 S1: the purpose payload law in one table.

    Plutus V3 (Conway) ScriptInfo shapes per purpose: the constructor
    tag, the field count, the first-level Data kind of every field, and
    the nested constructor tags the ledger fixes (Credential 0|1,
    TxOutRef 0, Maybe 0|1, TxCert 0..10, Voter 0..2, ProposalProcedure 0
    around a 0..6 governance action). Per-variant field arities inside
    TxCert/Voter/GovernanceAction are the readers' business (the family
    checks the envelope). Datum and redeemer contents are user data and
    never checked. No byte widths are checked (the family checks kinds
    only).

    Every language keeps its own lowering and check policy, but takes
    these facts from here instead of hardcoding them. *)

type kind = Data_constr | Data_map | Data_list | Data_int | Data_bytes
(** First-level Data kinds, in chooseData branch order. *)

type nested =
  | Txoutref  (** [Constr 0 [TxId Bytes; Integer]] *)
  | Credential  (** [Constr 0|1 [Bytes]] *)
  | Maybe_datum  (** [Constr 0 [datum] | Constr 1 []] *)
  | Txcert  (** [Constr tag] with [tag < txcert_tag_bound]; envelope only *)
  | Voter  (** [Constr tag] with [tag < voter_tag_bound]; envelope only *)
  | Proposal_procedure  (** [Constr 0 [Lovelace; Credential; Gov_action]] *)
  | Gov_action  (** [Constr tag] with [tag < gov_action_tag_bound]; envelope only *)

type field = { kind : kind; nested : nested option }

type spec = { tag : int; fields : field list }

type purpose = Spending | Minting | Rewarding | Certifying | Voting | Proposing

val spec : purpose -> spec
(** The ScriptInfo law per purpose: constructor tag plus one entry per
    field. *)

val txoutref_tag : int
(** [0]. *)

val txoutref_arity : int
(** [2]. *)

val txoutref_field_kinds : kind list
(** [[Data_bytes; Data_int]]. *)

val credential_tags : int list
(** [[0; 1]]. *)

val credential_arity : int
(** [1]. *)

val credential_field_kind : kind
(** [Data_bytes]. *)

val maybe_just_tag : int
(** [0]. *)

val maybe_nothing_tag : int
(** [1]. *)

val maybe_just_arity : int
(** [1]; the datum itself is user data. *)

val maybe_nothing_arity : int
(** [0]. *)

val txcert_tag_bound : int
(** [11]: TxCert tags are 0..10. *)

val voter_tag_bound : int
(** [3]: Voter tags are 0..2. *)

val proposal_procedure_tag : int
(** [0]. *)

val proposal_procedure_arity : int
(** [3]: Lovelace, return address, governance action. *)

val proposal_deposit_kind : kind
(** [Data_int]. *)

val gov_action_tag_bound : int
(** [7]: GovernanceAction tags are 0..6. *)

val txinfo_tag : int
(** [0]. *)

val txinfo_arity : int
(** [16]: the Conway TxInfo field count. *)

val script_context_tag : int
(** [0]. *)

val script_context_arity : int
(** [3]: TxInfo, redeemer, ScriptInfo. *)

val index_kind : kind
(** [Data_int]: the certifying and proposing index fields. *)
