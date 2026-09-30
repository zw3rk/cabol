// Lane D minimal Contract-class shim — compactc-free bulletin board deploy.
//
// Hand-written against @midnight-ntwrk/compact-runtime 0.16.0 public APIs.
// Mirrors compactc 0.31.1's executor initial-state construction EXACTLY
// (build/midnight-testnet-spike/compact-out-ref/contract/index.js:153-252):
// 3-cell null array + the same six push/ins init programs with the same
// cell descriptors. Omitted by design: circuit executors (_post_message_0,
// _clear_message_0), witness helpers, and the tuple/Either/address
// descriptors those need. That is SAFE because a deploy transaction carries
// no proofs and compact-js's deploy path (ContractExecutable.initialize +
// createUnprovenDeployTxFromVerifierKeys) invokes ONLY initialState() plus
// Object.keys(provableCircuits) for VK lookup — circuit bodies run
// solely on callTx, which Lane D never issues (Lane E's executor work).
import * as __compactRuntime from '@midnight-ntwrk/compact-runtime';
__compactRuntime.checkRuntimeVersion('0.16.0');

// Cell descriptors, identical to compactc's _descriptor_0/1/2/9:
const _cellStatus = new __compactRuntime.CompactTypeUnsignedInteger(18446744073709551615n, 8);
const _cellAuthorKey = new __compactRuntime.CompactTypeBytes(32);
const _cellMessage = new __compactRuntime.CompactTypeBytes(64);
const _cellIndex = new __compactRuntime.CompactTypeUnsignedInteger(255n, 1);

const _noExecutor = (id) => () => {
  throw new __compactRuntime.CompactError(
    `Lane D shim: circuit executor '${id}' is not implemented (deploy-only shim; see Lane E)`,
  );
};

export class Contract {
  witnesses;
  circuits;
  impureCircuits;
  provableCircuits;
  constructor(...args_0) {
    if (args_0.length !== 1) {
      throw new __compactRuntime.CompactError(
        `Contract constructor: expected 1 argument, received ${args_0.length}`,
      );
    }
    this.witnesses = args_0[0];
    // Keys (not bodies) are what the deploy path reads via
    // compact-js Contract.getProvableCircuitIds = Object.keys(provableCircuits).
    this.circuits = {
      post_message: _noExecutor('post_message'),
      clear_message: _noExecutor('clear_message'),
    };
    this.impureCircuits = {
      post_message: this.circuits.post_message,
      clear_message: this.circuits.clear_message,
    };
    this.provableCircuits = {
      post_message: this.circuits.post_message,
      clear_message: this.circuits.clear_message,
    };
  }
  initialState(...args_0) {
    if (args_0.length !== 1) {
      throw new __compactRuntime.CompactError(
        `Contract state constructor: expected 1 argument (as invoked from Typescript), received ${args_0.length}`,
      );
    }
    const constructorContext_0 = args_0[0];
    if (typeof constructorContext_0 !== 'object') {
      throw new __compactRuntime.CompactError(
        `Contract state constructor: expected 'constructorContext' in argument 1 (as invoked from Typescript) to be an object`,
      );
    }
    if (!('initialPrivateState' in constructorContext_0)) {
      throw new __compactRuntime.CompactError(
        `Contract state constructor: expected 'initialPrivateState' in argument 1 (as invoked from Typescript)`,
      );
    }
    if (!('initialZswapLocalState' in constructorContext_0)) {
      throw new __compactRuntime.CompactError(
        `Contract state constructor: expected 'initialZswapLocalState' in argument 1 (as invoked from Typescript)`,
      );
    }
    if (typeof constructorContext_0.initialZswapLocalState !== 'object') {
      throw new __compactRuntime.CompactError(
        `Contract state constructor: expected 'initialZswapLocalState' in argument 1 (as invoked from Typescript) to be an object`,
      );
    }
    const state_0 = new __compactRuntime.ContractState();
    let stateValue_0 = __compactRuntime.StateValue.newArray();
    stateValue_0 = stateValue_0.arrayPush(__compactRuntime.StateValue.newNull());
    stateValue_0 = stateValue_0.arrayPush(__compactRuntime.StateValue.newNull());
    stateValue_0 = stateValue_0.arrayPush(__compactRuntime.StateValue.newNull());
    state_0.data = new __compactRuntime.ChargedState(stateValue_0);
    state_0.setOperation('post_message', new __compactRuntime.ContractOperation());
    state_0.setOperation('clear_message', new __compactRuntime.ContractOperation());
    const context = __compactRuntime.createCircuitContext(
      __compactRuntime.dummyContractAddress(),
      constructorContext_0.initialZswapLocalState.coinPublicKey,
      state_0.data,
      constructorContext_0.initialPrivateState,
    );
    const partialProofData = {
      input: { value: [], alignment: [] },
      output: undefined,
      publicTranscript: [],
      privateTranscriptOutputs: [],
    };
    // Cell 0 (board_status): storage declaration, then constructor value 0.
    __compactRuntime.queryLedgerState(context, partialProofData, [
      { push: { storage: false, value: __compactRuntime.StateValue.newCell({ value: _cellIndex.toValue(0n), alignment: _cellIndex.alignment() }).encode() } },
      { push: { storage: true, value: __compactRuntime.StateValue.newCell({ value: _cellStatus.toValue(0n), alignment: _cellStatus.alignment() }).encode() } },
      { ins: { cached: false, n: 1 } },
    ]);
    // Cell 1 (current_message): declaration, then constructor value zeros(64).
    __compactRuntime.queryLedgerState(context, partialProofData, [
      { push: { storage: false, value: __compactRuntime.StateValue.newCell({ value: _cellIndex.toValue(1n), alignment: _cellIndex.alignment() }).encode() } },
      { push: { storage: true, value: __compactRuntime.StateValue.newCell({ value: _cellMessage.toValue(new Uint8Array(64)), alignment: _cellMessage.alignment() }).encode() } },
      { ins: { cached: false, n: 1 } },
    ]);
    // Cell 2 (author_public_key): declaration, then constructor value zeros(32).
    __compactRuntime.queryLedgerState(context, partialProofData, [
      { push: { storage: false, value: __compactRuntime.StateValue.newCell({ value: _cellIndex.toValue(2n), alignment: _cellIndex.alignment() }).encode() } },
      { push: { storage: true, value: __compactRuntime.StateValue.newCell({ value: _cellAuthorKey.toValue(new Uint8Array(32)), alignment: _cellAuthorKey.alignment() }).encode() } },
      { ins: { cached: false, n: 1 } },
    ]);
    const tmp_0 = 0n;
    __compactRuntime.queryLedgerState(context, partialProofData, [
      { push: { storage: false, value: __compactRuntime.StateValue.newCell({ value: _cellIndex.toValue(0n), alignment: _cellIndex.alignment() }).encode() } },
      { push: { storage: true, value: __compactRuntime.StateValue.newCell({ value: _cellStatus.toValue(tmp_0), alignment: _cellStatus.alignment() }).encode() } },
      { ins: { cached: false, n: 1 } },
    ]);
    __compactRuntime.queryLedgerState(context, partialProofData, [
      { push: { storage: false, value: __compactRuntime.StateValue.newCell({ value: _cellIndex.toValue(1n), alignment: _cellIndex.alignment() }).encode() } },
      { push: { storage: true, value: __compactRuntime.StateValue.newCell({ value: _cellMessage.toValue(new Uint8Array(64)), alignment: _cellMessage.alignment() }).encode() } },
      { ins: { cached: false, n: 1 } },
    ]);
    __compactRuntime.queryLedgerState(context, partialProofData, [
      { push: { storage: false, value: __compactRuntime.StateValue.newCell({ value: _cellIndex.toValue(2n), alignment: _cellIndex.alignment() }).encode() } },
      { push: { storage: true, value: __compactRuntime.StateValue.newCell({ value: _cellAuthorKey.toValue(new Uint8Array(32)), alignment: _cellAuthorKey.alignment() }).encode() } },
      { ins: { cached: false, n: 1 } },
    ]);
    state_0.data = new __compactRuntime.ChargedState(context.currentQueryContext.state.state);
    return {
      currentContractState: state_0,
      currentPrivateState: context.currentPrivateState,
      currentZswapLocalState: context.currentZswapLocalState,
    };
  }
}

// Readback decoder — same getters as compactc's ledger().
export function ledger(stateOrChargedState) {
  const state = stateOrChargedState instanceof __compactRuntime.StateValue ? stateOrChargedState : stateOrChargedState.state;
  const chargedState = stateOrChargedState instanceof __compactRuntime.StateValue ? new __compactRuntime.ChargedState(stateOrChargedState) : stateOrChargedState;
  const context = {
    currentQueryContext: new __compactRuntime.QueryContext(chargedState, __compactRuntime.dummyContractAddress()),
    costModel: __compactRuntime.CostModel.initialCostModel(),
  };
  const partialProofData = {
    input: { value: [], alignment: [] },
    output: undefined,
    publicTranscript: [],
    privateTranscriptOutputs: [],
  };
  const cellQuery = (cell, descriptor) =>
    descriptor.fromValue(
      __compactRuntime.queryLedgerState(context, partialProofData, [
        { dup: { n: 0 } },
        { idx: { cached: false, pushPath: false, path: [{ tag: 'value', value: { value: _cellIndex.toValue(cell), alignment: _cellIndex.alignment() } }] } },
        { popeq: { cached: false, result: undefined } },
      ]).value,
    );
  return {
    get board_status() {
      return cellQuery(0n, _cellStatus);
    },
    get current_message() {
      return cellQuery(1n, _cellMessage);
    },
    get author_public_key() {
      return cellQuery(2n, _cellAuthorKey);
    },
  };
}

export const pureCircuits = {};
export const contractReferenceLocations = { tag: 'publicLedgerArray', indices: {} };
