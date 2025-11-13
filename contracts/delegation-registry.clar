;; Delegation Registry Contract
;; A secure contract for managing delegations on the Stacks blockchain

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-DELEGATION-NOT-FOUND (err u101))
(define-constant ERR-INVALID-DELEGATION (err u102))
(define-constant ERR-DELEGATION-EXPIRED (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))
(define-constant ERR-INVALID-PRINCIPAL (err u105))

;; Data variables
(define-data-var contract-owner principal tx-sender)

;; Data maps
(define-map delegations
  { delegator: principal, delegate: principal, delegation-id: uint }
  {
    permissions: (list 10 (string-ascii 50)),
    expiry: uint,
    active: bool,
    created-at: uint
  }
)

(define-map delegation-counter principal uint)

(define-map delegation-index
  { delegate: principal, index: uint }
  { delegator: principal, delegation-id: uint }
)

;; Read-only functions

(define-read-only (get-delegation (delegator principal) (delegate principal) (delegation-id uint))
  (map-get? delegations { delegator: delegator, delegate: delegate, delegation-id: delegation-id })
)

(define-read-only (get-delegation-count (delegator principal))
  (default-to u0 (map-get? delegation-counter delegator))
)

(define-read-only (is-delegation-active (delegator principal) (delegate principal) (delegation-id uint))
  (match (map-get? delegations { delegator: delegator, delegate: delegate, delegation-id: delegation-id })
    delegation-data
      (and 
        (get active delegation-data)
        (or 
          (is-eq (get expiry delegation-data) u0)
          (>= (get expiry delegation-data) block-height)
        )
      )
    false
  )
)

(define-read-only (has-permission 
  (delegator principal) 
  (delegate principal) 
  (delegation-id uint)
  (permission (string-ascii 50))
)
  (match (map-get? delegations { delegator: delegator, delegate: delegate, delegation-id: delegation-id })
    delegation-data
      (and
        (get active delegation-data)
        (or 
          (is-eq (get expiry delegation-data) u0)
          (>= (get expiry delegation-data) block-height)
        )
        (is-some (index-of (get permissions delegation-data) permission))
      )
    false
  )
)

(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

;; Private validation functions

(define-private (is-valid-principal (principal-to-check principal))
  (is-standard principal-to-check)
)

(define-private (validate-delegation-exists 
  (delegator principal) 
  (delegate principal) 
  (delegation-id uint)
)
  (is-some (map-get? delegations { delegator: delegator, delegate: delegate, delegation-id: delegation-id }))
)

;; Public functions

(define-public (create-delegation
  (delegate principal)
  (permissions (list 10 (string-ascii 50)))
  (expiry uint)
)
  (let
    (
      (delegator tx-sender)
      (current-count (get-delegation-count delegator))
      (new-delegation-id (+ current-count u1))
    )
    (asserts! (is-valid-principal delegate) ERR-INVALID-PRINCIPAL)
    (asserts! (not (is-eq delegate delegator)) ERR-INVALID-DELEGATION)
    (asserts! (> (len permissions) u0) ERR-INVALID-DELEGATION)
    (asserts! 
      (or (is-eq expiry u0) (> expiry block-height))
      ERR-INVALID-DELEGATION
    )
    
    (map-set delegations
      { delegator: delegator, delegate: delegate, delegation-id: new-delegation-id }
      {
        permissions: permissions,
        expiry: expiry,
        active: true,
        created-at: block-height
      }
    )
    
    (map-set delegation-counter delegator new-delegation-id)
    
    (ok new-delegation-id)
  )
)

(define-public (revoke-delegation
  (delegate principal)
  (delegation-id uint)
)
  (let
    (
      (delegator tx-sender)
    )
    (asserts! (is-valid-principal delegate) ERR-INVALID-PRINCIPAL)
    (asserts! (> delegation-id u0) ERR-INVALID-DELEGATION)
    
    (let
      (
        (delegation (unwrap! 
          (map-get? delegations { delegator: delegator, delegate: delegate, delegation-id: delegation-id })
          ERR-DELEGATION-NOT-FOUND
        ))
      )
      (asserts! (get active delegation) ERR-DELEGATION-NOT-FOUND)
      
      (map-set delegations
        { delegator: delegator, delegate: delegate, delegation-id: delegation-id }
        (merge delegation { active: false })
      )
      
      (ok true)
    )
  )
)

(define-public (update-delegation-expiry
  (delegate principal)
  (delegation-id uint)
  (new-expiry uint)
)
  (let
    (
      (delegator tx-sender)
    )
    (asserts! (is-valid-principal delegate) ERR-INVALID-PRINCIPAL)
    (asserts! (> delegation-id u0) ERR-INVALID-DELEGATION)
    (asserts! 
      (or (is-eq new-expiry u0) (> new-expiry block-height))
      ERR-INVALID-DELEGATION
    )
    
    (let
      (
        (delegation (unwrap! 
          (map-get? delegations { delegator: delegator, delegate: delegate, delegation-id: delegation-id })
          ERR-DELEGATION-NOT-FOUND
        ))
      )
      (asserts! (get active delegation) ERR-DELEGATION-NOT-FOUND)
      
      (map-set delegations
        { delegator: delegator, delegate: delegate, delegation-id: delegation-id }
        (merge delegation { expiry: new-expiry })
      )
      
      (ok true)
    )
  )
)

(define-public (replace-permissions
  (delegate principal)
  (delegation-id uint)
  (new-permissions (list 10 (string-ascii 50)))
)
  (let
    (
      (delegator tx-sender)
    )
    (asserts! (is-valid-principal delegate) ERR-INVALID-PRINCIPAL)
    (asserts! (> delegation-id u0) ERR-INVALID-DELEGATION)
    (asserts! (> (len new-permissions) u0) ERR-INVALID-DELEGATION)
    
    (let
      (
        (delegation (unwrap! 
          (map-get? delegations { delegator: delegator, delegate: delegate, delegation-id: delegation-id })
          ERR-DELEGATION-NOT-FOUND
        ))
      )
      (asserts! (get active delegation) ERR-DELEGATION-NOT-FOUND)
      
      (map-set delegations
        { delegator: delegator, delegate: delegate, delegation-id: delegation-id }
        (merge delegation { permissions: new-permissions })
      )
      
      (ok true)
    )
  )
)

(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-principal new-owner) ERR-INVALID-PRINCIPAL)
    (asserts! (not (is-eq new-owner (var-get contract-owner))) ERR-INVALID-DELEGATION)
    (var-set contract-owner new-owner)
    (ok true)
  )
)