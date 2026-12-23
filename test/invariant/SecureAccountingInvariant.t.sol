// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

import {StdInvariant} from "forge-std/StdInvariant.sol";
import {Test} from "forge-std/Test.sol";
import {SecurePullPayout} from "../../src/secure/SecurePullPayout.sol";
import {SecureVault} from "../../src/secure/SecureVault.sol";

contract SecureVaultHandler is Test {
    SecureVault public immutable vault;
    uint256 public totalDeposited;
    uint256 public totalWithdrawn;

    address private constant ACTOR_1 = address(0xA11CE);
    address private constant ACTOR_2 = address(0xB0B);
    address private constant ACTOR_3 = address(0xCAFE);

    constructor(SecureVault _vault) {
        vault = _vault;
    }

    function deposit(uint96 rawAmount, uint8 actorSeed) external {
        uint256 amount = bound(uint256(rawAmount), 1, 10 ether);
        address actor = actorAt(actorSeed);

        vm.deal(actor, amount);
        vm.prank(actor);
        vault.deposit{value: amount}();

        totalDeposited += amount;
    }

    function withdraw(uint8 actorSeed) external {
        address actor = actorAt(actorSeed);
        uint256 amount = vault.balances(actor);
        if (amount == 0) return;

        vm.prank(actor);
        vault.withdraw();

        totalWithdrawn += amount;
    }

    function actorAt(uint8 seed) public pure returns (address) {
        uint8 index = seed % 3;
        if (index == 0) return ACTOR_1;
        if (index == 1) return ACTOR_2;
        return ACTOR_3;
    }
}

contract SecurePullPayoutHandler is Test {
    SecurePullPayout public immutable payout;
    uint256 public totalCredited;
    uint256 public totalWithdrawn;

    address private constant RECIPIENT_1 = address(0x1111);
    address private constant RECIPIENT_2 = address(0x2222);
    address private constant RECIPIENT_3 = address(0x3333);
    uint256 private constant INITIAL_FUNDS = 100 ether;

    constructor() {
        payout = new SecurePullPayout();
        vm.deal(address(this), INITIAL_FUNDS);
        payout.deposit{value: INITIAL_FUNDS}();
    }

    function distribute(uint96 rawAmount, uint8 recipientSeed) external {
        uint256 amount = bound(uint256(rawAmount), 1, 10 ether);
        address[] memory recipients = new address[](1);
        recipients[0] = recipientAt(recipientSeed);

        try payout.distribute(recipients, amount) {
            totalCredited += amount;
        } catch Error(string memory reason) {
            require(keccak256(bytes(reason)) == keccak256("Insufficient balance"), "Unexpected payout revert");
        }
    }

    function withdraw(uint8 recipientSeed) external {
        address recipient = recipientAt(recipientSeed);
        uint256 amount = payout.pendingWithdrawals(recipient);
        if (amount == 0) return;

        vm.prank(recipient);
        payout.withdrawTo(payable(recipient));

        totalWithdrawn += amount;
    }

    function recipientAt(uint8 seed) public pure returns (address) {
        uint8 index = seed % 3;
        if (index == 0) return RECIPIENT_1;
        if (index == 1) return RECIPIENT_2;
        return RECIPIENT_3;
    }
}

contract SecureVaultAccountingInvariantTest is StdInvariant, Test {
    SecureVault private vault;
    SecureVaultHandler private handler;

    function setUp() public {
        vault = new SecureVault();
        handler = new SecureVaultHandler(vault);
        targetContract(address(handler));
    }

    function invariant_VaultBalanceEqualsUserBalances() public view {
        uint256 totalUserBalances = vault.balances(handler.actorAt(0)) + vault.balances(handler.actorAt(1))
            + vault.balances(handler.actorAt(2));

        assertEq(address(vault).balance, totalUserBalances);
        assertEq(handler.totalDeposited() - handler.totalWithdrawn(), totalUserBalances);
    }
}

contract SecurePullPayoutAccountingInvariantTest is StdInvariant, Test {
    SecurePullPayoutHandler private handler;
    SecurePullPayout private payout;

    function setUp() public {
        handler = new SecurePullPayoutHandler();
        payout = handler.payout();
        targetContract(address(handler));
    }

    function invariant_PendingCreditsAreFullyBacked() public view {
        uint256 totalPending = payout.pendingWithdrawals(handler.recipientAt(0))
            + payout.pendingWithdrawals(handler.recipientAt(1)) + payout.pendingWithdrawals(handler.recipientAt(2));

        assertEq(payout.totalPendingWithdrawals(), totalPending);
        assertEq(handler.totalCredited() - handler.totalWithdrawn(), totalPending);
        assertGe(address(payout).balance, totalPending);
    }
}
