(** Resolve and type check AdaBasic's approved Midnight privacy subset,
    then run the frontend-neutral typed privacy admission
    ({!Cabol_midnight.Privacy_input.check}).

    Source model (general subset, not a single-board special case):

    - [LEDGER] cells are public ledger storage; [CONST] bindings are
      initialized private working storage; [ARGUMENT] lines are public
      entry inputs; statement [DIM] bindings are entry-local private
      working or witness storage elaborated in source order (a use
      before its [DIM], or from another entry, is unresolved).
    - Types resolve by name: [BOOLEAN]; [BYTES64] and [MESSAGE64] are
      the zero-right-padded 64-byte message shape; every other [BYTES<n>]
      is exact-width octets. Any other type name (including numerics:
      no widening) is rejected.
    - [DIM ... = GET-LOCAL-WITNESS()] fetches into a fresh exact
      [BYTES32] witness declaration (zero arguments, enrolled through
      {!Cabol_midnight.Privacy_input.enrolled_callbacks}); [DIM ... =
      PERSISTENT-HASH(bytes, ...)] derives a [BYTES32] witness value
      from any typed bytes operands. Other calls, witness use outside a
      [DIM] initializer, and publishing a raw (unhashed) witness value
      are rejected by this frontend; shared taint laws are unchanged.
    - [WRITE cell := value WITH DISCLOSURE] is the only
      private-to-public flow; a missing disclosure is rejected.
      Conditions (guards, branches, logic) must be Boolean. Rejecting
      private guards are admitted; private control enclosing a public
      write is refused by the shared boundary.

    Declaration identities are [adabasic]/ordinal in source order
    (ledger cells, constants, then per entry the argument and [DIM]s in
    elaboration order, then entries); every boundary expression carries
    its original source span. *)
type diagnostic = Cabol_midnight.Checked_input.diagnostic

val check_source : filename:string -> source:string ->
  (Cabol_midnight.Privacy_input.checked, diagnostic list) result
(** Parse, resolve and type check [source], then admit it through
    {!Cabol_midnight.Privacy_input.check}. Every diagnostic is carried
    as {!Cabol_midnight.Checked_input.diagnostic}, converted
    field-for-field with codes and spans preserved exactly: frontend
    errors carry [ABAS-PRIVACY-*] codes; lexer errors keep their
    [ABAS-E-*] code; shared boundary rejections keep their
    [MIDNIGHT-*] codes. *)

val claims_source : filename:string -> source:string -> bool
(** Lexical privacy-grammar detection over comment/string-stripped code
    words: true when live code carries a privacy marker in grammar
    position ([WITH DISCLOSURE] as adjacent words, [PERSISTENT-HASH] or
    [GET-LOCAL-WITNESS] as a code word, or [MESSAGE64] directly after
    [AS]), independent of lex success and of the declared target, so a
    wrong target or a lexer failure still routes to {!check_source} and
    surfaces as a located privacy error rather than a Boolean fallback.
    A marker inside a comment or a string literal (including a [REJECT]
    message) never claims. Never lexes or parses. Ordinary Cardano
    sources and the Boolean single-ledger grammar are not claimed. *)
