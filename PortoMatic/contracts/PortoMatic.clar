;; PortoMatic - Portfolio Management Smart Contract
;; A comprehensive portfolio management system for Stacks blockchain

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-PORTFOLIO-NOT-FOUND (err u102))
(define-constant ERR-ASSET-NOT-FOUND (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-PORTFOLIO-EXISTS (err u106))
(define-constant ERR-INVALID-PERCENTAGE (err u107))
(define-constant ERR-ASSET-EXISTS (err u108))

;; Data Variables
(define-data-var next-portfolio-id uint u1)
(define-data-var next-asset-id uint u1)
(define-data-var platform-fee uint u250) ;; 2.5% in basis points (10000 = 100%)

;; Data Maps
(define-map portfolios 
  { portfolio-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    description: (string-ascii 256),
    total-value: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map portfolio-assets
  { portfolio-id: uint, asset-id: uint }
  {
    asset-symbol: (string-ascii 12),
    asset-name: (string-ascii 64),
    amount: uint,
    target-percentage: uint,
    current-value: uint,
    last-updated: uint
  }
)

(define-map user-portfolios
  { user: principal }
  { portfolio-ids: (list 100 uint) }
)

(define-map asset-registry
  { asset-id: uint }
  {
    symbol: (string-ascii 12),
    name: (string-ascii 64),
    contract-address: (optional principal),
    is-native: bool,
    decimals: uint
  }
)

(define-map portfolio-permissions
  { portfolio-id: uint, user: principal }
  { can-view: bool, can-trade: bool, can-manage: bool }
)

;; Public Functions

;; Create a new portfolio
(define-public (create-portfolio (name (string-ascii 64)) (description (string-ascii 256)))
  (let
    (
      (portfolio-id (var-get next-portfolio-id))
      (current-user tx-sender)
    )
    (asserts! (> (len name) u0) ERR-INVALID-AMOUNT)
    (asserts! (is-none (map-get? portfolios { portfolio-id: portfolio-id })) ERR-PORTFOLIO-EXISTS)
    
    ;; Create portfolio
    (map-set portfolios
      { portfolio-id: portfolio-id }
      {
        owner: current-user,
        name: name,
        description: description,
        total-value: u0,
        created-at: stacks-block-height,
        is-active: true
      }
    )
    
    ;; Update user portfolios
    (match (map-get? user-portfolios { user: current-user })
      existing-portfolios 
        (map-set user-portfolios
          { user: current-user }
          { portfolio-ids: (unwrap! (as-max-len? (append (get portfolio-ids existing-portfolios) portfolio-id) u100) ERR-INVALID-AMOUNT) }
        )
      (map-set user-portfolios
        { user: current-user }
        { portfolio-ids: (list portfolio-id) }
      )
    )
    
    ;; Increment portfolio ID
    (var-set next-portfolio-id (+ portfolio-id u1))
    
    (ok portfolio-id)
  )
)

;; Add asset to portfolio
(define-public (add-asset-to-portfolio 
  (portfolio-id uint) 
  (asset-symbol (string-ascii 12))
  (asset-name (string-ascii 64))
  (amount uint)
  (target-percentage uint)
)
  (let
    (
      (asset-id (var-get next-asset-id))
      (portfolio (unwrap! (map-get? portfolios { portfolio-id: portfolio-id }) ERR-PORTFOLIO-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner portfolio)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= target-percentage u10000) ERR-INVALID-PERCENTAGE)
    (asserts! (get is-active portfolio) ERR-NOT-AUTHORIZED)
    
    ;; Add asset to portfolio
    (map-set portfolio-assets
      { portfolio-id: portfolio-id, asset-id: asset-id }
      {
        asset-symbol: asset-symbol,
        asset-name: asset-name,
        amount: amount,
        target-percentage: target-percentage,
        current-value: amount,
        last-updated: stacks-block-height
      }
    )
    
    ;; Update portfolio total value
    (map-set portfolios
      { portfolio-id: portfolio-id }
      (merge portfolio { total-value: (+ (get total-value portfolio) amount) })
    )
    
    ;; Increment asset ID
    (var-set next-asset-id (+ asset-id u1))
    
    (ok asset-id)
  )
)

;; Update asset amount in portfolio
(define-public (update-asset-amount (portfolio-id uint) (asset-id uint) (new-amount uint))
  (let
    (
      (portfolio (unwrap! (map-get? portfolios { portfolio-id: portfolio-id }) ERR-PORTFOLIO-NOT-FOUND))
      (asset (unwrap! (map-get? portfolio-assets { portfolio-id: portfolio-id, asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner portfolio)) ERR-NOT-AUTHORIZED)
    (asserts! (> new-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (get is-active portfolio) ERR-NOT-AUTHORIZED)
    
    (let
      (
        (old-amount (get amount asset))
        (value-difference (if (> new-amount old-amount) 
                           (- new-amount old-amount) 
                           (- old-amount new-amount)))
        (new-total-value (if (> new-amount old-amount)
                          (+ (get total-value portfolio) value-difference)
                          (- (get total-value portfolio) value-difference)))
      )
      
      ;; Update asset
      (map-set portfolio-assets
        { portfolio-id: portfolio-id, asset-id: asset-id }
        (merge asset { 
          amount: new-amount, 
          current-value: new-amount,
          last-updated: stacks-block-height 
        })
      )
      
      ;; Update portfolio total value
      (map-set portfolios
        { portfolio-id: portfolio-id }
        (merge portfolio { total-value: new-total-value })
      )
      
      (ok true)
    )
  )
)

;; Remove asset from portfolio
(define-public (remove-asset-from-portfolio (portfolio-id uint) (asset-id uint))
  (let
    (
      (portfolio (unwrap! (map-get? portfolios { portfolio-id: portfolio-id }) ERR-PORTFOLIO-NOT-FOUND))
      (asset (unwrap! (map-get? portfolio-assets { portfolio-id: portfolio-id, asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner portfolio)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active portfolio) ERR-NOT-AUTHORIZED)
    
    ;; Remove asset
    (map-delete portfolio-assets { portfolio-id: portfolio-id, asset-id: asset-id })
    
    ;; Update portfolio total value
    (map-set portfolios
      { portfolio-id: portfolio-id }
      (merge portfolio { total-value: (- (get total-value portfolio) (get current-value asset)) })
    )
    
    (ok true)
  )
)

;; Set portfolio permissions
(define-public (set-portfolio-permissions 
  (portfolio-id uint) 
  (user principal) 
  (can-view bool) 
  (can-trade bool) 
  (can-manage bool)
)
  (let
    (
      (portfolio (unwrap! (map-get? portfolios { portfolio-id: portfolio-id }) ERR-PORTFOLIO-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner portfolio)) ERR-NOT-AUTHORIZED)
    
    (map-set portfolio-permissions
      { portfolio-id: portfolio-id, user: user }
      { can-view: can-view, can-trade: can-trade, can-manage: can-manage }
    )
    
    (ok true)
  )
)

;; Deactivate portfolio
(define-public (deactivate-portfolio (portfolio-id uint))
  (let
    (
      (portfolio (unwrap! (map-get? portfolios { portfolio-id: portfolio-id }) ERR-PORTFOLIO-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner portfolio)) ERR-NOT-AUTHORIZED)
    
    (map-set portfolios
      { portfolio-id: portfolio-id }
      (merge portfolio { is-active: false })
    )
    
    (ok true)
  )
)

;; Reactivate portfolio
(define-public (reactivate-portfolio (portfolio-id uint))
  (let
    (
      (portfolio (unwrap! (map-get? portfolios { portfolio-id: portfolio-id }) ERR-PORTFOLIO-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner portfolio)) ERR-NOT-AUTHORIZED)
    
    (map-set portfolios
      { portfolio-id: portfolio-id }
      (merge portfolio { is-active: true })
    )
    
    (ok true)
  )
)

;; Admin function to update platform fee
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (asserts! (<= new-fee u1000) ERR-INVALID-PERCENTAGE) ;; Max 10%
    (var-set platform-fee new-fee)
    (ok true)
  )
)

;; Read-only Functions

;; Get portfolio details
(define-read-only (get-portfolio (portfolio-id uint))
  (map-get? portfolios { portfolio-id: portfolio-id })
)

;; Get portfolio asset
(define-read-only (get-portfolio-asset (portfolio-id uint) (asset-id uint))
  (map-get? portfolio-assets { portfolio-id: portfolio-id, asset-id: asset-id })
)

;; Get user portfolios
(define-read-only (get-user-portfolios (user principal))
  (map-get? user-portfolios { user: user })
)

;; Get portfolio permissions
(define-read-only (get-portfolio-permissions (portfolio-id uint) (user principal))
  (map-get? portfolio-permissions { portfolio-id: portfolio-id, user: user })
)

;; Check if user can access portfolio
(define-read-only (can-access-portfolio (portfolio-id uint) (user principal))
  (match (map-get? portfolios { portfolio-id: portfolio-id })
    portfolio
      (if (is-eq user (get owner portfolio))
        (ok true)
        (match (map-get? portfolio-permissions { portfolio-id: portfolio-id, user: user })
          permissions (ok (get can-view permissions))
          (ok false)
        )
      )
    ERR-PORTFOLIO-NOT-FOUND
  )
)

;; Get platform fee
(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

;; Get next portfolio ID
(define-read-only (get-next-portfolio-id)
  (var-get next-portfolio-id)
)

;; Get next asset ID
(define-read-only (get-next-asset-id)
  (var-get next-asset-id)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  CONTRACT-OWNER
)