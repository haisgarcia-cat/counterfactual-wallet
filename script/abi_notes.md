# ABI notes

Single file, no imports. Compile with `solc --bin --abi CounterfactualWallet.sol`.

## Read functions

- `owner()` fixed at construction time.
- `factory()` deployer address of the wallet.
- `nonce()` bumps once per `execute` or `executeBatch`.
- `balance()` current wallet balance.
- `addressOf(bytes32)` CREATE2 prediction, usable before deployment.
- `isDeployed(bytes32)` salt bookkeeping on the factory.
- `initCode()` full init code, handy for off-chain verification.

## Write functions

- `deploy(bytes32 salt)` reverts with `AlreadyDeployed` on salt reuse.
- `execute(address,uint256,bytes)` owner only, single call.
- `executeBatch(address[],uint256[],bytes[])` owner only, lengths must match.

## Events

`Executed`, `BatchExecuted`, `Received`, `WalletDeployed`.

## Errors

`NotOwner`, `ZeroTarget`, `CallFailed`, `EmptyBatch`, `ZeroOwner`, `AlreadyDeployed`.
