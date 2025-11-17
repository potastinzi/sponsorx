
A blockchain-based platform that revolutionizes how brands and influencers collaborate through transparent, trustless sponsorship deals on the Stacks blockchain.

## Overview

SponsorX eliminates intermediaries and provides complete transparency in brand-influencer partnerships. Brands create sponsorship campaigns with specific deliverables, influencers apply to participate, and smart contracts handle payment distribution based on milestone completion and performance metrics.

## Core Features

### Campaign Management
- Brands create sponsorship campaigns with defined budgets, timelines, and deliverables
- Campaigns specify target audience, content requirements, and success metrics
- Multi-milestone support for phased payment releases
- Campaign categories for different marketing objectives

### Influencer Participation
- Influencers discover and apply to relevant campaigns
- Profile-based matching with brand requirements
- Portfolio showcase of previous collaborations
- Reputation scoring based on completed deals

### Transparent Deal Execution
- Smart contract escrow holds campaign funds securely
- Milestone-based payment releases tied to deliverable completion
- Brand verification and approval process for each milestone
- Dispute resolution mechanism for disagreements

### Payment Distribution
- Automated fund release upon milestone approval
- Platform fee collection for sustainability
- Multi-party payments for collaborative campaigns
- Full transaction history and audit trail

## Technical Architecture

Built entirely in Clarity smart contracts on Stacks blockchain:
- **Campaign Registry**: Stores all active and completed campaigns
- **Influencer Applications**: Manages participation requests and approvals
- **Milestone Tracking**: Records deliverable submissions and approvals
- **Escrow Management**: Handles secure fund locking and distribution
- **Reputation System**: Calculates trust scores for both parties

## Security Features

- Funds locked in contract escrow until milestone completion
- Time-locked campaigns with automatic refund mechanisms
- Multi-signature approval for high-value deals
- Emergency pause functionality for critical issues
- Complete immutability of deal terms once agreed

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation

```bash
cd sponsorx
clarinet check
```

### Running Tests

```bash
clarinet test
```

### Deployment

```bash
clarinet integrate
```

## Usage Examples

### Creating a Campaign
Brands initialize campaigns with budget, duration, milestones, and requirements.

### Applying as Influencer
Influencers submit applications with their portfolio and proposed approach.

### Milestone Submission
Influencers submit proof of completed deliverables for brand review.

### Payment Release
Brands approve milestones triggering automatic payment distribution.

## Contract Functions

### Administrative
- `initialize-platform`: Set up platform parameters and fee structure
- `update-platform-fee`: Modify service fee percentage
- `pause-platform`: Emergency stop mechanism

### Campaign Operations
- `create-campaign`: Brands establish new sponsorship opportunities
- `cancel-campaign`: Withdraw campaign before acceptance
- `extend-campaign`: Modify campaign duration
- `close-campaign`: Finalize completed campaign

### Influencer Actions
- `register-influencer`: Create influencer profile
- `apply-to-campaign`: Submit application with proposal
- `submit-milestone`: Deliver completed work
- `withdraw-earnings`: Claim approved payments

### Brand Actions
- `approve-application`: Accept influencer for campaign
- `reject-application`: Decline participation request
- `approve-milestone`: Verify and release milestone payment
- `dispute-milestone`: Flag issues with deliverable

### Query Functions
- `get-campaign-details`: Retrieve campaign information
- `get-influencer-profile`: Fetch influencer reputation data
- `get-application-status`: Check application state
- `get-milestone-info`: View deliverable details
- `get-earnings-summary`: Calculate total payouts

## Data Structures

### Campaign
- Campaign ID, creator, budget, status
- Start/end timestamps, category
- Milestone definitions and requirements
- Target metrics and deliverables

### Application
- Influencer principal, campaign reference
- Proposal details and timeline
- Status (pending/approved/rejected)
- Submission timestamp

### Milestone
- Campaign and influencer references
- Deliverable description and proof URL
- Approval status and completion timestamp
- Payment amount

### Profile
- Influencer reputation score
- Total campaigns completed
- Average rating from brands
- Portfolio links

## Platform Economics

- Platform fee: Configurable percentage of campaign budget
- Minimum campaign budget requirements
- Milestone payment thresholds
- Dispute resolution costs

## Future Enhancements

- Multi-token payment support
- Automated performance tracking via oracles
- DAO governance for dispute resolution
- NFT certificates for completed campaigns
- Cross-platform analytics integration

## License

MIT License

## Contributing

Contributions welcome. Please submit issues and pull requests for improvements.

## Contact

For questions and support, please open an issue on the repository.
