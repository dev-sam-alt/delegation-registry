# Delegation Registry Smart Contract

A secure and flexible delegation registry built on the Stacks blockchain using Clarity. This contract enables users to delegate specific permissions to other addresses with customizable expiration times.

## Overview

The Delegation Registry contract provides a robust framework for managing delegations on-chain. Users can grant specific permissions to delegates, set expiration times, and revoke or modify delegations as needed.

## Features

- **Create Delegations**: Grant specific permissions to delegate addresses
- **Flexible Permissions**: Support for up to 10 custom permission strings per delegation
- **Expiration Management**: Set expiration blocks or create permanent delegations
- **Revocation**: Instantly revoke delegations when needed
- **Permission Updates**: Add new permissions to existing delegations
- **Expiry Updates**: Extend or modify expiration times
- **Active Status Tracking**: Automatic validation of active and expired delegations

## Contract Functions

### Read-Only Functions

#### `get-delegation`
```clarity
(get-delegation (delegator principal) (delegate principal) (delegation-id uint))
```
Retrieves the full delegation record for a specific delegator-delegate pair.

**Returns**: Optional delegation data including permissions, expiry, active status, and creation time.

#### `get-delegation-count`
```clarity
(get-delegation-count (delegator principal))
```
Returns the total number of delegations created by a delegator.

**Returns**: `uint` - Total delegation count

#### `is-delegation-active`
```clarity
(is-delegation-active (delegator principal) (delegate principal) (delegation-id uint))
```
Checks if a delegation is currently active and not expired.

**Returns**: `bool` - `true` if active and not expired, `false` otherwise

#### `has-permission`
```clarity
(has-permission (delegator principal) (delegate principal) (delegation-id uint) (permission (string-ascii 50)))
```
Verifies if a delegate has a specific permission from a delegator.

**Returns**: `bool` - `true` if permission exists and delegation is active

#### `get-contract-owner`
```clarity
(get-contract-owner)
```
Returns the current contract owner principal.

### Public Functions

#### `create-delegation`
```clarity
(create-delegation (delegate principal) (permissions (list 10 (string-ascii 50))) (expiry uint))
```
Creates a new delegation with specified permissions and expiration.

**Parameters**:
- `delegate`: Principal address receiving the delegation
- `permissions`: List of permission strings (max 10)
- `expiry`: Block height for expiration (0 for no expiration)

**Returns**: `(response uint uint)` - Delegation ID on success

**Errors**:
- `ERR-INVALID-DELEGATION (u102)`: Invalid parameters or self-delegation
- Expiry must be 0 or future block height
- Permissions list cannot be empty

#### `revoke-delegation`
```clarity
(revoke-delegation (delegate principal) (delegation-id uint))
```
Revokes an active delegation, setting it to inactive.

**Parameters**:
- `delegate`: Principal address of the delegate
- `delegation-id`: ID of the delegation to revoke

**Returns**: `(response bool uint)`

**Errors**:
- `ERR-DELEGATION-NOT-FOUND (u101)`: Delegation doesn't exist or already inactive

#### `update-delegation-expiry`
```clarity
(update-delegation-expiry (delegate principal) (delegation-id uint) (new-expiry uint))
```
Updates the expiration block height for an existing delegation.

**Parameters**:
- `delegate`: Principal address of the delegate
- `delegation-id`: ID of the delegation to update
- `new-expiry`: New expiration block height (0 for no expiration)

**Returns**: `(response bool uint)`

**Errors**:
- `ERR-DELEGATION-NOT-FOUND (u101)`: Delegation doesn't exist or inactive
- `ERR-INVALID-DELEGATION (u102)`: Invalid expiry value

#### `add-permissions`
```clarity
(add-permissions (delegate principal) (delegation-id uint) (new-permissions (list 10 (string-ascii 50))))
```
Adds additional permissions to an existing delegation.

**Parameters**:
- `delegate`: Principal address of the delegate
- `delegation-id`: ID of the delegation to update
- `new-permissions`: List of new permissions to add

**Returns**: `(response bool uint)`

**Errors**:
- `ERR-DELEGATION-NOT-FOUND (u101)`: Delegation doesn't exist or inactive
- `ERR-INVALID-DELEGATION (u102)`: Total permissions would exceed 10

#### `transfer-ownership`
```clarity
(transfer-ownership (new-owner principal))
```
Transfers contract ownership to a new principal (owner only).

**Parameters**:
- `new-owner`: Principal address of the new owner

**Returns**: `(response bool uint)`

**Errors**:
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not the current owner

## Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `ERR-NOT-AUTHORIZED` | u100 | Caller lacks authorization for this action |
| `ERR-DELEGATION-NOT-FOUND` | u101 | Delegation doesn't exist or is inactive |
| `ERR-INVALID-DELEGATION` | u102 | Invalid delegation parameters |
| `ERR-DELEGATION-EXPIRED` | u103 | Delegation has expired |
| `ERR-ALREADY-EXISTS` | u104 | Delegation already exists |

## Usage Examples

### Creating a Delegation

```clarity
;; Grant "transfer" and "trade" permissions to a delegate until block 1000000
(contract-call? .delegation-registry create-delegation 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  (list "transfer" "trade")
  u1000000
)
;; Returns: (ok u1) - delegation ID 1
```

### Checking Permissions

```clarity
;; Check if delegate has "transfer" permission
(contract-call? .delegation-registry has-permission
  'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u1
  "transfer"
)
;; Returns: true or false
```

### Revoking a Delegation

```clarity
;; Revoke delegation ID 1 for a specific delegate
(contract-call? .delegation-registry revoke-delegation
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u1
)
;; Returns: (ok true)
```

## Security Considerations

1. **Self-Delegation Prevention**: Users cannot delegate to themselves
2. **Expiration Validation**: Expiry must be in the future or set to 0 (permanent)
3. **Active Status**: Revoked delegations cannot be reactivated
4. **Permission Limits**: Maximum 10 permissions per delegation to prevent state bloat
5. **Authorization**: Only delegators can modify their own delegations

## Deployment

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment

### Steps

1. Clone the repository
2. Test the contract:
   ```bash
   clarinet test
   ```
3. Deploy to testnet:
   ```bash
   clarinet deploy --testnet
   ```
4. Deploy to mainnet:
   ```bash
   clarinet deploy --mainnet
   ```

## Testing

The contract includes comprehensive test coverage for:
- Delegation creation and validation
- Permission checking with various scenarios
- Expiration handling
- Revocation functionality
- Edge cases and error conditions

Run tests with:
```bash
clarinet test
```

## Integration

To integrate this contract into your dApp:

1. **Import the contract** in your Clarity contracts:
   ```clarity
   (use-trait delegation-trait .delegation-registry.delegation-registry-trait)
   ```

2. **Check permissions** before executing privileged operations:
   ```clarity
   (asserts! 
     (contract-call? .delegation-registry has-permission 
       original-owner 
       tx-sender 
       delegation-id 
       "your-permission"
     )
     ERR-NOT-AUTHORIZED
   )
   ```

3. **Handle delegation IDs** returned from creation for future reference