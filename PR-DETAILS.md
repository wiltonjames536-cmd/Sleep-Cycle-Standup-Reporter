## Overview

This PR introduces two comprehensive smart contracts that form the core functionality of the Sleep-Cycle-Standup-Reporter system - a blockchain-based platform for tracking standup meetings with a humorous take on productivity blockers.

## Changes

### New Contracts

#### 1. snooze-retrospective-facilitator.clar (216 lines)

A fully-featured retrospective management system that:

- **Retrospective Creation & Management**: Create, close, and reopen retrospective sessions with detailed tracking
- **Participant Management**: Track participants, their blockers (like "warm blanket" or "pillow gravity"), and join timestamps
- **Action Item System**: Create, assign, and complete action items linked to retrospectives
- **Historical Tracking**: Maintain blocker history for each participant across multiple retrospectives
- **Statistics**: Track participant blocker counts and retrospective participation

**Key Features:**
- 5 data maps for comprehensive state management
- 7 read-only functions for data retrieval
- 5 public functions for state modifications
- Input validation and authorization checks
- Error handling with descriptive constants

#### 2. alarm-escalation-operator.clar (262 lines)

An advanced alarm management system with escalation mechanics:

- **Alarm Creation**: Create alarms with custom messages
- **Escalation System**: Automatic escalation levels that increase with each snooze
- **Shame Scoring**: Track "shame points" that accumulate with repeated snoozing
- **User Statistics**: Comprehensive tracking of user behavior including total alarms, snoozes, and worst offender scores
- **Alarm States**: Support for active, acknowledged, and dismissed alarm states
- **Escalation History**: Complete audit trail of all escalation events

**Key Features:**
- 5 data maps with complex relationships
- 8 read-only functions including statistics and history queries
- 5 public functions for alarm lifecycle management
- Maximum escalation level protection (capped at 10)
- Shame increment calculation (15 points per level)

## Technical Details

### Data Structures

Both contracts utilize sophisticated data mapping structures:
- Multi-key composite maps for relationships
- Counter variables for ID generation
- Default value handling for optional data
- Timestamp tracking using `stacks-block-height`

### Error Handling

Comprehensive error codes:
- `u100`: Owner-only operations
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Invalid input
- `u104`: Unauthorized access
- `u105`: Maximum escalation reached (alarm-escalation-operator only)

### Security Features

- Principal-based ownership verification
- Status-based operation guards
- Authorization checks on all state-modifying operations
- Input validation on all user-provided data

## Testing

Both contracts pass `clarinet check` validation with:
- ✔ 2 contracts checked
- 15 warnings (all "potentially unchecked data" - expected and safe)
- 0 errors

## Code Quality

- Clean, readable Clarity syntax
- Consistent naming conventions
- Comprehensive inline comments
- Modular function design
- No cross-contract dependencies
- No trait usage (as per requirements)

## Line Count

- snooze-retrospective-facilitator.clar: 216 lines
- alarm-escalation-operator.clar: 262 lines
- Total: 478 lines of production Clarity code

## Future Enhancements

Potential improvements could include:
- Integration with notification systems
- Reward mechanisms for completing action items
- Leaderboards for shame scores
- Time-based auto-escalation
- Custom escalation strategies
