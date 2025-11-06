;; Succession Platform Smart Contract
;; Manages farm estate planning with asset valuations, beneficiary designations, and transfer coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))

;; Data Variables
(define-data-var estate-counter uint u0)
(define-data-var asset-counter uint u0)

;; Data Maps
(define-map estates
  { estate-id: uint }
  {
    owner: principal,
    estate-name: (string-ascii 100),
    total-value: uint,
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint
  }
)

(define-map assets
  { asset-id: uint }
  {
    estate-id: uint,
    asset-type: (string-ascii 50),
    description: (string-ascii 200),
    valuation: uint,
    valuation-date: uint,
    active: bool
  }
)

(define-map beneficiaries
  { estate-id: uint, beneficiary: principal }
  {
    allocation-percentage: uint,
    relationship: (string-ascii 50),
    added-at: uint
  }
)

(define-map transfer-plans
  { estate-id: uint }
  {
    plan-type: (string-ascii 50),
    execution-date: uint,
    tax-strategy: (string-ascii 100),
    notes: (string-ascii 500)
  }
)

;; Public Functions

(define-public (create-estate (estate-name (string-ascii 100)))
  (let
    (
      (estate-id (+ (var-get estate-counter) u1))
    )
    (map-set estates
      { estate-id: estate-id }
      {
        owner: tx-sender,
        estate-name: estate-name,
        total-value: u0,
        status: "planning",
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      }
    )
    (var-set estate-counter estate-id)
    (ok estate-id)
  )
)

(define-public (add-asset (estate-id uint) (asset-type (string-ascii 50)) (description (string-ascii 200)) (valuation uint))
  (let
    (
      (asset-id (+ (var-get asset-counter) u1))
      (estate (map-get? estates { estate-id: estate-id }))
    )
    (asserts! (is-some estate) err-not-found)
    (asserts! (is-eq (get owner (unwrap-panic estate)) tx-sender) err-unauthorized)
    (map-set assets
      { asset-id: asset-id }
      {
        estate-id: estate-id,
        asset-type: asset-type,
        description: description,
        valuation: valuation,
        valuation-date: stacks-block-height,
        active: true
      }
    )
    (map-set estates
      { estate-id: estate-id }
      (merge (unwrap-panic estate) 
        { 
          total-value: (+ (get total-value (unwrap-panic estate)) valuation),
          updated-at: stacks-block-height
        }
      )
    )
    (var-set asset-counter asset-id)
    (ok asset-id)
  )
)

(define-public (add-beneficiary (estate-id uint) (beneficiary principal) (allocation-percentage uint) (relationship (string-ascii 50)))
  (let
    (
      (estate (map-get? estates { estate-id: estate-id }))
      (existing (map-get? beneficiaries { estate-id: estate-id, beneficiary: beneficiary }))
    )
    (asserts! (is-some estate) err-not-found)
    (asserts! (is-eq (get owner (unwrap-panic estate)) tx-sender) err-unauthorized)
    (asserts! (is-none existing) err-already-exists)
    (map-set beneficiaries
      { estate-id: estate-id, beneficiary: beneficiary }
      {
        allocation-percentage: allocation-percentage,
        relationship: relationship,
        added-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (create-transfer-plan (estate-id uint) (plan-type (string-ascii 50)) (execution-date uint) (tax-strategy (string-ascii 100)) (notes (string-ascii 500)))
  (let
    (
      (estate (map-get? estates { estate-id: estate-id }))
    )
    (asserts! (is-some estate) err-not-found)
    (asserts! (is-eq (get owner (unwrap-panic estate)) tx-sender) err-unauthorized)
    (map-set transfer-plans
      { estate-id: estate-id }
      {
        plan-type: plan-type,
        execution-date: execution-date,
        tax-strategy: tax-strategy,
        notes: notes
      }
    )
    (map-set estates
      { estate-id: estate-id }
      (merge (unwrap-panic estate) { status: "plan-ready" })
    )
    (ok true)
  )
)

(define-public (update-estate-status (estate-id uint) (new-status (string-ascii 20)))
  (let
    (
      (estate (map-get? estates { estate-id: estate-id }))
    )
    (asserts! (is-some estate) err-not-found)
    (asserts! (is-eq (get owner (unwrap-panic estate)) tx-sender) err-unauthorized)
    (map-set estates
      { estate-id: estate-id }
      (merge (unwrap-panic estate) 
        { 
          status: new-status,
          updated-at: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-estate (estate-id uint))
  (ok (map-get? estates { estate-id: estate-id }))
)

(define-read-only (get-asset (asset-id uint))
  (ok (map-get? assets { asset-id: asset-id }))
)

(define-read-only (get-beneficiary (estate-id uint) (beneficiary principal))
  (ok (map-get? beneficiaries { estate-id: estate-id, beneficiary: beneficiary }))
)

(define-read-only (get-transfer-plan (estate-id uint))
  (ok (map-get? transfer-plans { estate-id: estate-id }))
)

(define-read-only (get-estate-count)
  (ok (var-get estate-counter))
)

(define-read-only (get-asset-count)
  (ok (var-get asset-counter))
)
