# DelegateChain

A decentralized shareholder participation protocol built on the Stacks blockchain, enabling remote governance through tokenized voting rights with advanced delegation capabilities.

## Overview

DelegateChain provides a comprehensive smart contract solution for shareholder governance, allowing token holders to participate in organizational decision-making through a transparent, blockchain-based voting system. The protocol supports direct voting, vote delegation, and proposal management with built-in security mechanisms.

## Features

- **Tokenized Voting Rights**: Fungible voting tokens represent shareholder participation rights
- **Delegation System**: Shareholders can delegate their voting power to trusted representatives
- **Proposal Management**: Create, vote on, execute, and cancel governance proposals
- **Transparent Voting**: All votes are recorded on-chain with complete transparency
- **Weighted Voting**: Vote weight is proportional to token holdings
- **Time-Bound Proposals**: Proposals have configurable voting periods with start and end blocks
- **Execution Control**: Proposals can only be executed after the voting period if they pass
- **Access Control**: Owner-only functions for token issuance and administrative actions
- **Vote Tracking**: Prevents double voting and tracks individual vote history

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Token Standard**: Fungible Token (FT)
- **Epoch**: Latest

### Contract Architecture

The contract implements several key components:

1. **Voting Token**: A fungible token representing voting rights
2. **Delegation Registry**: Maps delegators to their chosen delegates
3. **Proposal Storage**: Stores all proposal metadata and voting results
4. **Vote Records**: Tracks individual votes with weights and choices

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DelegateChain
```

2. Navigate to the contract directory:
```bash
cd DelegateChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Issuing Voting Tokens

The contract owner can issue voting tokens to shareholders:

```clarity
(contract-call? .DelegateChain issue-voting-tokens 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1000)
```

### Delegating Voting Power

Shareholders can delegate their voting power to another address:

```clarity
(contract-call? .DelegateChain delegate-voting-power 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Creating a Proposal

Any token holder can create a proposal:

```clarity
(contract-call? .DelegateChain create-proposal
    "Increase Treasury Allocation"
    "Proposal to increase treasury allocation by 10% for Q2 operations"
    u1440) ;; Duration in blocks (approximately 10 days)
```

### Voting on a Proposal

Token holders vote with their full voting power:

```clarity
;; Vote in favor (true)
(contract-call? .DelegateChain vote u1 true)

;; Vote against (false)
(contract-call? .DelegateChain vote u1 false)
```

### Executing a Proposal

After the voting period ends, passed proposals can be executed:

```clarity
(contract-call? .DelegateChain execute-proposal u1)
```

### Revoking Delegation

Shareholders can reclaim their delegated voting power:

```clarity
(contract-call? .DelegateChain revoke-delegation)
```

## Contract Functions Documentation

### Public Functions

#### `issue-voting-tokens`
```clarity
(issue-voting-tokens (recipient principal) (amount uint))
```
Issues new voting tokens to a shareholder. Owner-only function.

**Parameters:**
- `recipient`: Address to receive tokens
- `amount`: Number of tokens to issue

**Returns:** `(response uint uint)` - Amount of tokens issued or error code

---

#### `delegate-voting-power`
```clarity
(delegate-voting-power (delegate principal))
```
Delegates the caller's voting power to another shareholder.

**Parameters:**
- `delegate`: Address to receive delegated voting power

**Returns:** `(response bool uint)` - Success status or error code

**Notes:**
- Cannot delegate to yourself
- Must have voting tokens to delegate
- Delegated tokens cannot be used for voting by delegator

---

#### `revoke-delegation`
```clarity
(revoke-delegation)
```
Revokes any active delegation and reclaims voting power.

**Returns:** `(response bool uint)` - Success status or error code

---

#### `create-proposal`
```clarity
(create-proposal (title (string-ascii 256)) (description (string-ascii 1024)) (duration uint))
```
Creates a new governance proposal.

**Parameters:**
- `title`: Proposal title (max 256 characters)
- `description`: Detailed description (max 1024 characters)
- `duration`: Voting period duration in blocks

**Returns:** `(response uint uint)` - Proposal ID or error code

**Requirements:**
- Caller must have voting power

---

#### `vote`
```clarity
(vote (proposal-id uint) (vote-for bool))
```
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-for`: true for approval, false for rejection

**Returns:** `(response bool uint)` - Success status or error code

**Requirements:**
- Proposal must be active and within voting period
- Caller must have voting power
- Cannot vote twice on the same proposal

---

#### `execute-proposal`
```clarity
(execute-proposal (proposal-id uint))
```
Executes a passed proposal after the voting period ends.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(response bool uint)` - Success status or error code

**Requirements:**
- Proposal must be active and not already executed
- Voting period must have ended
- Votes for must exceed votes against

---

#### `cancel-proposal`
```clarity
(cancel-proposal (proposal-id uint))
```
Cancels an active proposal. Only the proposer or contract owner can cancel.

**Parameters:**
- `proposal-id`: ID of the proposal to cancel

**Returns:** `(response bool uint)` - Success status or error code

---

#### `transfer`
```clarity
(transfer (amount uint) (sender principal) (recipient principal))
```
Transfers voting tokens between addresses.

**Parameters:**
- `amount`: Number of tokens to transfer
- `sender`: Source address (must be tx-sender)
- `recipient`: Destination address

**Returns:** `(response bool uint)` - Success status or error code

---

### Read-Only Functions

#### `get-voting-power`
```clarity
(get-voting-power (account principal))
```
Returns the current voting power of an account (0 if delegated).

---

#### `get-total-voting-tokens`
```clarity
(get-total-voting-tokens)
```
Returns the total supply of voting tokens.

---

#### `get-proposal`
```clarity
(get-proposal (proposal-id uint))
```
Returns full details of a proposal.

---

#### `get-proposal-count`
```clarity
(get-proposal-count)
```
Returns the total number of proposals created.

---

#### `has-voted`
```clarity
(has-voted (proposal-id uint) (voter principal))
```
Checks if an address has voted on a specific proposal.

---

#### `get-vote`
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Returns vote details for a specific voter on a proposal.

---

#### `get-delegation`
```clarity
(get-delegation (delegator principal))
```
Returns the current delegate for an address, if any.

---

#### `get-shareholder-balance`
```clarity
(get-shareholder-balance (account principal))
```
Returns the token balance tracked in the shareholder registry.

---

#### `get-token-balance`
```clarity
(get-token-balance (account principal))
```
Returns the fungible token balance for an account.

---

#### `is-proposal-active`
```clarity
(is-proposal-active (proposal-id uint))
```
Checks if a proposal is currently active and within its voting period.

---

#### `get-proposal-results`
```clarity
(get-proposal-results (proposal-id uint))
```
Returns voting results including votes for, against, total votes, pass status, and execution status.

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | Caller not authorized for this action |
| u102 | err-proposal-not-found | Proposal ID does not exist |
| u103 | err-proposal-expired | Proposal voting period has ended |
| u104 | err-proposal-not-active | Proposal is not active |
| u105 | err-already-voted | Voter has already cast a vote on this proposal |
| u106 | err-insufficient-tokens | Insufficient voting tokens |
| u107 | err-invalid-delegation | Invalid delegation attempt |
| u108 | err-proposal-already-executed | Proposal has already been executed |
| u109 | err-proposal-not-passed | Proposal did not receive majority support |
| u110 | err-invalid-amount | Invalid token amount (must be > 0) |

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `DelegateChain_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `DelegateChain_contract/settings/Mainnet.toml`

2. Review and audit the contract thoroughly

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify the contract on a Stacks explorer

### Post-Deployment Steps

1. Issue initial voting tokens to shareholders
2. Test proposal creation and voting
3. Monitor contract events and transactions
4. Set up governance procedures and documentation

## Security Notes

### Best Practices

1. **Token Issuance**: Only the contract owner can issue tokens. Ensure the owner key is securely stored using hardware wallets or multi-signature setups.

2. **Delegation Security**:
   - Users who delegate lose their voting power until they revoke the delegation
   - Carefully choose trusted delegates
   - Regularly review active delegations

3. **Proposal Execution**:
   - The current contract has a placeholder execution function
   - Extend the `execute-proposal` function with specific governance actions
   - Implement additional validation for high-impact proposals

4. **Double Voting Prevention**: The contract prevents double voting, but users should verify their vote was recorded correctly using `has-voted` and `get-vote` functions.

5. **Time-Based Logic**: Proposal voting periods are based on block height. Consider network block time variations when setting durations.

### Known Limitations

1. **Delegation Recursion**: The current implementation does not support delegation chains (A delegates to B who delegates to C). Only direct delegation is supported.

2. **Vote Withdrawal**: Once cast, votes cannot be changed or withdrawn. Users should carefully consider their votes.

3. **Proposal Execution**: The execution logic is a placeholder and should be extended based on specific governance requirements.

4. **Quorum Requirements**: The contract does not enforce minimum participation requirements. Consider adding quorum checks for critical proposals.

### Audit Recommendations

Before mainnet deployment:

- Conduct a professional smart contract security audit
- Perform extensive testing on testnet with multiple participants
- Review all edge cases for delegation and voting scenarios
- Test proposal execution with various governance actions
- Verify gas costs for all operations
- Test with maximum data limits (longest titles/descriptions)

## Development

### Running Tests

```bash
cd DelegateChain_contract
clarinet test
```

### Console Testing

Launch the Clarinet console for interactive testing:

```bash
clarinet console
```

Example console commands:
```clarity
;; Issue tokens
(contract-call? .DelegateChain issue-voting-tokens tx-sender u1000)

;; Check balance
(contract-call? .DelegateChain get-token-balance tx-sender)

;; Create proposal
(contract-call? .DelegateChain create-proposal "Test Proposal" "Testing the proposal system" u100)
```

### Project Structure

```
DelegateChain/
├── README.md
└── DelegateChain_contract/
    ├── contracts/
    │   └── DelegateChain.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    ├── Clarinet.toml
    └── package.json
```

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and development purposes. Review the license file for specific terms.

## Support

For issues, questions, or contributions:
- Open an issue in the repository
- Review existing documentation
- Check Clarity language documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging the security and decentralization of Bitcoin.
