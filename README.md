A blockchain-based platform connecting travelers with verified local guides through tokenized tourism packages.

## Overview

This smart contract system enables travelers to discover, book, and pay for authentic cultural experiences provided by verified local guides. The platform uses STX tokens for secure, transparent transactions while maintaining a registry of certified guides and their tourism packages.

## Key Features

### Guide Management
- Local guides register on the platform with verification status
- Guides create and manage tourism packages with pricing and availability
- Rating system tracks guide performance and traveler satisfaction
- Profile management with specializations and service areas

### Tourism Packages
- Guides define unique cultural experiences with duration and capacity
- Package pricing in STX tokens with transparent fee structure
- Availability tracking and booking limits per package
- Package activation/deactivation controls for guides

### Booking System
- Travelers browse and book available tourism packages
- Secure payment escrow holds funds until experience completion
- Booking confirmation with unique identifiers
- Status tracking from pending through completed or cancelled

### Payment Processing
- Automated fund transfers upon booking confirmation
- Platform fee collection (5% of booking value)
- Guide payout system after experience completion
- Refund mechanism for cancellations with policy enforcement

### Rating & Reviews
- Post-experience rating system (1-5 scale)
- Review submission by travelers after completion
- Average rating calculation for guides
- Rating history tracking for transparency

## Contract Architecture

The system consists of a single comprehensive contract managing:
- Guide registration and verification
- Package creation and management
- Booking lifecycle from creation to completion
- Payment flows and escrow management
- Rating and reputation tracking

## Data Structures

### Guides
- Principal address (unique identifier)
- Verification status
- Total bookings completed
- Average rating score
- Active status

### Tourism Packages
- Unique package ID
- Guide ownership
- Package details (name, description, duration)
- Pricing in microSTX
- Capacity and availability
- Active status

### Bookings
- Unique booking ID
- Package and guide references
- Traveler principal
- Booking timestamp
- Status (pending, confirmed, completed, cancelled)
- Payment amount and status

## Usage

### For Local Guides
1. Register as a guide on the platform
2. Create tourism packages with descriptions and pricing
3. Manage availability and package details
4. Complete bookings and receive payments
5. Build reputation through ratings

### For Travelers
1. Browse available tourism packages
2. Book desired experiences by paying in STX
3. Complete the cultural tour with the guide
4. Submit ratings and reviews
5. Build travel history on the blockchain

## Security Features

- Principal-based access control
- Verification requirements for critical operations
- Payment escrow prevents fraud
- Status-based workflow enforcement
- Refund policies protect both parties

## Platform Economics

- 5% platform fee on all bookings
- Guides receive 95% of booking value
- Minimum booking amounts prevent spam
- Fee collection enables platform sustainability

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation
```bash
clarinet new cultural-tourism-marketplace
cd cultural-tourism-marketplace
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Smart Contract Functions

### Public Functions
- `register-guide`: Register as a local guide
- `create-package`: Create a new tourism package
- `book-package`: Book a package as a traveler
- `complete-booking`: Mark booking as completed
- `cancel-booking`: Cancel a pending booking
- `submit-rating`: Rate a guide after experience
- `update-package`: Modify package details
- `toggle-package-status`: Activate/deactivate packages

### Read-Only Functions
- `get-guide`: Retrieve guide information
- `get-package`: Get package details
- `get-booking`: View booking information
- `get-guide-packages`: List packages by guide
- `get-traveler-bookings`: View traveler's booking history
- `get-platform-stats`: Platform-wide statistics

## License

MIT License
