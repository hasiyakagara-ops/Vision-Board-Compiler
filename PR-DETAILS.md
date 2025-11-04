## Overview

This PR introduces two Clarity smart contracts that work together to manage and optimize personal goals through blockchain-based validation and pruning mechanisms.

## Contracts

### dream-linter.clar (273 lines)

A goal validation system that analyzes aspirations and provides reachability feedback.

**Core Features:**
- Goal submission with title and description
- Reachability scoring system (0-100)
- Multi-level warning classification (critical, warning, info, success)
- Historical tracking of all submitted goals
- Batch validation support
- User statistics tracking

**Key Functions:**
- `submit-goal`: Submit new goals for validation
- `validate-goal`: Assign reachability scores and generate warnings
- `batch-validate`: Validate multiple goals at once
- `get-goal-with-validation`: Retrieve complete goal information

**Data Structures:**
- Goals map with creator, title, description, timestamp, and validation status
- Validations map storing reachability analysis results
- User goals counter for tracking submissions
- Warning statistics by severity level

### goal-tree-shaker.clar (346 lines)

An optimization engine that identifies and removes easily achievable goals, helping users focus on challenging aspirations.

**Core Features:**
- Goal difficulty assessment (0-100 scale)
- Configurable achievability threshold
- Automatic goal pruning ("shaking")
- Difficulty distribution tracking
- Shake history audit trail
- Per-user statistics

**Key Functions:**
- `add-goal`: Add goals with difficulty ratings
- `shake-goal`: Remove goals below difficulty threshold
- `set-threshold`: Configure the achievability cutoff
- `update-goal-difficulty`: Adjust goal difficulty ratings
- `should-goal-be-shaken`: Check if goal meets shake criteria

**Data Structures:**
- Goals map with difficulty ratings and shake status
- User stats tracking total, shaken, and active goals
- Difficulty distribution across five ranges
- Complete shake history with timestamps and reasons

## Technical Implementation

**Security Features:**
- Owner-only privileged operations
- Input validation on all public functions
- Cannot re-validate or re-shake goals
- Principal-based access control
- Bounded data types preventing overflow

**Code Quality:**
- Clean separation of public and private functions
- Comprehensive error handling with descriptive codes
- Read-only functions for safe data access
- Consistent naming conventions
- Detailed inline documentation

**Error Codes:**
- `u100`: ERR-NOT-AUTHORIZED
- `u101`: ERR-GOAL-NOT-FOUND
- `u102`: ERR-INVALID-SCORE
- `u103`: ERR-INVALID-THRESHOLD
- `u104`: ERR-ALREADY-VALIDATED
- `u105`: ERR-ALREADY-SHAKEN
- `u106`: ERR-INVALID-INPUT
- `u107`: ERR-INVALID-DIFFICULTY
- `u108`: ERR-INVALID-INPUT

## Testing

All contracts pass `clarinet check` with only standard unchecked data warnings for user inputs.

**Validation:**
```bash
clarinet check
✔ 2 contracts checked
```

## Configuration

**dream-linter:**
- Reachability threshold: 50
- Max title length: 100 characters
- Max description: 500 characters

**goal-tree-shaker:**
- Default threshold: 30
- Difficulty range: 0-100
- Five difficulty categories: very-easy, easy, moderate, hard, very-hard

## Use Cases

1. **Personal Goal Management**: Users submit goals and receive validation feedback
2. **Focus Optimization**: Automatically filter out easy goals to maintain challenge
3. **Progress Tracking**: Monitor validation rates and shake statistics
4. **Community Goal Boards**: Deploy as shared aspiration tracking systems
5. **Gamification**: Use difficulty scores for achievement systems

## Future Enhancements

- Cross-contract integration between linter and shaker
- Token rewards for validated goals
- NFT minting for achieved challenging goals
- Social features for goal sharing
- Time-based goal expiration
- Goal categories and tagging

## Deployment Notes

Contracts are independent and can be deployed separately or together. No external dependencies or trait implementations required.
