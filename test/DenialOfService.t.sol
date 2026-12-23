// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

import {Test} from "forge-std/Test.sol";
import {DenialOfServiceAttacker, ISecurePullPayout} from "../src/attacks/DenialOfServiceAttacker.sol";
import {SecurePullPayout} from "../src/secure/SecurePullPayout.sol";
import {VulnerableBatchPayout} from "../src/vulnerable/VulnerableBatchPayout.sol";

interface IPayoutDepositor {
    function deposit() external payable;
}

contract DenialOfServiceTest is Test {
    uint256 private constant PAYOUT = 1 ether;

    address payable private alice = payable(makeAddr("alice"));
    address payable private bob = payable(makeAddr("bob"));

    event DistributionCredited(address indexed recipient, uint256 amount);

    function test_RejectingRecipientBlocksVulnerableBatch() public {
        VulnerableBatchPayout payout = new VulnerableBatchPayout();
        DenialOfServiceAttacker attacker = new DenialOfServiceAttacker();
        address payable[] memory recipients = new address payable[](3);
        recipients[0] = alice;
        recipients[1] = payable(address(attacker));
        recipients[2] = bob;

        _deposit(address(payout), 3 * PAYOUT);

        vm.expectRevert(bytes("Payout failed"));
        payout.distribute(recipients, PAYOUT);

        assertEq(alice.balance, 0);
        assertEq(bob.balance, 0);
        assertEq(address(payout).balance, 3 * PAYOUT);
    }

    function test_PullPayoutLetsOtherRecipientsWithdraw() public {
        SecurePullPayout payout = new SecurePullPayout();
        DenialOfServiceAttacker attacker = new DenialOfServiceAttacker();
        address[] memory recipients = new address[](3);
        recipients[0] = alice;
        recipients[1] = address(attacker);
        recipients[2] = bob;

        _deposit(address(payout), 3 * PAYOUT);
        payout.distribute(recipients, PAYOUT);

        vm.prank(alice);
        payout.withdrawTo(alice);

        vm.expectRevert(bytes("Transfer failed"));
        attacker.rejectOwnWithdrawal(ISecurePullPayout(address(payout)));

        vm.prank(bob);
        payout.withdrawTo(bob);

        assertEq(alice.balance, PAYOUT);
        assertEq(bob.balance, PAYOUT);
        assertEq(payout.pendingWithdrawals(address(attacker)), PAYOUT);
        assertEq(address(payout).balance, PAYOUT);
    }

    function test_PullPayoutCannotCreditMoreThanAvailableFunds() public {
        SecurePullPayout payout = new SecurePullPayout();
        address[] memory firstRecipient = new address[](1);
        firstRecipient[0] = alice;
        address[] memory secondRecipient = new address[](1);
        secondRecipient[0] = bob;

        _deposit(address(payout), PAYOUT);
        vm.expectEmit(true, false, false, true, address(payout));
        emit DistributionCredited(alice, PAYOUT);
        payout.distribute(firstRecipient, PAYOUT);

        vm.expectRevert(bytes("Insufficient balance"));
        payout.distribute(secondRecipient, PAYOUT);

        assertEq(payout.totalPendingWithdrawals(), PAYOUT);
        assertEq(payout.pendingWithdrawals(alice), PAYOUT);
        assertEq(payout.pendingWithdrawals(bob), 0);
        assertEq(address(payout).balance, PAYOUT);
    }

    function test_RejectingHelperOwnerCanRecoverForcedEther() public {
        DenialOfServiceAttacker attacker = new DenialOfServiceAttacker();
        vm.deal(address(attacker), PAYOUT);

        vm.expectRevert(bytes("Not authorized"));
        vm.prank(alice);
        attacker.withdrawFunds();

        uint256 ownerBalanceBefore = address(this).balance;
        attacker.withdrawFunds();

        assertEq(address(attacker).balance, 0);
        assertEq(address(this).balance - ownerBalanceBefore, PAYOUT);
    }

    function _deposit(address payout, uint256 amount) private {
        vm.deal(address(this), amount);
        IPayoutDepositor(payout).deposit{value: amount}();
    }

    receive() external payable {}
}
