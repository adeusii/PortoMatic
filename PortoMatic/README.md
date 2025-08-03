# PortoMatic Smart Contract

A comprehensive portfolio management system built for the Stacks blockchain using Clarity smart contracts. PortoMatic enables users to create, manage, and track investment portfolios with advanced features like asset allocation, permission management, and real-time value tracking.

## 🌟 Features

- **Portfolio Creation & Management**: Create multiple portfolios with custom names and descriptions
- **Asset Management**: Add, update, and remove assets from portfolios
- **Target Allocation**: Set target percentage allocations for each asset
- **Permission System**: Grant granular access permissions (view, trade, manage) to other users
- **Value Tracking**: Automatic calculation and tracking of portfolio total values
- **Portfolio Status Control**: Activate/deactivate portfolios as needed
- **Platform Fee Management**: Admin-controlled fee system for monetization
- **Comprehensive Error Handling**: Detailed error codes for debugging and user feedback

## 🚀 Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/clarinet) configured
- Node.js (for testing frameworks)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/portomatic
cd portomatic
```

2. Initialize Clarinet project:
```bash
clarinet new portomatic
cd portomatic
```

3. Add the contract to your `Clarinet.toml`:
```toml
[contracts.portomatic]
path = "contracts/portomatic.clar"
```

4. Deploy locally:
```bash
clarinet console
```

## 📊 Contract Overview

### Architecture

The PortoMatic contract is structured around five main data maps:

1. **portfolios**: Stores portfolio metadata and ownership
2. **portfolio-assets**: Manages individual assets within portfolios
3. **user-portfolios**: Maps users to their portfolio collections
4. **asset-registry**: Optional registry for supported assets
5. **portfolio-permissions**: Handles access control for shared portfolios

### Key Concepts

- **Portfolio ID**: Unique identifier for each portfolio (auto-incrementing)
- **Asset ID**: Unique identifier for each asset within a portfolio
- **Target Percentage**: Desired allocation percentage (in basis points, 10000 = 100%)
- **Platform Fee**: System fee in basis points (default: 250 = 2.5%)

## 🗃️ Data Structures

### Portfolio Structure
```clarity
{
  owner: principal,
  name: (string-ascii 64),
  description: (string-ascii 256),
  total-value: uint,
  created-at: uint,
  is-active: bool
}
```

### Asset Structure
```clarity
{
  asset-symbol: (string-ascii 12),
  asset-name: (string-ascii 64),
  amount: uint,
  target-percentage: uint,
  current-value: uint,
  last-updated: uint
}
```

### Permission Structure
```clarity
{
  can-view: bool,
  can-trade: bool,
  can-manage: bool
}
```

## 🔧 Public Functions

### Portfolio Management

#### `create-portfolio`
Creates a new portfolio for the calling user.

**Parameters:**
- `name` (string-ascii 64): Portfolio name
- `description` (string-ascii 256): Portfolio description

**Returns:** `(response uint uint)` - Portfolio ID on success

**Example:**
```clarity
(contract-call? .portomatic create-portfolio "My Crypto Portfolio" "Diversified cryptocurrency holdings")
```

#### `deactivate-portfolio` / `reactivate-portfolio`
Controls portfolio status.

**Parameters:**
- `portfolio-id` (uint): Target portfolio ID

**Returns:** `(response bool uint)`

### Asset Management

#### `add-asset-to-portfolio`
Adds a new asset to an existing portfolio.

**Parameters:**
- `portfolio-id` (uint): Target portfolio
- `asset-symbol` (string-ascii 12): Asset symbol (e.g., "BTC")
- `asset-name` (string-ascii 64): Full asset name
- `amount` (uint): Asset quantity
- `target-percentage` (uint): Target allocation (basis points)

**Returns:** `(response uint uint)` - Asset ID on success

**Example:**
```clarity
(contract-call? .portomatic add-asset-to-portfolio u1 "BTC" "Bitcoin" u50000000 u5000)
```

#### `update-asset-amount`
Updates the quantity of an existing asset.

**Parameters:**
- `portfolio-id` (uint): Portfolio ID
- `asset-id` (uint): Asset ID
- `new-amount` (uint): New quantity

**Returns:** `(response bool uint)`

#### `remove-asset-from-portfolio`
Removes an asset from a portfolio.

**Parameters:**
- `portfolio-id` (uint): Portfolio ID
- `asset-id` (uint): Asset ID to remove

**Returns:** `(response bool uint)`

### Permission Management

#### `set-portfolio-permissions`
Grants access permissions to other users.

**Parameters:**
- `portfolio-id` (uint): Portfolio ID
- `user` (principal): User to grant permissions
- `can-view` (bool): View permission
- `can-trade` (bool): Trading permission
- `can-manage` (bool): Management permission

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .portomatic set-portfolio-permissions u1 'SP1ABC...XYZ true false false)
```

### Administrative Functions

#### `set-platform-fee`
Updates the platform fee (owner only).

**Parameters:**
- `new-fee` (uint): New fee in basis points (max 1000 = 10%)

**Returns:** `(response bool uint)`

## 📖 Read-Only Functions

### Data Retrieval

#### `get-portfolio`
Retrieves portfolio information.

**Parameters:**
- `portfolio-id` (uint): Portfolio ID

**Returns:** `(optional portfolio-data)`

#### `get-portfolio-asset`
Retrieves specific asset information.

**Parameters:**
- `portfolio-id` (uint): Portfolio ID
- `asset-id` (uint): Asset ID

**Returns:** `(optional asset-data)`

#### `get-user-portfolios`
Gets all portfolios owned by a user.

**Parameters:**
- `user` (principal): User address

**Returns:** `(optional {portfolio-ids: (list 100 uint)})`

### Access Control

#### `can-access-portfolio`
Checks if a user can access a portfolio.

**Parameters:**
- `portfolio-id` (uint): Portfolio ID
- `user` (principal): User address

**Returns:** `(response bool uint)`

#### `get-portfolio-permissions`
Retrieves user permissions for a portfolio.

**Parameters:**
- `portfolio-id` (uint): Portfolio ID
- `user` (principal): User address

**Returns:** `(optional permission-data)`

### System Information

#### `get-platform-fee`
Returns current platform fee.

**Returns:** `uint`

#### `get-next-portfolio-id` / `get-next-asset-id`
Returns next available IDs.

**Returns:** `uint`

#### `get-contract-owner`
Returns contract owner address.

**Returns:** `principal`

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-OWNER-ONLY | Function restricted to contract owner |
| 101 | ERR-NOT-AUTHORIZED | User lacks required permissions |
| 102 | ERR-PORTFOLIO-NOT-FOUND | Portfolio does not exist |
| 103 | ERR-ASSET-NOT-FOUND | Asset does not exist |
| 104 | ERR-INSUFFICIENT-BALANCE | Insufficient balance for operation |
| 105 | ERR-INVALID-AMOUNT | Invalid amount provided |
| 106 | ERR-PORTFOLIO-EXISTS | Portfolio already exists |
| 107 | ERR-INVALID-PERCENTAGE | Invalid percentage value |
| 108 | ERR-ASSET-EXISTS | Asset already exists |

## 💼 Usage Examples

### Complete Portfolio Workflow

```clarity
;; 1. Create a new portfolio
(contract-call? .portomatic create-portfolio "DeFi Portfolio" "Decentralized Finance investments")
;; Returns: (ok u1)

;; 2. Add Bitcoin to portfolio
(contract-call? .portomatic add-asset-to-portfolio u1 "BTC" "Bitcoin" u100000000 u4000)
;; Returns: (ok u1)

;; 3. Add Ethereum to portfolio
(contract-call? .portomatic add-asset-to-portfolio u1 "ETH" "Ethereum" u1000000000 u3000)
;; Returns: (ok u2)

;; 4. Update Bitcoin allocation
(contract-call? .portomatic update-asset-amount u1 u1 u150000000)
;; Returns: (ok true)

;; 5. Grant view permissions to another user
(contract-call? .portomatic set-portfolio-permissions u1 'SP2ABC...XYZ true false false)
;; Returns: (ok true)

;; 6. Check portfolio information
(contract-call? .portomatic get-portfolio u1)
```

### Permission Management Example

```clarity
;; Portfolio owner grants different permission levels
(contract-call? .portomatic set-portfolio-permissions u1 'SP1VIEWER...ABC true false false)  ;; View only
(contract-call? .portomatic set-portfolio-permissions u1 'SP1TRADER...DEF true true false)   ;; View + Trade
(contract-call? .portomatic set-portfolio-permissions u1 'SP1MANAGER...GHI true true true)   ;; Full access
```

## 🛡️ Security Considerations

### Access Control
- Only portfolio owners can modify their portfolios
- Permission system prevents unauthorized access
- Admin functions restricted to contract owner

### Input Validation
- All amounts must be greater than zero
- Percentage values capped at 100% (10000 basis points)
- String lengths enforced for names and symbols
- Portfolio and asset existence validated

### Best Practices
- Always check return values when calling functions
- Handle error codes appropriately in your application
- Validate user inputs before contract calls
- Use permission checks for shared portfolio access

### Known Limitations
- Maximum 100 portfolios per user
- Asset symbols limited to 12 characters
- Portfolio names limited to 64 characters
- No automatic rebalancing functionality

## 🧪 Testing

### Unit Tests

Create comprehensive tests using Clarinet:

```typescript
// tests/portomatic_test.ts
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
  name: "Can create portfolio",
  async fn(chain: Chain, accounts: Map<string, Account>) {
    const deployer = accounts.get("deployer")!;
    
    let block = chain.mineBlock([
      Tx.contractCall("portomatic", "create-portfolio", [
        types.ascii("Test Portfolio"),
        types.ascii("Test Description")
      ], deployer.address)
    ]);
    
    assertEquals(block.receipts.length, 1);
    assertEquals(block.receipts[0].result, "(ok u1)");
  }
});
```

### Integration Tests

Test complete workflows:

```clarity
;; Test complete portfolio creation and management
(define-public (test-portfolio-workflow)
  (let ((portfolio-result (create-portfolio "Test" "Description")))
    (match portfolio-result
      portfolio-id
        (let ((asset-result (add-asset-to-portfolio portfolio-id "BTC" "Bitcoin" u1000 u5000)))
          (match asset-result
            asset-id (ok "Workflow completed successfully")
            error-code (err "Asset creation failed")
          )
        )
      error-code (err "Portfolio creation failed")
    )
  )
)
```

## 🔄 Version History

### v1.0.0 (Current)
- Initial release with core portfolio management features
- Asset allocation and tracking
- Permission system implementation
- Platform fee management

### Planned Features
- Automatic rebalancing functionality
- Integration with external price feeds
- Advanced analytics and reporting
- Multi-signature portfolio management
- DeFi protocol integrations

## 🤝 Contributing

We welcome contributions to PortoMatic! Please follow these guidelines:

### Development Process
1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-feature`
3. Write tests for your changes
4. Ensure all tests pass: `clarinet test`
5. Submit a pull request

### Code Style
- Follow Clarity best practices
- Use descriptive function and variable names
- Include comprehensive error handling
- Add documentation for new functions

### Testing Requirements
- All new features must include tests
- Maintain minimum 90% code coverage
- Test both success and failure scenarios