# foundry-security-lab

A small, dependency-free Foundry lab for four classic smart-contract
vulnerability classes. Each class ships as a pair: an intentionally
vulnerable contract and a fixed version, plus proof-of-concept tests that
exploit the vulnerable one and show the same attack failing against the fix.

> ⚠️ The `Vulnerable*` contracts are deliberately broken. They exist so the
> bugs can be demonstrated and tested. **Do not deploy them.** The `Safe*`
> contracts are minimal teaching fixes, not audited production code.

## What's inside

| Class | Vulnerable | Fixed | Bug in one line |
|---|---|---|---|
| Reentrancy | `VulnerableVault` | `SafeVault` | ETH sent before the balance is zeroed, so `receive()` can re-enter `withdraw()` and drain other depositors. Fix: checks-effects-interactions + reentrancy guard. |
| Missing access control | `VulnerableTreasury` | `SafeTreasury` | `withdrawAll` callable by anyone. Fix: `onlyOwner` on withdrawals and ownership transfer. |
| `tx.origin` authorization | `VulnerableTxOriginWallet` | `SafeWallet` | Auth checks `tx.origin`, so a phishing contract the owner is tricked into calling passes the check. Fix: check `msg.sender`. |
| Unchecked external call | `VulnerablePayout` | `SafePayout` | Low-level `call` return value ignored; a receiver that rejects ETH loses its credit silently. Fix: require the call to succeed so failure reverts and restores the credit. |

Attacker/helper contracts (`ReentrancyAttacker`, `PhishingAttacker`,
`RejectingReceiver`) live next to the contracts they target in `src/`.

## Layout

```
src/
  Reentrancy.sol      VulnerableVault, SafeVault, ReentrancyAttacker
  AccessControl.sol   VulnerableTreasury, SafeTreasury
  TxOrigin.sol        VulnerableTxOriginWallet, SafeWallet, PhishingAttacker
  UncheckedCall.sol   VulnerablePayout, SafePayout, RejectingReceiver
test/
  TestBase.sol        hand-written minimal cheatcode interface (no forge-std)
  Reentrancy.t.sol
  AccessControl.t.sol
  TxOrigin.t.sol
  UncheckedCall.t.sol
  Fuzz.t.sol          property-style fuzz tests
foundry.toml          solc 0.8.24, no external libraries
```

## No external dependencies

There is no `lib/` directory and nothing to `forge install`. The tests use a
minimal cheatcode interface written by hand in `test/TestBase.sol` (only
`prank`, `deal`, `expectRevert`, `assume`), bound to Foundry's cheatcode
address `0x7109709ECfa91a80626fF3989D68f67F5b1DD12D`, plus tiny assertion
helpers that revert on failure.

## Running

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation)
(`forge`). Developed and verified with forge 1.9.0 and solc 0.8.24
(pinned in `foundry.toml`).

```sh
forge test
```

### Actual output

Real output from a local run (gas numbers and timings vary slightly between
runs and machines). Note the compiler warning — it is pointing at the
intentional unchecked-call bug in `VulnerablePayout`:

```
Compiling 10 files with Solc 0.8.24
Solc 0.8.24 finished in 988.37ms
Compiler run successful with warnings:
Warning (9302): Return value of low-level calls not used.
  --> src/UncheckedCall.sol:30:9:
   |
30 |         msg.sender.call{value: amount}("");
   |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Ran 3 tests for test/TxOrigin.t.sol:TxOriginTest
[PASS] test_SafeWalletOwnerDirectTransfer() (gas: 280397)
[PASS] test_TxOriginPhishingDrainsVulnerableWallet() (gas: 457178)
[PASS] test_TxOriginPhishingFailsOnSafeWallet() (gas: 425729)
Suite result: ok. 3 passed; 0 failed; 0 skipped; finished in 6.62ms (6.25ms CPU time)

Ran 3 tests for test/UncheckedCall.t.sol:UncheckedCallTest
[PASS] test_CheckedCallPreservesCredit() (gas: 528298)
[PASS] test_SafePayoutPaysHonestUser() (gas: 305919)
[PASS] test_UncheckedCallLosesPayout() (gas: 519310)
Suite result: ok. 3 passed; 0 failed; 0 skipped; finished in 511.80µs (416.99µs CPU time)

Ran 3 tests for test/Reentrancy.t.sol:ReentrancyTest
[PASS] test_ReentrancyDrainsVulnerableVault() (gas: 615753)
[PASS] test_ReentrancyFailsOnSafeVault() (gas: 643872)
[PASS] test_SafeVaultHonestWithdraw() (gas: 345033)
Suite result: ok. 3 passed; 0 failed; 0 skipped; finished in 8.46ms (8.16ms CPU time)

Ran 3 tests for test/AccessControl.t.sol:AccessControlTest
[PASS] test_SafeTreasuryOnlyOwnerWithdraws() (gas: 375659)
[PASS] test_SafeTreasuryOwnershipTransfer() (gas: 373675)
[PASS] test_StrangerDrainsVulnerableTreasury() (gas: 228977)
Suite result: ok. 3 passed; 0 failed; 0 skipped; finished in 22.83ms (12.03ms CPU time)

Ran 2 tests for test/Fuzz.t.sol:FuzzTest
[PASS] testFuzz_NonOwnerCanNeverWithdraw(address) (runs: 256, μ: 313621, ~: 313697)
[PASS] testFuzz_SafeVaultRoundTripPreservesValue(uint256) (runs: 256, μ: 355457, ~: 355457)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 20.72ms (33.81ms CPU time)

Ran 5 test suites in 23.47ms (59.14ms CPU time): 14 tests passed, 0 failed, 0 skipped (14 total tests)
```

The two fuzz tests (256 runs each by default) check properties rather than
single examples: a `SafeVault` deposit→withdraw round-trip preserves value
for any amount up to 100 ETH, and no non-owner address can ever withdraw
from `SafeTreasury`.

## Limitations

- Educational scope: four textbook bug classes in isolation. Real contracts
  combine these with token standards (ERC-20/721 callbacks, fee-on-transfer,
  rebasing), proxies/upgrades, oracles, and MEV — none of that is covered.
- The `Safe*` contracts are minimal fixes for the demonstrated bug only.
  They have a single EOA-style owner (no multisig/timelock/roles), sparse
  events, no pause, and have not been audited. Do not copy them into
  production as-is.
- Tests run against Foundry's local EVM only; nothing here has been deployed
  to any network, and there are no deployment scripts.
- The hand-written cheatcode interface covers only what these tests use; it
  is not a replacement for forge-std in a larger project.

## License

MIT — see [LICENSE](LICENSE).
