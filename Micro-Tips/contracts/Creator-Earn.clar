;; CreatorTips: Decentralized Content Creator Monetization Smart Contract
;;
;; A blockchain-based platform enabling direct peer-to-peer financial support between
;; content consumers and digital creators through secure, transparent micro-tipping.
;; Provides real-time earnings analytics, automated revenue distribution, content
;; lifecycle management, and comprehensive creator dashboards without traditional
;; payment processor intermediaries. Designed for streamers, artists, writers,
;; podcasters, educators, and all forms of digital content creators.

;; Application error codes for comprehensive error handling
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-TIP-AMOUNT (err u101))
(define-constant ERR-CONTENT-NOT-FOUND (err u102))
(define-constant ERR-CONTENT-ALREADY-EXISTS (err u103))
(define-constant ERR-PAYMENT-TRANSFER-FAILED (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-INVALID-PARAMETER-VALUE (err u106))
(define-constant ERR-SYSTEM-UNDER-MAINTENANCE (err u107))
(define-constant ERR-ZERO-AMOUNT-NOT-ALLOWED (err u108))
(define-constant ERR-CONTENT-IS-DISABLED (err u109))
(define-constant ERR-INVALID-CONTENT-IDENTIFIER (err u110))
(define-constant ERR-INVALID-TITLE-LENGTH (err u111))
(define-constant ERR-INVALID-DESCRIPTION-LENGTH (err u112))
(define-constant ERR-INVALID-MESSAGE-LENGTH (err u113))
(define-constant ERR-INVALID-WALLET-ADDRESS (err u114))

;; Core platform configuration variables
(define-data-var contract-owner-address principal tx-sender)
(define-data-var platform-fee-rate-basis-points uint u250) ;; 2.5% platform commission
(define-data-var system-maintenance-enabled bool false)
(define-data-var total-collected-platform-fees uint u0)

;; Primary data storage for published content and creator information
(define-map content-registry-database
  { unique-content-id: (string-ascii 64) }
  {
    creator-wallet-address: principal,
    published-content-title: (string-ascii 256),
    content-description-text: (string-utf8 1024),
    content-publication-timestamp: uint,
    total-earnings-accumulated: uint,
    number-of-tips-received: uint,
    content-visibility-status: bool
  }
)

;; Detailed transaction logs for individual tip payments
(define-map supporter-tip-records
  { unique-content-id: (string-ascii 64), tipper-wallet-address: principal }
  {
    contribution-amount-microstack: uint,
    tip-transaction-timestamp: uint,
    optional-supporter-note: (optional (string-utf8 280))
  }
)

;; Creator revenue tracking and withdrawal management
(define-map creator-balance-accounts
  { creator-principal-address: principal }
  { available-withdrawal-balance: uint }
)

;; Administrative access verification helper
(define-private (validate-contract-owner-permissions)
  (is-eq tx-sender (var-get contract-owner-address))
)

;; System operational status checker
(define-private (verify-system-availability)
  (not (var-get system-maintenance-enabled))
)

;; Combined admin and system status validation
(define-private (ensure-admin-access-and-system-online)
  (begin
    (asserts! (validate-contract-owner-permissions) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (verify-system-availability) ERR-SYSTEM-UNDER-MAINTENANCE)
    (ok true)
  )
)

;; Calculate platform commission from tip amount
(define-private (calculate-platform-fee-amount (tip-amount-microstack uint))
  (/ (* tip-amount-microstack (var-get platform-fee-rate-basis-points)) u10000)
)

;; Calculate creator's net earnings after platform fee deduction
(define-private (calculate-creator-net-payment (tip-amount-microstack uint))
  (- tip-amount-microstack (calculate-platform-fee-amount tip-amount-microstack))
)

;; Add earnings to creator's withdrawable balance
(define-private (increment-creator-balance (creator-address principal) (earnings-to-add uint))
  (let (
    (current-balance-record (default-to { available-withdrawal-balance: u0 } 
                            (map-get? creator-balance-accounts { creator-principal-address: creator-address })))
  )
    (map-set creator-balance-accounts
      { creator-principal-address: creator-address }
      { available-withdrawal-balance: (+ (get available-withdrawal-balance current-balance-record) earnings-to-add) }
    )
  )
)

;; Update content statistics after receiving a tip
(define-private (refresh-content-engagement-stats 
  (unique-content-id (string-ascii 64)) 
  (tip-amount-microstack uint)
)
  (let (
    (existing-content-data (unwrap! (map-get? content-registry-database { unique-content-id: unique-content-id }) 
                                   ERR-CONTENT-NOT-FOUND))
  )
    (map-set content-registry-database
      { unique-content-id: unique-content-id }
      (merge existing-content-data {
        total-earnings-accumulated: (+ (get total-earnings-accumulated existing-content-data) tip-amount-microstack),
        number-of-tips-received: (+ (get number-of-tips-received existing-content-data) u1)
      })
    )
    (ok true)
  )
)

;; Validate content identifier meets format requirements
(define-private (is-valid-content-identifier (unique-content-id (string-ascii 64)))
  (and 
    (>= (len unique-content-id) u1)
    (<= (len unique-content-id) u64)
  )
)

;; Validate content title meets length requirements
(define-private (is-valid-content-title (published-content-title (string-ascii 256)))
  (and 
    (>= (len published-content-title) u1)
    (<= (len published-content-title) u256)
  )
)

;; Validate content description meets length requirements
(define-private (is-valid-content-description (content-description-text (string-utf8 1024)))
  (and 
    (>= (len content-description-text) u1)
    (<= (len content-description-text) u1024)
  )
)

;; Validate optional supporter message format
(define-private (is-valid-supporter-message (optional-supporter-note (optional (string-utf8 280))))
  (match optional-supporter-note
    message-content (and (>= (len message-content) u0) (<= (len message-content) u280))
    true
  )
)

;; Validate wallet address is not zero address
(define-private (is-valid-wallet-address (wallet-address principal))
  (not (is-eq wallet-address 'SP000000000000000000002Q6VF78))
)

;; Transfer contract ownership to new administrator
(define-public (change-contract-ownership (new-owner-address principal))
  (begin
    (asserts! (validate-contract-owner-permissions) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-wallet-address new-owner-address) ERR-INVALID-WALLET-ADDRESS)
    
    (var-set contract-owner-address new-owner-address)
    (ok true)
  )
)

;; Modify platform commission rate
(define-public (update-platform-fee-percentage (new-fee-rate-basis-points uint))
  (begin
    (asserts! (validate-contract-owner-permissions) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-fee-rate-basis-points u1000) ERR-INVALID-PARAMETER-VALUE) ;; Max 10%
    
    (var-set platform-fee-rate-basis-points new-fee-rate-basis-points)
    (ok true)
  )
)

;; Enable or disable system maintenance mode
(define-public (set-maintenance-mode-status (maintenance-active bool))
  (begin
    (asserts! (validate-contract-owner-permissions) ERR-UNAUTHORIZED-ACCESS)
    
    (var-set system-maintenance-enabled maintenance-active)
    (ok true)
  )
)

;; Withdraw accumulated platform fees to specified address
(define-public (transfer-platform-fees (recipient-wallet-address principal))
  (let (
    (accumulated-fees-balance (var-get total-collected-platform-fees))
  )
    (begin
      (asserts! (validate-contract-owner-permissions) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (is-valid-wallet-address recipient-wallet-address) ERR-INVALID-WALLET-ADDRESS)
      (asserts! (> accumulated-fees-balance u0) ERR-INSUFFICIENT-FUNDS)
      
      (asserts! (is-ok (as-contract (stx-transfer? accumulated-fees-balance tx-sender recipient-wallet-address))) 
                ERR-PAYMENT-TRANSFER-FAILED)
      
      (var-set total-collected-platform-fees u0)
      (ok accumulated-fees-balance)
    )
  )
)

;; Register new content on the platform
(define-public (create-content-listing 
  (unique-content-id (string-ascii 64))
  (published-content-title (string-ascii 256))
  (content-description-text (string-utf8 1024))
)
  (begin
    (asserts! (verify-system-availability) ERR-SYSTEM-UNDER-MAINTENANCE)
    (asserts! (is-valid-content-identifier unique-content-id) ERR-INVALID-CONTENT-IDENTIFIER)
    (asserts! (is-valid-content-title published-content-title) ERR-INVALID-TITLE-LENGTH)
    (asserts! (is-valid-content-description content-description-text) ERR-INVALID-DESCRIPTION-LENGTH)
    (asserts! (is-none (map-get? content-registry-database { unique-content-id: unique-content-id })) 
              ERR-CONTENT-ALREADY-EXISTS)
    
    (map-set content-registry-database
      { unique-content-id: unique-content-id }
      {
        creator-wallet-address: tx-sender,
        published-content-title: published-content-title,
        content-description-text: content-description-text,
        content-publication-timestamp: block-height,
        total-earnings-accumulated: u0,
        number-of-tips-received: u0,
        content-visibility-status: true
      }
    )
    (ok true)
  )
)

;; Modify existing content information
(define-public (modify-content-details
  (unique-content-id (string-ascii 64))
  (new-content-title (string-ascii 256))
  (new-description-text (string-utf8 1024))
  (updated-visibility-status bool)
)
  (let (
    (current-content-data (unwrap! (map-get? content-registry-database { unique-content-id: unique-content-id }) 
                                  ERR-CONTENT-NOT-FOUND))
  )
    (begin
      (asserts! (verify-system-availability) ERR-SYSTEM-UNDER-MAINTENANCE)
      (asserts! (is-valid-content-identifier unique-content-id) ERR-INVALID-CONTENT-IDENTIFIER)
      (asserts! (is-valid-content-title new-content-title) ERR-INVALID-TITLE-LENGTH)
      (asserts! (is-valid-content-description new-description-text) ERR-INVALID-DESCRIPTION-LENGTH)
      (asserts! (is-eq tx-sender (get creator-wallet-address current-content-data)) ERR-UNAUTHORIZED-ACCESS)
      
      (map-set content-registry-database
        { unique-content-id: unique-content-id }
        (merge current-content-data {
          published-content-title: new-content-title,
          content-description-text: new-description-text,
          content-visibility-status: updated-visibility-status
        })
      )
      (ok true)
    )
  )
)

;; Process tip payment to content creator
(define-public (submit-creator-tip
  (unique-content-id (string-ascii 64))
  (tip-amount-microstack uint)
  (optional-supporter-note (optional (string-utf8 280)))
)
  (let (
    (target-content-data (unwrap! (map-get? content-registry-database { unique-content-id: unique-content-id }) 
                                 ERR-CONTENT-NOT-FOUND))
    (content-creator-address (get creator-wallet-address target-content-data))
    (calculated-platform-fee (calculate-platform-fee-amount tip-amount-microstack))
    (creator-earnings-amount (calculate-creator-net-payment tip-amount-microstack))
  )
    (begin
      (asserts! (verify-system-availability) ERR-SYSTEM-UNDER-MAINTENANCE)
      (asserts! (is-valid-content-identifier unique-content-id) ERR-INVALID-CONTENT-IDENTIFIER)
      (asserts! (is-valid-supporter-message optional-supporter-note) ERR-INVALID-MESSAGE-LENGTH)
      (asserts! (get content-visibility-status target-content-data) ERR-CONTENT-IS-DISABLED)
      (asserts! (> tip-amount-microstack u0) ERR-ZERO-AMOUNT-NOT-ALLOWED)
      (asserts! (> creator-earnings-amount u0) ERR-INVALID-TIP-AMOUNT)
      
      ;; Transfer tip to contract for processing
      (asserts! (is-ok (stx-transfer? tip-amount-microstack tx-sender (as-contract tx-sender))) 
                ERR-PAYMENT-TRANSFER-FAILED)
      
      ;; Accumulate platform commission fees
      (var-set total-collected-platform-fees (+ (var-get total-collected-platform-fees) calculated-platform-fee))
      
      ;; Credit creator account with net earnings
      (increment-creator-balance content-creator-address creator-earnings-amount)
      
      ;; Log tip transaction details
      (map-set supporter-tip-records
        { unique-content-id: unique-content-id, tipper-wallet-address: tx-sender }
        {
          contribution-amount-microstack: tip-amount-microstack,
          tip-transaction-timestamp: block-height,
          optional-supporter-note: optional-supporter-note
        }
      )
      
      ;; Update content performance metrics
      (unwrap! (refresh-content-engagement-stats unique-content-id tip-amount-microstack) ERR-CONTENT-NOT-FOUND)
      
      (ok true)
    )
  )
)

;; Allow creators to withdraw their accumulated earnings
(define-public (process-creator-earnings-withdrawal)
  (let (
    (creator-account-data (default-to { available-withdrawal-balance: u0 } 
                          (map-get? creator-balance-accounts { creator-principal-address: tx-sender })))
    (withdrawal-amount (get available-withdrawal-balance creator-account-data))
  )
    (begin
      (asserts! (verify-system-availability) ERR-SYSTEM-UNDER-MAINTENANCE)
      (asserts! (> withdrawal-amount u0) ERR-INSUFFICIENT-FUNDS)
      
      ;; Transfer available balance to creator
      (asserts! (is-ok (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender))) 
                ERR-PAYMENT-TRANSFER-FAILED)
      
      ;; Reset creator balance after successful withdrawal
      (map-set creator-balance-accounts
        { creator-principal-address: tx-sender }
        { available-withdrawal-balance: u0 }
      )
      
      (ok withdrawal-amount)
    )
  )
)

;; Retrieve complete content information
(define-read-only (fetch-content-information (unique-content-id (string-ascii 64)))
  (map-get? content-registry-database { unique-content-id: unique-content-id })
)

;; Retrieve specific tip transaction details
(define-read-only (fetch-tip-transaction-data 
  (unique-content-id (string-ascii 64)) 
  (tipper-wallet-address principal)
)
  (map-get? supporter-tip-records { unique-content-id: unique-content-id, tipper-wallet-address: tipper-wallet-address })
)

;; Get creator's current withdrawable balance
(define-read-only (fetch-creator-balance-data (creator-principal-address principal))
  (default-to { available-withdrawal-balance: u0 } 
              (map-get? creator-balance-accounts { creator-principal-address: creator-principal-address }))
)

;; Get current platform commission rate
(define-read-only (fetch-current-platform-fee-rate)
  (var-get platform-fee-rate-basis-points)
)

;; Get total accumulated platform fees
(define-read-only (fetch-total-platform-revenue)
  (var-get total-collected-platform-fees)
)

;; Check if system is in maintenance mode
(define-read-only (fetch-maintenance-mode-status)
  (var-get system-maintenance-enabled)
)

;; Get current contract owner address
(define-read-only (fetch-contract-owner-address)
  (var-get contract-owner-address)
)

;; Calculate fee breakdown for a given tip amount
(define-read-only (calculate-tip-distribution-breakdown (tip-amount-microstack uint))
  (let (
    (platform-fee-amount (calculate-platform-fee-amount tip-amount-microstack))
    (creator-net-amount (calculate-creator-net-payment tip-amount-microstack))
  )
    {
      original-tip-amount: tip-amount-microstack,
      platform-commission-fee: platform-fee-amount,
      creator-receives-amount: creator-net-amount,
      fee-rate-in-basis-points: (var-get platform-fee-rate-basis-points)
    }
  )
)

;; Initialize contract with default configuration
(begin
  (var-set contract-owner-address tx-sender)
  (var-set platform-fee-rate-basis-points u250)
  (var-set system-maintenance-enabled false)
)