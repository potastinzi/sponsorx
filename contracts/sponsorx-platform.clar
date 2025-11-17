;; SponsorX - Decentralized Brand Sponsorship Platform
;; A transparent platform connecting brands with influencers through smart contract-based deals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-campaign-closed (err u104))
(define-constant err-campaign-active (err u105))
(define-constant err-already-applied (err u106))
(define-constant err-not-approved (err u107))
(define-constant err-milestone-exists (err u108))
(define-constant err-invalid-status (err u109))
(define-constant err-insufficient-funds (err u110))
(define-constant err-platform-paused (err u111))
(define-constant err-invalid-params (err u112))

;; Data Variables
(define-data-var platform-fee uint u250) ;; 2.5% (basis points)
(define-data-var platform-paused bool false)
(define-data-var campaign-nonce uint u0)
(define-data-var application-nonce uint u0)
(define-data-var milestone-nonce uint u0)
(define-data-var min-campaign-budget uint u1000000) ;; 1 STX minimum

;; Campaign Status
(define-constant status-active u1)
(define-constant status-funded u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)

;; Application Status
(define-constant app-status-pending u1)
(define-constant app-status-approved u2)
(define-constant app-status-rejected u3)

;; Milestone Status
(define-constant milestone-pending u1)
(define-constant milestone-submitted u2)
(define-constant milestone-approved u3)
(define-constant milestone-disputed u4)

;; Data Maps
(define-map campaigns
  { campaign-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    budget: uint,
    escrow-balance: uint,
    category: (string-ascii 50),
    start-height: uint,
    end-height: uint,
    status: uint,
    total-milestones: uint,
    completed-milestones: uint,
    assigned-influencer: (optional principal)
  }
)

(define-map influencer-profiles
  { influencer: principal }
  {
    registered-height: uint,
    total-campaigns: uint,
    completed-campaigns: uint,
    reputation-score: uint,
    total-earnings: uint,
    portfolio-url: (string-utf8 200)
  }
)

(define-map applications
  { application-id: uint }
  {
    campaign-id: uint,
    influencer: principal,
    proposal: (string-utf8 500),
    proposed-timeline: uint,
    status: uint,
    applied-height: uint,
    response-height: (optional uint)
  }
)

(define-map milestones
  { milestone-id: uint }
  {
    campaign-id: uint,
    influencer: principal,
    milestone-number: uint,
    description: (string-utf8 300),
    payment-amount: uint,
    proof-url: (optional (string-utf8 200)),
    status: uint,
    submitted-height: (optional uint),
    approved-height: (optional uint)
  }
)

(define-map campaign-applications
  { campaign-id: uint, influencer: principal }
  { application-id: uint }
)

(define-map influencer-earnings
  { influencer: principal }
  { total-earned: uint, available-balance: uint }
)

;; Private Functions
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee)) u10000)
)

(define-private (is-campaign-creator (campaign-id uint) (caller principal))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (is-eq (get creator campaign) caller)
    false
  )
)

(define-private (is-campaign-active (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (is-eq (get status campaign) status-active)
    false
  )
)

;; Admin Functions
(define-public (initialize-platform (initial-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-fee initial-fee)
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-params) ;; Max 10%
    (var-set platform-fee new-fee)
    (ok true)
  )
)

(define-public (pause-platform)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-paused true)
    (ok true)
  )
)

(define-public (unpause-platform)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-paused false)
    (ok true)
  )
)

(define-public (update-min-budget (new-min uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-campaign-budget new-min)
    (ok true)
  )
)

;; Influencer Functions
(define-public (register-influencer (portfolio-url (string-utf8 200)))
  (let
    (
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    (asserts! (not (var-get platform-paused)) err-platform-paused)
    (asserts! (is-none (map-get? influencer-profiles { influencer: caller })) err-invalid-status)
    (map-set influencer-profiles
      { influencer: caller }
      {
        registered-height: current-height,
        total-campaigns: u0,
        completed-campaigns: u0,
        reputation-score: u100,
        total-earnings: u0,
        portfolio-url: portfolio-url
      }
    )
    (ok true)
  )
)

(define-public (update-portfolio (new-url (string-utf8 200)))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? influencer-profiles { influencer: caller }) err-not-found))
    )
    (map-set influencer-profiles
      { influencer: caller }
      (merge profile { portfolio-url: new-url })
    )
    (ok true)
  )
)

;; Campaign Functions
(define-public (create-campaign 
    (title (string-ascii 100))
    (description (string-utf8 500))
    (budget uint)
    (category (string-ascii 50))
    (duration uint)
  )
  (let
    (
      (campaign-id (+ (var-get campaign-nonce) u1))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    (asserts! (not (var-get platform-paused)) err-platform-paused)
    (asserts! (>= budget (var-get min-campaign-budget)) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-params)
    (try! (stx-transfer? budget caller (as-contract tx-sender)))
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        creator: caller,
        title: title,
        description: description,
        budget: budget,
        escrow-balance: budget,
        category: category,
        start-height: current-height,
        end-height: (+ current-height duration),
        status: status-active,
        total-milestones: u0,
        completed-milestones: u0,
        assigned-influencer: none
      }
    )
    (var-set campaign-nonce campaign-id)
    (ok campaign-id)
  )
)

(define-public (cancel-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get creator campaign) caller) err-unauthorized)
    (asserts! (is-eq (get status campaign) status-active) err-invalid-status)
    (asserts! (is-none (get assigned-influencer campaign)) err-campaign-active)
    (try! (as-contract (stx-transfer? (get escrow-balance campaign) tx-sender caller)))
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { status: status-cancelled, escrow-balance: u0 })
    )
    (ok true)
  )
)

(define-public (apply-to-campaign 
    (campaign-id uint)
    (proposal (string-utf8 500))
    (timeline uint)
  )
  (let
    (
      (application-id (+ (var-get application-nonce) u1))
      (caller tx-sender)
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (not (var-get platform-paused)) err-platform-paused)
    (asserts! (is-some (map-get? influencer-profiles { influencer: caller })) err-not-found)
    (asserts! (is-eq (get status campaign) status-active) err-campaign-closed)
    (asserts! (is-none (map-get? campaign-applications { campaign-id: campaign-id, influencer: caller })) err-already-applied)
    (map-set applications
      { application-id: application-id }
      {
        campaign-id: campaign-id,
        influencer: caller,
        proposal: proposal,
        proposed-timeline: timeline,
        status: app-status-pending,
        applied-height: current-height,
        response-height: none
      }
    )
    (map-set campaign-applications
      { campaign-id: campaign-id, influencer: caller }
      { application-id: application-id }
    )
    (var-set application-nonce application-id)
    (ok application-id)
  )
)

(define-public (approve-application (application-id uint))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) err-not-found))
      (campaign-id (get campaign-id application))
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (get creator campaign) caller) err-unauthorized)
    (asserts! (is-eq (get status application) app-status-pending) err-invalid-status)
    (asserts! (is-none (get assigned-influencer campaign)) err-campaign-active)
    (map-set applications
      { application-id: application-id }
      (merge application { status: app-status-approved, response-height: (some current-height) })
    )
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { 
        status: status-in-progress, 
        assigned-influencer: (some (get influencer application)) 
      })
    )
    (ok true)
  )
)

(define-public (reject-application (application-id uint))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) err-not-found))
      (campaign (unwrap! (map-get? campaigns { campaign-id: (get campaign-id application) }) err-not-found))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (get creator campaign) caller) err-unauthorized)
    (asserts! (is-eq (get status application) app-status-pending) err-invalid-status)
    (map-set applications
      { application-id: application-id }
      (merge application { status: app-status-rejected, response-height: (some current-height) })
    )
    (ok true)
  )
)

;; Milestone Functions
(define-public (create-milestone
    (campaign-id uint)
    (description (string-utf8 300))
    (payment-amount uint)
  )
  (let
    (
      (milestone-id (+ (var-get milestone-nonce) u1))
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get creator campaign) caller) err-unauthorized)
    (asserts! (is-some (get assigned-influencer campaign)) err-not-approved)
    (asserts! (<= payment-amount (get escrow-balance campaign)) err-insufficient-funds)
    (map-set milestones
      { milestone-id: milestone-id }
      {
        campaign-id: campaign-id,
        influencer: (unwrap-panic (get assigned-influencer campaign)),
        milestone-number: (+ (get total-milestones campaign) u1),
        description: description,
        payment-amount: payment-amount,
        proof-url: none,
        status: milestone-pending,
        submitted-height: none,
        approved-height: none
      }
    )
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { total-milestones: (+ (get total-milestones campaign) u1) })
    )
    (var-set milestone-nonce milestone-id)
    (ok milestone-id)
  )
)

(define-public (submit-milestone (milestone-id uint) (proof-url (string-utf8 200)))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (get influencer milestone) caller) err-unauthorized)
    (asserts! (is-eq (get status milestone) milestone-pending) err-invalid-status)
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone { 
        proof-url: (some proof-url), 
        status: milestone-submitted,
        submitted-height: (some current-height)
      })
    )
    (ok true)
  )
)

(define-public (approve-milestone (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
      (campaign (unwrap! (map-get? campaigns { campaign-id: (get campaign-id milestone) }) err-not-found))
      (caller tx-sender)
      (payment-amount (get payment-amount milestone))
      (platform-fee-amount (calculate-platform-fee payment-amount))
      (influencer-payment (- payment-amount platform-fee-amount))
      (influencer (get influencer milestone))
      (earnings (default-to { total-earned: u0, available-balance: u0 } 
                 (map-get? influencer-earnings { influencer: influencer })))
      (profile (unwrap! (map-get? influencer-profiles { influencer: influencer }) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (get creator campaign) caller) err-unauthorized)
    (asserts! (is-eq (get status milestone) milestone-submitted) err-invalid-status)
    (try! (as-contract (stx-transfer? influencer-payment tx-sender influencer)))
    (try! (as-contract (stx-transfer? platform-fee-amount tx-sender contract-owner)))
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone { status: milestone-approved, approved-height: (some current-height) })
    )
    (map-set campaigns
      { campaign-id: (get campaign-id milestone) }
      (merge campaign { 
        completed-milestones: (+ (get completed-milestones campaign) u1),
        escrow-balance: (- (get escrow-balance campaign) payment-amount)
      })
    )
    (map-set influencer-earnings
      { influencer: influencer }
      {
        total-earned: (+ (get total-earned earnings) influencer-payment),
        available-balance: (+ (get available-balance earnings) influencer-payment)
      }
    )
    (map-set influencer-profiles
      { influencer: influencer }
      (merge profile { total-earnings: (+ (get total-earnings profile) influencer-payment) })
    )
    (ok true)
  )
)

(define-public (dispute-milestone (milestone-id uint) (reason (string-utf8 300)))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
      (campaign (unwrap! (map-get? campaigns { campaign-id: (get campaign-id milestone) }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get creator campaign) caller) err-unauthorized)
    (asserts! (is-eq (get status milestone) milestone-submitted) err-invalid-status)
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone { status: milestone-disputed })
    )
    (ok true)
  )
)

(define-public (close-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (caller tx-sender)
      (influencer (unwrap! (get assigned-influencer campaign) err-not-approved))
      (profile (unwrap! (map-get? influencer-profiles { influencer: influencer }) err-not-found))
    )
    (asserts! (is-eq (get creator campaign) caller) err-unauthorized)
    (asserts! (is-eq (get status campaign) status-in-progress) err-invalid-status)
    (asserts! (is-eq (get total-milestones campaign) (get completed-milestones campaign)) err-invalid-status)
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { status: status-completed })
    )
    (map-set influencer-profiles
      { influencer: influencer }
      (merge profile { 
        completed-campaigns: (+ (get completed-campaigns profile) u1),
        reputation-score: (+ (get reputation-score profile) u10)
      })
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-campaign-details (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

(define-read-only (get-influencer-profile (influencer principal))
  (map-get? influencer-profiles { influencer: influencer })
)

(define-read-only (get-application-details (application-id uint))
  (map-get? applications { application-id: application-id })
)

(define-read-only (get-milestone-details (milestone-id uint))
  (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-campaign-application (campaign-id uint) (influencer principal))
  (map-get? campaign-applications { campaign-id: campaign-id, influencer: influencer })
)

(define-read-only (get-influencer-earnings (influencer principal))
  (map-get? influencer-earnings { influencer: influencer })
)

(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

(define-read-only (get-platform-status)
  (var-get platform-paused)
)

(define-read-only (get-campaign-count)
  (var-get campaign-nonce)
)

(define-read-only (get-application-count)
  (var-get application-nonce)
)

(define-read-only (get-milestone-count)
  (var-get milestone-nonce)
)

(define-read-only (calculate-fee (amount uint))
  (calculate-platform-fee amount)
)

;; title: sponsorx-platform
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

