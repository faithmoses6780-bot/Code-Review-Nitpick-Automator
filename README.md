# Code Review Nitpick Automator

A smart contract system designed to automate code review nitpicking by suggesting semantic improvements and optimization recommendations.

## Overview

The Code Review Nitpick Automator consists of two specialized smart contracts that work together to provide automated code review suggestions:

1. **Variable Naming Philosopher**: Analyzes variable names and suggests more semantic alternatives
2. **Premature Optimization Suggester**: Identifies opportunities for complex refactors in low-frequency code

## Features

### Variable Naming Philosopher
- Tracks variable naming suggestions with severity levels
- Records reviewer comments and timestamps
- Maintains a registry of semantic alternatives
- Supports approval/rejection workflow for suggestions
- Tracks suggestion statistics per reviewer

### Premature Optimization Suggester
- Identifies code execution frequency patterns
- Suggests performance optimizations with complexity ratings
- Tracks implementation status of suggestions
- Records estimated time savings and actual benefits
- Maintains optimization history per code section

## Smart Contract Architecture

### Data Structures

Both contracts utilize Clarity's native data types:
- `principal` for user/reviewer identification
- `uint` for counters, timestamps, and metrics
- `string-ascii` for descriptions and comments
- Maps for efficient data storage and retrieval

### Key Functions

#### Variable Naming Philosopher
- `submit-naming-suggestion`: Submit new variable naming recommendations
- `approve-suggestion`: Approve a pending suggestion
- `reject-suggestion`: Reject a suggestion with reason
- `get-suggestion-details`: Retrieve full suggestion information
- `get-reviewer-stats`: View reviewer activity statistics

#### Premature Optimization Suggester
- `submit-optimization`: Propose performance optimization
- `update-execution-frequency`: Track code execution patterns
- `mark-implemented`: Record implemented optimizations
- `record-actual-savings`: Log measured performance improvements
- `get-optimization-details`: Retrieve optimization information

## Usage

### Prerequisites
- Clarinet CLI installed
- Stacks blockchain environment

### Development

```bash
# Check contracts
clarinet check

# Run tests
clarinet test

# Open console for interactive testing
clarinet console
```

## Contract Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **No External Dependencies**: Both contracts are self-contained
- **No Cross-Contract Calls**: Simplified architecture for reliability

## Security Considerations

- All contract functions use built-in Clarity error handling
- Principal-based access control for critical operations
- Immutable transaction history
- No external data dependencies

## License

MIT License - Feel free to use and modify for your projects.

## Contributing

Contributions welcome! Please ensure all contracts pass `clarinet check` before submitting PRs.
