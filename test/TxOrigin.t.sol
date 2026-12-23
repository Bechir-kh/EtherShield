// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

import {Test} from "forge-std/Test.sol";
import {ITxOriginVault, TxOriginAttacker} from "../src/attacks/TxOriginAttacker.sol";
import {SecureTxOrigin} from "../src/secure/SecureTxOrigin.sol";
import {VulnerableTxOrigin} from "../src/vulnerable/VulnerableTxOrigin.sol";

contract TxOriginTest is Test {
    address private owner = makeAddr("owner");
    address private victim = makeAddr("victim");

    function test_TxOriginAttackStealsFromVulnerableVault() public {
        vm.prank(owner);
        VulnerableTxOrigin vault = new VulnerableTxOrigin();

        TxOriginAttacker attacker = new TxOriginAttacker(ITxOriginVault(address(vault)));

        vm.deal(victim, 10 ether);
        vm.prank(victim);
        vault.deposit{value: 10 ether}();

        uint256 ownerBalanceBefore = owner.balance;

        vm.prank(owner, owner);
        attacker.attack();

        assertEq(address(vault).balance, 0);
        assertEq(address(attacker).balance, 10 ether);
        assertEq(owner.balance, ownerBalanceBefore);

        vm.expectRevert(bytes("Not authorized"));
        vm.prank(victim);
        attacker.withdrawFunds();

        uint256 helperOwnerBalanceBefore = address(this).balance;
        attacker.withdrawFunds();

        assertEq(address(attacker).balance, 0);
        assertEq(address(this).balance - helperOwnerBalanceBefore, 10 ether);
    }

    function test_TxOriginAttackFailsOnSecureVault() public {
        vm.prank(owner);
        SecureTxOrigin vault = new SecureTxOrigin();

        TxOriginAttacker attacker = new TxOriginAttacker(ITxOriginVault(address(vault)));

        vm.deal(victim, 10 ether);
        vm.prank(victim);
        vault.deposit{value: 10 ether}();

        vm.expectRevert(bytes("Not authorized"));
        vm.prank(owner, owner);
        attacker.attack();

        assertEq(address(vault).balance, 10 ether);
        assertEq(address(attacker).balance, 0);
    }

    function test_OwnerCanWithdrawFromSecureVault() public {
        vm.prank(owner);
        SecureTxOrigin vault = new SecureTxOrigin();

        vm.deal(victim, 10 ether);
        vm.prank(victim);
        vault.deposit{value: 10 ether}();

        uint256 ownerBalanceBefore = owner.balance;

        vm.prank(owner);
        vault.withdrawAll();

        assertEq(address(vault).balance, 0);
        assertEq(owner.balance - ownerBalanceBefore, 10 ether);
    }

    receive() external payable {}
}
