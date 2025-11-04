(define-constant contract-owner tx-sender)
(define-data-var paused bool false)

(define-read-only (get-owner)
  contract-owner)

(define-read-only (is-paused)
  (var-get paused))

(define-public (set-paused (new bool))
  (if (is-eq tx-sender contract-owner)
      (begin (var-set paused new) (ok true))
      (err u100)))

(define-public (require-active)
  (if (not (var-get paused))
      (ok true)
      (err u200)))
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-funds (err u102))
(define-constant err-campaign-not-active (err u103))
(define-constant err-campaign-ended (err u104))
(define-constant err-goal-not-reached (err u105))
(define-constant err-goal-already-reached (err u106))
(define-constant err-already-withdrawn (err u107))
(define-constant err-no-contribution (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-unauthorized (err u110))
(define-constant err-milestone-not-found (err u111))
(define-constant err-milestone-already-completed (err u112))
(define-constant err-milestone-not-completed (err u113))
(define-constant err-invalid-milestone-count (err u114))
(define-constant err-milestone-funds-exceeded (err u115))
(define-constant err-reward-not-found (err u116))
(define-constant err-reward-already-claimed (err u117))
(define-constant err-reward-sold-out (err u118))
(define-constant err-invalid-reward-tier (err u119))
(define-constant err-contribution-too-low (err u120))
(define-constant err-stretch-goal-not-found (err u121))
(define-constant err-invalid-stretch-goal (err u122))
(define-constant err-stretch-goal-exists (err u123))

(define-data-var campaign-counter uint u0)

(define-map campaigns
  { campaign-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    goal: uint,
    deadline: uint,
    raised: uint,
    withdrawn: bool,
    active: bool
  }
)

(define-map contributions
  { campaign-id: uint, contributor: principal }
  { amount: uint }
)

(define-map campaign-contributors
  { campaign-id: uint }
  { contributors: (list 1000 principal) }
)

(define-map campaign-milestones
  { campaign-id: uint }
  {
    milestone-count: uint,
    completed-milestones: uint,
    milestone-amounts: (list 10 uint),
    milestone-descriptions: (list 10 (string-ascii 200)),
    milestone-completed: (list 10 bool)
  }
)

(define-map milestone-withdrawals
  { campaign-id: uint, milestone-index: uint }
  { 
    withdrawn: bool,
    amount: uint,
    withdrawal-block: uint
  }
)

(define-map campaign-rewards
  { campaign-id: uint }
  {
    reward-count: uint,
    reward-tiers: (list 10 uint),
    reward-titles: (list 10 (string-ascii 100)),
    reward-descriptions: (list 10 (string-ascii 300)),
    reward-quantities: (list 10 uint),
    claimed-quantities: (list 10 uint)
  }
)

(define-map reward-claims
  { campaign-id: uint, contributor: principal, tier-index: uint }
  {
    claimed: bool,
    claim-block: uint,
    reward-amount: uint
  }
)

(define-map campaign-stretch-goals
  { campaign-id: uint }
  {
    stretch-goal-count: uint,
    stretch-targets: (list 5 uint),
    stretch-titles: (list 5 (string-ascii 100)),
    stretch-descriptions: (list 5 (string-ascii 300)),
    stretch-unlocked: (list 5 bool)
  }
)

(define-map stretch-goal-achievements
  { campaign-id: uint, stretch-index: uint }
  {
    unlocked: bool,
    unlock-block: uint,
    unlock-amount: uint
  }
)

(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

(define-read-only (get-contribution (campaign-id uint) (contributor principal))
  (map-get? contributions { campaign-id: campaign-id, contributor: contributor })
)

(define-read-only (get-campaign-contributors (campaign-id uint))
  (default-to 
    { contributors: (list) }
    (map-get? campaign-contributors { campaign-id: campaign-id })
  )
)

(define-read-only (get-current-campaign-id)
  (var-get campaign-counter)
)

(define-read-only (get-campaign-milestones (campaign-id uint))
  (map-get? campaign-milestones { campaign-id: campaign-id })
)

(define-read-only (get-milestone-withdrawal (campaign-id uint) (milestone-index uint))
  (map-get? milestone-withdrawals { campaign-id: campaign-id, milestone-index: milestone-index })
)

(define-read-only (get-campaign-rewards (campaign-id uint))
  (map-get? campaign-rewards { campaign-id: campaign-id })
)

(define-read-only (get-reward-claim (campaign-id uint) (contributor principal) (tier-index uint))
  (map-get? reward-claims { campaign-id: campaign-id, contributor: contributor, tier-index: tier-index })
)

(define-read-only (get-eligible-reward-tier (campaign-id uint) (contribution-amount uint))
  (match (get-campaign-rewards campaign-id)
    reward-data
      (let
        (
          (reward-tiers (get reward-tiers reward-data))
          (reward-count (get reward-count reward-data))
        )
        (fold check-tier-eligibility reward-tiers 
          { eligible-tier: none, tier-index: u0, contribution: contribution-amount }
        )
      )
    { eligible-tier: none, tier-index: u0, contribution: u0 }
  )
)

(define-private (check-tier-eligibility
  (tier-amount uint)
  (accumulator { eligible-tier: (optional uint), tier-index: uint, contribution: uint })
)
  (let
    (
      (current-index (get tier-index accumulator))
      (contribution-amt (get contribution accumulator))
    )
    (if (and (>= contribution-amt tier-amount) (> tier-amount u0))
      {
        eligible-tier: (some current-index),
        tier-index: (+ current-index u1),
        contribution: contribution-amt
      }
      {
        eligible-tier: (get eligible-tier accumulator),
        tier-index: (+ current-index u1),
        contribution: contribution-amt
      }
    )
  )
)

(define-read-only (get-reward-availability (campaign-id uint) (tier-index uint))
  (match (get-campaign-rewards campaign-id)
    reward-data
      (let
        (
          (quantities (get reward-quantities reward-data))
          (claimed-quantities (get claimed-quantities reward-data))
          (total-quantity (unwrap! (element-at quantities tier-index) u0))
          (claimed-quantity (unwrap! (element-at claimed-quantities tier-index) u0))
        )
        (if (> total-quantity claimed-quantity)
          (- total-quantity claimed-quantity)
          u0
        )
      )
    u0
  )
)

(define-read-only (get-campaign-stretch-goals (campaign-id uint))
  (map-get? campaign-stretch-goals { campaign-id: campaign-id })
)

(define-read-only (get-stretch-goal-achievement (campaign-id uint) (stretch-index uint))
  (map-get? stretch-goal-achievements { campaign-id: campaign-id, stretch-index: stretch-index })
)

(define-read-only (get-unlocked-stretch-goals (campaign-id uint))
  (match (get-campaign-stretch-goals campaign-id)
    stretch-data
      (let
        (
          (campaign (unwrap! (get-campaign campaign-id) u0))
          (raised (get raised campaign))
          (targets (get stretch-targets stretch-data))
        )
        (get unlocked-count (fold count-unlocked-goal targets { raised: raised, unlocked-count: u0 }))
      )
    u0
  )
)

(define-private (count-unlocked-goal
  (target uint)
  (accumulator { raised: uint, unlocked-count: uint })
)
  (let
    (
      (raised (get raised accumulator))
      (current-count (get unlocked-count accumulator))
    )
    (if (and (> target u0) (>= raised target))
      { raised: raised, unlocked-count: (+ current-count u1) }
      { raised: raised, unlocked-count: current-count }
    )
  )
)

(define-read-only (get-next-stretch-goal (campaign-id uint))
  (match (get-campaign-stretch-goals campaign-id)
    stretch-data
      (let
        (
          (campaign (unwrap! (get-campaign campaign-id) none))
          (raised (get raised campaign))
          (targets (get stretch-targets stretch-data))
        )
        (get next-goal (fold find-next-goal-fold targets { raised: raised, next-goal: none, index: u0 }))
      )
    none
  )
)

(define-private (find-next-goal-fold
  (target uint)
  (accumulator { raised: uint, next-goal: (optional uint), index: uint })
)
  (let
    (
      (raised (get raised accumulator))
      (current-next (get next-goal accumulator))
      (current-index (get index accumulator))
    )
    (if (is-some current-next)
      { raised: raised, next-goal: current-next, index: (+ current-index u1) }
      (if (and (> target u0) (> target raised))
        { raised: raised, next-goal: (some current-index), index: (+ current-index u1) }
        { raised: raised, next-goal: none, index: (+ current-index u1) }
      )
    )
  )
)

(define-read-only (get-available-milestone-funds (campaign-id uint))
  (match (get-campaign-milestones campaign-id)
    milestone-data
      (let
        (
          (campaign (unwrap! (get-campaign campaign-id) u0))
          (completed-count (get completed-milestones milestone-data))
          (milestone-amounts (get milestone-amounts milestone-data))
        )
        (if (> completed-count u0)
          (get total (fold calculate-available-funds
            milestone-amounts
            { completed: completed-count, total: u0, index: u0 }
          ))
          u0
        )
      )
    u0
  )
)

(define-private (calculate-available-funds 
  (amount uint) 
  (accumulator { completed: uint, total: uint, index: uint })
)
  (let
    (
      (current-index (get index accumulator))
      (completed-milestones (get completed accumulator))
    )
    (if (< current-index completed-milestones)
      {
        completed: completed-milestones,
        total: (+ (get total accumulator) amount),
        index: (+ current-index u1)
      }
      {
        completed: completed-milestones,
        total: (get total accumulator),
        index: (+ current-index u1)
      }
    )
  )
)

(define-read-only (is-campaign-successful (campaign-id uint))
  (match (get-campaign campaign-id)
    campaign-data (>= (get raised campaign-data) (get goal campaign-data))
    false
  )
)

(define-read-only (is-campaign-expired (campaign-id uint))
  (match (get-campaign campaign-id)
    campaign-data (> stacks-block-height (get deadline campaign-data))
    false
  )
)

(define-read-only (can-withdraw (campaign-id uint))
  (match (get-campaign campaign-id)
    campaign-data 
      (and 
        (get active campaign-data)
        (not (get withdrawn campaign-data))
        (is-campaign-successful campaign-id)
      )
    false
  )
)

(define-read-only (can-refund (campaign-id uint))
  (and 
    (is-campaign-expired campaign-id)
    (not (is-campaign-successful campaign-id))
  )
)

(define-public (create-campaign 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (goal uint)
  (duration uint)
)
  (let
    (
      (campaign-id (+ (var-get campaign-counter) u1))
      (deadline (+ stacks-block-height duration))
    )
    (asserts! (> goal u0) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-amount)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        goal: goal,
        deadline: deadline,
        raised: u0,
        withdrawn: false,
        active: true
      }
    )
    
    (map-set campaign-contributors
      { campaign-id: campaign-id }
      { contributors: (list) }
    )
    
    (var-set campaign-counter campaign-id)
    (ok campaign-id)
  )
)

(define-public (create-milestone-campaign
  (title (string-ascii 100))
  (description (string-ascii 500))
  (goal uint)
  (duration uint)
  (milestone-amounts (list 10 uint))
  (milestone-descriptions (list 10 (string-ascii 200)))
)
  (let
    (
      (campaign-id (+ (var-get campaign-counter) u1))
      (deadline (+ stacks-block-height duration))
      (milestone-count (len milestone-amounts))
      (total-milestone-amount (fold + milestone-amounts u0))
    )
    (asserts! (> goal u0) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-amount)
    (asserts! (and (> milestone-count u0) (<= milestone-count u10)) err-invalid-milestone-count)
    (asserts! (is-eq goal total-milestone-amount) err-milestone-funds-exceeded)
    (asserts! (is-eq (len milestone-descriptions) milestone-count) err-invalid-milestone-count)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        goal: goal,
        deadline: deadline,
        raised: u0,
        withdrawn: false,
        active: true
      }
    )
    
    (map-set campaign-contributors
      { campaign-id: campaign-id }
      { contributors: (list) }
    )
    
    (map-set campaign-milestones
      { campaign-id: campaign-id }
      {
        milestone-count: milestone-count,
        completed-milestones: u0,
        milestone-amounts: milestone-amounts,
        milestone-descriptions: milestone-descriptions,
        milestone-completed: (list false false false false false false false false false false)
      }
    )
    
    (var-set campaign-counter campaign-id)
    (ok campaign-id)
  )
)

(define-public (set-campaign-rewards
  (campaign-id uint)
  (reward-tiers (list 10 uint))
  (reward-titles (list 10 (string-ascii 100)))
  (reward-descriptions (list 10 (string-ascii 300)))
  (reward-quantities (list 10 uint))
)
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-not-found))
      (reward-count (len reward-tiers))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (get active campaign) err-campaign-not-active)
    (asserts! (and (> reward-count u0) (<= reward-count u10)) err-invalid-reward-tier)
    (asserts! (is-eq (len reward-titles) reward-count) err-invalid-reward-tier)
    (asserts! (is-eq (len reward-descriptions) reward-count) err-invalid-reward-tier)
    (asserts! (is-eq (len reward-quantities) reward-count) err-invalid-reward-tier)
    
    (map-set campaign-rewards
      { campaign-id: campaign-id }
      {
        reward-count: reward-count,
        reward-tiers: reward-tiers,
        reward-titles: reward-titles,
        reward-descriptions: reward-descriptions,
        reward-quantities: reward-quantities,
        claimed-quantities: (list u0 u0 u0 u0 u0 u0 u0 u0 u0 u0)
      }
    )
    
    (ok true)
  )
)

(define-public (set-stretch-goals
  (campaign-id uint)
  (stretch-targets (list 5 uint))
  (stretch-titles (list 5 (string-ascii 100)))
  (stretch-descriptions (list 5 (string-ascii 300)))
)
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-not-found))
      (stretch-count (len stretch-targets))
      (base-goal (get goal campaign))
      (existing-stretch (get-campaign-stretch-goals campaign-id))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (get active campaign) err-campaign-not-active)
    (asserts! (is-none existing-stretch) err-stretch-goal-exists)
    (asserts! (and (> stretch-count u0) (<= stretch-count u5)) err-invalid-stretch-goal)
    (asserts! (is-eq (len stretch-titles) stretch-count) err-invalid-stretch-goal)
    (asserts! (is-eq (len stretch-descriptions) stretch-count) err-invalid-stretch-goal)
    
    (let
      (
        (first-target (unwrap! (element-at stretch-targets u0) err-invalid-stretch-goal))
      )
      (asserts! (> first-target base-goal) err-invalid-stretch-goal)
      
      (map-set campaign-stretch-goals
        { campaign-id: campaign-id }
        {
          stretch-goal-count: stretch-count,
          stretch-targets: stretch-targets,
          stretch-titles: stretch-titles,
          stretch-descriptions: stretch-descriptions,
          stretch-unlocked: (list false false false false false)
        }
      )
      
      (ok true)
    )
  )
)

(define-private (check-and-unlock-stretch-goals (campaign-id uint) (raised-amount uint))
  (match (get-campaign-stretch-goals campaign-id)
    stretch-data
      (let
        (
          (targets (get stretch-targets stretch-data))
          (result (fold unlock-goal-fold targets { campaign-id: campaign-id, raised: raised-amount, index: u0 }))
        )
        (ok u0)
      )
    (ok u0)
  )
)

(define-private (unlock-goal-fold
  (target uint)
  (accumulator { campaign-id: uint, raised: uint, index: uint })
)
  (let
    (
      (campaign-id (get campaign-id accumulator))
      (raised-amount (get raised accumulator))
      (current-index (get index accumulator))
      (existing-achievement (get-stretch-goal-achievement campaign-id current-index))
    )
    (begin
      (if (and (> target u0) (>= raised-amount target) (is-none existing-achievement))
        (map-set stretch-goal-achievements
          { campaign-id: campaign-id, stretch-index: current-index }
          {
            unlocked: true,
            unlock-block: stacks-block-height,
            unlock-amount: raised-amount
          }
        )
        false
      )
      { campaign-id: campaign-id, raised: raised-amount, index: (+ current-index u1) }
    )
  )
)

(define-public (contribute (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-not-found))
      (current-contribution (default-to { amount: u0 } 
        (get-contribution campaign-id tx-sender)))
      (contributors-data (get-campaign-contributors campaign-id))
      (current-contributors (get contributors contributors-data))
    )
    (asserts! (get active campaign) err-campaign-not-active)
    (asserts! (< stacks-block-height (get deadline campaign)) err-campaign-ended)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (not (is-campaign-successful campaign-id)) err-goal-already-reached)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set contributions
      { campaign-id: campaign-id, contributor: tx-sender }
      { amount: (+ (get amount current-contribution) amount) }
    )
    
    (if (is-eq (get amount current-contribution) u0)
      (map-set campaign-contributors
        { campaign-id: campaign-id }
        { contributors: (unwrap! (as-max-len? (append current-contributors tx-sender) u1000) err-invalid-amount) }
      )
      true
    )
    
    (let
      (
        (new-raised (+ (get raised campaign) amount))
      )
      (map-set campaigns
        { campaign-id: campaign-id }
        (merge campaign { raised: new-raised })
      )
      
      (unwrap-panic (check-and-unlock-stretch-goals campaign-id new-raised))
      
      (ok true)
    )
  )
)

(define-public (withdraw-funds (campaign-id uint))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (can-withdraw campaign-id) err-goal-not-reached)
    
    (try! (as-contract (stx-transfer? (get raised campaign) tx-sender (get creator campaign))))
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { withdrawn: true, active: false })
    )
    
    (ok (get raised campaign))
  )
)

(define-public (get-refund (campaign-id uint))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-not-found))
      (contribution (unwrap! (get-contribution campaign-id tx-sender) err-no-contribution))
      (refund-amount (get amount contribution))
    )
    (asserts! (can-refund campaign-id) err-goal-already-reached)
    (asserts! (> refund-amount u0) err-no-contribution)
    
    (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))
    
    (map-delete contributions { campaign-id: campaign-id, contributor: tx-sender })
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { raised: (- (get raised campaign) refund-amount) })
    )
    
    (ok refund-amount)
  )
)

(define-public (cancel-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (get active campaign) err-campaign-not-active)
    (asserts! (not (get withdrawn campaign)) err-already-withdrawn)
    
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { active: false })
    )
    
    (ok true)
  )
)

(define-public (refund-all-contributors (campaign-id uint))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-not-found))
      (contributors-data (get-campaign-contributors campaign-id))
      (contributors-list (get contributors contributors-data))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (can-refund campaign-id) err-goal-already-reached)
    
    (fold refund-contributor contributors-list (ok u0))
  )
)

(define-private (refund-contributor (contributor principal) (previous-result (response uint uint)))
  (match previous-result
    success-val
      (match (get-contribution (var-get campaign-counter) contributor)
        contribution-data
          (let ((refund-amount (get amount contribution-data)))
            (if (> refund-amount u0)
              (match (as-contract (stx-transfer? refund-amount tx-sender contributor))
                success (ok (+ success-val refund-amount))
                error (err error)
              )
              (ok success-val)
            )
          )
        (ok success-val)
      )
    error-val (err error-val)
  )
)

(define-read-only (get-campaign-status (campaign-id uint))
  (match (get-campaign campaign-id)
    campaign-data
      (if (not (get active campaign-data))
        "cancelled"
        (if (get withdrawn campaign-data)
          "completed"
          (if (is-campaign-expired campaign-id)
            (if (is-campaign-successful campaign-id)
              "successful-expired"
              "failed"
            )
            (if (is-campaign-successful campaign-id)
              "successful"
              "active"
            )
          )
        )
      )
    "not-found"
  )
)

(define-read-only (get-campaign-progress (campaign-id uint))
  (match (get-campaign campaign-id)
    campaign-data
      (let
        (
          (goal (get goal campaign-data))
          (raised (get raised campaign-data))
        )
        (if (> goal u0)
          (/ (* raised u100) goal)
          u0
        )
      )
    u0
  )
)

(define-public (complete-milestone (campaign-id uint) (milestone-index uint))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-not-found))
      (milestone-data (unwrap! (get-campaign-milestones campaign-id) err-milestone-not-found))
      (milestone-count (get milestone-count milestone-data))
      (completed-milestones (get completed-milestones milestone-data))
      (milestone-completed-list (get milestone-completed milestone-data))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (get active campaign) err-campaign-not-active)
    (asserts! (< milestone-index milestone-count) err-milestone-not-found)
    (asserts! (is-campaign-successful campaign-id) err-goal-not-reached)
    (asserts! (is-eq milestone-index completed-milestones) err-milestone-already-completed)
    
    (let
      (
        (new-completed-count (+ completed-milestones u1))
      )
      (map-set campaign-milestones
        { campaign-id: campaign-id }
        (merge milestone-data 
          { 
            completed-milestones: new-completed-count
          }
        )
      )
      
      (ok new-completed-count)
    )
  )
)

(define-public (withdraw-milestone-funds (campaign-id uint) (milestone-index uint))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-not-found))
      (milestone-data (unwrap! (get-campaign-milestones campaign-id) err-milestone-not-found))
      (milestone-count (get milestone-count milestone-data))
      (milestone-completed-list (get milestone-completed milestone-data))
      (milestone-amounts (get milestone-amounts milestone-data))
      (existing-withdrawal (get-milestone-withdrawal campaign-id milestone-index))
    )
    (asserts! (is-eq tx-sender (get creator campaign)) err-unauthorized)
    (asserts! (get active campaign) err-campaign-not-active)
    (asserts! (< milestone-index milestone-count) err-milestone-not-found)
    (asserts! (> (get completed-milestones milestone-data) milestone-index) err-milestone-not-completed)
    (asserts! (is-none existing-withdrawal) err-already-withdrawn)
    
    (let
      (
        (withdrawal-amount (unwrap! (element-at milestone-amounts milestone-index) err-milestone-not-found))
      )
      (try! (as-contract (stx-transfer? withdrawal-amount tx-sender (get creator campaign))))
      
      (map-set milestone-withdrawals
        { campaign-id: campaign-id, milestone-index: milestone-index }
        {
          withdrawn: true,
          amount: withdrawal-amount,
          withdrawal-block: stacks-block-height
        }
      )
      
      (ok withdrawal-amount)
    )
  )
)

(define-public (claim-reward (campaign-id uint) (tier-index uint))
  (let
    (
      (campaign (unwrap! (get-campaign campaign-id) err-not-found))
      (reward-data (unwrap! (get-campaign-rewards campaign-id) err-reward-not-found))
      (contribution (unwrap! (get-contribution campaign-id tx-sender) err-no-contribution))
      (reward-count (get reward-count reward-data))
      (reward-tiers (get reward-tiers reward-data))
      (reward-quantities (get reward-quantities reward-data))
      (claimed-quantities (get claimed-quantities reward-data))
      (existing-claim (get-reward-claim campaign-id tx-sender tier-index))
    )
    (asserts! (< tier-index reward-count) err-reward-not-found)
    (asserts! (is-campaign-successful campaign-id) err-goal-not-reached)
    (asserts! (is-none existing-claim) err-reward-already-claimed)
    
    (let
      (
        (tier-amount (unwrap! (element-at reward-tiers tier-index) err-reward-not-found))
        (contribution-amount (get amount contribution))
        (total-quantity (unwrap! (element-at reward-quantities tier-index) err-reward-not-found))
        (claimed-quantity (unwrap! (element-at claimed-quantities tier-index) err-reward-not-found))
      )
      (asserts! (>= contribution-amount tier-amount) err-contribution-too-low)
      (asserts! (> total-quantity u0) err-reward-sold-out)
      
      (let
        (
          (new-claimed-quantity (+ claimed-quantity u1))
        )
        (map-set reward-claims
          { campaign-id: campaign-id, contributor: tx-sender, tier-index: tier-index }
          {
            claimed: true,
            claim-block: stacks-block-height,
            reward-amount: tier-amount
          }
        )
        
        (ok tier-index)
      )
    )
  )
)
