# Address checks

Before funding a predicted wallet, confirm the prediction twice.

1. Call `addressOf(salt)` on the factory you actually deployed.
2. Recompute the same value off chain from the factory address, the salt, and `initCodeHash()`.
3. Compare both values byte for byte.

After `deploy(salt)` returns, assert that the returned wallet equals the value
from step 1. If it does not, the factory owner or the init code changed between
the prediction and the deployment, and the funded address is a dead end.

A wallet address with a non-zero balance but no code is expected and safe: the
value is released the moment the factory deploys to that address.
