;; VenturePool - Collaborative Investment Protocol
;; A quadratic funding mechanism for venture backing on Stacks

;; Constants
(define-constant system-controller tx-sender)
(define-constant err-controller-restricted (err u100))
(define-constant err-entity-not-found (err u101))
(define-constant err-entity-exists (err u102))
(define-constant err-invalid-value (err u103))
(define-constant err-pool-suspended (err u104))
(define-constant err-pool-expired (err u105))
(define-constant err-duplicate-stake (err u106))
(define-constant err-permission-denied (err u107))

;; Data Variables
(define-data-var pool-sequence uint u0)
(define-data-var protocol-rate-bps uint u200) ;; 2% (in basis points)

;; Data Maps
(define-map investment-pools
  uint
  {
    pool-label: (string-ascii 50),
    pool-description: (string-ascii 500),
    coordinator: principal,
    amplification-fund: uint,
    cumulative-stakes: uint,
    activation-block: uint,
    termination-block: uint,
    is-live: bool,
    is-settled: bool
  }
)

(define-map ventures
  { pool-id: uint, venture-id: uint }
  {
    originator: principal,
    venture-label: (string-ascii 50),
    venture-description: (string-ascii 500),
    stakes-received: uint,
    backer-tally: uint,
    is-live: bool
  }
)

(define-map venture-sequence
  uint
  uint
)

(define-map stake-registry
  { pool-id: uint, venture-id: uint, backer: principal }
  {
    stake-size: uint,
    stake-block: uint
  }
)

(define-map venture-backers
  { pool-id: uint, venture-id: uint }
  (list 1000 principal)
)

;; Read-only functions
(define-read-only (get-investment-pool (pool-id uint))
  (map-get? investment-pools pool-id)
)

(define-read-only (get-venture (pool-id uint) (venture-id uint))
  (map-get? ventures { pool-id: pool-id, venture-id: venture-id })
)

(define-read-only (get-stake-registry (pool-id uint) (venture-id uint) (backer principal))
  (map-get? stake-registry { pool-id: pool-id, venture-id: venture-id, backer: backer })
)

(define-read-only (get-pool-sequence)
  (var-get pool-sequence)
)

(define-read-only (get-venture-count (pool-id uint))
  (default-to u0 (map-get? venture-sequence pool-id))
)

;; Helper function for square root using lookup table approach
;; This calculates sqrt for common backer count values
(define-read-only (estimate-sqrt (n uint))
  (if (<= n u1)
    n
    (if (<= n u4)
      u2
      (if (<= n u9)
        u3
        (if (<= n u16)
          u4
          (if (<= n u25)
            u5
            (if (<= n u36)
              u6
              (if (<= n u49)
                u7
                (if (<= n u64)
                  u8
                  (if (<= n u81)
                    u9
                    (if (<= n u100)
                      u10
                      (if (<= n u144)
                        u12
                        (if (<= n u196)
                          u14
                          (if (<= n u256)
                            u16
                            (if (<= n u400)
                              u20
                              (if (<= n u625)
                                u25
                                (if (<= n u900)
                                  u30
                                  (if (<= n u1600)
                                    u40
                                    (if (<= n u2500)
                                      u50
                                      (if (<= n u10000)
                                        u100
                                        (if (<= n u40000)
                                          u200
                                          (if (<= n u90000)
                                            u300
                                            (if (<= n u160000)
                                              u400
                                              (if (<= n u1000000)
                                                u1000
                                                u1000
                                              )
                                            )
                                          )
                                        )
                                      )
                                    )
                                  )
                                )
                              )
                            )
                          )
                        )
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Calculate amplification bonus for a venture using quadratic formula
(define-read-only (determine-amplification (pool-id uint) (venture-id uint))
  (let
    (
      (pool-info (unwrap! (get-investment-pool pool-id) u0))
      (venture-info (unwrap! (get-venture pool-id venture-id) u0))
      (fund-available (get amplification-fund pool-info))
      (backer-count (get backer-tally venture-info))
    )
    ;; Quadratic funding formula: sqrt(backer-count) * base-amount
    ;; In production, calculate sum of sqrt of individual stakes
    (if (> backer-count u0)
      (* (estimate-sqrt backer-count) u1000000) ;; 1 STX per sqrt of backers
      u0
    )
  )
)

;; Public functions

;; Initialize a new investment pool
(define-public (establish-pool 
  (pool-label (string-ascii 50))
  (pool-description (string-ascii 500))
  (operation-blocks uint))
  (let
    (
      (next-pool-id (+ (var-get pool-sequence) u1))
      (activation-block stacks-block-height)
      (termination-block (+ stacks-block-height operation-blocks))
    )
    (map-set investment-pools next-pool-id {
      pool-label: pool-label,
      pool-description: pool-description,
      coordinator: tx-sender,
      amplification-fund: u0,
      cumulative-stakes: u0,
      activation-block: activation-block,
      termination-block: termination-block,
      is-live: true,
      is-settled: false
    })
    (var-set pool-sequence next-pool-id)
    (map-set venture-sequence next-pool-id u0)
    (ok next-pool-id)
  )
)

;; Contribute to amplification fund
(define-public (inject-capital (pool-id uint) (amount uint))
  (let
    (
      (pool-info (unwrap! (get-investment-pool pool-id) err-entity-not-found))
    )
    (asserts! (> amount u0) err-invalid-value)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set investment-pools pool-id
      (merge pool-info { amplification-fund: (+ (get amplification-fund pool-info) amount) })
    )
    (ok true)
  )
)

;; Add a venture to an investment pool
(define-public (propose-venture
  (pool-id uint)
  (venture-label (string-ascii 50))
  (venture-description (string-ascii 500)))
  (let
    (
      (pool-info (unwrap! (get-investment-pool pool-id) err-entity-not-found))
      (current-venture-count (get-venture-count pool-id))
      (next-venture-id (+ current-venture-count u1))
    )
    (asserts! (get is-live pool-info) err-pool-suspended)
    (asserts! (< stacks-block-height (get termination-block pool-info)) err-pool-expired)
    
    (map-set ventures 
      { pool-id: pool-id, venture-id: next-venture-id }
      {
        originator: tx-sender,
        venture-label: venture-label,
        venture-description: venture-description,
        stakes-received: u0,
        backer-tally: u0,
        is-live: true
      }
    )
    (map-set venture-sequence pool-id next-venture-id)
    (ok next-venture-id)
  )
)

;; Make stake in a venture
(define-public (commit-stake (pool-id uint) (venture-id uint) (amount uint))
  (let
    (
      (pool-info (unwrap! (get-investment-pool pool-id) err-entity-not-found))
      (venture-info (unwrap! (get-venture pool-id venture-id) err-entity-not-found))
      (existing-stake (get-stake-registry pool-id venture-id tx-sender))
    )
    (asserts! (get is-live pool-info) err-pool-suspended)
    (asserts! (>= stacks-block-height (get activation-block pool-info)) err-pool-suspended)
    (asserts! (< stacks-block-height (get termination-block pool-info)) err-pool-expired)
    (asserts! (> amount u0) err-invalid-value)
    (asserts! (is-none existing-stake) err-duplicate-stake)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record stake
    (map-set stake-registry
      { pool-id: pool-id, venture-id: venture-id, backer: tx-sender }
      { stake-size: amount, stake-block: stacks-block-height }
    )
    
    ;; Update venture stats
    (map-set ventures
      { pool-id: pool-id, venture-id: venture-id }
      (merge venture-info {
        stakes-received: (+ (get stakes-received venture-info) amount),
        backer-tally: (+ (get backer-tally venture-info) u1)
      })
    )
    
    ;; Update pool stats
    (map-set investment-pools pool-id
      (merge pool-info {
        cumulative-stakes: (+ (get cumulative-stakes pool-info) amount)
      })
    )
    
    (ok true)
  )
)

;; Finalize investment pool and enable distributions
(define-public (settle-pool (pool-id uint))
  (let
    (
      (pool-info (unwrap! (get-investment-pool pool-id) err-entity-not-found))
    )
    (asserts! (is-eq tx-sender (get coordinator pool-info)) err-permission-denied)
    (asserts! (>= stacks-block-height (get termination-block pool-info)) err-pool-suspended)
    (asserts! (not (get is-settled pool-info)) err-entity-exists)
    
    (map-set investment-pools pool-id
      (merge pool-info { is-settled: true, is-live: false })
    )
    (ok true)
  )
)

;; Collect funds (for venture originators after pool settles)
(define-public (collect-returns (pool-id uint) (venture-id uint))
  (let
    (
      (pool-info (unwrap! (get-investment-pool pool-id) err-entity-not-found))
      (venture-info (unwrap! (get-venture pool-id venture-id) err-entity-not-found))
      (amplification-bonus (determine-amplification pool-id venture-id))
      (total-payout (+ (get stakes-received venture-info) amplification-bonus))
    )
    (asserts! (is-eq tx-sender (get originator venture-info)) err-permission-denied)
    (asserts! (get is-settled pool-info) err-pool-suspended)
    
    ;; Transfer funds from contract to venture originator
    (try! (as-contract (stx-transfer? total-payout tx-sender (get originator venture-info))))
    
    ;; Mark venture as settled
    (map-set ventures
      { pool-id: pool-id, venture-id: venture-id }
      (merge venture-info { is-live: false })
    )
    
    (ok total-payout)
  )
)

;; Admin function to modify protocol rate
(define-public (adjust-protocol-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender system-controller) err-controller-restricted)
    (asserts! (<= new-rate u1000) err-invalid-value) ;; Max 10%
    (var-set protocol-rate-bps new-rate)
    (ok true)
  )
)