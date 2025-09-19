# 🌱 Green Energy Certificate Marketplace

A blockchain-based marketplace for minting and trading renewable energy certificates generated from rooftop solar installations.

## 🌟 Features

- 🏭 **Mint Certificates**: Generate verifiable certificates for solar energy production
- 💰 **Trade Marketplace**: Buy and sell certificates with automated fee collection
- 🔄 **Transfer System**: Gift or transfer certificates between users
- 📊 **Environmental Impact**: Calculate CO2 savings from green energy generation
- 🛡️ **Ownership Tracking**: Secure certificate ownership with blockchain verification

## 📋 Contract Functions

### Core Operations

#### `mint-certificate(kwh-generated: uint)`
Mint a new certificate for solar energy generation.
- **Parameters**: Amount of kWh generated (must be > 0)
- **Returns**: Certificate ID
- **Emits**: Creates new certificate owned by caller

#### `list-for-sale(cert-id: uint, price: uint)`
List your certificate for sale in the marketplace.
- **Parameters**: Certificate ID and price in microSTX
- **Requirements**: Must own the certificate

#### `buy-certificate(cert-id: uint)`
Purchase a certificate listed for sale.
- **Parameters**: Certificate ID
- **Fees**: 2.5% marketplace fee automatically deducted
- **Requirements**: Certificate must be for sale

#### `transfer-certificate(cert-id: uint, recipient: principal)`
Transfer certificate to another user for free.
- **Parameters**: Certificate ID and recipient address
- **Requirements**: Must own certificate and not be listed for sale

### Information Functions

#### `get-certificate(cert-id: uint)`
Retrieve certificate details including owner, generation amount, and sale status.

#### `get-user-certificates(user: principal)`
Get list of certificate IDs owned by a user.

#### `calculate-environmental-impact(cert-id: uint)`
Calculate environmental benefits of the certificate.
- **Returns**: kWh generated and CO2 saved (kg)

#### `get-certificates-for-sale()`
List all certificates currently available for purchase.

## 🚀 Usage Examples

### Minting a Certificate
```clarity
(contract-call? .Green-Energy-Certificate-Marketplace mint-certificate u1500)
;; Mints certificate for 1500 kWh of solar generation
```

### Listing for Sale
```clarity
(contract-call? .Green-Energy-Certificate-Marketplace list-for-sale u1 u1000000)
;; Lists certificate #1 for 1 STX
```

### Buying a Certificate
```clarity
(contract-call? .Green-Energy-Certificate-Marketplace buy-certificate u1)
;; Purchases certificate #1 (automatically transfers STX and applies fees)
```

### Checking Environmental Impact
```clarity
(contract-call? .Green-Energy-Certificate-Marketplace calculate-environmental-impact u1)
;; Returns: {kwh-generated: u1500, co2-saved-kg: u1230}
```

## 🏗️ Contract Architecture

- **Certificate Storage**: Each certificate contains generator, owner, kWh generated, issue block, price, and sale status
- **User Tracking**: Maps track certificate ownership per user (max 100 certificates per user)
- **Marketplace Fee**: 2.5% fee on all sales (adjustable by contract owner)
- **CO2 Calculation**: Uses 0.82 kg CO2 per kWh conversion factor

## 💡 Environmental Benefits

Each certificate represents verified renewable energy generation and helps track:
- ♻️ Clean energy production
- 🌍 Carbon footprint reduction  
- 📈 Renewable energy adoption
- 💚 Environmental impact transparency

## ⚡ Getting Started

1. Deploy the contract using Clarinet
2. Mint your first certificate with actual solar generation data
3. List certificates for sale or transfer them directly
4. Track environmental impact of your green energy contributions

## 🔒 Security Features

- Ownership validation for all certificate operations
- Price validation for marketplace listings
- Automatic fee calculation and transfer
- Protected administrative functions

---

*Built with ❤️ for a greener future using Clarity smart contracts on Stacks blockchain.*
