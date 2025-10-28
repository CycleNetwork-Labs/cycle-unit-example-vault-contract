// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

interface ICycleAsset {
    function networkID() external view returns (uint32);

    function formatAmount(
        uint32 tokenId,
        uint256 amount
    ) external view returns (uint256);

    function estimateBridgeToken(
        uint32,
        address,
        uint32,
        uint256,
        bytes calldata,
        uint256
    ) external view returns (uint256 totalFee, uint256 serviceFee);

    function bridgeToken(
        uint32 destinationNetwork,
        address destinationAddress,
        uint32 tokenId,
        uint256 amount,
        bytes calldata callData,
        uint256 feeAmount
    ) external payable;
}
