// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title CounterfactualWallet
/// @notice Wallet that can be funded before it exists on chain.
/// @dev Deployed by {WalletFactory} through CREATE2. The owner is fixed at
///      construction time and cannot be rotated.
contract CounterfactualWallet {
    /// @notice Account allowed to drive the wallet.
    address public immutable owner;

    /// @notice Factory that deployed this wallet.
    address public immutable factory;

    /// @notice Emitted when the wallet receives plain value.
    event Received(address indexed sender, uint256 amount);

    /// @notice Constructor received a zero owner.
    error ZeroOwner();

    /// @param walletOwner Account that will control the deployed wallet.
    constructor(address walletOwner) {
        if (walletOwner == address(0)) revert ZeroOwner();
        owner = walletOwner;
        factory = msg.sender;
    }

    /// @notice Accept plain transfers.
    receive() external payable {
        emit Received(msg.sender, msg.value);
    }

    /// @notice Current balance held by the wallet.
    function balance() external view returns (uint256) {
        return address(this).balance;
    }
}

/// @title WalletFactory
/// @notice Predicts and deploys {CounterfactualWallet} instances with CREATE2.
contract WalletFactory {
    /// @notice Owner baked into every wallet this factory deploys.
    address public immutable owner;

    /// @notice Hash of the wallet init code for this factory owner.
    bytes32 public immutable initCodeHash;

    /// @notice Constructor received a zero owner.
    error ZeroOwner();

    /// @param walletOwner Owner for wallets created by this factory.
    constructor(address walletOwner) {
        if (walletOwner == address(0)) revert ZeroOwner();
        owner = walletOwner;
        initCodeHash = keccak256(
            abi.encodePacked(type(CounterfactualWallet).creationCode, abi.encode(walletOwner))
        );
    }

    /// @notice Full init code used by CREATE2 for this factory.
    function initCode() public view returns (bytes memory) {
        return abi.encodePacked(type(CounterfactualWallet).creationCode, abi.encode(owner));
    }

    /// @notice Derive the wallet address for a salt without deploying.
    /// @param salt CREATE2 salt chosen by the caller.
    /// @return Predicted wallet address.
    function addressOf(bytes32 salt) public view returns (address) {
        bytes32 digest = keccak256(
            abi.encodePacked(bytes1(0xff), address(this), salt, initCodeHash)
        );
        return address(uint160(uint256(digest)));
    }
}
