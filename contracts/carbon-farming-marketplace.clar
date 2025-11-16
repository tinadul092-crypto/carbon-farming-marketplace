;; Carbon Farming Marketplace Smart Contract
;; A decentralized platform for farmers to earn and trade carbon credits through verified regenerative practices

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-not-verifier (err u106))
(define-constant err-already-verified (err u107))
(define-constant err-listing-not-active (err u108))
(define-constant err-invalid-price (err u109))
(define-constant err-not-registered (err u110))
(define-constant err-already-registered (err u111))
(define-constant err-invalid-land-size (err u112))
(define-constant err-payment-failed (err u113))
(define-constant err-pending-verification (err u114))
(define-constant err-already-rejected (err u115))

;; Data Variables
(define-data-var next-credit-id uint u1)
(define-data-var next-listing-id uint u1)
(define-data-var next-submission-id uint u1)
(define-data-var total-credits-issued uint u0)
(define-data-var total-trades uint u0)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee

;; Data Maps

;; Farmer profiles
(define-map farmers
  principal
  {
    land-size: uint,
    location: (string-ascii 100),
    total-credits-earned: uint,
    registration-block: uint,
    active: bool
  }
)

;; Carbon credits owned by farmers
(define-map credit-balances
  principal
  uint
)

;; Individual credit details
(define-map credits
  uint
  {
    owner: principal,
    amount: uint,
    practice-type: (string-ascii 50),
    verification-date: uint,
    verifier: principal,
    active: bool
  }
)

;; Practice submissions awaiting verification
(define-map practice-submissions
  uint
  {
    farmer: principal,
    practice-type: (string-ascii 50),
    land-area: uint,
    evidence-hash: (buff 32),
    submission-block: uint,
    status: (string-ascii 20),
    verifier: (optional principal)
  }
)

;; Marketplace listings
(define-map listings
  uint
  {
    seller: principal,
    credit-amount: uint,
    price-per-credit: uint,
    total-price: uint,
    active: bool,
    created-block: uint
  }
)

;; Authorized verifiers
(define-map verifiers
  principal
  bool
)

;; Verification history
(define-map verification-history
  uint
  {
    submission-id: uint,
    verifier: principal,
    decision: bool,
    block-height: uint,
    notes: (string-ascii 200)
  }
)

;; Private Functions

(define-private (calculate-credits (land-area uint) (practice-type (string-ascii 50)))
  (let
    (
      (base-credits (* land-area u10))
      (multiplier (get-practice-multiplier practice-type))
    )
    (/ (* base-credits multiplier) u100)
  )
)

(define-private (get-practice-multiplier (practice-type (string-ascii 50)))
  (if (is-eq practice-type "cover-cropping")
    u120
    (if (is-eq practice-type "no-till-farming")
      u130
      (if (is-eq practice-type "composting")
        u110
        (if (is-eq practice-type "rotational-grazing")
          u125
          (if (is-eq practice-type "agroforestry")
            u150
            u100
          )
        )
      )
    )
  )
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

;; Read-only Functions

(define-read-only (get-farmer-profile (farmer principal))
  (map-get? farmers farmer)
)

(define-read-only (get-credit-balance (farmer principal))
  (default-to u0 (map-get? credit-balances farmer))
)

(define-read-only (get-credit-details (credit-id uint))
  (map-get? credits credit-id)
)

(define-read-only (get-submission-details (submission-id uint))
  (map-get? practice-submissions submission-id)
)

(define-read-only (get-listing-details (listing-id uint))
  (map-get? listings listing-id)
)

(define-read-only (is-verifier (account principal))
  (default-to false (map-get? verifiers account))
)

(define-read-only (get-total-credits-issued)
  (var-get total-credits-issued)
)

(define-read-only (get-total-trades)
  (var-get total-trades)
)

(define-read-only (is-farmer-registered (farmer principal))
  (is-some (map-get? farmers farmer))
)

(define-read-only (get-verification-history (verification-id uint))
  (map-get? verification-history verification-id)
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

;; Public Functions

;; Farmer Registration
(define-public (register-farmer (land-size uint) (location (string-ascii 100)))
  (let
    (
      (farmer tx-sender)
    )
    (asserts! (> land-size u0) err-invalid-land-size)
    (asserts! (is-none (map-get? farmers farmer)) err-already-registered)
    (map-set farmers farmer {
      land-size: land-size,
      location: location,
      total-credits-earned: u0,
      registration-block: burn-block-height,
      active: true
    })
    (map-set credit-balances farmer u0)
    (ok true)
  )
)

;; Submit regenerative practice for verification
(define-public (submit-practice (practice-type (string-ascii 50)) (land-area uint) (evidence-hash (buff 32)))
  (let
    (
      (farmer tx-sender)
      (submission-id (var-get next-submission-id))
      (farmer-profile (unwrap! (map-get? farmers farmer) err-not-registered))
    )
    (asserts! (> land-area u0) err-invalid-amount)
    (asserts! (<= land-area (get land-size farmer-profile)) err-invalid-amount)
    (map-set practice-submissions submission-id {
      farmer: farmer,
      practice-type: practice-type,
      land-area: land-area,
      evidence-hash: evidence-hash,
      submission-block: burn-block-height,
      status: "pending",
      verifier: none
    })
    (var-set next-submission-id (+ submission-id u1))
    (ok submission-id)
  )
)

;; Verify practice and mint carbon credits
(define-public (verify-practice (submission-id uint))
  (let
    (
      (verifier tx-sender)
      (submission (unwrap! (map-get? practice-submissions submission-id) err-not-found))
      (farmer (get farmer submission))
      (credit-amount (calculate-credits (get land-area submission) (get practice-type submission)))
      (credit-id (var-get next-credit-id))
      (current-balance (get-credit-balance farmer))
      (farmer-profile (unwrap! (map-get? farmers farmer) err-not-registered))
    )
    (asserts! (is-verifier verifier) err-not-verifier)
    (asserts! (is-eq (get status submission) "pending") err-already-verified)
    
    ;; Update submission status
    (map-set practice-submissions submission-id
      (merge submission {
        status: "verified",
        verifier: (some verifier)
      })
    )
    
    ;; Create credit record
    (map-set credits credit-id {
      owner: farmer,
      amount: credit-amount,
      practice-type: (get practice-type submission),
      verification-date: burn-block-height,
      verifier: verifier,
      active: true
    })
    
    ;; Update balances
    (map-set credit-balances farmer (+ current-balance credit-amount))
    
    ;; Update farmer profile
    (map-set farmers farmer
      (merge farmer-profile {
        total-credits-earned: (+ (get total-credits-earned farmer-profile) credit-amount)
      })
    )
    
    ;; Update global counters
    (var-set next-credit-id (+ credit-id u1))
    (var-set total-credits-issued (+ (var-get total-credits-issued) credit-amount))
    
    ;; Record verification history
    (map-set verification-history credit-id {
      submission-id: submission-id,
      verifier: verifier,
      decision: true,
      block-height: burn-block-height,
      notes: "Practice verified and credits issued"
    })
    
    (ok credit-id)
  )
)

;; Reject practice submission
(define-public (reject-practice (submission-id uint) (reason (string-ascii 200)))
  (let
    (
      (verifier tx-sender)
      (submission (unwrap! (map-get? practice-submissions submission-id) err-not-found))
    )
    (asserts! (is-verifier verifier) err-not-verifier)
    (asserts! (is-eq (get status submission) "pending") err-already-rejected)
    
    (map-set practice-submissions submission-id
      (merge submission {
        status: "rejected",
        verifier: (some verifier)
      })
    )
    
    (map-set verification-history submission-id {
      submission-id: submission-id,
      verifier: verifier,
      decision: false,
      block-height: burn-block-height,
      notes: reason
    })
    
    (ok true)
  )
)

;; Create marketplace listing
(define-public (create-listing (credit-amount uint) (price-per-credit uint))
  (let
    (
      (seller tx-sender)
      (listing-id (var-get next-listing-id))
      (current-balance (get-credit-balance seller))
      (total-price (* credit-amount price-per-credit))
    )
    (asserts! (> credit-amount u0) err-invalid-amount)
    (asserts! (> price-per-credit u0) err-invalid-price)
    (asserts! (>= current-balance credit-amount) err-insufficient-balance)
    (asserts! (is-some (map-get? farmers seller)) err-not-registered)
    
    ;; Deduct credits from seller's balance (escrowed in listing)
    (map-set credit-balances seller (- current-balance credit-amount))
    
    ;; Create listing
    (map-set listings listing-id {
      seller: seller,
      credit-amount: credit-amount,
      price-per-credit: price-per-credit,
      total-price: total-price,
      active: true,
      created-block: burn-block-height
    })
    
    (var-set next-listing-id (+ listing-id u1))
    (ok listing-id)
  )
)

;; Cancel marketplace listing
(define-public (cancel-listing (listing-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings listing-id) err-not-found))
      (seller (get seller listing))
      (credit-amount (get credit-amount listing))
      (current-balance (get-credit-balance seller))
    )
    (asserts! (is-eq tx-sender seller) err-unauthorized)
    (asserts! (get active listing) err-listing-not-active)
    
    ;; Return credits to seller
    (map-set credit-balances seller (+ current-balance credit-amount))
    
    ;; Deactivate listing
    (map-set listings listing-id
      (merge listing { active: false })
    )
    
    (ok true)
  )
)

;; Purchase credits from marketplace
(define-public (purchase-credits (listing-id uint))
  (let
    (
      (buyer tx-sender)
      (listing (unwrap! (map-get? listings listing-id) err-not-found))
      (seller (get seller listing))
      (credit-amount (get credit-amount listing))
      (total-price (get total-price listing))
      (platform-fee (calculate-platform-fee total-price))
      (seller-payment (- total-price platform-fee))
      (buyer-balance (get-credit-balance buyer))
    )
    (asserts! (get active listing) err-listing-not-active)
    (asserts! (not (is-eq buyer seller)) err-unauthorized)
    
    ;; Transfer STX from buyer to seller
    (unwrap! (stx-transfer? seller-payment buyer seller) err-payment-failed)
    
    ;; Transfer platform fee to contract owner
    (unwrap! (stx-transfer? platform-fee buyer contract-owner) err-payment-failed)
    
    ;; Transfer credits to buyer
    (map-set credit-balances buyer (+ buyer-balance credit-amount))
    
    ;; Deactivate listing
    (map-set listings listing-id
      (merge listing { active: false })
    )
    
    ;; Update trade counter
    (var-set total-trades (+ (var-get total-trades) u1))
    
    (ok true)
  )
)

;; Admin Functions

;; Add verifier
(define-public (add-verifier (new-verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verifiers new-verifier true)
    (ok true)
  )
)

;; Remove verifier
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verifiers verifier false)
    (ok true)
  )
)

;; Update platform fee
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u10) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; Deactivate farmer account
(define-public (deactivate-farmer (farmer principal))
  (let
    (
      (farmer-profile (unwrap! (map-get? farmers farmer) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set farmers farmer
      (merge farmer-profile { active: false })
    )
    (ok true)
  )
)

;; Reactivate farmer account
(define-public (reactivate-farmer (farmer principal))
  (let
    (
      (farmer-profile (unwrap! (map-get? farmers farmer) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set farmers farmer
      (merge farmer-profile { active: true })
    )
    (ok true)
  )
)

;; Initialize contract owner as first verifier
(map-set verifiers contract-owner true)

;; title: carbon-farming-marketplace
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

