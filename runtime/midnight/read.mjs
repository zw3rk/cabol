// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { checkedContract } from './describe.mjs';
import { fail, withDeadline } from './config.mjs';
import { createPublicDataProvider } from './wallet.mjs';
import { encodeValue } from './values.mjs';
import { encodeMapEntries, isMapStorageRow, mapReadsOptIn,
  MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID,
  MAP_FIELD_CAPABILITY_ID, MAP_FIELD_COMPACT, MAP_FIELD_VALUE_COMPACT,
  MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID } from './map-capability.mjs';

export function checkAddress(contractAddress) {
  if (typeof contractAddress !== 'string' || !/^[a-fA-F0-9]{64}$/.test(contractAddress)) fail('INPUT');
}

/** Match every bound provable key before opening private providers. */
export async function verifyDeployedIdentity({ loaded, contractState, importModule = (s) => import(s) }) {
  if (!contractState) fail('PACKAGE');
  const keys = await Promise.all(loaded.circuits.filter((c) => c.class === 'provable').map(async (c) =>
    [c.compactName, await loaded.zkConfigProvider.getVerifierKey(c.compactName)],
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

/** Read the complete public ledger; no entrypoint or private state is needed.
 * Map cells read deterministically through the real map iterator with the
 * current opt-in and the loader-verified capability; a caller-supplied map
 * ABI alone never self-authorizes. Scalar cells keep the existing codec. */
export async function read(options) {
  const env = options?.env ?? process.env;
  const loaded = await checkedContract(options);
  const rows = loaded.abi.storage.filter((row) => row.storage === 'ledger');
  if (rows.some((row) => isMapStorageRow(row))) {
    if (!mapReadsOptIn({ env })) fail('INPUT');
    if (!loaded.mapCapability) fail('PACKAGE');
    const count = [MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID,
      MAP_GUARDED_CROSS_CELL_TRANSFER_CAPABILITY_ID].includes(loaded.mapCapability.id) ? 2 : 1;
    if (rows.filter((row) => isMapStorageRow(row)).length !== count) fail('PACKAGE');
  }
  const { contractState } = await publicContract({ ...options, loaded });
  const ledger = loaded.module.ledger(contractState.data);
  const fields = rows.map((row) => {
    if (!Object.hasOwn(ledger, row.compactName)) fail('PACKAGE');
    if (isMapStorageRow(row)) {
      const isFieldCell = row.compactType === MAP_FIELD_COMPACT ||
        row.mapBoundary?.value?.compactType === MAP_FIELD_VALUE_COMPACT ||
        loaded.mapCapability?.id === MAP_FIELD_CAPABILITY_ID;
      let value;
      try {
        value = encodeMapEntries({ accessor: ledger[row.compactName],
          ...(isFieldCell ? { valueCompactType: MAP_FIELD_VALUE_COMPACT } : {}) });
      } catch {
        fail('PACKAGE');
      }
      return { sourceName: row.sourceName, compactName: row.compactName, value };
    }
    return { sourceName: row.sourceName, compactName: row.compactName,
      value: encodeValue({ type: row, value: ledger[row.compactName] }) };
  });
  return { networkId: options.profile.networkId, contractAddress: options.contractAddress,
    packageDigest: loaded.packageDigest, ledger: fields };
}
