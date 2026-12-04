# SOURCE — CU-125-hydra-on-chain-scripts

- **Corpus row id:** CC-0125
- **Contract:** Hydra on-chain scripts — deposit validator carve
- **Category / wave:** Layer 2 / state channel / none (catalogue wave). This unit is the deposit.ak carve only.
- **Source repo (upstream):** cardano-scaling/hydra
- **Pinned commit:** 59737ae56946d1acb57e3c1aa536e1ff3395285d
- **Source path:** hydra-plutus/validators/deposit.ak
- **Source sha256:** 40992a4543b4a30d69987dfd2be9f89274e30a4f48a9aac8dc780ab5a224e33f
- **License:** Apache-2.0 (NOTICE: Copyright 2021-2022 Input Output Global Ltd.)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (surface-baseline pin)
- **Translation date:** 2026-10-13
- **Provenance:** GH-0023, protocol PR-038, repository row RS-079. The catalogue row's source file is hydra-plutus/src/Hydra/Contract/Head.hs (sha256 7d4164d51572f224d323e0dbd9171d749e7d2fdfe9a2106776bc0f8ed12bed7a). This unit translates hydra-plutus/validators/deposit.ak (7,691 bytes) and reads the sibling util.ak only for the constant hydra_head_v2. Head.hs, the KZG setup, and the other Hydra validators are not this unit.
- **Slug rule:** lowercase the catalogue title, collapse every non-alphanumeric run to one hyphen, strip a leading or trailing hyphen, then truncate to 40 characters. "Hydra on-chain scripts" yields hydra-on-chain-scripts.

## What the validator checks

The validator is spending-only. Any other script purpose fails (deposit.ak:80-82).

The datum (deposit.ak:19-23) is head_id (policy id), deadline (integer, POSIX milliseconds), and commits (a list of Commit). Commit (deposit.ak:12-17) is an output reference plus preSerializedOutput bytes. A missing datum fails the expect at deposit.ak:65.

The redeemer (deposit.ak:25-28) is Claim, with no fields, or Recover(n) where n is an integer.

Claim (deposit.ak:67-71) accepts only when both of these hold:

- before_deadline (deposit.ak:170-175). The validity upper bound must be finite and that bound must be less than or equal to the deadline. A non-finite upper bound traces D02 and returns false. The conjunction is traced as D01 (deposit.ak:68-70). The local traceIfFalse (deposit.ak:224-231) traces and returns false. It does not fail the script by itself.
- expect_increment_redeemer (deposit.ak:85-114). Find the first input whose value holds quantity 1 of the token named HydraHeadV2 (util.ak:3, the bytes of that string) under the datum's head_id. If there is none, trace D06 and return false. Read the spend redeemer of that input's output reference. If there is none, trace D07 and return false. That redeemer must be a constructor of tag 0 (deposit.ak:118-120, the Increment index from HeadState.hs) or the script traces D08 and returns false. It must wrap exactly one field (deposit.ak:135). That field's constructor fields must begin with signature, snapshot number, and claimed, and may continue (deposit.ak:136). claimed must be an output reference equal to the output being spent (deposit.ak:137-138), or the script traces D09 and returns false. The signature and the snapshot number are not inspected.

Recover (deposit.ak:72-76) accepts only when all three of these hold:

- after_deadline (deposit.ak:177-182). The validity lower bound must be finite and strictly greater than the deadline. A non-finite lower bound traces D03 and returns false. The conjunction is traced as D04 (deposit.ak:73-75).
- only_own_deposit_spent (deposit.ak:160-168). The input whose output reference is the one being spent must exist. Among all inputs, exactly one may carry that input's payment credential. The stake credential is not compared (deposit.ak:156-159). Any other count traces D10 and returns false.
- recover_outputs (deposit.ak:184-199) uses n from the redeemer. It takes the first n transaction outputs, serialises each, concatenates those bytes, and hashes them with SHA-256 (deposit.ak:217-222). It sorts the datum commits by output-reference order (deposit.ak:204-210), concatenates each commit's preSerializedOutput (deposit.ak:211-212), and hashes that the same way. The two hashes must be equal or the script traces D05 and returns false. preSerializedOutput is not parsed (deposit.ak:149-153).

The ten codes are listed at deposit.ak:43-56: D01 DepositPeriodSurpassed, D02 DepositNoUpperBoundDefined, D03 DepositNoLowerBoundDefined, D04 DepositPeriodNotReached, D05 IncorrectDepositHash, D06 DepositHeadInputNotFound, D07 HeadInputRedeemerNotFound, D08 HeadRedeemerNotIncrement, D09 DepositNotClaimedByHead, D10 MultipleDepositsRecovered.

util.ak must_burn_st is not called by this validator.

## adabasic

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.abas
- Purpose (source): spending
- Provenance verified by lane: yes

## cardalog

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.clog
- Purpose (source): spending
- Provenance verified by lane: yes

## karda

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.karda
- Purpose (source): spending
- Provenance verified by lane: yes

## cabol

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.cabol
- Purpose (source): spending
- Provenance verified by lane: yes

## pascard

- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-125-hydra-on-chain-scripts/CU-125-hydra-on-chain-scripts.pascard
- Purpose (source): spending
- Provenance verified by lane: yes
