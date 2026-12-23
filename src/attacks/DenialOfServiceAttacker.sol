// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

interface ISecurePullPayout {
    function withdrawTo(address payable recipient) external;
}

contract DenialOfServiceAttacker {
    address public immutable owner;

    constructor() {
        owner = msg.sender;
    }

    function rejectOwnWithdrawal(ISecurePullPayout payout) external {
        payout.withdrawTo(payable(address(this)));
    }

    function withdrawFunds() external {
        require(msg.sender == owner, "Not authorized");
        uint256 amount = address(this).balance;
        require(amount > 0, "No funds");

        (bool success,) = payable(owner).call{value: amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {
        revert("Reject ETH");
    }
}
