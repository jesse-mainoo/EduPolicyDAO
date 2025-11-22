# EduPolicyDAO

A decentralized autonomous organization (DAO) smart contract for educational institutions, enabling transparent and democratic decision-making on institutional policies through faculty and administration participation with oracle integration for external data verification.

## Overview

EduPolicyDAO is a Clarity smart contract deployed on the Stacks blockchain that provides a governance framework for educational institutions. The contract allows faculty members and administrators to propose, vote on, and execute policy decisions in a transparent and auditable manner. External oracles can provide verification data to support evidence-based policy decisions.

## Features

- **Role-Based Membership**: Support for faculty, administration, and dual-role members with weighted voting power
- **Proposal Management**: Create, vote on, and finalize policy proposals with configurable voting periods
- **Weighted Voting**: Members with both faculty and administration roles receive double voting power
- **Quorum Requirements**: Configurable quorum percentage to ensure adequate participation
- **Approval Thresholds**: Customizable approval thresholds for passing proposals
- **Oracle Integration**: Authorized oracles can submit verification data for proposals
- **Proposal Categories**: Organize proposals by policy category for better tracking
- **Time-Bounded Voting**: Configurable voting periods between 1 and 30 days
- **Transparent Governance**: All votes and decisions are recorded on-chain for full transparency
- **Execution Control**: Owner-controlled execution of passed proposals

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Version**: 1.0.0

### Governance Parameters

| Parameter | Default Value | Description |
|-----------|--------------|-------------|
| Quorum Percentage | 30% | Minimum participation required for valid proposals |
| Approval Threshold | 51% | Minimum approval percentage for proposals to pass |
| Min Voting Period | 144 blocks (~1 day) | Minimum duration for voting |
| Max Voting Period | 4320 blocks (~30 days) | Maximum duration for voting |

### Member Roles

- **Faculty** (role-faculty: u1): Standard faculty members with 1 vote
- **Administration** (role-administration: u2): Administrative staff with 1 vote
- **Both** (role-both: u3): Dual-role members with 2 votes

### Proposal States

- **Active** (state-active: u1): Proposal is open for voting
- **Passed** (state-passed: u2): Proposal passed but not yet executed
- **Rejected** (state-rejected: u3): Proposal failed to meet requirements
- **Executed** (state-executed: u4): Proposal has been executed

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EduPolicyDAO
```

2. Navigate to the contract directory:
```bash
cd EduPolicyDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Adding Members

Only the contract owner can add members to the DAO:

```clarity
;; Add a faculty member
(contract-call? .EduPolicyDAO add-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Add an administrator
(contract-call? .EduPolicyDAO add-member 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u2)

;; Add a member with both roles
(contract-call? .EduPolicyDAO add-member 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC u3)
```

### Creating a Proposal

Active members can create proposals:

```clarity
(contract-call? .EduPolicyDAO create-proposal
    "Update Academic Integrity Policy"
    u"Revise the academic integrity policy to include guidelines for AI-assisted work and clarify citation requirements for digital resources."
    "Academic Standards"
    u1440  ;; 10-day voting period
)
```

### Voting on Proposals

Active members can vote on proposals during the voting period:

```clarity
;; Vote in favor of proposal #1
(contract-call? .EduPolicyDAO vote u1 true)

;; Vote against proposal #1
(contract-call? .EduPolicyDAO vote u1 false)
```

### Oracle Data Submission

Authorized oracles can submit verification data:

```clarity
;; First, add an oracle (owner only)
(contract-call? .EduPolicyDAO add-oracle
    'ST2NEB84ASENDXKYGJPQW86YXQCEFEX2ZQPG87ND
    "AccreditationDataOracle"
)

;; Oracle submits verification data
(contract-call? .EduPolicyDAO submit-oracle-data
    u1  ;; proposal-id
    u"Accreditation standards reviewed and verified. Policy aligns with regional requirements."
    true  ;; verified
)
```

### Finalizing Proposals

After the voting period ends, proposals can be finalized:

```clarity
(contract-call? .EduPolicyDAO finalize-proposal u1)
```

### Executing Proposals

The contract owner can execute passed proposals:

```clarity
(contract-call? .EduPolicyDAO execute-proposal u1)
```

### Reading Data

Query contract state using read-only functions:

```clarity
;; Get member information
(contract-call? .EduPolicyDAO get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get proposal details
(contract-call? .EduPolicyDAO get-proposal u1)

;; Get proposal status
(contract-call? .EduPolicyDAO get-proposal-status u1)

;; Check if quorum is met
(contract-call? .EduPolicyDAO check-quorum u1)

;; Get governance parameters
(contract-call? .EduPolicyDAO get-governance-params)

;; Get vote details
(contract-call? .EduPolicyDAO get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Member Management

**add-member**
```clarity
(define-public (add-member (member principal) (member-role uint)))
```
Adds a new member to the DAO with a specified role. Only callable by contract owner.

- Parameters:
  - `member`: Principal address of the new member
  - `member-role`: Role type (u1=faculty, u2=administration, u3=both)
- Returns: `(ok true)` on success
- Errors: `err-owner-only`, `err-invalid-role`, `err-member-exists`

**update-member-status**
```clarity
(define-public (update-member-status (member principal) (active bool)))
```
Updates the active status of a member. Only callable by contract owner.

- Parameters:
  - `member`: Principal address of the member
  - `active`: New active status
- Returns: `(ok true)` on success
- Errors: `err-owner-only`, `err-not-authorized`

#### Oracle Management

**add-oracle**
```clarity
(define-public (add-oracle (oracle principal) (oracle-name (string-ascii 50))))
```
Authorizes an oracle to submit verification data. Only callable by contract owner.

- Parameters:
  - `oracle`: Principal address of the oracle
  - `oracle-name`: Name identifier for the oracle
- Returns: `(ok true)` on success
- Errors: `err-owner-only`

**revoke-oracle**
```clarity
(define-public (revoke-oracle (oracle principal)))
```
Removes authorization from an oracle. Only callable by contract owner.

- Parameters:
  - `oracle`: Principal address of the oracle
- Returns: `(ok true)` on success
- Errors: `err-owner-only`

#### Proposal Management

**create-proposal**
```clarity
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (policy-category (string-ascii 50))
    (voting-period uint)))
```
Creates a new policy proposal. Only callable by active members.

- Parameters:
  - `title`: Proposal title (max 100 characters)
  - `description`: Proposal description (max 500 characters)
  - `policy-category`: Category classification (max 50 characters)
  - `voting-period`: Duration in blocks (144-4320)
- Returns: `(ok proposal-id)` on success
- Errors: `err-not-authorized`, `err-invalid-proposal`

**vote**
```clarity
(define-public (vote (proposal-id uint) (vote-for bool)))
```
Casts a vote on an active proposal. Only callable by active members who haven't already voted.

- Parameters:
  - `proposal-id`: ID of the proposal
  - `vote-for`: true for approval, false for rejection
- Returns: `(ok true)` on success
- Errors: `err-invalid-proposal`, `err-not-authorized`, `err-proposal-not-active`, `err-proposal-expired`, `err-already-voted`

**submit-oracle-data**
```clarity
(define-public (submit-oracle-data
    (proposal-id uint)
    (data (string-utf8 200))
    (verified bool)))
```
Submits verification data for a proposal. Only callable by authorized oracles.

- Parameters:
  - `proposal-id`: ID of the proposal
  - `data`: Verification data (max 200 characters)
  - `verified`: Verification status
- Returns: `(ok true)` on success
- Errors: `err-invalid-proposal`, `err-oracle-not-authorized`

**finalize-proposal**
```clarity
(define-public (finalize-proposal (proposal-id uint)))
```
Finalizes a proposal after the voting period ends. Determines pass/fail based on quorum and approval threshold.

- Parameters:
  - `proposal-id`: ID of the proposal
- Returns: `(ok {status: string, votes-for: uint, votes-against: uint})` on success
- Errors: `err-invalid-proposal`, `err-proposal-not-active`, `err-quorum-not-met`

**execute-proposal**
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes a passed proposal. Only callable by contract owner.

- Parameters:
  - `proposal-id`: ID of the proposal
- Returns: `(ok true)` on success
- Errors: `err-owner-only`, `err-invalid-proposal`, `err-proposal-not-active`

#### Governance Updates

**update-quorum**
```clarity
(define-public (update-quorum (new-quorum uint)))
```
Updates the quorum percentage requirement. Only callable by contract owner.

- Parameters:
  - `new-quorum`: New quorum percentage (0-100)
- Returns: `(ok true)` on success
- Errors: `err-owner-only`, `err-invalid-proposal`

**update-threshold**
```clarity
(define-public (update-threshold (new-threshold uint)))
```
Updates the approval threshold percentage. Only callable by contract owner.

- Parameters:
  - `new-threshold`: New threshold percentage (0-100)
- Returns: `(ok true)` on success
- Errors: `err-owner-only`, `err-invalid-proposal`

### Read-Only Functions

**get-member**
```clarity
(define-read-only (get-member (member principal)))
```
Returns member information including role, active status, and join date.

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Returns complete proposal details.

**get-vote**
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Returns vote details for a specific voter on a proposal.

**get-oracle**
```clarity
(define-read-only (get-oracle (oracle principal)))
```
Returns oracle authorization status and details.

**get-oracle-submission**
```clarity
(define-read-only (get-oracle-submission (proposal-id uint) (oracle principal)))
```
Returns oracle submission data for a specific proposal.

**get-governance-params**
```clarity
(define-read-only (get-governance-params))
```
Returns current governance parameters including quorum, threshold, total members, and proposal count.

**check-quorum**
```clarity
(define-read-only (check-quorum (proposal-id uint)))
```
Checks if a proposal has reached the required quorum.

**get-proposal-status**
```clarity
(define-read-only (get-proposal-status (proposal-id uint)))
```
Returns comprehensive proposal status including vote counts, percentages, and activity status.

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `EduPolicyDAO_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and update mainnet settings in `EduPolicyDAO_contract/settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify contract deployment on a Stacks explorer

### Post-Deployment Steps

1. **Add Initial Members**: Use `add-member` to register faculty and administration members
2. **Configure Oracles**: Add authorized oracles using `add-oracle` if needed
3. **Adjust Parameters**: Update quorum and threshold if default values don't suit your institution
4. **Test Workflow**: Create a test proposal to verify the complete voting workflow
5. **Document Contract Address**: Record the deployed contract address for frontend integration

## Security Notes

### Access Control

- **Owner-Only Functions**: The following functions are restricted to the contract owner:
  - `add-member`
  - `update-member-status`
  - `add-oracle`
  - `revoke-oracle`
  - `execute-proposal`
  - `update-quorum`
  - `update-threshold`

- **Member-Only Functions**: Active members can:
  - Create proposals
  - Vote on proposals

- **Oracle-Only Functions**: Authorized oracles can:
  - Submit verification data

### Security Considerations

1. **Contract Owner**: The contract owner has significant control. Ensure the owner address is secured with multi-signature or hardware wallet protection.

2. **Member Management**: Carefully vet members before adding them to the DAO. Inactive members can be disabled using `update-member-status`.

3. **Oracle Trust**: Only authorize oracles from trusted sources. Oracle data influences decision-making and should be reliable.

4. **Voting Periods**: Setting appropriate voting periods (minimum 1 day) prevents rushed decisions and allows adequate participation time.

5. **Quorum Requirements**: The default 30% quorum prevents decisions being made by a small minority. Adjust based on your institution's needs.

6. **Double Voting Prevention**: The contract prevents members from voting multiple times on the same proposal.

7. **Proposal Finalization**: Proposals can only be finalized after the voting period ends, ensuring fair participation.

8. **Immutability**: Once deployed, the contract logic cannot be changed. Thoroughly test before mainnet deployment.

9. **Oracle Data**: Oracle submissions are recorded on-chain but don't automatically block proposal execution. Review oracle data before executing proposals.

10. **Execution Control**: Passed proposals require explicit execution by the owner, providing a final review opportunity.

### Best Practices

- Regularly review member lists and remove inactive members
- Use descriptive proposal titles and categories for easy tracking
- Document all governance parameter changes
- Maintain transparency by sharing proposal IDs and details with stakeholders
- Consider implementing a multi-sig wallet as the contract owner
- Test all functionality on testnet before mainnet deployment
- Monitor proposal activity and participation rates
- Establish clear policies for oracle authorization and data verification

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Function can only be called by contract owner |
| u101 | err-not-authorized | Caller is not an active member |
| u102 | err-invalid-proposal | Invalid proposal ID or parameters |
| u103 | err-proposal-not-active | Proposal is not in active state |
| u104 | err-already-voted | Member has already voted on this proposal |
| u105 | err-proposal-expired | Voting period has ended |
| u106 | err-quorum-not-met | Proposal did not meet quorum requirements |
| u107 | err-oracle-not-authorized | Oracle is not authorized |
| u108 | err-invalid-role | Invalid member role specified |
| u109 | err-member-exists | Member already exists in the DAO |

## Contributing

Contributions to improve the contract or documentation are welcome. Please ensure all changes are thoroughly tested and maintain backward compatibility where possible.

## License

This project is provided as-is for educational institutions to implement transparent governance systems.

## Support

For questions or issues, please open an issue in the repository or contact the development team.
