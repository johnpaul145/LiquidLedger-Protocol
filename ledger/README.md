# LiquidLedger Protocol

## Receivables Liquidity Network on Stacks Blockchain

LiquidLedger is a decentralized protocol for accounts receivable financing, enabling businesses to unlock immediate liquidity from outstanding invoices through a trustless, blockchain-based marketplace.

## Overview

Traditional invoice factoring relies on centralized intermediaries who charge substantial fees and impose lengthy approval processes. LiquidLedger eliminates these friction points by creating a transparent, permissionless market where creditors can access instant liquidity while liquidity providers earn attractive yields backed by real-world receivables.

## Core Concepts

### Receivables
A receivable represents an outstanding payment obligation from a debtor to a creditor. In LiquidLedger, creditors can tokenize these obligations and offer them to liquidity providers at a discount (haircut).

### Key Terminology
- **Creditor**: The business owed payment (seller/vendor)
- **Debtor**: The entity obligated to pay (buyer/customer)
- **Liquidity Provider**: Investor who finances receivables
- **Principal Value**: Full face value of the receivable
- **Haircut**: Discount rate applied (in basis points)
- **Liquidity Amount**: Advance provided to creditor (Principal Value - Haircut)
- **Commitment Horizon**: Deadline for liquidity providers to fund
- **Maturity Horizon**: Expected payment date from debtor

## Smart Contract Functions

### Creditor Functions

#### `originate-receivable`
Create a new receivable offering for financing.

```clarity
(originate-receivable 
    debtor-principal
    principal-value
    haircut-bps
    commitment-horizon
    maturity-horizon
)
```

**Parameters:**
- `debtor`: Principal address of the debtor
- `principal-value`: Full invoice amount in microSTX
- `haircut-bps`: Discount rate in basis points (e.g., 500 = 5%)
- `commitment-horizon`: Block height deadline for funding
- `maturity-horizon`: Expected payment block height

#### `revoke-receivable`
Cancel an unfunded receivable.

```clarity
(revoke-receivable receivable-id)
```

### Liquidity Provider Functions

#### `provide-liquidity`
Finance an available receivable by providing immediate liquidity to the creditor.

```clarity
(provide-liquidity receivable-id)
```

**Process:**
1. Transfers liquidity-amount (STX) from provider to creditor
2. Updates receivable state to "financed"
3. Records provider's position

### Settlement Functions

#### `settle-receivable`
Complete the receivable lifecycle by paying the liquidity provider.

```clarity
(settle-receivable receivable-id)
```

**Process:**
1. Debtor or creditor initiates settlement
2. Transfers principal-value minus protocol commission to provider
3. Transfers protocol commission to administrator
4. Updates receivable state to "settled"

### Administrative Functions

#### `declare-default`
Mark an overdue receivable as defaulted (admin only).

```clarity
(declare-default receivable-id)
```

#### `adjust-protocol-commission`
Modify the platform fee structure (admin only).

```clarity
(adjust-protocol-commission new-commission-bps)
```

## Read-Only Functions

- `get-receivable`: Retrieve receivable details
- `get-creditor-receivables`: List all receivables for a creditor
- `get-provider-positions`: List all positions for a liquidity provider
- `get-protocol-commission-bps`: Current protocol commission rate
- `calculate-liquidity-amount`: Compute advance amount for given parameters

## Receivable States

- **available**: Open for liquidity provision
- **financed**: Funded by liquidity provider
- **settled**: Payment completed successfully
- **defaulted**: Payment overdue (marked by admin)
- **revoked**: Cancelled by creditor before funding

## Economics

### For Creditors
- Unlock 90-97% of receivable value immediately
- Eliminate collection risk by transferring to liquidity provider
- Maintain business relationships (debtor pays provider, not factor)

### For Liquidity Providers
- Earn 3-10% returns on short-term capital deployment
- Diversify across multiple receivables
- Transparent on-chain performance tracking

### Protocol Revenue
- Default commission: 2.5% of principal value on settled receivables
- Commission collected only upon successful settlement
- Adjustable by protocol administrator

## Security Considerations

- **Access Control**: Only creditors can revoke their receivables
- **Time Locks**: Commitment and maturity horizons prevent premature actions
- **State Management**: Strict state transitions prevent double-spending
- **Atomic Settlements**: All transfers execute atomically or revert

## Use Cases

1. **Supply Chain Finance**: Suppliers access working capital while retailers extend payment terms
2. **Freelancer Payments**: Independent contractors monetize outstanding invoices
3. **B2B Marketplaces**: Platform vendors bridge payment gaps
4. **International Trade**: Exporters manage cash flow during shipping delays

## Development Roadmap

- [ ] Multi-currency support (SIP-010 tokens)
- [ ] Credit scoring integration for debtors
- [ ] Automated collections via oracle integration
- [ ] Secondary market for receivable positions
- [ ] Insurance products for default protection
- [ ] Integration with traditional accounting systems

## Getting Started

### Prerequisites
- Stacks wallet (Hiro, Xverse, or Leather)
- STX tokens for transactions
- Clarity development environment