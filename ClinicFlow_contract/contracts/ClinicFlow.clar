;; title: ClinicFlow
;; version: 1.0.0
;; summary: Telehealth protocol tokenizing remote healthcare adoption
;; description: A protocol for tokenizing remote healthcare adoption, digital health platforms,
;;              and virtual care infrastructure through synthetic derivatives

;; traits
;;

;; token definitions
(define-fungible-token clinicflow-token)
(define-fungible-token health-derivative)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-PROVIDER-NOT-FOUND (err u103))
(define-constant ERR-PATIENT-NOT-FOUND (err u104))
(define-constant ERR-DERIVATIVE-NOT-FOUND (err u105))
(define-constant ERR-ALREADY-REGISTERED (err u106))
(define-constant ERR-CONSULTATION-NOT-FOUND (err u107))
(define-constant ERR-INVALID-STATUS (err u108))
(define-constant ERR-EXPIRED (err u109))

;; Derivative types
(define-constant DERIVATIVE-TYPE-ADOPTION u1)
(define-constant DERIVATIVE-TYPE-PLATFORM u2)
(define-constant DERIVATIVE-TYPE-INFRASTRUCTURE u3)

;; Consultation statuses
(define-constant STATUS-SCHEDULED u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-CANCELLED u4)

;; data vars
(define-data-var total-providers uint u0)
(define-data-var total-patients uint u0)
(define-data-var total-consultations uint u0)
(define-data-var total-derivatives uint u0)
(define-data-var platform-fee-rate uint u25) ;; 2.5% = 25 basis points
(define-data-var min-stake-amount uint u1000000) ;; Minimum stake in microunits
(define-data-var derivative-collateral-ratio uint u150) ;; 150% collateralization

;; data maps
;; Healthcare Provider Registry
(define-map providers
  principal
  {
    name: (string-ascii 64),
    specialty: (string-ascii 32),
    license-id: (string-ascii 32),
    registered-at: uint,
    total-consultations: uint,
    rating: uint,
    is-active: bool,
    staked-amount: uint
  }
)

;; Patient Registry
(define-map patients
  principal
  {
    registered-at: uint,
    total-consultations: uint,
    health-score: uint,
    is-active: bool
  }
)

;; Virtual Consultations
(define-map consultations
  uint
  {
    patient: principal,
    provider: principal,
    scheduled-at: uint,
    duration-minutes: uint,
    status: uint,
    fee: uint,
    notes-hash: (buff 32),
    created-at: uint
  }
)

;; Synthetic Derivatives for Healthcare Metrics
(define-map derivatives
  uint
  {
    creator: principal,
    derivative-type: uint,
    underlying-metric: (string-ascii 64),
    collateral-amount: uint,
    issued-amount: uint,
    strike-value: uint,
    expiry-block: uint,
    is-active: bool
  }
)

;; User derivative positions
(define-map derivative-positions
  { holder: principal, derivative-id: uint }
  {
    amount: uint,
    entry-price: uint,
    created-at: uint
  }
)

;; Platform metrics for derivative pricing
(define-map platform-metrics
  (string-ascii 64)
  {
    current-value: uint,
    last-updated: uint,
    update-count: uint
  }
)

;; public functions

;; Register as a healthcare provider
(define-public (register-provider (name (string-ascii 64)) (specialty (string-ascii 32)) (license-id (string-ascii 32)))
  (let
    (
      (caller tx-sender)
      (current-count (var-get total-providers))
    )
    (asserts! (is-none (map-get? providers caller)) ERR-ALREADY-REGISTERED)
    (map-set providers caller {
      name: name,
      specialty: specialty,
      license-id: license-id,
      registered-at: stacks-block-height,
      total-consultations: u0,
      rating: u0,
      is-active: true,
      staked-amount: u0
    })
    (var-set total-providers (+ current-count u1))
    (ok true)
  )
)

;; Register as a patient
(define-public (register-patient)
  (let
    (
      (caller tx-sender)
      (current-count (var-get total-patients))
    )
    (asserts! (is-none (map-get? patients caller)) ERR-ALREADY-REGISTERED)
    (map-set patients caller {
      registered-at: stacks-block-height,
      total-consultations: u0,
      health-score: u100,
      is-active: true
    })
    (var-set total-patients (+ current-count u1))
    (ok true)
  )
)

;; Provider stakes tokens to participate
(define-public (stake-tokens (amount uint))
  (let
    (
      (caller tx-sender)
      (provider-data (unwrap! (map-get? providers caller) ERR-PROVIDER-NOT-FOUND))
      (current-stake (get staked-amount provider-data))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (ft-transfer? clinicflow-token amount caller (as-contract tx-sender)))
    (map-set providers caller (merge provider-data { staked-amount: (+ current-stake amount) }))
    (ok true)
  )
)

;; Provider unstakes tokens
(define-public (unstake-tokens (amount uint))
  (let
    (
      (caller tx-sender)
      (provider-data (unwrap! (map-get? providers caller) ERR-PROVIDER-NOT-FOUND))
      (current-stake (get staked-amount provider-data))
    )
    (asserts! (>= current-stake amount) ERR-INSUFFICIENT-BALANCE)
    (try! (as-contract (ft-transfer? clinicflow-token amount tx-sender caller)))
    (map-set providers caller (merge provider-data { staked-amount: (- current-stake amount) }))
    (ok true)
  )
)

;; Schedule a consultation
(define-public (schedule-consultation (provider principal) (scheduled-at uint) (duration-minutes uint) (fee uint))
  (let
    (
      (caller tx-sender)
      (consultation-id (+ (var-get total-consultations) u1))
      (patient-data (unwrap! (map-get? patients caller) ERR-PATIENT-NOT-FOUND))
      (provider-data (unwrap! (map-get? providers provider) ERR-PROVIDER-NOT-FOUND))
    )
    (asserts! (get is-active provider-data) ERR-NOT-AUTHORIZED)
    (asserts! (> fee u0) ERR-INVALID-AMOUNT)

    ;; Transfer fee to contract
    (try! (ft-transfer? clinicflow-token fee caller (as-contract tx-sender)))

    (map-set consultations consultation-id {
      patient: caller,
      provider: provider,
      scheduled-at: scheduled-at,
      duration-minutes: duration-minutes,
      status: STATUS-SCHEDULED,
      fee: fee,
      notes-hash: 0x0000000000000000000000000000000000000000000000000000000000000000,
      created-at: stacks-block-height
    })
    (var-set total-consultations consultation-id)
    (ok consultation-id)
  )
)

;; Start a consultation
(define-public (start-consultation (consultation-id uint))
  (let
    (
      (caller tx-sender)
      (consultation (unwrap! (map-get? consultations consultation-id) ERR-CONSULTATION-NOT-FOUND))
    )
    (asserts! (is-eq (get provider consultation) caller) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status consultation) STATUS-SCHEDULED) ERR-INVALID-STATUS)

    (map-set consultations consultation-id (merge consultation { status: STATUS-IN-PROGRESS }))
    (ok true)
  )
)

;; Complete a consultation
(define-public (complete-consultation (consultation-id uint) (notes-hash (buff 32)))
  (let
    (
      (caller tx-sender)
      (consultation (unwrap! (map-get? consultations consultation-id) ERR-CONSULTATION-NOT-FOUND))
      (provider (get provider consultation))
      (fee (get fee consultation))
      (platform-fee (/ (* fee (var-get platform-fee-rate)) u1000))
      (provider-payment (- fee platform-fee))
      (provider-data (unwrap! (map-get? providers provider) ERR-PROVIDER-NOT-FOUND))
      (patient-data (unwrap! (map-get? patients (get patient consultation)) ERR-PATIENT-NOT-FOUND))
    )
    (asserts! (is-eq provider caller) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status consultation) STATUS-IN-PROGRESS) ERR-INVALID-STATUS)

    ;; Transfer payment to provider
    (try! (as-contract (ft-transfer? clinicflow-token provider-payment tx-sender provider)))

    ;; Update consultation
    (map-set consultations consultation-id (merge consultation {
      status: STATUS-COMPLETED,
      notes-hash: notes-hash
    }))

    ;; Update provider stats
    (map-set providers provider (merge provider-data {
      total-consultations: (+ (get total-consultations provider-data) u1)
    }))

    ;; Update patient stats
    (map-set patients (get patient consultation) (merge patient-data {
      total-consultations: (+ (get total-consultations patient-data) u1)
    }))

    (ok true)
  )
)

;; Cancel a consultation
(define-public (cancel-consultation (consultation-id uint))
  (let
    (
      (caller tx-sender)
      (consultation (unwrap! (map-get? consultations consultation-id) ERR-CONSULTATION-NOT-FOUND))
      (patient (get patient consultation))
      (fee (get fee consultation))
    )
    (asserts! (or (is-eq patient caller) (is-eq (get provider consultation) caller)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status consultation) STATUS-SCHEDULED) ERR-INVALID-STATUS)

    ;; Refund patient
    (try! (as-contract (ft-transfer? clinicflow-token fee tx-sender patient)))

    (map-set consultations consultation-id (merge consultation { status: STATUS-CANCELLED }))
    (ok true)
  )
)

;; Create a synthetic derivative
(define-public (create-derivative (derivative-type uint) (underlying-metric (string-ascii 64)) (collateral-amount uint) (strike-value uint) (duration-blocks uint))
  (let
    (
      (caller tx-sender)
      (derivative-id (+ (var-get total-derivatives) u1))
      (required-collateral (/ (* collateral-amount (var-get derivative-collateral-ratio)) u100))
      (issued-amount (/ (* collateral-amount u100) (var-get derivative-collateral-ratio)))
    )
    (asserts! (or (is-eq derivative-type DERIVATIVE-TYPE-ADOPTION)
                  (or (is-eq derivative-type DERIVATIVE-TYPE-PLATFORM)
                      (is-eq derivative-type DERIVATIVE-TYPE-INFRASTRUCTURE))) ERR-INVALID-AMOUNT)
    (asserts! (>= collateral-amount (var-get min-stake-amount)) ERR-INVALID-AMOUNT)

    ;; Lock collateral
    (try! (ft-transfer? clinicflow-token collateral-amount caller (as-contract tx-sender)))

    ;; Mint derivative tokens
    (try! (ft-mint? health-derivative issued-amount caller))

    (map-set derivatives derivative-id {
      creator: caller,
      derivative-type: derivative-type,
      underlying-metric: underlying-metric,
      collateral-amount: collateral-amount,
      issued-amount: issued-amount,
      strike-value: strike-value,
      expiry-block: (+ stacks-block-height duration-blocks),
      is-active: true
    })

    (map-set derivative-positions { holder: caller, derivative-id: derivative-id } {
      amount: issued-amount,
      entry-price: strike-value,
      created-at: stacks-block-height
    })

    (var-set total-derivatives derivative-id)
    (ok derivative-id)
  )
)

;; Settle a derivative at expiry
(define-public (settle-derivative (derivative-id uint))
  (let
    (
      (caller tx-sender)
      (derivative (unwrap! (map-get? derivatives derivative-id) ERR-DERIVATIVE-NOT-FOUND))
      (position (unwrap! (map-get? derivative-positions { holder: caller, derivative-id: derivative-id }) ERR-DERIVATIVE-NOT-FOUND))
      (metric-data (map-get? platform-metrics (get underlying-metric derivative)))
      (current-value (default-to u0 (match metric-data m (some (get current-value m)) none)))
      (strike (get strike-value derivative))
      (holder-amount (get amount position))
    )
    (asserts! (get is-active derivative) ERR-INVALID-STATUS)
    (asserts! (>= stacks-block-height (get expiry-block derivative)) ERR-INVALID-STATUS)

    ;; Burn derivative tokens
    (try! (ft-burn? health-derivative holder-amount caller))

    ;; Calculate and transfer settlement
    (if (> current-value strike)
      ;; In the money - holder gets proportional collateral
      (let
        (
          (payout-ratio (/ (* (- current-value strike) u100) strike))
          (payout (/ (* (get collateral-amount derivative) payout-ratio) u100))
          (actual-payout (if (> payout (get collateral-amount derivative)) (get collateral-amount derivative) payout))
        )
        (try! (as-contract (ft-transfer? clinicflow-token actual-payout tx-sender caller)))
        (ok actual-payout)
      )
      ;; Out of the money - return remaining collateral to creator
      (if (is-eq caller (get creator derivative))
        (begin
          (try! (as-contract (ft-transfer? clinicflow-token (get collateral-amount derivative) tx-sender caller)))
          (ok (get collateral-amount derivative))
        )
        (ok u0)
      )
    )
  )
)

;; Update platform metrics (admin only)
(define-public (update-metric (metric-name (string-ascii 64)) (new-value uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (let
      (
        (existing (map-get? platform-metrics metric-name))
        (update-count (default-to u0 (match existing m (some (get update-count m)) none)))
      )
      (map-set platform-metrics metric-name {
        current-value: new-value,
        last-updated: stacks-block-height,
        update-count: (+ update-count u1)
      })
      (ok true)
    )
  )
)

;; Transfer derivative tokens
(define-public (transfer-derivative-tokens (amount uint) (recipient principal))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (ft-transfer? health-derivative amount tx-sender recipient))
    (ok true)
  )
)

;; Mint initial tokens (admin only - for initial distribution)
(define-public (mint-tokens (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (try! (ft-mint? clinicflow-token amount recipient))
    (ok true)
  )
)

;; Update platform fee rate (admin only)
(define-public (set-platform-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-rate u100) ERR-INVALID-AMOUNT) ;; Max 10%
    (var-set platform-fee-rate new-rate)
    (ok true)
  )
)

;; Update collateral ratio (admin only)
(define-public (set-collateral-ratio (new-ratio uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (>= new-ratio u100) ERR-INVALID-AMOUNT) ;; Min 100%
    (var-set derivative-collateral-ratio new-ratio)
    (ok true)
  )
)

;; read only functions

;; Get provider information
(define-read-only (get-provider (provider principal))
  (map-get? providers provider)
)

;; Get patient information
(define-read-only (get-patient (patient principal))
  (map-get? patients patient)
)

;; Get consultation details
(define-read-only (get-consultation (consultation-id uint))
  (map-get? consultations consultation-id)
)

;; Get derivative details
(define-read-only (get-derivative (derivative-id uint))
  (map-get? derivatives derivative-id)
)

;; Get derivative position
(define-read-only (get-derivative-position (holder principal) (derivative-id uint))
  (map-get? derivative-positions { holder: holder, derivative-id: derivative-id })
)

;; Get platform metric
(define-read-only (get-platform-metric (metric-name (string-ascii 64)))
  (map-get? platform-metrics metric-name)
)

;; Get total providers
(define-read-only (get-total-providers)
  (var-get total-providers)
)

;; Get total patients
(define-read-only (get-total-patients)
  (var-get total-patients)
)

;; Get total consultations
(define-read-only (get-total-consultations)
  (var-get total-consultations)
)

;; Get total derivatives
(define-read-only (get-total-derivatives)
  (var-get total-derivatives)
)

;; Get platform fee rate
(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate)
)

;; Get collateral ratio
(define-read-only (get-collateral-ratio)
  (var-get derivative-collateral-ratio)
)

;; Get token balance
(define-read-only (get-balance (account principal))
  (ft-get-balance clinicflow-token account)
)

;; Get derivative token balance
(define-read-only (get-derivative-balance (account principal))
  (ft-get-balance health-derivative account)
)

;; Check if derivative is expired
(define-read-only (is-derivative-expired (derivative-id uint))
  (match (map-get? derivatives derivative-id)
    derivative (>= stacks-block-height (get expiry-block derivative))
    false
  )
)

;; Calculate derivative value
(define-read-only (calculate-derivative-value (derivative-id uint))
  (match (map-get? derivatives derivative-id)
    derivative
      (let
        (
          (metric-data (map-get? platform-metrics (get underlying-metric derivative)))
          (current-value (default-to u0 (match metric-data m (some (get current-value m)) none)))
          (strike (get strike-value derivative))
        )
        (if (> current-value strike)
          (some (- current-value strike))
          (some u0)
        )
      )
    none
  )
)

;; private functions
;; (No private functions needed for current implementation)
