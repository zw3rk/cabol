VERDICT: PASS

The correction closes the remaining process blocker:

- Dispatch is bounded and synchronous.
- The real GLM exit is recorded in both shell state and metadata.
- `glm-wait.sh` is not used as an acceptance oracle.
- A timeout requires confirmation that no matching GLM/ZCode process survives before repair.
- `timeout --kill-after` is supported in the current environment.

The semantic scope, ACL, tests, claim boundary, commit requirements, and manager/Sol review sequence remain sound.

Work-order SHA-256:

```text
136c5eadb217ffc45e995a062809202891edeff8c5b933a85f31de350c1b0e01
```

The Karda K-P0-REF work order is safe to dispatch through Luna middle-manager → actual GLM.
