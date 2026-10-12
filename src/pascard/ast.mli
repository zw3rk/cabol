(** Minimal PasCard host IR (Gate 3 product track).

    Not a full language surface — just enough hand AST to lower through
    [Cabol_backend.Cps_builder] under [No_fields] and prove
    [Compile.compile_from_cps] end-to-end.

    [Seq] currently only chains [Require] / [RequireLovelaceLeq] /
    [RequireValueLeq] (or terminals [Accept]/[Reject]) on the left; see
    [Lower].

    [Var] / [Let] (C01 step 4): opaque param/local names only — no field
    select. Residual [Eq (Var|Int, Var|Int)] lowers to CPS [PEq]; residual
    [Lt]/[Le] with [Var] still fail lower. *)

type expr =
  | Unit
  | Bool of bool
  | Int of int
  | Var of string
  (** Opaque name: program param or [Let]-bound; lowers to [TVar]. *)
  | Context_redeemer of {
      context : string;
      projection : string;
    }
  (** Structural Wirth entry projection; never a dotted variable string. *)
  | Eq of expr * expr
  (** Host-fold when both sides fold to constant [Int] or [Bool]; residual
      [Var]/[Int] (with ≥1 [Var]) → CPS [PEq] (EqualsInteger). *)
  | Ne of expr * expr
  (** Inequality; host-fold or residual inverted [PEq] via [If]. *)
  | Lt of expr * expr
  (** Host-fold constant [Int]; residual [Var]/[Int] → CPS [PLt]. *)
  | Le of expr * expr
  (** Host-fold constant [Int]; residual [Var]/[Int] → CPS [PLte]. *)
  | Add of expr * expr
  (** Integer add; host-fold [Int]; residual → CPS [PAdd]. *)
  | Call of string * expr list
  (** Pure function application; inlined from [fun_decl]s. *)
  | Not of expr
  (** Boolean prefix [not e]. Host-folds constant [Bool]; [not] of a Cardano
      membership expression is rewritten to [Require_cardano] before lower. *)
  | Cardano of cardano_predicate
  (** First-class Cardano membership used as a boolean
      ([ctx.tx.SignedBy(name)]). Does not host-fold; rewrite to
      [Require_cardano] so the residual signer walk is unchanged. *)
  | When_arm of {
      pat_tag : int;
      (** Constructor tag index from [type … variant …] declaration order. *)
      pat_binds : (string * int) list;
      (** Field binds [when Tag(amount)] → [(bind_name, field-index)]. *)
      pat_label : string;
      (** Source constructor label ([Claim]) for diagnostics. *)
    }
  (** Variant constructor pattern in a [case] arm (W15 / PASC-1/2). *)

and cardano_predicate =
  | Cardano_signed_by of string
  | Cardano_signer_count_at_least of int * string list
  | Cardano_validity_starts_at_or_after of int
  | Cardano_value_paid_to_at_least of string * int
  | Cardano_always_accept
      (** FC00: imposes no condition of its own, stated explicitly. It is NOT
          the same as omitting the predicate: a bare [accept] takes the host
          path and emits no residual at all (W10-D007), so the policy has to
          be sayable. The lowering still carries the S-02 purpose gate, so the
          program does read the ScriptContext and does decide on-chain. *)
  | Cardano_redeemer_message of string
      (** FC02: the redeemer must equal this message exactly. *)
  | Cardano_redeemer_sha256 of string
      (** FC06: the redeemer must be a preimage of this hex digest. *)
  | Cardano_authority of string * int
      (** FC04: this TxOutRef must be spent, which makes the mint one-shot. *)
  | Cardano_mints_one
      (** FC04: the policy must mint exactly one token. *)
  | Cardano_authority_txid of {
      tx_id : string;
          (** The DECODED 32-byte TxId payload: the dotted
              [Context.Tx.AuthoritySpent("<64-hex>", i)] era-clause form
              decodes at parse under the PASC-P5-E010 exactly-64-hex law.
              The legacy [require-authority] atom keeps its raw spelling in
              [Cardano_authority]. *)
      index : int;
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
          (** Half-open 1-based span of the quoted TxId literal. *)
    }
      (** R3 mint wave (residual-closure 2026-10-05): additive era-clause
          twin of [Cardano_authority] for the dotted mint-view spelling —
          same lowering slot (the Minting plan's authority reference), with
          the payload already ledger-decoded. *)
  | Cardano_signed_by_datum of string * int
      (** The required signer is field [snd] (0-based) of the spending datum,
          decoded as bytes, instead of a literal baked into the artifact.
          Field name and index come from the record named in
          [params <name>: <Record>]; resolved at parse time. *)
  | Cardano_validity_datum of string * int
      (** The validity lower bound is field [snd] (0-based) of the spending
          datum, decoded as an integer, instead of a literal. *)
  | Cardano_signed_by_datum_record of {
      field : string;
      index : int;
      record : string;
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
    }
  (** Additive located twin of {!Cardano_signed_by_datum}; [record] is the
      params/[as] selected type, never inferred from field+index. *)
  | Cardano_validity_datum_record of {
      field : string;
      index : int;
      record : string;
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
    }
  (** Additive located twin of {!Cardano_validity_datum}. *)
  | Cardano_signed_by_datum_ref of {
      record : string;
      field : string;
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
    }
  (** QR route-landing (gap-closure 2026-10-03): locked-surface signer leg
      reading [field] of a module-imported datum record (bound through the
      [uses] clause and an [as] downcast). The record is not declared
      in-file, so no positional index exists at parse time; the form parses
      and lowering refuses it fail-closed. *)
  | Cardano_validity_datum_ref of {
      record : string;
      field : string;
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
    }
  (** QR route-landing validity twin of
      {!Cardano_signed_by_datum_ref}. *)
  | Cardano_signed_by_param of {
      name : string;
          (** A PAS-26 script parameter declared on the locked params line
              ([PaymentKeyHash]); the required signer is the parameter's
              sidecar value, substituted into the applied instance at
              compile time — never a literal in the artifact's source. *)
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
          (** Half-open 1-based span of the parameter-use site. *)
    }
  (** PAS-26 (residual-closure 2026-10-05): locked-surface signer leg whose
      operand is a declared script parameter. Lowers to the param-bound
      residual: the leading binder decodes [unBData] and the signer walk
      checks membership against it. *)
  | Cardano_validity_param of {
      name : string;
          (** A PAS-26 script parameter declared on the locked params line
              ([Integer]); the validity lower bound is the parameter's
              sidecar value. *)
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
    }
  (** PAS-26 validity twin of {!Cardano_signed_by_param}. *)
  | Cardano_signed_by_redeemer
      (** The required signer is the bound redeemer
          ([redeemer <name>: bytes]), decoded at run time, instead of a
          literal baked into the artifact. Reachable only through the
          script-argument record surface. *)
  | Cardano_validity_redeemer
      (** The validity lower bound is the bound redeemer
          ([redeemer <name>: int]), decoded at run time, instead of a
          literal. *)
  | Cardano_signed_by_name of string * int
      (** [require <ctx>.tx.SignedBy(<name>)] on the narrowing surface,
          before the narrowing pass resolves [name]; [snd] is the require
          line. Rewritten to a [_datum] / [_redeemer] form or a located
          error — an unresolved name is an error, never a literal. *)
  | Cardano_signed_by_name_located of {
      name : string;
      start_p : Lexing.position;
      end_p : Lexing.position;
    }
      (** Located twin of {!Cardano_signed_by_name} for Menhir spans. *)
  | Cardano_validity_name of string * int
      (** [require <ctx>.tx.Validity.StartsAtOrAfter(<name>)], the Validity
          twin of {!Cardano_signed_by_name}. *)
  | Cardano_validity_name_located of {
      name : string;
      start_p : Lexing.position;
      end_p : Lexing.position;
    }
      (** Located twin of {!Cardano_validity_name} for Menhir spans. *)
(** Canonical Wirth-shaped predicates backed by the residual ScriptContext
    builders. Names retain their source spelling. *)

type stmt =
  | Accept
  | Reject of string
  | If of expr * stmt * stmt
  | Seq of stmt * stmt
  | Let of string * expr * stmt
  (** [Let (x, e, body)] — bind [x] to [e], then [body]. *)
  | Require of expr * string
  (** If [expr] folds to [Bool true] (or [Int] ≠ 0), continue as unit
      success for [Seq]; if false/0, [Reject] with [message]. [Unit] expr
      → reject ["require unit"]. Standalone (not in [Seq]) success →
      [Accept]. Constant [Eq]/[Lt]/[Le] host-fold first; residual
      [Eq (Var|Int, …)] keeps structure as [If] + CPS [PEq]. *)
  | Require_cardano of cardano_predicate
  (** Canonical [require Context.…] predicate. *)
  | RequireLovelaceLeq of { need : int; have : int; message : string }
  (** Host-side check using [Cabol_kernel.Value] / [Types.Lovelace] at lower
      time (static fixtures only — not on-chain Value yet).
      [Value.leq need_v have_v]: success continues / [Accept]; else [Reject message]. *)
  | RequireValueLeq of {
      need_lovelace : int;
      have_lovelace : int;
      need_assets : (string * string * int) list;
          (** [(policy, token_name, amount)] non-ADA assets. *)
      have_assets : (string * string * int) list;
      message : string;
    }
  (** Multi-asset host [Value.leq]: build need/have via [of_lovelace] +
      [singleton] + [add], then [Value.leq need have] at lower time. *)
  | Call_stmt of string * expr list
  (** Statement call: inlines a [Block] function (param [Let]s + body). *)
  | Case of { scrut : expr; arms : (expr * stmt) list; default : stmt }
  (** Variant [case scrut when Pat … end-case]. [When_arm] patterns lower to
      residual on-chain tag dispatch + field projection; plain-operand
      patterns stay host-equality (legacy [nest_case]). *)
  | Narrow of {
        nw_subject : narrow_subject;
        nw_claim : narrow_claim;
        nw_body : stmt;
    }
  (** m8 narrowing [with <subject> as <claim> do <body>] — proves a
      constructor and rejects otherwise; opens the proven constructor's
      fields into scope, bounded by [nw_body]. Narrowing [ctx.script]
      states the purpose (S-02); narrowing [datum] discharges the Maybe. *)

and narrow_subject =
  | Narrow_path of { root : string; selector : string; line : int }
  (** A projection of the script argument ([ctx.script] / [ctx.redeemer]);
      the selector is validated against
      [Cabol_common.Ledger_v3.script_context]. *)
  | Narrow_path_located of {
      root : string;
      selector : string;
      start_p : Lexing.position;
      end_p : Lexing.position;
    }
  (** Located twin of {!Narrow_path} for Menhir spans. *)
  | Narrow_name of { name : string; line : int }
  (** A name an enclosing narrowing opened ([datum]). *)
  | Narrow_name_located of {
      name : string;
      start_p : Lexing.position;
      end_p : Lexing.position;
    }
  (** Located twin of {!Narrow_name} for Menhir spans. *)

and narrow_claim =
  | Claim_variant of string
  (** A [ScriptInfo] variant, canonical; resolved through
      [Ledger_v3.script_info]. *)
  | Claim_name of string
  (** A declared record type ([datum] narrowing) or an element type word
      ([redeemer] narrowing), as written. *)

(** Host-side redeemer tag for fixtures / tests (not Plutus [Data]).

    Distinct from on-chain redeemer payload decode. Parse sets this from
    a [redeemer …] header line; not lowered into CPS. *)
type redeemer_tag =
  | Unit
  | Int of int
  | Bool of bool
  | Opaque

(** Plutus Vx target declared in the source ([plutus v1|v2|v3]). Mirrors
    [Cabol_backend.Backend_config.target]; the mapping lives in the compile
    route so the AST stays backend-free. *)
type target_version =
  | Cardano_uplc_v1
  | Cardano_uplc_v2
  | Cardano_uplc_v3

(** The element a [redeemer <name>: <elem>] binding decodes at run time.
    Mirrors [Residual_sc_fragment.datum_element] without a backend dep. *)
type redeemer_element =
  | Redelem_bytes
      (** [redeemer <name>: bytes] — a PubKeyHash-shaped operand. *)
  | Redelem_int
      (** [redeemer <name>: int] — a PosixTime-shaped operand. *)

(** The [redeemer …] header of the script-argument record surface. [_] is
    the explicit ignore marker: the redeemer exists under every purpose, so
    saying nothing about it had to become saying-ignored. *)
type script_redeemer =
  | Redeemer_ignored
  | Redeemer_bound of { name : string; element : redeemer_element }

(** The script-argument record surface
    ([params <Name>: ScriptContext (of <Record>)?]): the V3 script argument
    is one [ScriptContext] record, named here and reached by projection.
    The declared [plutus …] version rides in [program.target] — it is a
    program-level fact, not a property of the binding.

    The m8 narrowing surface binds the same one argument
    ([params <Name>: ScriptContext], no [of], no purpose line, no redeemer
    line): there the purpose is stated by narrowing [ctx.script] and the
    redeemer, when read at all, by narrowing [ctx.redeemer]. *)
type script_argument = {
  context_name : string;
      (** The name the source bound the ScriptContext parameter to. *)
  redeemer : script_redeemer;
      (** m8: [Redeemer_ignored] until the narrowing pass rewrites it to
          the binding a [ctx.redeemer] narrowing proves. *)
  narrowed : bool;
      (** True iff this is the m8 narrowing surface — the compile route
          then gates the program with [declare_purpose] of the narrowed
          variant, so the narrowing itself is the S-02 gate. *)
}

(** Optional surface schema declaration (PASC-1): name + version +
    ordered [field:type] pairs. Fingerprint via [Cabol_kernel.Schema]. *)
type schema_decl = {
  schema_name : string;
  schema_version : int;
  fields : (string * string) list;
}

(** One PAS-26 script parameter declared on the locked params line
    ([params ctx: <Module>.ScriptContext; fee: PaymentKeyHash;]).

    A declared parameter is a LEADING binder (SUB-PARAM-1): its value never
    appears in source text — it arrives at compile time from the deployment
    sidecar through [Backend_config.script_params], and the compiler emits
    the APPLIED instance, whose hash is the deployment hash. The context
    binding above the parameters is the script's single V3 argument, NOT a
    parameter: it never appears in the sidecar. *)
type script_param_decl = {
  prm_name : string;
      (** The declared binder name; also the sidecar entry name. *)
  prm_typ : string;
      (** The type word as written, resolved case-insensitively:
          [PaymentKeyHash] (bytes — [SignedBy] operand), [Integer]
          (int — [StartsAtOrAfter] operand), or [Data] (raw Plutus Data,
          the (c) config carrier; no consuming leg on this surface yet). *)
  prm_filename : string;
  prm_line : int;
  prm_col_start : int;
      (** 1-based half-open span of the [name: Type] item on the params
          line — where a misuse of the parameter is diagnosed. *)
  prm_col_end : int;
}

(** Surface type declaration: [type Name enum Tag…],
    [type Name variant Tag…], [type Name record field:Type …], or
    [type Name = lo..hi] (nominal Integer-backed subrange, OX-E10).
    Host/schema identity only (no CPS field select / Constr match yet). *)
type type_decl =
  | Enum of { name : string; tags : string list }
  | Variant of { name : string; tags : string list }
  | Record of { name : string; fields : (string * string) list }
  | Subrange of {
      name : string;
      lower : Z.t;
      upper : Z.t;
          (** Inclusive bounds; never coerced through [Z.to_int]. *)
      filename : string;
      line : int;
      col_start : int;
          (** 1-based half-open primary span over the full [lo..hi] text. *)
      col_end : int;
      lower_col_start : int;
      lower_col_end : int;
          (** Distinct half-open span of the lower bound literal. *)
      upper_col_start : int;
      upper_col_end : int;
          (** Distinct half-open span of the upper bound literal. *)
    }

type fun_body =
  | Pure of expr
  | Block of stmt

type fun_decl = {
  fun_name : string;
  fun_params : string list;
  fun_body : fun_body;
}

type program = {
  name : string;
  params : string list;
      (** Parameter names (e.g. [["ctx"]]). *)
  body : stmt;
  purpose : Cabol_kernel.Script_context.purpose option;
      (** Optional script purpose stamp. [None] means default
          [Spending] when compiling unless [compile_program ~purpose]
          overrides. Metadata only for C01 (not ScriptContext decode). *)
  target : target_version option;
      (** The [plutus v1|v2|v3] declaration. [Some] _ is required by the
          script-argument record surface (the backend cannot know whether
          a source said anything, so declaredness is a frontend matter);
          on legacy surfaces it is carried to the compile seam. *)
  spending_view : Cabol_kernel.Spending.spending_view option;
      (** Optional host spending view (KERN-002a). Parse leaves [None];
          [with_default_spending_view] sets the stub. Metadata only —
          not lowered into CPS / UPLC yet. *)
  redeemer : redeemer_tag option;
      (** Optional host redeemer tag metadata. Parse leaves [None];
          set via [redeemer unit|true|false|<int>|opaque]. Not in CPS. *)
  script_argument : script_argument option;
      (** The script-argument record surface binding, when the program
          declares [params <Name>: ScriptContext …]. [None] for every
          legacy surface. *)
  schema : schema_decl option;
      (** Optional [schema Name Ver field:Type …] header (PASC-1). *)
  types : type_decl list;
      (** [type Name enum|variant|record …] (PASC-1). *)
  script_params : script_param_decl list;
      (** PAS-26 script parameters declared after the locked context
          binding, in declaration order. Lowered as the CPS program's
          LEADING binders (declaration order, [ctx] last); values come only
          from the deployment sidecar at compile time (SUB-PARAM-1). *)
  functions : fun_decl list;
      (** Pure ([function f p = e]) and block ([function f p]…[end-function]). *)
}
