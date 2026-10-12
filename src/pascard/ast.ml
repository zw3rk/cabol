(** Minimal PasCard host IR — see [ast.mli]. *)

type expr =
  | Unit
  | Bool of bool
  | Int of int
  | Var of string
  | Context_redeemer of { context : string; projection : string }
  | Eq of expr * expr
  | Ne of expr * expr
  (** Inequality; host-fold or residual as inverted [PEq] path. *)
  | Lt of expr * expr
  | Le of expr * expr
  | Add of expr * expr
  (** Integer add: host-fold when both [Int]; residual → CPS [PAdd]. *)
  | Call of string * expr list
  (** Pure function call; inlined at lower / host_eval from [fun_decl]s. *)
  | Not of expr
  (** Boolean prefix [not e]. Host-folds constant [Bool]; [not] of a Cardano
      membership expression is rewritten to [Require_cardano] before lower. *)
  | Cardano of cardano_predicate
  (** First-class Cardano membership / interval predicate used as a boolean
      ([ctx.tx.SignedBy(name)]). Does not host-fold; a rewrite turns
      [if not … then reject], [require (…)], and let-bound uses into
      [Require_cardano] so the residual signer walk is unchanged. *)
  | When_arm of {
      pat_tag : int;
      (** Declared constructor tag index ([Claim]=0, [Refund]=1, …) resolved
          from [type … variant …] at parse time. *)
      pat_binds : (string * int) list;
      (** Field binds [when Tag(amount)] → [(amount, field-index)]. Index is
          0-based into the variant payload fields. Empty for nullary tags. *)
      pat_label : string;
      (** Source label of the constructor ([Claim]) for diagnostics. *)
    }
  (** Variant constructor pattern in a [case] arm (W15 / PASC-1/2). Carries
      the on-chain tag index + field binds so the residual lower can emit
      [PUnConstrData] → [PFstPair] tag dispatch + field projection without
      host injection. *)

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
          (** The DECODED 32-byte TxId payload (the dotted
              [Context.Tx.AuthoritySpent("<64-hex>", i)] form decodes at
              parse under the PASC-P5-E010 exactly-64-hex law; the legacy
              [require-authority] atom keeps its raw spelling in
              {!Cardano_authority}). *)
      index : int;
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
          (** Half-open 1-based span of the quoted TxId literal. *)
    }
  (** R3 mint wave (residual-closure 2026-10-05): additive era-clause twin
      of {!Cardano_authority} for the dotted mint-view spelling — same
      lowering slot, ledger-decoded payload. *)
  | Cardano_signed_by_datum of string * int
  (** The required signer is field [snd] (0-based) of the spending datum,
      decoded as bytes, instead of a literal baked into the artifact. The
      field is declared by the record named in [params <name>: <Record>]. *)
  | Cardano_validity_datum of string * int
  (** The validity lower bound is field [snd] (0-based) of the spending
      datum, decoded as an integer, instead of a literal. *)
  | Cardano_signed_by_datum_record of {
      field : string;
      index : int;
      record : string;
          (** Record selected by [params …: ScriptContext of record] (or
              narrowing [as record]) — never inferred from field+index. *)
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
          (** Half-open 1-based span of the typed field-use site. *)
    }
  (** Additive located twin of {!Cardano_signed_by_datum} for the
      script-argument / narrowing surfaces. *)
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
          (** The module-qualified datum record exactly as the [as] downcast
              spelled it (e.g. "VestingDatumV1.VestingDatum"). *)
      field : string;
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
          (** Half-open 1-based span of the field-use site. *)
    }
  (** QR route-landing (gap-closure 2026-10-03): locked-surface signer leg
      reading field [field] of a datum record the program does NOT declare
      in-file (it is imported through the [uses] clause). The parser cannot
      know the field's positional index — the ledger ABI lives in the
      imported module, not the source — so this form parses but is
      fail-closed at lowering ([Lower] refuses; never a guessed index). *)
  | Cardano_validity_datum_ref of {
      record : string;
      field : string;
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
    }
  (** QR route-landing validity twin of {!Cardano_signed_by_datum_ref}. *)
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
  (** The required signer is the bound redeemer ([redeemer <name>: bytes]),
      decoded at run time, instead of a literal baked into the artifact.
      Reachable only through the script-argument record surface. *)
  | Cardano_validity_redeemer
  (** The validity lower bound is the bound redeemer
      ([redeemer <name>: int]), decoded at run time, instead of a literal. *)
  | Cardano_signed_by_name of string * int
  (** [require <ctx>.tx.SignedBy(<name>)] on the narrowing surface, before
      the resolver decides what [name] is; [snd] is the require's line.
      Rewritten to a [_datum] / [_redeemer] form (or a located error) by
      the narrowing pass — an unresolved name is an error, never a
      literal, so this never reaches lowering. *)
  | Cardano_signed_by_name_located of {
      name : string;
      start_p : Lexing.position;
      end_p : Lexing.position;
    }
  (** Located twin of {!Cardano_signed_by_name} for Menhir spans. *)
  | Cardano_validity_name of string * int
  (** [require <ctx>.tx.Validity.StartsAtOrAfter(<name>)], the Validity twin
      of {!Cardano_signed_by_name}. *)
  | Cardano_validity_name_located of {
      name : string;
      start_p : Lexing.position;
      end_p : Lexing.position;
    }
  (** Located twin of {!Cardano_validity_name} for Menhir spans. *)

type stmt =
  | Accept
  | Reject of string
  | If of expr * stmt * stmt
  | Seq of stmt * stmt
  | Let of string * expr * stmt
  | Require of expr * string
  | Require_cardano of cardano_predicate
  | RequireLovelaceLeq of { need : int; have : int; message : string }
  | RequireValueLeq of {
      need_lovelace : int;
      have_lovelace : int;
      need_assets : (string * string * int) list;
      have_assets : (string * string * int) list;
      message : string;
    }
  | Call_stmt of string * expr list
  (** Statement call: inlines a [Block] function body with param [Let]s. *)
  | Case of { scrut : expr; arms : (expr * stmt) list; default : stmt }
  (** Variant [case scrut when Pat … end-case]. When [pat] is a
      [When_arm], the residual lower emits on-chain tag dispatch
      ([PUnConstrData]→[PFstPair]→[PEq]) + field projection binds; numeric
      / plain-operand patterns stay host-equality (legacy [nest_case]). *)
  | Narrow of {
        nw_subject : narrow_subject;
        nw_claim : narrow_claim;
        nw_body : stmt;
    }
  (** m8 narrowing [with <subject> as <claim> do <body>] — the one operation
      that proves a constructor and rejects otherwise. It appears twice:
      [with ctx.script as Spending do] proves the ScriptInfo variant (and
      thereby states the purpose — the S-02 gate is this narrowing), and
      [with datum as <Record> do] proves the Maybe and the record claim on
      what it wraps. Each narrowing opens the proven constructor's fields
      directly into scope, bounded by [nw_body]. *)

and narrow_subject =
  | Narrow_path of { root : string; selector : string; line : int }
  (** A projection of the script argument: [<root>.script] or
      [<root>.redeemer]. The selector is checked against
      [Cabol_common.Ledger_v3.script_context]'s fields, never a local
      copy of the ledger shape. *)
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
  (** A [ScriptInfo] variant, canonical ([Spending] … [Proposing]); the
      variants and their fields come from [Ledger_v3.script_info]. *)
  | Claim_name of string
  (** As written: a declared record type ([datum] narrowing) or an element
      type word ([redeemer] narrowing); resolved by the narrowing pass. *)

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
      (** m8: [Redeemer_ignored] unless the source narrows [ctx.redeemer],
          in which case the narrowing pass rewrites this to the binding
          the narrowing proves. *)
  narrowed : bool;
      (** True iff this binding is the m8 narrowing surface — the compile
          route gates the program with [declare_purpose] of the narrowed
          variant so the narrowing itself is the S-02 gate. *)
}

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

(** Surface type declaration (PASC-1): enums, variants, records, subranges.

    Records declare ordered [field:Type] layouts. Variants declare named
    constructors (tags). Subranges are nominal Integer-backed inclusive
    ranges ([type Name = lo..hi]). Host/schema identity only — no field
    select / Constr match in CPS under [No_fields] yet. *)
type type_decl =
  | Enum of { name : string; tags : string list }
  | Variant of { name : string; tags : string list }
  | Record of { name : string; fields : (string * string) list }
  | Subrange of {
      name : string;
      lower : Z.t;
      upper : Z.t;
      filename : string;
      line : int;
      col_start : int;
      col_end : int;
      lower_col_start : int;
      lower_col_end : int;
      upper_col_start : int;
      upper_col_end : int;
    }

(** Function body (PASC-2): pure expression or multi-stmt block. *)
type fun_body =
  | Pure of expr
  (** [function name p… = <expr>] *)
  | Block of stmt
  (** [function name p…] … [end-function] statement block. *)

type fun_decl = {
  fun_name : string;
  fun_params : string list;
  fun_body : fun_body;
}

type program = {
  name : string;
  params : string list;
  body : stmt;
  purpose : Cabol_kernel.Script_context.purpose option;
      (** [None] → [Spending] at compile when [compile_program] purpose
          not overridden. *)
  target : target_version option;
      (** The [plutus v1|v2|v3] declaration. [Some] _ is required by the
          script-argument record surface (the backend cannot know whether
          a source said anything, so declaredness is a frontend matter);
          on legacy surfaces it is carried to the compile seam. *)
  spending_view : Cabol_kernel.Spending.spending_view option;
      (** Optional host spending metadata (KERN-002a). [None] at parse;
          attach via [with_default_spending_view]. Not lowered into CPS. *)
  redeemer : redeemer_tag option;
      (** Optional host redeemer tag (fixture metadata). [None] at parse
          unless [redeemer …] header. Not lowered into CPS. *)
  script_argument : script_argument option;
      (** The script-argument record surface binding, when the program
          declares [params <Name>: ScriptContext …]. [None] for every
          legacy surface. *)
  schema : schema_decl option;
  types : type_decl list;
      (** [type Name enum|variant|record …] (PASC-1). *)
  script_params : script_param_decl list;
      (** PAS-26 script parameters declared after the locked context
          binding, in declaration order. Lowered as the CPS program's
          LEADING binders (declaration order, [ctx] last); values come only
          from the deployment sidecar at compile time (SUB-PARAM-1). *)
  functions : fun_decl list;
      (** Pure and/or block functions (PASC-2). *)
}
