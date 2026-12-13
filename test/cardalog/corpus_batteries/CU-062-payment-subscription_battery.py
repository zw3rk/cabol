# PROVENANCE (lane w3d3-cardalog, mechanically checked):
#   unit: CU-062-payment-subscription
#   original: Anastasia-Labs/payment-subscription @ b3bbba982d20610189c58cdddd39ef6e3554ee47 : validators/payment-multi-validator.ak
#   fetched blob sha: e8a772fc6f375cda1c2dc1b6a9ce879df1cf9d32 (origin: github; bytes fetched at the pinned commit)
#   source sha256: af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15 (== SOURCE.md / .clog header)
# DEPLOYMENT (lane w3d3-cardalog): the validator is parameterised over
# service_policy_id and account_policy_id (payment-multi-validator.ak:13). The
# battery instantiates them as 0x71*28 and 0x72*28 through the sidecar
# (CU-062-payment-subscription.params.json, sha256 bound by the checker);
# `:- param(.., bytes)` is bound from it (SUB-PARAM-1; deployment
# configuration, never source literals). The script's own hash and payment
# policy is 0x55*28.
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3 sweep pass 3: mint and
# spend entry clauses over open `:- data` types, indexed tx_input/tx_ref_input/
# tx_output, list_elem installment schedules, map_entry value shape checks).
# The checks live in lib/payment-subscription/payment-multi-validator/
# validation.ak and utils.ak (cited by basename, `validation.ak:N-M`,
# `utils.ak:N-M`); the Data types are common/types.ak:32-90, 94-104; the CIP-68
# prefixes common/cip68.ak (reference 000643b0, user 000de140, length 4) and
# the token-name swap common/utils.ak:4-18.
# WIRE SHAPE (verified row-by-row against the fetched original and its library):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<PaymentValidatorDatum> @ payment-multi-validator.ak:49 =
#   Payment Constr 0 [PaymentDatum Constr 0 [service_ref_tn, subscriber_ref_tn,
#   start, end, original_end, List<Installment Constr 0 [claimable_at,
#   claimable_amount]>]] | Penalty Constr 1 [PenaltyDatum Constr 0
#   [service_ref_tn, subscriber_ref_tn]] (types.ak:32-54); the service
#   reference input carries ServiceDatum Constr 0 [fee_policy, fee_asset, fee,
#   penalty_policy, penalty_asset, penalty_fee, interval_length, num_intervals,
#   is_active] (types.ak:94-104);
#   redeemer: mint MintPayment @ payment-multi-validator.ak:14 = InitSubscripton
#   Constr 0 [3 ints] | TerminateSubscription Constr 1 [] (types.ak:56-63); spend
#   SpendPayment @ payment-multi-validator.ak:50 = Extend Constr 0 [4 ints] |
#   MerchantWithdraw Constr 1 [5 ints] | Unsubscribe Constr 2 [4 ints] |
#   SubscriberWithdraw Constr 3 [3 ints] (types.ak:65-90); rows feed malformed
#   twins (tag 4 / tag 2 mint / wrong arity / integer)
# WIRE-DATUM: Constr(tags=0..1;arity=1) @ types.ak:51-54 | none @ payment-multi-validator.ak:54 | int (a spent datum that is not a PaymentValidatorDatum) @ payment-multi-validator.ak:54 | Constr:0:1 (Payment) @ types.ak:51-54
# WIRE-REDEEMER: Constr(tags=0..3;arity=0..5) @ types.ak:56-90 | Constr(tags=4;arity=4) (malformed unknown constructor) @ types.ak:65-90 | int (malformed integer redeemer) @ payment-multi-validator.ak:14-48
#   row 1: validation.ak:96-211; payment-multi-validator.ak:14-46 (init subscription with a token fee and three installments: both ACCEPT)
#   row 2: validation.ak:96-211; payment-multi-validator.ak:14-46 (init subscription with an ada fee: both ACCEPT)
#   row 3: validation.ak:24-27; validation.ak:150 (init validity upper bound closed, closure unread: both ACCEPT)
#   row 4: utils.ak:17 (init start after the validity upper bound: both ACCEPT)
#   row 5: utils.ak:17 (init start before the validity upper bound: both REJECT)
#   row 6: validation.ak:24-27; validation.ak:150 (init validity upper bound infinite: both REJECT)
#   row 7: utils.ak:18-19 (init subscription length differs from the service interval product: both REJECT)
#   row 8: utils.ak:20 (init original end differs from the end: both REJECT)
#   row 9: utils.ak:21-35 (init middle installment amount wrong: both REJECT)
#   row 10: utils.ak:21-35 (init middle installment time wrong: both REJECT)
#   row 11: utils.ak:21-35 (init last installment before the end: both REJECT)
#   row 12: utils.ak:21-35 (init one installment missing: both REJECT)
#   row 13: utils.ak:21-35 (init one installment extra: both REJECT)
#   row 14: utils.ak:21-35 (init no installments: both REJECT)
#   row 15: utils.ak:21-35 (init installments out of order: both REJECT)
#   row 16: validation.ak:158-165; validation.ak:203-210 (init inactive service: both REJECT)
#   row 17: validation.ak:130-139 (init subscriber input holds no user token: both REJECT)
#   row 18: validation.ak:130-139 (init subscriber holds the reference prefixed name: both REJECT)
#   row 19: validation.ak:134-139 (init subscriber token under the service policy: both REJECT)
#   row 20: validation.ak:134-139 (init subscriber holds two user tokens: both REJECT)
#   row 21: validation.ak:141-146 (init service token absent: both REJECT)
#   row 22: validation.ak:141-146 (init service token under the account policy: both REJECT)
#   row 23: validation.ak:141-146 (init service token quantity two: both REJECT)
#   row 24: validation.ak:141-146 (init service token name differs from the datum: both REJECT)
#   row 25: validation.ak:148-149 (init payment output at a key address: both REJECT)
#   row 26: validation.ak:148-149 (init payment output at another script: both REJECT)
#   row 27: validation.ak:148-149 (init payment output with a stake credential: both ACCEPT)
#   row 28: validation.ak:112-117 (init payment output with a datum hash: both REJECT)
#   row 29: validation.ak:112-117 (init payment output without a datum: both REJECT)
#   row 30: validation.ak:118 (init payment output datum is Penalty: both REJECT)
#   row 31: validation.ak:118 (init payment output datum is an integer: both REJECT)
#   row 32: validation.ak:167-189 (init output value with a foreign policy: both REJECT)
#   row 33: validation.ak:173-176 (init token fee one short: both REJECT)
#   row 34: validation.ak:173-176 (init token fee one over: both REJECT)
#   row 35: validation.ak:173-176 (init ada fee one lovelace short: both REJECT)
#   row 36: validation.ak:173-176 (init ada fee one lovelace over: both REJECT)
#   row 37: validation.ak:177-179; validation.ak:191-197 (init output lacks the payment token: both REJECT)
#   row 38: validation.ak:177-179 (init output holds two payment tokens: both REJECT)
#   row 39: validation.ak:177-179 (init output payment token under another name: both REJECT)
#   row 40: validation.ak:173-176 (init fee entry holds two token names: both REJECT)
#   row 41: validation.ak:180-181 (init ada entry carries an extra token name: both ACCEPT)
#   row 42: validation.ak:191-197 (init output value without an ada entry: both REJECT)
#   row 43: validation.ak:199-200 (init mint quantity two: both REJECT)
#   row 44: validation.ak:199-200 (init mint another token name: both REJECT)
#   row 45: validation.ak:199 (init two token names minted under the policy: both REJECT)
#   row 46: validation.ak:199 (init nothing minted: both REJECT)
#   row 47: validation.ak:199 (init token minted under a foreign policy only: both REJECT)
#   row 48: validation.ak:199-200 (init foreign policy minted alongside: both ACCEPT)
#   row 49: validation.ak:109; validation.ak:112-117; validation.ak:120-127 (init entries at index one behind foreign entries: both ACCEPT)
#   row 50: validation.ak:109-110 (init subscriber index points at a foreign input: both REJECT)
#   row 51: validation.ak:120-127 (init service index out of range: both REJECT)
#   row 52: validation.ak:120-127 (init service index negative: both REJECT)
#   row 53: validation.ak:109 (init subscriber index out of range: both REJECT)
#   row 54: validation.ak:112-117 (init payment output index out of range: both REJECT)
#   row 55: validation.ak:120-127 (init service datum not inline: both REJECT)
#   row 56: validation.ak:128 (init service datum with eight fields: both REJECT)
#   row 57: validation.ak:118 (init payment datum with five fields: both REJECT)
#   row 58: utils.ak:21-35 (init payment datum installment is an integer: both REJECT)
#   row 59: validation.ak:214-220; payment-multi-validator.ak:14-46 (init with the terminate redeemer and a positive mint: both REJECT)
#   row 60: payment-multi-validator.ak:14-46 (init with an integer redeemer: both REJECT)
#   row 61: payment-multi-validator.ak:14-46 (init redeemer with two fields: both REJECT)
#   row 62: payment-multi-validator.ak:14-46 (init redeemer with tag two: both REJECT)
#   row 63: payment-multi-validator.ak:146-148 (init in a rewarding context: both REJECT)
#   row 64: payment-multi-validator.ak:146-148 (init in a certifying context: both REJECT)
#   row 65: validation.ak:130-139; common/utils.ak:4-18 (init subscriber reference name shorter than the prefix: both ACCEPT)
#   row 66: validation.ak:96-211; utils.ak:17-35 (init one interval service: both ACCEPT)
#   row 67: validation.ak:214-220; payment-multi-validator.ak:14-46 (terminate burns one payment token: both ACCEPT)
#   row 68: validation.ak:218 (terminate mints one payment token: both REJECT)
#   row 69: validation.ak:218 (terminate burns two payment tokens: both REJECT)
#   row 70: validation.ak:218-219 (terminate burns another token name: both REJECT)
#   row 71: validation.ak:218 (terminate burns two token names: both REJECT)
#   row 72: validation.ak:218 (terminate nothing minted: both REJECT)
#   row 73: validation.ak:218 (terminate burn under a foreign policy only: both REJECT)
#   row 74: validation.ak:218-219 (terminate foreign mint alongside the burn: both ACCEPT)
#   row 75: payment-multi-validator.ak:14-46 (terminate with an integer redeemer: both REJECT)
#   row 76: validation.ak:223-312; payment-multi-validator.ak:48-144 (extend by two intervals with a token fee: both ACCEPT)
#   row 77: validation.ak:223-312; payment-multi-validator.ak:48-144 (extend by two intervals with an ada fee: both ACCEPT)
#   row 78: utils.ak:76-77 (extend paying more than required: both ACCEPT)
#   row 79: validation.ak:270-271 (extend output with a stake credential: both ACCEPT)
#   row 80: utils.ak:66-74; utils.ak:79-80 (extend rewriting the old installments in the new datum: both ACCEPT)
#   row 81: validation.ak:237-241 (extend input without the payment token: both ACCEPT)
#   row 82: utils.ak:64-65; utils.ak:81-95 (extend by one interval: both ACCEPT)
#   row 83: validation.ak:237-240; validation.ak:245-252; validation.ak:261-266 (extend entries at index one behind foreign entries: both ACCEPT)
#   row 84: utils.ak:76-77 (extend gain one short: both REJECT)
#   row 85: utils.ak:51 (extend gain zero: both REJECT)
#   row 86: utils.ak:51 (extend value decreases: both REJECT)
#   row 87: utils.ak:51 (extend zero intervals: both REJECT)
#   row 88: utils.ak:51 (extend negative intervals: both REJECT)
#   row 89: utils.ak:64-74 (extend new end off by one: both REJECT)
#   row 90: utils.ak:66-74 (extend new datum start changed: both REJECT)
#   row 91: utils.ak:66-74 (extend new datum original end changed: both REJECT)
#   row 92: utils.ak:66-74 (extend new datum service token name changed: both REJECT)
#   row 93: utils.ak:66-74 (extend new datum subscriber token name changed: both REJECT)
#   row 94: utils.ak:81-95 (extend new installment amount wrong: both REJECT)
#   row 95: utils.ak:81-95 (extend new installment time wrong: both REJECT)
#   row 96: utils.ak:79-95 (extend one new installment missing: both REJECT)
#   row 97: utils.ak:79-95 (extend one new installment extra: both REJECT)
#   row 98: utils.ak:79-95 (extend new list shorter than the old list: both REJECT)
#   row 99: validation.ak:273-278; validation.ak:302-307 (extend inactive service: both REJECT)
#   row 100: validation.ak:253-258 (extend service token absent: both REJECT)
#   row 101: validation.ak:253-258 (extend service token for another name: both REJECT)
#   row 102: validation.ak:245-252 (extend service index out of range: both REJECT)
#   row 103: validation.ak:237-241 (extend input index points at a foreign input: both REJECT)
#   row 104: validation.ak:237-240 (extend payment input index out of range: both REJECT)
#   row 105: validation.ak:261-266 (extend output index out of range: both REJECT)
#   row 106: validation.ak:242-243 (extend payment input at a key address: both REJECT)
#   row 107: validation.ak:270-271 (extend output at a key address: both REJECT)
#   row 108: validation.ak:270-271 (extend output at another script: both REJECT)
#   row 109: validation.ak:261-266 (extend output with a datum hash: both REJECT)
#   row 110: validation.ak:261-266 (extend output without a datum: both REJECT)
#   row 111: validation.ak:267-268 (extend output datum is Penalty: both REJECT)
#   row 112: validation.ak:267-268 (extend output datum is an integer: both REJECT)
#   row 113: validation.ak:50-93; validation.ak:280-286 (extend output value with a foreign policy: both REJECT)
#   row 114: validation.ak:62-65 (extend output fee entry holds two token names: both REJECT)
#   row 115: validation.ak:84-92 (extend output lacks the payment token: both REJECT)
#   row 116: validation.ak:66-72 (extend output holds two payment tokens: both REJECT)
#   row 117: utils.ak:76-77 (extend ada fee gain one short: both REJECT)
#   row 118: validation.ak:310 (extend spent datum is Penalty: both REJECT)
#   row 119: payment-multi-validator.ak:54 (extend spending datum absent: both REJECT)
#   row 120: payment-multi-validator.ak:48-144; payment-multi-validator.ak:54 (extend spending datum is an integer: both REJECT)
#   row 121: payment-multi-validator.ak:48-144 (extend with a mint redeemer shape: both REJECT)
#   row 122: payment-multi-validator.ak:48-144 (extend with an unknown redeemer tag: both REJECT)
#   row 123: payment-multi-validator.ak:48-144 (extend redeemer with three fields: both REJECT)
#   row 124: validation.ak:241 (extend own reference names another input: both REJECT)
#   row 125: payment-multi-validator.ak:146-148 (extend in a rewarding context: both REJECT)
#   row 126: payment-multi-validator.ak:14-46 (extend redeemer in a minting context: both REJECT)
#   row 127: validation.ak:315-480; payment-multi-validator.ak:48-144 (merchant withdraws one installment: both ACCEPT)
#   row 128: validation.ak:425-434 (merchant withdraws two installments: both ACCEPT)
#   row 129: validation.ak:415-423 (merchant withdraws all installments keeping some value: both ACCEPT)
#   row 130: validation.ak:422; validation.ak:425-434 (merchant withdraw count above the list length: both ACCEPT)
#   row 131: validation.ak:435-436 (merchant removes less value than allowed: both ACCEPT)
#   row 132: validation.ak:435-436 (merchant output value increases: both ACCEPT)
#   row 133: validation.ak:399-411 (merchant withdraws with an ada fee: both ACCEPT)
#   row 134: validation.ak:330-336; validation.ak:344-351; validation.ak:387-392 (merchant entries at index one behind foreign entries: both ACCEPT)
#   row 135: validation.ak:396-397 (merchant output with a stake credential: both ACCEPT)
#   row 136: validation.ak:413 (merchant withdraws zero installments: both REJECT)
#   row 137: validation.ak:413 (merchant withdraws a negative count: both REJECT)
#   row 138: validation.ak:429-433 (merchant installment claimable exactly at the lower bound: both REJECT)
#   row 139: validation.ak:425-434 (merchant second installment still in the future: both REJECT)
#   row 140: validation.ak:435-436 (merchant value decrease exceeds the withdrawn amounts: both REJECT)
#   row 141: validation.ak:415-423 (merchant new datum keeps every installment: both REJECT)
#   row 142: validation.ak:415-423 (merchant new datum drops too many installments: both REJECT)
#   row 143: validation.ak:415-423 (merchant new datum drops the last installment: both REJECT)
#   row 144: validation.ak:415-423 (merchant new datum start changed: both REJECT)
#   row 145: validation.ak:415-423 (merchant new datum end changed: both REJECT)
#   row 146: validation.ak:415-423 (merchant new datum original end changed: both REJECT)
#   row 147: validation.ak:415-423 (merchant new datum service token name changed: both REJECT)
#   row 148: validation.ak:415-423 (merchant new datum subscriber token name changed: both REJECT)
#   row 149: validation.ak:378-385 (merchant input lacks the owner token: both REJECT)
#   row 150: validation.ak:378-385 (merchant owner token has another name: both REJECT)
#   row 151: validation.ak:380-385 (merchant owner token under the account policy: both REJECT)
#   row 152: validation.ak:378-385 (merchant holds the reference prefixed name: both REJECT)
#   row 153: validation.ak:380-385 (merchant owner token quantity two: both REJECT)
#   row 154: validation.ak:341-342 (merchant payment input lacks the payment token: both REJECT)
#   row 155: validation.ak:337 (merchant own reference names another input: both REJECT)
#   row 156: validation.ak:353-358; validation.ak:438-448 (merchant inactive service: both REJECT)
#   row 157: validation.ak:371-376 (merchant service token absent: both REJECT)
#   row 158: validation.ak:338-339 (merchant payment input at a key address: both REJECT)
#   row 159: validation.ak:396-397 (merchant output at another script: both REJECT)
#   row 160: validation.ak:396-397 (merchant output at a key address: both REJECT)
#   row 161: validation.ak:387-392 (merchant output without a datum: both REJECT)
#   row 162: validation.ak:387-392 (merchant output with a datum hash: both REJECT)
#   row 163: validation.ak:393-394 (merchant output datum is Penalty: both REJECT)
#   row 164: validation.ak:393-394 (merchant output datum is an integer: both REJECT)
#   row 165: validation.ak:405-411; validation.ak:50-93 (merchant output value with a foreign policy: both REJECT)
#   row 166: validation.ak:405-411; validation.ak:84-92 (merchant output lacks the payment token: both REJECT)
#   row 167: validation.ak:29-32; validation.ak:424 (merchant validity lower bound infinite: both REJECT)
#   row 168: validation.ak:344-351 (merchant service index out of range: both REJECT)
#   row 169: validation.ak:330-331 (merchant index out of range: both REJECT)
#   row 170: validation.ak:330-331 (merchant index negative: both REJECT)
#   row 171: validation.ak:333-336 (merchant payment index out of range: both REJECT)
#   row 172: validation.ak:387-392 (merchant output index out of range: both REJECT)
#   row 173: validation.ak:344-351 (merchant service datum not inline: both REJECT)
#   row 174: validation.ak:352 (merchant service datum with seven fields: both REJECT)
#   row 175: payment-multi-validator.ak:54 (merchant spending datum absent: both REJECT)
#   row 176: payment-multi-validator.ak:48-144 (merchant redeemer with four fields: both REJECT)
#   row 177: validation.ak:451-478; payment-multi-validator.ak:48-144 (merchant closes a penalty with the payment token burnt: both ACCEPT)
#   row 178: validation.ak:467-468 (merchant penalty close without a burn: both REJECT)
#   row 179: validation.ak:467-468 (merchant penalty close minting a payment token: both REJECT)
#   row 180: validation.ak:467-468 (merchant penalty close burning two payment tokens: both REJECT)
#   row 181: validation.ak:459-466 (merchant penalty close without the owner token: both REJECT)
#   row 182: validation.ak:470-477 (merchant penalty close with an inactive service: both REJECT)
#   row 183: validation.ak:453-458 (merchant penalty close service token absent: both REJECT)
#   row 184: validation.ak:341-342 (merchant penalty close payment input lacks the token: both REJECT)
#   row 185: validation.ak:467-468 (merchant penalty close with other own tokens minted: both ACCEPT)
#   row 186: validation.ak:337 (merchant penalty close own reference names another input: both REJECT)
#   row 187: validation.ak:338-339 (merchant penalty close payment input at a key address: both REJECT)
#   row 188: validation.ak:483-604; payment-multi-validator.ak:48-144 (unsubscribe penalty exit before the original end: both ACCEPT)
#   row 189: validation.ak:585-590 (unsubscribe penalty above the fee: both ACCEPT)
#   row 190: validation.ak:585-590 (unsubscribe ada penalty: both ACCEPT)
#   row 191: validation.ak:585-590 (unsubscribe zero penalty fee with the asset absent: both ACCEPT)
#   row 192: validation.ak:578-579 (unsubscribe penalty output with a stake credential: both ACCEPT)
#   row 193: validation.ak:585-590 (unsubscribe penalty output with extra assets: both ACCEPT)
#   row 194: validation.ak:507-510; validation.ak:516-519; validation.ak:527-534; validation.ak:569-574 (unsubscribe entries at index one behind foreign entries: both ACCEPT)
#   row 195: validation.ak:552-553; validation.ak:555-567 (unsubscribe free exit at the original end: both ACCEPT)
#   row 196: validation.ak:552-553 (unsubscribe free exit after the original end: both ACCEPT)
#   row 197: validation.ak:555 (unsubscribe free exit with an inactive service: both ACCEPT)
#   row 198: validation.ak:556-559 (unsubscribe free exit without a burn: both REJECT)
#   row 199: validation.ak:556-559 (unsubscribe free exit burning another name: both REJECT)
#   row 200: validation.ak:556-559 (unsubscribe free exit burning two payment tokens: both REJECT)
#   row 201: validation.ak:556-559 (unsubscribe free exit with another own token minted: both REJECT)
#   row 202: validation.ak:556-559 (unsubscribe free exit minting a payment token: both REJECT)
#   row 203: validation.ak:556-559 (unsubscribe free exit with a foreign policy alongside: both ACCEPT)
#   row 204: validation.ak:552-553; validation.ak:569-574 (unsubscribe one tick before the original end without a penalty: both REJECT)
#   row 205: validation.ak:585-590 (unsubscribe penalty one short: both REJECT)
#   row 206: validation.ak:585-590 (unsubscribe penalty asset absent: both REJECT)
#   row 207: validation.ak:575-576 (unsubscribe penalty datum is Payment shaped: both REJECT)
#   row 208: validation.ak:580-584 (unsubscribe penalty datum names swapped: both REJECT)
#   row 209: validation.ak:580-584 (unsubscribe penalty datum service name wrong: both REJECT)
#   row 210: validation.ak:580-584 (unsubscribe penalty datum subscriber name wrong: both REJECT)
#   row 211: validation.ak:578-579 (unsubscribe penalty output at a key address: both REJECT)
#   row 212: validation.ak:578-579 (unsubscribe penalty output at another script: both REJECT)
#   row 213: validation.ak:569-574 (unsubscribe penalty output without a datum: both REJECT)
#   row 214: validation.ak:569-574 (unsubscribe penalty output with a datum hash: both REJECT)
#   row 215: validation.ak:575-576 (unsubscribe penalty datum is an integer: both REJECT)
#   row 216: validation.ak:569-574 (unsubscribe penalty index out of range: both REJECT)
#   row 217: validation.ak:569-574 (unsubscribe penalty index negative: both REJECT)
#   row 218: validation.ak:511-514 (unsubscribe subscriber input lacks the user token: both REJECT)
#   row 219: validation.ak:513-514 (unsubscribe subscriber token under the service policy: both REJECT)
#   row 220: validation.ak:511-514 (unsubscribe subscriber holds the reference prefixed name: both REJECT)
#   row 221: validation.ak:524-525 (unsubscribe payment input lacks the payment token: both REJECT)
#   row 222: validation.ak:520 (unsubscribe own reference names another input: both REJECT)
#   row 223: validation.ak:535-540 (unsubscribe service token absent: both REJECT)
#   row 224: validation.ak:527-534 (unsubscribe service index out of range: both REJECT)
#   row 225: validation.ak:507-510 (unsubscribe subscriber index out of range: both REJECT)
#   row 226: validation.ak:516-519 (unsubscribe payment index out of range: both REJECT)
#   row 227: validation.ak:521-522 (unsubscribe payment input at a key address: both REJECT)
#   row 228: validation.ak:602 (unsubscribe spent datum is Penalty: both REJECT)
#   row 229: validation.ak:29-32; validation.ak:551 (unsubscribe validity lower bound infinite: both REJECT)
#   row 230: payment-multi-validator.ak:48-144 (unsubscribe redeemer with three fields: both REJECT)
#   row 231: validation.ak:541 (unsubscribe service datum with eight fields: both REJECT)
#   row 232: payment-multi-validator.ak:54 (unsubscribe spending datum absent: both REJECT)
#   row 233: validation.ak:607-686; payment-multi-validator.ak:48-144 (subscriber withdraw with a Payment datum: both ACCEPT)
#   row 234: validation.ak:619-638; payment-multi-validator.ak:48-144 (subscriber withdraw with a Penalty datum: both ACCEPT)
#   row 235: validation.ak:675-676 (subscriber withdraw with other own tokens minted: both ACCEPT)
#   row 236: validation.ak:640-641; validation.ak:647-650; validation.ak:658-665 (subscriber withdraw entries at index one behind foreign entries: both ACCEPT)
#   row 237: validation.ak:607-686 (subscriber withdraw with an ada fee service: both ACCEPT)
#   row 238: validation.ak:672-673 (subscriber withdraw with an active service: both REJECT)
#   row 239: validation.ak:675-676 (subscriber withdraw without a burn: both REJECT)
#   row 240: validation.ak:675-676 (subscriber withdraw minting a payment token: both REJECT)
#   row 241: validation.ak:675-676 (subscriber withdraw burning two payment tokens: both REJECT)
#   row 242: validation.ak:642-645 (subscriber withdraw subscriber input lacks the user token: both REJECT)
#   row 243: validation.ak:644-645 (subscriber withdraw subscriber token under the service policy: both REJECT)
#   row 244: validation.ak:655-656 (subscriber withdraw payment input lacks the payment token: both REJECT)
#   row 245: validation.ak:651 (subscriber withdraw own reference names another input: both REJECT)
#   row 246: validation.ak:666-671 (subscriber withdraw service token absent: both REJECT)
#   row 247: validation.ak:666-671 (subscriber withdraw service token for another name: both REJECT)
#   row 248: validation.ak:652-653 (subscriber withdraw payment input at a key address: both REJECT)
#   row 249: validation.ak:658-665 (subscriber withdraw service index out of range: both REJECT)
#   row 250: validation.ak:640-641 (subscriber withdraw subscriber index out of range: both REJECT)
#   row 251: validation.ak:647-650 (subscriber withdraw payment index out of range: both REJECT)
#   row 252: validation.ak:658-665 (subscriber withdraw service datum not inline: both REJECT)
#   row 253: validation.ak:672 (subscriber withdraw service datum with eight fields: both REJECT)
#   row 254: payment-multi-validator.ak:54 (subscriber withdraw spending datum absent: both REJECT)
#   row 255: validation.ak:630-645 (subscriber withdraw Penalty datum naming another subscriber: both REJECT)
#   row 256: payment-multi-validator.ak:146-148 (spend redeemer in a voting context: both REJECT)
#   row 257: payment-multi-validator.ak:146-148 (spend redeemer in a proposing context: both REJECT)
#   row 258: payment-multi-validator.ak:146-148 (spend redeemer in a certifying context: both REJECT)
#   row 259: payment-multi-validator.ak:48-144 (terminate redeemer in a spending context: both REJECT)
"""Battery CU-062-payment-subscription (CardaLog Wave 3d-3 open-world rewrite, FAITHFUL).

Oracle: the pinned original validators/payment-multi-validator.ak @ b3bbba98
and the library modules it calls (payment-multi-validator/validation.ak and
utils.ak, common/types.ak, common/utils.ak, common/cip68.ak). The validator is
a mint handler (InitSubscripton, TerminateSubscription) plus a spend handler
(Extend, MerchantWithdraw, Unsubscribe, SubscriberWithdraw) with
`else(_) { fail }`; the artifact has the matching two entry clauses.
Every row carries the ORIGINAL's verdict (derived from the cited source lines)
and the ARTIFACT's documented verdict; here they always agree, and the harness
asserts the artifact behaves as documented at default and -O1.
Token-fee rows use the fee asset FP/USD (service datum fee 20, penalty asset
PP/PEN fee 5), ada-fee rows a 2_000_000 lovelace fee; the interval length is
100_000 and every service has three intervals. Spent UTxOs and reference
inputs carry the CIP-68 token names (reference 000643b0..., user 000de140...).
"""
import hashlib, os, sys
import json as _json
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-062-payment-subscription"
TAG = "cu062"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

# Keys, policies and ids. The validator parameters are the sidecar's
# service_policy_id (SP) and account_policy_id (AP); OWNP is the script's own
# hash, which is also its payment-token policy.
OWNP = bytes([0x55]) * 28
OWNP2 = bytes([0x56]) * 28
STAKE = bytes([0x66]) * 28
SP = bytes([0x71]) * 28
AP = bytes([0x72]) * 28
FP = bytes([0x73]) * 28          # fee policy of the token-fee service
PP = bytes([0x74]) * 28          # penalty policy of the token-fee service
XP = bytes([0x77]) * 28          # a foreign policy
MERCH = bytes([0x11]) * 28
SUBR = bytes([0x22]) * 28
PAYTN = b"subscription"
PFX_REF = bytes.fromhex("000643b0")
PFX_USER = bytes.fromhex("000de140")
SVC_REF = PFX_REF + b"svc"
SVC_USER = PFX_USER + b"svc"
SUB_REF = PFX_REF + b"sub"
SUB_USER = PFX_USER + b"sub"
SVC2_REF = PFX_REF + b"other"
SUB2_REF = PFX_REF + b"zzz"
USD = b"USD"
PEN = b"PEN"
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
TXID3 = bytes.fromhex("cc" * 32)
IL = 100_000
S = 1_000_000
E = S + 3 * IL
FEE = {"tok": 20, "ada": 2_000_000}
NO_DATUM = C.Constr(0, ())
HASH_DATUM = C.Constr(1, (C.b(bytes(32)),))


def inline(d):
    return C.Constr(2, (d,))


def key_addr(pkh, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), st))


def script_addr(h=OWNP, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def value(lovelace, assets=()):
    # Canonical TxOut value encoding: sorted keys, no zero quantities,
    # no empty policy maps. Ada is the (b"", b"") entry.
    pols = {}
    if lovelace:
        pols[b""] = [(b"", lovelace)]
    for pol, name, q in assets:
        if q:
            pols.setdefault(pol, []).append((name, q))
    return C.Map(tuple(
        (C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for n, q in sorted(pols[pol]))))
        for pol in sorted(pols)))


def txout(addr, val, datum=NO_DATUM):
    return C.Constr(0, (addr, val, datum, C.nothing()))


def txin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def iv(lo, hi, hi_closed=False):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(C.finite(hi), hi_closed)))


def iv_from(lo):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), True), C.bound(C.pos_inf(), True)))


def iv_to(hi):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(0, ()), True), C.bound(C.finite(hi), False)))


# ---- datums (types.ak:32-90, 94-104) --------------------------------------

def inst(at, amt):
    return C.Constr(0, (C.i(at), C.i(amt)))


def sched(start, il, n, fee):
    return [inst(start + k * il, fee) for k in range(1, n + 1)]


def PD(svc=SVC_REF, sub=SUB_REF, start=S, end=None, orig=None, insts=None, n=3, fee=20, il=IL):
    end = start + n * il if end is None else end
    orig = end if orig is None else orig
    insts = sched(start, il, n, fee) if insts is None else insts
    return C.Constr(0, (C.b(svc), C.b(sub), C.i(start), C.i(end), C.i(orig), C.List(tuple(insts))))


def PAY(pd):
    return C.Constr(0, (pd,))


def PENALTY(svc=SVC_REF, sub=SUB_REF):
    return C.Constr(1, (C.Constr(0, (C.b(svc), C.b(sub))),))


def SD(kind="tok", active=True, il=IL, n=3, pen_fee=None, fee=None):
    if kind == "tok":
        fp, fa, f, pp, pa, pf = FP, USD, FEE["tok"], PP, PEN, 5
    else:
        fp, fa, f, pp, pa, pf = b"", b"", FEE["ada"], b"", b"", 1_000_000
    f = f if fee is None else fee
    pf = pf if pen_fee is None else pen_fee
    return C.Constr(0, (C.b(fp), C.b(fa), C.i(f), C.b(pp), C.b(pa), C.i(pf), C.i(il), C.i(n), C.boolean(active)))


# ---- redeemers (types.ak:56-90) --------------------------------------------

def INITR(svc=0, sub=0, out=0):
    return C.Constr(0, (C.i(svc), C.i(sub), C.i(out)))


TERMR = C.Constr(1, ())


def EXTR(svc=0, pin=0, pout=0, add=2):
    return C.Constr(0, (C.i(svc), C.i(pin), C.i(pout), C.i(add)))


def MWR(svc=0, mer=1, pin=0, pout=0, n=1):
    return C.Constr(1, (C.i(svc), C.i(mer), C.i(pin), C.i(pout), C.i(n)))


def UNSR(svc=0, sub=1, pin=0, pen=0):
    return C.Constr(2, (C.i(svc), C.i(sub), C.i(pin), C.i(pen)))


def SWR(svc=0, sub=1, pin=0):
    return C.Constr(3, (C.i(svc), C.i(sub), C.i(pin)))


# ---- values and UTxOs ---------------------------------------------------------

def pval(kind, fee_amt, own=1, extra=(), lovelace=None):
    """A payment UTxO value: ada, the fee asset, the payment token."""
    assets = list(extra)
    if kind == "tok":
        assets = [(FP, USD, fee_amt)] + assets
        ll = 2_000_000 if lovelace is None else lovelace
    else:
        ll = fee_amt if lovelace is None else lovelace
    if own:
        assets.append((OWNP, PAYTN, own))
    return value(ll, assets)


def pay_in(pd, kind="tok", fee_amt=60, own=1, addr=None, datum="auto", val=None, txid=TXID, idx=0):
    if datum == "auto":
        datum = inline(PAY(pd))
    return txin(txid, idx, txout(script_addr() if addr is None else addr,
                                 pval(kind, fee_amt, own) if val is None else val, datum))


def svc_in(sd, tn=SVC_REF, pol=SP, q=1, datum="auto", txid=TXID3, idx=0, addr=None):
    if datum == "auto":
        datum = inline(sd)
    assets = [(pol, tn, q)] if q else []
    return txin(txid, idx, txout(script_addr(OWNP2) if addr is None else addr, value(2_000_000, assets), datum))


def holder_in(pkh, assets, txid=TXID2, idx=0):
    return txin(txid, idx, txout(key_addr(pkh), value(5_000_000, assets)))


def foreign_script_in(txid=TXID2, idx=9):
    return txin(txid, idx, txout(script_addr(OWNP2), value(3_000_000), inline(C.i(0))))


def foreign_out(lovelace=1_000_000):
    return txout(key_addr(MERCH), value(lovelace))


def mint_ctx(red, inputs, refs, outputs, mint, validity, purpose=None):
    info = C.tx_info(inputs=inputs, reference_inputs=refs, outputs=outputs, mint=mint, validity=validity)
    return C.script_context(info, red, purpose if purpose is not None else C.minting_script_info(OWNP))


def spend_ctx(red, inputs, refs, outputs, datum, mint=None, validity=None, purpose=None, ref=(TXID, 0)):
    info = C.tx_info(inputs=inputs, reference_inputs=refs, outputs=outputs, mint=mint,
                     validity=iv(1_000_000, 1_001_000) if validity is None else validity)
    si = purpose if purpose is not None else C.spending_script_info(ref[0], ref[1], datum)
    return C.script_context(info, red, si)


def pick(ov, key, default):
    return ov[key] if key in ov else default


# ---- scenarios ------------------------------------------------------------------

def INIT(kind="tok", **ov):
    """Mint InitSubscripton (validation.ak:96-211). Returns (ctx, datum, redeemer)."""
    f = FEE[kind]
    n = pick(ov, "n", 3)
    pd = pick(ov, "pd", PD(n=n, fee=f))
    sd = pick(ov, "sd", SD(kind, n=n))
    sub_assets = pick(ov, "sub_assets", [(AP, SUB_USER, 1)])
    sub_in = holder_in(SUBR, sub_assets, idx=1)
    svc = pick(ov, "svc_in", svc_in(sd))
    paid = pick(ov, "paid", n * f)
    own = pick(ov, "own", 1)
    extra = pick(ov, "extra", ())
    pay_val = pick(ov, "pay_val", pval(kind, paid, own=own, extra=extra))
    pay_out = txout(pick(ov, "addr", script_addr()), pay_val, pick(ov, "pdatum", inline(PAY(pd))))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [sub_in])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    outputs = pick(ov, "outputs", pick(ov, "pre_out", []) + [pay_out])
    mint = pick(ov, "mint", C.mint_value(OWNP, PAYTN, 1))
    validity = pick(ov, "validity", iv(S - 100_000, S))
    red = pick(ov, "red", INITR(pick(ov, "svc_idx", 0), pick(ov, "sub_idx", 0), pick(ov, "out_idx", 0)))
    return mint_ctx(red, inputs, refs, outputs, mint, validity, ov.get("purpose")), None, red


def TERM(**ov):
    """Mint TerminateSubscription (validation.ak:214-220)."""
    red = pick(ov, "red", TERMR)
    mint = pick(ov, "mint", C.mint_value(OWNP, PAYTN, -1))
    return mint_ctx(red, [foreign_script_in()], [], [foreign_out()], mint, iv(S, S + 1000), ov.get("purpose")), None, red


def EXT(kind="tok", **ov):
    """Spend Extend (validation.ak:223-312): three installments extended by two."""
    f = FEE[kind]
    add = pick(ov, "add", 2)
    old_pd = pick(ov, "old_pd", PD(fee=f))
    new_end = pick(ov, "new_end", E + 2 * IL)
    new_insts = pick(ov, "new_insts", sched(S, IL, 3, f) + [inst(E + IL, f), inst(E + 2 * IL, f)])
    new_pd = pick(ov, "new_pd", PD(start=S, end=new_end, orig=E, insts=new_insts))
    sd = pick(ov, "sd", SD(kind))
    old_amt = pick(ov, "old_amt", 3 * f)
    new_amt = pick(ov, "new_amt", 5 * f)
    own_in = pick(ov, "own_in", 1)
    pin = pay_in(old_pd, kind, old_amt, own=own_in, addr=ov.get("in_addr"), datum=pick(ov, "in_datum", "auto"))
    svc = pick(ov, "svc_in", svc_in(sd, tn=pick(ov, "svc_tn", SVC_REF)))
    out_val = pick(ov, "out_val", pval(kind, new_amt, own=pick(ov, "own_out", 1), extra=pick(ov, "extra", ())))
    out = txout(pick(ov, "addr", script_addr()), out_val, pick(ov, "pdatum", inline(PAY(new_pd))))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [pin])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    outputs = pick(ov, "outputs", pick(ov, "pre_out", []) + [out])
    red = pick(ov, "red", EXTR(pick(ov, "svc_idx", 0), pick(ov, "pin", 0), pick(ov, "pout", 0), add))
    datum = pick(ov, "datum", PAY(old_pd))
    return spend_ctx(red, inputs, refs, outputs, datum, ov.get("mint"), ov.get("validity"), ov.get("purpose"),
                     pick(ov, "ref", (TXID, 0))), datum, red


def MW(kind="tok", **ov):
    """Spend MerchantWithdraw (validation.ak:315-480), Payment datum: one installment withdrawn."""
    f = FEE[kind]
    n = pick(ov, "n", 1)
    old_pd = pick(ov, "old_pd", PD(fee=f))
    new_insts = pick(ov, "new_insts", old_pd.fields[5].items[n:] if n > 0 else old_pd.fields[5].items)
    new_pd = pick(ov, "new_pd", PD(start=S, end=E, orig=E, insts=list(new_insts)))
    sd = pick(ov, "sd", SD(kind))
    old_amt = pick(ov, "old_amt", 3 * f)
    new_amt = pick(ov, "new_amt", old_amt - n * f)
    pin = pay_in(old_pd, kind, old_amt, own=pick(ov, "own_in", 1), addr=ov.get("in_addr"))
    mer = holder_in(MERCH, pick(ov, "mer_assets", [(SP, SVC_USER, 1)]), idx=1)
    svc = pick(ov, "svc_in", svc_in(sd, tn=pick(ov, "svc_tn", SVC_REF)))
    out_val = pick(ov, "out_val", pval(kind, new_amt, own=pick(ov, "own_out", 1), extra=pick(ov, "extra", ())))
    out = txout(pick(ov, "addr", script_addr()), out_val, pick(ov, "pdatum", inline(PAY(new_pd))))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [pin, mer])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    outputs = pick(ov, "outputs", pick(ov, "pre_out", []) + [out])
    red = pick(ov, "red", MWR(pick(ov, "svc_idx", 0), pick(ov, "mer", 1), pick(ov, "pin", 0), pick(ov, "pout", 0), n))
    datum = pick(ov, "datum", PAY(old_pd))
    low = pick(ov, "low", 1_150_000)
    validity = pick(ov, "validity", iv(low, low + 10_000))
    return spend_ctx(red, inputs, refs, outputs, datum, ov.get("mint"), validity, ov.get("purpose"),
                     pick(ov, "ref", (TXID, 0))), datum, red


def MWP(kind="tok", **ov):
    """Spend MerchantWithdraw with a Penalty datum: the payment token is burnt."""
    datum = pick(ov, "datum", PENALTY())
    sd = pick(ov, "sd", SD(kind))
    pin = pay_in(None, kind, 60, own=pick(ov, "own_in", 1), datum=inline(datum), addr=ov.get("in_addr"))
    mer = holder_in(MERCH, pick(ov, "mer_assets", [(SP, SVC_USER, 1)]), idx=1)
    svc = pick(ov, "svc_in", svc_in(sd))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [pin, mer])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    red = pick(ov, "red", MWR(pick(ov, "svc_idx", 0), 1, pick(ov, "pin", 0), 0, 1))
    mint = pick(ov, "mint", C.mint_value(OWNP, PAYTN, -1))
    return spend_ctx(red, inputs, refs, pick(ov, "outputs", []), datum, mint, ov.get("validity", iv(1_150_000, 1_160_000)),
                     ov.get("purpose"), pick(ov, "ref", (TXID, 0))), datum, red


def UNS(kind="tok", **ov):
    """Spend Unsubscribe (validation.ak:483-604). Default: the penalty exit before the original end."""
    f = FEE[kind]
    pd = pick(ov, "pd", PD(fee=f))
    sd = pick(ov, "sd", SD(kind))
    pen_asset = (PP, PEN, pick(ov, "pen_amt", 5)) if kind == "tok" else None
    out_ll = pick(ov, "out_ll", 2_000_000 if kind == "tok" else 1_000_000)
    pen_val = pick(ov, "pen_val", value(out_ll, [pen_asset] if (kind == "tok" and pick(ov, "pen_amt", 5)) else []))
    pen_out = txout(pick(ov, "addr", script_addr()), pen_val, pick(ov, "pdatum", inline(PENALTY(*ov.get("pen_names", (SVC_REF, SUB_REF))))))
    pin = pay_in(pd, kind, 60, own=pick(ov, "own_in", 1), addr=ov.get("in_addr"))
    sub = holder_in(SUBR, pick(ov, "sub_assets", [(AP, SUB_USER, 1)]), idx=1)
    svc = pick(ov, "svc_in", svc_in(sd, tn=pick(ov, "svc_tn", SVC_REF)))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [pin, sub])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    outputs = pick(ov, "outputs", pick(ov, "pre_out", []) + [pen_out])
    red = pick(ov, "red", UNSR(pick(ov, "svc_idx", 0), pick(ov, "sub", 1), pick(ov, "pin", 0), pick(ov, "pen", 0)))
    datum = pick(ov, "datum", PAY(pd))
    low = pick(ov, "low", 1_100_000)
    validity = pick(ov, "validity", iv(low, low + 10_000))
    return spend_ctx(red, inputs, refs, outputs, datum, ov.get("mint"), validity, ov.get("purpose"),
                     pick(ov, "ref", (TXID, 0))), datum, red


def SW(kind="tok", **ov):
    """Spend SubscriberWithdraw (validation.ak:607-686): service inactive, payment token burnt."""
    pd = pick(ov, "pd", PD(fee=FEE[kind]))
    sd = pick(ov, "sd", SD(kind, active=False))
    datum = pick(ov, "datum", PAY(pd))
    pin = pay_in(pd, kind, 60, own=pick(ov, "own_in", 1), addr=ov.get("in_addr"), datum=inline(PAY(pd) if datum is None else datum))
    sub = holder_in(SUBR, pick(ov, "sub_assets", [(AP, SUB_USER, 1)]), idx=1)
    svc = pick(ov, "svc_in", svc_in(sd, tn=pick(ov, "svc_tn", SVC_REF)))
    inputs = pick(ov, "inputs", pick(ov, "pre_in", []) + [pin, sub])
    refs = pick(ov, "refs", pick(ov, "pre_ref", []) + [svc])
    red = pick(ov, "red", SWR(pick(ov, "svc_idx", 0), pick(ov, "sub", 1), pick(ov, "pin", 0)))
    mint = pick(ov, "mint", C.mint_value(OWNP, PAYTN, -1))
    return spend_ctx(red, inputs, refs, pick(ov, "outputs", []), datum, mint, ov.get("validity"),
                     ov.get("purpose"), pick(ov, "ref", (TXID, 0))), datum, red


def mint_of(*entries):
    """A mint Value of (policy, name, qty) entries."""
    pols = {}
    for pol, name, q in entries:
        pols.setdefault(pol, []).append((C.b(name), C.i(q)))
    return C.Map(tuple((C.b(p), C.Map(tuple(t))) for p, t in pols.items()))


def value_raw(entries):
    """A TxOut Value from (policy, [(name, qty), ...]) entries, canonicalized
    (sorted keys, zero quantities and empty policy maps dropped) but with
    entry presence otherwise verbatim (e.g. a missing ada entry stays missing)."""
    pols = {}
    for p, toks in entries:
        kept = [(n, q) for n, q in toks if q]
        if kept:
            pols.setdefault(p, []).extend(kept)
    return C.Map(tuple(
        (C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in sorted(pols[p]))))
        for p in sorted(pols)))


cases = [
    ('init subscription with a token fee and three installments', *INIT(), 'accept', 'accept'),  # validation.ak:96-211; payment-multi-validator.ak:14-46
    ('init subscription with an ada fee', *INIT("ada"), 'accept', 'accept'),  # validation.ak:96-211; payment-multi-validator.ak:14-46
    ('init validity upper bound closed, closure unread', *INIT(validity=iv(S - 100_000, S, True)), 'accept', 'accept'),  # validation.ak:24-27; validation.ak:150
    ('init start after the validity upper bound', *INIT(validity=iv(S - 200_000, S - 1)), 'accept', 'accept'),  # utils.ak:17
    ('init start before the validity upper bound', *INIT(validity=iv(S, S + 1)), 'reject', 'reject'),  # utils.ak:17
    ('init validity upper bound infinite', *INIT(validity=iv_from(S - 100_000)), 'reject', 'reject'),  # validation.ak:24-27; validation.ak:150
    ('init subscription length differs from the service interval product', *INIT(pd=PD(n=4, fee=20)), 'reject', 'reject'),  # utils.ak:18-19
    ('init original end differs from the end', *INIT(pd=PD(orig=E + 1)), 'reject', 'reject'),  # utils.ak:20
    ('init middle installment amount wrong', *INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL, 21), inst(S + 3 * IL, 20)])), 'reject', 'reject'),  # utils.ak:21-35
    ('init middle installment time wrong', *INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL + 1, 20), inst(S + 3 * IL, 20)])), 'reject', 'reject'),  # utils.ak:21-35
    ('init last installment before the end', *INIT(pd=PD(insts=[inst(S + IL, 20), inst(S + 2 * IL, 20), inst(S + 3 * IL - 1, 20)])), 'reject', 'reject'),  # utils.ak:21-35
    ('init one installment missing', *INIT(pd=PD(insts=sched(S, IL, 2, 20))), 'reject', 'reject'),  # utils.ak:21-35
    ('init one installment extra', *INIT(pd=PD(insts=[inst(S, 20)] + sched(S, IL, 3, 20))), 'reject', 'reject'),  # utils.ak:21-35
    ('init no installments', *INIT(pd=PD(insts=[])), 'reject', 'reject'),  # utils.ak:21-35
    ('init installments out of order', *INIT(pd=PD(insts=[inst(S + 2 * IL, 20), inst(S + IL, 20), inst(S + 3 * IL, 20)])), 'reject', 'reject'),  # utils.ak:21-35
    ('init inactive service', *INIT(sd=SD("tok", active=False)), 'reject', 'reject'),  # validation.ak:158-165; validation.ak:203-210
    ('init subscriber input holds no user token', *INIT(sub_assets=[]), 'reject', 'reject'),  # validation.ak:130-139
    ('init subscriber holds the reference prefixed name', *INIT(sub_assets=[(AP, SUB_REF, 1)]), 'reject', 'reject'),  # validation.ak:130-139
    ('init subscriber token under the service policy', *INIT(sub_assets=[(SP, SUB_USER, 1)]), 'reject', 'reject'),  # validation.ak:134-139
    ('init subscriber holds two user tokens', *INIT(sub_assets=[(AP, SUB_USER, 2)]), 'reject', 'reject'),  # validation.ak:134-139
    ('init service token absent', *INIT(svc_in=svc_in(SD(), q=0)), 'reject', 'reject'),  # validation.ak:141-146
    ('init service token under the account policy', *INIT(svc_in=svc_in(SD(), pol=AP)), 'reject', 'reject'),  # validation.ak:141-146
    ('init service token quantity two', *INIT(svc_in=svc_in(SD(), q=2)), 'reject', 'reject'),  # validation.ak:141-146
    ('init service token name differs from the datum', *INIT(svc_in=svc_in(SD(), tn=SVC2_REF)), 'reject', 'reject'),  # validation.ak:141-146
    ('init payment output at a key address', *INIT(addr=key_addr(SUBR)), 'reject', 'reject'),  # validation.ak:148-149
    ('init payment output at another script', *INIT(addr=script_addr(OWNP2)), 'reject', 'reject'),  # validation.ak:148-149
    ('init payment output with a stake credential', *INIT(addr=script_addr(stake=STAKE)), 'accept', 'accept'),  # validation.ak:148-149
    ('init payment output with a datum hash', *INIT(pdatum=HASH_DATUM), 'reject', 'reject'),  # validation.ak:112-117
    ('init payment output without a datum', *INIT(pdatum=NO_DATUM), 'reject', 'reject'),  # validation.ak:112-117
    ('init payment output datum is Penalty', *INIT(pdatum=inline(PENALTY())), 'reject', 'reject'),  # validation.ak:118
    ('init payment output datum is an integer', *INIT(pdatum=inline(C.i(7))), 'reject', 'reject'),  # validation.ak:118
    ('init output value with a foreign policy', *INIT(extra=((XP, b'x', 1),)), 'reject', 'reject'),  # validation.ak:167-189
    ('init token fee one short', *INIT(paid=59), 'reject', 'reject'),  # validation.ak:173-176
    ('init token fee one over', *INIT(paid=61), 'reject', 'reject'),  # validation.ak:173-176
    ('init ada fee one lovelace short', *INIT("ada", paid=5_999_999), 'reject', 'reject'),  # validation.ak:173-176
    ('init ada fee one lovelace over', *INIT("ada", paid=6_000_001), 'reject', 'reject'),  # validation.ak:173-176
    ('init output lacks the payment token', *INIT(own=0), 'reject', 'reject'),  # validation.ak:177-179; validation.ak:191-197
    ('init output holds two payment tokens', *INIT(own=2), 'reject', 'reject'),  # validation.ak:177-179
    ('init output payment token under another name', *INIT(pay_val=value(2_000_000, [(FP, USD, 60), (OWNP, b'other', 1)])), 'reject', 'reject'),  # validation.ak:177-179
    ('init fee entry holds two token names', *INIT(pay_val=value(2_000_000, [(FP, USD, 60), (FP, b'EUR', 1), (OWNP, PAYTN, 1)])), 'reject', 'reject'),  # validation.ak:173-176
    ('init ada entry carries an extra token name', *INIT(pay_val=value_raw([(b'', [(b'', 2_000_000), (b'x', 1)]), (FP, [(USD, 60)]), (OWNP, [(PAYTN, 1)])])), 'accept', 'accept'),  # validation.ak:180-181
    ('init output value without an ada entry', *INIT(pay_val=value_raw([(FP, [(USD, 60)]), (OWNP, [(PAYTN, 1)])])), 'reject', 'reject'),  # validation.ak:191-197
    ('init mint quantity two', *INIT(mint=C.mint_value(OWNP, PAYTN, 2)), 'reject', 'reject'),  # validation.ak:199-200
    ('init mint another token name', *INIT(mint=mint_of((OWNP, b'other', 1))), 'reject', 'reject'),  # validation.ak:199-200
    ('init two token names minted under the policy', *INIT(mint=mint_of((OWNP, PAYTN, 1), (OWNP, b'other', 1))), 'reject', 'reject'),  # validation.ak:199
    ('init nothing minted', *INIT(mint=C.Map(())), 'reject', 'reject'),  # validation.ak:199
    ('init token minted under a foreign policy only', *INIT(mint=mint_of((XP, PAYTN, 1))), 'reject', 'reject'),  # validation.ak:199
    ('init foreign policy minted alongside', *INIT(mint=mint_of((OWNP, PAYTN, 1), (XP, b'x', 5))), 'accept', 'accept'),  # validation.ak:199-200
    ('init entries at index one behind foreign entries', *INIT(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], sub_idx=1, svc_idx=1, out_idx=1), 'accept', 'accept'),  # validation.ak:109; validation.ak:112-117; validation.ak:120-127
    ('init subscriber index points at a foreign input', *INIT(pre_in=[foreign_script_in()], sub_idx=0), 'reject', 'reject'),  # validation.ak:109-110
    ('init service index out of range', *INIT(svc_idx=5), 'reject', 'reject'),  # validation.ak:120-127
    ('init service index negative', *INIT(svc_idx=-1), 'reject', 'reject'),  # validation.ak:120-127
    ('init subscriber index out of range', *INIT(sub_idx=5), 'reject', 'reject'),  # validation.ak:109
    ('init payment output index out of range', *INIT(out_idx=5), 'reject', 'reject'),  # validation.ak:112-117
    ('init service datum not inline', *INIT(svc_in=svc_in(SD(), datum=NO_DATUM)), 'reject', 'reject'),  # validation.ak:120-127
    ('init service datum with eight fields', *INIT(svc_in=svc_in(C.Constr(0, SD().fields[:8]))), 'reject', 'reject'),  # validation.ak:128
    ('init payment datum with five fields', *INIT(pdatum=inline(PAY(C.Constr(0, PD().fields[:5])))), 'reject', 'reject'),  # validation.ak:118
    ('init payment datum installment is an integer', *INIT(pd=PD(insts=[inst(S + IL, 20), C.i(5), inst(S + 3 * IL, 20)])), 'reject', 'reject'),  # utils.ak:21-35
    ('init with the terminate redeemer and a positive mint', *INIT(red=TERMR), 'reject', 'reject'),  # validation.ak:214-220; payment-multi-validator.ak:14-46
    ('init with an integer redeemer', *INIT(red=C.i(0)), 'reject', 'reject'),  # payment-multi-validator.ak:14-46
    ('init redeemer with two fields', *INIT(red=C.Constr(0, (C.i(0), C.i(0)))), 'reject', 'reject'),  # payment-multi-validator.ak:14-46
    ('init redeemer with tag two', *INIT(red=C.Constr(2, ())), 'reject', 'reject'),  # payment-multi-validator.ak:14-46
    ('init in a rewarding context', *INIT(purpose=C.rewarding_script_info()), 'reject', 'reject'),  # payment-multi-validator.ak:146-148
    ('init in a certifying context', *INIT(purpose=C.certifying_script_info()), 'reject', 'reject'),  # payment-multi-validator.ak:146-148
    ('init subscriber reference name shorter than the prefix', *INIT(pd=PD(sub=b'ab'), sub_assets=[(AP, PFX_USER, 1)]), 'accept', 'accept'),  # validation.ak:130-139; common/utils.ak:4-18
    ('init one interval service', *INIT(n=1), 'accept', 'accept'),  # validation.ak:96-211; utils.ak:17-35
    ('terminate burns one payment token', *TERM(), 'accept', 'accept'),  # validation.ak:214-220; payment-multi-validator.ak:14-46
    ('terminate mints one payment token', *TERM(mint=C.mint_value(OWNP, PAYTN, 1)), 'reject', 'reject'),  # validation.ak:218
    ('terminate burns two payment tokens', *TERM(mint=C.mint_value(OWNP, PAYTN, -2)), 'reject', 'reject'),  # validation.ak:218
    ('terminate burns another token name', *TERM(mint=mint_of((OWNP, b'other', -1))), 'reject', 'reject'),  # validation.ak:218-219
    ('terminate burns two token names', *TERM(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', -1))), 'reject', 'reject'),  # validation.ak:218
    ('terminate nothing minted', *TERM(mint=C.Map(())), 'reject', 'reject'),  # validation.ak:218
    ('terminate burn under a foreign policy only', *TERM(mint=mint_of((XP, PAYTN, -1))), 'reject', 'reject'),  # validation.ak:218
    ('terminate foreign mint alongside the burn', *TERM(mint=mint_of((OWNP, PAYTN, -1), (XP, b'x', 3))), 'accept', 'accept'),  # validation.ak:218-219
    ('terminate with an integer redeemer', *TERM(red=C.i(1)), 'reject', 'reject'),  # payment-multi-validator.ak:14-46
    ('extend by two intervals with a token fee', *EXT(), 'accept', 'accept'),  # validation.ak:223-312; payment-multi-validator.ak:48-144
    ('extend by two intervals with an ada fee', *EXT("ada"), 'accept', 'accept'),  # validation.ak:223-312; payment-multi-validator.ak:48-144
    ('extend paying more than required', *EXT(new_amt=140), 'accept', 'accept'),  # utils.ak:76-77
    ('extend output with a stake credential', *EXT(addr=script_addr(stake=STAKE)), 'accept', 'accept'),  # validation.ak:270-271
    ('extend rewriting the old installments in the new datum', *EXT(new_insts=[inst(1, 1)] + sched(S, IL, 3, 20)[1:] + [inst(E + IL, 20), inst(E + 2 * IL, 20)]), 'accept', 'accept'),  # utils.ak:66-74; utils.ak:79-80
    ('extend input without the payment token', *EXT(own_in=0), 'accept', 'accept'),  # validation.ak:237-241
    ('extend by one interval', *EXT(add=1, new_end=E + IL, new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20)], new_amt=80), 'accept', 'accept'),  # utils.ak:64-65; utils.ak:81-95
    ('extend entries at index one behind foreign entries', *EXT(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, pin=1, pout=1), 'accept', 'accept'),  # validation.ak:237-240; validation.ak:245-252; validation.ak:261-266
    ('extend gain one short', *EXT(new_amt=99), 'reject', 'reject'),  # utils.ak:76-77
    ('extend gain zero', *EXT(new_amt=60), 'reject', 'reject'),  # utils.ak:51
    ('extend value decreases', *EXT(new_amt=50), 'reject', 'reject'),  # utils.ak:51
    ('extend zero intervals', *EXT(add=0, new_end=E, new_insts=sched(S, IL, 3, 20), new_amt=100), 'reject', 'reject'),  # utils.ak:51
    ('extend negative intervals', *EXT(add=-1, new_end=E - IL, new_insts=sched(S, IL, 2, 20), new_amt=100), 'reject', 'reject'),  # utils.ak:51
    ('extend new end off by one', *EXT(new_end=E + 2 * IL + 1), 'reject', 'reject'),  # utils.ak:64-74
    ('extend new datum start changed', *EXT(new_pd=PD(start=S + 1, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)])), 'reject', 'reject'),  # utils.ak:66-74
    ('extend new datum original end changed', *EXT(new_pd=PD(start=S, end=E + 2 * IL, orig=E + 1, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)])), 'reject', 'reject'),  # utils.ak:66-74
    ('extend new datum service token name changed', *EXT(new_pd=PD(svc=SVC2_REF, start=S, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)])), 'reject', 'reject'),  # utils.ak:66-74
    ('extend new datum subscriber token name changed', *EXT(new_pd=PD(sub=SUB2_REF, start=S, end=E + 2 * IL, orig=E, insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 20)])), 'reject', 'reject'),  # utils.ak:66-74
    ('extend new installment amount wrong', *EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL, 21)]), 'reject', 'reject'),  # utils.ak:81-95
    ('extend new installment time wrong', *EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + IL, 20), inst(E + 2 * IL + 1, 20)]), 'reject', 'reject'),  # utils.ak:81-95
    ('extend one new installment missing', *EXT(new_insts=sched(S, IL, 3, 20) + [inst(E + 2 * IL, 20)]), 'reject', 'reject'),  # utils.ak:79-95
    ('extend one new installment extra', *EXT(new_insts=sched(S, IL, 3, 20) + [inst(E, 20), inst(E + IL, 20), inst(E + 2 * IL, 20)]), 'reject', 'reject'),  # utils.ak:79-95
    ('extend new list shorter than the old list', *EXT(new_insts=sched(S, IL, 2, 20)), 'reject', 'reject'),  # utils.ak:79-95
    ('extend inactive service', *EXT(sd=SD("tok", active=False)), 'reject', 'reject'),  # validation.ak:273-278; validation.ak:302-307
    ('extend service token absent', *EXT(svc_in=svc_in(SD(), q=0)), 'reject', 'reject'),  # validation.ak:253-258
    ('extend service token for another name', *EXT(svc_tn=SVC2_REF), 'reject', 'reject'),  # validation.ak:253-258
    ('extend service index out of range', *EXT(svc_idx=4), 'reject', 'reject'),  # validation.ak:245-252
    ('extend input index points at a foreign input', *EXT(pre_in=[foreign_script_in()], pin=0), 'reject', 'reject'),  # validation.ak:237-241
    ('extend payment input index out of range', *EXT(pin=7), 'reject', 'reject'),  # validation.ak:237-240
    ('extend output index out of range', *EXT(pout=5), 'reject', 'reject'),  # validation.ak:261-266
    ('extend payment input at a key address', *EXT(in_addr=key_addr(SUBR)), 'reject', 'reject'),  # validation.ak:242-243
    ('extend output at a key address', *EXT(addr=key_addr(SUBR)), 'reject', 'reject'),  # validation.ak:270-271
    ('extend output at another script', *EXT(addr=script_addr(OWNP2)), 'reject', 'reject'),  # validation.ak:270-271
    ('extend output with a datum hash', *EXT(pdatum=HASH_DATUM), 'reject', 'reject'),  # validation.ak:261-266
    ('extend output without a datum', *EXT(pdatum=NO_DATUM), 'reject', 'reject'),  # validation.ak:261-266
    ('extend output datum is Penalty', *EXT(pdatum=inline(PENALTY())), 'reject', 'reject'),  # validation.ak:267-268
    ('extend output datum is an integer', *EXT(pdatum=inline(C.i(7))), 'reject', 'reject'),  # validation.ak:267-268
    ('extend output value with a foreign policy', *EXT(extra=((XP, b'x', 1),)), 'reject', 'reject'),  # validation.ak:50-93; validation.ak:280-286
    ('extend output fee entry holds two token names', *EXT(out_val=value(2_000_000, [(FP, USD, 100), (FP, b'EUR', 1), (OWNP, PAYTN, 1)])), 'reject', 'reject'),  # validation.ak:62-65
    ('extend output lacks the payment token', *EXT(own_out=0), 'reject', 'reject'),  # validation.ak:84-92
    ('extend output holds two payment tokens', *EXT(own_out=2), 'reject', 'reject'),  # validation.ak:66-72
    ('extend ada fee gain one short', *EXT("ada", new_amt=9_999_999), 'reject', 'reject'),  # utils.ak:76-77
    ('extend spent datum is Penalty', *EXT(datum=PENALTY()), 'reject', 'reject'),  # validation.ak:310
    ('extend spending datum absent', *EXT(datum=None), 'reject', 'reject'),  # payment-multi-validator.ak:54
    ('extend spending datum is an integer', *EXT(datum=C.i(0)), 'reject', 'reject'),  # payment-multi-validator.ak:48-144; payment-multi-validator.ak:54
    ('extend with a mint redeemer shape', *EXT(red=INITR()), 'reject', 'reject'),  # payment-multi-validator.ak:48-144
    ('extend with an unknown redeemer tag', *EXT(red=C.Constr(4, (C.i(0), C.i(0), C.i(0), C.i(2)))), 'reject', 'reject'),  # payment-multi-validator.ak:48-144
    ('extend redeemer with three fields', *EXT(red=C.Constr(0, (C.i(0), C.i(0), C.i(0)))), 'reject', 'reject'),  # payment-multi-validator.ak:48-144
    ('extend own reference names another input', *EXT(ref=(TXID, 7)), 'reject', 'reject'),  # validation.ak:241
    ('extend in a rewarding context', *EXT(purpose=C.rewarding_script_info()), 'reject', 'reject'),  # payment-multi-validator.ak:146-148
    ('extend redeemer in a minting context', *EXT(purpose=C.minting_script_info(OWNP)), 'reject', 'reject'),  # payment-multi-validator.ak:14-46
    ('merchant withdraws one installment', *MW(), 'accept', 'accept'),  # validation.ak:315-480; payment-multi-validator.ak:48-144
    ('merchant withdraws two installments', *MW(n=2, low=1_250_000), 'accept', 'accept'),  # validation.ak:425-434
    ('merchant withdraws all installments keeping some value', *MW(n=3, low=1_350_000, new_amt=20), 'accept', 'accept'),  # validation.ak:415-423
    ('merchant withdraw count above the list length', *MW(n=5, low=1_350_000, new_amt=20), 'accept', 'accept'),  # validation.ak:422; validation.ak:425-434
    ('merchant removes less value than allowed', *MW(new_amt=50), 'accept', 'accept'),  # validation.ak:435-436
    ('merchant output value increases', *MW(new_amt=70), 'accept', 'accept'),  # validation.ak:435-436
    ('merchant withdraws with an ada fee', *MW("ada"), 'accept', 'accept'),  # validation.ak:399-411
    ('merchant entries at index one behind foreign entries', *MW(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, mer=2, pin=1, pout=1), 'accept', 'accept'),  # validation.ak:330-336; validation.ak:344-351; validation.ak:387-392
    ('merchant output with a stake credential', *MW(addr=script_addr(stake=STAKE)), 'accept', 'accept'),  # validation.ak:396-397
    ('merchant withdraws zero installments', *MW(n=0), 'reject', 'reject'),  # validation.ak:413
    ('merchant withdraws a negative count', *MW(n=-1), 'reject', 'reject'),  # validation.ak:413
    ('merchant installment claimable exactly at the lower bound', *MW(low=1_100_000), 'reject', 'reject'),  # validation.ak:429-433
    ('merchant second installment still in the future', *MW(n=2, low=1_150_000), 'reject', 'reject'),  # validation.ak:425-434
    ('merchant value decrease exceeds the withdrawn amounts', *MW(new_amt=39), 'reject', 'reject'),  # validation.ak:435-436
    ('merchant new datum keeps every installment', *MW(new_insts=list(PD(fee=20).fields[5].items)), 'reject', 'reject'),  # validation.ak:415-423
    ('merchant new datum drops too many installments', *MW(new_insts=list(PD(fee=20).fields[5].items[2:])), 'reject', 'reject'),  # validation.ak:415-423
    ('merchant new datum drops the last installment', *MW(new_insts=list(PD(fee=20).fields[5].items[:2])), 'reject', 'reject'),  # validation.ak:415-423
    ('merchant new datum start changed', *MW(new_pd=PD(start=S + 1, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:])), 'reject', 'reject'),  # validation.ak:415-423
    ('merchant new datum end changed', *MW(new_pd=PD(start=S, end=E + 1, orig=E, insts=sched(S, IL, 3, 20)[1:])), 'reject', 'reject'),  # validation.ak:415-423
    ('merchant new datum original end changed', *MW(new_pd=PD(start=S, end=E, orig=E + 1, insts=sched(S, IL, 3, 20)[1:])), 'reject', 'reject'),  # validation.ak:415-423
    ('merchant new datum service token name changed', *MW(new_pd=PD(svc=SVC2_REF, start=S, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:])), 'reject', 'reject'),  # validation.ak:415-423
    ('merchant new datum subscriber token name changed', *MW(new_pd=PD(sub=SUB2_REF, start=S, end=E, orig=E, insts=sched(S, IL, 3, 20)[1:])), 'reject', 'reject'),  # validation.ak:415-423
    ('merchant input lacks the owner token', *MW(mer_assets=[]), 'reject', 'reject'),  # validation.ak:378-385
    ('merchant owner token has another name', *MW(mer_assets=[(SP, PFX_USER + b'other', 1)]), 'reject', 'reject'),  # validation.ak:378-385
    ('merchant owner token under the account policy', *MW(mer_assets=[(AP, SVC_USER, 1)]), 'reject', 'reject'),  # validation.ak:380-385
    ('merchant holds the reference prefixed name', *MW(mer_assets=[(SP, SVC_REF, 1)]), 'reject', 'reject'),  # validation.ak:378-385
    ('merchant owner token quantity two', *MW(mer_assets=[(SP, SVC_USER, 2)]), 'reject', 'reject'),  # validation.ak:380-385
    ('merchant payment input lacks the payment token', *MW(own_in=0), 'reject', 'reject'),  # validation.ak:341-342
    ('merchant own reference names another input', *MW(ref=(TXID, 7)), 'reject', 'reject'),  # validation.ak:337
    ('merchant inactive service', *MW(sd=SD("tok", active=False)), 'reject', 'reject'),  # validation.ak:353-358; validation.ak:438-448
    ('merchant service token absent', *MW(svc_in=svc_in(SD(), q=0)), 'reject', 'reject'),  # validation.ak:371-376
    ('merchant payment input at a key address', *MW(in_addr=key_addr(MERCH)), 'reject', 'reject'),  # validation.ak:338-339
    ('merchant output at another script', *MW(addr=script_addr(OWNP2)), 'reject', 'reject'),  # validation.ak:396-397
    ('merchant output at a key address', *MW(addr=key_addr(MERCH)), 'reject', 'reject'),  # validation.ak:396-397
    ('merchant output without a datum', *MW(pdatum=NO_DATUM), 'reject', 'reject'),  # validation.ak:387-392
    ('merchant output with a datum hash', *MW(pdatum=HASH_DATUM), 'reject', 'reject'),  # validation.ak:387-392
    ('merchant output datum is Penalty', *MW(pdatum=inline(PENALTY())), 'reject', 'reject'),  # validation.ak:393-394
    ('merchant output datum is an integer', *MW(pdatum=inline(C.i(7))), 'reject', 'reject'),  # validation.ak:393-394
    ('merchant output value with a foreign policy', *MW(extra=((XP, b'x', 1),)), 'reject', 'reject'),  # validation.ak:405-411; validation.ak:50-93
    ('merchant output lacks the payment token', *MW(own_out=0), 'reject', 'reject'),  # validation.ak:405-411; validation.ak:84-92
    ('merchant validity lower bound infinite', *MW(validity=iv_to(1_160_000)), 'reject', 'reject'),  # validation.ak:29-32; validation.ak:424
    ('merchant service index out of range', *MW(svc_idx=4), 'reject', 'reject'),  # validation.ak:344-351
    ('merchant index out of range', *MW(mer=5), 'reject', 'reject'),  # validation.ak:330-331
    ('merchant index negative', *MW(mer=-1), 'reject', 'reject'),  # validation.ak:330-331
    ('merchant payment index out of range', *MW(pin=6), 'reject', 'reject'),  # validation.ak:333-336
    ('merchant output index out of range', *MW(pout=5), 'reject', 'reject'),  # validation.ak:387-392
    ('merchant service datum not inline', *MW(svc_in=svc_in(SD(), datum=NO_DATUM)), 'reject', 'reject'),  # validation.ak:344-351
    ('merchant service datum with seven fields', *MW(svc_in=svc_in(C.Constr(0, SD().fields[:7]))), 'reject', 'reject'),  # validation.ak:352
    ('merchant spending datum absent', *MW(datum=None), 'reject', 'reject'),  # payment-multi-validator.ak:54
    ('merchant redeemer with four fields', *MW(red=C.Constr(1, (C.i(0), C.i(1), C.i(0), C.i(0)))), 'reject', 'reject'),  # payment-multi-validator.ak:48-144
    ('merchant closes a penalty with the payment token burnt', *MWP(), 'accept', 'accept'),  # validation.ak:451-478; payment-multi-validator.ak:48-144
    ('merchant penalty close without a burn', *MWP(mint=C.Map(())), 'reject', 'reject'),  # validation.ak:467-468
    ('merchant penalty close minting a payment token', *MWP(mint=C.mint_value(OWNP, PAYTN, 1)), 'reject', 'reject'),  # validation.ak:467-468
    ('merchant penalty close burning two payment tokens', *MWP(mint=C.mint_value(OWNP, PAYTN, -2)), 'reject', 'reject'),  # validation.ak:467-468
    ('merchant penalty close without the owner token', *MWP(mer_assets=[]), 'reject', 'reject'),  # validation.ak:459-466
    ('merchant penalty close with an inactive service', *MWP(sd=SD("tok", active=False)), 'reject', 'reject'),  # validation.ak:470-477
    ('merchant penalty close service token absent', *MWP(svc_in=svc_in(SD(), q=0)), 'reject', 'reject'),  # validation.ak:453-458
    ('merchant penalty close payment input lacks the token', *MWP(own_in=0), 'reject', 'reject'),  # validation.ak:341-342
    ('merchant penalty close with other own tokens minted', *MWP(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 4))), 'accept', 'accept'),  # validation.ak:467-468
    ('merchant penalty close own reference names another input', *MWP(ref=(TXID, 7)), 'reject', 'reject'),  # validation.ak:337
    ('merchant penalty close payment input at a key address', *MWP(in_addr=key_addr(MERCH)), 'reject', 'reject'),  # validation.ak:338-339
    ('unsubscribe penalty exit before the original end', *UNS(), 'accept', 'accept'),  # validation.ak:483-604; payment-multi-validator.ak:48-144
    ('unsubscribe penalty above the fee', *UNS(pen_amt=9), 'accept', 'accept'),  # validation.ak:585-590
    ('unsubscribe ada penalty', *UNS("ada"), 'accept', 'accept'),  # validation.ak:585-590
    ('unsubscribe zero penalty fee with the asset absent', *UNS(sd=SD("tok", pen_fee=0), pen_amt=0), 'accept', 'accept'),  # validation.ak:585-590
    ('unsubscribe penalty output with a stake credential', *UNS(addr=script_addr(stake=STAKE)), 'accept', 'accept'),  # validation.ak:578-579
    ('unsubscribe penalty output with extra assets', *UNS(pen_val=value(2_000_000, [(PP, PEN, 5), (XP, b'x', 1)])), 'accept', 'accept'),  # validation.ak:585-590
    ('unsubscribe entries at index one behind foreign entries', *UNS(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(), q=0, idx=5)], pre_out=[foreign_out()], svc_idx=1, sub=2, pin=1, pen=1), 'accept', 'accept'),  # validation.ak:507-510; validation.ak:516-519; validation.ak:527-534; validation.ak:569-574
    ('unsubscribe free exit at the original end', *UNS(low=E, outputs=[], mint=mint_of((OWNP, PAYTN, -1))), 'accept', 'accept'),  # validation.ak:552-553; validation.ak:555-567
    ('unsubscribe free exit after the original end', *UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1))), 'accept', 'accept'),  # validation.ak:552-553
    ('unsubscribe free exit with an inactive service', *UNS(sd=SD("tok", active=False), outputs=[], mint=mint_of((OWNP, PAYTN, -1))), 'accept', 'accept'),  # validation.ak:555
    ('unsubscribe free exit without a burn', *UNS(low=1_400_000, outputs=[]), 'reject', 'reject'),  # validation.ak:556-559
    ('unsubscribe free exit burning another name', *UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, b'other', -1))), 'reject', 'reject'),  # validation.ak:556-559
    ('unsubscribe free exit burning two payment tokens', *UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -2))), 'reject', 'reject'),  # validation.ak:556-559
    ('unsubscribe free exit with another own token minted', *UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 1))), 'reject', 'reject'),  # validation.ak:556-559
    ('unsubscribe free exit minting a payment token', *UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, 1))), 'reject', 'reject'),  # validation.ak:556-559
    ('unsubscribe free exit with a foreign policy alongside', *UNS(low=1_400_000, outputs=[], mint=mint_of((OWNP, PAYTN, -1), (XP, b'x', 1))), 'accept', 'accept'),  # validation.ak:556-559
    ('unsubscribe one tick before the original end without a penalty', *UNS(low=E - 1, outputs=[]), 'reject', 'reject'),  # validation.ak:552-553; validation.ak:569-574
    ('unsubscribe penalty one short', *UNS(pen_amt=4), 'reject', 'reject'),  # validation.ak:585-590
    ('unsubscribe penalty asset absent', *UNS(pen_amt=0), 'reject', 'reject'),  # validation.ak:585-590
    ('unsubscribe penalty datum is Payment shaped', *UNS(pdatum=inline(PAY(PD()))), 'reject', 'reject'),  # validation.ak:575-576
    ('unsubscribe penalty datum names swapped', *UNS(pen_names=(SUB_REF, SVC_REF)), 'reject', 'reject'),  # validation.ak:580-584
    ('unsubscribe penalty datum service name wrong', *UNS(pen_names=(SVC2_REF, SUB_REF)), 'reject', 'reject'),  # validation.ak:580-584
    ('unsubscribe penalty datum subscriber name wrong', *UNS(pen_names=(SVC_REF, SUB2_REF)), 'reject', 'reject'),  # validation.ak:580-584
    ('unsubscribe penalty output at a key address', *UNS(addr=key_addr(SUBR)), 'reject', 'reject'),  # validation.ak:578-579
    ('unsubscribe penalty output at another script', *UNS(addr=script_addr(OWNP2)), 'reject', 'reject'),  # validation.ak:578-579
    ('unsubscribe penalty output without a datum', *UNS(pdatum=NO_DATUM), 'reject', 'reject'),  # validation.ak:569-574
    ('unsubscribe penalty output with a datum hash', *UNS(pdatum=HASH_DATUM), 'reject', 'reject'),  # validation.ak:569-574
    ('unsubscribe penalty datum is an integer', *UNS(pdatum=inline(C.i(7))), 'reject', 'reject'),  # validation.ak:575-576
    ('unsubscribe penalty index out of range', *UNS(pen=5), 'reject', 'reject'),  # validation.ak:569-574
    ('unsubscribe penalty index negative', *UNS(pen=-1), 'reject', 'reject'),  # validation.ak:569-574
    ('unsubscribe subscriber input lacks the user token', *UNS(sub_assets=[]), 'reject', 'reject'),  # validation.ak:511-514
    ('unsubscribe subscriber token under the service policy', *UNS(sub_assets=[(SP, SUB_USER, 1)]), 'reject', 'reject'),  # validation.ak:513-514
    ('unsubscribe subscriber holds the reference prefixed name', *UNS(sub_assets=[(AP, SUB_REF, 1)]), 'reject', 'reject'),  # validation.ak:511-514
    ('unsubscribe payment input lacks the payment token', *UNS(own_in=0), 'reject', 'reject'),  # validation.ak:524-525
    ('unsubscribe own reference names another input', *UNS(ref=(TXID, 7)), 'reject', 'reject'),  # validation.ak:520
    ('unsubscribe service token absent', *UNS(svc_in=svc_in(SD(), q=0)), 'reject', 'reject'),  # validation.ak:535-540
    ('unsubscribe service index out of range', *UNS(svc_idx=4), 'reject', 'reject'),  # validation.ak:527-534
    ('unsubscribe subscriber index out of range', *UNS(sub=5), 'reject', 'reject'),  # validation.ak:507-510
    ('unsubscribe payment index out of range', *UNS(pin=6), 'reject', 'reject'),  # validation.ak:516-519
    ('unsubscribe payment input at a key address', *UNS(in_addr=key_addr(SUBR)), 'reject', 'reject'),  # validation.ak:521-522
    ('unsubscribe spent datum is Penalty', *UNS(datum=PENALTY()), 'reject', 'reject'),  # validation.ak:602
    ('unsubscribe validity lower bound infinite', *UNS(validity=iv_to(1_100_000)), 'reject', 'reject'),  # validation.ak:29-32; validation.ak:551
    ('unsubscribe redeemer with three fields', *UNS(red=C.Constr(2, (C.i(0), C.i(1), C.i(0)))), 'reject', 'reject'),  # payment-multi-validator.ak:48-144
    ('unsubscribe service datum with eight fields', *UNS(svc_in=svc_in(C.Constr(0, SD().fields[:8]))), 'reject', 'reject'),  # validation.ak:541
    ('unsubscribe spending datum absent', *UNS(datum=None), 'reject', 'reject'),  # payment-multi-validator.ak:54
    ('subscriber withdraw with a Payment datum', *SW(), 'accept', 'accept'),  # validation.ak:607-686; payment-multi-validator.ak:48-144
    ('subscriber withdraw with a Penalty datum', *SW(datum=PENALTY()), 'accept', 'accept'),  # validation.ak:619-638; payment-multi-validator.ak:48-144
    ('subscriber withdraw with other own tokens minted', *SW(mint=mint_of((OWNP, PAYTN, -1), (OWNP, b'other', 2))), 'accept', 'accept'),  # validation.ak:675-676
    ('subscriber withdraw entries at index one behind foreign entries', *SW(pre_in=[foreign_script_in()], pre_ref=[svc_in(SD(active=False), q=0, idx=5)], svc_idx=1, sub=2, pin=1), 'accept', 'accept'),  # validation.ak:640-641; validation.ak:647-650; validation.ak:658-665
    ('subscriber withdraw with an ada fee service', *SW("ada"), 'accept', 'accept'),  # validation.ak:607-686
    ('subscriber withdraw with an active service', *SW(sd=SD("tok", active=True)), 'reject', 'reject'),  # validation.ak:672-673
    ('subscriber withdraw without a burn', *SW(mint=C.Map(())), 'reject', 'reject'),  # validation.ak:675-676
    ('subscriber withdraw minting a payment token', *SW(mint=mint_of((OWNP, PAYTN, 1))), 'reject', 'reject'),  # validation.ak:675-676
    ('subscriber withdraw burning two payment tokens', *SW(mint=mint_of((OWNP, PAYTN, -2))), 'reject', 'reject'),  # validation.ak:675-676
    ('subscriber withdraw subscriber input lacks the user token', *SW(sub_assets=[]), 'reject', 'reject'),  # validation.ak:642-645
    ('subscriber withdraw subscriber token under the service policy', *SW(sub_assets=[(SP, SUB_USER, 1)]), 'reject', 'reject'),  # validation.ak:644-645
    ('subscriber withdraw payment input lacks the payment token', *SW(own_in=0), 'reject', 'reject'),  # validation.ak:655-656
    ('subscriber withdraw own reference names another input', *SW(ref=(TXID, 7)), 'reject', 'reject'),  # validation.ak:651
    ('subscriber withdraw service token absent', *SW(svc_in=svc_in(SD(active=False), q=0)), 'reject', 'reject'),  # validation.ak:666-671
    ('subscriber withdraw service token for another name', *SW(svc_tn=SVC2_REF), 'reject', 'reject'),  # validation.ak:666-671
    ('subscriber withdraw payment input at a key address', *SW(in_addr=key_addr(SUBR)), 'reject', 'reject'),  # validation.ak:652-653
    ('subscriber withdraw service index out of range', *SW(svc_idx=4), 'reject', 'reject'),  # validation.ak:658-665
    ('subscriber withdraw subscriber index out of range', *SW(sub=5), 'reject', 'reject'),  # validation.ak:640-641
    ('subscriber withdraw payment index out of range', *SW(pin=6), 'reject', 'reject'),  # validation.ak:647-650
    ('subscriber withdraw service datum not inline', *SW(svc_in=svc_in(SD(active=False), datum=NO_DATUM)), 'reject', 'reject'),  # validation.ak:658-665
    ('subscriber withdraw service datum with eight fields', *SW(svc_in=svc_in(C.Constr(0, SD(active=False).fields[:8]))), 'reject', 'reject'),  # validation.ak:672
    ('subscriber withdraw spending datum absent', *SW(datum=None), 'reject', 'reject'),  # payment-multi-validator.ak:54
    ('subscriber withdraw Penalty datum naming another subscriber', *SW(datum=PENALTY(sub=SUB2_REF)), 'reject', 'reject'),  # validation.ak:630-645
    ('spend redeemer in a voting context', *EXT(purpose=C.voting_script_info()), 'reject', 'reject'),  # payment-multi-validator.ak:146-148
    ('spend redeemer in a proposing context', *EXT(purpose=C.proposing_script_info()), 'reject', 'reject'),  # payment-multi-validator.ak:146-148
    ('spend redeemer in a certifying context', *UNS(purpose=C.certifying_script_info()), 'reject', 'reject'),  # payment-multi-validator.ak:146-148
    ('terminate redeemer in a spending context', *EXT(red=TERMR), 'reject', 'reject'),  # payment-multi-validator.ak:48-144
]


if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
