# counterfactual-wallet

Counterfactual wallets let you hand out an address before paying to deploy it.
This repository keeps the factory and the wallet in one self-contained Solidity
file, so it compiles with plain `solc` and nothing else.

## What it does

- `addressOf(salt)` derives the CREATE2 address from the factory, salt, and init code.
- `deploy(salt)` only runs the deployment when the address is still empty; a second call reverts with `AlreadyDeployed`.
- The wallet exposes `execute` and `executeBatch`, both gated on the immutable owner.
- A monotonic `nonce` bumps on every call so repeated payloads are visible on chain.
- Plain value transfers emit `Received`; failures surface as custom errors.

## Usage

```solidity
WalletFactory factory = new WalletFactory(owner);
bytes32 salt = keccak256("alice-1");

address predicted = factory.addressOf(salt); // safe to fund now
payable(predicted).transfer(1 ether);

factory.deploy(salt);
CounterfactualWallet(predicted).execute(target, 0.5 ether, data);
```

## Edge cases

- Deploying twice for the same salt reverts; check `isDeployed` first.
- `execute` with a zero target reverts before the nonce moves.
- Empty or mismatched batch arrays revert with `EmptyBatch`.
- The owner is immutable; there is no ownership transfer path.

## Checks

Compile the single file and read the ABI surface:

```
solc --bin --abi CounterfactualWallet.sol
```

Deployment order and salt notes live in `script/`.
