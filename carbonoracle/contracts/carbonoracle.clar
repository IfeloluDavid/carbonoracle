;; Carbon Oracle - Decentralized Carbon Credit Trading Contract
;; A revolutionary contract for verified carbon credit issuance and trading

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-project-not-verified (err u105))
(define-constant err-oracle-not-authorized (err u106))
(define-constant err-invalid-verification (err u107))
(define-constant err-project-already-exists (err u108))
(define-constant err-invalid-price (err u109))
(define-constant err-self-transfer (err u110))

;; Data Variables
(define-data-var contract-uri (optional (string-utf8 256)) none)
(define-data-var total-credits-issued uint u0)
(define-data-var verification-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var trading-fee-basis-points uint u50) ;; 0.5%

;; Data Maps
(define-map carbon-projects 
  { project-id: uint }
  {
    owner: principal,
    name: (string-utf8 100),
    location: (string-utf8 100),
    project-type: (string-utf8 50),
    total-credits: uint,
    verified-credits: uint,
    verification-status: bool,
    verification-timestamp: uint,
    oracle: (optional principal)
  }
)

(define-map carbon-credits
  { holder: principal, project-id: uint }
  { balance: uint }
)

(define-map project-counter principal uint)

(define-map authorized-oracles principal bool)

(define-map credit-prices
  { project-id: uint }
  { price-per-credit: uint, last-updated: uint }
)

(define-map trading-history
  { trade-id: uint }
  {
    seller: principal,
    buyer: principal,
    project-id: uint,
    amount: uint,
    price-per-credit: uint,
    timestamp: uint
  }
)

(define-data-var trade-counter uint u0)
(define-data-var project-id-counter uint u0)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-oracle (oracle principal))
  (default-to false (map-get? authorized-oracles oracle))
)

;; Oracle Management (Owner Only)
(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-oracles oracle true))
  )
)

(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-oracles oracle false))
  )
)

;; Project Registration
(define-public (register-carbon-project 
  (name (string-utf8 100))
  (location (string-utf8 100)) 
  (project-type (string-utf8 50))
  (estimated-credits uint))
  (let
    (
      (new-project-id (+ (var-get project-id-counter) u1))
      (current-counter (default-to u0 (map-get? project-counter tx-sender)))
    )
    (asserts! (> estimated-credits u0) err-invalid-amount)
    (asserts! (> (len name) u0) err-invalid-amount)
    
    ;; Pay verification fee
    (try! (stx-transfer? (var-get verification-fee) tx-sender contract-owner))
    
    (map-set carbon-projects
      { project-id: new-project-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        project-type: project-type,
        total-credits: estimated-credits,
        verified-credits: u0,
        verification-status: false,
        verification-timestamp: u0,
        oracle: none
      }
    )
    
    (map-set project-counter tx-sender (+ current-counter u1))
    (var-set project-id-counter new-project-id)
    
    (print {
      event: "project-registered",
      project-id: new-project-id,
      owner: tx-sender,
      name: name,
      estimated-credits: estimated-credits
    })
    
    (ok new-project-id)
  )
)

;; Oracle Verification (Authorized Oracles Only)
(define-public (verify-project 
  (project-id uint)
  (verified-credits uint)
  (verification-data (string-utf8 500)))
  (let
    (
      (project (unwrap! (map-get? carbon-projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-authorized-oracle tx-sender) err-oracle-not-authorized)
    (asserts! (<= verified-credits (get total-credits project)) err-invalid-verification)
    (asserts! (> verified-credits u0) err-invalid-amount)
    
    (map-set carbon-projects
      { project-id: project-id }
      (merge project {
        verified-credits: verified-credits,
        verification-status: true,
        verification-timestamp: stacks-block-height,
        oracle: (some tx-sender)
      })
    )
    
    ;; Issue credits to project owner
    (let
      (
        (project-owner (get owner project))
        (current-balance (default-to u0 
          (get balance (map-get? carbon-credits 
            { holder: project-owner, project-id: project-id }))))
      )
      (map-set carbon-credits
        { holder: project-owner, project-id: project-id }
        { balance: (+ current-balance verified-credits) }
      )
    )
    
    (var-set total-credits-issued (+ (var-get total-credits-issued) verified-credits))
    
    (print {
      event: "project-verified",
      project-id: project-id,
      oracle: tx-sender,
      verified-credits: verified-credits,
      verification-data: verification-data
    })
    
    (ok true)
  )
)

;; Credit Trading
(define-public (set-credit-price (project-id uint) (price-per-credit uint))
  (let
    (
      (project (unwrap! (map-get? carbon-projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner project)) err-unauthorized)
    (asserts! (get verification-status project) err-project-not-verified)
    (asserts! (> price-per-credit u0) err-invalid-price)
    
    (map-set credit-prices
      { project-id: project-id }
      { 
        price-per-credit: price-per-credit,
        last-updated: stacks-block-height
      }
    )
    
    (print {
      event: "price-set",
      project-id: project-id,
      price-per-credit: price-per-credit
    })
    
    (ok true)
  )
)

(define-public (buy-credits (project-id uint) (amount uint) (max-price-per-credit uint))
  (let
    (
      (project (unwrap! (map-get? carbon-projects { project-id: project-id }) err-not-found))
      (price-info (unwrap! (map-get? credit-prices { project-id: project-id }) err-not-found))
      (seller (get owner project))
      (price-per-credit (get price-per-credit price-info))
      (total-cost (* amount price-per-credit))
      (trading-fee (/ (* total-cost (var-get trading-fee-basis-points)) u10000))
      (seller-amount (- total-cost trading-fee))
      (seller-balance (default-to u0 
        (get balance (map-get? carbon-credits 
          { holder: seller, project-id: project-id }))))
      (buyer-balance (default-to u0 
        (get balance (map-get? carbon-credits 
          { holder: tx-sender, project-id: project-id }))))
      (trade-id (+ (var-get trade-counter) u1))
    )
    (asserts! (get verification-status project) err-project-not-verified)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= price-per-credit max-price-per-credit) err-invalid-price)
    (asserts! (>= seller-balance amount) err-insufficient-balance)
    (asserts! (not (is-eq tx-sender seller)) err-self-transfer)
    
    ;; Transfer STX from buyer to seller and contract owner (fee)
    (try! (stx-transfer? seller-amount tx-sender seller))
    (try! (stx-transfer? trading-fee tx-sender contract-owner))
    
    ;; Transfer credits
    (map-set carbon-credits
      { holder: seller, project-id: project-id }
      { balance: (- seller-balance amount) }
    )
    
    (map-set carbon-credits
      { holder: tx-sender, project-id: project-id }
      { balance: (+ buyer-balance amount) }
    )
    
    ;; Record trade
    (map-set trading-history
      { trade-id: trade-id }
      {
        seller: seller,
        buyer: tx-sender,
        project-id: project-id,
        amount: amount,
        price-per-credit: price-per-credit,
        timestamp: stacks-block-height
      }
    )
    
    (var-set trade-counter trade-id)
    
    (print {
      event: "credits-traded",
      trade-id: trade-id,
      seller: seller,
      buyer: tx-sender,
      project-id: project-id,
      amount: amount,
      total-cost: total-cost
    })
    
    (ok trade-id)
  )
)

;; Transfer Credits (Optimized for gas efficiency)
(define-public (transfer-credits (to principal) (project-id uint) (amount uint))
  (let
    (
      (sender-balance (default-to u0 
        (get balance (map-get? carbon-credits 
          { holder: tx-sender, project-id: project-id }))))
      (receiver-balance (default-to u0 
        (get balance (map-get? carbon-credits 
          { holder: to, project-id: project-id }))))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    (asserts! (not (is-eq tx-sender to)) err-self-transfer)
    
    (map-set carbon-credits
      { holder: tx-sender, project-id: project-id }
      { balance: (- sender-balance amount) }
    )
    
    (map-set carbon-credits
      { holder: to, project-id: project-id }
      { balance: (+ receiver-balance amount) }
    )
    
    (print {
      event: "credits-transferred",
      from: tx-sender,
      to: to,
      project-id: project-id,
      amount: amount
    })
    
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-project-info (project-id uint))
  (map-get? carbon-projects { project-id: project-id })
)

(define-read-only (get-credit-balance (holder principal) (project-id uint))
  (default-to u0 (get balance (map-get? carbon-credits { holder: holder, project-id: project-id })))
)

(define-read-only (get-credit-price (project-id uint))
  (map-get? credit-prices { project-id: project-id })
)

(define-read-only (get-trade-info (trade-id uint))
  (map-get? trading-history { trade-id: trade-id })
)

(define-read-only (get-total-credits-issued)
  (var-get total-credits-issued)
)

(define-read-only (get-verification-fee)
  (var-get verification-fee)
)

(define-read-only (get-trading-fee-basis-points)
  (var-get trading-fee-basis-points)
)

(define-read-only (is-oracle-authorized (oracle principal))
  (is-authorized-oracle oracle)
)

(define-read-only (get-project-count (owner principal))
  (default-to u0 (map-get? project-counter owner))
)

;; Administrative Functions (Owner Only)
(define-public (update-verification-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set verification-fee new-fee)
    (ok true)
  )
)

(define-public (update-trading-fee (new-fee-basis-points uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= new-fee-basis-points u1000) err-invalid-amount) ;; Max 10%
    (var-set trading-fee-basis-points new-fee-basis-points)
    (ok true)
  )
)

(define-public (set-contract-uri (uri (string-utf8 256)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-uri (some uri))
    (ok true)
  )
)

;; Emergency Functions (Enhanced Security)
(define-public (emergency-pause-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? carbon-projects { project-id: project-id }) err-not-found))
    )
    (asserts! (or (is-contract-owner) 
                  (is-eq tx-sender (get owner project))
                  (is-eq (some tx-sender) (get oracle project))) err-unauthorized)
    
    (map-set carbon-projects
      { project-id: project-id }
      (merge project { verification-status: false })
    )
    
    (print {
      event: "project-paused",
      project-id: project-id,
      paused-by: tx-sender
    })
    
    (ok true)
  )
)