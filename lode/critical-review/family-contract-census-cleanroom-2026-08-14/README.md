# Family contract census clean-room architecture review

- Date: 2026-08-14
- Model: `gpt-5.6-sol xhigh`
- Role: read-only clean-room architect
- Controller base: `958d732f56addf65d255c2adabffd584a2ea2def`
- Source: collaboration final response
- Review: `sol-xhigh-review.md`
- Exact byte count: `25910`
- SHA-256: `d5c472fdd1b1057646ed1bd4308dfa34f71f869c28c154c334b8d5c6b21c609f`
- Verdict: **ready-to-implement**
- Rejected tips: `bba60c7e` and `3d21abfa` are forensic-only and must not be reused.

The review defines a materially smaller normalized Stage-0 authority, exact
FC00–FC07 policy and vector boundaries, derived L0–L4 evidence, the Karda
no-table classification boundary, and a PASS-ready Luna manager work order.

## First implementation candidate

- Candidate tip: `9366d59bf774f861576c9b50d955d0398ef93cb7`
- Manager review: `manager-rejection.md`
- Review bytes: `5059`
- Review SHA-256:
  `5921802fa5078bb615a579510cac9ea38d012c149a264cc4298101896cced2e9`
- Verdict: **REJECTED before independent Sol acceptance**

The candidate's declared gates were green, but its Karda classifier had false
exemptions and false positives, its completeness exit mapping was not
fail-closed, L1–L4 promotions were hard-coded away, and its generated-drift
test did not exercise the real checker seam. It changed no accepted coverage
counter and is forensic-only.

## Second implementation candidate

- Controller base: `62afc303bcd59ecc82c1c33d93becb28b9b26471`
- Candidate tip: `ea967f2d02e10d2e5db5649a55178da53d8534e6`
- Candidate commits: `9c743bb43`, `397c3aa8f`, `ea967f2d0`
- Independent review: `sol-xhigh-final-review-r2.md`
- Preserved review bytes: `7314`
- Preserved review SHA-256:
  `c9891980df66aa8cab31f549d516f9967060c9a71def1aa7eaa18198474d399d`
- Raw review bytes: `7313`
- Raw review SHA-256:
  `ff123c7992d8c9b88bc86d8f5c98dab695d73b163df2b21d936fc65c3710591e`
- Manager review: `manager-rejection-r2.md`
- Manager review bytes: `11131`
- Manager review SHA-256:
  `a42f207fa07c37071a03a992da4617179aafd5a173cdffc664f784e1832834b3`
- Verdict: **REJECTED after independent Sol xhigh review**

The candidate independently inventories 115 sources, 10 Aiken references, and
32 honest L0 cells. It also removes ownership claims from all retired Karda
table sources. It is not safe to integrate: fabricated evidence can promote a
cell to L4; source language can be relabeled to bypass the Karda boundary; the
semantic vectors are incomplete; malformed authority can be reported as honest
incompleteness; and equal-byte source collisions are not enforced. The three
candidate commits are forensic-only. The manager review contains the bounded
clean-room R3 architecture recommendation.
