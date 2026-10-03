// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { checkedContract } from './describe.mjs';
import { fail, withDeadline } from './config.mjs';
import { createPublicDataProvider } from './wallet.mjs';
import { encodeValue } from './values.mjs';

export function checkAddress(contractAddress) {
  if (typeof contractAddress !== 'string' || !/^[a-fA-F0-9]{64}$/.test(contractAddress)) fail('INPUT');
}

/** Match every bound provable key before opening private providers. */
export async function verifyDeployedIdentity({ loaded, contractState, importModule = (s) => import(s) }) {
  if (!contractState) fail('PACKAGE');
  const keys = await Promise.all(loaded.circuits.filter((c) => c.class === 'provable').map(async (c) =>
    [c.compactName, new Uint8Array(await readFile(join(loaded.root, 'keys', `${c.compactName}.verifier`)))],
  ));
  try {
    const { verifyContractState } = await importModule('@midnight-ntwrk/midnight-js-contracts');
    verifyContractState(keys, contractState);
  } catch { fail('PACKAGE'); }
}

export async function publicContract({ loaded, profile, contractAddress, deadlineEpochMs, dependencies = {} }) {
  checkAddress(contractAddress);
  const provider = await (dependencies.createPublicDataProvider ?? createPublicDataProvider)({ profile });
  const contractState = await withDeadline({ deadlineEpochMs, action: () => provider.queryContractState(contractAddress) });
  await (dependencies.verifyDeployedIdentity ?? verifyDeployedIdentity)({ loaded, contractState });
  return { provider, contractState };
}

/** Read the complete public ledger; no entrypoint or private state is needed. */
export async function read(options) {
  const loaded = await checkedContract(options);
  const { contractState } = await publicContract({ ...options, loaded });
  const ledger = loaded.module.ledger(contractState.data);
  const fields = loaded.abi.storage.filter((row) => row.storage === 'ledger').map((row) => {
    if (!Object.hasOwn(ledger, row.compactName)) fail('PACKAGE');
    return { sourceName: row.sourceName, compactName: row.compactName,
      value: encodeValue({ type: row, value: ledger[row.compactName] }) };
  });
  return { networkId: options.profile.networkId, contractAddress: options.contractAddress,
    packageDigest: loaded.packageDigest, ledger: fields };
}
