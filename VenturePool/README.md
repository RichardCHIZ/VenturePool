# VenturePool

A decentralized quadratic funding protocol on Stacks blockchain for collaborative venture backing and community-driven investment.

## Overview

VenturePool implements quadratic funding mechanics to democratize venture capital allocation. By mathematically amplifying diverse community support over concentrated capital, the protocol ensures that collective wisdom drives investment decisions rather than the preferences of a few large stakeholders.

## Core Mechanism

Traditional venture funding concentrates power in the hands of wealthy investors. VenturePool inverts this model by using **quadratic funding** to reward ventures that attract broad community backing, regardless of individual stake sizes.

### The Quadratic Advantage

```
Amplification = sqrt(backer_count) × base_multiplier
Total Returns = Direct Stakes + Amplification Bonus
```

**Example:**
- **Venture A**: 100 backers × 1 STX = 100 STX direct stakes
  - Amplification: sqrt(100) × 1 STX = 10 STX bonus
  - **Total: 110 STX**

- **Venture B**: 1 backer × 100 STX = 100 STX direct stakes
  - Amplification: sqrt(1) × 1 STX = 1 STX bonus
  - **Total: 101 STX**

Despite equal direct backing, Venture A receives significantly more due to community consensus signal.

## Key Features

### For Pool Coordinators
- Launch time-bound investment pools with custom parameters
- Build amplification funds to multiply community backing impact
- Settle pools and authorize distributions after deadline
- Monitor aggregate stakes and venture performance

### For Venture Originators
- Propose ventures within active investment pools
- Attract direct stakes from community backers
- Earn quadratic amplification bonuses from diverse support
- Collect combined stakes and bonuses after pool settlement

### For Community Backers
- Discover ventures aligned with personal values and vision
- Make stakes of any size to support promising ventures
- Amplify collective impact through quadratic mechanics
- One stake per venture ensures fair participation

## Architecture

### Data Structures

**Investment Pools**: Time-bounded funding events with coordinators and amplification funds

**Ventures**: Individual opportunities proposed by originators within pools

**Stake Registry**: Immutable records of all backing transactions

### State Flow

```
Pool: Established → Active → Settled
Venture: Proposed → Collecting Stakes → Distribution
Stakes: Committed → Locked → Distributed
```

## Smart Contract Interface

### Read-Only Functions

```clarity
(get-investment-pool (pool-id uint))
;; Retrieves complete pool information

(get-venture (pool-id uint) (venture-id uint))
;; Returns venture details and statistics

(get-stake-registry (pool-id uint) (venture-id uint) (backer principal))
;; Checks stake record for specific backer

(get-pool-sequence)
;; Returns total number of pools created

(get-venture-count (pool-id uint))
;; Counts ventures in a specific pool

(determine-amplification (pool-id uint) (venture-id uint))
;; Calculates quadratic amplification bonus
```

### Public Functions

```clarity
(establish-pool (label) (description) (duration))
;; Creates new investment pool

(inject-capital (pool-id) (amount))
;; Adds STX to pool amplification fund

(propose-venture (pool-id) (label) (description))
;; Submits venture to active pool

(commit-stake (pool-id) (venture-id) (amount))
;; Stakes STX to support a venture

(settle-pool (pool-id))
;; Finalizes pool after termination deadline

(collect-returns (pool-id) (venture-id))
;; Originator claims stakes + amplification

(adjust-protocol-rate (new-rate))
;; Admin modifies protocol fee (max 10%)
```

## Error Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-controller-restricted | System controller only |
| u101 | err-entity-not-found | Pool or venture not found |
| u102 | err-entity-exists | Resource already exists |
| u103 | err-invalid-value | Invalid amount specified |
| u104 | err-pool-suspended | Pool not active |
| u105 | err-pool-expired | Pool deadline passed |
| u106 | err-duplicate-stake | Already staked in venture |
| u107 | err-permission-denied | Unauthorized operation |

## Security Model

### Anti-Gaming Mechanisms
- **One Stake Limit**: Each backer can stake once per venture (Sybil resistance)
- **Immutable Records**: All transactions permanently recorded on-chain
- **Time Locks**: Pools operate within strict block height windows
- **Access Controls**: Only originators can collect their venture returns

### Fund Safety
- **Contract Escrow**: All stakes held in contract until pool settlement
- **Coordinator Authorization**: Only pool coordinator can trigger settlement
- **Originator Claims**: Only venture originator can collect returns
- **Fee Caps**: Protocol rate capped at maximum 10%

### Transparency
- All stakes publicly visible and verifiable
- Amplification calculations deterministic and auditable
- Pool and venture states fully on-chain
- No hidden parameters or privileged information

## Use Cases

### Startup Ecosystem
- Early-stage venture funding
- Product launch backing
- Equity crowdfunding alternatives
- Founder grant programs

### Creative Economy
- Film and media production funding
- Game development backing
- Music and entertainment ventures
- Independent publishing support

### Technology Innovation
- Open source project funding
- Developer tool creation
- Research and development backing
- Infrastructure building

### Community Projects
- Local business funding
- Neighborhood development ventures
- Social enterprise support
- Cooperative formation

### Blockchain Ecosystem
- DeFi protocol development
- NFT project launches
- DAO tooling creation
- Web3 infrastructure
