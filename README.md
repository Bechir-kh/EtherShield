# EtherShield

EtherShield is a Foundry-based Ethereum smart-contract security lab. Each
lesson pairs an intentionally vulnerable contract with a mitigation and tests
that demonstrate the exploit and verify the secure behavior.

> **Warning:** Contracts under `src/vulnerable/` are deliberately insecure
> teaching examples. Do not deploy them or reuse them in production.

## Project layout

```text
src/
  attacks/       Helper contracts that exercise attack call paths
  secure/        Mitigated contract examples
  vulnerable/    Intentionally vulnerable contract examples
test/            Foundry tests for exploits and expected secure behavior
script/          Foundry scripts
```

## Lessons

| Vulnerability | Demonstration | Mitigation |
| --- | --- | --- |
| Reentrancy | The attacker reenters a withdrawal before the vulnerable vault updates its balance. | Update state before making an external call (checks-effects-interactions). |
| Access control | An unauthorized caller changes the vault treasury and redirects its funds. | Protect critical settings and separate treasury-manager and withdrawal roles with OpenZeppelin `AccessControl`. |
| `tx.origin` authentication | An owner is induced to call an attacker contract, which then withdraws funds because the vault trusts `tx.origin`. | Authorize using `msg.sender`, so the vault sees and rejects the attacker contract. |
| Signature replay | A valid signed withdrawal is submitted more than once or after its intended lifetime. | Use OpenZeppelin EIP-712/ECDSA helpers, include a nonce and signed deadline, and reject expired signatures. |
| Front-running / MEV | An attacker copies a public bounty claim and gets it included before the original claimant. | Hide the solution in a commit and bind the later reveal to the committer. |
| Denial of Service | A recipient that rejects ETH causes an all-or-nothing batch payout to revert. | Credit recipients individually and let them withdraw (pull payments). |

The corresponding test files are `test/Reentrancy.t.sol`,
`test/AccessControl.t.sol`, `test/TxOrigin.t.sol`, and
`test/SignatureReplay.t.sol`, `test/FrontRunning.t.sol`, and
`test/DenialOfService.t.sol`. The front-running test manually orders a copied
claim before the victim's transaction; it demonstrates transaction-order
effects, not a real mempool or MEV relay. The attacker contracts in
`src/attacks/` are helpers called by these local tests; they do not send
transactions to a live network.

## Run the project

Run these commands from the repository root:

```bash
# Check Solidity formatting
forge fmt --check

# Compile contracts and report bytecode sizes
forge build --sizes

# Run every test
forge test -vvv
```

To run just one lesson, pass its test file to Forge, for example:

```bash
forge test --match-path test/TxOrigin.t.sol -vvv
```

Replace the path with any lesson test file, for example
`test/FrontRunning.t.sol` or `test/DenialOfService.t.sol`.

Foundry creates local build output in `out/` and `cache/`; these directories
are ignored by Git.
