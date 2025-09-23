# 🌾 Rural Cooperative Marketplace

A decentralized marketplace smart contract built on Stacks blockchain that enables rural cooperatives to trade products directly with buyers, fostering community-driven commerce and economic empowerment.

## 🎯 Overview

The Rural Cooperative Marketplace connects agricultural cooperatives and rural producers with buyers through a transparent, trustless trading platform. Members of cooperatives can list products, manage inventory, and facilitate direct sales while maintaining community ownership and governance.

## ✨ Features

- 🏛️ **Cooperative Management**: Create and manage rural cooperatives
- 👥 **Membership System**: Join/leave cooperatives with member tracking
- 📦 **Product Listings**: List products with descriptions, pricing, and categories
- 🛒 **Direct Trading**: Purchase products directly from cooperative members
- 💰 **Platform Fees**: Configurable fee structure for platform sustainability
- 📊 **Order Tracking**: Complete order history and status management
- 🔒 **Access Control**: Member-only product listings and management

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- [Stacks CLI](https://docs.hiro.co/get-started/stacks-cli) (optional)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/your-username/Rural-Cooperative-Marketplace.git
cd Rural-Cooperative-Marketplace
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

## 📖 Contract Functions

### 🏛️ Cooperative Management

#### `create-cooperative`
Creates a new cooperative with the sender as the founder.
```clarity
(contract-call? .Rural-Cooperative-Marketplace create-cooperative "Farm Collective" "Local organic produce cooperative")
```

#### `join-cooperative`
Join an existing cooperative as a member.
```clarity
(contract-call? .Rural-Cooperative-Marketplace join-cooperative 'SP2COOPERATIVE123...)
```

#### `leave-cooperative`
Leave a cooperative (deactivates membership).
```clarity
(contract-call? .Rural-Cooperative-Marketplace leave-cooperative 'SP2COOPERATIVE123...)
```

### 📦 Product Management

#### `list-product`
List a new product for sale (cooperative members only).
```clarity
(contract-call? .Rural-Cooperative-Marketplace list-product 
    'SP2COOPERATIVE123... 
    "Organic Tomatoes" 
    "Fresh organic tomatoes from our farm" 
    u1000000 
    u50 
    "vegetables")
```

#### `update-product`
Update product price and quantity.
```clarity
(contract-call? .Rural-Cooperative-Marketplace update-product u1 u1200000 u30)
```

#### `deactivate-product`
Remove a product from active listings.
```clarity
(contract-call? .Rural-Cooperative-Marketplace deactivate-product u1)
```

### 🛒 Trading

#### `purchase-product`
Purchase products directly from sellers.
```clarity
(contract-call? .Rural-Cooperative-Marketplace purchase-product u1 u5)
```

### 📊 Read-Only Functions

#### `get-cooperative`
Retrieve cooperative information.
```clarity
(contract-call? .Rural-Cooperative-Marketplace get-cooperative 'SP2COOPERATIVE123...)
```

#### `get-product`
Get product details by ID.
```clarity
(contract-call? .Rural-Cooperative-Marketplace get-product u1)
```

#### `is-cooperative-member`
Check if an address is a cooperative member.
```clarity
(contract-call? .Rural-Cooperative-Marketplace is-cooperative-member 'SP2COOPERATIVE123... 'SP2MEMBER456...)
```

## 🔧 Platform Administration

### `set-platform-fee`
Contract owner can adjust platform fees (max 10%).
```clarity
(contract-call? .Rural-Cooperative-Marketplace set-platform-fee u300)
```

## 💡 Usage Examples

### Starting a Cooperative
```clarity
;; 1. Create cooperative
(contract-call? .Rural-Cooperative-Marketplace create-cooperative 
    "Mountain Valley Co-op" 
    "Sustainable agriculture cooperative in the mountains")

;; 2. List your first product
(contract-call? .Rural-Cooperative-Marketplace list-product 
    tx-sender 
    "Raw Honey" 
    "Pure wildflower honey from mountain hives" 
    u2000000 
    u20 
    "honey")
```

### Joining and Trading
```clarity
;; 1. Join an existing cooperative
(contract-call? .Rural-Cooperative-Marketplace join-cooperative 'SP2COOP123...)

;; 2. Purchase products
(contract-call? .Rural-Cooperative-Marketplace purchase-product u1 u2)
```

## 🏗️ Contract Architecture

The contract uses four main data structures:

- **Cooperatives**: Store cooperative metadata and member counts
- **Cooperative Members**: Track membership relationships and contributions
- **Products**: Manage product listings with pricing and inventory
- **Orders**: Record completed transactions and order history

## 🔒 Security Features

- ✅ Member-only product listings
- ✅ Seller authorization for product management
- ✅ Quantity validation for purchases
- ✅ Price validation (must be greater than 0)
- ✅ Platform fee limits (max 10%)
- ✅ Owner-only administrative functions

## 🌍 Use Cases

- 🥕 Agricultural cooperatives selling fresh produce
- 🧀 Dairy cooperatives marketing artisanal products  
- 🧵 Craft cooperatives showcasing handmade goods
- 🌿 Herb and medicinal plant cooperatives
- 🍯 Beekeeping cooperatives selling honey products

## 📈 Roadmap

- [ ] Multi-token support (SIP-10)
- [ ] Cooperative governance voting
- [ ] Bulk purchase discounts
- [ ] Product reviews and ratings
- [ ] Mobile-friendly frontend interface
- [ ] Integration with delivery services

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request. For major changes, please open an issue first to discuss what you would like to change.

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

*Happy farming and trading! 🌱*