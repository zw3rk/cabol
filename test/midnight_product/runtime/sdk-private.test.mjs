import test from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, rm, readdir, readFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { createPrivateStore } from "../../../runtime/midnight/private-state.mjs";
const sdkRoot = process.env.CABOL_TEST_SDK_ROOT;
test(
  "real pinned SDK encrypts state/recovery and rejects a wrong password across reopen",
  { skip: !sdkRoot },
  async (t) => {
    const { levelPrivateStateProvider } = await import(
      pathToFileURL(
        join(
          sdkRoot,
          "@midnight-ntwrk/midnight-js-level-private-state-provider/dist/index.mjs",
        ),
      )
    );
    const stateDirectory = await mkdtemp(join(tmpdir(), "cabol-sdk-private-"));
    t.after(() => rm(stateDirectory, { recursive: true, force: true }));
    const base = {
      stateDirectory,
      networkId: "devnet",
      accountId: "public-account",
      providerFactory: levelPrivateStateProvider,
    };
    const scope = { contractAddress: "a".repeat(64), privateStateId: "state" };
    const store = await createPrivateStore({
      ...base,
      passwordProvider: () => "Test-Phrase-9!k7Qz4",
    });
    const sentinel = "PRIVATE-SENTINEL-NOT-PUBLIC";
    await store.stageRecovery({
      ...scope,
      operationId: "test-operation",
      recovery: {
        nextPrivateState: { secret: sentinel },
        maintenanceKey: sentinel,
      },
    });
    await store.commitOperation({
      ...scope,
      operationId: "test-operation",
      expectedStateRevision: 0,
    });
    const reopened = await createPrivateStore({
      ...base,
      passwordProvider: () => "Test-Phrase-9!k7Qz4",
    });
    assert.equal((await reopened.read(scope)).state.secret, sentinel);
    const wrong = await createPrivateStore({
      ...base,
      passwordProvider: () => "Wrong-Phrase-7!j5Xs2",
    });
    await assert.rejects(wrong.read(scope), /unavailable/);
    await assert.rejects(
      wrong.stageRecovery({
        ...scope,
        contractAddress: "c".repeat(64),
        operationId: "wrong-password-new-contract",
        recovery: { nextPrivateState: {} },
      }),
      /unavailable/,
    );
    const other = await createPrivateStore({
      ...base,
      accountId: "other-account",
      passwordProvider: () => "Test-Phrase-9!k7Qz4",
    });
    assert.equal((await other.read(scope)).state, null);
    async function inspect(path) {
      for (const e of await readdir(path, { withFileTypes: true })) {
        const p = join(path, e.name);
        if (e.isDirectory()) await inspect(p);
        else
          assert.equal(
            (await readFile(p)).includes(Buffer.from(sentinel)),
            false,
          );
      }
    }
    await inspect(stateDirectory);
  },
);
