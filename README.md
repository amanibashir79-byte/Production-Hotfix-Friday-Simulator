# Production Hotfix Friday Simulator

A Clarity smart contract system that simulates the chaos of production deployments timed perfectly for late Friday afternoons. This project generates increasingly catastrophic deployment scenarios and predicts the likelihood of weekend disruptions.

## Overview

The Production Hotfix Friday Simulator is a blockchain-based system designed to model and track the unpredictable nature of production deployments. It features two core smart contracts that work together to create realistic deployment scenarios and calculate risk metrics.

## System Architecture

The system consists of two independent smart contracts:

### 1. Rollback Cascade Visualizer
This contract models the cascading effect of bug fixes in production environments. It demonstrates how fixing one bug can introduce multiple new issues, each progressively more embarrassing than the last.

**Key Features:**
- Track deployment attempts with timestamps
- Record bug cascades with severity levels
- Calculate embarrassment scores based on bug impact
- Maintain deployment history with full audit trail
- Support for rollback scenarios and impact analysis

**Core Functionality:**
- Create deployment records with unique identifiers
- Add bugs to existing deployments with severity ratings
- Query deployment statistics and cascade effects
- Calculate total embarrassment scores for risk assessment

### 2. Weekend Ruined Probability Index
This contract predicts the likelihood that developers will be debugging issues during personal time. It factors in deployment timing, complexity, and historical patterns to generate probability scores.

**Key Features:**
- Calculate probability scores based on deployment parameters
- Track weekend incidents and their characteristics
- Maintain developer availability status
- Generate risk assessments for time-based deployments
- Store incident patterns for trend analysis

**Core Functionality:**
- Submit deployment scenarios with timing information
- Calculate risk probabilities using multiple factors
- Record actual weekend incidents for learning
- Query historical data and probability trends
- Update probability models based on outcomes

## Technical Details

**Blockchain:** Stacks Blockchain  
**Language:** Clarity  
**Development Framework:** Clarinet  

### Contract Architecture Principles

- **Stateful Design:** Both contracts maintain persistent state on-chain
- **Owner-based Access Control:** Critical functions restricted to contract deployer
- **Event Tracking:** Comprehensive logging of all significant operations
- **Data Integrity:** Immutable records with built-in validation
- **Independent Operation:** No cross-contract dependencies for maximum reliability

## Smart Contract Features

### Data Types
- Deployment records with metadata
- Bug severity classifications
- Probability calculations with confidence intervals
- Incident tracking with temporal data
- Developer status indicators

### Access Patterns
- Public read operations for transparency
- Restricted write operations for data integrity
- Owner-only administrative functions
- Event emission for external monitoring

### Error Handling
- Comprehensive error codes for all failure modes
- Validation of inputs before state changes
- Protection against unauthorized access
- Graceful handling of edge cases

## Use Cases

1. **Deployment Risk Assessment:** Calculate the danger level before pushing to production
2. **Historical Analysis:** Review past deployment disasters for pattern recognition
3. **Team Communication:** Share concrete metrics about deployment risks
4. **Weekend Planning:** Predict likelihood of on-call incidents
5. **Post-mortem Documentation:** Create immutable records of what went wrong

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm (for testing)
- Basic understanding of Clarity smart contracts

### Installation
```bash
# Clone the repository
git clone https://github.com/aishabaraya55-code/Production-Hotfix-Friday-Simulator.git

# Navigate to project directory
cd Production-Hotfix-Friday-Simulator

# Install dependencies
npm install

# Run contract checks
clarinet check
```

### Running Tests
```bash
# Execute test suite
npm test

# Run specific contract tests
clarinet test
```

### Deployment
```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet (configure settings/Testnet.toml first)
clarinet deploy --testnet
```

## Contract Interfaces

### Rollback Cascade Visualizer

**Public Functions:**
- `create-deployment`: Initialize a new deployment record
- `add-bug-to-cascade`: Record a bug in an existing deployment
- `get-deployment-info`: Retrieve deployment details
- `calculate-embarrassment-score`: Get total embarrassment metric

### Weekend Ruined Probability Index

**Public Functions:**
- `submit-scenario`: Create a new deployment scenario
- `calculate-probability`: Get weekend disruption likelihood
- `record-incident`: Log an actual weekend incident
- `get-probability-trends`: Query historical probability data

## Development Workflow

1. **Main Branch:** Contains project initialization and documentation
2. **Development Branch:** Active development of smart contracts
3. **Pull Requests:** All contract changes reviewed before merging

## Security Considerations

- All state-modifying functions include access control checks
- Input validation prevents malformed data from corrupting state
- Owner-only functions protected against unauthorized access
- No external dependencies reduce attack surface
- Immutable deployment records prevent tampering

## Contributing

This project follows a structured development workflow:
1. Fork the repository
2. Create a feature branch from `development`
3. Implement changes with comprehensive tests
4. Submit pull request with detailed description
5. Pass all checks before merge approval

## License

MIT License - See LICENSE file for details

## Acknowledgments

Built with Clarinet and Clarity for the Stacks blockchain ecosystem. Inspired by real-world deployment chaos experienced by development teams everywhere.

## Support

For questions, issues, or contributions, please open an issue on GitHub or contact the maintainers.

---

**Warning:** This simulator may predict scenarios that are uncomfortably accurate. Use at your own risk, especially on Friday afternoons.
