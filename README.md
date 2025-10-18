# Carbon Audit

A smart contract system for automating carbon credit verification and third-party audit processes on the Stacks blockchain using Clarity.

## Overview

The Carbon Audit smart contract provides a comprehensive framework for managing carbon credits through a transparent, blockchain-based verification system. It enables issuers to create carbon credits, certified auditors to review and validate them, and contract administrators to finalize verification decisions. The system maintains complete audit trails and enforces strict status transitions to ensure the integrity of carbon credit data.

## Features

- **Carbon Credit Issuance**: Project owners can issue carbon credits with detailed metadata including project name, CO2 amount, and supporting documentation
- **Auditor Certification System**: Contract owner can register and manage certified third-party auditors
- **Multi-Stage Audit Process**: Credits progress through defined states (pending, under audit, verified, rejected, retired)
- **Comprehensive Audit Records**: Each audit includes date, result, notes, and evidence URI for full transparency
- **Credit Retirement**: Verified credits can be retired by their issuers to prevent double-counting
- **Audit History Tracking**: Maintains complete audit trails for each carbon credit (up to 20 audits per credit)
- **Status Validation**: Enforces proper state transitions to maintain data integrity
- **Read-Only Query Functions**: Public access to credit and auditor information

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Data Structures

#### Carbon Credits
- **credit-id**: Unique identifier (uint)
- **issuer**: Principal address of the credit issuer
- **project-name**: ASCII string up to 100 characters
- **amount**: Carbon offset amount in tons of CO2 (uint)
- **issuance-date**: Block height at time of issuance
- **status**: Current status (0-4)
- **verification-date**: Optional block height when verified
- **verified-by**: Optional principal of verifying auditor
- **metadata-uri**: URI to additional documentation (up to 256 characters)

#### Auditors
- **name**: ASCII string up to 50 characters
- **certified**: Boolean certification status
- **audits-completed**: Count of completed audits (uint)

#### Audit Records
- **credit-id**: Reference to the carbon credit
- **auditor**: Principal address of the auditor
- **audit-date**: Block height when audit was submitted
- **result**: Boolean (true = approved, false = rejected)
- **notes**: ASCII string up to 500 characters
- **evidence-uri**: URI to audit evidence (up to 256 characters)

### Status Types

| Status Code | Name | Description |
|------------|------|-------------|
| 0 | STATUS_PENDING | Newly issued, awaiting audit |
| 1 | STATUS_UNDER_AUDIT | Audit in progress |
| 2 | STATUS_VERIFIED | Verified and approved |
| 3 | STATUS_REJECTED | Failed verification |
| 4 | STATUS_RETIRED | Permanently retired |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR_UNAUTHORIZED | Caller lacks required permissions |
| 101 | ERR_NOT_FOUND | Resource does not exist |
| 102 | ERR_ALREADY_EXISTS | Resource already registered |
| 103 | ERR_INVALID_STATUS | Invalid status for this operation |
| 104 | ERR_INVALID_AMOUNT | Amount must be greater than zero |
| 105 | ERR_NOT_AUDITOR | Caller is not a certified auditor |
| 106 | ERR_ALREADY_VERIFIED | Credit already verified |
| 107 | ERR_NOT_VERIFIED | Credit is not verified |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd carbon-audit
```

2. Navigate to the contract directory:
```bash
cd carbon-audit_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Registering an Auditor

Only the contract owner can register certified auditors:

```clarity
(contract-call? .carbon-audit register-auditor
  'SP2JXKMSH007NPYAQHKJPQMAQYAD90NQGTVJVQ02B
  "Climate Verification Services")
```

### Issuing a Carbon Credit

Any principal can issue carbon credits:

```clarity
(contract-call? .carbon-audit issue-carbon-credit
  "Solar Farm Project Alpha"
  u1000  ;; 1000 tons CO2
  "ipfs://QmX7Y8Z9...")
```

### Submitting an Audit

Certified auditors can submit audit reports:

```clarity
(contract-call? .carbon-audit submit-audit
  u1  ;; credit-id
  true  ;; approved
  "Project documentation verified. Methodology compliant with Gold Standard."
  "ipfs://QmAudit123...")
```

### Verifying a Credit

Contract owner finalizes verification:

```clarity
(contract-call? .carbon-audit verify-credit
  u1  ;; credit-id
  'SP2JXKMSH007NPYAQHKJPQMAQYAD90NQGTVJVQ02B)  ;; auditor principal
```

### Retiring a Credit

Issuers can retire verified credits:

```clarity
(contract-call? .carbon-audit retire-credit u1)
```

### Querying Credit Information

Read-only functions to retrieve data:

```clarity
;; Get credit details
(contract-call? .carbon-audit get-carbon-credit u1)

;; Check if credit is verified
(contract-call? .carbon-audit is-credit-verified u1)

;; Get auditor information
(contract-call? .carbon-audit get-auditor 'SP2JXKMSH007NPYAQHKJPQMAQYAD90NQGTVJVQ02B)

;; Get all audits for a credit
(contract-call? .carbon-audit get-credit-audits u1)

;; Check auditor certification status
(contract-call? .carbon-audit is-certified-auditor 'SP2JXKMSH007NPYAQHKJPQMAQYAD90NQGTVJVQ02B)
```

## Contract Functions Documentation

### Public Functions

#### register-auditor
```clarity
(define-public (register-auditor (auditor principal) (name (string-ascii 50)))
```
**Access**: Contract owner only
**Purpose**: Register a new certified auditor
**Returns**: `(ok true)` on success
**Errors**: ERR_UNAUTHORIZED, ERR_ALREADY_EXISTS

#### revoke-auditor
```clarity
(define-public (revoke-auditor (auditor principal))
```
**Access**: Contract owner only
**Purpose**: Revoke an auditor's certification
**Returns**: `(ok true)` on success
**Errors**: ERR_UNAUTHORIZED, ERR_NOT_FOUND

#### issue-carbon-credit
```clarity
(define-public (issue-carbon-credit
  (project-name (string-ascii 100))
  (amount uint)
  (metadata-uri (string-ascii 256)))
```
**Access**: Any principal
**Purpose**: Issue a new carbon credit
**Returns**: `(ok credit-id)` on success
**Errors**: ERR_INVALID_AMOUNT

#### submit-audit
```clarity
(define-public (submit-audit
  (credit-id uint)
  (result bool)
  (notes (string-ascii 500))
  (evidence-uri (string-ascii 256)))
```
**Access**: Certified auditors only
**Purpose**: Submit an audit report for a carbon credit
**Returns**: `(ok audit-id)` on success
**Errors**: ERR_NOT_FOUND, ERR_NOT_AUDITOR, ERR_INVALID_STATUS

#### verify-credit
```clarity
(define-public (verify-credit (credit-id uint) (auditor principal))
```
**Access**: Contract owner only
**Purpose**: Finalize verification of a carbon credit
**Returns**: `(ok true)` on success
**Errors**: ERR_UNAUTHORIZED, ERR_NOT_FOUND, ERR_INVALID_STATUS, ERR_NOT_AUDITOR

#### reject-credit
```clarity
(define-public (reject-credit (credit-id uint))
```
**Access**: Contract owner only
**Purpose**: Reject a carbon credit after audit
**Returns**: `(ok true)` on success
**Errors**: ERR_UNAUTHORIZED, ERR_NOT_FOUND, ERR_INVALID_STATUS

#### retire-credit
```clarity
(define-public (retire-credit (credit-id uint))
```
**Access**: Credit issuer only
**Purpose**: Retire a verified carbon credit
**Returns**: `(ok true)` on success
**Errors**: ERR_UNAUTHORIZED, ERR_NOT_FOUND, ERR_NOT_VERIFIED

### Read-Only Functions

#### get-auditor
```clarity
(define-read-only (get-auditor (auditor principal))
```
Returns auditor information or `none` if not found.

#### get-carbon-credit
```clarity
(define-read-only (get-carbon-credit (credit-id uint))
```
Returns carbon credit details or `none` if not found.

#### get-audit
```clarity
(define-read-only (get-audit (audit-id uint))
```
Returns audit record details or `none` if not found.

#### get-credit-audits
```clarity
(define-read-only (get-credit-audits (credit-id uint))
```
Returns list of audit IDs for a credit or `none` if not found.

#### is-certified-auditor
```clarity
(define-read-only (is-certified-auditor (auditor principal))
```
Returns `true` if auditor is certified, `false` otherwise.

#### get-credit-status
```clarity
(define-read-only (get-credit-status (credit-id uint))
```
Returns status code or ERR_NOT_FOUND.

#### get-next-credit-id
```clarity
(define-read-only (get-next-credit-id))
```
Returns the next credit ID to be issued.

#### get-next-audit-id
```clarity
(define-read-only (get-next-audit-id))
```
Returns the next audit ID to be assigned.

#### is-credit-verified
```clarity
(define-read-only (is-credit-verified (credit-id uint))
```
Returns `true` if credit is verified, `false` otherwise.

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract in the console:
```clarity
::deploy_contract carbon-audit
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

**Important**: Ensure you have sufficient STX in your deployment wallet before mainnet deployment.

## Security Notes

### Access Control

- **Contract Owner Privileges**: The contract owner (deployer) has exclusive rights to:
  - Register and revoke auditors
  - Finalize verification and rejection decisions

  This centralization is intentional for governance but should be managed carefully in production.

- **Auditor Permissions**: Only certified auditors can submit audits. The contract validates certification status before accepting audit submissions.

- **Issuer Rights**: Only the original issuer can retire their verified credits.

### State Validation

- Status transitions are strictly enforced:
  - Audits can only be submitted for PENDING credits
  - Verification/rejection only allowed for credits UNDER_AUDIT
  - Retirement only allowed for VERIFIED credits

### Data Integrity

- Credit amounts must be greater than zero
- Maximum 20 audits per credit (list size limit)
- All string fields have defined maximum lengths to prevent overflow
- Block height is used for timestamping to ensure immutability

### Best Practices

1. **Metadata Storage**: Store detailed project documentation off-chain (IPFS recommended) and reference via URI
2. **Auditor Management**: Regularly review and update auditor certifications
3. **Evidence Documentation**: Ensure audit evidence URIs point to immutable storage
4. **Double-Spend Prevention**: Always retire credits after use to prevent reuse
5. **Key Management**: Secure the contract owner's private key with hardware wallet or multi-sig
6. **Testing**: Thoroughly test on testnet before mainnet deployment
7. **Monitoring**: Track contract events and status changes for anomalies

### Known Limitations

- Contract owner is a single principal (consider multi-sig for production)
- Maximum 20 audits per credit due to list size constraints
- No built-in token transfer functionality (credits are records, not transferable assets)
- String length limits may require abbreviation for long project names or notes

## License

Please refer to the repository license file for licensing information.

## Contributing

Contributions are welcome. Please submit issues and pull requests through the repository's issue tracker.

## Support

For questions or issues, please open an issue in the repository or contact the maintainers.
