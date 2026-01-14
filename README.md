# ClinicFlow

A telehealth protocol built on the Stacks blockchain for tokenizing remote healthcare adoption, digital health platforms, and virtual care infrastructure through synthetic derivatives.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

ClinicFlow is a decentralized telehealth protocol that bridges healthcare services with blockchain technology. The protocol enables healthcare providers to offer virtual consultations while allowing participants to create and trade synthetic derivatives based on healthcare adoption metrics, platform performance, and infrastructure growth.

The protocol introduces two fungible tokens:
- **clinicflow-token**: The primary utility token for payments, staking, and collateral
- **health-derivative**: Synthetic derivative tokens representing positions in healthcare metrics

## Features

### Healthcare Provider Management
- Provider registration with credentials (name, specialty, license ID)
- Token staking mechanism for provider participation
- Provider rating and consultation tracking
- Active/inactive status management

### Patient Registry
- Self-service patient registration
- Health score tracking
- Consultation history management

### Virtual Consultation System
- Consultation scheduling with fee escrow
- Multi-stage consultation workflow (Scheduled, In-Progress, Completed, Cancelled)
- Secure notes storage via hash references
- Automated payment distribution with platform fees
- Full refund support for cancelled consultations

### Synthetic Derivatives
- Three derivative types:
  - **Adoption Derivatives** (Type 1): Based on healthcare adoption metrics
  - **Platform Derivatives** (Type 2): Based on digital health platform performance
  - **Infrastructure Derivatives** (Type 3): Based on virtual care infrastructure growth
- Collateralized derivative creation with 150% ratio
- Automated settlement at expiry based on underlying metrics
- Transferable derivative tokens

### Platform Governance
- Configurable platform fee rate (default 2.5%)
- Adjustable collateral ratios
- Admin-controlled metric updates
- Token minting capabilities for initial distribution

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Default Platform Fee | 2.5% (25 basis points) |
| Minimum Stake Amount | 1,000,000 microunits |
| Default Collateral Ratio | 150% |
| Maximum Platform Fee | 10% (100 basis points) |
| Minimum Collateral Ratio | 100% |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u102 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u103 | ERR-PROVIDER-NOT-FOUND | Provider not registered |
| u104 | ERR-PATIENT-NOT-FOUND | Patient not registered |
| u105 | ERR-DERIVATIVE-NOT-FOUND | Derivative does not exist |
| u106 | ERR-ALREADY-REGISTERED | User already registered |
| u107 | ERR-CONSULTATION-NOT-FOUND | Consultation does not exist |
| u108 | ERR-INVALID-STATUS | Invalid status transition |
| u109 | ERR-EXPIRED | Resource has expired |

### Consultation Statuses

| Status | Value | Description |
|--------|-------|-------------|
| STATUS-SCHEDULED | u1 | Consultation is scheduled |
| STATUS-IN-PROGRESS | u2 | Consultation is active |
| STATUS-COMPLETED | u3 | Consultation finished |
| STATUS-CANCELLED | u4 | Consultation cancelled |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/ClinicFlow.git
cd ClinicFlow
```

2. Install dependencies:

```bash
cd ClinicFlow_contract
npm install
```

3. Verify the installation:

```bash
clarinet check
```

### Running Tests

Execute the test suite:

```bash
clarinet test
```

Or using npm:

```bash
npm test
```

## Usage Examples

### Register as a Healthcare Provider

```clarity
(contract-call? .ClinicFlow register-provider
  "Dr. Jane Smith"
  "Cardiology"
  "MED-12345"
)
```

### Register as a Patient

```clarity
(contract-call? .ClinicFlow register-patient)
```

### Provider Staking

Stake tokens to participate in the platform:

```clarity
;; Stake 5000 tokens
(contract-call? .ClinicFlow stake-tokens u5000000)
```

Unstake tokens:

```clarity
;; Unstake 2000 tokens
(contract-call? .ClinicFlow unstake-tokens u2000000)
```

### Schedule a Consultation

```clarity
(contract-call? .ClinicFlow schedule-consultation
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; provider principal
  u1000000                                      ;; scheduled-at (block height)
  u30                                           ;; duration in minutes
  u1000000                                      ;; fee in microunits
)
```

### Provider: Start and Complete Consultation

```clarity
;; Start the consultation (provider only)
(contract-call? .ClinicFlow start-consultation u1)

;; Complete with notes hash (provider only)
(contract-call? .ClinicFlow complete-consultation
  u1
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
)
```

### Cancel a Consultation

```clarity
;; Cancel and receive refund (patient or provider)
(contract-call? .ClinicFlow cancel-consultation u1)
```

### Create a Synthetic Derivative

```clarity
(contract-call? .ClinicFlow create-derivative
  u1                        ;; derivative type (ADOPTION)
  "telehealth-adoption"     ;; underlying metric name
  u2000000                  ;; collateral amount
  u1000                     ;; strike value
  u10000                    ;; duration in blocks
)
```

### Settle a Derivative

```clarity
;; Settle after expiry
(contract-call? .ClinicFlow settle-derivative u1)
```

### Query Contract State

```clarity
;; Get provider information
(contract-call? .ClinicFlow get-provider 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get consultation details
(contract-call? .ClinicFlow get-consultation u1)

;; Get derivative value
(contract-call? .ClinicFlow calculate-derivative-value u1)

;; Check token balance
(contract-call? .ClinicFlow get-balance 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions

### Public Functions

#### User Registration

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-provider` | `name`, `specialty`, `license-id` | Register as a healthcare provider |
| `register-patient` | none | Register as a patient |

#### Staking

| Function | Parameters | Description |
|----------|------------|-------------|
| `stake-tokens` | `amount` | Stake tokens as a provider |
| `unstake-tokens` | `amount` | Withdraw staked tokens |

#### Consultations

| Function | Parameters | Description |
|----------|------------|-------------|
| `schedule-consultation` | `provider`, `scheduled-at`, `duration-minutes`, `fee` | Schedule a new consultation |
| `start-consultation` | `consultation-id` | Provider starts the consultation |
| `complete-consultation` | `consultation-id`, `notes-hash` | Provider completes the consultation |
| `cancel-consultation` | `consultation-id` | Cancel a scheduled consultation |

#### Derivatives

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-derivative` | `derivative-type`, `underlying-metric`, `collateral-amount`, `strike-value`, `duration-blocks` | Create a new synthetic derivative |
| `settle-derivative` | `derivative-id` | Settle an expired derivative |
| `transfer-derivative-tokens` | `amount`, `recipient` | Transfer derivative tokens |

#### Admin Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `mint-tokens` | `amount`, `recipient` | Mint clinicflow tokens (owner only) |
| `update-metric` | `metric-name`, `new-value` | Update platform metrics (owner only) |
| `set-platform-fee-rate` | `new-rate` | Set platform fee rate (owner only) |
| `set-collateral-ratio` | `new-ratio` | Set collateral ratio (owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-provider` | `provider` | Provider data or none |
| `get-patient` | `patient` | Patient data or none |
| `get-consultation` | `consultation-id` | Consultation data or none |
| `get-derivative` | `derivative-id` | Derivative data or none |
| `get-derivative-position` | `holder`, `derivative-id` | Position data or none |
| `get-platform-metric` | `metric-name` | Metric data or none |
| `get-total-providers` | none | Total provider count |
| `get-total-patients` | none | Total patient count |
| `get-total-consultations` | none | Total consultation count |
| `get-total-derivatives` | none | Total derivative count |
| `get-platform-fee-rate` | none | Current fee rate |
| `get-collateral-ratio` | none | Current collateral ratio |
| `get-balance` | `account` | Token balance |
| `get-derivative-balance` | `account` | Derivative token balance |
| `is-derivative-expired` | `derivative-id` | Boolean expiry status |
| `calculate-derivative-value` | `derivative-id` | Current derivative value |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:

```bash
cd ClinicFlow_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:

```bash
clarinet deployments apply --testnet
```

3. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Deploy to mainnet:

```bash
clarinet deployments apply --mainnet
```

4. Verify on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. Mint initial token supply:

```clarity
(contract-call? .ClinicFlow mint-tokens u1000000000000 'SP_DEPLOYER_ADDRESS)
```

2. Initialize platform metrics:

```clarity
(contract-call? .ClinicFlow update-metric "telehealth-adoption" u1000)
(contract-call? .ClinicFlow update-metric "platform-growth" u500)
(contract-call? .ClinicFlow update-metric "infrastructure-index" u750)
```

## Security Notes

### Access Control

- Contract owner privileges are assigned to the deployer (`tx-sender` at deployment)
- Admin functions (`mint-tokens`, `update-metric`, `set-platform-fee-rate`, `set-collateral-ratio`) are restricted to the contract owner
- Providers can only manage their own consultations
- Patients can only cancel their own scheduled consultations

### Financial Security

- Consultation fees are held in escrow until completion
- Platform fees are deducted automatically (default 2.5%)
- Full refunds are issued for cancelled consultations
- Derivatives require minimum 150% collateralization
- Collateral ratio cannot be set below 100%

### Data Integrity

- Consultation notes are stored as 32-byte hashes for privacy
- Provider credentials (license ID) are stored on-chain for transparency
- All state changes emit through public function calls

### Recommendations

1. **Private Key Security**: Protect the contract owner's private key as it has minting privileges
2. **Metric Oracle**: Consider implementing a decentralized oracle for metric updates
3. **Rate Limiting**: Monitor for unusual activity patterns
4. **Upgrade Path**: Plan for contract upgrades through proxy patterns if needed
5. **Audit**: Conduct a professional security audit before mainnet deployment

### Known Limitations

- Contract owner is immutable after deployment
- Derivative settlement depends on accurate metric data
- No built-in dispute resolution mechanism
- Provider verification is self-reported (license ID)

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions, issues, or contributions, please open an issue on the project repository.
