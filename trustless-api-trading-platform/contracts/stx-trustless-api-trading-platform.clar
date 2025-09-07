;; Decentralized API Marketplace Powered by Smart Contracts
;; A comprehensive marketplace for API services with subscription management

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-API-NOT-FOUND (err u101))
(define-constant ERR-INVALID-INPUT (err u102))
(define-constant ERR-INSUFFICIENT-BALANCE (err u103))
(define-constant ERR-SUBSCRIPTION-NOT-FOUND (err u104))
(define-constant ERR-SUBSCRIPTION-EXPIRED (err u105))
(define-constant ERR-ALREADY-SUBSCRIBED (err u106))
(define-constant ERR-API-NOT-ACTIVE (err u107))
(define-constant ERR-INVALID-PRICING (err u108))
(define-constant ERR-WITHDRAWAL-FAILED (err u109))

;; Data Variables
(define-data-var next-api-id uint u1)
(define-data-var next-subscription-id uint u1)
(define-data-var marketplace-fee-rate uint u250) ;; 2.5% (250 basis points)
(define-data-var platform-revenue uint u0)

;; Data Maps

;; API Services Registry
(define-map api-services
  { api-id: uint }
  {
    name: (string-ascii 128),
    description: (string-utf8 512),
    provider: principal,
    endpoint-url: (string-ascii 256),
    category: (string-ascii 64),
    pricing-model: (string-ascii 32), ;; "per-call", "subscription", "tiered"
    price-per-call: uint, ;; in microSTX
    monthly-price: uint, ;; in microSTX
    rate-limit: uint, ;; calls per minute
    is-active: bool,
    created-at: uint,
    updated-at: uint,
    total-subscribers: uint,
    total-revenue: uint,
    average-rating: uint, ;; 0-500 (representing 0.0-5.0 stars)
    total-ratings: uint
  }
)

;; API Subscriptions
(define-map subscriptions
  { subscription-id: uint }
  {
    api-id: uint,
    subscriber: principal,
    subscription-type: (string-ascii 32), ;; "monthly", "yearly", "lifetime"
    start-block: uint,
    end-block: uint,
    calls-remaining: uint,
    total-calls-made: uint,
    amount-paid: uint,
    is-active: bool,
    auto-renew: bool
  }
)

;; User-API Subscription Mapping (to avoid circular dependencies)
(define-map user-api-subscriptions
  { user: principal, api-id: uint }
  { subscription-id: uint }
)

;; User API Keys (for authentication)
(define-map api-keys
  { user: principal, api-id: uint }
  { 
    key-hash: (buff 32),
    created-at: uint,
    last-used: uint,
    calls-made: uint
  }
)

;; API Categories
(define-map api-categories
  { category: (string-ascii 64) }
  { description: (string-utf8 128), is-active: bool }
)

;; Provider Statistics
(define-map provider-stats
  { provider: principal }
  {
    total-apis: uint,
    total-revenue: uint,
    total-subscribers: uint,
    average-rating: uint
  }
)

;; Usage Analytics
(define-map usage-analytics
  { api-id: uint, period: uint } ;; period = block-height / 1440 (daily)
  {
    total-calls: uint,
    unique-users: uint,
    revenue: uint
  }
)

;; API Reviews and Ratings
(define-map api-reviews
  { api-id: uint, reviewer: principal }
  {
    rating: uint, ;; 1-5 stars (multiplied by 100)
    review-text: (string-utf8 256),
    created-at: uint
  }
)

;; Revenue Withdrawals
(define-map pending-withdrawals
  { provider: principal }
  { amount: uint, last-withdrawal: uint }
)

;; Public Read Functions

;; Get API service information
(define-read-only (get-api-service (api-id uint))
  (map-get? api-services { api-id: api-id })
)

;; Get subscription information
(define-read-only (get-subscription (subscription-id uint))
  (map-get? subscriptions { subscription-id: subscription-id })
)

;; Get user's subscription for specific API (simplified approach)
(define-read-only (get-user-subscription (user principal) (api-id uint))
  (match (map-get? user-api-subscriptions { user: user, api-id: api-id })
    mapping (map-get? subscriptions { subscription-id: (get subscription-id mapping) })
    none
  )
)

;; Check if user has active subscription for API
(define-read-only (has-active-subscription (user principal) (api-id uint))
  (match (get-user-subscription user api-id)
    subscription (and 
      (get is-active subscription)
      (> (get end-block subscription) stacks-block-height))
    false
  )
)

;; Get API key for user and API
(define-read-only (get-api-key (user principal) (api-id uint))
  (map-get? api-keys { user: user, api-id: api-id })
)

;; Get provider statistics
(define-read-only (get-provider-stats (provider principal))
  (map-get? provider-stats { provider: provider })
)

;; Get marketplace fee rate
(define-read-only (get-marketplace-fee-rate)
  (var-get marketplace-fee-rate)
)

;; Get platform revenue
(define-read-only (get-platform-revenue)
  (var-get platform-revenue)
)

;; Check if API is active and accessible
(define-read-only (can-access-api (user principal) (api-id uint))
  (match (get-api-service api-id)
    api-service (and 
      (get is-active api-service)
      (has-active-subscription user api-id))
    false
  )
)

;; Public Write Functions

;; Register new API service
(define-public (register-api-service
  (name (string-ascii 128))
  (description (string-utf8 512))
  (endpoint-url (string-ascii 256))
  (category (string-ascii 64))
  (pricing-model (string-ascii 32))
  (price-per-call uint)
  (monthly-price uint)
  (rate-limit uint)
)
  (let ((api-id (var-get next-api-id)))
    ;; Validate inputs
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (> (len endpoint-url) u0) ERR-INVALID-INPUT)
    (asserts! (> rate-limit u0) ERR-INVALID-INPUT)
    
    ;; Validate pricing
    (asserts! (or 
      (and (is-eq pricing-model "per-call") (> price-per-call u0))
      (and (is-eq pricing-model "subscription") (> monthly-price u0))
      (is-eq pricing-model "tiered")
    ) ERR-INVALID-PRICING)
    
    ;; Register API service
    (map-set api-services
      { api-id: api-id }
      {
        name: name,
        description: description,
        provider: tx-sender,
        endpoint-url: endpoint-url,
        category: category,
        pricing-model: pricing-model,
        price-per-call: price-per-call,
        monthly-price: monthly-price,
        rate-limit: rate-limit,
        is-active: true,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        total-subscribers: u0,
        total-revenue: u0,
        average-rating: u0,
        total-ratings: u0
      }
    )
    
    ;; Update provider statistics
    (update-provider-stats tx-sender u1 u0 u0 u0)
    
    ;; Increment API ID counter
    (var-set next-api-id (+ api-id u1))
    
    (ok api-id)
  )
)

;; Subscribe to API service
(define-public (subscribe-to-api 
  (api-id uint)
  (subscription-type (string-ascii 32))
  (auto-renew bool)
)
  (let (
    (api-service (unwrap! (get-api-service api-id) ERR-API-NOT-FOUND))
    (subscription-id (var-get next-subscription-id))
    (subscription-price (calculate-subscription-price api-service subscription-type))
    (marketplace-fee (/ (* subscription-price (var-get marketplace-fee-rate)) u10000))
    (provider-payment (- subscription-price marketplace-fee))
    (subscription-duration (get-subscription-duration subscription-type))
    (end-block (+ stacks-block-height subscription-duration))
  )
    ;; Validate API is active
    (asserts! (get is-active api-service) ERR-API-NOT-ACTIVE)
    
    ;; Check if user already has active subscription
    (asserts! (not (has-active-subscription tx-sender api-id)) ERR-ALREADY-SUBSCRIBED)
    
    ;; Transfer payment from subscriber
    (try! (stx-transfer? subscription-price tx-sender (as-contract tx-sender)))
    
    ;; Create subscription record
    (map-set subscriptions
      { subscription-id: subscription-id }
      {
        api-id: api-id,
        subscriber: tx-sender,
        subscription-type: subscription-type,
        start-block: stacks-block-height,
        end-block: end-block,
        calls-remaining: (get-calls-allowance subscription-type),
        total-calls-made: u0,
        amount-paid: subscription-price,
        is-active: true,
        auto-renew: auto-renew
      }
    )
    
    ;; Create user-api subscription mapping
    (map-set user-api-subscriptions
      { user: tx-sender, api-id: api-id }
      { subscription-id: subscription-id }
    )
    
    ;; Generate API key for user
    (generate-api-key tx-sender api-id)
    
    ;; Update API service statistics
    (update-api-stats api-id u1 subscription-price)
    
    ;; Update provider statistics
    (update-provider-stats (get provider api-service) u0 provider-payment u1 u0)
    
    ;; Update platform revenue
    (var-set platform-revenue (+ (var-get platform-revenue) marketplace-fee))
    
    ;; Increment subscription ID counter
    (var-set next-subscription-id (+ subscription-id u1))
    
    (ok subscription-id)
  )
)

;; Make API call (for usage tracking)
(define-public (make-api-call (api-id uint) (call-data (string-utf8 256)))
  (let (
    (api-service (unwrap! (get-api-service api-id) ERR-API-NOT-FOUND))
    (user-subscription (unwrap! (get-user-subscription tx-sender api-id) ERR-SUBSCRIPTION-NOT-FOUND))
  )
    ;; Check if subscription is active and not expired
    (asserts! (get is-active user-subscription) ERR-SUBSCRIPTION-EXPIRED)
    (asserts! (> (get end-block user-subscription) stacks-block-height) ERR-SUBSCRIPTION-EXPIRED)
    (asserts! (> (get calls-remaining user-subscription) u0) ERR-INSUFFICIENT-BALANCE)
    
    ;; Update usage statistics
    (update-api-call-stats api-id tx-sender)
    
    ;; Update user's API key usage
    (update-api-key-usage tx-sender api-id)
    
    ;; Decrement calls remaining
    (decrement-api-calls tx-sender api-id)
    
    (ok true)
  )
)

;; Rate and review API
(define-public (rate-api (api-id uint) (rating uint) (review-text (string-utf8 256)))
  (let ((api-service (unwrap! (get-api-service api-id) ERR-API-NOT-FOUND)))
    ;; Validate rating (1-5 stars)
    (asserts! (and (>= rating u100) (<= rating u500)) ERR-INVALID-INPUT)
    
    ;; Check if user has subscription (can only rate if subscribed)
    (asserts! (has-active-subscription tx-sender api-id) ERR-UNAUTHORIZED)
    
    ;; Add/update review
    (map-set api-reviews
      { api-id: api-id, reviewer: tx-sender }
      {
        rating: rating,
        review-text: review-text,
        created-at: stacks-block-height
      }
    )
    
    ;; Update API average rating
    (update-api-rating api-id rating)
    
    (ok true)
  )
)

;; Update API service (provider only)
(define-public (update-api-service
  (api-id uint)
  (name (string-ascii 128))
  (description (string-utf8 512))
  (endpoint-url (string-ascii 256))
  (monthly-price uint)
  (rate-limit uint)
  (is-active bool)
)
  (let ((api-service (unwrap! (get-api-service api-id) ERR-API-NOT-FOUND)))
    ;; Check if caller is the provider
    (asserts! (is-eq tx-sender (get provider api-service)) ERR-UNAUTHORIZED)
    
    ;; Update API service
    (map-set api-services
      { api-id: api-id }
      (merge api-service {
        name: name,
        description: description,
        endpoint-url: endpoint-url,
        monthly-price: monthly-price,
        rate-limit: rate-limit,
        is-active: is-active,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Withdraw provider earnings
(define-public (withdraw-earnings)
  (let (
    (provider-statistics (default-to 
      { total-apis: u0, total-revenue: u0, total-subscribers: u0, average-rating: u0 }
      (get-provider-stats tx-sender)))
    (withdrawal-amount (get total-revenue provider-statistics))
  )
    ;; Check if provider has earnings
    (asserts! (> withdrawal-amount u0) ERR-INSUFFICIENT-BALANCE)
    
    ;; Transfer earnings to provider
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
    
    ;; Reset provider revenue
    (map-set provider-stats
      { provider: tx-sender }
      (merge provider-statistics { total-revenue: u0 })
    )
    
    ;; Record withdrawal
    (map-set pending-withdrawals
      { provider: tx-sender }
      { amount: withdrawal-amount, last-withdrawal: stacks-block-height }
    )
    
    (ok withdrawal-amount)
  )
)

;; Create API category (admin only)
(define-public (create-api-category 
  (category (string-ascii 64))
  (description (string-utf8 128))
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> (len category) u0) ERR-INVALID-INPUT)
    
    (map-set api-categories
      { category: category }
      { description: description, is-active: true }
    )
    
    (ok true)
  )
)

;; Set marketplace fee rate (admin only)
(define-public (set-marketplace-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= new-rate u1000) ERR-INVALID-INPUT) ;; Max 10%
    (var-set marketplace-fee-rate new-rate)
    (ok true)
  )
)

;; Helper Functions

;; Calculate subscription price based on type and API pricing
(define-private (calculate-subscription-price (api-service {
  name: (string-ascii 128), description: (string-utf8 512), provider: principal,
  endpoint-url: (string-ascii 256), category: (string-ascii 64), pricing-model: (string-ascii 32),
  price-per-call: uint, monthly-price: uint, rate-limit: uint, is-active: bool,
  created-at: uint, updated-at: uint, total-subscribers: uint, total-revenue: uint,
  average-rating: uint, total-ratings: uint
}) (subscription-type (string-ascii 32)))
  (if (is-eq subscription-type "monthly")
    (get monthly-price api-service)
    (if (is-eq subscription-type "yearly")
      (* (get monthly-price api-service) u10) ;; 10 months price for yearly
      (* (get monthly-price api-service) u50)  ;; Lifetime = 50x monthly
    )
  )
)

;; Get subscription duration in blocks
(define-private (get-subscription-duration (subscription-type (string-ascii 32)))
  (if (is-eq subscription-type "monthly")
    u43200  ;; ~30 days (assuming 10 min blocks)
    (if (is-eq subscription-type "yearly")
      u525600 ;; ~365 days
      u99999999 ;; Lifetime (very large number)
    )
  )
)

;; Get calls allowance based on subscription type
(define-private (get-calls-allowance (subscription-type (string-ascii 32)))
  (if (is-eq subscription-type "monthly")
    u10000  ;; 10,000 calls per month
    (if (is-eq subscription-type "yearly")
      u120000 ;; 120,000 calls per year
      u999999 ;; Unlimited for lifetime
    )
  )
)

;; Generate API key for user
(define-private (generate-api-key (user principal) (api-id uint))
  (let ((key-hash (hash160 (concat (unwrap-panic (to-consensus-buff? user)) (unwrap-panic (to-consensus-buff? api-id))))))
    (map-set api-keys
      { user: user, api-id: api-id }
      {
        key-hash: key-hash,
        created-at: stacks-block-height,
        last-used: stacks-block-height,
        calls-made: u0
      }
    )
  )
)

;; Update API statistics
(define-private (update-api-stats (api-id uint) (new-subscribers uint) (revenue uint))
  (let ((api-service (unwrap-panic (get-api-service api-id))))
    (map-set api-services
      { api-id: api-id }
      (merge api-service {
        total-subscribers: (+ (get total-subscribers api-service) new-subscribers),
        total-revenue: (+ (get total-revenue api-service) revenue),
        updated-at: stacks-block-height
      })
    )
  )
)

;; Update provider statistics
(define-private (update-provider-stats (provider principal) (new-apis uint) (revenue uint) (new-subscribers uint) (rating uint))
  (let ((current-stats (default-to 
    { total-apis: u0, total-revenue: u0, total-subscribers: u0, average-rating: u0 }
    (get-provider-stats provider))))
    (map-set provider-stats
      { provider: provider }
      {
        total-apis: (+ (get total-apis current-stats) new-apis),
        total-revenue: (+ (get total-revenue current-stats) revenue),
        total-subscribers: (+ (get total-subscribers current-stats) new-subscribers),
        average-rating: (if (> rating u0)
          (/ (+ (* (get average-rating current-stats) (get total-subscribers current-stats)) rating)
             (+ (get total-subscribers current-stats) u1))
          (get average-rating current-stats))
      }
    )
  )
)

;; Update API call statistics
(define-private (update-api-call-stats (api-id uint) (user principal))
  (let (
    (current-period (/ stacks-block-height u1440)) ;; Daily periods
    (current-analytics (default-to
      { total-calls: u0, unique-users: u0, revenue: u0 }
      (map-get? usage-analytics { api-id: api-id, period: current-period })))
  )
    (map-set usage-analytics
      { api-id: api-id, period: current-period }
      (merge current-analytics {
        total-calls: (+ (get total-calls current-analytics) u1)
      })
    )
  )
)

;; Update API key usage
(define-private (update-api-key-usage (user principal) (api-id uint))
  (let ((api-key (unwrap-panic (get-api-key user api-id))))
    (map-set api-keys
      { user: user, api-id: api-id }
      (merge api-key {
        last-used: stacks-block-height,
        calls-made: (+ (get calls-made api-key) u1)
      })
    )
  )
)

;; Decrement API calls remaining for subscription
(define-private (decrement-api-calls (user principal) (api-id uint))
  (let (
    (subscription-mapping (unwrap-panic (map-get? user-api-subscriptions { user: user, api-id: api-id })))
    (subscription (unwrap-panic (map-get? subscriptions { subscription-id: (get subscription-id subscription-mapping) })))
  )
    (map-set subscriptions
      { subscription-id: (get subscription-id subscription-mapping) }
      (merge subscription {
        calls-remaining: (- (get calls-remaining subscription) u1),
        total-calls-made: (+ (get total-calls-made subscription) u1)
      })
    )
  )
)

;; Update API rating
(define-private (update-api-rating (api-id uint) (new-rating uint))
  (let ((api-service (unwrap-panic (get-api-service api-id))))
    (map-set api-services
      { api-id: api-id }
      (merge api-service {
        average-rating: (/ (+ (* (get average-rating api-service) (get total-ratings api-service)) new-rating)
                          (+ (get total-ratings api-service) u1)),
        total-ratings: (+ (get total-ratings api-service) u1)
      })
    )
  )
)

;; Initialize default API categories
(define-private (init-default-categories)
  (begin
    (map-set api-categories { category: "data-analytics" } 
      { description: u"Data processing and analytics APIs", is-active: true })
    (map-set api-categories { category: "ai-ml" } 
      { description: u"Artificial Intelligence and Machine Learning APIs", is-active: true })
    (map-set api-categories { category: "blockchain" } 
      { description: u"Blockchain and cryptocurrency APIs", is-active: true })
    (map-set api-categories { category: "social-media" } 
      { description: u"Social media integration APIs", is-active: true })
    (map-set api-categories { category: "finance" } 
      { description: u"Financial data and services APIs", is-active: true })
    (map-set api-categories { category: "communication" } 
      { description: u"Messaging and communication APIs", is-active: true })
    (map-set api-categories { category: "iot" } 
      { description: u"Internet of Things device APIs", is-active: true })
  )
)

;; Initialize the contract with default categories
(init-default-categories)