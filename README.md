
A blockchain-based system that rewards blood donors with reputation tokens and badges for their life-saving contributions. This smart contract creates a transparent, verifiable record of donation history while motivating recurring participation through gamification.

## Overview

This smart contract manages a comprehensive donor reputation system where individuals earn points and unlock achievement tiers based on their blood donation frequency and volume. The system tracks donation records, calculates reputation scores, awards badges, and maintains leaderboards to encourage healthy competition among donors.

## Core Features

### Donor Registration & Profiles
- Register as a blood donor with blood type information
- Track personal donation history and statistics
- View accumulated reputation points and achievement level
- Maintain privacy while verifying donation authenticity

### Donation Recording
- Blood bank administrators can log verified donations
- Record donation type (whole blood, plasma, platelets)
- Track volume donated and donation date
- Automatic reputation point calculation based on donation type

### Reputation Points System
- Whole blood donation: 100 points
- Plasma donation: 75 points
- Platelet donation: 125 points
- Bonus multipliers for consistent donation patterns
- Points never expire, building lifetime achievement

### Achievement Badges & Tiers
- Bronze Donor: 1-5 donations
- Silver Donor: 6-15 donations
- Gold Donor: 16-30 donations
- Platinum Donor: 31-50 donations
- Diamond Donor: 51+ donations
- Elite Lifesaver: 100+ donations

### Leaderboards & Rankings
- View top donors by total points
- Check donor rankings within specific blood types
- Track milestone achievements
- Recognize consistent contributors

### Bonus & Streak Rewards
- Consecutive donation streaks earn multiplier bonuses
- Special recognition for rare blood type donors
- Emergency response bonuses for urgent donation calls
- Anniversary rewards for long-term participation

## Technical Architecture

### Data Structures
- Donor profiles with comprehensive metadata
- Donation records with verification timestamps
- Badge achievement tracking
- Point calculation algorithms
- Administrative control mechanisms

### Access Control
- Contract owner can designate authorized blood banks
- Only verified blood banks can record donations
- Donors can update their own profiles
- Public read access for transparency

### Security Features
- Immutable donation records
- Authorization checks on all state-changing operations
- Prevention of duplicate donation logging
- Validation of blood type and volume data

## Usage

### For Donors
1. Register with your blood type
2. Visit an authorized blood bank to donate
3. Blood bank records your donation on-chain
4. Automatically receive reputation points
5. Unlock badges as you reach milestones
6. Track your ranking on the leaderboard

### For Blood Banks
1. Receive authorization from contract owner
2. Verify donor identity and donation
3. Record donation details on the blockchain
4. Donation immediately reflects in donor's profile

### For the Public
- View leaderboards to see top contributors
- Check aggregate donation statistics
- Verify badge authenticity
- Monitor blood supply needs

## Benefits

### For Donors
- Permanent, verifiable record of contributions
- Recognition and social proof of altruism
- Gamified motivation to donate regularly
- Potential for real-world perks from partners

### For Blood Banks
- Increased donor retention and frequency
- Transparent tracking system
- Reduced administrative overhead
- Better prediction of supply availability

### For Society
- Stabilized blood supply through regular donations
- Encouraged community participation
- Reduced shortage incidents
- Promoted public health awareness

## Configuration

The contract can be configured with:
- Custom point values for different donation types
- Adjustable badge tier thresholds
- Streak bonus multipliers
- Emergency donation bonuses
- Authorized blood bank addresses

## Future Enhancements

- Integration with physical blood bank systems
- Partnerships for donor reward programs
- Predictive analytics for supply management
- Cross-regional donor networks
- Mobile app integration for notifications
- NFT badges for major milestones

## License

This project is open source and available for use by blood banks and healthcare organizations committed to saving lives through voluntary blood donation.
