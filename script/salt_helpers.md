# Salt helpers

Salts are opaque `bytes32` values. Hash a label so deployment records stay
readable while the on-chain input stays fixed width.

```solidity
bytes32 salt = keccak256("treasury-2025-01");
address predicted = factory.addressOf(salt);
bool live = factory.isDeployed(salt);
```

## View calls worth caching

- `initCodeHash()` never changes for a given factory and owner.
- `addressOf(salt)` is pure with respect to chain state until `deploy` runs.
- `isDeployed(salt)` flips exactly once per salt.

Keep the label, salt, factory address, and predicted address together in the
deployment record. The four values are enough to replay the check later.
