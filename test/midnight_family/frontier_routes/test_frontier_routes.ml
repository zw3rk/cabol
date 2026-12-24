(** Privacy / Map / Bounded-vector Midnight routes for the eight newer
    frontends (CardaQL, uplC, SPADA, Forthano, LamAda, LinAda, AdaTalk,
    Obj-uplC). Every language must claim and check all three routes plus
    its Boolean Checked route, prepare through Product_service, and render
    offline Compact/ZKIR without any native toolchain. *)

let assert_true cond msg = if not cond then failwith msg

let find_from text old start =
  let old_length = String.length old in
  let rec find index =
    if index + old_length > String.length text then None
    else if String.sub text index old_length = old then Some index
    else find (index + 1)
  in
  find start

let replace_once text old replacement =
  let old_length = String.length old in
  match find_from text old 0 with
  | None -> failwith ("fixture fragment not found: " ^ old)
  | Some index ->
      String.sub text 0 index ^ replacement
      ^ String.sub text (index + old_length)
          (String.length text - index - old_length)

let replace_second text old replacement =
  let old_length = String.length old in
  match find_from text old 0 with
  | None -> failwith ("fixture fragment not found: " ^ old)
  | Some first ->
      (match find_from text old (first + old_length) with
       | None -> failwith ("second fixture fragment not found: " ^ old)
       | Some index ->
           String.sub text 0 index ^ replacement
           ^ String.sub text (index + old_length)
               (String.length text - index - old_length))

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i =
    if i + m > n then false
    else if String.sub hay i m = needle then true
    else go (i + 1)
  in
  go 0

type lang = {
  label : string;
  filename : string;
  frontend : string;
  boolean : string;
  privacy : string;
  mapsrc : string;
  bounded : string;
  bad_privacy : string * string;
  bad_map : string * string;
  bad_bounded : string * string;
  bad_write : string * string;
  bad_return : string * string;
  bad_operand : string * string;
  bad_length : string * string;
  claims_boolean : filename:string -> source:string -> bool;
  claims_privacy : filename:string -> source:string -> bool;
  claims_map : filename:string -> source:string -> bool;
  claims_bounded : filename:string -> source:string -> bool;
  check_boolean :
    filename:string -> source:string ->
    (Cabol_midnight.Checked_input.checked, Cabol_midnight.Checked_input.diagnostic list) result;
  check_privacy :
    filename:string -> source:string ->
    (Cabol_midnight.Privacy_input.checked, Cabol_midnight.Checked_input.diagnostic list) result;
  check_map :
    filename:string -> source:string ->
    (Cabol_midnight.Map_input.checked, Cabol_midnight.Checked_input.diagnostic list) result;
  check_bounded :
    filename:string -> source:string ->
    (Cabol_midnight.Bounded_vector_input.checked, Cabol_midnight.Checked_input.diagnostic list) result;
}

let langs = [
  { label = "cardaql"; filename = "board.upql"; frontend = "cardaql";
    boolean = {|-- TARGET MIDNIGHT-ZKIR-V1
CREATE VALIDATOR Counter AS
  LEDGER enabled : BOOLEAN := false;
  ARGUMENT flag : BOOLEAN;
  ASSERT flag;
  WRITE enabled := flag;
  RETURN;
|};
    privacy = {|-- TARGET MIDNIGHT-ZKIR-V1
CREATE VALIDATOR BulletinBoard AS
  CONST BoardDomain : Bytes10 := "bboard:pk:";
  LEDGER boardStatus : BOOLEAN := false;
  LEDGER currentMessage : Bytes64 := ZeroBytes64;
  LEDGER authorKey : Bytes32 := ZeroBytes32;
  WITNESS secretKey : Bytes32;
  CIRCUIT post;
  ARGUMENT passingMessage : Bytes64;
  LOCAL derivedKey : Bytes32;
  ASSERT boardStatus = false;
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  WRITE boardStatus := true WITH DISCLOSURE;
  WRITE currentMessage := passingMessage WITH DISCLOSURE;
  WRITE authorKey := derivedKey WITH DISCLOSURE;
  RETURN;
  CIRCUIT clear;
  LOCAL derivedKey : Bytes32;
  ASSERT boardStatus = true;
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  ASSERT derivedKey = authorKey;
  WRITE boardStatus := false WITH DISCLOSURE;
  WRITE currentMessage := ZeroBytes64 WITH DISCLOSURE;
  WRITE authorKey := ZeroBytes32 WITH DISCLOSURE;
  RETURN;
|};
    mapsrc = {|-- TARGET MIDNIGHT-ZKIR-V1
CREATE VALIDATOR BalanceLedger AS
  LEDGER balances : Map<Bytes32, Uint64>;
  CIRCUIT insertAndRead;
  ARGUMENT accountKey : Bytes32;
  ARGUMENT newBalance : Uint64;
  INSERT balances(accountKey, newBalance) WITH DISCLOSURE;
  RETURN MidnightV1.read(balances, accountKey);
  CIRCUIT readBalance;
  ARGUMENT accountKey : Bytes32;
  RETURN MidnightV1.read(balances, accountKey);
|};
    bounded = {|-- TARGET MIDNIGHT-ZKIR-V1
CREATE VALIDATOR BoundedVector AS
  LEDGER counter : Uint64 := 0;
  CIRCUIT setFirst;
  ARGUMENT values : Vector<Uint64, 2>;
  WRITE counter := values[1] WITH DISCLOSURE;
  RETURN counter;
  CIRCUIT setSecond;
  ARGUMENT values : Vector<Uint64, 2>;
  WRITE counter := values[2] WITH DISCLOSURE;
  RETURN counter;
  CIRCUIT setFirstDirectReturn;
  ARGUMENT values : Vector<Uint64, 2>;
  WRITE counter := values[1] WITH DISCLOSURE;
  RETURN values[1];
  CIRCUIT readCounter;
  RETURN counter;
|};
    bad_privacy = ({|WRITE authorKey := derivedKey|}, {|WRITE missingKey := derivedKey|});
    bad_map = ({|INSERT balances(accountKey, newBalance)|}, {|INSERT balances(newBalance, accountKey)|});
    bad_bounded = ({|values[1]|}, {|values[3]|});
    bad_write = ({|WRITE counter := values[1]|}, {|WRITE missingCounter := values[1]|});
    bad_return = ({|RETURN counter;|}, {|RETURN missingCounter;|});
    bad_operand = ({|values[1]|}, {|missing[1]|});
    bad_length = ({|Vector<Uint64, 2>|}, {|Vector<Uint64, 3>|});
    claims_boolean = Cabol_cardaql_midnight.Midnight_syntax.claims_source;
    claims_privacy = Cabol_cardaql_midnight.Midnight_privacy_check.claims_source;
    claims_map = Cabol_cardaql_midnight.Midnight_map_check.claims_source;
    claims_bounded = Cabol_cardaql_midnight.Midnight_bounded_vector.claims_source;
    check_boolean = Cabol_cardaql_midnight.Midnight_check.check_source;
    check_privacy = Cabol_cardaql_midnight.Midnight_privacy_check.check_source;
    check_map = Cabol_cardaql_midnight.Midnight_map_check.check_source;
    check_bounded = Cabol_cardaql_midnight.Midnight_bounded_vector.check_source };
  { label = "uplcc"; filename = "board.upc"; frontend = "uplcc";
    boolean = {|#pragma target midnight-zkir-v1
ledger bool enabled = false;
parameter bool flag;
circuit void counter(void) {
  require(flag);
  write(enabled, flag);
  return;
}
|};
    privacy = {|#pragma target midnight-zkir-v1
const Bytes10 BoardDomain = "bboard:pk:";
ledger Boolean boardStatus = false;
ledger Bytes64 currentMessage = ZeroBytes64;
ledger Bytes32 authorKey = ZeroBytes32;
witness Bytes32 secretKey;
circuit void post(Bytes64 passingMessage) {
  Bytes32 derivedKey;
  require(boardStatus = false);
  secretKey = midnight_get_local_witness();
  derivedKey = persistent_hash(BoardDomain, secretKey);
  midnight_write_disclosed(boardStatus, true);
  midnight_write_disclosed(currentMessage, passingMessage);
  midnight_write_disclosed(authorKey, derivedKey);
  return;
}
circuit void clear(void) {
  Bytes32 derivedKey;
  require(boardStatus = true);
  secretKey = midnight_get_local_witness();
  derivedKey = persistent_hash(BoardDomain, secretKey);
  require(derivedKey = authorKey);
  midnight_write_disclosed(boardStatus, false);
  midnight_write_disclosed(currentMessage, ZeroBytes64);
  midnight_write_disclosed(authorKey, ZeroBytes32);
  return;
}
|};
    mapsrc = {|#pragma target midnight-zkir-v1
ledger Map<Bytes32, Uint64> balances;
circuit Uint64 insertAndRead(Bytes32 accountKey, Uint64 newBalance) {
  midnight_insert_disclosed(balances, accountKey, newBalance);
  return midnight_read(balances, accountKey);
}
circuit Uint64 readBalance(Bytes32 accountKey) {
  return midnight_read(balances, accountKey);
}
|};
    bounded = {|#pragma target midnight-zkir-v1
ledger Uint64 counter = 0;
circuit Uint64 setFirst(Vector<Uint64, 2> values) {
  midnight_write_disclosed(counter, values[0]);
  return counter;
}
circuit Uint64 setSecond(Vector<Uint64, 2> values) {
  midnight_write_disclosed(counter, values[1]);
  return counter;
}
circuit Uint64 setFirstDirectReturn(Vector<Uint64, 2> values) {
  midnight_write_disclosed(counter, values[0]);
  return values[0];
}
circuit Uint64 readCounter(void) {
  return counter;
}
|};
    bad_privacy = ({|midnight_write_disclosed(authorKey, derivedKey)|}, {|midnight_write_disclosed(missingKey, derivedKey)|});
    bad_map = ({|midnight_insert_disclosed(balances, accountKey, newBalance)|}, {|midnight_insert_disclosed(balances, newBalance, accountKey)|});
    bad_bounded = ({|values[0]|}, {|values[2]|});
    bad_write = ({|midnight_write_disclosed(counter, values[0])|}, {|midnight_write_disclosed(missingCounter, values[0])|});
    bad_return = ({|return counter;|}, {|return missingCounter;|});
    bad_operand = ({|values[0]|}, {|missing[0]|});
    bad_length = ({|Vector<Uint64, 2>|}, {|Vector<Uint64, 3>|});
    claims_boolean = Cabol_uplc_c_midnight.Midnight_syntax.claims_source;
    claims_privacy = Cabol_uplc_c_midnight.Midnight_privacy_check.claims_source;
    claims_map = Cabol_uplc_c_midnight.Midnight_map_check.claims_source;
    claims_bounded = Cabol_uplc_c_midnight.Midnight_bounded_vector.claims_source;
    check_boolean = Cabol_uplc_c_midnight.Midnight_check.check_source;
    check_privacy = Cabol_uplc_c_midnight.Midnight_privacy_check.check_source;
    check_map = Cabol_uplc_c_midnight.Midnight_map_check.check_source;
    check_bounded = Cabol_uplc_c_midnight.Midnight_bounded_vector.check_source };
  { label = "spada"; filename = "board.ada"; frontend = "spada";
    boolean = {|pragma Target (Midnight_ZKIR_V1);
validator Counter is
  Ledger Enabled : Boolean := False;
  Argument Flag : Boolean;
begin
  Require (Flag);
  Write (Enabled, Flag);
  return;
end Counter;
|};
    privacy = {|pragma Target (Midnight_ZKIR_V1);
validator BulletinBoard is
  Const BoardDomain : Bytes10 := "bboard:pk:";
  Ledger BoardStatus : Boolean := False;
  Ledger CurrentMessage : Bytes64 := ZeroBytes64;
  Ledger AuthorKey : Bytes32 := ZeroBytes32;
  Witness SecretKey : Bytes32;
  circuit Post is
    Argument PassingMessage : Bytes64;
    Local DerivedKey : Bytes32;
  begin
    Require (BoardStatus = False);
    SecretKey := GetLocalWitness();
    DerivedKey := PersistentHash(BoardDomain, SecretKey);
    WriteDisclosed (BoardStatus, True);
    WriteDisclosed (CurrentMessage, PassingMessage);
    WriteDisclosed (AuthorKey, DerivedKey);
    return;
  end Post;
  circuit Clear is
    Local DerivedKey : Bytes32;
  begin
    Require (BoardStatus = True);
    SecretKey := GetLocalWitness();
    DerivedKey := PersistentHash(BoardDomain, SecretKey);
    Require (DerivedKey = AuthorKey);
    WriteDisclosed (BoardStatus, False);
    WriteDisclosed (CurrentMessage, ZeroBytes64);
    WriteDisclosed (AuthorKey, ZeroBytes32);
    return;
  end Clear;
end BulletinBoard;
|};
    mapsrc = {|pragma Target (Midnight_ZKIR_V1);
validator BalanceMap is
  Ledger Balances : Map<Bytes32, Uint64>;
  circuit InsertAndRead is
    Argument AccountKey : Bytes32;
    Argument NewBalance : Uint64;
  begin
    InsertDisclosed (Balances, AccountKey, NewBalance);
    return Read (Balances, AccountKey);
  end InsertAndRead;
  circuit ReadBalance is
    Argument AccountKey : Bytes32;
  begin
    return Read (Balances, AccountKey);
  end ReadBalance;
end BalanceMap;
|};
    bounded = {|pragma Target (Midnight_ZKIR_V1);
validator BoundedVector is
  Ledger Counter : Uint64 := 0;
  circuit SetFirst is
    Argument Values : Vector<Uint64, 2>;
  begin
    WriteDisclosed (Counter, Values(1));
    return Counter;
  end SetFirst;
  circuit SetSecond is
    Argument Values : Vector<Uint64, 2>;
  begin
    WriteDisclosed (Counter, Values(2));
    return Counter;
  end SetSecond;
  circuit SetFirstDirectReturn is
    Argument Values : Vector<Uint64, 2>;
  begin
    WriteDisclosed (Counter, Values(1));
    return Values(1);
  end SetFirstDirectReturn;
  circuit ReadCounter is
  begin
    return Counter;
  end ReadCounter;
end BoundedVector;
|};
    bad_privacy = ({|WriteDisclosed (AuthorKey, DerivedKey)|}, {|WriteDisclosed (MissingKey, DerivedKey)|});
    bad_map = ({|InsertDisclosed (Balances, AccountKey, NewBalance)|}, {|InsertDisclosed (Balances, NewBalance, AccountKey)|});
    bad_bounded = ({|Values(1)|}, {|Values(3)|});
    bad_write = ({|WriteDisclosed (Counter, Values(1))|}, {|WriteDisclosed (MissingCounter, Values(1))|});
    bad_return = ({|return Counter;|}, {|return MissingCounter;|});
    bad_operand = ({|Values(1)|}, {|Missing(1)|});
    bad_length = ({|Vector<Uint64, 2>|}, {|Vector<Uint64, 3>|});
    claims_boolean = Cabol_spada_midnight.Midnight_syntax.claims_source;
    claims_privacy = Cabol_spada_midnight.Midnight_privacy_check.claims_source;
    claims_map = Cabol_spada_midnight.Midnight_map_check.claims_source;
    claims_bounded = Cabol_spada_midnight.Midnight_bounded_vector.claims_source;
    check_boolean = Cabol_spada_midnight.Midnight_check.check_source;
    check_privacy = Cabol_spada_midnight.Midnight_privacy_check.check_source;
    check_map = Cabol_spada_midnight.Midnight_map_check.check_source;
    check_bounded = Cabol_spada_midnight.Midnight_bounded_vector.check_source };
  { label = "forthano"; filename = "board.4th"; frontend = "forthano";
    boolean = {|TARGET MIDNIGHT-ZKIR-V1
LEDGER enabled BOOLEAN FALSE
ARGUMENT flag BOOLEAN
: COUNTER ( -- ) flag REQUIRE flag enabled WRITE EXIT ;
|};
    privacy = {|TARGET MIDNIGHT-ZKIR-V1
CONST BoardDomain BYTES10 "bboard:pk:"
LEDGER boardStatus BOOLEAN FALSE
LEDGER currentMessage BYTES64 ZEROBYTES64
LEDGER authorKey BYTES32 ZEROBYTES32
WITNESS secretKey BYTES32
: POST ( passingMessage:Bytes64 -- )
  LOCAL derivedKey BYTES32
  boardStatus = FALSE REQUIRE
  GET-LOCAL-WITNESS secretKey STORE
  BoardDomain secretKey PERSISTENT-HASH derivedKey STORE
  TRUE boardStatus WRITE
  passingMessage currentMessage WRITE
  derivedKey authorKey WRITE
  EXIT ;
: CLEAR ( -- )
  LOCAL derivedKey BYTES32
  boardStatus = TRUE REQUIRE
  GET-LOCAL-WITNESS secretKey STORE
  BoardDomain secretKey PERSISTENT-HASH derivedKey STORE
  derivedKey = authorKey REQUIRE
  FALSE boardStatus WRITE
  ZEROBYTES64 currentMessage WRITE
  ZEROBYTES32 authorKey WRITE
  EXIT ;
|};
    mapsrc = {|TARGET MIDNIGHT-ZKIR-V1
LEDGER balances Map<Bytes32, Uint64>
: INSERTANDREAD ( accountKey:Bytes32 newBalance:Uint64 -- )
  accountKey newBalance balances MAP-INSERT
  balances accountKey MAP-READ ;
: READBALANCE ( accountKey:Bytes32 -- )
  balances accountKey MAP-READ ;
|};
    bounded = {|TARGET MIDNIGHT-ZKIR-V1
LEDGER counter Uint64 0
: SETFIRST ( values:Vector<Uint64,2> -- )
  values 1 VECTOR-GET counter WRITE counter ;
: SETSECOND ( values:Vector<Uint64,2> -- )
  values 2 VECTOR-GET counter WRITE counter ;
: SETFIRSTDIRECTRETURN ( values:Vector<Uint64,2> -- )
  values 1 VECTOR-GET counter WRITE values 1 VECTOR-GET ;
: READCOUNTER ( -- )
  counter ;
|};
    bad_privacy = ({|derivedKey authorKey WRITE|}, {|derivedKey missingKey WRITE|});
    bad_map = ({|accountKey newBalance balances MAP-INSERT|}, {|newBalance accountKey balances MAP-INSERT|});
    bad_bounded = ({|values 1 VECTOR-GET|}, {|values 3 VECTOR-GET|});
    bad_write = ({|values 1 VECTOR-GET counter WRITE|}, {|values 1 VECTOR-GET missingCounter WRITE|});
    bad_return = ({|counter WRITE counter ;|}, {|counter WRITE missingCounter ;|});
    bad_operand = ({|values 1 VECTOR-GET|}, {|missing 1 VECTOR-GET|});
    bad_length = ({|Vector<Uint64,2>|}, {|Vector<Uint64,3>|});
    claims_boolean = Cabol_forthano_midnight.Midnight_syntax.claims_source;
    claims_privacy = Cabol_forthano_midnight.Midnight_privacy_check.claims_source;
    claims_map = Cabol_forthano_midnight.Midnight_map_check.claims_source;
    claims_bounded = Cabol_forthano_midnight.Midnight_bounded_vector.claims_source;
    check_boolean = Cabol_forthano_midnight.Midnight_check.check_source;
    check_privacy = Cabol_forthano_midnight.Midnight_privacy_check.check_source;
    check_map = Cabol_forthano_midnight.Midnight_map_check.check_source;
    check_bounded = Cabol_forthano_midnight.Midnight_bounded_vector.check_source };
  { label = "lamada"; filename = "board.lama"; frontend = "lamada";
    boolean = {|(target midnight-zkir-v1)
(module counter
  (ledger enabled boolean #f)
  (argument flag boolean)
  (circuit counter
    (require flag)
    (write enabled flag)
    (return)))
|};
    privacy = {|(target midnight-zkir-v1)
(module bulletinboard
  (const BoardDomain bytes10 "bboard:pk:")
  (ledger boardStatus boolean #f)
  (ledger currentMessage bytes64 zerobytes64)
  (ledger authorKey bytes32 zerobytes32)
  (witness secretKey bytes32)
  (circuit post
    (param passingMessage bytes64)
    (local derivedKey bytes32)
    (require (= boardStatus #f))
    (fetch secretKey)
    (assign derivedKey (persistent-hash BoardDomain secretKey))
    (write boardStatus #t disclosed)
    (write currentMessage passingMessage disclosed)
    (write authorKey derivedKey disclosed)
    (return))
  (circuit clear
    (local derivedKey bytes32)
    (require (= boardStatus #t))
    (fetch secretKey)
    (assign derivedKey (persistent-hash BoardDomain secretKey))
    (require (= derivedKey authorKey))
    (write boardStatus #f disclosed)
    (write currentMessage zerobytes64 disclosed)
    (write authorKey zerobytes32 disclosed)
    (return)))
|};
    mapsrc = {|(target midnight-zkir-v1)
(module balancemap
  (ledger balances (map bytes32 uint64))
  (circuit insertandread
    (param accountKey bytes32)
    (param newBalance uint64)
    (insert balances accountKey newBalance disclosed)
    (return (read balances accountKey)))
  (circuit readbalance
    (param accountKey bytes32)
    (return (read balances accountKey))))
|};
    bounded = {|(target midnight-zkir-v1)
(module boundedvector
  (ledger counter uint64 0)
  (circuit setfirst
    (param values (vector uint64 2))
    (write counter (vector-get values 1) disclosed)
    (return counter))
  (circuit setsecond
    (param values (vector uint64 2))
    (write counter (vector-get values 2) disclosed)
    (return counter))
  (circuit setfirstdirectreturn
    (param values (vector uint64 2))
    (write counter (vector-get values 1) disclosed)
    (return (vector-get values 1)))
  (circuit readcounter
    (return counter)))
|};
    bad_privacy = ({|(write authorKey derivedKey disclosed)|}, {|(write missingKey derivedKey disclosed)|});
    bad_map = ({|(insert balances accountKey newBalance disclosed)|}, {|(insert balances newBalance accountKey disclosed)|});
    bad_bounded = ({|(vector-get values 1)|}, {|(vector-get values 3)|});
    bad_write = ({|(write counter (vector-get values 1) disclosed)|}, {| (write missingCounter (vector-get values 1) disclosed)|});
    bad_return = ({|(return counter)|}, {| (return missingCounter)|});
    bad_operand = ({|(vector-get values 1)|}, {| (vector-get missing 1)|});
    bad_length = ({|(vector uint64 2)|}, {| (vector uint64 3)|});
    claims_boolean = Cabol_lamada_midnight.Midnight_syntax.claims_source;
    claims_privacy = Cabol_lamada_midnight.Midnight_privacy_check.claims_source;
    claims_map = Cabol_lamada_midnight.Midnight_map_check.claims_source;
    claims_bounded = Cabol_lamada_midnight.Midnight_bounded_vector.claims_source;
    check_boolean = Cabol_lamada_midnight.Midnight_check.check_source;
    check_privacy = Cabol_lamada_midnight.Midnight_privacy_check.check_source;
    check_map = Cabol_lamada_midnight.Midnight_map_check.check_source;
    check_bounded = Cabol_lamada_midnight.Midnight_bounded_vector.check_source };
  { label = "linada"; filename = "board.lina"; frontend = "linada";
    boolean = {|target midnight_zkir_v1;
validator Counter {
  ledger enabled: Bool := false;
  argument flag: Bool;
  circuit counter() -> Bool {
    require(flag);
    write(enabled, flag);
    return true;
  }
}
|};
    privacy = {|target midnight_zkir_v1;
validator BulletinBoard {
  const BoardDomain: Bytes10 := "bboard:pk:";
  ledger boardStatus: Boolean := false;
  ledger currentMessage: Bytes64 := ZeroBytes64;
  ledger authorKey: Bytes32 := ZeroBytes32;
  witness secretKey: Bytes32;
  circuit post(passingMessage: Bytes64) -> Unit {
    Bytes32 derivedKey;
    require(boardStatus = false);
    secretKey = midnight_get_local_witness();
    derivedKey = persistent_hash(BoardDomain, secretKey);
    write_disclosed(boardStatus, true);
    write_disclosed(currentMessage, passingMessage);
    write_disclosed(authorKey, derivedKey);
    return;
  }
  circuit clear() -> Unit {
    Bytes32 derivedKey;
    require(boardStatus = true);
    secretKey = midnight_get_local_witness();
    derivedKey = persistent_hash(BoardDomain, secretKey);
    require(derivedKey = authorKey);
    write_disclosed(boardStatus, false);
    write_disclosed(currentMessage, ZeroBytes64);
    write_disclosed(authorKey, ZeroBytes32);
    return;
  }
}
|};
    mapsrc = {|target midnight_zkir_v1;
validator BalanceMap {
  ledger balances: Map<Bytes32, Uint64>;
  circuit insertAndRead(accountKey: Bytes32, newBalance: Uint64) -> Uint64 {
    midnight_insert_disclosed(balances, accountKey, newBalance);
    return midnight_read(balances, accountKey);
  }
  circuit readBalance(accountKey: Bytes32) -> Uint64 {
    return midnight_read(balances, accountKey);
  }
}
|};
    bounded = {|target midnight_zkir_v1;
validator BoundedVector {
  ledger counter: Uint64 := 0;
  circuit setFirst(values: Vector<Uint64, 2>) -> Uint64 {
    write_disclosed(counter, values[0]);
    return counter;
  }
  circuit setSecond(values: Vector<Uint64, 2>) -> Uint64 {
    write_disclosed(counter, values[1]);
    return counter;
  }
  circuit setFirstDirectReturn(values: Vector<Uint64, 2>) -> Uint64 {
    write_disclosed(counter, values[0]);
    return values[0];
  }
  circuit readCounter() -> Uint64 {
    return counter;
  }
}
|};
    bad_privacy = ({|write_disclosed(authorKey, derivedKey)|}, {|write_disclosed(missingKey, derivedKey)|});
    bad_map = ({|midnight_insert_disclosed(balances, accountKey, newBalance)|}, {|midnight_insert_disclosed(balances, newBalance, accountKey)|});
    bad_bounded = ({|values[0]|}, {|values[2]|});
    bad_write = ({|write_disclosed(counter, values[0])|}, {|write_disclosed(missingCounter, values[0])|});
    bad_return = ({|return counter;|}, {|return missingCounter;|});
    bad_operand = ({|values[0]|}, {|missing[0]|});
    bad_length = ({|Vector<Uint64, 2>|}, {|Vector<Uint64, 3>|});
    claims_boolean = Cabol_linada_midnight.Midnight_syntax.claims_source;
    claims_privacy = Cabol_linada_midnight.Midnight_privacy_check.claims_source;
    claims_map = Cabol_linada_midnight.Midnight_map_check.claims_source;
    claims_bounded = Cabol_linada_midnight.Midnight_bounded_vector.claims_source;
    check_boolean = Cabol_linada_midnight.Midnight_check.check_source;
    check_privacy = Cabol_linada_midnight.Midnight_privacy_check.check_source;
    check_map = Cabol_linada_midnight.Midnight_map_check.check_source;
    check_bounded = Cabol_linada_midnight.Midnight_bounded_vector.check_source };
  { label = "adatalk"; filename = "board.atalk"; frontend = "adatalk";
    boolean = {|Validator subclass: Counter [
    target: #MidnightZkirV1.
    ledger enabled: Boolean := false.
    argument flag: Boolean.
    circuit counter [
        self require: flag.
        self write: enabled value: flag.
        ^ true.
    ]
]
|};
    privacy = {|Validator subclass: BulletinBoard [
    target: #MidnightZkirV1.
    const BoardDomain: Bytes10 := "bboard:pk:".
    ledger boardStatus: Boolean := false.
    ledger currentMessage: Bytes64 := ZeroBytes64.
    ledger authorKey: Bytes32 := ZeroBytes32.
    witness secretKey: Bytes32.
    circuit post [
        argument passingMessage: Bytes64.
        local derivedKey: Bytes32.
        self require: boardStatus = false.
        secretKey := MidnightV1 getLocalWitness.
        derivedKey := MidnightV1 persistentHash: BoardDomain secret: secretKey.
        self write: boardStatus value: true.
        self write: currentMessage value: passingMessage.
        self write: authorKey value: derivedKey.
        ^ true.
    ]
    circuit clear [
        local derivedKey: Bytes32.
        self require: boardStatus = true.
        secretKey := MidnightV1 getLocalWitness.
        derivedKey := MidnightV1 persistentHash: BoardDomain secret: secretKey.
        self require: derivedKey = authorKey.
        self write: boardStatus value: false.
        self write: currentMessage value: ZeroBytes64.
        self write: authorKey value: ZeroBytes32.
        ^ true.
    ]
]
|};
    mapsrc = {|Validator subclass: BalanceMap [
    target: #MidnightZkirV1.
    ledger balances: Map<Bytes32, Uint64>.
    circuit insertAndRead [
        argument accountKey: Bytes32.
        argument newBalance: Uint64.
        self insert: balances key: accountKey value: newBalance.
        ^ self read: balances key: accountKey.
    ]
    circuit readBalance [
        argument accountKey: Bytes32.
        ^ self read: balances key: accountKey.
    ]
]
|};
    bounded = {|Validator subclass: BoundedVector [
    target: #MidnightZkirV1.
    ledger counter: Uint64 := 0.
    circuit setFirst [
        argument values: Vector<Uint64, 2>.
        self write: counter value: (values at: 1).
        ^ counter.
    ]
    circuit setSecond [
        argument values: Vector<Uint64, 2>.
        self write: counter value: (values at: 2).
        ^ counter.
    ]
    circuit setFirstDirectReturn [
        argument values: Vector<Uint64, 2>.
        self write: counter value: (values at: 1).
        ^ (values at: 1).
    ]
    circuit readCounter [
        ^ counter.
    ]
]
|};
    bad_privacy = ({|self write: authorKey value: derivedKey.|}, {|self write: missingKey value: derivedKey.|});
    bad_map = ({|self insert: balances key: accountKey value: newBalance.|}, {|self insert: balances key: newBalance value: accountKey.|});
    bad_bounded = ({|(values at: 1)|}, {|(values at: 3)|});
    bad_write = ({|self write: counter value: (values at: 1).|}, {|self write: missingCounter value: (values at: 1).|});
    bad_return = ({|^ counter.|}, {| ^ missingCounter.|});
    bad_operand = ({|(values at: 1)|}, {| (missing at: 1)|});
    bad_length = ({|Vector<Uint64, 2>|}, {|Vector<Uint64, 3>|});
    claims_boolean = Cabol_adatalk_midnight.Midnight_syntax.claims_source;
    claims_privacy = Cabol_adatalk_midnight.Midnight_privacy_check.claims_source;
    claims_map = Cabol_adatalk_midnight.Midnight_map_check.claims_source;
    claims_bounded = Cabol_adatalk_midnight.Midnight_bounded_vector.claims_source;
    check_boolean = Cabol_adatalk_midnight.Midnight_check.check_source;
    check_privacy = Cabol_adatalk_midnight.Midnight_privacy_check.check_source;
    check_map = Cabol_adatalk_midnight.Midnight_map_check.check_source;
    check_bounded = Cabol_adatalk_midnight.Midnight_bounded_vector.check_source };
  { label = "objuplc"; filename = "board.m"; frontend = "obj-uplc";
    boolean = {|@target(midnight-zkir-v1)
@ledger Bool enabled = false;
@argument Bool flag;
@validator(midnight) Counter
@implementation Counter
- (void)counter {
  require(flag);
  [self write:enabled value:flag];
  return;
}
@end
|};
    privacy = {|@target(midnight-zkir-v1)
@const Bytes10 BoardDomain = "bboard:pk:";
@ledger Boolean boardStatus = false;
@ledger Bytes64 currentMessage = ZeroBytes64;
@ledger Bytes32 authorKey = ZeroBytes32;
@witness Bytes32 secretKey;
@validator(midnight) BulletinBoard
@implementation BulletinBoard
- (void)post(Bytes64 passingMessage) {
  Bytes32 derivedKey;
  require(boardStatus = false);
  secretKey = [MidnightV1 getLocalWitness];
  derivedKey = persistent_hash(BoardDomain, secretKey);
  [self write:boardStatus value:true];
  [self write:currentMessage value:passingMessage];
  [self write:authorKey value:derivedKey];
  return;
}
- (void)clear() {
  Bytes32 derivedKey;
  require(boardStatus = true);
  secretKey = [MidnightV1 getLocalWitness];
  derivedKey = persistent_hash(BoardDomain, secretKey);
  require(derivedKey = authorKey);
  [self write:boardStatus value:false];
  [self write:currentMessage value:ZeroBytes64];
  [self write:authorKey value:ZeroBytes32];
  return;
}
@end
|};
    mapsrc = {|@target(midnight-zkir-v1)
@ledger Map<Bytes32, Uint64> balances;
@validator(midnight) BalanceMap
@implementation BalanceMap
- (Uint64)insertAndRead(Bytes32 accountKey, Uint64 newBalance) {
  [self insert:balances key:accountKey value:newBalance];
  return [self read:balances key:accountKey];
}
- (Uint64)readBalance(Bytes32 accountKey) {
  return [self read:balances key:accountKey];
}
@end
|};
    bounded = {|@target(midnight-zkir-v1)
@ledger Uint64 counter = 0;
@validator(midnight) BoundedVector
@implementation BoundedVector
- (Uint64)setFirst(Vector<Uint64, 2> values) {
  [self write:counter value:values[0]];
  return counter;
}
- (Uint64)setSecond(Vector<Uint64, 2> values) {
  [self write:counter value:values[1]];
  return counter;
}
- (Uint64)setFirstDirectReturn(Vector<Uint64, 2> values) {
  [self write:counter value:values[0]];
  return values[0];
}
- (Uint64)readCounter() {
  return counter;
}
@end
|};
    bad_privacy = ({|[self write:authorKey value:derivedKey];|}, {|[self write:missingKey value:derivedKey];|});
    bad_map = ({|[self insert:balances key:accountKey value:newBalance];|}, {|[self insert:balances key:newBalance value:accountKey];|});
    bad_bounded = ({|values[0]|}, {|values[2]|});
    bad_write = ({|[self write:counter value:values[0]];|}, {| [self write:missingCounter value:values[0]];|});
    bad_return = ({|return counter;|}, {|return missingCounter;|});
    bad_operand = ({|values[0]|}, {|missing[0]|});
    bad_length = ({|Vector<Uint64, 2>|}, {|Vector<Uint64, 3>|});
    claims_boolean = Cabol_obj_uplc_midnight.Midnight_syntax.claims_source;
    claims_privacy = Cabol_obj_uplc_midnight.Midnight_privacy_check.claims_source;
    claims_map = Cabol_obj_uplc_midnight.Midnight_map_check.claims_source;
    claims_bounded = Cabol_obj_uplc_midnight.Midnight_bounded_vector.claims_source;
    check_boolean = Cabol_obj_uplc_midnight.Midnight_check.check_source;
    check_privacy = Cabol_obj_uplc_midnight.Midnight_privacy_check.check_source;
    check_map = Cabol_obj_uplc_midnight.Midnight_map_check.check_source;
    check_bounded = Cabol_obj_uplc_midnight.Midnight_bounded_vector.check_source };
]

let render_ok label prepared =
  let abi = Cabol_midnight.Product_service.abi_text prepared in
  assert_true (String.length abi > 0) (label ^ " empty ABI text");
  let compact =
    Cabol_midnight.Compact_gen.render (Cabol_midnight.Product_service.ir prepared)
  in
  assert_true (contains compact "circuit") (label ^ " Compact render lacks a circuit");
  let zkir =
    Cabol_midnight.Exec_ir_emit.render (Cabol_midnight.Product_service.ir prepared)
  in
  assert_true (String.length zkir > 100) (label ^ " ZKIR exec render too small")

let codes ds =
  String.concat "; "
    (List.map (fun d ->
       d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message ^ " @"
       ^ string_of_int d.Cabol_midnight.Checked_input.span.line_start) ds)

let test_language (l : lang) =
  let fn = l.filename in
  (* Route claims are disjoint on route markers; the Boolean route claims
     by target selector alone, so new routes must claim their own sources
     and must not claim the Boolean source. *)
  assert_true (l.claims_boolean ~filename:fn ~source:l.boolean) (l.label ^ " boolean not claimed");
  assert_true (not (l.claims_privacy ~filename:fn ~source:l.boolean)) (l.label ^ " privacy claimed boolean");
  assert_true (not (l.claims_map ~filename:fn ~source:l.boolean)) (l.label ^ " map claimed boolean");
  assert_true (not (l.claims_bounded ~filename:fn ~source:l.boolean)) (l.label ^ " bounded claimed boolean");
  assert_true (l.claims_privacy ~filename:fn ~source:l.privacy) (l.label ^ " privacy not claimed");
  assert_true (not (l.claims_map ~filename:fn ~source:l.privacy)) (l.label ^ " map claimed privacy");
  assert_true (not (l.claims_bounded ~filename:fn ~source:l.privacy)) (l.label ^ " bounded claimed privacy");
  assert_true (l.claims_map ~filename:fn ~source:l.mapsrc) (l.label ^ " map not claimed");
  assert_true (not (l.claims_privacy ~filename:fn ~source:l.mapsrc)) (l.label ^ " privacy claimed map");
  assert_true (not (l.claims_bounded ~filename:fn ~source:l.mapsrc)) (l.label ^ " bounded claimed map");
  assert_true (l.claims_bounded ~filename:fn ~source:l.bounded) (l.label ^ " bounded not claimed");
  assert_true (not (l.claims_privacy ~filename:fn ~source:l.bounded)) (l.label ^ " privacy claimed bounded");
  assert_true (not (l.claims_map ~filename:fn ~source:l.bounded)) (l.label ^ " map claimed bounded");
  (* Boolean Checked route still prepares. *)
  (match l.check_boolean ~filename:fn ~source:l.boolean with
   | Error ds -> failwith (l.label ^ " boolean rejected: " ^ codes ds)
   | Ok checked ->
       (match Cabol_midnight.Product_service.prepare_checked checked with
        | Error ds -> failwith (l.label ^ " boolean prepare rejected: " ^ codes ds)
        | Ok prepared -> render_ok (l.label ^ " boolean") prepared));
  (* Privacy route. *)
  (match l.check_privacy ~filename:fn ~source:l.privacy with
   | Error ds -> failwith (l.label ^ " privacy rejected: " ^ codes ds)
   | Ok checked ->
       let contract = Cabol_midnight.Privacy_input.contract checked in
       assert_true (contract.frontend = l.frontend) (l.label ^ " privacy frontend provenance");
       assert_true (contract.target = Cabol_midnight.Privacy_input.Midnight_zkir_v1) (l.label ^ " privacy target");
       (match Cabol_midnight.Product_service.prepare_privacy checked with
        | Error ds -> failwith (l.label ^ " privacy prepare rejected: " ^ codes ds)
        | Ok prepared -> render_ok (l.label ^ " privacy") prepared));
  (match l.check_privacy ~filename:fn
           ~source:(replace_once l.privacy (fst l.bad_privacy) (snd l.bad_privacy)) with
   | Ok _ -> failwith (l.label ^ " privacy bad reference accepted")
   | Error _ -> ());
  (* Privacy const declared width: BoardDomain is Bytes10, so a shorter
     literal must be rejected instead of silently redeclaring its width. *)
  (match l.check_privacy ~filename:fn
           ~source:(replace_once l.privacy {|"bboard:pk:"|} {|"short"|}) with
   | Ok _ -> failwith (l.label ^ " privacy const wrong-width literal accepted")
   | Error _ -> ());
  (* Map route. *)
  (match l.check_map ~filename:fn ~source:l.mapsrc with
   | Error ds -> failwith (l.label ^ " map rejected: " ^ codes ds)
   | Ok checked ->
       let contract = Cabol_midnight.Map_input.contract checked in
       assert_true (contract.frontend = l.frontend) (l.label ^ " map frontend provenance");
       assert_true (contract.target = Cabol_midnight.Map_input.Midnight_zkir_v1) (l.label ^ " map target");
       (match Cabol_midnight.Product_service.prepare_map checked with
        | Error ds -> failwith (l.label ^ " map prepare rejected: " ^ codes ds)
        | Ok prepared -> render_ok (l.label ^ " map") prepared));
  (match l.check_map ~filename:fn
           ~source:(replace_once l.mapsrc (fst l.bad_map) (snd l.bad_map)) with
   | Ok _ -> failwith (l.label ^ " map swapped key/value accepted")
   | Error _ -> ());
  (* Bounded-vector route. *)
  (match l.check_bounded ~filename:fn ~source:l.bounded with
   | Error ds -> failwith (l.label ^ " bounded rejected: " ^ codes ds)
   | Ok checked ->
       let contract = Cabol_midnight.Bounded_vector_input.contract checked in
       assert_true (contract.frontend = l.frontend) (l.label ^ " bounded frontend provenance");
       assert_true (contract.target = Cabol_midnight.Bounded_vector_input.Midnight_zkir_v1) (l.label ^ " bounded target");
       assert_true (List.length contract.entries = 4) (l.label ^ " bounded entry count");
       (match Cabol_midnight.Product_service.prepare_bounded_vector checked with
        | Error ds -> failwith (l.label ^ " bounded prepare rejected: " ^ codes ds)
        | Ok prepared -> render_ok (l.label ^ " bounded") prepared));
  (match l.check_bounded ~filename:fn
           ~source:(replace_once l.bounded (fst l.bad_bounded) (snd l.bad_bounded)) with
   | Ok _ -> failwith (l.label ^ " bounded bad index accepted")
   | Error _ -> ());
  List.iter (fun (label, source) ->
    match l.check_bounded ~filename:fn ~source with
    | Ok _ -> failwith (l.label ^ " bounded " ^ label ^ " accepted")
    | Error _ -> ())
    [ ("bad write target", replace_once l.bounded (fst l.bad_write) (snd l.bad_write));
      ("bad return name", replace_once l.bounded (fst l.bad_return) (snd l.bad_return));
      ("bad vector operand", replace_once l.bounded (fst l.bad_operand) (snd l.bad_operand));
      ("mixed vector length", replace_second l.bounded (fst l.bad_length) (snd l.bad_length)) ];
  Printf.printf "%s: boolean+privacy+map+bounded ok\n%!" l.label

let () =
  Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
  List.iter test_language langs;
  print_endline "ok (8 languages x 4 routes)"
