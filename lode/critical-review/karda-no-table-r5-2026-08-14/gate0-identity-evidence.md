# Karda R5 Gate 0 identity evidence

- Branch: `family/karda-no-table-r5-20260814`
- Base and tip: `77cbb2ed857ee7019cc24b56a0af8f75d317fc43`
- Frozen work-order SHA-256:
  `4d56330d9496eea7d544acc75c53c65dcd903fed151226f7b279925869a8d532`
- Requested model: `zai/glm-5.2`

## Client preflight

The read-only `workspace/readState` preflight exited 0 and selected:

```json
{"modelId":"glm-5.2","providerId":"zai"}
```

This proves client selection only. It does not prove the identity of a served
model.

## Provider identity request

The single read-only dispatcher request used a 300-second outer timeout and
requested `glm-5.2`. It exited 1. The provider returned HTTP 401
`invalid x-api-key` before it returned any response-model metadata. The exact
rollout record had SHA-256
`0e9325f20e149946ffe77f4d0f5874a1f0db64993cedca7193dde712d46e1ba0`.

The transient evidence hashes recorded by the manager were:

| Evidence | SHA-256 |
|---|---|
| dispatcher metadata | `83a2fe7b6bb83e207c1abf19e4817e7064826c6f12d8b16eccd363c6ff0368f2` |
| dispatcher log | `03287ca58911005e132cc86ba7204f922269b511891970c7ccb57138884752d3` |
| dispatcher stdout | `9a2abf39b58f22d131ab228ed4abd2011a6e039d5798ed9bd4e523a95ee733c4` |
| dispatcher stderr | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| model I/O rollout | `0e9325f20e149946ffe77f4d0f5874a1f0db64993cedca7193dde712d46e1ba0` |

## Stop boundary

No implementation request ran. No tracked lane path changed. No test claim,
frontend claim, commit, integration, push, or deployment occurred. Baseline
Karda still exposes the legacy table route and examples.
