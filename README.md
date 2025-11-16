
A blockchain-based platform enabling farmers to earn and trade carbon credits through verified regenerative agricultural practices.

## Overview

This smart contract system provides a decentralized marketplace where farmers can register their land, submit proof of regenerative farming activities, and receive carbon credits upon verification. These credits can then be traded on the marketplace, creating economic incentives for sustainable agriculture.

## Core Features

### Farmer Registration
- Farmers register with their land size and location details
- Each farmer receives a unique profile stored on-chain
- Registration tracking prevents duplicate entries

### Practice Verification
- Farmers submit evidence of regenerative practices (cover cropping, no-till farming, composting, etc.)
- Verifiers review and approve submitted practices
- Approved practices generate carbon credits based on land size and practice type

### Carbon Credit Management
- Credits are minted and assigned to farmers upon verification
- Farmers can view their credit balances
- Credits are tracked with metadata including practice type and verification date

### Marketplace Trading
- Farmers list credits for sale at their chosen price
- Buyers can purchase credits directly
- Automatic transfer of credits and STX payment
- Listing management (create, cancel, update)

### Verification System
- Designated verifiers can approve or reject submissions
- Admin can add or remove verifiers
- Verification history is permanently recorded

## Data Structures

### Farmer Profile
- Principal address
- Land size in hectares
- Location
- Total credits earned
- Registration timestamp

### Carbon Credit
- Unique credit ID
- Owner principal
- Amount of credits
- Practice type
- Verification date
- Verifier principal

### Marketplace Listing
- Listing ID
- Seller principal
- Credit amount
- Price in microSTX
- Active status

### Practice Submission
- Submission ID
- Farmer principal
- Practice type
- Land area
- Evidence hash
- Verification status

## Contract Functions

### Registration & Administration
- `register-farmer` - Register as a farmer
- `add-verifier` - Add authorized verifier (admin only)
- `remove-verifier` - Remove verifier (admin only)

### Practice Submission & Verification
- `submit-practice` - Submit regenerative practice for verification
- `verify-practice` - Verify submitted practice and mint credits
- `reject-practice` - Reject practice submission

### Credit Management
- `get-credit-balance` - Check farmer's credit balance
- `get-farmer-profile` - Retrieve farmer information
- `get-credit-details` - View specific credit information

### Marketplace Operations
- `create-listing` - List credits for sale
- `cancel-listing` - Remove listing from marketplace
- `purchase-credits` - Buy credits from marketplace
- `get-listing-details` - View listing information

## Usage Example

1. **Farmer Registration**
   ```clarity
   (register-farmer u100 "Iowa, USA")
   ```

2. **Submit Regenerative Practice**
   ```clarity
   (submit-practice "cover-cropping" u50 0x1234...)
   ```

3. **Verifier Approves Practice**
   ```clarity
   (verify-practice u1)
   ```

4. **Create Marketplace Listing**
   ```clarity
   (create-listing u1 u50 u1000000)
   ```

5. **Purchase Credits**
   ```clarity
   (purchase-credits u1)
   ```

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Utilizes STX for marketplace payments
- Immutable verification records
- Decentralized ownership model

## Configuration

See `Clarinet.toml` for contract configuration and deployment settings.

## Testing

Run contract checks:
```bash
clarinet check
```

## Security Considerations

- Only registered farmers can submit practices
- Only authorized verifiers can approve submissions
- Credits cannot be double-spent
- Marketplace listings are atomic transactions
- Admin functions are restricted to contract deployer

## Future Enhancements

- Multi-signature verification requirements
- Credit expiration mechanisms
- Batch credit purchases
- Practice scoring algorithms
- Integration with IoT soil sensors
- Satellite imagery verification
