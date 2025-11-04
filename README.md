# Vision Board Compiler

A Clarity smart contract system that compiles aspirations into actionable warnings and deprecations. The Vision Board Compiler provides a decentralized framework for managing goals, dreams, and aspirations through blockchain-based validation and optimization.

## Overview

The Vision Board Compiler consists of two core contracts that work together to help users manage their goals and aspirations:

1. **Dream Linter**: Flags unreachable goals with helpful, constructive feedback
2. **Goal Tree Shaker**: Eliminates achievable items as dead code to focus on challenging aspirations

## Architecture

### Dream Linter Contract

The Dream Linter analyzes user-submitted goals and provides validation feedback. It categorizes goals based on reachability scores and provides warning messages to help users refine their aspirations.

**Key Features:**
- Goal submission and validation
- Reachability scoring system (0-100)
- Warning classification (info, warning, critical)
- Historical tracking of all submitted goals
- Owner management and access control

### Goal Tree Shaker Contract

The Goal Tree Shaker optimizes goal lists by identifying and removing goals that are too easily achievable, helping users focus on more challenging and meaningful aspirations.

**Key Features:**
- Achievability threshold management
- Automatic goal pruning
- Goal difficulty assessment
- Optimization statistics tracking
- Batch processing capabilities

## Smart Contract Functions

### Dream Linter

- `submit-goal`: Submit a new goal for validation
- `validate-goal`: Validate a goal and assign reachability score
- `get-goal`: Retrieve goal details by ID
- `get-validation`: Get validation results for a goal
- `get-total-goals`: Get total number of submitted goals
- `update-owner`: Transfer contract ownership

### Goal Tree Shaker

- `add-goal`: Add a goal to the optimization system
- `shake-goals`: Remove easily achievable goals below threshold
- `set-threshold`: Update the achievability threshold
- `get-goal-status`: Check if a goal has been shaken
- `get-threshold`: Get current achievability threshold
- `get-shake-count`: Get total number of goals shaken

## Data Types

### Goal Structure
```clarity
{
  id: uint,
  title: string-ascii,
  description: string-utf8,
  difficulty: uint,
  reachability: uint,
  timestamp: uint
}
```

### Validation Result
```clarity
{
  is-reachable: bool,
  score: uint,
  warning-level: string-ascii,
  message: string-utf8
}
```

## Usage Examples

### Submitting and Validating a Goal

```clarity
;; Submit a new goal
(contract-call? .dream-linter submit-goal 
  "Learn Clarity" 
  u"Master Clarity smart contract development")

;; Validate the goal with a reachability score
(contract-call? .dream-linter validate-goal u1 u75)
```

### Optimizing Goals

```clarity
;; Add goal to tree shaker
(contract-call? .goal-tree-shaker add-goal 
  u1 
  "Learn Clarity" 
  u"Master Clarity" 
  u85)

;; Shake goals below threshold (removes easy goals)
(contract-call? .goal-tree-shaker shake-goals)
```

## Configuration

The contracts use configurable thresholds and limits:

- **Reachability Threshold**: 50 (goals below this are flagged)
- **Achievability Threshold**: 30 (goals below this are removed)
- **Maximum Goal Title Length**: 100 characters
- **Maximum Description Length**: 500 characters

## Security Features

- Owner-only functions for critical operations
- Input validation on all public functions
- Bounded data structures to prevent overflow
- Read-only functions for data access
- Event logging for all state changes

## Development Setup

### Prerequisites

- Clarinet CLI installed
- Node.js (for testing)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/ibrahimmusa56709-star/Vision-Board-Compiler.git

# Navigate to project directory
cd Vision-Board-Compiler

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Project Structure

```
Vision-Board-Compiler/
├── contracts/
│   ├── dream-linter.clar
│   └── goal-tree-shaker.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Testing

Run the test suite to verify contract functionality:

```bash
clarinet test
```

## Deployment

### Testnet Deployment

1. Update `settings/Testnet.toml` with your deployment parameters
2. Deploy contracts using Clarinet:

```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production parameters
2. Deploy contracts:

```bash
clarinet deploy --mainnet
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized |
| u101 | ERR-GOAL-NOT-FOUND | Goal ID does not exist |
| u102 | ERR-INVALID-SCORE | Score outside valid range |
| u103 | ERR-INVALID-THRESHOLD | Threshold value invalid |
| u104 | ERR-ALREADY-VALIDATED | Goal already validated |
| u105 | ERR-ALREADY-SHAKEN | Goal already removed |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - feel free to use this project for learning and development.

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarity smart contract language on the Stacks blockchain.
