// Test-only synthetic bootstrap using the pinned encrypted SDK provider.
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { createPrivateStore } from "../../../runtime/midnight/private-state.mjs";
const { levelPrivateStateProvider } = await import(
  pathToFileURL(
    join(
      process.env.CABOL_TEST_SDK_ROOT,
      "@midnight-ntwrk/midnight-js-level-private-state-provider/dist/index.mjs",
    ),
  )
);
const store = await createPrivateStore({
  stateDirectory: process.argv[2],
  networkId: "devnet",
  accountId: "account",
  passwordProvider: () => "Test-Phrase-9!k7Qz4",
  providerFactory: levelPrivateStateProvider,
});
await store.ensureRecovery({
  contractAddress: "a".repeat(64),
  privateStateId: "state",
  operationId: "bootstrap-1",
  initialize: async () => ({
    nextPrivateState: { secret: "BOOTSTRAP-PRIVATE-SENTINEL", counter: 0n },
  }),
});
process.send({ ready: true });
setInterval(() => {}, 1000);
