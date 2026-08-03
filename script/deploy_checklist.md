# Deploy checklist

Ordered steps used when shipping a new wallet set.

1. Pick the owner address and confirm it is not the zero address.
2. Deploy `WalletFactory(owner)` and record the factory address.
3. Derive every wallet address with `addressOf(salt)` before any funding.
4. Send value to the predicted address; nothing executes until deployment.
5. Call `deploy(salt)` and compare the result against the prediction.
6. Check `isDeployed(salt)` before retrying a failed run.

## Failure modes

- `AlreadyDeployed` means the salt was used; pick a new one.
- `ZeroOwner` means the constructor got the zero address.
- `CallFailed` carries the raw revert data from the target.

## Salt hygiene

Salts are `bytes32`. Hash a readable label with `keccak256("label")` and keep
the label next to the salt in your deployment records. Reusing a salt after a
failed transaction is fine because the nonce never advanced, but reusing one
after a successful deploy always reverts.
