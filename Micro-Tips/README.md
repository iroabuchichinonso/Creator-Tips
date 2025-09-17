# CreatorTips Smart Contract

## Overview

CreatorTips is a decentralized content creator monetization platform built on the Stacks blockchain. It enables direct peer-to-peer financial support between content consumers and digital creators through secure, transparent micro-tipping without traditional payment processor intermediaries.

The platform is designed for streamers, artists, writers, podcasters, educators, and all forms of digital content creators, providing real-time earnings analytics, automated revenue distribution, and comprehensive creator dashboards.

## Features

- **Direct Creator Support**: Peer-to-peer tipping system without intermediaries
- **Transparent Fee Structure**: Fixed 2.5% platform commission (configurable)
- **Content Management**: Create, update, and manage content listings
- **Earnings Tracking**: Real-time revenue analytics and withdrawal system
- **Tip History**: Comprehensive transaction logs with optional supporter messages
- **System Administration**: Owner controls for maintenance and fee management

## Smart Contract Functions

### Public Functions

#### Content Management

**`create-content-listing`**
```clarity
(create-content-listing unique-content-id published-content-title content-description-text)
```
Register new content on the platform.
- `unique-content-id`: Unique identifier (1-64 ASCII characters)
- `published-content-title`: Content title (1-256 ASCII characters)
- `content-description-text`: Content description (1-1024 UTF-8 characters)

**`modify-content-details`**
```clarity
(modify-content-details unique-content-id new-content-title new-description-text updated-visibility-status)
```
Update existing content information (creator only).

#### Tipping System

**`submit-creator-tip`**
```clarity
(submit-creator-tip unique-content-id tip-amount-microstack optional-supporter-note)
```
Send a tip to a content creator.
- `tip-amount-microstack`: Tip amount in microSTX (must be > 0)
- `optional-supporter-note`: Optional message (max 280 UTF-8 characters)

**`process-creator-earnings-withdrawal`**
```clarity
(process-creator-earnings-withdrawal)
```
Withdraw accumulated creator earnings.

#### Administrative Functions

**`change-contract-ownership`**
```clarity
(change-contract-ownership new-owner-address)
```
Transfer contract ownership (owner only).

**`update-platform-fee-percentage`**
```clarity
(update-platform-fee-percentage new-fee-rate-basis-points)
```
Modify platform commission rate (owner only, max 10%).

**`set-maintenance-mode-status`**
```clarity
(set-maintenance-mode-status maintenance-active)
```
Enable/disable system maintenance mode (owner only).

**`transfer-platform-fees`**
```clarity
(transfer-platform-fees recipient-wallet-address)
```
Withdraw accumulated platform fees (owner only).

### Read-Only Functions

**`fetch-content-information`**
```clarity
(fetch-content-information unique-content-id)
```
Retrieve complete content information including earnings and tip count.

**`fetch-tip-transaction-data`**
```clarity
(fetch-tip-transaction-data unique-content-id tipper-wallet-address)
```
Get specific tip transaction details.

**`fetch-creator-balance-data`**
```clarity
(fetch-creator-balance-data creator-principal-address)
```
Check creator's current withdrawable balance.

**`fetch-current-platform-fee-rate`**
```clarity
(fetch-current-platform-fee-rate)
```
Get current platform commission rate in basis points.

**`fetch-total-platform-revenue`**
```clarity
(fetch-total-platform-revenue)
```
Get total accumulated platform fees.

**`calculate-tip-distribution-breakdown`**
```clarity
(calculate-tip-distribution-breakdown tip-amount-microstack)
```
Calculate fee breakdown for a given tip amount.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Unauthorized access attempt |
| u101 | ERR-INVALID-TIP-AMOUNT | Invalid tip amount |
| u102 | ERR-CONTENT-NOT-FOUND | Content not found |
| u103 | ERR-CONTENT-ALREADY-EXISTS | Content already exists |
| u104 | ERR-PAYMENT-TRANSFER-FAILED | Payment transfer failed |
| u105 | ERR-INSUFFICIENT-FUNDS | Insufficient funds |
| u106 | ERR-INVALID-PARAMETER-VALUE | Invalid parameter value |
| u107 | ERR-SYSTEM-UNDER-MAINTENANCE | System under maintenance |
| u108 | ERR-ZERO-AMOUNT-NOT-ALLOWED | Zero amount not allowed |
| u109 | ERR-CONTENT-IS-DISABLED | Content is disabled |
| u110 | ERR-INVALID-CONTENT-IDENTIFIER | Invalid content identifier |
| u111 | ERR-INVALID-TITLE-LENGTH | Invalid title length |
| u112 | ERR-INVALID-DESCRIPTION-LENGTH | Invalid description length |
| u113 | ERR-INVALID-MESSAGE-LENGTH | Invalid message length |
| u114 | ERR-INVALID-WALLET-ADDRESS | Invalid wallet address |

## Data Structures

### Content Registry
```clarity
{
  creator-wallet-address: principal,
  published-content-title: (string-ascii 256),
  content-description-text: (string-utf8 1024),
  content-publication-timestamp: uint,
  total-earnings-accumulated: uint,
  number-of-tips-received: uint,
  content-visibility-status: bool
}
```

### Tip Records
```clarity
{
  contribution-amount-microstack: uint,
  tip-transaction-timestamp: uint,
  optional-supporter-note: (optional (string-utf8 280))
}
```

### Creator Balance
```clarity
{
  available-withdrawal-balance: uint
}
```

## Usage Examples

### For Content Creators

1. **Register Content**:
```clarity
(contract-call? .creatortips create-content-listing 
  "my-video-001" 
  "Amazing Tutorial Video" 
  "Learn blockchain development in 10 minutes")
```

2. **Withdraw Earnings**:
```clarity
(contract-call? .creatortips process-creator-earnings-withdrawal)
```

### For Supporters

1. **Send a Tip**:
```clarity
(contract-call? .creatortips submit-creator-tip 
  "my-video-001" 
  u1000000  ;; 1 STX in microSTX
  (some u"Great content, keep it up!"))
```

### For Administrators

1. **Update Fee Rate**:
```clarity
(contract-call? .creatortips update-platform-fee-percentage u300)  ;; 3%
```

2. **Enable Maintenance Mode**:
```clarity
(contract-call? .creatortips set-maintenance-mode-status true)
```

## Fee Structure

- **Default Platform Fee**: 2.5% (250 basis points)
- **Maximum Platform Fee**: 10% (1000 basis points)
- **Fee Calculation**: Platform fee is deducted from tips before crediting creators
- **Creator Receives**: Tip amount minus platform fee

## Security Features

- Owner-only administrative functions
- Input validation for all parameters
- Maintenance mode for system upgrades
- Comprehensive error handling
- Balance verification before withdrawals
- Content ownership verification

## Deployment Configuration

The contract initializes with:
- Contract owner: Transaction sender
- Platform fee rate: 2.5% (250 basis points)
- Maintenance mode: Disabled
- Total platform fees: 0