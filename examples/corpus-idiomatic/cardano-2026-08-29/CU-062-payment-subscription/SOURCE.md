# SOURCE — CU-062-payment-subscription

- **Corpus row id:** CC-0062
- **Contract:** Payment subscription
- **Category / wave:** Subscription / recurring payment / W7 (makeup)
- **License situation:** per campaign law (see units.jsonl)
- **Source repo (upstream):** Anastasia-Labs/payment-subscription
- **Pinned commit:** b3bbba982d20610189c58cdddd39ef6e3554ee47
- **Source path:** validators/payment-multi-validator.ak
- **Source sha256:** af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15
- **License:** Apache-2.0
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-09-30

Wave W7 makeup (T-28 resolution; waves/W7-makeup-selection.md). Controller pre-resolved and
hash-verified provenance; each lane re-verified independently (5/5 provenance_ok).

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.cabol
- Purpose (header): minting+spending — the source is a dual-purpose Aiken multi-validator (validator payment, payment-multi-validator.ak 13-148: mint = InitSubscripton/TerminateSubscription, spend = Extend/MerchantWithdraw/Unsubscribe/SubscriberWithdraw). Per LD-C3 (one ScriptInfo constructor per LINKAGE) the artifact renders the MINTING entry (MINTING-INFO TAG 0, the CU-092/CU-051/CU-020 subject-choice rule); the spending purpose is the disclosed dropped alternative. No SCRIPT-PURPOSE on the locked tagged LINKAGE (CBL-04); purpose stated in the A1 banner.
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.pascard
- Purpose (header): Source is a dual-purpose Aiken multi-validator (mint arm: InitSubscripton/TerminateSubscription; spend arm: Extend/MerchantWithdraw/Unsubscribe/SubscriberWithdraw; else fail). The artifact renders the spend arm as `purpose spending` and leaves the mint arm unmapped, disclosed in the header — purpose preserved, never swapped.
- Provenance verified by lane: yes

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.abas
- Purpose (header): spending/minting (dual-purpose; built as spending). Source validator payment (validators/payment-multi-validator.ak:13-149) serves mint (InitSubscripton, TerminateSubscription) and spend (Extend, MerchantWithdraw, Unsubscribe, SubscriberWithdraw); purpose preserved, never swapped. Only SPENDING is sanctioned on the locked surface (ABA-20), so the artifact is built as spending and the minting half is a recorded capability gap (CU-052/CU-113/CU-142/CU-150 precedent).
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.karda
- Purpose (header): minting and spending (dual-purpose validator; both endpoints authored in the source file)
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.clog
- Purpose (header): minting+spending
- Provenance verified by lane: yes
