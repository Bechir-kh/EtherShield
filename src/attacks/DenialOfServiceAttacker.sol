// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

interface ISecurePullPayout {
    function withdrawTo(address payable recipient) external;
}

contract DenialOfServiceAttacker {
    function rejectOwnWithdrawal(ISecurePullPayout payout) external {
        payout.withdrawTo(payable(address(this)));
    }

    receive() external payable {
        revert("Reject ETH");
    }
}
