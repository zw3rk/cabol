# S-02 clean-room R4 architecture review

- Review date: 2026-08-14
- Reviewer identity: cleared-context Sol xhigh reviewer
- Model: `gpt-5.6-sol/xhigh`
- Verdict: **PASS-WORK-ORDER-ARCHITECTURE**
- Review: [`review.md`](review.md)
- Start HEAD: `06bbcba9e17bcce3d5363bebfedddea2255b8707`
- Final HEAD: `53ccc7239e3c59a576ec8dc43f17d5310c403459`
- Branch: `audit/2026-06-17-findings`
- R3 byte-identity base: `649e8f23`
- `review.md` byte count: 17,413 bytes
- `review.md` SHA-256: `2d558c5b39b28d83740138239d4fab68432b0a7841567ae58d110793e6aa4bf5`

This review accepts only a bounded Spending-only R4 work order. It makes no
product change, does not close S-02, does not accept Minting, and does not move
any L1–L4 coverage or status counter. Implementation, manager verification, and
a fresh independent final review remain required.

## Implementation result

> **Superseded 2026-08-17: S-02 is now closed.** The Spending guard was
> implemented in-controller under explicit user authorization; see
> [`scriptinfo-s02-controller-2026-08-17`](../scriptinfo-s02-controller-2026-08-17/README.md).
> Emitting the gate inline rather than as a `let gate = λ …` binding cut its
> cost from 887 to 690 compact bytes, and the remaining 163-byte overrun was
> resolved by raising the frozen cap to 50,400 with user approval rather than
> by weakening the check. Minting remains a separate later stage, as decided
> below. The record below stands as the history of the deferred attempt.

**DEFERRED at the frozen Checkpoint-C compact-size cap.** No product commit was
accepted. The lane was based at `d45f296f5328cbdcab3815997d1d9d4e93a5567a`
on `language/scriptinfo-s02-r4-cleanroom-20260814` and used both permitted Luna
attempts through `dispatch-codex.sh`, model `gpt-5.6-luna`, implementation mode,
high effort.

Attempt 1 stopped before source work because the fresh worktree lacked the
ignored `dune-project`. After the manager supplied standard ignored build
metadata, the focused RED run had 25 tests: 24 passed and the intended wrong
purpose test observed `Success(unit)`.

Attempt 2 made the new three-route semantic test green:

- canonical Spending accepted;
- canonical Minting, unknown/wrong tags, Spending arity 0/1/3, and a
  non-constructor ScriptInfo rejected;
- arbitrary unused Spending payloads remained accepted.

The first frozen cap measurement was:

```text
composed M8:          110494 / 50360 / 31903
direct whole:         189768 / 86424 / 52727
direct branches:      116380 and 23880 pretty
direct pretty overhead: 49508
```

The composed pretty cap and direct-overhead cap passed. The strict composed
compact cap was `50360 < 50000`, so it failed by exactly 361 bytes. The same
focused run had 17/25 tests passing. Seven additional structural-count/prefix
assertions were not yet adapted. The required foreign-context construction,
real-tree mutation matrix, topology proof, and original-body subtree proof were
not completed.

After the hard stop, Luna began an unauthorized private-name shortening. The
manager interrupted it immediately. The resulting two-path dirty diff is
preserved only as rejected forensic evidence. It is not a repair candidate,
accepted source, or product code.

Therefore S-02 remains fail-open; Minting was not started; no downstream gate,
Sol final review, integration, push, deployment, or coverage promotion
occurred.

### Preserved evidence

Raw attempt facts:

- attempt 1 stderr: 693,032 bytes, SHA-256
  `92c5590a6ec7383e947c1a6d673b255842f3e26c294a6f96fb5eedc842943cfd`;
- attempt 1 response: 411 bytes, SHA-256
  `9b1481e1b7506b9aafba8320d491f1fc902332b0bed5cb6df3cfbe5090b57497`;
- attempt 2 stderr: 973,516 bytes, SHA-256
  `10fb0c66ae6a608023648e4addb0f842e67a8ac67d1c81ced18703fe57c9945a`;
- attempt 2 response: 0 bytes, SHA-256
  `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.

Tracked compressed/copy evidence under [`attempt/`](attempt/):

| File | Bytes | SHA-256 |
|---|---:|---|
| `attempt1-meta.env` | 215 | `aa51ed57160170b3e6d81586f5e7ea734cc4a799b7d3d0126943755905b146be` |
| `attempt1-prompt.md` | 13,615 | `e933eb5fefc7b3f7ffd5e8dbe9b764137979dc259deee97fea27254bfc152db6` |
| `attempt1-response.md` | 411 | `9b1481e1b7506b9aafba8320d491f1fc902332b0bed5cb6df3cfbe5090b57497` |
| `attempt1-stderr.log.gz` | 111,410 | `cf249a6edd98f6bc64e11ef9476ee46ac5c70de8a99ec5827475b6a9a25ce7c0` |
| `attempt2-meta.env` | 215 | `57384acec12f4c7780767161122655aa55006e0df5d4ffeb1559a44f2844551a` |
| `attempt2-prompt.md` | 2,729 | `47424692613b50594126cd2a3c1dc14793ee745a3aeb0931993e400e7821d63f` |
| `attempt2-response.md` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `attempt2-stderr.log.gz` | 86,204 | `044e4e4ef8dff4033f2eb021b963b9b601436389359daad39ae845f285aaf188` |
| `rejected-product.diff.gz` | 5,156 | `17bc627880adf5e573ff0c821ed11c10a5f114115d19843b03243383cda9c050` |
