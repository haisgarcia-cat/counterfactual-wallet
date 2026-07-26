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

    /// @notice Monotonic call counter.
    uint256 public nonce;

    /// @notice Emitted after a successful single call.
    event Executed(address indexed target, uint256 value, bytes data, uint256 nonce);

    /// @notice Emitted after a successful batch call.
    event BatchExecuted(uint256 calls, uint256 nonce);

    /// @notice Emitted when the wallet receives plain value.
    event Received(address indexed sender, uint256 amount);

    /// @notice Caller is not the owner.
    error NotOwner(address caller);

    /// @notice Call target is the zero address.
    error ZeroTarget();

    /// @notice An external call reverted.
    error CallFailed(address target, bytes reason);

    /// @notice Batch input was empty or mismatched.
    error EmptyBatch();

    /// @notice Constructor received a zero owner.
    error ZeroOwner();

    /// @param walletOwner Account that will control the deployed wallet.
    constructor(address walletOwner) {
        if (walletOwner == address(0)) revert ZeroOwner();
        owner = walletOwner;
        factory = msg.sender;
    }

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    /// @notice Forward a single call from the wallet.
    /// @param target Destination address.
    /// @param value Wei forwarded with the call.
    /// @param data Calldata sent to the target.
    /// @return result Raw return data.
    function execute(address target, uint256 value, bytes calldata data)
        external
        onlyOwner
        returns (bytes memory result)
    {
        if (target == address(0)) revert ZeroTarget();
        nonce += 1;
        (bool ok, bytes memory ret) = target.call{value: value}(data);
        if (!ok) revert CallFailed(target, ret);
        emit Executed(target, value, data, nonce);
        return ret;
    }

    /// @notice Forward several calls in one transaction.
    /// @param targets Destination addresses.
    /// @param values Wei forwarded per call.
    /// @param payloads Calldata per call.
    function executeBatch(
        address[] calldata targets,
        uint256[] calldata values,
        bytes[] calldata payloads
    ) external onlyOwner {
        uint256 length = targets.length;
        if (length == 0) revert EmptyBatch();
        if (values.length != length || payloads.length != length) revert EmptyBatch();
        nonce += 1;
        for (uint256 i = 0; i < length; i += 1) {
            address target = targets[i];
            if (target == address(0)) revert ZeroTarget();
            (bool ok, bytes memory ret) = target.call{value: values[i]}(payloads[i]);
            if (!ok) revert CallFailed(target, ret);
        }
        emit BatchExecuted(length, nonce);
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

    /// @notice Tracks which salts have already been deployed.
    mapping(bytes32 => bool) public isDeployed;

    /// @notice Emitted when a wallet is created.
    event WalletDeployed(address indexed wallet, bytes32 indexed salt);

    /// @notice Constructor received a zero owner.
    error ZeroOwner();

    /// @notice The predicted address already holds code.
    error AlreadyDeployed(address wallet);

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

    /// @notice Deploy the wallet for a salt, or revert if it already exists.
    /// @param salt CREATE2 salt chosen by the caller.
    /// @return wallet Address of the deployed wallet.
    function deploy(bytes32 salt) external returns (address wallet) {
        address predicted = addressOf(salt);
        if (predicted.code.length != 0) revert AlreadyDeployed(predicted);
        wallet = address(new CounterfactualWallet{salt: salt}(owner));
        isDeployed[salt] = true;
        emit WalletDeployed(wallet, salt);
    }
}
