(* Open schemas and lexical shadowing: values are decoded from actual Data,
   never synthesized from source text or from the expected result. *)
open OUnit2
open Uplc_c_test_support

let integer n = U.I (Z.of_int n)
let record fields : U.data = U.Constr (Z.zero,fields)
let datum_ctx d = with_datum (purpose_context "spending") d
let check source datum =
  let arts = compile source in
  check_both ~label:"collection/accept" ~accept:true arts (datum_ctx datum);
  arts

let lists_and_maps _ =
  let source = {|
    typedef struct {
        list_t(plutus_int_t) values;
        map_t(bytes_t, plutus_int_t) weights;
    } Basket;
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, const Basket *d, data_t r) {
        plutus_int_t sum = 0;
        plutus_int_t positive_count = 0;
        for (size_t i = 0; i < d->values.len; i++) {
            if (d->values.items[i] < 0) { continue; }
            sum += d->values.items[i];
            positive_count += 1;
        }
        plutus_int_t weight = 0;
        plutus_int_t weight_a = 0;
        for (size_t i = 0; i < d->weights.len; i++) {
            weight += d->weights.items[i].value;
            if (d->weights.items[i].key == "A") {
                weight_a += d->weights.items[i].value;
            }
        }
        return d->values.len == 3 && positive_count == 2 && sum == 14
            && weight == 9 && weight_a == 4;
    }
  |} in
  let weights = U.Map [U.B(Bytes.of_string "A"),integer 4; U.B(Bytes.of_string "B"),integer 5] in
  let arts = check source (record [U.DataList[integer 7;integer 7;integer (-2)];weights]) in
  check_both ~label:"collection/duplicate-list-value-is-not-deduplicated" ~accept:false arts
    (datum_ctx (record [U.DataList[integer 7;integer 6;integer (-2)];weights]));
  check_both ~label:"collection/empty-map" ~accept:false arts
    (datum_ctx (record [U.DataList[integer 7;integer 7;integer (-2)];U.Map []]))

let loop_index_shadow _ =
  let source = {|
    typedef struct { list_t(plutus_int_t) values; } Items;
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, const Items *d, data_t r) {
        plutus_int_t total = 0;
        for (size_t i = 0; i < d->values.len; i++) {
            { size_t i = 1; total += d->values.items[i]; }
        }
        return total == 15;
    }
  |} in
  ignore (check source (record [U.DataList[integer 3;integer 5;integer 9]]))

let shadowed_assignment _ =
  let source = {|
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, data_t d, data_t r) {
        const int x = 0;
        for (int i = 0; i < 3; i++) {
            int x = 1;
            x += i;
        }
        return x == 0;
    }
  |} in
  ignore (check source (integer 0))

let union_guard_shadow _ =
  let source = {|
    enum Tag { Some = 0, None = 1 };
    typedef struct { enum Tag tag; union { struct { int value; } some; } as; } Choice;
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, const Choice *d, const Choice *r) {
        switch (r->tag) {
            case Some: {
                Choice r = d;
                return r.as.some.value == 7;
            }
            case None: return false;
        }
        return false;
    }
  |} in
  require_error ~code:"UPLC-E3021" source

let union_guard_loop_assignment _ =
  require_error ~code:"UPLC-E3021" {|
    enum Tag { Some = 0, None = 1 };
    typedef struct { enum Tag tag; union { struct { int value; } some; } as; } Choice;
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, const Choice *d, Choice r) {
        for (int i = 0; i < 2; i++) {
            switch (r.tag) {
                case Some:
                    for (int j = 0; j < 1; j++) { r = d; }
                    return r.as.some.value == 7;
                case None: return false;
            }
        }
        return false;
    }
  |}

let unsigned_common_width _ =
  let source = {|
    typedef struct { uint8_t small; uint32_t wide; } MixedBits;
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, const MixedBits *d, data_t r) {
        return (d->small | d->wide) == 257 && (d->wide | d->small) == 257
            && (d->small ^ d->wide) == 257 && (d->wide ^ d->small) == 257;
    }
  |} in
  ignore (check source (record [integer 1;integer 256]))

let byte_literal_equality _ =
  let source = {|
    typedef struct { bytes_t key; } Key;
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, const Key *d, data_t r) {
        return "A" == d->key && d->key == "A";
    }
  |} in
  let arts = check source (record [U.B(Bytes.of_string "A")]) in
  check_both ~label:"bytes/literal-inequality" ~accept:false arts
    (datum_ctx (record [U.B(Bytes.of_string "B")]))

let union_member_name _ =
  let source = {|
    enum Tag { Some = 0, None = 1 };
    typedef struct { enum Tag tag; union { struct { int value; } some; } as; } Choice;
    [[plutus::validator(spending)]]
    bool e(const ScriptContext *ctx, data_t d, const Choice *r) {
        switch (r->tag) {
            case Some: return r->not_the_union.some.value == 7;
            case None: return false;
        }
        return false;
    }
  |} in
  let ds = C.check_source ~filename:"bad_union_field.upc" source in
  assert_bool ("misspelled union field must reject: " ^ diagnostics ds)
    (List.exists (fun d -> d.D.severity = D.Error && d.primary <> None) ds)

let () = run_test_tt_main ("uplC collections and scope" >::: [
  "generic lists and maps" >:: lists_and_maps;
  "shadowed induction index" >:: loop_index_shadow;
  "shadowed assignment to local" >:: shadowed_assignment;
  "union proof does not survive shadowing" >:: union_guard_shadow;
  "union proof does not survive nested loop assignment" >:: union_guard_loop_assignment;
  "mixed unsigned widths" >:: unsigned_common_width;
  "byte literal equality symmetry" >:: byte_literal_equality;
  "guard still checks union member spelling" >:: union_member_name;
])
