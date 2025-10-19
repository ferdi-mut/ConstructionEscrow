# ConstructionEscrow

A multi-signature wallet smart contract for construction projects requiring approval from contractor, client, and architect for milestone-based payments and fund releases.

## Overview

ConstructionEscrow is a trustless escrow system built on the Stacks blockchain using Clarity smart contracts. It provides a secure and transparent mechanism for managing construction project payments by requiring consensus from all three key stakeholders: the contractor, client, and architect. This ensures that funds are only released when all parties agree that milestone deliverables have been satisfactorily completed.

## Features

- **Multi-Signature Authorization**: Requires approval from contractor, client, and architect for milestone payments
- **Milestone-Based Payments**: Create and track project milestones with specific payment amounts
- **Secure Fund Management**: Client deposits funds into a secure escrow contract
- **Transparent Approval Process**: All parties can independently approve milestones
- **Automated Payment Release**: Funds automatically release to contractor when all approvals are obtained
- **Role-Based Access Control**: Distinct permissions for contract owner, contractor, client, and architect
- **Immutable Audit Trail**: All transactions and approvals recorded on the blockchain

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Contract Version**: 1.0.0
- **Token Standard**: STX (native Stacks token)

### Contract Architecture

The contract maintains the following key data structures:

- **Project State**: Tracks initialization status and participant addresses
- **Milestones Map**: Stores milestone details including description, amount, approvals, and payment status
- **Balance Tracking**: Monitors total escrow amount and contract balance

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-authorized | Caller is not an authorized participant |
| u102 | err-already-initialized | Project has already been initialized |
| u103 | err-not-initialized | Project has not been initialized |
| u104 | err-milestone-not-found | Specified milestone does not exist |
| u105 | err-milestone-already-approved | Milestone has already been approved by this party |
| u106 | err-milestone-already-paid | Milestone payment has already been released |
| u107 | err-insufficient-funds | Contract has insufficient funds for payment |
| u108 | err-invalid-amount | Amount must be greater than zero |
| u109 | err-already-approved | Party has already approved this milestone |
| u110 | err-not-all-approved | All three parties must approve before payment release |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v16 or higher) - For running tests
- [Stacks Wallet](https://www.hiro.so/wallet) - For interacting with deployed contract

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ConstructionEscrow
```

2. Install dependencies:
```bash
cd ConstructionEscrow_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage and cost analysis:
```bash
npm run test:report
```

5. Watch mode for continuous testing:
```bash
npm run test:watch
```

## Usage Examples

### 1. Initialize Project

The contract owner must first initialize the project with the addresses of all three parties:

```clarity
(contract-call? .ConstructionEscrow initialize-project
    'ST1CONTRACTOR-ADDRESS
    'ST1CLIENT-ADDRESS
    'ST1ARCHITECT-ADDRESS
)
```

### 2. Deposit Funds (Client)

The client deposits STX into the escrow contract:

```clarity
(contract-call? .ConstructionEscrow deposit-funds u1000000) ;; 1 STX = 1,000,000 micro-STX
```

### 3. Create Milestone

Any authorized party can create a new milestone:

```clarity
(contract-call? .ConstructionEscrow create-milestone
    "Foundation and site preparation"
    u500000
)
;; Returns: (ok u0) - milestone ID is 0
```

### 4. Approve Milestone

Each party approves the milestone independently:

**Contractor:**
```clarity
(contract-call? .ConstructionEscrow contractor-approve u0)
```

**Client:**
```clarity
(contract-call? .ConstructionEscrow client-approve u0)
```

**Architect:**
```clarity
(contract-call? .ConstructionEscrow architect-approve u0)
```

### 5. Release Payment

Once all three parties have approved, any authorized party can trigger payment release:

```clarity
(contract-call? .ConstructionEscrow release-payment u0)
;; Transfers funds to contractor
```

### 6. Query Project Information

Read-only functions to check project state:

```clarity
;; Get project details
(contract-call? .ConstructionEscrow get-project-info)

;; Get milestone details
(contract-call? .ConstructionEscrow get-milestone u0)

;; Check contract balance
(contract-call? .ConstructionEscrow get-contract-balance)

;; Get total milestone count
(contract-call? .ConstructionEscrow get-milestone-count)

;; Check if milestone is fully approved
(contract-call? .ConstructionEscrow is-milestone-approved u0)
```

## Contract Functions Documentation

### Public Functions

#### `initialize-project`
```clarity
(define-public (initialize-project
    (contractor-address principal)
    (client-address principal)
    (architect-address principal))
)
```
- **Access**: Contract owner only
- **Purpose**: Initialize the project with participant addresses
- **Parameters**:
  - `contractor-address`: Principal address of the contractor
  - `client-address`: Principal address of the client
  - `architect-address`: Principal address of the architect
- **Returns**: `(ok true)` on success
- **Errors**: `err-owner-only`, `err-already-initialized`

#### `deposit-funds`
```clarity
(define-public (deposit-funds (amount uint)))
```
- **Access**: Client only
- **Purpose**: Deposit STX into the escrow contract
- **Parameters**:
  - `amount`: Amount of micro-STX to deposit
- **Returns**: `(ok amount)` on success
- **Errors**: `err-not-initialized`, `err-not-authorized`, `err-invalid-amount`

#### `create-milestone`
```clarity
(define-public (create-milestone
    (description (string-ascii 256))
    (amount uint))
)
```
- **Access**: Contractor, client, or architect
- **Purpose**: Create a new project milestone
- **Parameters**:
  - `description`: ASCII description of the milestone (max 256 chars)
  - `amount`: Payment amount in micro-STX for this milestone
- **Returns**: `(ok milestone-id)` with the new milestone ID
- **Errors**: `err-not-initialized`, `err-not-authorized`, `err-invalid-amount`

#### `contractor-approve`
```clarity
(define-public (contractor-approve (milestone-id uint)))
```
- **Access**: Contractor only
- **Purpose**: Contractor approves a milestone completion
- **Parameters**:
  - `milestone-id`: ID of the milestone to approve
- **Returns**: `(ok true)` on success
- **Errors**: `err-not-initialized`, `err-not-authorized`, `err-milestone-not-found`, `err-milestone-already-paid`, `err-already-approved`

#### `client-approve`
```clarity
(define-public (client-approve (milestone-id uint)))
```
- **Access**: Client only
- **Purpose**: Client approves a milestone completion
- **Parameters**:
  - `milestone-id`: ID of the milestone to approve
- **Returns**: `(ok true)` on success
- **Errors**: `err-not-initialized`, `err-not-authorized`, `err-milestone-not-found`, `err-milestone-already-paid`, `err-already-approved`

#### `architect-approve`
```clarity
(define-public (architect-approve (milestone-id uint)))
```
- **Access**: Architect only
- **Purpose**: Architect approves a milestone completion
- **Parameters**:
  - `milestone-id`: ID of the milestone to approve
- **Returns**: `(ok true)` on success
- **Errors**: `err-not-initialized`, `err-not-authorized`, `err-milestone-not-found`, `err-milestone-already-paid`, `err-already-approved`

#### `release-payment`
```clarity
(define-public (release-payment (milestone-id uint)))
```
- **Access**: Contractor, client, or architect
- **Purpose**: Release payment for a fully approved milestone
- **Parameters**:
  - `milestone-id`: ID of the milestone to pay
- **Returns**: `(ok payment-amount)` on success
- **Errors**: `err-not-initialized`, `err-not-authorized`, `err-milestone-not-found`, `err-milestone-already-paid`, `err-not-all-approved`, `err-insufficient-funds`

### Read-Only Functions

#### `get-project-info`
```clarity
(define-read-only (get-project-info))
```
Returns project configuration including initialization status, participant addresses, and total escrow amount.

#### `get-milestone`
```clarity
(define-read-only (get-milestone (milestone-id uint)))
```
Returns detailed information about a specific milestone including description, amount, approval status, and payment status.

#### `get-contract-balance`
```clarity
(define-read-only (get-contract-balance))
```
Returns the current STX balance held by the contract.

#### `get-milestone-count`
```clarity
(define-read-only (get-milestone-count))
```
Returns the total number of milestones created.

#### `is-milestone-approved`
```clarity
(define-read-only (is-milestone-approved (milestone-id uint)))
```
Returns whether all three parties have approved the specified milestone.

## Deployment Guide

### Local Development (Clarinet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your `Clarinet.toml` file with testnet settings.

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet).

### Mainnet Deployment

1. Ensure thorough testing on testnet.

2. Update deployment configuration for mainnet.

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Important: Ensure you have sufficient STX for deployment fees.

## Security Notes

### Security Features

- **Multi-Signature Protection**: No single party can unilaterally release funds
- **Immutable Records**: All transactions permanently recorded on blockchain
- **Role-Based Access**: Functions restricted to appropriate participants
- **Payment Protection**: Milestones cannot be paid twice
- **Balance Verification**: Contract validates sufficient funds before payment

### Security Considerations

1. **Initialization Security**: Only contract owner can initialize the project. Ensure the owner address is secure and trusted.

2. **Address Verification**: Carefully verify all participant addresses during initialization. Incorrect addresses cannot be changed.

3. **Fund Management**: Client should only deposit funds after verifying correct initialization and participant addresses.

4. **Milestone Approval**: All parties should independently verify milestone completion before approval. Approvals cannot be revoked.

5. **Payment Release**: Any authorized party can trigger payment release once all approvals obtained. Coordinate communication to avoid duplicate transaction attempts.

6. **No Emergency Withdrawal**: Current version does not include emergency withdrawal mechanism. Consider project requirements carefully.

### Best Practices

- **Test Thoroughly**: Use testnet for complete workflow testing before mainnet deployment
- **Document Milestones**: Maintain off-chain records linking milestone IDs to project deliverables
- **Regular Monitoring**: Monitor contract balance and milestone status throughout project
- **Clear Communication**: Establish clear criteria for milestone approval among all parties
- **Gradual Funding**: Consider depositing funds incrementally rather than all upfront
- **External Verification**: Consider using the architect role for independent technical verification

### Known Limitations

1. **No Refund Mechanism**: Contract does not support returning funds to client if project is cancelled
2. **No Approval Revocation**: Once approved, a party cannot revoke their approval
3. **No Address Changes**: Participant addresses cannot be changed after initialization
4. **No Emergency Access**: No override mechanism for dispute resolution
5. **Single Contractor**: Contract supports only one contractor recipient

### Audit Status

This contract has not undergone a formal security audit. Users should:
- Conduct their own security review
- Consider professional audit for high-value projects
- Test extensively on testnet before mainnet use
- Start with smaller projects to validate functionality

## Development

### Project Structure

```
ConstructionEscrow/
├── ConstructionEscrow_contract/
│   ├── contracts/
│   │   └── ConstructionEscrow.clar
│   ├── tests/
│   ├── package.json
│   └── tsconfig.json
└── README.md
```

### Testing

The project uses Vitest with Clarinet SDK for testing:

```bash
# Run all tests
npm test

# Run tests with coverage
npm run test:report

# Watch mode
npm run test:watch
```

## License

ISC

## Contributing

Contributions are welcome! Please ensure:
- All tests pass
- Code follows Clarity best practices
- Documentation is updated for any changes
- Security implications are considered

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language and Clarinet development tools.
