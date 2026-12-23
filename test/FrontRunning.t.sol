// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

import {Test} from "forge-std/Test.sol";
import {
    FrontRunningAttacker,
    ISecureCommitRevealBounty,
    IVulnerableFrontRunningBounty
} from "../src/attacks/FrontRunningAttacker.sol";
import {SecureCommitRevealBounty} from "../src/secure/SecureCommitRevealBounty.sol";
import {VulnerableFrontRunningBounty} from "../src/vulnerable/VulnerableFrontRunningBounty.sol";

interface IBountyFunder {
    function fund() external payable;
}

contract FrontRunningTest is Test {
    uint256 private constant PRIZE = 1 ether;
    bytes32 private constant SOLUTION = keccak256("secret answer");
    bytes32 private constant SALT = keccak256("private salt");

    address payable private victim = payable(makeAddr("victim"));

    function test_FrontRunnerCopiesClaimAndWinsVulnerableBounty() public {
        VulnerableFrontRunningBounty bounty = new VulnerableFrontRunningBounty(keccak256(abi.encode(SOLUTION)));
        FrontRunningAttacker attacker = new FrontRunningAttacker();

        _fund(address(bounty));
        attacker.frontRun(IVulnerableFrontRunningBounty(address(bounty)), SOLUTION);

        vm.expectRevert(bytes("Already claimed"));
        vm.prank(victim);
        bounty.claim(SOLUTION);

        assertEq(address(attacker).balance, PRIZE);
        assertEq(victim.balance, 0);
        assertTrue(bounty.claimed());

        vm.expectRevert(bytes("Not authorized"));
        vm.prank(victim);
        attacker.withdrawFunds();

        uint256 ownerBalanceBefore = address(this).balance;
        attacker.withdrawFunds();

        assertEq(address(attacker).balance, 0);
        assertEq(address(this).balance - ownerBalanceBefore, PRIZE);
    }

    function test_CommitRevealRejectsCopiedRevealAndPaysCommitter() public {
        uint64 revealAfterBlock = uint64(block.number + 1);
        SecureCommitRevealBounty bounty =
            new SecureCommitRevealBounty(keccak256(abi.encode(SOLUTION)), revealAfterBlock);
        FrontRunningAttacker attacker = new FrontRunningAttacker();

        _fund(address(bounty));
        bytes32 commitment = keccak256(abi.encode(victim, SOLUTION, SALT));

        vm.prank(victim);
        bounty.commit(commitment);
        vm.roll(revealAfterBlock);

        vm.expectRevert(bytes("Invalid commitment"));
        attacker.copyReveal(ISecureCommitRevealBounty(address(bounty)), SOLUTION, SALT);

        vm.prank(victim);
        bounty.reveal(SOLUTION, SALT);

        assertEq(victim.balance, PRIZE);
        assertEq(address(attacker).balance, 0);
        assertTrue(bounty.claimed());
    }

    function _fund(address bounty) private {
        vm.deal(address(this), PRIZE);
        IBountyFunder(bounty).fund{value: PRIZE}();
    }

    receive() external payable {}
}
