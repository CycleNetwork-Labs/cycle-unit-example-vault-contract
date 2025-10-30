// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {IERC20} from "@openzeppelin/contracts/interfaces/IERC20.sol";
import {ICycleAsset} from "./interfaces/ICycleAsset.sol";

contract Vault is AccessControl {
    error AdminIsZero();

    error InvalidAmount();

    error InsufficientMsgValue();

    event Deposit(address user, address token, uint256 amount);

    event Withdraw(
        uint32 recipientNetworkID,
        address recipient,
        address user,
        address token,
        uint256 amount
    );

    // 0x5d8e12c39142ff96d79d04d15d1ba1269e4fe57bb9d26f43523628b34ba108ec
    bytes32 public constant WITHDRAW_ROLE = keccak256("WITHDRAW_ROLE");

    // 0xb90b92853c891347c5047e2c54f145cccdebfa1eb15d9d3d1dd474faea3fdc63
    bytes32 public constant TOKEN_SET_ROLE = keccak256("TOKEN_SET_ROLE");

    ICycleAsset public immutable cycleAsset;
    uint32 public immutable localNetworkID;

    struct TokenConfig {
        uint32 cycleTokenId;
        uint224 maxAmountPerDeposit;
    }

    // token -> max amount
    mapping(address => TokenConfig) public tokenConfigs;

    // user -> token -> amount
    mapping(address => mapping(address => uint256)) public userDeposited;

    constructor(address initialAdmin, address _cycleAsset) {
        if (initialAdmin == address(0)) {
            revert AdminIsZero();
        }

        _grantRole(TOKEN_SET_ROLE, initialAdmin);
        _grantRole(DEFAULT_ADMIN_ROLE, initialAdmin);

        cycleAsset = ICycleAsset(_cycleAsset);
        localNetworkID = cycleAsset.networkID();
    }

    function setTokenConfig(
        address token,
        TokenConfig memory config
    ) external onlyRole(TOKEN_SET_ROLE) {
        tokenConfigs[token] = config;
    }

    function withdraw(
        address user,
        address token,
        uint256 amount,
        address recipient,
        uint32 recipientNetworkID // Cycle ID
    ) external payable onlyRole(WITHDRAW_ROLE) {
        uint256 balance = userDeposited[user][token];
        if (amount > balance) {
            amount = balance;
        }

        if (recipientNetworkID == localNetworkID) {
            _withdrawToLocal(token, amount, recipient);
        } else {
            amount = _withdrawToRemote(
                token,
                amount,
                recipient,
                recipientNetworkID
            );
        }

        userDeposited[user][token] -= amount;

        emit Withdraw(recipientNetworkID, recipient, user, token, amount);
    }

    function _withdrawToLocal(
        address token,
        uint256 amount,
        address recipient
    ) internal {
        if (amount == 0) {
            revert InvalidAmount();
        }

        if (msg.value > 0) {
            payable(msg.sender).transfer(msg.value);
        }

        if (token == address(0)) {
            payable(recipient).transfer(amount);
        } else {
            IERC20(token).transfer(recipient, amount);
        }
    }

    function _withdrawToRemote(
        address token,
        uint256 amount,
        address recipient,
        uint32 recipientNetworkID
    ) internal returns (uint256) {
        TokenConfig memory cfg = tokenConfigs[token];

        // format amount
        amount = cycleAsset.formatAmount(cfg.cycleTokenId, amount);
        if (amount == 0) {
            revert InvalidAmount();
        }

        // approve
        if (
            token != address(0) &&
            amount > IERC20(token).allowance(address(this), address(cycleAsset))
        ) {
            IERC20(token).approve(address(cycleAsset), type(uint256).max);
        }

        // estimate fee
        (uint256 fee, ) = cycleAsset.estimateBridgeToken(
            recipientNetworkID,
            recipient,
            cfg.cycleTokenId,
            amount,
            "0x",
            0
        );

        // sender pays for gas
        if (msg.value < fee) {
            revert InsufficientMsgValue();
        }
        if (msg.value > fee) {
            payable(msg.sender).transfer(msg.value - fee);
        }

        uint256 value = fee;
        if (token == address(0)) {
            // native
            value += amount;
        }
        cycleAsset.bridgeToken{value: value}(
            recipientNetworkID,
            recipient,
            cfg.cycleTokenId,
            amount,
            "0x",
            fee
        );

        return amount;
    }

    function deposit(
        address user,
        address token,
        uint256 amount
    ) external payable {
        if (amount == 0 || amount > tokenConfigs[token].maxAmountPerDeposit) {
            revert InvalidAmount();
        }

        if (token == address(0)) {
            if (msg.value < amount) {
                revert InsufficientMsgValue();
            }
            if (msg.value > amount) {
                payable(msg.sender).transfer(msg.value - amount);
            }
        } else {
            if (msg.value > 0) {
                payable(msg.sender).transfer(msg.value);
            }
            IERC20(token).transferFrom(msg.sender, address(this), amount);
        }
        userDeposited[user][token] += amount;

        emit Deposit(user, token, amount);
    }
}
