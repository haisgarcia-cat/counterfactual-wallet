// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title WalletFactory
/// @notice Predicts and deploys counterfactual wallets.
contract WalletFactory {
    /// @notice Owner baked into every wallet this factory deploys.
    address public immutable owner;

    /// @param walletOwner Owner for wallets created by this factory.
    constructor(address walletOwner) {
        owner = walletOwner;
    }
}
