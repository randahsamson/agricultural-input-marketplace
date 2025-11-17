
A decentralized tokenized marketplace built on Clarity smart contracts, enabling farmers to purchase agricultural supplies including seeds, fertilizers, tools, pesticides, and irrigation equipment using community tokens.

## Overview

This blockchain-based marketplace connects farmers directly with agricultural input suppliers through a transparent, token-driven economy. Farmers can browse products, make purchases using community tokens, track orders, and provide feedback through a rating system. Sellers maintain inventory, manage orders, and build reputation within the farming community.

## Core Features

### Product Management
- **Multi-Category Listings**: Sellers can list products across five categories (seeds, fertilizers, tools, pesticides, irrigation)
- **Inventory Tracking**: Real-time stock management with automatic updates after purchases
- **Dynamic Pricing**: Sellers control pricing and can update product details
- **Product Activation**: Toggle product availability without deleting listings

### Token Economy
- **Community Tokens**: Native token system for all marketplace transactions
- **Platform Fee**: Automatic 2% fee collection on each transaction
- **Secure Transfers**: Built-in token transfer mechanism with balance verification
- **Token Distribution**: Contract owner can mint tokens for community distribution

### Order Management
- **Multi-Status Workflow**: Orders progress through pending, confirmed, shipped, delivered, and cancelled states
- **Buyer Tracking**: Complete purchase history for all farmers
- **Seller Dashboard**: Comprehensive order management for suppliers
- **Transaction Records**: Immutable record of all marketplace activity

### Reputation System
- **Product Ratings**: 5-star rating system for purchased items
- **Seller Reputation**: Aggregate metrics including total sales, completed orders, and average ratings
- **Review Comments**: Buyers can leave detailed feedback after delivery
- **Trust Building**: Transparent performance metrics for all sellers

## Technical Specifications

### Contract Details
- **Language**: Clarity
- **File**: `contracts/marketplace.clar`
- **Total Lines**: 490+
- **No External Dependencies**: Self-contained implementation without trait usage or cross-contract calls

### Data Structures

**Products Map**
- Seller principal
- Name and description
- Category and pricing
- Stock quantity and unit
- Activity status
- Sales metrics
- Rating aggregates
- Creation timestamp

**Orders Map**
- Buyer and product references
- Quantity and total price
- Status tracking
- Creation and completion timestamps

**Token Balances Map**
- Account-based balance tracking
- Secure transfer mechanisms

**Seller Reputation Map**
- Total sales volume
- Completed order count
- Revenue tracking
- Average rating calculation

## Usage Guide

### For Sellers

**Listing a Product**
```clarity
(contract-call? .marketplace list-product 
  "Organic Wheat Seeds" 
  "Premium quality organic wheat seeds suitable for all soil types"
  u1  ;; category: seeds
  u50  ;; price per unit in tokens
  u1000  ;; stock quantity
  "kg")
```

**Updating Product**
```clarity
(contract-call? .marketplace update-product 
  u1  ;; product-id
  u45  ;; new price
  u1500  ;; updated stock
  true)  ;; is-active
```

**Managing Orders**
```clarity
(contract-call? .marketplace update-order-status 
  u1  ;; order-id
  u4)  ;; status: delivered
```

### For Buyers

**Purchasing Products**
```clarity
(contract-call? .marketplace purchase-product 
  u1  ;; product-id
  u10)  ;; quantity
```

**Submitting Reviews**
```clarity
(contract-call? .marketplace submit-review 
  u1  ;; order-id
  u5  ;; rating (1-5)
  "Excellent quality seeds, high germination rate")
```

### Query Functions

**Check Product Details**
```clarity
(contract-call? .marketplace get-product u1)
```

**View Token Balance**
```clarity
(contract-call? .marketplace get-token-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Seller Reputation**
```clarity
(contract-call? .marketplace get-seller-reputation 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Platform Statistics**
```clarity
(contract-call? .marketplace get-platform-stats)
```

## Product Categories

1. **Seeds** (category: u1) - All types of crop seeds
2. **Fertilizers** (category: u2) - Organic and chemical fertilizers
3. **Tools** (category: u3) - Farming equipment and machinery
4. **Pesticides** (category: u4) - Crop protection products
5. **Irrigation** (category: u5) - Water management systems

## Order Status Flow

1. **Pending** (u1) - Order created, awaiting seller confirmation
2. **Confirmed** (u2) - Seller accepted order
3. **Shipped** (u3) - Product dispatched to buyer
4. **Delivered** (u4) - Order completed successfully
5. **Cancelled** (u5) - Order cancelled by seller

## Error Codes

- `u100`: Owner-only operation
- `u101`: Product or order not found
- `u102`: Insufficient token balance
- `u103`: Insufficient stock
- `u104`: Invalid price
- `u105`: Invalid quantity
- `u106`: Product inactive
- `u107`: Unauthorized action
- `u108`: Resource already exists
- `u109`: Invalid category
- `u110`: Order not in pending state
- `u111`: Order already completed
- `u112`: Invalid rating value

## Development Setup

### Prerequisites
- Clarinet CLI installed
- Node.js and npm (for testing)

### Installation
```bash
git clone <repository-url>
cd agricultural-input-marketplace
npm install
```

### Testing
```bash
clarinet check
npm test
```

### Deployment
```bash
clarinet console
clarinet deploy
```

## Security Considerations

- All token transfers include balance verification
- Seller authorization required for product and order management
- Buyer authorization required for reviews
- Stock levels automatically enforced during purchases
- Platform fee calculation prevents overflow
- Price and quantity validation on all inputs

## Future Enhancements

- Multi-token support for different agricultural communities
- Escrow mechanisms for high-value transactions
- Seasonal product promotions
- Bulk purchase discounts
- Delivery partner integration
- Insurance mechanisms for crop failures
- Supply chain tracking

## License

This smart contract is provided as-is for agricultural community use.

## Support

For questions, issues, or feature requests, please contact the contract maintainer or open an issue in the project repository.
